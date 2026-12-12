#!/usr/bin/env bash
# ==============================================================================
# Bodega - Debian 13 (Trixie) Home Server Bootstrap Script
# ==============================================================================
# Run this script AFTER:
#   1. Installing Debian 13 (Trixie) with XFCE and SSH Server
#   2. Copying your SSH public key to ~/.ssh/authorized_keys and verifying
#      passwordless key login works!
#
# Usage:
#   chmod +x scripts/bootstrap.sh
#   ./scripts/bootstrap.sh
# ==============================================================================

set -euo pipefail

LAN_SUBNET="${LAN_SUBNET:-192.168.1.0/24}"
TARGET_USER="${SUDO_USER:-$USER}"

echo "=================================================================="
echo " Bootstrapping Home Server for user: ${TARGET_USER}"
echo " Local LAN Subnet allowed in UFW:    ${LAN_SUBNET}"
echo "=================================================================="

# 1. Safety Check: Ensure an SSH authorized_keys file exists before hardening SSH
if [[ ! -s "/home/${TARGET_USER}/.ssh/authorized_keys" ]]; then
  echo "[!] WARNING: /home/${TARGET_USER}/.ssh/authorized_keys is missing or empty!"
  echo "    Please copy your SSH public key from your client machine first:"
  echo "    ssh-copy-id ${TARGET_USER}@<server-ip>"
  echo "    Aborting to prevent locking you out of SSH."
  exit 1
fi

echo "[1/7] Updating Debian packages and installing base utilities..."
sudo apt update && sudo apt upgrade -y
sudo apt install -y \
  ca-certificates curl gnupg ufw fail2ban unattended-upgrades apt-listchanges \
  git rsync tmux htop btop jq build-essential xvfb \
  firmware-intel-graphics intel-media-va-driver-non-free vainfo intel-gpu-tools \
  lm-sensors smartmontools

echo "[2/7] Disabling system sleep/suspend/hibernate targets..."
sudo systemctl mask sleep.target suspend.target hibernate.target hybrid-sleep.target

echo "[3/7] Configuring GPU hardware acceleration groups (video, render)..."
sudo usermod -aG video,render "${TARGET_USER}"

echo "[4/7] Installing Official Docker Engine & Compose Plugin..."
if ! command -v docker &> /dev/null; then
  sudo install -m 0755 -d /etc/apt/keyrings
  sudo curl -fsSL https://download.docker.com/linux/debian/gpg -o /etc/apt/keyrings/docker.asc
  sudo chmod a+r /etc/apt/keyrings/docker.asc

  echo \
    "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/debian \
    $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | \
    sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

  sudo apt update
  sudo apt install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
fi
sudo usermod -aG docker "${TARGET_USER}"

echo "[5/7] Creating /srv directory structure for Media, Photos, and Docker..."
sudo mkdir -p /srv/media/{movies,tv,music,books}
sudo mkdir -p /srv/photos
sudo mkdir -p /srv/docker/jellyfin/{config,cache} /srv/docker/{navidrome,immich-db}
sudo chown -R "${TARGET_USER}:${TARGET_USER}" /srv/media /srv/photos /srv/docker

echo "[6/7] Hardening OpenSSH (Key-only auth, disabling root & password login)..."
sudo tee /etc/ssh/sshd_config.d/99-hardening.conf > /dev/null << EOF
PermitRootLogin no
PasswordAuthentication no
KbdInteractiveAuthentication no
ChallengeResponseAuthentication no
PermitEmptyPasswords no
PubkeyAuthentication yes
AuthenticationMethods publickey
AllowUsers ${TARGET_USER}
MaxAuthTries 3
LoginGraceTime 30
ClientAliveInterval 300
ClientAliveCountMax 2
X11Forwarding no
EOF

sudo sshd -t
sudo systemctl reload ssh

echo "[7/7] Configuring Fail2Ban & UFW Firewall..."
sudo tee /etc/fail2ban/jail.local > /dev/null << 'EOF'
[DEFAULT]
bantime = 24h
findtime = 10m
maxretry = 3
backend = systemd

[sshd]
enabled = true
port = ssh
EOF
sudo systemctl enable --now fail2ban

sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw allow in on tailscale0 comment 'Allow all over Tailscale VPN'
sudo ufw allow from "${LAN_SUBNET}" to any port 22 proto tcp comment 'SSH LAN'
sudo ufw allow from "${LAN_SUBNET}" to any port 8096 proto tcp comment 'Jellyfin LAN'
sudo ufw allow from "${LAN_SUBNET}" to any port 4533 proto tcp comment 'Navidrome LAN'
sudo ufw allow from "${LAN_SUBNET}" to any port 2283 proto tcp comment 'Immich LAN'
sudo ufw --force enable

echo "=================================================================="
echo " Bootstrap Complete!"
echo " Next steps:"
echo "   1. Install Tailscale:  curl -fsSL https://tailscale.com/install.sh | sh && sudo tailscale up"
echo "   2. Check render GID:   getent group render"
echo "   3. Configure Docker:   cd docker && cp .env.example .env && nano .env"
echo "   4. Launch services:    docker compose up -d"
echo "=================================================================="
