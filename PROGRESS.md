# Bodega Setup Progress & Handoff Notes

> **Context for AI / Future Sessions:** This file tracks the live setup progress of the Bodega home server so work can continue seamlessly from the server itself.

---

## Hardware & OS Profile

- **Machine:** Beelink Mini PC — Intel N150 (Twin Lake, 4C/4T, Intel Xe-LP iGPU with QuickSync & hardware AV1 decode)
- **Memory & Storage:** 16 GB RAM, 512 GB SSD (single-partition guided install)
- **OS:** Debian 13 (Trixie) + XFCE desktop (`hostname: bodega`)
- **Network:** Wi-Fi (`wlo1`, Intel onboard) managed by `NetworkManager` with Wi-Fi power saving disabled (`/etc/NetworkManager/conf.d/wifi-powersave-off.conf`)
- **Windows OEM License:** Permanently activated with digital license before wiping (safe to reinstall same edition later without a key)

---

## Completed Steps

- [x] **Hardware & BIOS Prep**
  - Verified Windows permanent digital license activation (`slmgr /xpr`) before wiping
  - Booted Debian 13.8.0 `amd64` netinst via `F7` Boot Menu
- [x] **OS & Desktop Installation**
  - Installed Debian 13 (Trixie) on full 512 GB SSD (root password left blank so primary user has `sudo`)
  - Enabled Debian 13 online repos (`main contrib non-free non-free-firmware`)
  - Installed `task-xfce-desktop`, `network-manager`, `openssh-server`, and `firmware-intel-graphics`
  - Configured persistent Wi-Fi on `wlo1` via NetworkManager and disabled Wi-Fi power saving (`wifi.powersave = 2`)
  - Masked `sleep.target`, `suspend.target`, `hibernate.target`, and `hybrid-sleep.target`
- [x] **Initial Remote Access & Apps**
  - Copied laptop's Ed25519 SSH public key to `~/.ssh/authorized_keys`
  - Cloned `bodega` repo on the server (`~/dev/bodega`) and switched `origin` to SSH (`~/.ssh/id_ed25519_bodega`)
  - Installed Zen Browser (Flatpak/Flathub) and Antigravity on the server
- [x] **Bootstrap, Tailscale & Docker Media Stack**
  - Completed `scripts/bootstrap.sh` (packages, sleep masking, Docker Engine + Compose, `/srv` directories, OpenSSH hardening, UFW, Fail2Ban)
  - Verified group memberships (`docker`, `video`, `render`) and `/dev/dri/renderD128` (`RENDER_GID=992`)
  - Installed and authenticated **Tailscale** on `bodega`, iPhone, and laptop
  - Configured `docker/.env` and launched all 7 containers (`jellyfin`, `navidrome`, `komga`, `immich-server`, `immich-machine-learning`, `immich-redis`, `immich-postgres`)
  - Completed **Immich** web UI and iPhone app setup over Tailscale
  - Organized & tagged `/mnt/t2/MUSIC` with `beets` and completed **Navidrome** library rescan
  - Deployed **Komga** (`:25600`) mapped to `/mnt/t2/COMICS`

---

## Next Steps (Pick Up Here)

1. **Stabilize Addressing & Tailscale Hygiene**
   - Set a **DHCP Reservation** in the home router for the Beelink's Wi-Fi MAC address (if not already done).
   - Disable **Key Expiry** for `bodega` in the Tailscale Admin Console (if not already done).
2. **Finish Post-Launch App Setup**
   - **Jellyfin (`:8096`):** Complete setup wizard, add `/data/movies`, `/data/tv`, `/data/music`, and enable **Intel QuickSync (QSV)** (or VAAPI) in *Dashboard → Playback → Transcoding* — N150 supports H.264, HEVC 10-bit, VP9 10-bit, **and hardware AV1 decode**, plus HDR tone mapping.
   - **Komga (`:25600`):** Complete library scan & mobile reader setup (Panels/OPDS), and optionally allow `25600/tcp` on LAN in UFW.
3. **Shell Aliases, Dev/AI Workbench & Backups**
   - Add Bodega shell aliases from `docs/05-maintenance-and-notes.md` to `~/.bashrc` (see also `docs/cheatsheet.md`).
   - Set up `uv`, `nvm`, Playwright, and `systemd --user` linger per `docs/04-dev-and-ai-projects.md`.
   - Set up periodic backups for `/srv/photos` and `/srv/docker`.

---

## Known Notes & Troubleshooting Context

- **Harmless BIOS Warning:** `Failed to parse event in TPM Final Events Log` at boot is a known harmless AMI BIOS quirk on Beelink N150 units.
- **Wi-Fi Stability:** If `wlo1` ever drops briefly under load, check `dmesg | grep iwlwifi` and consider adding `options iwlwifi power_save=0` in `/etc/modprobe.d/iwlwifi.conf`.
- **Duplicate `apt` Repo Warnings:** If `apt update` warns about targets configured multiple times, check `/etc/apt/sources.list` vs `/etc/apt/sources.list.d/` and remove duplicate entries.
