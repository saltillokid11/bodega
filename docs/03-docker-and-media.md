# 03. Docker, Intel QuickSync & Media Stack (Jellyfin, Music, Comics, Photos)

This guide covers setting up **Docker Engine**, enabling **hardware-accelerated video transcoding** (Intel QuickSync / VA-API), and launching your media containers:
- **Jellyfin** (Movies, TV Shows, & Optionally Music/Live TV)
- **Navidrome** (Dedicated Spotify/Subsonic-like Music Server)
- **Komga** (Self-hosted Comics, Manga & Ebook Server — `cbz`, `cbr`, `pdf`, `epub`, OPDS)
- **Immich** (Self-hosted Google Photos replacement with local AI search & mobile auto-backup)

---

## 1. Install Official Docker Engine & Compose Plugin

Run the official Docker repository installation on Debian 12:

```bash
# 1. Install prerequisites
sudo apt update
sudo apt install -y ca-certificates curl gnupg

# 2. Add Docker's official GPG key
sudo install -m 0755 -d /etc/apt/keyrings
sudo curl -fsSL https://download.docker.com/linux/debian/gpg -o /etc/apt/keyrings/docker.asc
sudo chmod a+r /etc/apt/keyrings/docker.asc

# 3. Add the repository to Apt sources
echo \
  "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/debian \
  $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | \
  sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

# 4. Install Docker Engine and Docker Compose plugin
sudo apt update
sudo apt install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

# 5. Allow your user to run Docker without sudo
sudo usermod -aG docker $USER
newgrp docker
```

---

## 2. Hardware Transcoding Setup (Intel QuickSync / VA-API)

Most modern Intel CPUs (6th Gen and newer, including Intel N100 and Core i-series) include an integrated GPU with **Intel QuickSync**, which offloads video decoding/encoding in Jellyfin and Immich from the CPU to the dedicated media engine—keeping CPU usage low during playback.

*(If your server does not have an Intel iGPU, you can skip this section and remove the `/dev/dri` device mappings from `docker/docker-compose.yml`, or configure your AMD/NVIDIA GPU instead.)*

### Verify `/dev/dri` and Install VA-API Drivers on Host
```bash
# Install Intel VA-API drivers and GPU monitoring tools on the Debian host
sudo apt install -y intel-media-va-driver-non-free vainfo intel-gpu-tools

# Add your user to the video and render groups
sudo usermod -aG video,render $USER

# Check that renderD128 exists and note the GID of the 'render' group
ls -l /dev/dri
getent group render
```
You should see `/dev/dri/card0` and `/dev/dri/renderD128`, and `getent group render` will output a group ID (usually `105`, `107`, or `993` on Debian 12). Put this `RENDER_GROUP_ID` in `docker/.env`.

---

## 3. Recommended Directory Layout

Create a clean, unified storage hierarchy under `/srv`:

```bash
sudo mkdir -p /srv/media/{movies,tv,music,books}
sudo mkdir -p /srv/photos
sudo mkdir -p /srv/docker/{jellyfin,navidrome,komga,immich-db}
sudo chown -R $USER:$USER /srv/media /srv/photos /srv/docker
```

```text
/srv/
├── docker/                  # Persistent container configuration & databases
│   ├── jellyfin/
│   │   ├── config/
│   │   └── cache/
│   ├── navidrome/
│   ├── komga/
│   └── immich-db/
├── media/                   # Media library files
│   ├── movies/
│   ├── tv/
│   └── music/
└── photos/                  # Immich photo and video library
```

> [!TIP]
> **Future Storage Expansion**: If your primary SSD fills up later, you can add a second internal drive or external USB 3.0+ drive and mount it cleanly to `/srv/media` or `/srv/photos`.

---

## 4. Launching the Stack (`docker/docker-compose.yml`)

1. Copy the template environment file:
   ```bash
   cd ~/dev/homeserver/docker
   cp .env.example .env
   ```
2. Edit `.env` to match your user's `PUID` (`id -u`), `PGID` (`id -g`), `RENDER_GID` (`getent group render | cut -d: -f3`), and a strong database password for Immich.
3. Start the services:
   ```bash
   docker compose up -d
   ```

---

## 5. Post-Launch Configuration inside Each App

### A. Jellyfin (`http://<SERVER_IP>:8096`)
1. Complete the initial wizard and add your media libraries (`/data/movies`, `/data/tv`, `/data/music`).
2. **Enable Intel QuickSync Hardware Acceleration**:
   - Go to **Dashboard -> Playback -> Transcoding**.
   - Set **Hardware acceleration** to **Intel QuickSync (QSV)** (or **Video Acceleration API (VAAPI)** with `/dev/dri/renderD128`).
   - Check the hardware decoding boxes supported by your GPU (e.g., `H264`, `HEVC`, `MPEG2`, `VP8`, `VP9`, `HEVC 10bit`, `VP9 10bit`; check `AV1` only if your GPU supports hardware AV1 decode).
   - Enable **Hardware encoding** and **Enable Tone Mapping** (for 4K HDR to 1080p SDR playback).
   - Click **Save**.
3. While playing a transcoded video, test GPU usage on the host via:
   ```bash
   sudo intel_gpu_top
   ```

### B. Navidrome Music Server (`http://<SERVER_IP>:4533`)
1. Open `http://<SERVER_IP>:4533` and create your admin account.
2. Drop any FLAC, MP3, or M4A music folders into `/srv/media/music` — Navidrome automatically scans tags and album art in seconds.
3. **Mobile Apps**: Connect from iOS/Android using any Subsonic-compatible app over Tailscale:
   - **Symfonium** (Android - best in class)
   - **Amperfy** or **play:Sub** (iOS)
   - **Supersonic** or **Feishin** (Desktop Linux/Mac/Windows)

### C. Immich Photo Server (`http://<SERVER_IP>:2283`)
1. Open `http://<SERVER_IP>:2283` and register your admin account.
2. Install the **Immich Mobile App** (iOS / Android).
3. Set the Server Endpoint URL to `http://<TAILSCALE_IP>:2283/api` (or local LAN IP) and enable automatic background camera roll backup.
4. Immich's machine learning container will run locally on your server to index faces and allow natural language CLIP search (e.g., *"dog on the beach at sunset"*).

### D. Komga Comics & Ebooks Server (`http://<SERVER_IP>:25600`)
1. Open `http://<SERVER_IP>:25600` and create your admin account.
2. Add a library pointing to `/data/comics` (mapped from your host comics folder, e.g., `/mnt/t2/COMICS`).
3. **Folder Structure:** Place each comic run or book series in its own subfolder (e.g., `Series Name (Year)/issue001.cbz`) — Komga treats every folder containing files as a distinct Series. Use **Collections** in the Komga UI to group related runs together.
4. **Mobile & Reader Apps:** Connect over Tailscale or LAN using:
   - **Panels** (iOS/iPadOS — native Komga integration for `cbz`/`cbr`/`pdf`, offline downloads & progress sync)
   - **Tachimanga** (iOS) or **Mihon** (Android)
   - **OPDS Apps** (e.g., Cantook, MapleRead) via `http://<SERVER_IP>:25600/opds/v1.2/catalog`
   - **Web / Safari PWA** (supports `cbz`, `cbr`, `pdf`, and `epub` natively)
