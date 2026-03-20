# Steamd-Artix

## Artix Linux on Steam Deck LCD (Gen 1) — Full Walkthrough

**Target:** Steam Deck LCD (Gen 1), AMD Van Gogh APU, NVMe SSD (`/dev/nvme0n1`)
**Init:** OpenRC (best community support for gaming on Artix)
**Goal:** Bootable Artix with KDE Plasma, Steam, working audio/WiFi/controls
**Last updated:** March 2026

> **WARNING — HONEST EXPECTATIONS:** This guide gives you a minimal, systemd-free,
> fully-controllable Linux install on the Deck. It does NOT give you the full
> "Deck experience" — Gaming Mode UI and full Steam Input controller remapping
> are broken without systemd, and Valve has shown zero interest in fixing this
> ([GitHub #9097](https://github.com/ValveSoftware/steam-for-linux/issues/9097),
> still open since Jan 2023). If your main goal is "best Deck gaming experience,"
> Bazzite, ChimeraOS, or stock SteamOS will serve you better. This guide is for
> people who want init freedom, full system control, and are willing to pay the
> cost in controller jank. OpenSD largely solves the gamepad problem — but it's
> a workaround, not parity.

> This guide assumes you're wiping SteamOS entirely. If you want dual-boot, you'll
> need to shrink the SteamOS partitions first (SteamOS uses an A/B partition layout
> that makes this annoying — consider just keeping SteamOS on a microSD instead).

---

## Automated Install Scripts

If you prefer scripted installation over manual steps, see the `scripts/` directory.
Edit `scripts/config.sh` to set your preferences (username, timezone, filesystem,
kernel, packages), then run the scripts in order:

```bash
# From the Artix live USB, as root:
vim scripts/config.sh              # Edit your preferences first
bash scripts/01-partition.sh       # Phase 4: Partition + format + mount
bash scripts/02-basestrap.sh       # Phase 5: Base install + fstab

# Enter chroot, then run:
artix-chroot /mnt
bash /root/steamd-artix/03-chroot-setup.sh   # Phase 6+7: Locale, user, GRUB

# After reboot, logged in as your user:
bash scripts/04-post-boot.sh       # Phase 9+10: Repos, GPU, KDE, zen kernel
# Reboot into KDE, then:
bash scripts/05-gaming.sh          # Phase 11-13: DKMS, audio, Steam
bash scripts/06-qol.sh             # Phase 14+15: OpenSD, TLP, Bluetooth, zram
```

The manual walkthrough below documents every step in detail if you want to
understand what the scripts do, or if you prefer to run commands yourself.

---

## Table of Contents

- [Automated Install Scripts](#automated-install-scripts)
- [Reference Wikis](#reference-wikis--when-to-use-which)
- [Phase 0: Hardware You Need](#phase-0-hardware-you-need)
- [Phase 1: Prepare the Boot Media](#phase-1-prepare-the-boot-media)
- [Phase 2: Boot the Steam Deck from USB](#phase-2-boot-the-steam-deck-from-usb)
- [Phase 3: Connect to WiFi](#phase-3-connect-to-wifi)
- [Phase 4: Partition the NVMe](#phase-4-partition-the-nvme)
- [Phase 5: Install the Base System](#phase-5-install-the-base-system)
- [Phase 6: Chroot and Configure](#phase-6-chroot-and-configure)
- [Phase 7: Bootloader (GRUB)](#phase-7-bootloader-grub)
- [Phase 8: Exit and Reboot](#phase-8-exit-and-reboot)
- [Phase 9: Post-Boot Setup](#phase-9-post-boot-setup)
- [Phase 10: Graphics, Vulkan, and Display](#phase-10-graphics-vulkan-and-display)
- [Phase 11: Steam Deck Platform Driver](#phase-11-steam-deck-platform-driver-fantdpacpi)
- [Phase 12: Audio (LCD Model)](#phase-12-audio-lcd-model)
- [Phase 13: Steam Installation](#phase-13-steam-installation)
- [Phase 14: Controller Input (The Big One)](#phase-14-controller-input-the-big-one)
- [Phase 15: Quality of Life](#phase-15-quality-of-life)
- [Known Issues and Workarounds](#known-issues-and-workarounds)
- [Status Summary](#summary-what-works-vs-what-doesnt)
- [Alternatives](#if-you-decide-this-isnt-worth-the-pain)

---

## Reference Wikis — When to Use Which

**Artix Wiki** — `https://wiki.artixlinux.org`
Use for: installation (`basestrap`, `fstabgen`, `artix-chroot`), init system
service management, Artix-specific package repos, and the systemd-to-OpenRC
translation layer. Thin but authoritative on the delta.

**Arch Wiki** — `https://wiki.archlinux.org`
Use for: everything else. Partitioning, kernel config, Xorg/Wayland, networking,
ALSA/PipeWire, hardware troubleshooting, package building, AUR. When you read an
Arch Wiki page, mentally translate `systemctl enable foo` → `rc-update add foo default`
and `systemctl start foo` → `rc-service foo start`.

**Key pages you'll reference repeatedly:**

| Topic | Where to Look |
|-------|---------------|
| Artix base install | [Artix Wiki → Installation](https://wiki.artixlinux.org/Main/Installation) |
| Artix OpenRC services | [Artix Wiki → OpenRC](https://wiki.artixlinux.org/Main/OpenRC) |
| Artix + Arch repos | [Artix Wiki → Repositories](https://wiki.artixlinux.org/Main/Repositories) |
| Steam Deck hardware | [Arch Wiki → Steam Deck](https://wiki.archlinux.org/title/Steam_Deck) |
| Partitioning (GPT/UEFI) | [Arch Wiki → Partitioning](https://wiki.archlinux.org/title/Partitioning) |
| GRUB bootloader | [Arch Wiki → GRUB](https://wiki.archlinux.org/title/GRUB) |
| NetworkManager | [Arch Wiki → NetworkManager](https://wiki.archlinux.org/title/NetworkManager) |
| PipeWire audio | [Arch Wiki → PipeWire](https://wiki.archlinux.org/title/PipeWire) |
| AMDGPU driver | [Arch Wiki → AMDGPU](https://wiki.archlinux.org/title/AMDGPU) |
| Vulkan | [Arch Wiki → Vulkan](https://wiki.archlinux.org/title/Vulkan) |
| Steam (Linux) | [Arch Wiki → Steam](https://wiki.archlinux.org/title/Steam) |
| Gamepad / controllers | [Arch Wiki → Gamepad](https://wiki.archlinux.org/title/Gamepad) |
| Bluetooth | [Arch Wiki → Bluetooth](https://wiki.archlinux.org/title/Bluetooth) |
| Power management | [Arch Wiki → TLP](https://wiki.archlinux.org/title/TLP) |
| Backlight | [Arch Wiki → Backlight](https://wiki.archlinux.org/title/Backlight) |
| fwupd | [Arch Wiki → fwupd](https://wiki.archlinux.org/title/Fwupd) |
| Btrfs | [Arch Wiki → Btrfs](https://wiki.archlinux.org/title/Btrfs) |
| Zram | [Arch Wiki → Zram](https://wiki.archlinux.org/title/Zram) |
| Deck community Arch install | [Arch Wiki → User:Pongo1231](https://wiki.archlinux.org/title/User:Pongo1231/Arch_on_Steam_Deck) |

**Non-wiki references:**

| Resource | URL |
|----------|-----|
| OpenSD (userspace Deck controller driver) | https://codeberg.org/opensd/opensd |
| Valve's jupiter PKGBUILDs | https://gitlab.com/evlaV/jupiter-PKGBUILD |
| vanilla-arch-steamdeck install script | https://github.com/t4bby/vanilla-arch-steamdeck |
| Steam Input systemd issue (Artix) | https://github.com/ValveSoftware/steam-for-linux/issues/9097 |
| Artix ISO downloads | https://artixlinux.org/download.php |

---

## Phase 0: Hardware You Need

- USB-C dock or hub (keyboard + mouse + power delivery)
- USB drive (>=2GB) OR a microSD card flashed with the Artix ISO
- WiFi credentials (you'll connect during install)
- External keyboard strongly recommended — touchscreen works but the console
  framebuffer will be in portrait rotation initially

---

## Phase 1: Prepare the Boot Media

> **Artix Wiki ref:** [Installation → Preparation](https://wiki.artixlinux.org/Main/Installation)
> **Arch Wiki ref:** [USB flash installation medium](https://wiki.archlinux.org/title/USB_flash_installation_medium)

On any Linux/Windows machine:

1. Download the **base** ISO (not the desktop ISO — you want control):
   ```
   https://artixlinux.org/download.php
   ```
   Grab: `artix-base-openrc-YYYYMMDD-x86_64.iso`

2. Flash it:
   ```bash
   # Linux
   sudo dd bs=4M if=artix-base-openrc-*.iso of=/dev/sdX conv=fsync oflag=direct status=progress

   # Windows — use Rufus in DD mode (not ISO mode)
   ```

---

## Phase 2: Boot the Steam Deck from USB

> **Arch Wiki ref:** [Steam Deck → Booting](https://wiki.archlinux.org/title/Steam_Deck) — "hold down Volume Down and press the Power button"

1. **Power off** the Deck completely (hold power → Power Off)
2. Hold **Volume Down + Power** simultaneously
3. Release when the boot manager appears
4. Select your USB drive / microSD (it'll say "EFI USB Device" or similar)
5. Select the Artix boot entry

You'll land at a login prompt:
```
Username: artix
Password: artix
```

Then become root:
```bash
su
# password: artix
```

### Fix the Console Rotation

The LCD Deck's framebuffer defaults to portrait. Fix it immediately:
```bash
echo 1 > /sys/class/graphics/fbcon/rotate
```

---

## Phase 3: Connect to WiFi

> **Artix Wiki ref:** [Installation → Network](https://wiki.artixlinux.org/Main/Installation) — ConnMan section
> **Arch Wiki ref:** [ConnMan](https://wiki.archlinux.org/title/ConnMan) for advanced config,
> [Network configuration/Wireless](https://wiki.archlinux.org/title/Network_configuration/Wireless) for alternative methods

Artix's live ISO uses ConnMan:
```bash
connmanctl
> agent on
> scan wifi
> services
```

You'll see a list of networks. Find yours — it'll look like `wifi_XXXX_YYYY_managed_psk`.

```
> connect wifi_XXXX_YYYY_managed_psk
```

Enter your password when prompted, then:
```
> quit
```

Verify:
```bash
ping -c 3 artixlinux.org
```

---

## Phase 4: Partition the NVMe

> **Arch Wiki ref:** [Partitioning](https://wiki.archlinux.org/title/Partitioning) — full GPT/MBR guide,
> [EFI system partition](https://wiki.archlinux.org/title/EFI_system_partition) for UEFI boot requirements,
> [Btrfs](https://wiki.archlinux.org/title/Btrfs) if using the btrfs alternative below

The Deck's internal SSD is `/dev/nvme0n1`. Verify:
```bash
fdisk -l
```

Wipe and repartition (**THIS DESTROYS STEAMOS**):
```bash
cfdisk /dev/nvme0n1
```

Choose **GPT** label type. Create this layout:

| Partition | Size | Type | Purpose |
|-----------|------|------|---------|
| nvme0n1p1 | 512M | EFI System | Boot/EFI |
| nvme0n1p2 | 8G | Linux swap | Swap (helps with the 16GB RAM under heavy gaming) |
| nvme0n1p3 | remainder | Linux filesystem | Root |

Write and quit.

### Format the Partitions

```bash
mkfs.fat -F 32 /dev/nvme0n1p1
mkswap /dev/nvme0n1p2
mkfs.ext4 /dev/nvme0n1p3
```

> **Alternative:** If you want btrfs with compression (good for the limited SSD),
> use `mkfs.btrfs /dev/nvme0n1p3` and mount with
> `-o noatime,ssd,compress=zstd,space_cache=v2,discard=async`
> This is what SteamOS does natively.

### Mount Everything

```bash
swapon /dev/nvme0n1p2
mount /dev/nvme0n1p3 /mnt
mkdir -p /mnt/boot
mount /dev/nvme0n1p1 /mnt/boot
```

---

## Phase 5: Install the Base System

> **Artix Wiki ref:** [Installation → Install base system](https://wiki.artixlinux.org/Main/Installation) —
> documents `basestrap` syntax and available init packages
> **Arch Wiki ref:** [Installation guide → Install essential packages](https://wiki.archlinux.org/title/Installation_guide#Install_essential_packages) —
> equivalent Arch step using `pacstrap` (Artix's `basestrap` is a fork of this)

```bash
basestrap /mnt base base-devel openrc elogind-openrc \
  linux linux-headers linux-firmware amd-ucode \
  grub efibootmgr os-prober \
  networkmanager networkmanager-openrc \
  pipewire pipewire-alsa pipewire-pulse wireplumber \
  nano vim git wget curl
```

**What each group does:**
- `base base-devel openrc elogind-openrc` — Artix core + session management
- `linux linux-headers linux-firmware amd-ucode` — kernel + AMD microcode
- `grub efibootmgr os-prober` — bootloader
- `networkmanager networkmanager-openrc` — WiFi after reboot
- `pipewire pipewire-alsa pipewire-pulse wireplumber` — audio stack (PipeWire runs as a per-user service; KDE/SDDM will autostart it via XDG — if audio doesn't work after login, check `wpctl status` and ensure PipeWire is in your XDG autostart)
- The rest — essential tools

### Generate fstab

```bash
fstabgen -U /mnt >> /mnt/etc/fstab
```

Verify it looks correct:
```bash
cat /mnt/etc/fstab
```

You should see entries for `/`, `/boot`, and swap.

---

## Phase 6: Chroot and Configure

> **Artix Wiki ref:** [Installation → Configure base system](https://wiki.artixlinux.org/Main/Installation) —
> uses `artix-chroot` (not `arch-chroot`), covers locale, hostname, service enabling
> **Arch Wiki ref:** [Installation guide → Localization](https://wiki.archlinux.org/title/Installation_guide#Localization),
> [Users and groups](https://wiki.archlinux.org/title/Users_and_groups) for useradd/group details

```bash
artix-chroot /mnt
```

### Timezone and Locale

```bash
# Change to your timezone (e.g. America/Chicago, Europe/London, Asia/Tokyo)
ln -sf /usr/share/zoneinfo/America/New_York /etc/localtime
hwclock --systohc

# Enable locale
echo "en_US.UTF-8 UTF-8" >> /etc/locale.gen
locale-gen
echo "LANG=en_US.UTF-8" > /etc/locale.conf
```

### Hostname

```bash
echo "steamdeck" > /etc/hostname

cat > /etc/hosts << 'EOF'
127.0.0.1   localhost
::1         localhost
127.0.1.1   steamdeck.localdomain steamdeck
EOF
```

### Console Keymap (optional)

```bash
echo "KEYMAP=us" > /etc/vconsole.conf
```

### Root Password and User

```bash
passwd
# set your root password

useradd -m -G wheel,audio,video,input,power -s /bin/bash deck
passwd deck

# Enable sudo for wheel group
EDITOR=nano visudo
# Uncomment: %wheel ALL=(ALL:ALL) ALL
```

### Enable Services

```bash
rc-update add NetworkManager default
rc-update add elogind boot
```

---

## Phase 7: Bootloader (GRUB)

> **Artix Wiki ref:** [Installation → GRUB section](https://wiki.artixlinux.org/Main/Installation) —
> Artix-specific `grub-install` flags
> **Arch Wiki ref:** [GRUB → UEFI systems](https://wiki.archlinux.org/title/GRUB#UEFI_systems) —
> full GRUB UEFI documentation,
> [Kernel parameters](https://wiki.archlinux.org/title/Kernel_parameters) for GRUB_CMDLINE options,
> [Steam Deck](https://wiki.archlinux.org/title/Steam_Deck) — source of the Van Gogh-specific kernel params

### Install GRUB for UEFI

```bash
grub-install --target=x86_64-efi --efi-directory=/boot --bootloader-id=Artix --recheck
```

### Configure Kernel Parameters

Edit `/etc/default/grub` and set the `GRUB_CMDLINE_LINUX_DEFAULT` line to:

```bash
GRUB_CMDLINE_LINUX_DEFAULT="quiet amd_iommu=off amdgpu.gttsize=8128 spi_amd.speed_dev=1 audit=0 fbcon=vc:2-6"
```

**What these do:**
- `amd_iommu=off` — fixes IOMMU issues on Van Gogh
- `amdgpu.gttsize=8128` — sets GPU translation table size correctly
- `spi_amd.speed_dev=1` — fixes SPI controller speed
- `audit=0` — disables kernel audit (unnecessary overhead)
- `fbcon=vc:2-6` — reserves VT1 for the display manager

Generate the config:
```bash
grub-mkconfig -o /boot/grub/grub.cfg
```

---

## Phase 8: Exit and Reboot

```bash
exit          # leave chroot
umount -R /mnt
swapoff /dev/nvme0n1p2
reboot
```

Remove the USB/microSD when it powers down. The Deck should boot into Artix.

### Switching to linux-zen (Recommended for Gaming)

The stock `linux` kernel works fine, but `linux-zen` includes scheduler and
interactivity patches that measurably improve gaming performance and input
latency on the Deck. Once your first boot is stable, switch:

```bash
# Install zen kernel + matching headers (headers required for DKMS modules)
sudo pacman -S linux-zen linux-zen-headers

# Regenerate GRUB to pick up the new kernel
sudo grub-mkconfig -o /boot/grub/grub.cfg

# Reboot into zen
sudo reboot
```

After reboot, verify you're on zen:
```bash
uname -r
# Should show something like: 6.12.x-zen1-1-zen
```

**Keep the stock `linux` package installed** — GRUB will show it as a fallback
boot entry in case zen causes issues.

> **Other kernel options:**
> - `linux-lts` — maximum stability over bleeding-edge features
> - Valve's `linux-neptune` from the jupiter repo — Deck-tuned kernel with all
>   Valve's patches pre-applied (most hardware-compatible, but tied to Valve's
>   release cadence)
>
> Any alternative kernel needs matching `-headers` package for DKMS to work.
>
> **Arch Wiki ref:** [Kernel](https://wiki.archlinux.org/title/Kernel) — overview of all available kernels

---

## Phase 9: Post-Boot Setup

> **Artix Wiki ref:** [Repositories](https://wiki.artixlinux.org/Main/Repositories) —
> covers enabling universe, Arch repos, and `artix-archlinux-support`
> **Arch Wiki ref:** [Unofficial user repositories](https://wiki.archlinux.org/title/Unofficial_user_repositories) for general repo concepts,
> [Steam Deck → User:Pongo1231](https://wiki.archlinux.org/title/User:Pongo1231/Arch_on_Steam_Deck) —
> documents the jupiter/holo repo setup and IgnorePkg strategy

Login as your user. Connect to WiFi:
```bash
sudo rc-service NetworkManager start
nmtui
# Select "Activate a connection", pick your WiFi, enter password
```

### Enable Arch Repositories

This is critical — you need Arch's repos for Mesa, Vulkan, Steam, and gaming packages.

```bash
sudo pacman -S artix-archlinux-support
```

Edit `/etc/pacman.conf` and add these at the **bottom**:

```ini
# Artix universe repo (may already be there)
[universe]
Server = https://universe.artixlinux.org/$arch
Server = https://mirror1.artixlinux.org/universe/$arch

# Arch Linux repos
[extra]
Include = /etc/pacman.d/mirrorlist-arch

[multilib]
Include = /etc/pacman.d/mirrorlist-arch
```

Import the Arch keyring:
```bash
sudo pacman-key --populate archlinux
sudo pacman -Syyu
```

### Add Valve's Steam Deck Repositories

These provide Deck-specific drivers and firmware. Add to `/etc/pacman.conf`:

```ini
[jupiter]
Server = https://steamdeck-packages.steamos.cloud/archlinux-mirror/$repo/os/$arch
SigLevel = Never

[holo]
Server = https://steamdeck-packages.steamos.cloud/archlinux-mirror/$repo/os/$arch
SigLevel = Never
```

```bash
sudo pacman -Syy
```

> **Important:** After installing packages from jupiter/holo, add them to
> `IgnorePkg` in pacman.conf so Arch's repos don't overwrite them on updates.

---

## Phase 10: Graphics, Vulkan, and Display

> **Arch Wiki ref:** [AMDGPU](https://wiki.archlinux.org/title/AMDGPU) — driver installation and config,
> [Vulkan](https://wiki.archlinux.org/title/Vulkan) — RADV vs AMDVLK (use RADV for Deck),
> [KDE](https://wiki.archlinux.org/title/KDE) — Plasma installation and Wayland/X11 session setup,
> [Steam Deck → Display](https://wiki.archlinux.org/title/Steam_Deck#Display) — rotation and refresh rate details

### GPU Drivers

```bash
sudo pacman -S mesa lib32-mesa vulkan-radeon lib32-vulkan-radeon \
  vulkan-icd-loader lib32-vulkan-icd-loader \
  xf86-video-amdgpu libva-mesa-driver mesa-vdpau
```

### KDE Plasma Desktop

```bash
sudo pacman -S plasma-meta kde-applications-meta sddm sddm-openrc
sudo rc-update add sddm default
```

### Display Rotation for Wayland/KDE

The Deck's LCD panel is natively portrait. In KDE on Wayland, it auto-detects
correctly in most cases. If it doesn't, go to:
**System Settings → Display and Monitor → Display Configuration** → set
rotation to landscape.

For X11, create `/etc/X11/xorg.conf.d/10-monitor.conf`:
```
Section "Monitor"
    Identifier "eDP"
    Option "Rotate" "right"
EndSection
```

---

## Phase 11: Steam Deck Platform Driver (Fan/TDP/ACPI)

> **Arch Wiki ref:** [Steam Deck → Fan control](https://wiki.archlinux.org/title/Steam_Deck#Fan_control) —
> documents steamdeck-dkms and the ACPI platform driver,
> [AUR helpers](https://wiki.archlinux.org/title/AUR_helpers) — for yay/paru installation,
> [Dynamic Kernel Module Support](https://wiki.archlinux.org/title/Dynamic_Kernel_Module_Support) — DKMS mechanics

This gives you fan control, TDP adjustment, and proper ACPI support:

```bash
# You'll need an AUR helper first
sudo pacman -S --needed base-devel git

# Install yay (or paru — paru is faster with better dependency solving,
# either works fine. Substitute 'paru' for 'yay' throughout if you prefer.)
cd /tmp
git clone https://aur.archlinux.org/yay.git
cd yay
makepkg -si

# Alternative: paru
# git clone https://aur.archlinux.org/paru.git
# cd paru
# makepkg -si

# Install DKMS and the Steam Deck platform driver
sudo pacman -S --needed dkms
yay -S steamdeck-dkms
```

This compiles a DKMS module for fan curves, power management, etc.

---

## Phase 12: Audio (LCD Model)

> **Arch Wiki ref:** [Steam Deck → Audio](https://wiki.archlinux.org/title/Steam_Deck#Audio) —
> LCD vs OLED firmware requirements, UCM profiles, crackling fixes,
> [PipeWire](https://wiki.archlinux.org/title/PipeWire) — full PipeWire/WirePlumber config,
> [Advanced Linux Sound Architecture](https://wiki.archlinux.org/title/Advanced_Linux_Sound_Architecture) — ALSA UCM troubleshooting

Good news: **LCD model audio works out of the box since kernel 6.1** (and you'll
be on 6.12+ in 2026). With the `pipewire` + `wireplumber` stack you installed
in Phase 5, audio should just work.

Ensure the UCM profiles are installed — these handle speaker/headphone switching:
```bash
sudo pacman -S alsa-ucm-conf
```

Verify:
```bash
# Check PipeWire is running
wpctl status

# Test audio
speaker-test -c 2 -t wav
```

If you get no sound, check that UCM profiles are present:
```bash
ls /usr/share/alsa/ucm2/conf.d/acp5x/
```

If that directory is empty after installing `alsa-ucm-conf`, you may need to
pull the Deck-specific configs from Valve's jupiter repo.

---

## Phase 13: Steam Installation

> **Arch Wiki ref:** [Steam](https://wiki.archlinux.org/title/Steam) — installation, Proton,
> launch options, common issues,
> [Steam/Troubleshooting](https://wiki.archlinux.org/title/Steam/Troubleshooting) — if Steam won't launch,
> [Gamepad](https://wiki.archlinux.org/title/Gamepad) — general Linux controller support

```bash
sudo pacman -S steam
```

Launch Steam from the application menu or terminal:
```bash
steam
```

Enable **Proton** in Steam → Settings → Compatibility → Enable Steam Play for
all titles.

### Proton-GE (Recommended)

Stock Proton works, but Proton-GE (GloriousEggroll's fork) has better
compatibility with many titles — extra patches, media codec fixes, and
game-specific workarounds that haven't landed in upstream Proton yet.

```bash
yay -S protonup-qt
```

Launch ProtonUp-Qt, select "Install for Steam", and grab the latest GE-Proton
build. Then in Steam per-game settings → Compatibility → force the GE version.

### Performance Overlay and Governor Tweaks

```bash
sudo pacman -S mangohud lib32-mangohud gamemode lib32-gamemode
```

- **MangoHud** — FPS/frametime/CPU/GPU overlay. Launch games with
  `mangohud %command%` in Steam launch options, or set `MANGOHUD=1` globally.
- **GameMode** — Feral Interactive's daemon that auto-tunes CPU governor,
  I/O priority, and GPU clocks when a game launches. Add
  `gamemoderun %command%` to Steam launch options.

Combined: `gamemoderun mangohud %command%`

---

## Phase 14: Controller Input (The Big One)

> **Arch Wiki ref:** [Steam Deck → Game controller](https://wiki.archlinux.org/title/Steam_Deck#Game_controller) —
> documents lizard mode, Steam remapping, and OpenSD,
> [Gamepad](https://wiki.archlinux.org/title/Gamepad) — general evdev/uinput controller architecture
> **Issue tracker:** [ValveSoftware/steam-for-linux#9097](https://github.com/ValveSoftware/steam-for-linux/issues/9097) —
> Steam Input systemd hard dependency on Artix
> **OpenSD docs:** https://codeberg.org/opensd/opensd — full userspace driver documentation

This is where the systemd absence hurts most. Steam Input relies on systemd for
controller enumeration on the Deck's built-in gamepad.

> **As of March 2026, this has not been fixed.** Valve's GitHub issue #9097
> has been open since January 2023 with no upstream resolution. There is no
> fallback path in Steam for non-systemd init systems. elogind gets you partial
> functionality (trackpads/buttons in lizard mode, some basic remapping) but
> full gyro, advanced per-game profiles, and haptic feedback customization
> remain broken through Steam Input. **OpenSD is the real solution here.**

### Option A: OpenSD (Recommended)

OpenSD is a lightweight, systemd-free userspace driver for the Deck's controls:

```bash
yay -S opensd-git
```

Configure via text files in `~/.config/opensd/`. The project has solid
documentation at: https://codeberg.org/opensd/opensd

OpenSD gives you full gamepad mapping, trackpad mouse emulation, and is actively
maintained.

### Option B: Run Steam with `--gamepadui` and hope

Steam's built-in controller support *partially* works without systemd — the
controls enter "lizard mode" (basic mouse/keyboard emulation) by default. Steam
may pick them up when running, but Steam Input's full remapping pipeline is
broken without systemd's logind.

### Option C: The elogind workaround

Artix's `elogind` provides *some* of logind's API surface. Some users report
partial Steam Input functionality with elogind properly configured. Test it:
```bash
# Verify elogind is running
rc-service elogind status
loginctl
```

If `loginctl` shows your session, Steam Input *may* partially work. YMMV.

---

## Phase 15: Quality of Life

> **Arch Wiki refs:**
> [fwupd](https://wiki.archlinux.org/title/Fwupd) — firmware update mechanics,
> [TLP](https://wiki.archlinux.org/title/TLP) — power management,
> [Bluetooth](https://wiki.archlinux.org/title/Bluetooth) — BlueZ setup,
> [Zram](https://wiki.archlinux.org/title/Zram) — compressed RAM swap,
> [Backlight](https://wiki.archlinux.org/title/Backlight) — brightness control via sysfs
> **Artix Wiki ref:** [OpenRC](https://wiki.artixlinux.org/Main/OpenRC) — for translating
> `systemctl enable/start` to `rc-update add` / `rc-service start` in all subsections below

### Firmware Updates

The Deck's firmware can be updated via fwupd:
```bash
sudo pacman -S fwupd
sudo fwupdmgr refresh
sudo fwupdmgr get-updates
sudo fwupdmgr update
```

### Power Management / TLP

```bash
sudo pacman -S tlp tlp-openrc
sudo rc-update add tlp default
sudo rc-service tlp start
```

### Bluetooth

```bash
sudo pacman -S bluez bluez-utils bluez-openrc
sudo rc-update add bluetoothd default
sudo rc-service bluetoothd start
```

### Zram (Better than swap for the Deck)

If you want to supplement or replace the swap partition, use manual zram setup for OpenRC:
```bash
# Manual zram setup for OpenRC
sudo modprobe zram
echo lz4 | sudo tee /sys/block/zram0/comp_algorithm
echo 4G | sudo tee /sys/block/zram0/disksize
sudo mkswap /dev/zram0
sudo swapon -p 100 /dev/zram0
```

To persist this, create an OpenRC local script at `/etc/local.d/zram.start`:

```bash
#!/bin/sh
modprobe zram
echo lz4 > /sys/block/zram0/comp_algorithm
echo 4G > /sys/block/zram0/disksize
mkswap /dev/zram0
swapon -p 100 /dev/zram0
```

Make it executable and enable the `local` service (required for `/etc/local.d/` scripts to run at boot):
```bash
sudo chmod +x /etc/local.d/zram.start
sudo rc-update add local default
```

---

## Known Issues and Workarounds

> **Arch Wiki ref:** [Steam Deck](https://wiki.archlinux.org/title/Steam_Deck) — most of these
> issues are documented in the various subsections of this page. Check the Talk page
> ([Talk:Steam Deck](https://wiki.archlinux.org/title/Talk:Steam_Deck)) for community discussion
> on unresolved bugs.

### 1. Steam Input / Controller Remapping
**Status:** Broken without systemd. Use OpenSD.

### 2. Gaming Mode (Deck UI)
**Status:** Not available. Gaming Mode is a SteamOS-specific shell (gamescope-session)
that's deeply tied to systemd and Valve's custom packages. On Artix you run Steam
in desktop mode. You *can* install gamescope and launch games through it:
```bash
sudo pacman -S gamescope
gamescope -w 1280 -h 800 -- steam
```
This gives you the compositor benefits (FSR upscaling, frame limiting) without
the full Deck UI.
> **Arch Wiki ref:** [Gamescope](https://wiki.archlinux.org/title/Gamescope) — full compositor options and flags

### 3. Suspend/Resume
**Status:** Partially works with elogind — roughly 70-80% reliable in practice.
The Deck's suspend relies on ACPI hooks that the steamdeck-dkms driver provides.
Random wake-from-sleep-on-battery failures and Bluetooth dropouts after resume
remain common complaints even on systemd distros, so don't assume this is purely
an init problem. Test with:
```bash
loginctl suspend
```
> **Arch Wiki ref:** [Power management/Suspend and hibernate](https://wiki.archlinux.org/title/Power_management/Suspend_and_hibernate) —
> non-systemd suspend methods; also see [Steam Deck → Bluetooth](https://wiki.archlinux.org/title/Steam_Deck#Bluetooth)
> for the LCD Bluetooth-suspend bug

### 4. Brightness Control
Should work through sysfs:
```bash
# Check available
ls /sys/class/backlight/
# Adjust (max is typically 100)
echo 50 | sudo tee /sys/class/backlight/amdgpu_bl1/brightness
```
KDE's brightness slider should pick this up automatically.

### 5. WiFi Power Save Issues
If WiFi drops or is unstable, **test first without any workaround** — newer
kernels (6.10+) and firmware updates have fixed power-save behavior for many
users. Only apply this if you're actually seeing drops:
```bash
echo "options ath11k_pci power_save=0" | sudo tee /etc/modprobe.d/ath11k.conf
```
The Steam Deck LCD uses a Qualcomm/Atheros WiFi chip (ath11k), not Intel.
On some kernel/firmware combos, forcing power_save=0 can actually cause *more*
instability than leaving it at default. Remove the file if things get worse.
> **Arch Wiki ref:** [Wireless network configuration → Power saving](https://wiki.archlinux.org/title/Network_configuration/Wireless#Power_saving)

---

## Summary: What Works vs What Doesn't

| Feature | Status | Notes |
|---------|--------|-------|
| Display (LCD) | Works | Needs rotation config |
| GPU acceleration | Works | Mesa + RADV |
| WiFi | Works | NetworkManager |
| Bluetooth | Works | BlueZ |
| Audio (speakers) | Works | Since kernel 6.1, install `alsa-ucm-conf` |
| Audio (headphones) | Works | UCM profiles handle switching |
| Steam (desktop mode) | Works | Standard Linux Steam |
| Proton / gaming | Works | Proton-GE recommended via ProtonUp-Qt |
| MangoHud + GameMode | Works | `gamemoderun mangohud %command%` |
| Fan control | Works | Via steamdeck-dkms |
| Built-in controls | Partial | Lizard mode only without OpenSD |
| Steam Input remap | Broken | systemd dep, #9097 still open March 2026 |
| Gaming Mode (Deck UI) | Not available | SteamOS-specific |
| Suspend/Resume | Partial | ~70-80% reliable, elogind + DKMS |
| Firmware updates | Works | fwupd |

---

## LogOS Relevance

This exercise maps directly to several LogOS design questions:

1. **Init freedom cost accounting** — You now have empirical data on exactly which
   Valve/Steam subsystems have hard systemd deps vs soft deps. This informs
   LogOS's init strategy for gaming workloads.

2. **Driver sovereignty** — The steamdeck-dkms + jupiter repo approach shows how
   vendor-specific drivers can be layered onto a generic kernel. LogOS could
   adopt a similar pattern for hardware-specific overlays.

3. **OpenSD as a model** — A clean, minimal userspace driver with zero bloat
   dependencies. This is exactly the kind of component LogOS should prefer
   over kernel-space alternatives where possible.

4. **Gamescope without Gaming Mode** — Proves you can get the compositor benefits
   (FSR, frame limiting, VRR) without the full SteamOS session manager. LogOS
   could ship this as a "gaming profile" launcher.

---

## If You Decide This Isn't Worth the Pain

No shame in it. Systemd-based alternatives that are Deck-tuned and actively
maintained in 2026:

| Distro | Base | Why Consider |
|--------|------|-------------|
| **Bazzite** | Fedora Atomic | Deck-tuned, immutable, gaming-focused, great community |
| **ChimeraOS** | Arch | Console-like experience, auto-updates, gamescope-session |
| **CachyOS** | Arch | Performance-patched kernels, BORE scheduler, gaming presets |
| **Nobara** | Fedora | GloriousEggroll's distro, gaming patches pre-applied |
| **SteamOS** | Arch (Valve fork) | The "it just works" option Valve designed for |

All of these use systemd and give you full Steam Input, Gaming Mode, and
plug-and-play controller support. The tradeoff is you lose init freedom,
system transparency, and the learning that comes from building it yourself.

For LogOS research purposes, the Artix install is still the right move — you
need to map the systemd dependency surface empirically, and you can't do that
from inside a systemd distro.

---

## License

This guide is provided as-is for educational and research purposes.
