#!/usr/bin/env bash
#
# Copyright (C) 2024-2026 The AERA Recovery Project
# SPDX-License-Identifier: Apache-2.0
#
# Port an existing AERA recovery image (donor device) to Clyra hardware
# (ruan / dizi) instead of building the whole AOSP tree:
#
#   1. take the donor recovery.img from an AERA release ZIP
#   2. swap its kernel for the Clyra-Flip ruan kernel Image
#   3. overlay the Clyra device fixes (fstab, flags, init rc, scripts,
#      touch firmware) into the ramdisk
#   4. repack the boot image (header v4, same geometry as the donor)
#
# Usage:
#   port/port-aera.sh <donor.zip|donor.img|url> <clyra-flip-kernel.zip|url> <output.img>
#
# Environment:
#   WORK_DIR   working directory (default: a fresh mktemp -d)

set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DONOR_IN="${1:?donor zip/img/url required}"
KERNEL_IN="${2:?Clyra-Flip kernel zip/url required}"
OUT_IMG="${3:?output image required}"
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
MAGIC2=$(head -c2 "$DONOR_LOCAL")
if [ "$MAGIC2" = "PK" ]; then
    unzip -o -q "$DONOR_LOCAL" -d "$DONOR_DIR"
    RECOVERY_IMG=$(find "$DONOR_DIR" -name 'recovery.img' | head -1)
    if [ -z "$RECOVERY_IMG" ]; then
        log "recovery.img not found in donor package. Contents:"
        find "$DONOR_DIR" -maxdepth 3 -type f | head -30 >&2
        exit 1
    fi
elif [ "$(head -c8 "$DONOR_LOCAL")" = "ANDROID!" ]; then
    RECOVERY_IMG="$DONOR_LOCAL"
else
    log "donor is neither a ZIP nor an Android boot image: $DONOR_LOCAL"
    exit 1
fi
log "donor recovery image: $RECOVERY_IMG"

# ------------------------------------------------------------- unpack boot v4
UNPACKED="$WORK/unpacked"
python3 "$ROOT/port/bootimg_v4.py" unpack "$RECOVERY_IMG" "$UNPACKED"

# ------------------------------------------------------------------ new kernel
# AERA recovery images on Qualcomm A/B devices are ramdisk-only
# (BOARD_EXCLUDE_KERNEL_FROM_RECOVERY_IMAGE := true): the kernel lives in the
# boot partition and is flashed separately (e.g. the Clyra-Flip AnyKernel zip).
# Keep that layout to stay inside the 100 MiB recovery partition. Set
# PORT_WITH_KERNEL=1 to force injecting a kernel into the image.
if [ -s "$UNPACKED/kernel" ] || [ "${PORT_WITH_KERNEL:-0}" = "1" ]; then
    KERNEL_LOCAL=$(download_if_url "$KERNEL_IN" "$WORK/kernel-download")
    if [ "$(head -c2 "$KERNEL_LOCAL")" = "PK" ]; then
        mkdir -p "$WORK/kernel"
        unzip -o -q "$KERNEL_LOCAL" -d "$WORK/kernel"
        KIMG=$(find "$WORK/kernel" -type f -name Image | head -1)
        [ -n "$KIMG" ] || KIMG=$(find "$WORK/kernel" -type f -iname 'Image*ruan*' | head -1)
        [ -n "$KIMG" ] || KIMG=$(find "$WORK/kernel" -type f -iname 'Image*' | head -1)
    else
        # Raw kernel Image passed directly
        KIMG="$KERNEL_LOCAL"
    fi
    [ -n "$KIMG" ] || { log "kernel Image not found in $KERNEL_IN"; exit 1; }
    log "kernel Image: $KIMG"
    cp -f "$KIMG" "$UNPACKED/kernel"
else
    log "donor has no kernel (ramdisk-only recovery layout): flash the Clyra-Flip kernel to boot separately"
fi

# ------------------------------------------------------------ ramdisk unpack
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
        gzip)     gzip -9 -c ;;
        lz4-legacy) lz4 -l -9 -c ;;
        lz4)      lz4 -9 -c ;;
        zstd)     zstd -19 -c ;;
        xz)       xz -9 -c ;;
        *)        cat ;;
    esac
}

decompress > "$WORK/ramdisk.cpio"
mkdir -p "$WORK/root"
(cd "$WORK/root" && cpio -idm --quiet < "$WORK/ramdisk.cpio")

# ------------------------------------------------------------- Clyra overlay
# Only the device fixes are overlaid. init.recovery.usb.rc is intentionally
# not overlaid (the donor's USB handling must stay), and no prop.default is
# shipped (the personality engine sets identity at runtime).
OVERLAY_FILES="
init.recovery.qcom.rc
system/bin/unified-script.sh
system/bin/set-device
system/bin/aera-audio-bootstrap
system/bin/runatboot.sh
system/bin/pre_rom_flash.sh
system/etc/recovery.fstab
system/etc/twrp.flags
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

# Touch controller firmware (Novatek, BOE + CSOT panels)
if [ -d "$ROOT/recovery/root/vendor/firmware" ]; then
    mkdir -p "$WORK/root/vendor/firmware"
    cp -f "$ROOT"/recovery/root/vendor/firmware/* "$WORK/root/vendor/firmware/"
    log "overlaid vendor/firmware ($(ls "$WORK/root/vendor/firmware" | wc -l) files)"
fi

# ------------------------------------------------------------ ramdisk repack
(
    cd "$WORK/root"
    # GNU cpio first (CI); fall back to plain/toyshell cpio variants.
    if ! find . -print0 | cpio --null --owner 0:0 -o -H newc --quiet > "$WORK/ramdisk-new.cpio" 2>/dev/null; then
        if ! find . -print0 | cpio --null -o -H newc --quiet > "$WORK/ramdisk-new.cpio" 2>/dev/null; then
            find . | cpio -o -H newc --quiet > "$WORK/ramdisk-new.cpio"
        fi
    fi
)
compress < "$WORK/ramdisk-new.cpio" > "$UNPACKED/ramdisk"

# --------------------------------------------------------------- pack image
mkdir -p "$(dirname "$OUT_IMG")"
python3 "$ROOT/port/bootimg_v4.py" pack "$UNPACKED" "$OUT_IMG"

# ------------------------------------------------------------------- verify
SIZE=$(stat -c%s "$OUT_IMG")
[ "$(head -c8 "$OUT_IMG")" = "ANDROID!" ] || { log "verify failed: bad magic"; exit 1; }
HDR=$(od -An -tu4 -j40 -N4 "$OUT_IMG" | tr -d ' ')
[ "$HDR" = "4" ] || { log "verify failed: header v$HDR"; exit 1; }
if [ "$SIZE" -gt 104857600 ]; then
    log "verify failed: $SIZE bytes exceeds the 100 MiB recovery partition"
    exit 1
fi
sha256sum "$OUT_IMG"
log "done: $OUT_IMG ($((SIZE/1048576)) MiB, boot header v4)"
