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
- **Media & Music Tagging:** `beets`, `python3-requests`, `python3-pil`, `python3-pylast`, `python3-acoustid`, `libchromaprint-tools`, `ffmpeg`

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
| `~/.config/xfce4/xfconf/xfce-perchannel-xml/thunar.xml` | Sets Thunar `/misc-thumbnail-mode` to `THUNAR_THUMBNAIL_MODE_ALWAYS` so thumbnails show by default across all sessions (local & remote) |
| `~/.config/beets/config.yaml` | Configures `beets` music tagger/organizer (`/mnt/t2/MUSIC` library, flat `$albumartist/$album ($year)/$track - $title` layout, `inline`, `fetchart`, `embedart`, `ftintitle`, `duplicates`, `scrub`) |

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
    ├── komga/               # Komga SQLite DB, thumbnails & config
    └── immich-db/           # Postgres data (managed by container UID 999)
```

### External USB Drives (`/etc/fstab`)
| Mount Point | Device (current) | UUID | Filesystem | Label | Size | Options |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `/mnt/t2` | `/dev/sdb1` | `5FBA-9F3B` | `exfat` | `T2` | 1.8 TB | `defaults,nofail,x-systemd.device-timeout=5s,uid=1000,gid=1000,umask=022` |
| `/mnt/toshiba` | `/dev/sdc1` | `DA49-74B0` | `exfat` | `TOSHIBA EXT` | 931.4 GB | `defaults,nofail,x-systemd.device-timeout=5s,uid=1000,gid=1000,umask=022` |

**Drive Roles & Backup Policy:**
- **`/mnt/toshiba` (Toshiba EXT):** Primary for `PICTURES` (Immich External Library) and `DOCUMENTS`.
- **`/mnt/t2` (Seagate T2):** Primary for Movies (`VIDEOS`), `MUSIC`, and `COMICS`, plus a **synced mirror backup of photos**.
- **Pictures Rule:** Always keep **your photos (`PICTURES`)** and **Taty's photos (`TATY FILES` photos)** in sync between `/mnt/toshiba` and `/mnt/t2` (never cross-delete them between drives). **Luis's photos (`PICTURES/Luis Fotos`)** can stay on `/mnt/toshiba` only. Intra-folder duplicate cleanup within `PICTURES` is fine, followed by syncing both drives.

To remount manually with `tanner` (`uid=1000,gid=1000`) ownership without rebooting (run `sudo systemctl daemon-reload` after `/etc/fstab` edits):
```bash
sudo umount /mnt/toshiba && sudo mount -o uid=1000,gid=1000 /dev/sdc1 /mnt/toshiba
sudo umount /mnt/t2 && sudo mount -o uid=1000,gid=1000 /dev/sdb1 /mnt/t2
```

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
| `jellyfin` | `jellyfin/jellyfin:latest` | `8096/tcp`, `7359/udp` | Passes `/dev/dri/renderD128` + `/dev/dri/card0`; mounts `/mnt/t2/VIDEOS/movies2`, `TV Shows`, `MUSIC`, and `/mnt/toshiba/VIDEOS/Home Videos` read-only |
| `navidrome` | `deluan/navidrome:latest` | `4533/tcp` | Mounts `/mnt/t2/MUSIC` read-only |
| `komga` | `gotson/komga:latest` | `25600/tcp` | Comics, manga & ebooks (`cbz`/`cbr`/`pdf`/`epub`, OPDS); mounts `/srv/docker/komga` (`/config`) and `/mnt/t2/COMICS` (`/data/comics:ro`) |
| `immich_server` | `ghcr.io/immich-app/immich-server:release` | `2283/tcp` | Passes `/dev/dri/renderD128`; uploads to `/srv/photos`; mounts `/mnt/toshiba/Photos` (`/external/toshiba-pictures:ro`), `Photos Taty` (`/external/photos-taty:ro`), `Photos Luis` (`/external/photos-luis:ro`) |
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
- **2026-12-11 (PM):** Remounted `/mnt/toshiba` (`/dev/sdc1`) and `/mnt/t2` (`/dev/sdb1`) with `-o uid=1000,gid=1000` to apply `tanner:tanner` ownership.
- **2026-12-11 (PM):** Set Thunar file manager `/misc-thumbnail-mode` to `THUNAR_THUMBNAIL_MODE_ALWAYS` via `xfconf-query` (persisted in `~/.config/xfce4/xfconf/xfce-perchannel-xml/thunar.xml`).
- **2026-12-12:** Mounted `/mnt/toshiba/PICTURES` read-only into `immich_server` at `/external/toshiba-pictures` in `docker/docker-compose.yml` for Immich External Library hosting and recreated `immich-server`.
- **2026-12-12:** Cleaned 98,024 SHA-256–verified duplicate files (8.58 GB / ~21 GB on disk) + 13,068 empty dirs from `/mnt/t2/DOCUMENTS`, and codified the external drive roles & two-drive `PICTURES` sync rule in `AGENTS.md` and `docs/environment-config.md`.
- **2026-12-12:** Synced `/mnt/toshiba/Photos` (17,118 files, 59.2 GiB) → `/mnt/t2/Photos` and `/mnt/toshiba/Photos Taty` (16,114 files, 42.3 GiB) → `/mnt/t2/Photos Taty` via `rsync` (leaving `Photos Luis` on Toshiba only).
- **2026-12-12:** Copied 1,067 unique files (36.04 GB) from `/mnt/t2/PICTURES` → `/mnt/toshiba/Photos` and moved 291 SHA-256–verified photos (2.86 GB) from `/mnt/t2/VIDEOS/{GoPro,Home Videos,archie}` → `/mnt/toshiba/Photos`.
- **2026-12-12:** Organized all 19 remaining non-year folders (11,619 files) in `/mnt/toshiba/Photos` into `/mnt/toshiba/Photos/<YEAR>/<folder>/...` (`2001`–`2025`) using EXIF/MP4/filename/mtime dates and cleaned 5,414 macOS `._*` metadata files.
- **2026-12-14:** Pruned `/mnt/t2/MUSIC` (cleaned unwanted genres/artists and 12,955 macOS/non-audio metadata files); installed `beets` + plugins (`python3-requests`, `python3-pil`, `python3-pylast`, `python3-acoustid`, `libchromaprint-tools`, `ffmpeg`) and configured `~/.config/beets/config.yaml`.
- **2026-12-16:** Completed `beets` MusicBrainz organization & tagging of `/mnt/t2/MUSIC` (9,906 tracks, 590 albums, 95.4% MusicBrainz genres, embedded cover art + `cover.jpg`, 0 split artists); swapped `/mnt/t2/MUSIC_CLEAN` → `/mnt/t2/MUSIC` (original kept at `/mnt/t2/MUSIC_OLD`), wiped 103 stale `.m3u` playlists from Navidrome DB, added `ND_SCANNER_PURGEMISSING=full` to `navidrome` in `docker/docker-compose.yml`, and ran full rescan to purge 15,922 stale missing records.
- **2026-12-16 (PM):** Imported `/mnt/t2/music_windows` + `/mnt/t2/music_windows1` via `beets` (library now 11,405 tracks / 674 albums / 58.6 GiB), enabled `ftintitle` plugin in `~/.config/beets/config.yaml`, normalized all Unicode hyphens & artist splits (reducing artists from 995 → 694), removed 208 redundant duplicate singles, downloaded `artist.jpg` portraits & singleton cover art, and completed full Navidrome rescan.
- **2026-12-18:** Consolidated music library from 230 micro-genres to 16 clean genres (splitting Latin into `Latin Pop`, `Latin Rock`, `Latin Regional`), enforced 1 primary artist per track (99.8% `artist.jpg` coverage), and curated Jellyfin movie tags from 3,325 TMDB keywords down to 73 clean tags (decades, holidays, studios, series, themes) with `Tags` locked on all 470 movies (`jellyfin.db.pre-tags-bak` backup saved).
- **2026-12-16:** Added `komga` (`gotson/komga:latest`, port `25600/tcp`) to `docker/docker-compose.yml` for comics, manga, and ebooks (`cbz`, `cbr`, `pdf`, `epub`, OPDS); created `/srv/docker/komga` (`/config`) and `/mnt/t2/COMICS` (`/data/comics:ro`) owned by `tanner:tanner` and launched the container.
