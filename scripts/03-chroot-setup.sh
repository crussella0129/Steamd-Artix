#!/bin/bash
# Phase 6+7: Configure system inside chroot — locale, user, services, GRUB.
# Run inside artix-chroot /mnt (or from copied location /root/steamd-artix/).

source "$(dirname "$0")/common.sh"
require_root

echo ""
echo "=========================================="
echo "  Steamd-Artix — Phase 6+7: Chroot Setup"
echo "=========================================="
echo ""

# ── Timezone ──────────────────────────────────────────
info "Setting timezone to ${TIMEZONE}..."
ln -sf "/usr/share/zoneinfo/${TIMEZONE}" /etc/localtime
hwclock --systohc

# ── Locale ────────────────────────────────────────────
info "Configuring locale (${LOCALE})..."
sed -i "s/^#${LOCALE}/${LOCALE}/" /etc/locale.gen
# Fallback: append if not found in locale.gen
grep -q "^${LOCALE}" /etc/locale.gen || echo "${LOCALE} UTF-8" >> /etc/locale.gen
locale-gen
echo "LANG=${LOCALE}" > /etc/locale.conf

# ── Console keymap ────────────────────────────────────
echo "KEYMAP=${KEYMAP}" > /etc/vconsole.conf

# ── Hostname ──────────────────────────────────────────
info "Setting hostname to ${DECK_HOSTNAME}..."
echo "${DECK_HOSTNAME}" > /etc/hostname
cat > /etc/hosts << EOF
127.0.0.1   localhost
::1         localhost
127.0.1.1   ${DECK_HOSTNAME}.localdomain ${DECK_HOSTNAME}
EOF

# ── Root password ─────────────────────────────────────
echo ""
info "Set the root password:"
passwd

# ── User creation ─────────────────────────────────────
info "Creating user '${USERNAME}'..."
if id "${USERNAME}" &>/dev/null; then
    warn "User '${USERNAME}' already exists, skipping creation."
else
    useradd -m -G wheel,audio,video,input,power -s /bin/bash "${USERNAME}"
fi
echo ""
info "Set password for ${USERNAME}:"
passwd "${USERNAME}"

# Enable sudo for wheel group (uncomment the line)
# Try both common formats: with and without the extra :ALL
sed -i 's/^# %wheel ALL=(ALL:ALL) ALL/%wheel ALL=(ALL:ALL) ALL/' /etc/sudoers
sed -i 's/^# %wheel ALL=(ALL) ALL/%wheel ALL=(ALL) ALL/' /etc/sudoers

# Validate sudoers — a broken file locks you out permanently
if visudo -c -f /etc/sudoers > /dev/null 2>&1; then
    ok "sudoers validated successfully."
else
    warn "sudoers validation FAILED. Fix manually with: EDITOR=nano visudo"
    warn "Do NOT reboot until this is resolved or you will be locked out."
fi

# ── Enable services ──────────────────────────────────
info "Enabling OpenRC services..."
rc-update add NetworkManager default
rc-update add elogind boot
ok "Services enabled: NetworkManager (default), elogind (boot)"

# ── GRUB ──────────────────────────────────────────────
info "Installing GRUB for UEFI..."
grub-install --target=x86_64-efi --efi-directory=/boot --bootloader-id=Artix --recheck

info "Configuring kernel parameters..."
sed -i "s|^GRUB_CMDLINE_LINUX_DEFAULT=.*|GRUB_CMDLINE_LINUX_DEFAULT=\"${GRUB_CMDLINE}\"|" /etc/default/grub

info "Generating GRUB config..."
grub-mkconfig -o /boot/grub/grub.cfg

echo ""
ok "Chroot setup complete."
echo ""
info "Now exit the chroot and reboot:"
echo "  exit"
echo "  umount -R /mnt"
echo "  swapoff ${SWAP_PART}"
echo "  reboot"
echo ""
info "After reboot, log in as ${USERNAME} and run 04-post-boot.sh"
