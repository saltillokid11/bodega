# 01. OS Installation & BIOS Setup (Debian 13 + XFCE)

This guide covers preparing your server hardware and installing **Debian 13 (Trixie)** (`debian-13.8.0-amd64-netinst.iso`) with the **XFCE** desktop environment.

---

## 1. Before Wiping an Existing Windows Installation (Optional)

Most modern PCs that ship with Windows have their OEM license embedded directly into the motherboard's UEFI/BIOS firmware (MSDM table). If you ever reinstall Windows later, it will activate automatically.

However, if you want to verify or record the OEM key from Windows first, open PowerShell as Administrator:
```powershell
(Get-WmiObject -query 'select * from SoftwareLicensingService').OA3xOriginalProductKey
```

Also consider checking for any motherboard BIOS/UEFI firmware updates before installing Linux.

---

## 2. BIOS / UEFI Configuration

1. Turn on the machine and press your manufacturer's BIOS key (commonly **`F2`**, **`F10`**, **`F12`**, or **`Del`**) to enter the BIOS/UEFI Setup Utility.
2. Configure the following recommended server settings (exact menu names vary by manufacturer):
   - **Boot Options**:
     - Disable Fast Boot (optional, makes USB booting easier).
     - UEFI Boot Order: Put USB Drive at the top during installation.
   - **Secure Boot Configuration**:
     - **Secure Boot**: Debian supports Secure Boot out of the box, or you can disable it if you plan to load custom kernel modules.
   - **Virtualization / CPU Options**:
     - **Virtualization Technology (`VT-x` / `VT-d` on Intel, or `AMD-V` / `IOMMU` on AMD)**: **Enable** (Required for Docker / KVM).
   - **Power Management Options**:
     - **After Power Loss / AC Power Recovery**: Set to **Power On** (Crucial for a home server so it automatically boots back up after a power outage).
     - **Wake on LAN**: Enable (Allows waking the server remotely via magic packet if ever powered off).
   - **Integrated Graphics (Optional)**:
     - If using an integrated GPU for hardware video transcoding, leave iGPU enabled (dynamic allocation handles memory automatically).
3. Save changes and exit.

---

## 3. Creating the Debian 13 Bootable USB

1. Use the official **Debian 13 (Trixie) `amd64` netinst ISO** (`debian-13.8.0-amd64-netinst.iso`):
   - URL: `https://www.debian.org/distrib/netinst`
2. Flash the ISO to a USB flash drive using:
   - [BalenaEtcher](https://etcher.balena.io/), [Rufus](https://rufus.ie/), or [Ventoy](https://www.ventoy.net/).
3. Plug the USB into your server, power on, open your Boot Menu, and select your UEFI USB drive.

---

## 4. Debian 13 Installation Steps

1. **Installer Menu**: Select **Graphical Install** (or **Install**).
2. **Network**:
   - Connect via **Gigabit Ethernet** (strongly recommended for a home server over Wi-Fi for low latency and stability).
   - Hostname: `bodega` or `homeserver`
   - Domain name: `lan` or leave blank.
3. **Users & Passwords**:
   - **Root Password**: **Leave the root password blank!** When you leave the root password empty in the Debian installer, Debian disables direct root login and automatically adds your primary user account to the `sudo` group.
   - **User Account**: Create your primary user (e.g., `tanner`) with a strong password.
4. **Disk Partitioning**:
   - Choose **Guided - use entire disk** (Confirm you selected the intended primary SSD).
   - Choose **All files in one partition (recommended for new users)** — this gives maximum flexibility so `/home`, `/var/lib/docker`, and `/srv/media` all share the full drive space without hitting artificial partition limits.
   - Finish partitioning and write changes to disk.
5. **Software Selection (`tasksel`)**:
   Check **ONLY** the following boxes:
   - `[x]` **Debian desktop environment**
   - `[x]` **... Xfce** (Uncheck GNOME if checked by default!)
   - `[x]` **SSH server**
   - `[x]` **standard system utilities**
   *(Leave web server and print server unchecked).*
6. Complete installation, remove the USB drive, and reboot.

---

## 5. First-Boot Configuration

Log in either directly on XFCE or via local SSH (`ssh tanner@<local-ip>`), then perform these essential tweaks:

### A. Disable Sleep / Suspend / Hibernation
Because XFCE is a desktop environment, it may attempt to suspend the machine after inactivity when no monitor/mouse is active. Disable all sleep targets at the systemd level:

```bash
sudo systemctl mask sleep.target suspend.target hibernate.target hybrid-sleep.target
```

Also in XFCE (if logged into GUI):
- Open **Settings -> Power Manager** -> System tab -> Set inactivity sleep mode to **Never**.

### B. Toggle Graphical Boot On/Off (Optional Resource Saving)
XFCE is lightweight and only uses ~450MB of RAM, so you can easily leave it running 24/7. However, if you ever want the server to boot headless to a CLI prompt and only start XFCE when needed:

```bash
# Optional: Boot to text mode (saves ~400MB RAM when no monitor is attached)
sudo systemctl set-default multi-user.target

# To start the XFCE desktop at any time or revert back to GUI boot:
sudo systemctl start lightdm
sudo systemctl set-default graphical.target
```

### C. Access XFCE Desktop Remotely (Optional)
If the server is tucked away without a monitor and you want to access the XFCE desktop remotely from another computer:
```bash
sudo apt update && sudo apt install -y xrdp
sudo adduser xrdp ssl-cert
echo "xfce4-session" > ~/.xsession
sudo systemctl restart xrdp
```
You can then use any RDP client (Windows Remote Desktop, Remmina, Microsoft Remote Desktop on Mac) over your local LAN or Tailscale IP to get a full XFCE graphical session.

### D. Assign a Static Local IP
Either:
1. **(Recommended)** Log into your home router admin page and set a **DHCP Reservation** pinning your server's MAC address to a fixed IP (e.g., `192.168.1.100`).
2. Or configure a static IP in NetworkManager (`nmtui`).
