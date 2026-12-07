# 05. Maintenance, Backups & Operations Notes

Use this document to track ongoing maintenance commands, IP addresses, disk health, and server notes.

---

## 1. Quick Network & Service Directory

*(Fill in your actual IPs once installed)*

| Resource | Address / Port | Notes |
| :--- | :--- | :--- |
| **Hostname** | `homeserver` | Debian 12 (Bookworm) + XFCE |
| **LAN IPv4** | `192.168.1.XXX` | Static DHCP reservation on router |
| **Tailscale IPv4** | `100.X.Y.Z` | Accessible from anywhere via Tailscale |
| **SSH** | `port 22` | Key-only auth (`PubkeyAuthentication yes`, no password) |
| **Jellyfin** | `http://homeserver:8096` | Movies & TV (QuickSync `/dev/dri/renderD128`) |
| **Navidrome** | `http://homeserver:4533` | Music streaming server (Subsonic API) |
| **Immich** | `http://homeserver:2283` | Photo & video backup + AI search |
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

# Check CPU temperatures (i5-7500T)
sensors

# Check Intel HD 630 QuickSync GPU load during Jellyfin transcoding
sudo intel_gpu_top

# Check 1TB SSD SMART health & wear level
sudo smartctl -a /dev/nvme0n1   # (or /dev/sda if 2.5" SATA SSD)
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

## 3. Backup Strategy

Even with a reliable 1TB SSD, hardware can fail. Protect two critical areas:
1. **`/srv/photos` & `/srv/docker/immich-db`** (Irreplaceable personal photos)
2. **`/srv/docker`** (Jellyfin/Navidrome databases & configs)

### Recommended Automated Backup (`restic` or `rsync`)
Plug an external USB 3.0 hard drive into the back of the HP ProDesk (e.g., mounted at `/mnt/backup`) or back up to Backblaze B2 / Rclone:

```bash
# Dump Immich Postgres Database cleanly before backup
docker exec -t immich_postgres pg_dumpall -c -U postgres | gzip > /srv/docker/immich-db-backup.sql.gz

# Sync critical configs and photos to external backup drive
rsync -avh --delete /srv/docker/ /mnt/backup/docker/
rsync -avh --delete /srv/photos/ /mnt/backup/photos/
```

---

## 4. Changelog & Personal Server Log

- **YYYY-MM-DD**: Purchased HP ProDesk 600 G3 Mini (i5-7500T, 16GB RAM, 1TB SSD).
- **YYYY-MM-DD**: Installed Debian 12 + XFCE, configured SSH keys + Tailscale.
- **YYYY-MM-DD**: Deployed Docker stack (Jellyfin, Navidrome, Immich).
