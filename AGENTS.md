---
description: Workspace rules for maintaining the Bodega home server repo and tracking all host environment changes.
---

# Bodega Workspace Rules

## 1. Track All Host & Environment Changes
Whenever you make a change to the `bodega` Linux host — or give the user commands that change the host and they confirm completion — you MUST update [`docs/environment-config.md`](docs/environment-config.md) in the same turn or before finishing:

- **Packages & repos:** APT packages, third-party `/etc/apt/sources.list.d/*` repos, Flatpak apps, or runtimes (`uv`, `nvm`, Playwright, etc.).
- **System configs:** Edits under `/etc/` (`fstab`, `sshd_config.d`, `fail2ban`, `NetworkManager`, `modprobe.d`, etc.), `systemd` units/masks, UFW rules, or `~/.ssh/config`.
- **Storage & mounts:** New drives, UUIDs, mount points, `/srv` directory or permission changes, and Docker volume bindings.
- **Services & Docker:** Added/removed containers, exposed ports, or non-secret `docker/.env` structure changes.
- **Change Log:** Append a concise dated bullet under the **Change Log** section of `docs/environment-config.md`.

## 2. Keep Progress & Cheat Sheet in Sync
- When a setup milestone is completed or a new pending task is introduced, update [`PROGRESS.md`](PROGRESS.md) and the checklist in [`README.md`](README.md).
- When adding new services, scripts, or recurring maintenance commands, add them to [`docs/cheatsheet.md`](docs/cheatsheet.md).

## 3. Keep Secrets Out of Git
- Never write passwords, API tokens, private SSH keys, or `.env` secrets into any tracked file (`docs/environment-config.md`, `PROGRESS.md`, `README.md`, etc.). Redact sensitive values (e.g., `DB_PASSWORD=<redacted>`).
- Verify `docker/.env` and any key files remain untracked before committing.

## 4. External Drive Roles & Pictures Backup Rule
- **Toshiba EXT (`/mnt/toshiba`):** Primary drive for `PICTURES` (mounted into Immich) and `DOCUMENTS` / personal files.
- **Seagate T2 (`/mnt/t2`):** Primary drive for Movies (`VIDEOS`) & `MUSIC`, plus a **synced backup copy of photos**.
- **Two-drive sync scope:** Keep **your photos (`PICTURES`)** and **Taty's photos (`TATY FILES` photos)** in sync between `/mnt/toshiba` and `/mnt/t2`. **NEVER delete these from one drive just because they also exist on the other.**
- **Toshiba-only exception:** **Luis's photos (`PICTURES/Luis Fotos`)** can stay on `/mnt/toshiba` only (do not need to be mirrored on `/mnt/t2`).
- Deduplicating **within** a `PICTURES` folder itself (removing intra-folder duplicates) is allowed—afterward, sync the two drives so both stay identical.
