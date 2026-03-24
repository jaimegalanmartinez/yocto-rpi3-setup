#!/bin/bash
# build-yocto-rpi3-image.sh
# Configures and builds Yocto image for Raspberry Pi 3B 64-bit
# Author: Jaime Galán Martínez
# Run each time you want to rebuild the image

set -e

echo "=== Yocto Raspberry Pi 3B Image Build ==="

# --- Configuration ---
YOCTO_DIR="$HOME/Development/yocto"
MACHINE="raspberrypi3-64"
IMAGE="core-image-base"

# --- Step 1: Initialize build environment ---
echo ">>> Initializing build environment..."
cd "$YOCTO_DIR/poky"
source oe-init-build-env build

# --- Step 2: Add layers if not already added ---
echo ">>> Adding layers..."
bitbake-layers show-layers | grep -q "meta-raspberrypi" || \
    bitbake-layers add-layer "$YOCTO_DIR/meta-raspberrypi"

# --- Step 3: Configure local.conf ---
echo ">>> Configuring local.conf..."
grep -q "VIRTUAL-RUNTIME_init_manager" conf/local.conf || cat >> conf/local.conf << EOF

# Machine
MACHINE = "$MACHINE"

# License
LICENSE_FLAGS_ACCEPTED = "synaptics-killswitch"

# Sstate mirror for faster builds
BB_HASHSERVE_UPSTREAM = "wss://hashserv.yoctoproject.org/ws"
SSTATE_MIRRORS = "file://.* https://sstate.yoctoproject.org/all/PATH;downloadfilename=PATH"
BB_HASHSERVE = "auto"
BB_SIGNATURE_HANDLER = "OEEquivHash"

# Systemd
DISTRO_FEATURES:append = " systemd usrmerge"
DISTRO_FEATURES:remove = "sysvinit"
VIRTUAL-RUNTIME_init_manager = "systemd"
VIRTUAL-RUNTIME_initscripts = ""

# Root home
ROOT_HOME = "/root"

# WiFi
DISTRO_FEATURES:append = " wifi"
IMAGE_INSTALL:append = " linux-firmware-rpidistro-bcm43430 iw wpa-supplicant"

# Networking
IMAGE_INSTALL:append = " iputils openssh"

# Bluetooth
DISTRO_FEATURES:append = " bluetooth"
IMAGE_INSTALL:append = " pi-bluetooth bluez5 util-linux-rfkill"

# RPi UART + Bluetooth auto-unblock on boot
RPI_EXTRA_CONFIG = "dtparam=krnbt=on"

# Kernel cmdline: prevent rfkill from soft-blocking radios on boot
# - rfkill.default_state=1  → radios default to unblocked
# - systemd.restore_state=0 → don't restore previous (blocked) state
CMDLINE:append = " rfkill.default_state=1 systemd.restore_state=0"

EOF

# --- Step 4: Build ---
echo ">>> Building $IMAGE for $MACHINE..."
bitbake "$IMAGE"

echo "=== Build complete! ==="
echo ">>> Image location:"
ls tmp/deploy/images/$MACHINE/*.wic.bz2
echo ">>> Next: run flash-rpi3-image.sh /dev/sdX"