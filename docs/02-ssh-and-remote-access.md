# 02. Secure Remote SSH & Anywhere Access

Your goal is to **SSH in from any location** with **password authentication disabled**, while ensuring the server is completely protected from internet brute-force attacks and port scanners.

---

## Architecture: How to Safely SSH from Anywhere

> [!IMPORTANT]
> **Avoid Port Forwarding TCP Port 22 on Your Router if Possible.**
> Exposing port 22 directly to the public internet invites thousands of automated botnet scans per hour. Instead, we use a **Defense-in-Depth** approach combining **Tailscale (WireGuard mesh VPN)** + **Key-Only Hardened OpenSSH** + **UFW Firewall**.

### Why Tailscale + Hardened SSH?
1. **Zero Open Router Ports**: You don't need to configure port forwarding or Dynamic DNS (DDNS), and it works behind CGNAT.
2. **End-to-End Encrypted**: Built on WireGuard. Your server gets a stable private IP (`100.x.y.z`) and magic hostname (`prodesk`) accessible from your laptop or phone anywhere in the world (coffee shop Wi-Fi, cellular, office).
3. **Media & Dev Bonus**: Because Tailscale connects your devices directly, you can also access **Jellyfin (`http://prodesk:8096`)**, **Navidrome (`http://prodesk:4533`)**, **Immich (`http://prodesk:2283`)**, and **VS Code Remote-SSH** from anywhere without exposing those web services to the public internet!

---

## Step 1: Generate & Copy Your SSH Key (On Your Client Laptop/PC)

Before disabling passwords on the server, you **must** install your SSH public key and verify key-based login works.

1. On your **laptop/workstation** (not the home server), generate an `Ed25519` key if you don't already have one:
   ```bash
   ssh-keygen -t ed25519 -C "tanner@workstation"
   ```
2. Copy the public key to your home server's local IP:
   ```bash
   ssh-copy-id -i ~/.ssh/id_ed25519.pub tanner@<SERVER_LAN_IP>
   ```
3. **Test logging in** from a new terminal window:
   ```bash
   ssh tanner@<SERVER_LAN_IP>
   ```
   Confirm that it logs you in **without asking for your server account password**.

---

## Step 2: Harden the SSH Daemon (Disable Password Auth)

Instead of editing `/etc/ssh/sshd_config` directly (which can conflict during Debian package upgrades), create a drop-in hardening file in `/etc/ssh/sshd_config.d/99-hardening.conf`:

```bash
sudo tee /etc/ssh/sshd_config.d/99-hardening.conf > /dev/null << 'EOF'
# Disable root login completely
PermitRootLogin no

# Disable all password and keyboard-interactive authentication
PasswordAuthentication no
KbdInteractiveAuthentication no
ChallengeResponseAuthentication no
PermitEmptyPasswords no

# Enable public key authentication only
PubkeyAuthentication yes
AuthenticationMethods publickey

# Restrict SSH access to specific user(s)
AllowUsers tanner

# Security limits
MaxAuthTries 3
LoginGraceTime 30
ClientAliveInterval 300
ClientAliveCountMax 2

# Disable unused forwarding unless needed
X11Forwarding no
EOF
```

### Validate and Reload SSH
> [!CAUTION]
> **Do NOT close your current SSH session** until you have tested logging in from a **second** terminal window!

```bash
# Test configuration syntax
sudo sshd -t

# Restart SSH service
sudo systemctl restart ssh
```

Open a **new terminal** on your client machine and test:
1. `ssh tanner@<SERVER_LAN_IP>` -> Should succeed using your SSH key.
2. `ssh -o PubkeyAuthentication=no tanner@<SERVER_LAN_IP>` -> Should immediately fail with `Permission denied (publickey)`.

---

## Step 3: Install Tailscale for Anywhere Access

1. On the **home server**, install Tailscale via the official installer script:
   ```bash
   curl -fsSL https://tailscale.com/install.sh | sh
   ```
2. Bring up Tailscale (and optionally enable Tailscale SSH and subnet routing):
   ```bash
   sudo tailscale up
   ```
3. Open the authentication URL printed in the terminal and sign in to your Tailscale account.
4. Check your server's Tailscale IPv4 address:
   ```bash
   tailscale ip -4
   ```
5. Install the **Tailscale client** on your laptop and phone (iOS/Android) and log in to the same account.
6. In the [Tailscale Admin Console](https://login.tailscale.com/admin/machines):
   - Disable **Key Expiry** on the home server node so it never disconnects unattended.
   - Verify **MagicDNS** is enabled so you can simply run `ssh tanner@homeserver` from anywhere.

---

## Step 4: Configure UFW Firewall & Fail2Ban

Lock down the network interfaces so only your local home LAN (`192.168.x.0/24`) and your Tailscale interface (`tailscale0`) can communicate with the server.

### Configure UFW
```bash
sudo apt update && sudo apt install -y ufw fail2ban

# Default policies
sudo ufw default deny incoming
sudo ufw default allow outgoing

# Allow ALL traffic over encrypted Tailscale VPN interface
sudo ufw allow in on tailscale0

# Allow SSH from local LAN (adjust 192.168.1.0/24 to match your home router subnet)
sudo ufw allow from 192.168.1.0/24 to any port 22 proto tcp comment 'SSH from Local LAN'

# Allow Media Services from Local LAN
sudo ufw allow from 192.168.1.0/24 to any port 8096 proto tcp comment 'Jellyfin HTTP LAN'
sudo ufw allow from 192.168.1.0/24 to any port 4533 proto tcp comment 'Navidrome Music LAN'
sudo ufw allow from 192.168.1.0/24 to any port 2283 proto tcp comment 'Immich Photos LAN'
sudo ufw allow from 192.168.1.0/24 to any port 3389 proto tcp comment 'XRDP XFCE LAN'

# Enable UFW
sudo ufw enable
sudo ufw status verbose
```

### Configure Fail2Ban (Additional Brute-Force Protection)
Even with key-only SSH, Fail2Ban bans any IP that repeatedly fails handshakes:
```bash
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
sudo fail2ban-client status sshd
```

---

## Step 5: Automatic Security Updates

Keep your Debian server patched automatically against security vulnerabilities:

```bash
sudo apt install -y unattended-upgrades apt-listchanges
sudo dpkg-reconfigure -plow unattended-upgrades
```

---

## Step 6: Convenient Client `~/.ssh/config`

On your **laptop/desktop**, add this entry to `~/.ssh/config`:

```ssh-config
# Use anywhere via Tailscale MagicDNS or Tailscale IP
Host homeserver
    HostName homeserver
    User tanner
    IdentityFile ~/.ssh/id_ed25519
    ServerAliveInterval 60

# Direct LAN connection when at home
Host homeserver-lan
    HostName 192.168.1.100
    User tanner
    IdentityFile ~/.ssh/id_ed25519
```

Now from anywhere in the world, you can just type:
```bash
ssh homeserver
```
