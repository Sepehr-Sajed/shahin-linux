#!/usr/bin/env bash
# Shahin Linux build script
# Base: Debian 13 (trixie) | Desktop: XFCE | Tool: live-build
# Run on a Debian/Ubuntu machine as root:  sudo ./build-shahin-linux.sh
set -euo pipefail

VERSION="1.0"
WORK="${1:-$PWD/shahin-linux-build}"

[[ $EUID -eq 0 ]] || { echo "Please run as root (sudo)."; exit 1; }

echo ">> Installing build tools..."
apt-get update
apt-get install -y live-build debootstrap squashfs-tools xorriso

mkdir -p "$WORK" && cd "$WORK"

echo ">> Configuring Shahin Linux..."
lb config \
  --distribution trixie \
  --architectures amd64 \
  --archive-areas "main contrib non-free-firmware" \
  --binary-images iso-hybrid \
  --debian-installer live \
  --iso-application "Shahin Linux" \
  --iso-publisher "Shahin Linux" \
  --iso-volume "SHAHIN_${VERSION}" \
  --bootappend-live "boot=live components quiet splash hostname=shahin username=shahin locales=en_US.UTF-8"

# ---- Package list: edit this to add or remove software ----
mkdir -p config/package-lists
cat > config/package-lists/shahin.list.chroot <<'PKGS'
# Desktop
xfce4
xfce4-goodies
lightdm
lightdm-gtk-greeter
# Apps
firefox-esr
thunar-archive-plugin
file-roller
mousepad
vlc
# System
network-manager
network-manager-gnome
sudo
firmware-linux
firmware-misc-nonfree
fonts-noto
# Everyday use
libreoffice
libreoffice-gtk3
evince
ristretto
gnome-disk-utility
cups
system-config-printer
blueman
pipewire-audio
pavucontrol
flatpak
gnome-software-plugin-flatpak
gnome-software
# Handy tools
git
curl
wget
htop
vim
fastfetch
PKGS

# ---- Branding hook (runs inside the image at build time) ----
mkdir -p config/hooks/normal
cat > config/hooks/normal/0100-shahin-branding.hook.chroot <<'HOOK'
#!/bin/sh
set -e
cat > /usr/lib/os-release <<'EOF'
PRETTY_NAME="Shahin Linux 1.0"
NAME="Shahin Linux"
VERSION_ID="1.0"
VERSION="1.0"
ID=shahin
ID_LIKE=debian
HOME_URL="https://example.com/shahin"
EOF
echo "Shahin Linux 1.0 \n \l" > /etc/issue
echo "Welcome to Shahin Linux." > /etc/motd
HOOK
chmod +x config/hooks/normal/0100-shahin-branding.hook.chroot

echo ">> Building ISO (this takes a while and downloads ~2 GB)..."
lb build 2>&1 | tee build.log

ISO="$(ls -1 *.iso | head -n1)"
mv "$ISO" "shahin-linux-${VERSION}-amd64.iso"
sha256sum "shahin-linux-${VERSION}-amd64.iso" > "shahin-linux-${VERSION}-amd64.iso.sha256"
echo ">> Done: $WORK/shahin-linux-${VERSION}-amd64.iso"
echo ">> Test it: qemu-system-x86_64 -m 4G -enable-kvm -cdrom shahin-linux-${VERSION}-amd64.iso"
