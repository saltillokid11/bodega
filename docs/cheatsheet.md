# Bodega Operations & Scripts Cheat Sheet

Quick-reference commands for managing your **Bodega** home server (`~/dev/bodega`).

---

## 1. Setup Progress

### Completed
- [x] Debian 13 (Trixie) installed on `bodega`
- [x] SSH key auth set up and verified
- [x] `scripts/bootstrap.sh` run (base packages, sleep/suspend masked, Intel VA-API drivers, Docker Engine + Compose, `/srv` folders, hardened `sshd`, UFW, Fail2Ban)
- [x] User groups refreshed (`docker`, `video`, `render`)
- [x] Tailscale installed and connected on `bodega`, iPhone, and laptop
- [x] `docker/.env` configured (`PUID=1000`, `PGID=1000`, `RENDER_GID=992`, generated `DB_PASSWORD`)
- [x] Docker stack launched (`jellyfin`, `navidrome`, `immich-server`, `immich-machine-learning`, `immich-redis`, `immich-postgres`)
- [x] Immich web UI & iPhone app connected over Tailscale

### Pending
- [ ] **Tailscale:** Disable **Key Expiry** for `bodega` in the [Tailscale Admin Console](https://login.tailscale.com/admin/machines) (if not done yet)
- [ ] **Jellyfin:** Complete initial setup wizard, add libraries (`/data/movies`, `/data/tv`, `/data/music`), and enable Intel QuickSync hardware transcoding (*Dashboard → Playback → Transcoding*)
- [ ] **Navidrome** *(optional)*: Create admin account and add music to `/srv/media/music` (or stop the container if unused)
- [ ] **Shell Aliases:** Add Bodega shortcuts to `~/.bashrc` (see [05-maintenance-and-notes.md](05-maintenance-and-notes.md#3-handy-shell-aliases-bashrc))
- [ ] **Dev & AI Workbench** *(optional)*: Set up Remote-SSH, `uv`, `nvm`, Playwright, and `systemd --user` services ([04-dev-and-ai-projects.md](04-dev-and-ai-projects.md))
- [ ] **Backups:** Set up periodic backups for `/srv/photos` and `/srv/docker`

---

## 2. Service URLs & Ports

| Service | Port | URL (MagicDNS over Tailscale) | Host Media/Data Path |
| :--- | :--- | :--- | :--- |
| **Jellyfin** | `8096` | `http://bodega:8096` | `/srv/media/{movies,tv,music}` |
| **Navidrome** | `4533` | `http://bodega:4533` | `/srv/media/music` |
| **Immich** | `2283` | `http://bodega:2283` *(app: `.../api`)* | `/srv/photos` |

Find your current IPs anytime:
```bash
# Tailscale IP (works anywhere with Tailscale on)
tailscale ip -4

# Local LAN IP (works on home Wi-Fi without Tailscale)
hostname -I
```

---

## 3. Docker Stack Commands

Run from `~/dev/bodega/docker`:

```bash
cd ~/dev/bodega/docker

# Status of all containers
docker compose ps

# Show all exposed host ports
docker ps --format "table {{.Names}}\t{{.Ports}}"

# Start / stop / restart the full stack
docker compose up -d
docker compose stop
docker compose restart

# Start / stop / restart a single service (jellyfin, navidrome, immich-server)
docker compose up -d jellyfin
docker compose stop navidrome
docker compose restart immich-server

# Tail live logs (Ctrl+C to exit)
docker compose logs -f jellyfin
docker compose logs -f immich-server
docker compose logs -f navidrome

# Update all container images cleanly
docker compose pull && docker compose up -d && docker image prune -f
```

---

## 4. Tailscale & Network

```bash
# List all devices on your tailnet and their Tailscale IPs
tailscale status

# Print this server's Tailscale IPv4
tailscale ip -4

# Connect / disconnect Tailscale (avoid running `down` over a Tailscale SSH session!)
sudo tailscale up
sudo tailscale down

# List all listening TCP/UDP ports on the host
ss -tlnup
```

---

## 5. Security, SSH & Firewall

```bash
# Check UFW firewall rules
sudo ufw status numbered

# Allow a new port on LAN only (Tailscale already allows all ports)
sudo ufw allow from 192.168.1.0/24 to any port <PORT> proto tcp comment 'My App LAN'

# Check Fail2Ban SSH jail status & banned IPs
sudo fail2ban-client status sshd

# Check OpenSSH service & recent login logs
sudo systemctl status ssh --no-pager
sudo journalctl -u ssh -n 50 --no-pager
```

---

## 6. Hardware, GPU & Storage

```bash
# System monitor (CPU, RAM, disk, network)
btop

# Disk space usage
df -h / /srv

# CPU temperatures
sensors

# Verify Intel QuickSync / VA-API codecs supported by your iGPU
vainfo

# Watch live Intel GPU utilization (great for testing Jellyfin transcoding)
sudo intel_gpu_top

# Check SSD SMART health (replace device if SATA, e.g. /dev/sda)
sudo smartctl -a /dev/nvme0n1
```

---

## 7. Host Maintenance & Backups

```bash
# System package updates
sudo apt update && sudo apt upgrade -y && sudo apt autoremove -y

# Check your user/group/render IDs (for docker/.env)
id -u && id -g && getent group render | cut -d: -f3

# Dump Immich Postgres database to a compressed SQL file
docker exec -t immich_postgres pg_dumpall -c -U postgres | gzip > /srv/docker/immich-db-backup.sql.gz

# Sync critical configs & photos to an external drive mounted at /mnt/backup
rsync -avh --delete /srv/docker/ /mnt/backup/docker/
rsync -avh --delete /srv/photos/ /mnt/backup/photos/
```

---

## 8. Repo Scripts

| Script | Purpose | Command |
| :--- | :--- | :--- |
| [scripts/bootstrap.sh](../scripts/bootstrap.sh) | Initial post-install setup (packages, Docker, `/srv`, SSH hardening, UFW, Fail2Ban) | `LAN_SUBNET=192.168.1.0/24 ./scripts/bootstrap.sh` |

*(For short command aliases like `bodegastatus`, `jellylogs`, `immichrestart`, and `tsstatus`, see [05-maintenance-and-notes.md](05-maintenance-and-notes.md#3-handy-shell-aliases-bashrc) — set `BODEGA_COMPOSE="$HOME/dev/bodega/docker/docker-compose.yml"`.)*
