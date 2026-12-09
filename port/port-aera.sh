#!/usr/bin/env bash
#
# Copyright (C) 2024-2026 The AERA Recovery Project
# SPDX-License-Identifier: Apache-2.0
#
# Port an existing AERA recovery image (donor device) to Clyra hardware
# (ruan / dizi) instead of building the whole AOSP tree:
#
#   1. take the donor recovery.img from an AERA release ZIP
#   2. Keep ramdisk-only recovery (kernel is NOT embedded - it's flashed
#      separately to the boot partition via Clyra-Flip AnyKernel zip)
#   3. overlay the Clyra device fixes into the ramdisk
#   4. repack the boot image (header v4, same geometry as donor)
#
# Usage:
#   port/port-aera.sh <donor.zip|donor.img|url> <output.img>
#
# Environment:
#   WORK_DIR   working directory (default: a fresh mktemp -d)

set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DONOR_IN="${1:?donor zip/img/url required}"
OUT_IMG="${2:?output image required}"
WORK="${WORK_DIR:-$(mktemp -d)}"

log() { echo "[port] $*" >&2; }

mkdir -p "$WORK"

download_if_url() {
    local src="$1" dst="$2"
    case "$src" in
        http://*|https://*)
            log "downloading $src"
            curl -fL --retry 3 --retry-delay 5 -o "$dst" "$src"
            echo "$dst"
            ;;
        *)
            echo "$src"
            ;;
    esac
}

# ---------------------------------------------------------------- donor image
DONOR_LOCAL=$(download_if_url "$DONOR_IN" "$WORK/donor-download")
DONOR_DIR="$WORK/donor"
mkdir -p "$DONOR_DIR"
# Detect the donor type by file magic, not by extension: release URLs often
# have no .zip suffix (e.g. .../downloads/<uuid>).
if [ "$(head -c2 "$DONOR_LOCAL")" = "PK" ]; then
    log "donor package is a ZIP archive"
    unzip -o -q "$DONOR_LOCAL" -d "$DONOR_DIR"
    RECOVERY_IMG=$(find "$DONOR_DIR" -name 'recovery.img' | head -1)
    [ -n "${RECOVERY_IMG:-}" ] || RECOVERY_IMG=$(find "$DONOR_DIR" -iname '*.img' | head -1)
else
    RECOVERY_IMG="$DONOR_LOCAL"
fi
[ -n "${RECOVERY_IMG:-}" ] || { log "recovery.img not found in donor package"; exit 1; }
log "donor recovery image: $RECOVERY_IMG"

# ------------------------------------------------------------------ unpack boot v4
UNPACKED="$WORK/unpacked"
python3 "$ROOT/port/bootimg_v4.py" unpack "$RECOVERY_IMG" "$UNPACKED"

# ------------------------------------------------------------------ ramdisk unpack
RAMDISK="$UNPACKED/ramdisk"
MAGIC=$(od -An -tx1 -N4 "$RAMDISK" | tr -d ' \n')
case "$MAGIC" in
    1f8b*)     FMT=gzip ;;
    02214c18) FMT=lz4-legacy ;;
    04224d18) FMT=lz4 ;;
    28b52ffd) FMT=zstd ;;
    fd377a58) FMT=xz ;;
    *)         FMT=none ;;
esac
log "ramdisk compression: $FMT ($MAGIC)"

decompress() {
    case "$FMT" in
        gzip)     gzip -dc "$RAMDISK" ;;
        lz4-legacy|lz4) lz4 -d -c "$RAMDISK" ;;
        zstd)     zstd -dc "$RAMDISK" ;;
        xz)       xz -dc "$RAMDISK" ;;
        *)        cat "$RAMDISK" ;;
    esac
}
compress() {
    case "$FMT" in
        gzip)      gzip -9 -c ;;
        lz4-legacy) lz4 -l -9 -c ;;
        lz4)       lz4 -9 -c ;;
        zstd)      zstd -19 -c ;;
        xz)        xz -9 -c ;;
        *)         cat ;;
    esac
}

decompress > "$WORK/ramdisk.cpio"
mkdir -p "$WORK/root"
(cd "$WORK/root" && cpio -idm --quiet < "$WORK/ramdisk.cpio")

# ------------------------------------------------------------ Clyra overlay
# Only the device fixes are overlaid. No prop.default is shipped (the
# personality engine sets identity at runtime). init.recovery.usb.rc is the
# USB gadget init from the working noble6 tree, matching the init and vendor
# KeyMint stack we ship.
OVERLAY_FILES="
init.recovery.qcom.rc
init.recovery.usb.rc
system/bin/unified-script.sh
system/bin/set-device
system/bin/aera-audio-bootstrap
system/bin/runatboot.sh
system/bin/pre_rom_flash.sh
system/bin/otg-watch.sh
system/bin/otg-mode.sh
system/bin/adsp-charger.sh
system/bin/cpu-temp.sh
system/bin/select-modules.sh
system/bin/usb-rebind.sh
system/bin/logsaver.sh
system/bin/setup-blockdev.sh
system/etc/recovery.fstab
system/etc/twrp.flags
system/etc/task_profiles.json
system/etc/vintf/manifest.xml
"
for f in $OVERLAY_FILES; do
    src="$ROOT/recovery/root/$f"
    [ -f "$src" ] || { log "missing overlay file: $src"; exit 1; }
    mkdir -p "$WORK/root/$(dirname "$f")"
    cp -f "$src" "$WORK/root/$f"
    case "$f" in
        system/bin/*) chmod 0755 "$WORK/root/$f" ;;
    esac
    log "overlaid $f"
done

# bbx_applets.lst lives at recovery/root/bbx_applets.lst but belongs at
# /system/etc/bbx_applets.lst in the ramdisk (runatboot.sh reads it there;
# device.mk installs it the same way).
if [ -f "$ROOT/recovery/root/bbx_applets.lst" ]; then
    mkdir -p "$WORK/root/system/etc"
    cp -f "$ROOT/recovery/root/bbx_applets.lst" "$WORK/root/system/etc/bbx_applets.lst"
    log "overlaid bbx_applets.lst -> system/etc/"
fi

# Vendor ramdisk files: KeyMint/qseecom stack (binaries, libs, init rc, vintf
# manifests, ueventd rules) and Novatek touch firmware. Without the KeyMint
# stack keystore2 aborts and the AERA UI never leaves its logo.
# Also mirrored to /system/etc/firmware: the kernel searches /etc/firmware
# first, and /vendor is a mount point on the device (the real vendor
# partition shadows ramdisk files there).
if [ -d "$ROOT/recovery/root/vendor" ]; then
    mkdir -p "$WORK/root/vendor"
    cp -rf "$ROOT"/recovery/root/vendor/. "$WORK/root/vendor/"
    log "overlaid vendor/ tree ($(find "$ROOT/recovery/root/vendor" -type f | wc -l) files)"

    if [ -d "$ROOT/recovery/root/vendor/firmware" ]; then
        mkdir -p "$WORK/root/system/etc/firmware"
        cp -f "$ROOT"/recovery/root/vendor/firmware/* "$WORK/root/system/etc/firmware/"
        log "overlaid system/etc/firmware ($(ls "$WORK/root/system/etc/firmware" | wc -l) files)"
    fi
fi

# ------------------------------------------------------------ release stamp
# Record the release version in the ramdisk so the recovery reports the
# version that was actually shipped (unified-script.sh reads this at boot
# and sets ro.aera.version).
if [ -n "${RELEASE_VERSION:-}" ]; then
    mkdir -p "$WORK/root/system/etc"
    printf '%s\n' "$RELEASE_VERSION" > "$WORK/root/system/etc/aera-release"
    log "stamped release version: $RELEASE_VERSION"
fi

# ------------------------------------------------------------ ramdisk repack
(
    cd "$WORK/root"
    if find . -print0 | cpio --null --owner 0:0 -o -H newc --quiet > "$WORK/ramdisk.cpio" 2>/dev/null; then
        :
    elif find . -print0 | cpio --null -o -H newc --quiet > "$WORK/ramdisk.cpio" 2>/dev/null; then
        :
    else
        # toybox cpio (no --null/--owner support)
        find . | cpio -o -H newc --quiet > "$WORK/ramdisk.cpio"
    fi
)
compress < "$WORK/ramdisk.cpio" > "$UNPACKED/ramdisk"

# ------------------------------------------------------------------- pack image
mkdir -p "$(dirname "$OUT_IMG")"
python3 "$ROOT/port/bootimg_v4.py" pack "$UNPACKED" "$OUT_IMG"

# ------------------------------------------------------------------- verify
SIZE=$(stat -c%s "$OUT_IMG")
[ "$(head -c8 "$OUT_IMG")" = "ANDROID!" ] || { log "verify failed: bad magic"; exit 1; }
HDR=$(od -An -tu4 -j40 -N4 "$OUT_IMG" | tr -d ' ')
[ "$HDR" = "4" ] || { log "verify failed: header v$HDR"; exit 1; }
if [ "$SIZE" -gt 104857600 ]; then
    log "WARNING: $SIZE bytes exceeds the 100 MiB recovery partition - may not fit on all devices"
fi
sha256sum "$OUT_IMG"
log "done: $OUT_IMG ($((SIZE/1024/1024)) MiB, boot header v4)"