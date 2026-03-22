#!/bin/bash
# flash-rpi3-image.sh
# Flashes latest Yocto image to SD card
# Author: Jaime Galán Martínez
# Usage: ./flash-rpi3-image.sh /dev/sdX

set -e

echo "=== RPi3 Image Flash ==="

# --- Configuration ---
YOCTO_DIR="$HOME/Development/yocto"
MACHINE="raspberrypi3-64"
IMAGE_DIR="$YOCTO_DIR/poky/build/tmp/deploy/images/$MACHINE"

# --- Check argument ---
if [ -z "$1" ]; then
    echo "ERROR: No device specified"
    echo "Usage: ./flash-rpi3-image.sh /dev/sdX"
    echo ""
    echo "Available devices:"
    lsblk -d -o NAME,SIZE,MODEL | grep -v loop
    exit 1
fi

DEVICE="$1"

# --- Validate device ---
if [ ! -b "$DEVICE" ]; then
    echo "ERROR: $DEVICE is not a block device"
    exit 1
fi

# --- Safety check ---
echo "⚠️  WARNING: This will erase all data on $DEVICE"
echo "Are you sure? (yes/no)"
read -r confirm
if [ "$confirm" != "yes" ]; then
    echo "Aborted."
    exit 0
fi

# --- Find latest image ---
IMAGE=$(ls -t "$IMAGE_DIR"/*.wic.bz2 2>/dev/null | head -1)
if [ -z "$IMAGE" ]; then
    echo "ERROR: No .wic.bz2 image found in $IMAGE_DIR"
    echo ">>> Run build-yocto-rpi3-image.sh first"
    exit 1
fi
echo ">>> Flashing: $IMAGE"
echo ">>> To: $DEVICE"

# --- Unmount partitions ---
echo ">>> Unmounting partitions..."
sudo umount "${DEVICE}"* 2>/dev/null || true

# --- Flash ---
echo ">>> Flashing — do not remove SD card..."
sudo bmaptool copy "$IMAGE" "$DEVICE"

# --- Eject ---
sudo eject "$DEVICE"

echo "=== Flash complete! ==="
echo ">>> Insert SD card into RPi3B and power on"
echo ">>> Login: root (no password)"