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
  - Cloned `bodega` repo on the server
  - Installed Zen Browser (Flatpak/Flathub) and Antigravity on the server

---

## Next Steps (Pick Up Here)

1. **Confirm `scripts/bootstrap.sh` finished all 7 steps cleanly**
   - The first run hit a brief Wi-Fi drop during `[1/7]` `apt install`. Verify Docker, UFW, Fail2Ban, OpenSSH hardening, and `/srv/{media,photos,docker}` are all in place—or safely re-run:
     ```bash
     cd ~/bodega
     LAN_SUBNET=192.168.1.0/24 ./scripts/bootstrap.sh
     ```
   - Verify group memberships (`groups` should include `docker`, `video`, `render`; run `newgrp docker` or log out/in if needed).
   - Verify `/dev/dri/renderD128` and `vainfo` show Intel VA-API / QuickSync working.
2. **Stabilize Addressing (Static LAN IP + Tailscale)**
   - Set a **DHCP Reservation** in the home router for the Beelink's Wi-Fi MAC address (IP shifted from `.118` to `.117` on reboot).
   - Install and authenticate **Tailscale**:
     ```bash
     curl -fsSL https://tailscale.com/install.sh | sh
     sudo tailscale up
     ```
   - Disable **Key Expiry** for `bodega` in the Tailscale Admin Console.
3. **Configure & Launch the Docker Media Stack**
   - Copy `docker/.env.example` → `docker/.env`
   - Fill in `PUID`, `PGID`, `RENDER_GID` (`getent group render | cut -d: -f3`), `TZ`, and a strong `DB_PASSWORD` for Immich
   - Run `docker compose up -d` inside `docker/`
4. **Post-Launch App Setup**
   - **Jellyfin (`:8096`):** Add `/data/movies`, `/data/tv`, `/data/music`; enable **Intel QuickSync (QSV)** (or VAAPI) in *Dashboard → Playback → Transcoding* — N150 supports H.264, HEVC 10-bit, VP9 10-bit, **and hardware AV1 decode**, plus HDR tone mapping.
   - **Navidrome (`:4533`):** Create admin account and drop music into `/srv/media/music`.
   - **Immich (`:2283`):** Register admin account and point mobile app to `http://<tailscale-ip>:2283/api`.
5. **Shell Aliases & Dev/AI Workbench**
   - Add Bodega shell aliases from `docs/05-maintenance-and-notes.md` to `~/.bashrc`.
   - Set up `uv`, `nvm`, Playwright, and `systemd --user` linger per `docs/04-dev-and-ai-projects.md`.

---

## Known Notes & Troubleshooting Context

- **Harmless BIOS Warning:** `Failed to parse event in TPM Final Events Log` at boot is a known harmless AMI BIOS quirk on Beelink N150 units.
- **Wi-Fi Stability:** If `wlo1` ever drops briefly under load, check `dmesg | grep iwlwifi` and consider adding `options iwlwifi power_save=0` in `/etc/modprobe.d/iwlwifi.conf`.
- **Duplicate `apt` Repo Warnings:** If `apt update` warns about targets configured multiple times, check `/etc/apt/sources.list` vs `/etc/apt/sources.list.d/` and remove duplicate entries.
