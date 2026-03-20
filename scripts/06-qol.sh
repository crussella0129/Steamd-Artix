#!/bin/bash
# Phase 14+15: Controller input (OpenSD), TLP, Bluetooth, zram, firmware.
# Run anytime after gaming setup is complete.

source "$(dirname "$0")/common.sh"

echo ""
echo "=========================================="
echo "  Steamd-Artix — Phase 14+15: QoL"
echo "=========================================="
echo ""

# ── OpenSD (controller input) ────────────────────────
if [[ "$INSTALL_OPENSD" == "yes" ]]; then
    info "Installing OpenSD (userspace controller driver)..."
    $AUR_HELPER -S --noconfirm --needed opensd-git
    ok "OpenSD installed. Configure at ~/.config/opensd/"
    echo "  Docs: https://codeberg.org/opensd/opensd"
fi

# ── TLP (power management) ──────────────────────────
if [[ "$INSTALL_TLP" == "yes" ]]; then
    info "Installing TLP..."
    sudo pacman -S --noconfirm --needed tlp tlp-openrc
    sudo rc-update add tlp default
    sudo rc-service tlp start
    ok "TLP enabled."
fi

# ── Bluetooth ────────────────────────────────────────
if [[ "$INSTALL_BLUETOOTH" == "yes" ]]; then
    info "Installing Bluetooth (BlueZ)..."
    sudo pacman -S --noconfirm --needed bluez bluez-utils bluez-openrc
    sudo rc-update add bluetoothd default
    sudo rc-service bluetoothd start
    ok "Bluetooth enabled."
fi

# ── Zram ─────────────────────────────────────────────
if [[ "$INSTALL_ZRAM" == "yes" ]]; then
    info "Setting up zram (4GB compressed swap)..."

    # Create persistent startup script
    sudo tee /etc/local.d/zram.start > /dev/null << 'ZRAM_EOF'
#!/bin/sh
modprobe zram
echo lz4 > /sys/block/zram0/comp_algorithm
echo 4G > /sys/block/zram0/disksize
mkswap /dev/zram0
swapon -p 100 /dev/zram0
ZRAM_EOF
    sudo chmod +x /etc/local.d/zram.start

    # Ensure the local service is enabled
    sudo rc-update add local default 2>/dev/null

    # Activate now (skip if already active)
    if swapon --show | grep -q /dev/zram0; then
        ok "Zram already active, skipping activation."
    else
        sudo modprobe zram
        echo lz4 | sudo tee /sys/block/zram0/comp_algorithm > /dev/null
        echo 4G | sudo tee /sys/block/zram0/disksize > /dev/null
        sudo mkswap /dev/zram0
        sudo swapon -p 100 /dev/zram0
        ok "Zram active and will persist across reboots."
    fi
fi

# ── Firmware updates ─────────────────────────────────
info "Installing fwupd for firmware updates..."
sudo pacman -S --noconfirm --needed fwupd
ok "fwupd installed. Run 'sudo fwupdmgr update' to check for firmware."

# ── Gamescope (optional compositor) ──────────────────
info "Installing gamescope..."
sudo pacman -S --noconfirm --needed gamescope
ok "Gamescope installed. Use: gamescope -w 1280 -h 800 -- steam"

echo ""
echo "=========================================="
echo "  Steamd-Artix install complete!"
echo "=========================================="
echo ""
echo "Verify your setup:"
echo "  uname -r                    # kernel version"
echo "  wpctl status                # audio"
echo "  vulkaninfo --summary        # GPU/Vulkan"
echo "  rc-status                   # active services"
echo ""
echo "Known limitations:"
echo "  - Steam Input remapping: broken (use OpenSD)"
echo "  - Gaming Mode UI: not available (use gamescope)"
echo "  - Suspend/Resume: ~70-80% reliable"
echo ""
