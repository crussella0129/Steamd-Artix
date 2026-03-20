#!/bin/bash
# Phase 11+12+13: AUR helper, DKMS platform driver, audio, Steam.
# Run after KDE/SDDM are working.

source "$(dirname "$0")/common.sh"

echo ""
echo "=========================================="
echo "  Steamd-Artix — Phase 11-13: Gaming"
echo "=========================================="
echo ""

# ── AUR helper ───────────────────────────────────────
if ! command -v "$AUR_HELPER" &>/dev/null; then
    info "Installing AUR helper: ${AUR_HELPER}..."
    sudo pacman -S --noconfirm --needed base-devel git

    AUR_TMPDIR="$(mktemp -d)"
    git clone "https://aur.archlinux.org/${AUR_HELPER}.git" "$AUR_TMPDIR/${AUR_HELPER}"
    cd "$AUR_TMPDIR/${AUR_HELPER}"
    makepkg -si --noconfirm
    cd /
    rm -rf "$AUR_TMPDIR"
    ok "${AUR_HELPER} installed."
else
    ok "${AUR_HELPER} already installed."
fi

# ── DKMS + Steam Deck platform driver ───────────────
info "Installing DKMS and Steam Deck platform driver..."
sudo pacman -S --noconfirm --needed dkms
$AUR_HELPER -S --noconfirm --needed steamdeck-dkms
ok "steamdeck-dkms installed (fan control, TDP, ACPI)."

# ── Audio ────────────────────────────────────────────
info "Installing audio packages (UCM profiles)..."
sudo pacman -S --noconfirm --needed alsa-ucm-conf

echo ""
info "Testing PipeWire status..."
if wpctl status &>/dev/null; then
    ok "PipeWire is running."
else
    warn "PipeWire not detected. It should autostart with your KDE session."
    warn "If audio doesn't work, check: wpctl status"
fi

# ── Steam ────────────────────────────────────────────
if [[ "$INSTALL_STEAM" == "yes" ]]; then
    info "Installing Steam..."
    sudo pacman -S --noconfirm --needed steam
    ok "Steam installed. Launch from KDE menu or run: steam"
fi

# ── Proton-GE ────────────────────────────────────────
if [[ "$INSTALL_PROTON_GE" == "yes" ]]; then
    info "Installing ProtonUp-Qt (for Proton-GE)..."
    $AUR_HELPER -S --noconfirm --needed protonup-qt
    ok "ProtonUp-Qt installed. Launch it to download GE-Proton builds."
fi

# ── MangoHud + GameMode ──────────────────────────────
if [[ "$INSTALL_MANGOHUD" == "yes" ]]; then
    info "Installing MangoHud and GameMode..."
    sudo pacman -S --noconfirm --needed mangohud lib32-mangohud gamemode lib32-gamemode
    ok "Installed. Steam launch options: gamemoderun mangohud %command%"
fi

echo ""
ok "Gaming setup complete."
info "Next: run 06-qol.sh for controllers, Bluetooth, power management."
