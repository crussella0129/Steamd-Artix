#!/bin/bash
# Phase 5: Install the base system and generate fstab.
# Run from the Artix live USB as root, after 01-partition.sh.

source "$(dirname "$0")/common.sh"
require_root

echo ""
echo "=========================================="
echo "  Steamd-Artix — Phase 5: Base Install"
echo "=========================================="
echo ""

# Verify mounts are in place
mountpoint -q /mnt      || die "/mnt is not mounted. Run 01-partition.sh first."
mountpoint -q /mnt/boot || die "/mnt/boot is not mounted. Run 01-partition.sh first."

# Build kernel package list — always include stock linux as fallback
KERNEL_PKGS="linux linux-headers"
if [[ "$KERNEL" != "linux" ]]; then
    KERNEL_PKGS="${KERNEL_PKGS} ${KERNEL} ${KERNEL}-headers"
    info "Installing kernels: stock linux (fallback) + ${KERNEL}"
else
    info "Installing kernel: linux"
fi

info "Running basestrap..."
basestrap /mnt \
    base base-devel openrc elogind-openrc \
    $KERNEL_PKGS linux-firmware amd-ucode \
    grub efibootmgr os-prober \
    networkmanager networkmanager-openrc \
    pipewire pipewire-alsa pipewire-pulse wireplumber \
    nano vim git wget curl

# ── Generate fstab ────────────────────────────────────
info "Generating fstab..."
fstabgen -U /mnt >> /mnt/etc/fstab

ok "fstab contents:"
cat /mnt/etc/fstab
echo ""

# ── Copy scripts into chroot ──────────────────────────
info "Copying install scripts into /mnt/root/steamd-artix/..."
mkdir -p /mnt/root/steamd-artix
cp -r "${SCRIPT_DIR}"/*.sh /mnt/root/steamd-artix/

echo ""
ok "Base system installed."
info "Next: run artix-chroot /mnt, then /root/steamd-artix/03-chroot-setup.sh"
