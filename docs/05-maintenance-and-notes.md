# 05. Maintenance, Backups & Operations Notes

Use this document to track ongoing maintenance commands, IP addresses, disk health, and server notes.

---

## 1. Quick Network & Service Directory

*(Fill in your actual IPs once installed)*

| Resource | Address / Port | Notes |
| :--- | :--- | :--- |
| **Hostname** | `bodega` | Debian 13 (Trixie) + XFCE |
| **LAN IPv4** | `192.168.1.XXX` | Static DHCP reservation on router |
| **Tailscale IPv4** | `100.X.Y.Z` | Accessible from anywhere via Tailscale |
| **SSH** | `port 22` | Key-only auth (`PubkeyAuthentication yes`, no password) |
| **Jellyfin** | `http://homeserver:8096` | Movies & TV (QuickSync `/dev/dri/renderD128`) |
| **Navidrome** | `http://bodega:4533` | Music streaming server (Subsonic API) |
| **Komga** | `http://bodega:25600` | Comics, manga & ebooks (`cbz`/`cbr`/`pdf`/`epub`, OPDS) |
| **Immich** | `http://bodega:2283` | Photo & video backup + AI search |
| **XRDP (XFCE GUI)** | `homeserver:3389` | Optional remote desktop into XFCE |

---

## 2. Everyday Command Cheat Sheet

### Docker Media Stack
```bash
cd ~/dev/homeserver/docker

# Check status of all containers
docker compose ps

# View live logs (e.g., jellyfin)
docker compose logs -f jellyfin

# Pull latest container updates and restart cleanly
docker compose pull
docker compose up -d
docker image prune -f
```

### Hardware & Thermal Monitoring
```bash
# Install lm-sensors and smartmontools
sudo apt install -y lm-sensors smartmontools nvme-cli btop

# Check CPU temperatures
sensors

# Check Intel QuickSync GPU load during Jellyfin transcoding
sudo intel_gpu_top

# Check SSD SMART health & wear level
sudo smartctl -a /dev/nvme0n1   # (or /dev/sda if SATA SSD)
```

### Security & Firewall Checks
```bash
# Check UFW firewall rules
sudo ufw status numbered

# Check blocked SSH attempts in Fail2Ban
sudo fail2ban-client status sshd

# View recent SSH auth logs
sudo journalctl -u ssh -n 50 --no-pager
```

---

## 3. Handy Shell Aliases (`~/.bashrc`)

Create short, memorable commands to check status, start, stop, restart, and tail logs for every Bodega service from any directory.

Append the block below to `~/.bashrc` (or `~/.zshrc`), adjusting `BODEGA_COMPOSE` if you cloned the repo somewhere other than `~/bodega`:

```bash
# ==============================================================================
# Bodega Home Server Aliases
# ==============================================================================
export BODEGA_COMPOSE="$HOME/bodega/docker/docker-compose.yml"

# --- Full Docker Media Stack ---
alias bodegastatus='docker compose -f "$BODEGA_COMPOSE" ps'
alias bodegastart='docker compose -f "$BODEGA_COMPOSE" up -d'
alias bodegastop='docker compose -f "$BODEGA_COMPOSE" stop'
alias bodegarestart='docker compose -f "$BODEGA_COMPOSE" restart'
alias bodegaupdate='docker compose -f "$BODEGA_COMPOSE" pull && docker compose -f "$BODEGA_COMPOSE" up -d && docker image prune -f'

# --- Jellyfin (Movies & TV) ---
alias jellystatus='docker compose -f "$BODEGA_COMPOSE" ps jellyfin'
alias jellystart='docker compose -f "$BODEGA_COMPOSE" up -d jellyfin'
alias jellystop='docker compose -f "$BODEGA_COMPOSE" stop jellyfin'
alias jellyrestart='docker compose -f "$BODEGA_COMPOSE" restart jellyfin'
alias jellylogs='docker compose -f "$BODEGA_COMPOSE" logs -f jellyfin'

# --- Navidrome (Music) ---
alias navistatus='docker compose -f "$BODEGA_COMPOSE" ps navidrome'
alias navistart='docker compose -f "$BODEGA_COMPOSE" up -d navidrome'
alias navistop='docker compose -f "$BODEGA_COMPOSE" stop navidrome'
alias navirestart='docker compose -f "$BODEGA_COMPOSE" restart navidrome'
alias navilogs='docker compose -f "$BODEGA_COMPOSE" logs -f navidrome'

# --- Komga (Comics & Ebooks) ---
alias komgastatus='docker compose -f "$BODEGA_COMPOSE" ps komga'
alias komgastart='docker compose -f "$BODEGA_COMPOSE" up -d komga'
alias komgastop='docker compose -f "$BODEGA_COMPOSE" stop komga'
alias komgarestart='docker compose -f "$BODEGA_COMPOSE" restart komga'
alias komgalogs='docker compose -f "$BODEGA_COMPOSE" logs -f komga'

# --- Immich (Photos & Videos) ---
alias immichstatus='docker compose -f "$BODEGA_COMPOSE" ps immich-server immich-machine-learning immich-redis immich-postgres'
alias immichstart='docker compose -f "$BODEGA_COMPOSE" up -d immich-server immich-machine-learning immich-redis immich-postgres'
alias immichstop='docker compose -f "$BODEGA_COMPOSE" stop immich-server immich-machine-learning immich-redis immich-postgres'
alias immichrestart='docker compose -f "$BODEGA_COMPOSE" restart immich-server immich-machine-learning immich-redis immich-postgres'
alias immichlogs='docker compose -f "$BODEGA_COMPOSE" logs -f immich-server'

# --- OpenSSH ---
alias sshstatus='sudo systemctl status ssh --no-pager'
alias sshstart='sudo systemctl start ssh'
alias sshstop='sudo systemctl stop ssh'
alias sshrestart='sudo systemctl restart ssh'
alias sshlogs='sudo journalctl -u ssh -n 50 --no-pager'

# --- Tailscale & Firewall ---
alias tsstatus='tailscale status'
alias tsup='sudo tailscale up'
alias tsdown='sudo tailscale down'
alias ufwstatus='sudo ufw status numbered'
alias f2bstatus='sudo fail2ban-client status sshd'
```

Apply the new aliases immediately:
```bash
source ~/.bashrc
```

> [!CAUTION]
> Be careful with `sshstop` and `tsdown` when working remotely — stopping SSH or Tailscale over an active remote session can lock you out until you have local access.

---

## 4. Backup Strategy

Even with a reliable SSD, hardware can fail. Protect two critical areas:
1. **`/srv/photos` & `/srv/docker/immich-db`** (Irreplaceable personal photos)
2. **`/srv/docker`** (Jellyfin, Navidrome, and Komga databases & configs)

### Recommended Automated Backup (`restic` or `rsync`)
Plug an external USB 3.0 hard drive into your server (e.g., mounted at `/mnt/backup`) or back up to Backblaze B2 / Rclone:

```bash
# Dump Immich Postgres Database cleanly before backup
docker exec -t immich_postgres pg_dumpall -c -U postgres | gzip > /srv/docker/immich-db-backup.sql.gz

# Sync critical configs and photos to external backup drive
rsync -avh --delete /srv/docker/ /mnt/backup/docker/
rsync -avh --delete /srv/photos/ /mnt/backup/photos/
```

---

## 5. Changelog & Personal Server Log

- **YYYY-MM-DD**: Provisioned home server hardware.
- **YYYY-MM-DD**: Installed Debian 12 + XFCE, configured SSH keys + Tailscale.
- **YYYY-MM-DD**: Deployed Docker stack (Jellyfin, Navidrome, Immich).
