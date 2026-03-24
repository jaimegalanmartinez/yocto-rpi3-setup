# Yocto Embedded Linux — Raspberry Pi 3B 64-bit

Reproducible Yocto build scripts for Raspberry Pi 3B 64-bit (scarthgap 5.0).

Three focused scripts to set up, build, and flash a custom embedded Linux image — with systemd, WiFi, Bluetooth, SSH, and sstate caching out of the box. Radios are unblocked at first boot with no manual intervention.

![Yocto](https://img.shields.io/badge/Yocto-Scarthgap_5.0-blue?style=flat-square&logo=linux)
![RPi](https://img.shields.io/badge/Raspberry_Pi-3B_64bit-C51A4A?style=flat-square&logo=raspberrypi)
![Arch](https://img.shields.io/badge/Arch-aarch64-green?style=flat-square&logo=arm)
![Kernel](https://img.shields.io/badge/Kernel-Linux_6.6.x-FCC624?style=flat-square&logo=linux&logoColor=black)
![Systemd](https://img.shields.io/badge/Init-systemd-black?style=flat-square&logo=systemd)
![Shell](https://img.shields.io/badge/Shell-Bash-4EAA25?style=flat-square&logo=gnubash&logoColor=white)
![Embedded Linux](https://img.shields.io/badge/Embedded-Linux-FCC624?style=flat-square&logo=linux&logoColor=black)
![License](https://img.shields.io/badge/License-MIT-yellow?style=flat-square)

---

## Requirements

| Requirement | Version |
|-------------|---------|
| OS | Ubuntu 22.04 / 24.04 |
| Disk | ~50GB free |
| RAM | 8GB minimum, 16GB recommended |
| Python | 3.8+ |
| Git | 2.x |

---

## Scripts

| Script | Purpose | Run |
|--------|---------|-----|
| `setup-yocto-rpi3.sh` | One-time environment setup | Once per machine |
| `build-yocto-rpi3-image.sh` | Configure and build image | Each build |
| `flash-rpi3-image.sh` | Flash image to SD card | Each flash |

---

## Quickstart

### 1. Clone
```bash
git clone https://github.com/jaimegalanmartinez/yocto-rpi3-setup
cd yocto-rpi3-setup
chmod +x *.sh
```

### 2. Setup — run once
```bash
./setup-yocto-rpi3.sh
```

This will:
- Install all Yocto dependencies
- Fix AppArmor restriction (Ubuntu 24.04)
- Clone Poky (scarthgap)
- Clone meta-raspberrypi (scarthgap)

### 3. Build
```bash
./build-yocto-rpi3-image.sh
```

This will:
- Initialize the Yocto build environment
- Add meta-raspberrypi layer
- Configure `local.conf` (machine, systemd, WiFi, Bluetooth, sstate mirror)
- Build `core-image-base` for `raspberrypi3-64`

The script is idempotent — `local.conf` changes are only appended once. To reconfigure from scratch, delete `build/conf/local.conf` and re-run.

### 4. Flash
```bash
./flash-rpi3-image.sh /dev/sdX
```

Replace `/dev/sdX` with your SD card device. Not sure which one?
```bash
lsblk -d -o NAME,SIZE,MODEL | grep -v loop
```

---

## What's Inside the Image

| Component | Detail |
|-----------|--------|
| Architecture | aarch64 (64-bit) |
| Kernel | Linux 6.6.x |
| Init system | systemd |
| Base image | core-image-base |
| Yocto release | Scarthgap 5.0 |
| WiFi | BCM43430 firmware, `wpa_supplicant`, `iw` |
| Bluetooth | `pi-bluetooth` (HCI attach) + `bluez5` (full stack) |
| Networking | `openssh`, `iputils` |
| Radios | Unblocked at boot via kernel cmdline |

---

## Build Configuration

Key settings applied to `local.conf`:
```bitbake
MACHINE = "raspberrypi3-64"

# Systemd
DISTRO_FEATURES:append = " systemd usrmerge"
DISTRO_FEATURES:remove  = "sysvinit"
VIRTUAL-RUNTIME_init_manager = "systemd"
VIRTUAL-RUNTIME_initscripts  = ""

# WiFi
DISTRO_FEATURES:append = " wifi"
IMAGE_INSTALL:append = " linux-firmware-rpidistro-bcm43430 iw wpa-supplicant"

# Bluetooth
DISTRO_FEATURES:append = " bluetooth"
IMAGE_INSTALL:append = " pi-bluetooth bluez5"

# Networking
IMAGE_INSTALL:append = " iputils openssh"

# RPi config.txt: enable kernel BT driver
RPI_EXTRA_CONFIG = "dtparam=krnbt=on"

# Kernel cmdline: prevent rfkill from soft-blocking radios on boot
CMDLINE:append = " rfkill.default_state=1 systemd.restore_state=0"

# Sstate mirror — faster incremental builds
BB_HASHSERVE_UPSTREAM = "wss://hashserv.yoctoproject.org/ws"
SSTATE_MIRRORS        = "file://.* https://sstate.yoctoproject.org/all/PATH;downloadfilename=PATH"
BB_HASHSERVE          = "auto"
BB_SIGNATURE_HANDLER  = "OEEquivHash"
```

---

## rfkill Fix Explained

On a fresh Yocto image for RPi 3, both WiFi and Bluetooth are **soft-blocked** by `rfkill` at boot. This happens because `systemd-rfkill` restores the last known radio state, and on a fresh image there is no saved state — so the kernel default (blocked) wins.

The fix uses two kernel command line parameters:

```bitbake
CMDLINE:append = " rfkill.default_state=1 systemd.restore_state=0"
```

| Parameter | Effect |
|-----------|--------|
| `rfkill.default_state=1` | Kernel defaults all radios to **unblocked** |
| `systemd.restore_state=0` | Prevents `systemd-rfkill` from restoring a stale blocked state |

This avoids the need for custom systemd services or boot scripts.

---

## First Boot Verification

After flashing and booting, verify radios are unblocked:

```bash
rfkill list
```

Expected output:
```
0: hci0: Bluetooth
	Soft blocked: no
	Hard blocked: no
1: phy0: Wireless LAN
	Soft blocked: no
	Hard blocked: no
```

Check Bluetooth is up:
```bash
hciconfig hci0
```

Check WiFi interface is present:
```bash
ip link show wlan0
```

### Connecting to WiFi

Scan for networks:
```bash
ip link set wlan0 up
iw wlan0 scan | grep SSID
```

Connect:
```bash
mkdir -p /etc/wpa_supplicant
wpa_passphrase "YOUR_SSID" "YOUR_PASSWORD" > /etc/wpa_supplicant/wpa_supplicant-wlan0.conf
systemctl start wpa_supplicant@wlan0
udhcpc -i wlan0
```

---

## Directory Structure

After setup:
```
~/Development/yocto/
├── poky/                  # Yocto Poky (scarthgap)
│   └── build/
│       ├── conf/
│       │   ├── local.conf
│       │   └── bblayers.conf
│       └── tmp/deploy/images/raspberrypi3-64/
└── meta-raspberrypi/      # BSP layer for RPi
```

---

## Troubleshooting

**AppArmor error on Ubuntu 24.04**
```
ERROR: Cannot create namespace
```
Fix:
```bash
sudo sysctl -w kernel.apparmor_restrict_unprivileged_userns=0
```
The setup script handles this automatically. For persistence across reboots it writes to `/etc/sysctl.d/99-yocto.conf`.

---

**No space left on device**
Yocto needs ~50GB. Check with:
```bash
df -h ~/Development/yocto
```

---

**Sstate cache miss — build takes too long**
Ensure network access to `sstate.yoctoproject.org`. The build script configures the official Yocto sstate mirror automatically.

---

**Wrong SD card device**
Always verify your device before flashing:
```bash
lsblk -d -o NAME,SIZE,MODEL | grep -v loop
```
The flash script validates the device is a block device and requires explicit `yes` confirmation before writing.

---

**WiFi or Bluetooth still soft-blocked after boot**
If you built a previous image without the `CMDLINE:append` fix, the old `local.conf` won't be updated (the script skips appending if it detects existing config). Delete `build/conf/local.conf` and re-run the build script:
```bash
rm ~/Development/yocto/poky/build/conf/local.conf
./build-yocto-rpi3-image.sh
```

---

## Tested On

| Host OS | RPi Model | Status |
|---------|-----------|--------|
| Ubuntu 24.04 LTS | Raspberry Pi 3B V2 | ✅ |

---

## References

- [meta-raspberrypi documentation](https://meta-raspberrypi.readthedocs.io/en/latest/extra-build-config.html)
- [systemd-rfkill.service(8)](https://www.man7.org/linux/man-pages/man8/systemd-rfkill.8.html)
- [RPi rfkill forum discussion](https://forums.raspberrypi.com/viewtopic.php?t=317986)

---

## License

MIT