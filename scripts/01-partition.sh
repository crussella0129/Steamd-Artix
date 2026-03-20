#!/bin/bash
# Phase 4: Partition, format, and mount the NVMe drive.
# Run from the Artix live USB as root.

source "$(dirname "$0")/common.sh"
require_root

echo ""
echo "=========================================="
echo "  Steamd-Artix — Phase 4: Partitioning"
echo "=========================================="
echo ""
info "Target disk: ${DISK}"
info "EFI: ${EFI_SIZE} | Swap: ${SWAP_SIZE} | Root: remainder (${ROOT_FS})"
echo ""

# Safety check — is this really the right disk?
if [[ ! -b "$DISK" ]]; then
    die "Disk ${DISK} not found. Check config.sh"
fi

fdisk -l "$DISK" 2>/dev/null | head -5
echo ""
warn "THIS WILL DESTROY ALL DATA ON ${DISK}"
confirm "Proceed with partitioning?"

# ── Wipe and partition with sgdisk ────────────────────
info "Wiping partition table..."
sgdisk --zap-all "$DISK"

info "Creating partitions..."
sgdisk --clear \
    --new=1:0:+${EFI_SIZE}  --typecode=1:ef00 --change-name=1:"EFI" \
    --new=2:0:+${SWAP_SIZE}  --typecode=2:8200 --change-name=2:"Swap" \
    --new=3:0:0              --typecode=3:8300 --change-name=3:"Artix" \
    "$DISK"

# Force kernel to re-read partition table
partprobe "$DISK"
sleep 1

ok "Partition table created:"
sgdisk --print "$DISK"

# ── Format ────────────────────────────────────────────
info "Formatting EFI partition (FAT32)..."
mkfs.fat -F 32 "$EFI_PART"

info "Formatting swap partition..."
mkswap "$SWAP_PART"

info "Formatting root partition (${ROOT_FS})..."
if [[ "$ROOT_FS" == "btrfs" ]]; then
    mkfs.btrfs -f "$ROOT_PART"
else
    mkfs.ext4 -F "$ROOT_PART"
fi

# ── Mount ─────────────────────────────────────────────
info "Enabling swap..."
swapon "$SWAP_PART"

info "Mounting root..."
if [[ "$ROOT_FS" == "btrfs" ]]; then
    mount -o "$BTRFS_OPTS" "$ROOT_PART" /mnt
else
    mount "$ROOT_PART" /mnt
fi

info "Mounting EFI..."
mkdir -p /mnt/boot
mount "$EFI_PART" /mnt/boot

echo ""
ok "Partitioning complete. Current mounts:"
lsblk "$DISK" -o NAME,SIZE,FSTYPE,MOUNTPOINTS
echo ""
info "Next: run 02-basestrap.sh"
