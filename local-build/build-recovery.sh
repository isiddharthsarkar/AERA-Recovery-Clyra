#!/bin/bash
#
# AERA Recovery Project — Clyra Local Build Pipeline
# Centralised Corporate Build Automation System
# Bypasses GitHub Actions by building locally on Termux / Linux
#
# Usage:
#   ./build-recovery.sh [r12|r11|all]
#

set -euo pipefail

export PATH="/data/user/0/ai.antigem/files/usr/bin:/system/bin:$PATH"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
TOOLS_DIR="$SCRIPT_DIR/tools"
OUTPUT_DIR="$PROJECT_ROOT/output"
WORK_DIR="$SCRIPT_DIR/work"

IMG_R11_SRC="/storage/emulated/0/Download/Nagram/recovery.img"
IMG_R12_SRC="/storage/emulated/0/Download/Nagram/recovery_R12.img"
MKBOOTIMG="/data/user/0/ai.antigem/files/usr/share/android-tools/mkbootimg/mkbootimg.py"

echo "================================================================================"
echo "    AERA RECOVERY CLYRA — CENTRALISED CORPORATE PRODUCTION BUILD PIPELINE      "
echo "    Unified Target: Xiaomi Redmi Pad Pro 5G (ruan) & Redmi Pad Pro (dizi)      "
echo "    Platform: Qualcomm SM7435 (parrot) | Boot Header v4                        "
echo "================================================================================"

mkdir -p "$OUTPUT_DIR" "$WORK_DIR" "$TOOLS_DIR"

# Step 1: Ensure native LZ4 legacy tool is compiled
if [ ! -x "$TOOLS_DIR/lz4_legacy" ]; then
    echo "[BUILD] Compiling native lz4_legacy tool with clang -O3..."
    clang -O3 "$TOOLS_DIR/lz4_legacy.c" -o "$TOOLS_DIR/lz4_legacy"
fi

build_target() {
    local TARGET_NAME="$1"
    local SRC_IMG="$2"
    local OUT_IMG_NAME="$3"

    echo ""
    echo "--------------------------------------------------------------------------------"
    echo "[STAGE] Building AERA Recovery Clyra: $TARGET_NAME"
    echo "  Source image: $SRC_IMG"
    echo "  Output target: $OUTPUT_DIR/$OUT_IMG_NAME"
    echo "--------------------------------------------------------------------------------"

    if [ ! -f "$SRC_IMG" ]; then
        echo "[ERROR] Source recovery image not found: $SRC_IMG"
        return 1
    fi

    local STAGE_DIR="$WORK_DIR/$TARGET_NAME"
    local UNPACK_DIR="$STAGE_DIR/unpacked"
    local ROOT_DIR="$STAGE_DIR/root"
    rm -rf "$STAGE_DIR"
    mkdir -p "$UNPACK_DIR" "$ROOT_DIR"

    # Step A: Unpack boot image header v4
    echo "[1/6] Unpacking Android Boot Image v4..."
    unpack_bootimg --boot_img "$SRC_IMG" --out "$UNPACK_DIR" --format mkbootimg > "$STAGE_DIR/bootargs.txt"

    # Step B: Decompress ramdisk
    echo "[2/6] Decompressing LZ4 legacy ramdisk..."
    python3 -c '
import os, struct, subprocess, sys

lz4_file = sys.argv[1]
root_dir = sys.argv[2]

def decompress_lz4_legacy(data):
    if data[:4] != b"\x02\x21\x4c\x18":
        raise ValueError("Invalid LZ4 legacy header magic")
    pos = 4
    n = len(data)
    out = bytearray()
    while pos < n:
        if pos + 4 > n: break
        blk_sz = struct.unpack("<I", data[pos:pos+4])[0]
        pos += 4
        if blk_sz == 0 or pos + blk_sz > n: break
        src = memoryview(data[pos:pos+blk_sz])
        pos += blk_sz
        i = 0
        sn = len(src)
        while i < sn:
            token = src[i]; i += 1
            lit_len = token >> 4
            if lit_len == 15:
                while i < sn:
                    b = src[i]; i += 1; lit_len += b
                    if b != 255: break
            if i + lit_len > sn:
                out.extend(src[i:]); break
            out.extend(src[i:i+lit_len])
            i += lit_len
            if i >= sn: break
            offset = src[i] | (src[i+1] << 8)
            i += 2
            match_len = token & 0x0f
            if match_len == 15:
                while i < sn:
                    b = src[i]; i += 1; match_len += b
                    if b != 255: break
            match_len += 4
            start = len(out) - offset
            for _ in range(match_len):
                out.append(out[start])
                start += 1
    return bytes(out)

with open(lz4_file, "rb") as f:
    raw = f.read()

cpio_data = decompress_lz4_legacy(raw)
cpio_bin = "/system/bin/cpio" if os.path.exists("/system/bin/cpio") else "cpio"
p = subprocess.Popen([cpio_bin, "-idm", "--quiet"], stdin=subprocess.PIPE, cwd=root_dir)
p.communicate(input=cpio_data)
if p.returncode != 0:
    sys.exit(p.returncode)
' "$UNPACK_DIR/ramdisk" "$ROOT_DIR"

    # Step C: Apply AERA Unified Clyra Patches
    echo "[3/6] Applying AERA Unified Multi-Device patches..."
    # 1. Install unified dynamic personality engine
    cp -f "$PROJECT_ROOT/recovery/root/system/bin/unified-script.sh" "$ROOT_DIR/system/bin/unified-script.sh"
    chmod 0755 "$ROOT_DIR/system/bin/unified-script.sh"

    # 2. Install runtime device switcher utility
    cp -f "$PROJECT_ROOT/recovery/root/system/bin/set-device" "$ROOT_DIR/system/bin/set-device"
    chmod 0755 "$ROOT_DIR/system/bin/set-device"

    # 3. Update recovery fstab and twrp.flags
    cp -f "$PROJECT_ROOT/recovery/root/system/etc/recovery.fstab" "$ROOT_DIR/system/etc/recovery.fstab"
    cp -f "$PROJECT_ROOT/recovery/root/system/etc/twrp.flags" "$ROOT_DIR/system/etc/twrp.flags"
    [ -d "$ROOT_DIR/etc" ] && cp -f "$PROJECT_ROOT/recovery/root/system/etc/recovery.fstab" "$ROOT_DIR/etc/recovery.fstab" 2>/dev/null || true
    [ -d "$ROOT_DIR/etc" ] && cp -f "$PROJECT_ROOT/recovery/root/system/etc/twrp.flags" "$ROOT_DIR/etc/twrp.flags" 2>/dev/null || true

    # 4. Update init.recovery.qcom.rc
    if [ -f "$ROOT_DIR/init.recovery.qcom.rc" ]; then
        grep -q "set-device" "$ROOT_DIR/init.recovery.qcom.rc" || {
            sed -i '/chmod 0777 \/system\/bin\/unified-script.sh/a \    chmod 0755 /system/bin/set-device' "$ROOT_DIR/init.recovery.qcom.rc"
        }
    fi

    # 5. Patch prop.default to unified multi-target configuration
    python3 -c '
import sys, re

prop_path = sys.argv[1]
with open(prop_path, "r", errors="ignore") as f:
    content = f.read()

# Replace hardcoded single device identities
content = re.sub(r"ro\.build\.product=dizi", "ro.build.product=ruan", content)
content = re.sub(r"ro\.product\.device=garnet", "ro.product.device=ruan", content)
content = re.sub(r"ro\.product\.system\.device=garnet", "ro.product.system.device=ruan", content)
content = re.sub(r"ro\.product\.vendor\.device=garnet", "ro.product.vendor.device=ruan", content)
content = re.sub(r"ro\.product\.odm\.device=garnet", "ro.product.odm.device=ruan", content)
content = re.sub(r"ro\.product\.product\.device=garnet", "ro.product.product.device=ruan", content)
content = re.sub(r"ro\.product\.system_ext\.device=garnet", "ro.product.system_ext.device=ruan", content)

# Multi-device assert targets
if "ro.twrp.target.devices=" in content:
    content = re.sub(r"ro\.twrp\.target\.devices=.*", "ro.twrp.target.devices=ruan,dizi,dizi_global,dizi_in,dizi_cn,ruan_global,ruan_in,garnet,clyra", content)
else:
    content += "\nro.twrp.target.devices=ruan,dizi,dizi_global,dizi_in,dizi_cn,ruan_global,ruan_in,garnet,clyra\n"

if "ro.aera.target.devices=" not in content:
    content += "ro.aera.target.devices=ruan,dizi,dizi_global,dizi_in,dizi_cn,ruan_global,ruan_in,garnet,clyra\n"
    content += "ro.recovery.service=AERA\n"
    content += "ro.aera.version=1.0-Clyra-Unified\n"

with open(prop_path, "w") as f:
    f.write(content)
' "$ROOT_DIR/prop.default"

    # Step D: Pack CPIO Ramdisk
    echo "[4/6] Creating new CPIO ramdisk archive..."
    python3 "$TOOLS_DIR/pack_cpio.py" "$ROOT_DIR" "$STAGE_DIR/ramdisk.cpio"

    # Step E: Compress with native LZ4 Legacy
    echo "[5/6] Compressing CPIO archive with native LZ4 legacy engine..."
    "$TOOLS_DIR/lz4_legacy" "$STAGE_DIR/ramdisk.cpio" "$STAGE_DIR/ramdisk.lz4"

    # Step F: Assemble Android Boot Image v4
    echo "[6/6] Generating Android Boot Image Header Version 4..."
    local OUT_PATH="$OUTPUT_DIR/$OUT_IMG_NAME"
    python3 "$MKBOOTIMG" \
        --header_version 4 \
        --pagesize 4096 \
        --os_version 16.0.0 \
        --os_patch_level 2026-11 \
        --kernel /dev/null \
        --ramdisk "$STAGE_DIR/ramdisk.lz4" \
        -o "$OUT_PATH"

    local IMG_SZ
    IMG_SZ=$(stat -c%s "$OUT_PATH")
    echo "[SUCCESS] Generated: $OUT_PATH ($IMG_SZ bytes / $(awk "BEGIN {printf \"%.2f\", $IMG_SZ/1048576}") MiB)"
}

TARGET="${1:-all}"
case "$TARGET" in
    r12)
        build_target "r12" "$IMG_R12_SRC" "AERA-Recovery-v1.0-Clyra-Unified-R12.img"
        cp -f "$OUTPUT_DIR/AERA-Recovery-v1.0-Clyra-Unified-R12.img" "$OUTPUT_DIR/AERA-Recovery-v1.0-Clyra-Unified-Latest.img"
        ;;
    r11)
        build_target "r11" "$IMG_R11_SRC" "AERA-Recovery-v1.0-Clyra-Unified-R11.3.img"
        ;;
    all)
        build_target "r12" "$IMG_R12_SRC" "AERA-Recovery-v1.0-Clyra-Unified-R12.img"
        build_target "r11" "$IMG_R11_SRC" "AERA-Recovery-v1.0-Clyra-Unified-R11.3.img"
        cp -f "$OUTPUT_DIR/AERA-Recovery-v1.0-Clyra-Unified-R12.img" "$OUTPUT_DIR/AERA-Recovery-v1.0-Clyra-Unified-Latest.img"
        ;;
    *)
        echo "Usage: $0 [r12|r11|all]"
        exit 1
        ;;
esac

# Generate SHA256 checksums
echo ""
echo "[CHECKSUMS] Generating SHA256 checksums for all release artifacts..."
(
    cd "$OUTPUT_DIR"
    sha256sum AERA-Recovery-*.img > SHA256SUMS.txt
)
cat "$OUTPUT_DIR/SHA256SUMS.txt"

echo ""
echo "================================================================================"
echo "    AERA RECOVERY CLYRA — BUILD COMPLETE WITH ZERO ERRORS                      "
echo "    Artifacts stored in: $OUTPUT_DIR                                           "
echo "================================================================================"
