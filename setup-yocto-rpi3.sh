#!/bin/bash
# setup-yocto-rpi3.sh
# One-time environment setup for Yocto Raspberry Pi 3B builds
# Author: Jaime Galán Martínez
# Run once on a new machine

set -e

echo "=== Yocto RPi3 Environment Setup ==="

# --- Configuration ---
YOCTO_DIR="$HOME/Development/yocto"
POKY_BRANCH="scarthgap"
RPI_LAYER_BRANCH="scarthgap"

# --- Step 1: Install dependencies ---
echo ">>> Installing dependencies..."
sudo apt-get install -y \
    build-essential chrpath cpio debianutils diffstat file gawk gcc git \
    iputils-ping libacl1 locales python3 python3-git python3-jinja2 \
    python3-pexpect python3-pip python3-subunit socat texinfo unzip \
    wget xz-utils zstd liblz4-tool bmap-tools python3-websockets

# --- Step 2: Fix AppArmor for Ubuntu 24.04 ---
echo ">>> Fixing AppArmor user namespace restriction..."
sudo sysctl -w kernel.apparmor_restrict_unprivileged_userns=0
echo 'kernel.apparmor_restrict_unprivileged_userns=0' | \
    sudo tee /etc/sysctl.d/99-yocto.conf

# --- Step 3: Clone Poky ---
echo ">>> Cloning Poky ($POKY_BRANCH)..."
mkdir -p "$YOCTO_DIR"
cd "$YOCTO_DIR"
if [ ! -d "poky" ]; then
    git clone -b "$POKY_BRANCH" https://git.yoctoproject.org/poky
else
    echo "Poky already cloned — skipping"
fi

# --- Step 4: Clone meta-raspberrypi ---
echo ">>> Cloning meta-raspberrypi ($RPI_LAYER_BRANCH)..."
cd "$YOCTO_DIR"
if [ ! -d "meta-raspberrypi" ]; then
    git clone -b "$RPI_LAYER_BRANCH" \
        https://git.yoctoproject.org/meta-raspberrypi
else
    echo "meta-raspberrypi already cloned — skipping"
fi

echo "=== Setup complete! ==="
echo ">>> Next: run build-yocto-rpi3-image.sh"