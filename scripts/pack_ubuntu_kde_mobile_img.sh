#!/usr/bin/env bash
set -euo pipefail

# Unpack Ubuntu 24.04 Plasma Mobile ARM64 tarball (built on GitHub Actions ubuntu-24.04-arm) & pack eMMC image
# Usage: sudo ./pack_ubuntu_kde_mobile_img.sh [path/to/ubuntu-24.04-kde-mobile-arm64-rootfs.tar.gz]

if [[ $EUID -ne 0 ]]; then
    echo "Please run with sudo: sudo $0 [tarball]"
    exit 1
fi

TARBALL="${1:-/home/Ducthinh/Downloads/ubuntu-24.04-kde-mobile-arm64-rootfs.tar.gz}"
WORK_DIR="/home/Ducthinh/ubuntu-t385"
PMOS_DIR="/home/Ducthinh/samsung-t385-postmarketos"
OUT_DIR="$WORK_DIR/out"
ROOTFS="$WORK_DIR/rootfs-kde-mobile"
EMMC_IMG="$WORK_DIR/t385-kde-mobile-emmc.img"
EMMC_SIZE_MB=3600
KVER="7.1.3-msm89x7+"
DTB_SRC="$OUT_DIR/boot/msm8917-samsung-gta2slte-sd0.dtb"
[[ -f "$DTB_SRC" ]] || DTB_SRC="$OUT_DIR/boot/msm8917-samsung-gta2slte.dtb"

if [[ ! -f "$TARBALL" ]]; then
    echo "ERROR: Tarball not found: $TARBALL"
    exit 1
fi
if [[ ! -f "$OUT_DIR/boot/Image.gz" ]] || [[ ! -d "$OUT_DIR/lib/modules/$KVER" ]]; then
    echo "ERROR: Built kernel/modules not found in $OUT_DIR"
    exit 1
fi

echo "[1/5] Extracting $TARBALL -> $ROOTFS..."
rm -rf "$ROOTFS"
mkdir -p "$ROOTFS"
tar --numeric-owner -xzf "$TARBALL" -C "$ROOTFS"

echo "[2/5] Installing kernel, sd0.dtb, modules, firmware & UCM2..."
mkdir -p "$ROOTFS/boot/dtbs/qcom" "$ROOTFS/lib/modules" \
         "$ROOTFS/lib/firmware/wlan/prima" "$ROOTFS/lib/firmware/qcom" \
         "$ROOTFS/usr/share/alsa/ucm2/Samsung/gta2slte" \
         "$ROOTFS/usr/share/alsa/ucm2/conf.d/samsung-gta2slt" \
         "$ROOTFS/usr/share/alsa/ucm2/conf.d/samsung-gta2slte"

cp "$OUT_DIR/boot/Image.gz" "$ROOTFS/boot/vmlinuz-$KVER"
cp "$DTB_SRC" "$ROOTFS/boot/dtbs/qcom/msm8917-samsung-gta2slte.dtb"
cp -a "$OUT_DIR/lib/modules/$KVER" "$ROOTFS/lib/modules/"

for f in WCNSS_qcom_wlan_nv.bin WCNSS_cfg.dat WCNSS_wlan_dictionary.dat WCNSS_qcom_cfg.ini; do
    for d in "$PMOS_DIR/device" "$WORK_DIR/fw-backup/wlan/prima" "$WORK_DIR/rootfs-kde/lib/firmware/wlan/prima" "$WORK_DIR/rootfs/lib/firmware/wlan/prima"; do
        if [[ -f "$d/$f" ]]; then
            cp "$d/$f" "$ROOTFS/lib/firmware/wlan/prima/"
            break
        fi
    done
done

for fw in a300_pm4.fw a300_pfp.fw; do
    for d in "$WORK_DIR/fw-backup/qcom" "$WORK_DIR/rootfs-kde/lib/firmware/qcom" "$WORK_DIR/rootfs-gnome/lib/firmware/qcom" "/lib/firmware/qcom"; do
        if [[ -f "$d/$fw" ]]; then
            cp "$d/$fw" "$ROOTFS/lib/firmware/qcom/$fw"
            ln -sf "/lib/firmware/qcom/$fw" "$ROOTFS/lib/firmware/$fw"
            break
        fi
    done
done

if [[ -f "$WORK_DIR/repo-device/audio/HiFi.conf" ]]; then
    cp "$WORK_DIR/repo-device/audio/HiFi.conf" "$ROOTFS/usr/share/alsa/ucm2/Samsung/gta2slte/HiFi.conf"
    chmod 644 "$ROOTFS/usr/share/alsa/ucm2/Samsung/gta2slte/HiFi.conf"
fi
if [[ -f "$WORK_DIR/repo-device/audio/gta2slte.conf" ]]; then
    cp "$WORK_DIR/repo-device/audio/gta2slte.conf" "$ROOTFS/usr/share/alsa/ucm2/Samsung/gta2slte/gta2slte.conf"
    chmod 644 "$ROOTFS/usr/share/alsa/ucm2/Samsung/gta2slte/gta2slte.conf"
    ln -sf ../../Samsung/gta2slte/gta2slte.conf "$ROOTFS/usr/share/alsa/ucm2/conf.d/samsung-gta2slt/samsung-gta2slte.conf"
    ln -sf ../../Samsung/gta2slte/gta2slte.conf "$ROOTFS/usr/share/alsa/ucm2/conf.d/samsung-gta2slte/samsung-gta2slte.conf"
fi

mkdir -p "$ROOTFS/etc/initramfs-tools" "$ROOTFS/etc/modules-load.d"
printf "libcomposite\nusb_f_ncm\n" > "$ROOTFS/etc/initramfs-tools/modules"
echo "wcn36xx" > "$ROOTFS/etc/modules-load.d/wcn36xx.conf"

echo "[3/5] Installing SM-T385 services (LightDM autologin Plasma Mobile, charging, USB SSH)..."
SESSION_NAME="plasma-mobile"
for cand in plasma-mobile plasmamobile plasmawayland; do
    if [[ -f "$ROOTFS/usr/share/wayland-sessions/${cand}.desktop" ]]; then
        SESSION_NAME="$cand"
        break
    fi
done
echo " -> Detected Wayland session: $SESSION_NAME"

mkdir -p "$ROOTFS/etc/lightdm/lightdm.conf.d"
cat > "$ROOTFS/etc/lightdm/lightdm.conf.d/50-gta2slte-kde-mobile.conf" << EOF
[Seat:*]
autologin-user=ubuntu
autologin-user-timeout=0
user-session=$SESSION_NAME
EOF

cat >> "$ROOTFS/etc/environment" << 'EOF'
KWIN_COMPOSE=O2ES
KWIN_DRM_NO_AMS=1
KWIN_DRM_USE_MODIFIERS=0
KWIN_DRM_NO_DIRECT_SCANOUT=1
EOF

# Prevent suspend (stmfts touchscreen does not resume cleanly after suspend-to-RAM)
for target in sleep.target suspend.target hibernate.target hybrid-sleep.target; do
    ln -sf /dev/null "$ROOTFS/etc/systemd/system/$target"
done

# Default landscape orientation (90 deg right) on Plasma Mobile login
mkdir -p "$ROOTFS/home/ubuntu/.config/autostart"
cat > "$ROOTFS/home/ubuntu/.config/autostart/t385-landscape.desktop" << 'EOF'
[Desktop Entry]
Type=Application
Name=SM-T385 Landscape Orientation
Exec=sh -c "sleep 4 && QT_QPA_PLATFORM=wayland kscreen-doctor output.DSI-1.rotation.right"
X-KDE-autostart-after=panel
EOF
chown -R 1000:1000 "$ROOTFS/home/ubuntu/.config"

mkdir -p "$ROOTFS/etc/NetworkManager/conf.d"
printf "[connection]\nwifi.powersave = 2\n" > "$ROOTFS/etc/NetworkManager/conf.d/wifi-powersave.conf"
printf "[keyfile]\nunmanaged-devices=interface-name:usb0;interface-name:enxdeadbeefcafe;mac:de:ad:be:ef:ca:fe\n" > "$ROOTFS/etc/NetworkManager/conf.d/99-unmanaged-usb0.conf"

if [[ -f "$ROOTFS/etc/default/zramswap" ]]; then
    sed -i 's/^#*PERCENT=.*/PERCENT=75/' "$ROOTFS/etc/default/zramswap"
fi

cat > "$ROOTFS/usr/local/sbin/t385-modem-fw.sh" << 'EOF'
#!/bin/sh
mkdir -p /mnt/apnhlos /mnt/modem /lib/firmware
if [ -e /dev/disk/by-partlabel/apnhlos ]; then
    mount -o ro /dev/disk/by-partlabel/apnhlos /mnt/apnhlos 2>/dev/null || true
    for f in /mnt/apnhlos/image/wcnss.* /mnt/apnhlos/image/adsp.* /mnt/apnhlos/image/venus.*; do
        [ -e "$f" ] && ln -sf "$f" "/lib/firmware/$(basename "$f")"
    done
fi
if [ -e /dev/disk/by-partlabel/modem ]; then
    mount -o ro /dev/disk/by-partlabel/modem /mnt/modem 2>/dev/null || true
    for f in /mnt/modem/image/adsp.* /mnt/modem/image/wcnss.* /mnt/modem/image/venus.*; do
        [ -e "$f" ] && ln -sf "$f" "/lib/firmware/$(basename "$f")"
    done
fi
EOF
chmod 755 "$ROOTFS/usr/local/sbin/t385-modem-fw.sh"

cat > "$ROOTFS/etc/systemd/system/t385-modem-fw.service" << 'EOF'
[Unit]
Description=Link SM-T385 firmware from apnhlos & modem
DefaultDependencies=no
After=local-fs.target
Before=t385-remoteproc.service

[Service]
Type=oneshot
ExecStart=/usr/local/sbin/t385-modem-fw.sh
RemainAfterExit=yes

[Install]
WantedBy=multi-user.target
EOF

cat > "$ROOTFS/usr/local/sbin/t385-remoteproc.sh" << 'EOF'
#!/bin/sh
sleep 2
for r in /sys/class/remoteproc/remoteproc*; do
    name=$(cat "$r/name" 2>/dev/null || true)
    state=$(cat "$r/state" 2>/dev/null || true)
    case "$name" in
        *a204000*|*adsp*)
            [ "$state" = "offline" ] && echo start > "$r/state" 2>/dev/null || true
            ;;
    esac
done
EOF
chmod 755 "$ROOTFS/usr/local/sbin/t385-remoteproc.sh"

cat > "$ROOTFS/etc/systemd/system/t385-remoteproc.service" << 'EOF'
[Unit]
Description=Start WCNSS & ADSP remoteprocs
After=t385-modem-fw.service
Wants=t385-modem-fw.service

[Service]
Type=oneshot
ExecStart=/usr/local/sbin/t385-remoteproc.sh
RemainAfterExit=yes

[Install]
WantedBy=multi-user.target
EOF

cp "$WORK_DIR/repo-device/scripts/t385-charger-enable.sh" "$ROOTFS/usr/local/sbin/t385-charger-enable.sh"
chmod 755 "$ROOTFS/usr/local/sbin/t385-charger-enable.sh"

cat > "$ROOTFS/etc/systemd/system/t385-charger-enable.service" << 'EOF'
[Unit]
Description=Enable SM-T385 SM5703 hardware charging (TLMM GPIO 129) & notify UPower
After=local-fs.target upower.service

[Service]
Type=simple
ExecStart=/usr/local/sbin/t385-charger-enable.sh
Restart=always
RestartSec=2

[Install]
WantedBy=multi-user.target
EOF

cat > "$ROOTFS/usr/local/sbin/t385-usb-net.sh" << 'EOF'
#!/bin/sh
modprobe libcomposite || true
G=/sys/kernel/config/usb_gadget/g1
if [ ! -d "$G" ]; then
    mkdir -p "$G"
    echo 0x18d1 > "$G/idVendor"
    echo 0x4ee7 > "$G/idProduct"
    mkdir -p "$G/strings/0x409"
    echo "Samsung" > "$G/strings/0x409/manufacturer"
    echo "SM-T385 Ubuntu Plasma Mobile" > "$G/strings/0x409/product"
    echo "gta2slte" > "$G/strings/0x409/serialnumber"
    mkdir -p "$G/configs/c.1/strings/0x409"
    echo "NCM" > "$G/configs/c.1/strings/0x409/configuration"
    mkdir -p "$G/functions/ncm.usb0"
    echo "de:ad:be:ef:ca:fe" > "$G/functions/ncm.usb0/dev_addr"
    echo "ba:ad:f0:0d:ca:fe" > "$G/functions/ncm.usb0/host_addr"
    ln -s "$G/functions/ncm.usb0" "$G/configs/c.1/"
    UDC=$(ls /sys/class/udc | head -n1)
    [ -n "$UDC" ] && echo "$UDC" > "$G/UDC"
fi
IFACE=""
for i in $(seq 1 20); do
    for net in /sys/class/net/*; do
        [ -f "$net/address" ] || continue
        mac=$(cat "$net/address" 2>/dev/null || true)
        if [ "$mac" = "de:ad:be:ef:ca:fe" ]; then
            IFACE=$(basename "$net")
            break 2
        fi
    done
    sleep 0.5
done
if [ -n "$IFACE" ]; then
    ip link set "$IFACE" up 2>/dev/null || true
    ip addr replace 10.15.19.82/24 dev "$IFACE" 2>/dev/null || true
fi
EOF
chmod 755 "$ROOTFS/usr/local/sbin/t385-usb-net.sh"

cat > "$ROOTFS/etc/systemd/system/t385-usb-net.service" << 'EOF'
[Unit]
Description=USB NCM debug SSH network (10.15.19.82)
After=systemd-modules-load.service

[Service]
Type=oneshot
ExecStart=/usr/local/sbin/t385-usb-net.sh
RemainAfterExit=yes

[Install]
WantedBy=multi-user.target
EOF

cp "$WORK_DIR/repo-device/scripts/to-android" "$ROOTFS/usr/local/bin/to-android"
cp "$WORK_DIR/repo-device/scripts/otg-on" "$ROOTFS/usr/local/bin/otg-on"
cp "$WORK_DIR/repo-device/scripts/otg-off" "$ROOTFS/usr/local/bin/otg-off"
chmod 755 "$ROOTFS/usr/local/bin/to-android" "$ROOTFS/usr/local/bin/otg-on" "$ROOTFS/usr/local/bin/otg-off"

mkdir -p "$ROOTFS/etc/systemd/system/multi-user.target.wants"
for svc in t385-modem-fw.service t385-remoteproc.service t385-charger-enable.service t385-usb-net.service; do
    ln -sf "/etc/systemd/system/$svc" "$ROOTFS/etc/systemd/system/multi-user.target.wants/$svc"
done

echo "[4/5] Generating initramfs for $KVER..."
cp -f /usr/bin/qemu-aarch64-static "$ROOTFS/usr/bin/"
mount --bind /dev "$ROOTFS/dev"
mount --bind /dev/pts "$ROOTFS/dev/pts"
mount -t proc proc "$ROOTFS/proc"
mount -t sysfs sysfs "$ROOTFS/sys"
cleanup_chroot() {
    umount -lf "$ROOTFS/dev/pts" 2>/dev/null || true
    umount -lf "$ROOTFS/dev" 2>/dev/null || true
    umount -lf "$ROOTFS/proc" 2>/dev/null || true
    umount -lf "$ROOTFS/sys" 2>/dev/null || true
}
trap cleanup_chroot EXIT
chroot "$ROOTFS" update-initramfs -c -k "$KVER"
cleanup_chroot
trap - EXIT
rm -f "$ROOTFS/usr/bin/qemu-aarch64-static"

echo "[5/5] Packing eMMC userdata image ($EMMC_IMG, ${EMMC_SIZE_MB}MB, UUID=2545a9f1-48f6-449a-9064-0cded9ba44c2)..."
cat > "$ROOTFS/etc/fstab" << 'EOF'
UUID=2545a9f1-48f6-449a-9064-0cded9ba44c2 / ext4 defaults,noatime 0 1
EOF

rm -f "$EMMC_IMG"
mke2fs -t ext4 -L kde-mobile-root -U 2545a9f1-48f6-449a-9064-0cded9ba44c2 -d "$ROOTFS" "$EMMC_IMG" "${EMMC_SIZE_MB}M"
e2fsck -f -n "$EMMC_IMG"
echo "DONE: $EMMC_IMG"
