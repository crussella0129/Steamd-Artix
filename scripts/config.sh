#!/bin/bash
# Steamd-Artix Configuration
# Edit these values before running any install scripts.

# ── User ──────────────────────────────────────────────
USERNAME="deck"
DECK_HOSTNAME="steamdeck"

# ── Locale / Timezone ────────────────────────────────
TIMEZONE="America/New_York"
LOCALE="en_US.UTF-8"
KEYMAP="us"

# ── Disk ──────────────────────────────────────────────
# The Steam Deck's internal NVMe
DISK="/dev/nvme0n1"
EFI_PART="${DISK}p1"
SWAP_PART="${DISK}p2"
ROOT_PART="${DISK}p3"

# Partition sizes (for sgdisk)
EFI_SIZE="512M"
SWAP_SIZE="8G"
# Root gets the remainder automatically

# Filesystem: "ext4" or "btrfs"
ROOT_FS="ext4"

# Btrfs mount options (only used if ROOT_FS=btrfs)
BTRFS_OPTS="noatime,ssd,compress=zstd,space_cache=v2,discard=async"

# ── Kernel ────────────────────────────────────────────
# "linux" for stock, "linux-zen" for gaming (recommended)
KERNEL="linux-zen"

# ── GRUB ──────────────────────────────────────────────
GRUB_CMDLINE="quiet amd_iommu=off amdgpu.gttsize=8128 spi_amd.speed_dev=1 audit=0 fbcon=vc:2-6"

# ── Packages ──────────────────────────────────────────
# Set to "yes" to install in the corresponding script
INSTALL_KDE="yes"
INSTALL_STEAM="yes"
INSTALL_OPENSD="yes"
INSTALL_PROTON_GE="yes"
INSTALL_MANGOHUD="yes"
INSTALL_TLP="yes"
INSTALL_BLUETOOTH="yes"
INSTALL_ZRAM="yes"

# ── AUR Helper ────────────────────────────────────────
# "yay" or "paru"
AUR_HELPER="yay"
