<div align="center">
  <img src="assets/bodega-logo.svg" alt="Bodega Home Server Logo" width="144" height="144" />

  <h1>Bodega</h1>

  <p>
    <strong>Your cozy, always-on home server — stocked with self-hosted media, photos, music, secure remote access, and a 24/7 dev &amp; AI workbench.</strong>
  </p>

  <p>
    <em>Named after the Spanish word for a neighborhood corner store &amp; storeroom: everything you need, neatly shelved and ready whenever you want it.</em>
  </p>

  <p>
    <a href="#whats-included">What's Included</a> •
    <a href="#quick-start">Quick Start</a> •
    <a href="#step-by-step-setup-guide">Setup Guide</a> •
    <a href="#handy-shell-aliases">Aliases</a> •
    <a href="#hardware-requirements">Hardware</a> •
    <a href="#repository-structure">Repo Layout</a>
  </p>
</div>

---

## What's Included

**Bodega** turns a low-power mini PC running **Debian 13 (Trixie)** into a private, zero-port-forwarding home server you can reach safely from anywhere.

| Category | Tools & Services | What It Does |
| :--- | :--- | :--- |
| **OS & Desktop** | Debian 13 (Trixie) + XFCE | Stable Linux base with a lightweight GUI (run headless or connect remotely via XRDP) |
| **Movies & TV** | [Jellyfin](https://jellyfin.org/) (`:8096`) | Self-hosted media streaming with Intel QuickSync hardware transcoding |
| **Music** | [Navidrome](https://www.navidrome.org/) (`:4533`) | Fast, lightweight Subsonic-compatible music streaming server |
| **Comics & Ebooks** | [Komga](https://komga.org/) (`:25600`) | Self-hosted comics, manga & ebook server (`cbz`, `cbr`, `pdf`, `epub`, OPDS) |
| **Photos & Videos** | [Immich](https://immich.app/) (`:2283`) | Self-hosted Google Photos replacement with mobile auto-backup & local AI search |
| **Remote Access** | [Tailscale](https://tailscale.com/) + Hardened OpenSSH | Encrypted WireGuard mesh VPN & key-only SSH — **no router port forwarding required** |
| **Security** | UFW + Fail2Ban + Unattended Upgrades | LAN/Tailscale-only firewall, brute-force protection, and automatic security patches |
| **Dev & AI Hub** | `uv`, `nvm`, Playwright, `systemd` | Always-on workbench for browser automation, AI agents, cron jobs, and side projects |

---

## Quick Start

Already have **Debian 13** installed with OpenSSH? Here is the fast path to get Bodega up and running:

> [!IMPORTANT]
> **Copy your SSH public key before running `bootstrap.sh`.**
> The bootstrap script disables SSH password login and root login. It includes a safety check that aborts if `~/.ssh/authorized_keys` is missing, so you won't lock yourself out.

### 1. Copy your SSH key from your laptop/workstation
```bash
ssh-copy-id -i ~/.ssh/id_ed25519.pub <user>@<server-lan-ip>
```
Verify you can log in without a password (`ssh <user>@<server-lan-ip>`).

### 2. Clone this repo on your server & run the bootstrap script
```bash
git clone https://github.com/saltillokid11/bodega.git
cd bodega

chmod +x scripts/bootstrap.sh
# Optional: override LAN_SUBNET if your home router doesn't use 192.168.1.0/24
LAN_SUBNET=192.168.1.0/24 ./scripts/bootstrap.sh
```
This installs base utilities, Intel VA-API drivers, Docker Engine + Compose, creates `/srv/{media,photos,docker}`, hardens OpenSSH, and configures UFW + Fail2Ban.

> [!TIP]
> Log out and back in (or run `newgrp docker`) after `bootstrap.sh` finishes so your user picks up the new `docker`, `video`, and `render` group memberships.

### 3. Connect Tailscale for anywhere access
```bash
curl -fsSL https://tailscale.com/install.sh | sh
sudo tailscale up
```
Follow the login link, then disable **Key Expiry** for the server in the [Tailscale Admin Console](https://login.tailscale.com/admin/machines).

### 4. Configure and launch the Docker stack
```bash
cd docker
cp .env.example .env
```
Check your user and GPU render group IDs:
```bash
id -u && id -g
getent group render | cut -d: -f3
```
Edit `docker/.env` with your `PUID`, `PGID`, `RENDER_GID`, `TZ`, and a strong `DB_PASSWORD` for Immich, then start everything:
```bash
docker compose up -d
```

### 5. Open your services
Once containers are healthy, visit them from your local network or over Tailscale:

| Service | URL | Notes |
| :--- | :--- | :--- |
| **Jellyfin** | `http://<server-ip>:8096` | Enable Intel QuickSync (QSV/VAAPI) in *Dashboard → Playback → Transcoding* |
| **Navidrome** | `http://<server-ip>:4533` | Drop music files into `/mnt/t2/MUSIC` |
| **Komga** | `http://<server-ip>:25600` | Drop comics/ebooks into `/mnt/t2/COMICS` (connect via Panels or OPDS) |
| **Immich** | `http://<server-ip>:2283` | Point the Immich mobile app at `http://<tailscale-ip>:2283/api` |

---

## Step-by-Step Setup Guide

Setting up from scratch? Follow the guides in [`docs/`](docs/) in order:

| Step | Guide | What You'll Configure |
| :--- | :--- | :--- |
| **01** | [OS Installation & BIOS Setup](docs/01-os-installation.md) | BIOS power-recovery settings, Debian 13 + XFCE install, disabling sleep, static LAN IP |
| **02** | [SSH & Secure Remote Access](docs/02-ssh-and-remote-access.md) | Ed25519 SSH keys, `sshd` hardening, Tailscale VPN, UFW firewall, Fail2Ban |
| **03** | [Docker, QuickSync & Media Stack](docs/03-docker-and-media.md) | Docker Engine, Intel HD Graphics GPU passthrough, `/srv` layout, Jellyfin/Navidrome/Immich |
| **04** | [Dev, Playwright & AI Projects](docs/04-dev-and-ai-projects.md) | Remote-SSH workflow, Python (`uv`), Node.js (`nvm`), Playwright, Ollama/LLM agents, `systemd` services |
| **05** | [Maintenance, Backups & Notes](docs/05-maintenance-and-notes.md) | Shell aliases, everyday Docker & hardware commands, thermal/SMART checks, backup strategy |
| **Ref** | [Operations & Scripts Cheat Sheet](docs/cheatsheet.md) | Current setup progress (done vs. pending) and copy-paste command cheat sheet |
| **Env** | [Host Environment & Config Log](docs/environment-config.md) | Complete log of OS packages, system configs, mounts, firewall rules, and host changes for debugging |

<details>
<summary><strong>Interactive Setup Checklist</strong> (click to expand)</summary>

- [x] **Phase 1: Hardware & BIOS Prep**
  - [x] Back up OEM Windows key if needed
  - [x] Enable Virtualization (`VT-x`/`VT-d`) and set **After Power Loss → Power On** in BIOS
  - [x] Flash the Debian 13 `amd64` Netinst ISO to USB (Ventoy, Rufus, or BalenaEtcher)
- [x] **Phase 2: OS Installation** ([`docs/01-os-installation.md`](docs/01-os-installation.md))
  - [x] Install Debian 13 with `XFCE`, `SSH server`, and `standard system utilities`
  - [x] Leave root password blank (enables `sudo` for your user), assign a static local IP, and mask sleep/suspend
- [x] **Phase 3: Security & Remote Access** ([`docs/02-ssh-and-remote-access.md`](docs/02-ssh-and-remote-access.md))
  - [x] Copy Ed25519 SSH public key and verify passwordless login
  - [x] Harden OpenSSH (disable password & root login)
  - [x] Install and authenticate Tailscale, enable UFW & Fail2Ban
  - [ ] Disable Tailscale Key Expiry for `bodega` in the Tailscale Admin Console *(verify)*
- [ ] **Phase 4: Docker & Media Stack** ([`docs/03-docker-and-media.md`](docs/03-docker-and-media.md))
  - [x] Install Docker Engine & Compose plugin
  - [x] Verify `/dev/dri/renderD128` permissions and set `RENDER_GID` in `docker/.env`
  - [x] Launch Jellyfin, Navidrome, Komga, and Immich with `docker compose up -d`
  - [x] Complete Immich web & mobile app setup over Tailscale
  - [ ] Complete Jellyfin setup wizard, media libraries, and Intel QuickSync transcoding
  - [ ] Complete Komga setup (admin account & `/data/comics` library)
  - [x] Complete Navidrome music library setup (`/mnt/t2/MUSIC` via `beets`)
- [ ] **Phase 5: Dev & AI Workbench** ([`docs/04-dev-and-ai-projects.md`](docs/04-dev-and-ai-projects.md))
  - [ ] Configure Remote-SSH from your editor (VS Code / Cursor / Antigravity)
  - [ ] Install `uv`, `nvm`, and Playwright dependencies
  - [ ] Set up `systemd --user` services with `loginctl enable-linger` for 24/7 background apps
- [ ] **Phase 6: Operations & Backups** ([`docs/05-maintenance-and-notes.md`](docs/05-maintenance-and-notes.md))
  - [ ] Add shell aliases to `~/.bashrc`
  - [ ] Set up backups for `/srv/photos` and `/srv/docker`

</details>

---

## Handy Shell Aliases

Add quick shortcuts to your `~/.bashrc` (or `~/.zshrc`) so you can check, start, stop, or inspect any service from anywhere without typing full `docker compose` or `systemctl` commands:

```bash
# Point to where you cloned this repo
export BODEGA_COMPOSE="$HOME/bodega/docker/docker-compose.yml"

# Full stack
alias bodegastatus='docker compose -f "$BODEGA_COMPOSE" ps'
alias bodegastart='docker compose -f "$BODEGA_COMPOSE" up -d'
alias bodegastop='docker compose -f "$BODEGA_COMPOSE" stop'

# Jellyfin
alias jellystatus='docker compose -f "$BODEGA_COMPOSE" ps jellyfin'
alias jellystart='docker compose -f "$BODEGA_COMPOSE" up -d jellyfin'
alias jellystop='docker compose -f "$BODEGA_COMPOSE" stop jellyfin'
alias jellyrestart='docker compose -f "$BODEGA_COMPOSE" restart jellyfin'
alias jellylogs='docker compose -f "$BODEGA_COMPOSE" logs -f jellyfin'

# Navidrome
alias navistatus='docker compose -f "$BODEGA_COMPOSE" ps navidrome'
alias navistart='docker compose -f "$BODEGA_COMPOSE" up -d navidrome'
alias navistop='docker compose -f "$BODEGA_COMPOSE" stop navidrome'

# Komga
alias komgastatus='docker compose -f "$BODEGA_COMPOSE" ps komga'
alias komgastart='docker compose -f "$BODEGA_COMPOSE" up -d komga'
alias komgastop='docker compose -f "$BODEGA_COMPOSE" stop komga'

# Immich
alias immichstatus='docker compose -f "$BODEGA_COMPOSE" ps immich-server immich-machine-learning immich-redis immich-postgres'
alias immichstart='docker compose -f "$BODEGA_COMPOSE" up -d immich-server immich-machine-learning immich-redis immich-postgres'
alias immichstop='docker compose -f "$BODEGA_COMPOSE" stop immich-server immich-machine-learning immich-redis immich-postgres'

# SSH & Tailscale
alias sshstatus='sudo systemctl status ssh --no-pager'
alias sshstart='sudo systemctl start ssh'
alias sshstop='sudo systemctl stop ssh'
alias sshrestart='sudo systemctl restart ssh'
alias tsstatus='tailscale status'
```

Reload your shell to activate them:
```bash
source ~/.bashrc
```

> [!CAUTION]
> Avoid running `sshstop` while connected over a remote SSH session unless you have physical/console access to start it back up.

See [`docs/05-maintenance-and-notes.md`](docs/05-maintenance-and-notes.md#3-handy-shell-aliases-bashrc) for the full set of aliases (including logs, updates, UFW, and Fail2Ban).

---

## Hardware Requirements

**Bodega** is hardware-agnostic and runs on almost any x86-64 mini PC, spare desktop, or recycled laptop (Intel N100/NUC, Lenovo ThinkCentre Tiny, Dell OptiPlex Micro, custom build, etc.).

| Component | Recommended Minimum | Notes |
| :--- | :--- | :--- |
| **CPU** | 4-core x86-64 processor | Low-power desktop or mobile CPUs keep idle draw and fan noise minimal |
| **Memory** | 8 GB RAM (16 GB+ recommended) | 16 GB gives comfortable headroom for Immich ML, Docker containers, and dev/AI workloads |
| **Storage** | 256 GB+ SSD (1 TB+ recommended) | SSD for OS, Docker databases, and media/photo storage; easily expandable via internal or USB drives |
| **Network** | Gigabit Ethernet | Strongly recommended over Wi-Fi for stable streaming and remote access |
| **GPU (Optional)** | Intel iGPU with QuickSync (or VA-API) | Offloads Jellyfin/Immich video transcoding; if your machine doesn't use `/dev/dri`, remove the `devices` block in [`docker/docker-compose.yml`](docker/docker-compose.yml) |

---

## Repository Structure

```text
bodega/
├── assets/
│   └── bodega-logo.svg                # Bodega project logo
├── docker/
│   ├── .env.example                   # Environment variable template (copy to .env)
│   └── docker-compose.yml             # Jellyfin, Navidrome, Komga, and Immich stack
├── docs/
│   ├── 01-os-installation.md          # BIOS prep, Debian 13 + XFCE install, power settings
│   ├── 02-ssh-and-remote-access.md    # SSH keys, sshd hardening, Tailscale VPN, UFW & Fail2Ban
│   ├── 03-docker-and-media.md         # Docker Engine, QuickSync GPU passthrough, media stack
│   ├── 04-dev-and-ai-projects.md      # Python/Node setup, Playwright, AI workloads, systemd
│   ├── 05-maintenance-and-notes.md    # Operations cheat sheet, hardware monitoring, backups
│   ├── cheatsheet.md                  # Setup progress tracker & quick command cheat sheet
│   └── environment-config.md          # Host OS packages, system configs, mounts & change log
├── scripts/
│   └── bootstrap.sh                   # Automated post-install packages, Docker & security hardening
├── .gitignore                         # Keeps .env files, SSH keys, and runtime data out of Git
└── README.md                          # You are here
```

---

## Security & Customization Notes

- **Secrets stay local:** `.gitignore` ignores `.env`, `*.key`, `*.pem`, SSH keys, and Docker volume directories so you can safely fork or customize this repo.
- **No exposed ports:** UFW defaults to `deny incoming` and only permits traffic from your local `LAN_SUBNET` and the encrypted `tailscale0` interface.
- **Personalize before running:** Review `LAN_SUBNET` in [`scripts/bootstrap.sh`](scripts/bootstrap.sh) and update all placeholder values in `docker/.env` (especially `DB_PASSWORD`) before starting your stack.
