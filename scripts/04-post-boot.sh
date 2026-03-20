#!/bin/bash
# Phase 9+10: Post-boot setup — Arch repos, Valve repos, GPU drivers, KDE.
# Run after first reboot, logged in as your user.

source "$(dirname "$0")/common.sh"

echo ""
echo "=========================================="
echo "  Steamd-Artix — Phase 9+10: Post-Boot"
echo "=========================================="
echo ""

# ── Enable Arch repositories ─────────────────────────
info "Syncing package database before first install..."
sudo pacman -Sy

info "Installing Arch repository support..."
sudo pacman -S --noconfirm artix-archlinux-support

# Check if Arch repos already configured
if ! grep -q "^\[extra\]" /etc/pacman.conf; then
    info "Adding Arch repos to pacman.conf..."
    sudo tee -a /etc/pacman.conf > /dev/null << 'EOF'

# Artix universe repo
[universe]
Server = https://universe.artixlinux.org/$arch
Server = https://mirror1.artixlinux.org/universe/$arch

# Arch Linux repos
[extra]
Include = /etc/pacman.d/mirrorlist-arch

[multilib]
Include = /etc/pacman.d/mirrorlist-arch
EOF
    ok "Arch repos added."
else
    warn "Arch repos already configured, skipping."
fi

info "Importing Arch keyring..."
sudo pacman-key --populate archlinux

# ── Add Valve repos ──────────────────────────────────
if ! grep -q "^\[jupiter\]" /etc/pacman.conf; then
    warn "Valve repos use SigLevel=Never (no package signature verification)."
    warn "Packages from these repos cannot be cryptographically verified."
    warn "Risk: a network attacker could serve malicious packages."
    confirm "Add Valve jupiter/holo repos with SigLevel=Never?"
    sudo tee -a /etc/pacman.conf > /dev/null << 'EOF'

# Valve Steam Deck repos
[jupiter]
Server = https://steamdeck-packages.steamos.cloud/archlinux-mirror/$repo/os/$arch
SigLevel = Never

[holo]
Server = https://steamdeck-packages.steamos.cloud/archlinux-mirror/$repo/os/$arch
SigLevel = Never
EOF
    ok "Valve repos added."
else
    warn "Valve repos already configured, skipping."
fi

info "Syncing package databases..."
sudo pacman -Syyu --noconfirm

# ── GPU drivers ──────────────────────────────────────
info "Installing GPU drivers (Mesa + RADV + VA-API)..."
sudo pacman -S --noconfirm --needed \
    mesa lib32-mesa \
    vulkan-radeon lib32-vulkan-radeon \
    vulkan-icd-loader lib32-vulkan-icd-loader \
    xf86-video-amdgpu libva-mesa-driver mesa-vdpau

# ── KDE Plasma ───────────────────────────────────────
if [[ "$INSTALL_KDE" == "yes" ]]; then
    info "Installing KDE Plasma + SDDM..."
    sudo pacman -S --noconfirm --needed plasma-meta sddm sddm-openrc
    sudo rc-update add sddm default
    ok "KDE Plasma installed. SDDM will start on next boot."
fi

# ── Zen kernel (if not already installed via basestrap) ──
if [[ "$KERNEL" == "linux-zen" ]]; then
    if pacman -Qi linux-zen &>/dev/null; then
        ok "linux-zen already installed."
    else
        info "Installing linux-zen kernel..."
        sudo pacman -S --noconfirm linux-zen linux-zen-headers
        sudo grub-mkconfig -o /boot/grub/grub.cfg
        warn "Reboot to switch to zen kernel."
    fi
fi

echo ""
ok "Post-boot setup complete."
info "Reboot to start SDDM/KDE, then run 05-gaming.sh"
