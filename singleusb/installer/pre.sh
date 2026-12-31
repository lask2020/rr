#!/bin/sh
# VS600HD single-USB installer for NVMe/SATA SSD.
# On first boot it downloads the prebuilt disk image from the GitHub release
# and writes it raw to the first internal NVMe/SATA disk (>= 28 GiB).
# Requires network and a USB flash drive with at least 4.8 GiB free after
# RR expands its loader partition (8 GiB flash is marginal; 16 GiB+ safe).

BASE="https://github.com/lask2020/rr/releases/download/vs600hd-1.2"
EXPECTED_XZ_SHA="1c0a724bb26d2163135880369337c57bf2308eebc422bbd309b84cc83c53ad9d"
NEED_KB=4800000

# If an existing DSM system is already on an internal disk, let RR boot it.
if [ -n "$(blkid -L SYNOROOT 2>/dev/null)" ]; then
    return 0
fi

find_target() {
    for d in /sys/block/nvme* /sys/block/sd* /sys/block/*; do
        [ -d "$d" ] || continue
        n="${d##*/}"
        case "$n" in loop*|ram*|zram*|sr*|dm-*|md-*|synoboot*) continue ;; esac
        [ -e "$d/partition" ] && continue
        dev="/dev/$n"
        [ "$dev" = "$LOADER_DISK" ] && continue
        [ "$(cat "$d/removable" 2>/dev/null || echo 0)" = "1" ] && continue
        if [ -e "$d/device" ]; then
            p="$(readlink -f "$d/device" 2>/dev/null)"
            case "$p" in *"/usb"*) continue ;; esac
        fi
        size="$(blockdev --getsize64 "$dev" 2>/dev/null || echo 0)"
        [ "$size" -ge 30064771072 ] || continue
        echo "$dev"
        return 0
    done
    return 1
}

TARGET="$(find_target)"
if [ -z "$TARGET" ]; then
    echo "VS600HD installer: no internal NVMe/SATA disk >= 28 GiB found."
    return 0
fi

# Pick a loader partition with enough room for the downloaded image.
STORE=""
for d in /mnt/p3 /mnt/p4; do
    [ -d "$d" ] || continue
    free_kb="$(df -k "$d" | awk 'NR==2{print $4}')"
    if [ "${free_kb:-0}" -ge "$NEED_KB" ]; then
        STORE="$d"
        break
    fi
done
if [ -z "$STORE" ]; then
    echo "VS600HD installer: not enough free space on the USB flash. Use a >= 16 GiB flash drive."
    return 0
fi

i=0
while [ "$i" -lt 30 ]; do
    /sbin/ip route 2>/dev/null | grep -q "default" && break
    sleep 2
    i=$((i+1))
done
if ! /sbin/ip route 2>/dev/null | grep -q "default"; then
    echo "VS600HD installer: network is not ready. Check the network cable/DHCP."
    return 0
fi

WORK="$STORE/.vs600hd-download"
rm -rf "$WORK"
mkdir -p "$WORK"

echo "VS600HD installer: downloading disk image from GitHub..."
for p in part00 part01 part02; do
    echo "  downloading $p ..."
    curl -k -L --fail --retry 3 -sS -o "$WORK/$p" "$BASE/vs600hd-28g.img.xz.$p" || {
        echo "VS600HD installer: download failed: $p"
        rm -rf "$WORK"
        return 1
    }
done

echo "VS600HD installer: verifying download..."
sha="$(cat "$WORK/part00" "$WORK/part01" "$WORK/part02" | sha256sum | awk '{print $1}')"
if [ "$sha" != "$EXPECTED_XZ_SHA" ]; then
    echo "VS600HD installer: checksum mismatch: $sha"
    rm -rf "$WORK"
    return 1
fi

echo "VS600HD installer: writing image to $TARGET (ALL DATA WILL BE ERASED)"
dd if=/dev/zero of="$TARGET" bs=1M count=32 conv=fsync >/dev/null 2>&1 || true
cat "$WORK/part00" "$WORK/part01" "$WORK/part02" | xz -dc | dd of="$TARGET" bs=16M conv=fsync status=progress || {
    echo "VS600HD installer: failed while writing $TARGET"
    rm -rf "$WORK"
    return 1
}
rm -rf "$WORK"
sync
partprobe "$TARGET" 2>/dev/null || true
udevadm settle 2>/dev/null || true
sync
echo "VS600HD installer: image written to $TARGET."
echo "VS600HD installer: rebooting. You can remove the USB flash after the reboot starts."
reboot -f
