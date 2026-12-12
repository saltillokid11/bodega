# Bodega Host Environment & Configuration Log

Tracks every OS-level package, system config file, mount, permission, and service change applied to `bodega` for debugging and reproducibility.

> **Security note:** Never store passwords, private keys, or secrets in this file (keep secrets in gitignored files like `docker/.env` or `~/.ssh/`).

---

## 1. Hardware & OS Baseline

| Property | Value |
| :--- | :--- |
| **Hostname** | `bodega` |
| **Hardware** | Beelink Mini PC — Intel N150 (Twin Lake, 4C/4T, Intel Xe-LP iGPU w/ QuickSync & AV1 decode) |
| **RAM / Internal Disk** | 16 GB RAM / 512 GB SATA SSD (`/dev/sda`: EFI `/boot/efi`, ext4 `/`, 15.8 GB swap) |
| **OS / Kernel** | Debian GNU/Linux 13 (`trixie`) — `6.12.121+deb13-amd64` |
| **Desktop** | XFCE (`task-xfce-desktop`) |
| **Primary User** | `tanner` (`PUID=1000`, `PGID=1000`, `sudo` enabled via blank root password) |
| **GPU Render Group** | `render` (`RENDER_GID=992`, `/dev/dri/card0`, `/dev/dri/renderD128`) |
| **Repo Location** | `~/dev/bodega` (`origin` set to SSH: `git@github.com:saltillokid11/bodega.git`) |

---

## 2. Repositories & Installed Packages

### APT Sources
- Standard Debian 13 repos: `main contrib non-free non-free-firmware`
- `/etc/apt/sources.list.d/docker.list` — Official Docker Engine repo (GPG key: `/etc/apt/keyrings/docker.asc`)
- `/etc/apt/sources.list.d/tailscale.list` — Official Tailscale repo

### APT Packages Installed (via installer & `scripts/bootstrap.sh`)
- **Core & Desktop:** `task-xfce-desktop`, `network-manager`, `openssh-server`, `ca-certificates`, `curl`, `gnupg`, `git`, `rsync`, `tmux`, `htop`, `btop`, `jq`, `build-essential`, `xvfb`
- **Security & Updates:** `ufw`, `fail2ban`, `unattended-upgrades`, `apt-listchanges`
- **GPU & Hardware Monitoring:** `firmware-intel-graphics`, `intel-media-va-driver-non-free`, `vainfo`, `intel-gpu-tools`, `lm-sensors`, `smartmontools`
- **Containers & VPN:** `docker-ce`, `docker-ce-cli`, `containerd.io`, `docker-buildx-plugin`, `docker-compose-plugin`, `tailscale`

### Desktop / Flatpak Apps
- **Zen Browser** (`app.zen_browser.zen` via Flatpak/Flathub)
- **Bazaar** (`io.github.kolunmi.Bazaar` via Flatpak)
- **Antigravity** (installed on host)

---

## 3. System Configuration Files Modified / Added

| File / Target | Purpose & Key Settings |
| :--- | :--- |
| `/etc/NetworkManager/conf.d/wifi-powersave-off.conf` | Disables Wi-Fi power saving (`wifi.powersave = 2`) on `wlo1` to prevent idle drops |
| `/etc/ssh/sshd_config.d/99-hardening.conf` | Hardens OpenSSH: `PermitRootLogin no`, `PasswordAuthentication no`, `PubkeyAuthentication yes`, `AuthenticationMethods publickey`, `AllowUsers tanner`, `MaxAuthTries 3`, `LoginGraceTime 30`, `X11Forwarding no` |
| `/etc/fail2ban/jail.local` | Enables `sshd` jail with `backend = systemd`, `maxretry = 3`, `findtime = 10m`, `bantime = 24h` |
| `/etc/fstab` | Auto-mounts external USB `exfat` drives by UUID with `nofail,x-systemd.device-timeout=5s,uid=1000,gid=1000,umask=022` (see Section 5) |
| `systemd` sleep targets | Masked `sleep.target`, `suspend.target`, `hibernate.target`, `hybrid-sleep.target` |
| `~/.ssh/config` | Maps `Host github.com` → `IdentityFile ~/.ssh/id_ed25519_bodega` (`IdentitiesOnly yes`) |
| `~/.ssh/authorized_keys` | Laptop Ed25519 public key for passwordless SSH login |

---

## 4. Networking, Firewall & Active Services

### UFW Firewall Rules
- Default policy: `deny incoming`, `allow outgoing`
- `tailscale0`: allow all incoming traffic over Tailscale VPN
- LAN (`192.168.1.0/24`): allow TCP ports `22` (SSH), `8096` (Jellyfin), `4533` (Navidrome), `2283` (Immich)

### Enabled Systemd Services
- `ssh` — active (OpenSSH server)
- `fail2ban` — active (SSH brute-force protection)
- `docker` — active (Docker Engine)
- `tailscaled` — active (Tailscale mesh VPN; connected to `bodega`, iPhone, and laptop)

### User Group Memberships (`tanner`)
- Added to: `docker`, `video`, `render` (in addition to default groups including `sudo`, `netdev`)

---

## 5. Storage Layout & External Mounts

### Internal `/srv` Directories (owned by `tanner:tanner`)
```text
/srv/
├── media/
│   ├── movies/
│   ├── tv/
│   ├── music/
│   └── books/
├── photos/                  # Immich uploads
└── docker/
    ├── jellyfin/
    │   ├── config/          # Pre-created as tanner:tanner (avoids root-owned Docker auto-create)
    │   └── cache/
    ├── navidrome/
    └── immich-db/           # Postgres data (managed by container UID 999)
```

### External USB Drives (`/etc/fstab`)
| Mount Point | Device (current) | UUID | Filesystem | Label | Size | Options |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `/mnt/t2` | `/dev/sdb1` | `5FBA-9F3B` | `exfat` | `T2` | 1.8 TB | `defaults,nofail,x-systemd.device-timeout=5s,uid=1000,gid=1000,umask=022` |
| `/mnt/toshiba` | `/dev/sdc1` | `DA49-74B0` | `exfat` | `TOSHIBA EXT` | 931.4 GB | `defaults,nofail,x-systemd.device-timeout=5s,uid=1000,gid=1000,umask=022` |

---

## 6. Docker Media Stack (`docker/docker-compose.yml`)

### Local `docker/.env` Values (gitignored)
- `PUID=1000`, `PGID=1000`, `RENDER_GID=992`
- `TZ=America/Los_Angeles`
- `DOCKER_DATA_DIR=/srv/docker`, `MEDIA_DIR=/srv/media`, `PHOTOS_DIR=/srv/photos`
- `IMMICH_VERSION=release`, `DB_USERNAME=postgres`, `DB_DATABASE_NAME=immich`, `DB_PASSWORD=<generated 48-char hex>`

### Running Containers & Host Ports
| Container | Image | Host Ports | Notes |
| :--- | :--- | :--- | :--- |
| `jellyfin` | `jellyfin/jellyfin:latest` | `8096/tcp`, `7359/udp` | Passes `/dev/dri/renderD128` + `/dev/dri/card0` |
| `navidrome` | `deluan/navidrome:latest` | `4533/tcp` | Mounts `/srv/media/music` read-only |
| `immich_server` | `ghcr.io/immich-app/immich-server:release` | `2283/tcp` | Passes `/dev/dri/renderD128`; uploads to `/srv/photos` |
| `immich_machine_learning` | `ghcr.io/immich-app/immich-machine-learning:release` | *(internal)* | Model cache in Docker volume `immich-model-cache` |
| `immich_redis` | `docker.io/valkey/valkey:8-bookworm` | *(internal)* | Cache/queue for Immich |
| `immich_postgres` | `ghcr.io/immich-app/postgres:14-vectorchord0.3.0-pgvectors0.2.0` | *(internal)* | Persists to `/srv/docker/immich-db` |

---

## 7. Change Log

- **2026-12-10:** Installed Debian 13 + XFCE on Beelink N150 (`bodega`), enabled `non-free-firmware`, installed `firmware-intel-graphics`, disabled Wi-Fi power saving (`/etc/NetworkManager/conf.d/wifi-powersave-off.conf`), masked sleep/suspend targets.
- **2026-12-11 (AM):** Copied laptop SSH key, cloned `bodega` repo, ran `scripts/bootstrap.sh` (packages, Docker, `/srv`, SSH hardening, Fail2Ban, UFW), installed & connected Tailscale.
- **2026-12-11 (PM):** Configured `docker/.env` (`RENDER_GID=992`, generated `DB_PASSWORD`), launched Docker stack, fixed `/srv/docker/jellyfin/{config,cache}` ownership from `root:root` to `tanner:tanner`, connected Immich web + iPhone app over Tailscale.
- **2026-12-11 (PM):** Switched local git `origin` to SSH (`git@github.com:saltillokid11/bodega.git`) and added `~/.ssh/config` for `github.com` → `id_ed25519_bodega`.
- **2026-12-11 (PM):** Added `/mnt/t2` (`5FBA-9F3B`) and `/mnt/toshiba` (`DA49-74B0`) to `/etc/fstab` with `nofail` and `uid/gid=1000` and mounted both USB drives.
