#!/bin/bash
set -e

echo "========================================================"
echo " NovOS ISO Builder "
echo "========================================================"

WORKSPACE_DIR="/build"
OUTPUT_DIR="${WORKSPACE_DIR}/output"
ISO_DIR="${OUTPUT_DIR}/iso"
ROOTFS_DIR="${OUTPUT_DIR}/rootfs"

mkdir -p "$ISO_DIR/boot/grub"
mkdir -p "$ISO_DIR/isolinux"
mkdir -p "$ROOTFS_DIR"

echo "[1/6] Downloading Alpine Linux Mini RootFS..."
ALPINE_VERSION="3.19.1"
ARCH="x86_64"
ROOTFS_URL="https://dl-cdn.alpinelinux.org/alpine/v3.19/releases/${ARCH}/alpine-minirootfs-${ALPINE_VERSION}-${ARCH}.tar.gz"

cd "$OUTPUT_DIR"
if [ ! -f "alpine-rootfs.tar.gz" ]; then
    wget -qO alpine-rootfs.tar.gz "$ROOTFS_URL"
fi
tar -xf alpine-rootfs.tar.gz -C "$ROOTFS_DIR"

echo "[2/6] Preparing Chroot Environment..."
cp /etc/resolv.conf "$ROOTFS_DIR/etc/resolv.conf"

# Copy our custom configurations
cp -r "${WORKSPACE_DIR}/rootfs/"* "$ROOTFS_DIR/"
mkdir -p "$ROOTFS_DIR/opt/novos"
cp "${WORKSPACE_DIR}/index.html" "$ROOTFS_DIR/opt/novos/index.html"

# Make sure scripts are executable
chmod +x "$ROOTFS_DIR/etc/X11/xinit/xinitrc"
chmod +x "$ROOTFS_DIR/etc/xdg/openbox/autostart"
chmod +x "$ROOTFS_DIR/etc/profile.d/novos.sh"

echo "[3/6] Installing Packages inside Chroot..."
chroot "$ROOTFS_DIR" /bin/sh -c "
apk update && \
apk add --no-cache \
    linux-lts \
    linux-firmware \
    openrc \
    eudev \
    xorg-server \
    xf86-video-vesa \
    xf86-input-evdev \
    xf86-input-libinput \
    xinit \
    openbox \
    chromium \
    dbus && \
rc-update add devfs sysinit && \
rc-update add dmesg sysinit && \
rc-update add mdev sysinit && \
rc-update add udev sysinit && \
rc-update add hwclock boot && \
rc-update add modules boot && \
rc-update add sysctl boot && \
rc-update add hostname boot && \
rc-update add bootmisc boot && \
rc-update add syslog boot && \
rc-update add dbus boot
"

echo "[4/6] Extracting Kernel and Initramfs..."
cp "$ROOTFS_DIR/boot/vmlinuz-lts" "$ISO_DIR/boot/vmlinuz"
cp "$ROOTFS_DIR/boot/initramfs-lts" "$ISO_DIR/boot/initramfs"

echo "[5/6] Building SquashFS..."
rm -f "$ISO_DIR/boot/rootfs.sfs"
mksquashfs "$ROOTFS_DIR" "$ISO_DIR/boot/rootfs.sfs" -comp xz -b 1M

echo "[6/6] Generating ISO..."
# Setup bootloader configs
cp "${WORKSPACE_DIR}/grub/grub.cfg" "$ISO_DIR/boot/grub/grub.cfg"
cp "${WORKSPACE_DIR}/isolinux/isolinux.cfg" "$ISO_DIR/isolinux/isolinux.cfg"

# Copy isolinux binaries (from host Alpine)
cp /usr/share/syslinux/isolinux.bin "$ISO_DIR/isolinux/"
cp /usr/share/syslinux/ldlinux.c32 "$ISO_DIR/isolinux/"
cp /usr/share/syslinux/libcom32.c32 "$ISO_DIR/isolinux/"
cp /usr/share/syslinux/libutil.c32 "$ISO_DIR/isolinux/"
cp /usr/share/syslinux/vesamenu.c32 "$ISO_DIR/isolinux/"

cd "$OUTPUT_DIR"
xorriso -as mkisofs \
    -iso-level 3 \
    -full-iso9660-filenames \
    -volid "NOVOS" \
    -eltorito-boot isolinux/isolinux.bin \
    -eltorito-catalog isolinux/boot.cat \
    -no-emul-boot -boot-load-size 4 -boot-info-table \
    -isohybrid-mbr /usr/share/syslinux/isohdpfx.bin \
    -eltorito-alt-boot \
    -e EFI/boot/bootx64.efi \
    -no-emul-boot -isohybrid-gpt-basdat \
    -output novos.iso \
    "$ISO_DIR"

echo "========================================================"
echo " ISO Generation Complete! "
echo " Saved to output/novos.iso"
echo "========================================================"
