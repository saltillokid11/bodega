# Home Server Setup & Documentation (`HP ProDesk 600 G3 Mini`)

Welcome to the central repository for configuring, maintaining, and documenting the home server.

---

## Hardware Specifications

| Component | Specification | Notes |
| :--- | :--- | :--- |
| **Model** | HP ProDesk 600 G3 Mini Desktop | Ultra-compact form factor (1L PC), low idle power (~7-12W) |
| **Processor** | Intel Core i5-7500T (Kaby Lake) | 4 Cores / 4 Threads, 2.70 GHz base (3.30 GHz boost), 35W TDP |
| **Graphics** | Intel HD Graphics 630 | Supports hardware QuickSync (`i965` / `iHD`) for HEVC 10-bit & H.264 transcoding |
| **Memory** | 16 GB DDR4 SODIMM | Ample for Debian + XFCE + Docker containers + Dev workloads |
| **Storage** | 1 TB SSD | Fast boot, OS, Docker volumes, and primary media/photo cache |
| **Pre-installed OS** | Windows 10 Pro | Replaced by **Debian 13 (Trixie) with XFCE** |

---

## Core Goals

1. **OS & Desktop Environment**: Clean Debian 13 (Trixie) installation with a lightweight XFCE desktop environment (on-demand GUI / headless capability).
2. **Secure Anywhere-Access**:
   - Hardened OpenSSH server (key-only authentication, root login disabled, password auth disabled).
   - **Tailscale VPN** for zero-trust remote access from anywhere in the world without exposing ports on the home router.
   - UFW Firewall & Fail2Ban intrusion prevention.
3. **Media & Self-Hosted Stack (Docker)**:
   - **Jellyfin**: Movies & TV shows with Intel HD 630 QuickSync hardware acceleration (`/dev/dri`).
   - **Navidrome**: Lightweight, fast music streaming server (Subsonic-compatible).
   - **Immich**: Self-hosted Google Photos replacement with AI facial/object recognition.
4. **Development & Automation Hub**:
   - Always-on environment for **Playwright** browser automation & scraping.
   - Hosting and running **AI projects**, LLM API agents, cron jobs, and local web apps.

---

## Repository Structure

```text
homeserver/
├── README.md                          # Hardware specs, roadmap, and quick links
├── .gitignore                         # Prevents committing secrets (.env, keys, data)
├── docs/
│   ├── 01-os-installation.md          # BIOS prep, Debian 12 + XFCE install, power settings
│   ├── 02-ssh-and-remote-access.md    # SSH key setup, sshd hardening, Tailscale VPN, UFW
│   ├── 03-docker-and-media.md         # Docker setup, QuickSync GPU passthrough, media stack
│   ├── 04-dev-and-ai-projects.md      # Python/Node setup, Playwright headless, AI workloads
│   └── 05-maintenance-and-notes.md    # Backups, troubleshooting, cheat sheets, network notes
├── docker/
│   ├── .env.example                   # Template environment variables for Docker Compose
│   └── docker-compose.yml             # Unified or modular stack (Jellyfin, Navidrome, Immich)
└── scripts/
    └── bootstrap.sh                   # Post-install automation script for packages & hardening
```

---

## Setup Checklist

- [ ] **Phase 1: Hardware & BIOS Prep**
  - [ ] Back up Windows 10 OEM key (if needed, usually embedded in BIOS ACPI table)
  - [ ] Update BIOS and configure "After Power Loss -> Power On"
  - [ ] Flash Debian 13 Netinst ISO (`debian-13.8.0-amd64-netinst.iso`) onto USB via Ventoy or BalenaEtcher
- [ ] **Phase 2: OS Installation ([01-os-installation.md](docs/01-os-installation.md))**
  - [ ] Install Debian 13 with `XFCE`, `SSH server`, and `standard system utilities`
  - [ ] Configure sudo user, static local IP, and disable system sleep/suspend
- [ ] **Phase 3: Security & Remote SSH ([02-ssh-and-remote-access.md](docs/02-ssh-and-remote-access.md))**
  - [ ] Copy Ed25519 SSH public key from client laptop/desktop
  - [ ] Disable SSH password authentication and root login
  - [ ] Install and authenticate **Tailscale** for secure off-network SSH and media access
  - [ ] Enable UFW firewall and Fail2Ban
- [ ] **Phase 4: Docker & Media Server ([03-docker-and-media.md](docs/03-docker-and-media.md))**
  - [ ] Install Docker Engine & Docker Compose plugin
  - [ ] Verify Intel HD 630 QuickSync (`/dev/dri/renderD128`) permissions
  - [ ] Create `/srv/media` and `/srv/docker` directories
  - [ ] Launch Jellyfin, Navidrome, and Immich containers
- [ ] **Phase 5: Coding, Playwright & AI Environment ([04-dev-and-ai-projects.md](docs/04-dev-and-ai-projects.md))**
  - [ ] Set up VS Code Remote-SSH / Antigravity remote workspace
  - [ ] Install Node.js (`nvm`), Python (`uv`), and Playwright system dependencies
  - [ ] Configure systemd services or Docker containers for background coding projects
