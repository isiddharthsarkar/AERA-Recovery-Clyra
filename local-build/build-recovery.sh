#!/bin/bash
#
# AERA Recovery Project — Clyra Local Build Pipeline
# Centralised Corporate Build Automation System
# Bypasses GitHub Actions by building locally on Termux / Linux
# Builds both flashable recovery zip packages and standalone recovery.img
# Automatically deploys artifacts to device Downloads storage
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
DOWNLOADS_DIR="/storage/emulated/0/Download"
[ ! -d "$DOWNLOADS_DIR" ] && DOWNLOADS_DIR="/sdcard/Download"

IMG_R11_SRC="/storage/emulated/0/Download/Nagram/recovery.img"
IMG_R12_SRC="/storage/emulated/0/Download/Nagram/recovery_R12.img"
MKBOOTIMG="/data/user/0/ai.antigem/files/usr/share/android-tools/mkbootimg/mkbootimg.py"
BUILD_TIMESTAMP="$(date +%Y%m%d-%H%M)"
export BUILD_TIMESTAMP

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

# Step 2: Ensure native AERA audio rotation bridge tool is compiled
if [ ! -x "$TOOLS_DIR/aera-audio-bridge" ] || [ "$PROJECT_ROOT/audio/aera_audio_bridge.cpp" -nt "$TOOLS_DIR/aera-audio-bridge" ]; then
    echo "[BUILD] Compiling native AERA Audio Bridge & Quad-Speaker Rotation Engine with clang++..."
    clang -O2 -c -I "$PROJECT_ROOT/audio/tinyalsa/include" -I "$PROJECT_ROOT/audio/tinyalsa/src" "$PROJECT_ROOT/audio/tinyalsa/src/mixer.c" -o "$TOOLS_DIR/mixer.o"
    clang -O2 -c -I "$PROJECT_ROOT/audio/tinyalsa/include" -I "$PROJECT_ROOT/audio/tinyalsa/src" "$PROJECT_ROOT/audio/tinyalsa/src/mixer_hw.c" -o "$TOOLS_DIR/mixer_hw.o"
    clang -O2 -c -I "$PROJECT_ROOT/audio/tinyalsa/include" -I "$PROJECT_ROOT/audio/tinyalsa/src" "$PROJECT_ROOT/audio/tinyalsa/src/pcm.c" -o "$TOOLS_DIR/pcm.o"
    clang -O2 -c -I "$PROJECT_ROOT/audio/tinyalsa/include" -I "$PROJECT_ROOT/audio/tinyalsa/src" "$PROJECT_ROOT/audio/tinyalsa/src/pcm_hw.c" -o "$TOOLS_DIR/pcm_hw.o"
    clang++ -std=c++17 -O2 -c -I "$PROJECT_ROOT/audio/tinyalsa/include" "$PROJECT_ROOT/audio/aera_audio_bridge.cpp" -o "$TOOLS_DIR/aera_audio_bridge.o"
    clang++ "$TOOLS_DIR/aera_audio_bridge.o" "$TOOLS_DIR/mixer.o" "$TOOLS_DIR/mixer_hw.o" "$TOOLS_DIR/pcm.o" "$TOOLS_DIR/pcm_hw.o" -o "$TOOLS_DIR/aera-audio-bridge"
fi

build_target() {
    local TARGET_NAME="$1"
    local SRC_IMG="$2"
    local OUT_IMG_NAME="$3"
    local OUT_ZIP_NAME="${OUT_IMG_NAME%.img}.zip"

    echo ""
    echo "--------------------------------------------------------------------------------"
    echo "[STAGE] Building AERA Recovery Clyra: $TARGET_NAME"
    echo "  Source image: $SRC_IMG"
    echo "  Output target img: $OUTPUT_DIR/$OUT_IMG_NAME"
    echo "  Output flashable zip: $OUTPUT_DIR/$OUT_ZIP_NAME"
    echo "--------------------------------------------------------------------------------"

    if [ ! -f "$SRC_IMG" ]; then
        echo "[ERROR] Source recovery image not found: $SRC_IMG"
        return 1
    fi

    local STAGE_DIR="$WORK_DIR/$TARGET_NAME"
    local UNPACK_DIR="$STAGE_DIR/unpacked"
    local ROOT_DIR="$STAGE_DIR/root"
    local ZIP_STAGE="$STAGE_DIR/zip_pkg"
    rm -rf "$STAGE_DIR"
    mkdir -p "$UNPACK_DIR" "$ROOT_DIR" "$ZIP_STAGE"

    # Step A: Unpack boot image header v4
    echo "[1/7] Unpacking Android Boot Image v4..."
    unpack_bootimg --boot_img "$SRC_IMG" --out "$UNPACK_DIR" --format mkbootimg > "$STAGE_DIR/bootargs.txt"

    # Step B: Decompress ramdisk
    echo "[2/7] Decompressing LZ4 legacy ramdisk..."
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

    # Step C: Apply AERA Unified Multi-Device patches & Brand to AERA Recovery
    echo "[3/7] Applying AERA Unified Multi-Device patches & AERA Recovery branding..."
    # 1. Install unified dynamic personality engine
    cp -f "$PROJECT_ROOT/recovery/root/system/bin/unified-script.sh" "$ROOT_DIR/system/bin/unified-script.sh"
    chmod 0755 "$ROOT_DIR/system/bin/unified-script.sh"

    # 2. Install runtime device switcher utility
    cp -f "$PROJECT_ROOT/recovery/root/system/bin/set-device" "$ROOT_DIR/system/bin/set-device"
    chmod 0755 "$ROOT_DIR/system/bin/set-device"

    # 3. Install AERA Audio Bootstrap (PR #41 integration)
    cp -f "$PROJECT_ROOT/recovery/root/system/bin/aera-audio-bootstrap" "$ROOT_DIR/system/bin/aera-audio-bootstrap"
    chmod 0755 "$ROOT_DIR/system/bin/aera-audio-bootstrap"

    # 4. Install AERA Project scripts & board definitions
    cp -f "$PROJECT_ROOT/board-info.txt" "$ROOT_DIR/board-info.txt"
    cp -f "$PROJECT_ROOT/recovery/root/bbx_applets.lst" "$ROOT_DIR/bbx_applets.lst"
    cp -f "$PROJECT_ROOT/recovery/root/system/bin/runatboot.sh" "$ROOT_DIR/system/bin/runatboot.sh"
    cp -f "$PROJECT_ROOT/recovery/root/system/bin/pre_rom_flash.sh" "$ROOT_DIR/system/bin/pre_rom_flash.sh"
    chmod 0755 "$ROOT_DIR/system/bin/runatboot.sh" "$ROOT_DIR/system/bin/pre_rom_flash.sh"

    # 5. Update recovery fstab and twrp.flags
    cp -f "$PROJECT_ROOT/recovery/root/system/etc/recovery.fstab" "$ROOT_DIR/system/etc/recovery.fstab"
    cp -f "$PROJECT_ROOT/recovery/root/system/etc/twrp.flags" "$ROOT_DIR/system/etc/twrp.flags"
    [ -d "$ROOT_DIR/etc" ] && cp -f "$PROJECT_ROOT/recovery/root/system/etc/recovery.fstab" "$ROOT_DIR/etc/recovery.fstab" 2>/dev/null || true
    [ -d "$ROOT_DIR/etc" ] && cp -f "$PROJECT_ROOT/recovery/root/system/etc/twrp.flags" "$ROOT_DIR/etc/twrp.flags" 2>/dev/null || true

    # 6. Synchronize init.recovery.qcom.rc from AERA Recovery Tree
    cp -f "$PROJECT_ROOT/recovery/root/init.recovery.qcom.rc" "$ROOT_DIR/init.recovery.qcom.rc"
    chmod 0644 "$ROOT_DIR/init.recovery.qcom.rc"
    rm -f "$ROOT_DIR/init.recovery.touch.rc" 2>/dev/null || true

    # 7. Synchronize vendor touch & audio firmwares
    if [ -d "$PROJECT_ROOT/recovery/root/vendor/firmware" ]; then
        mkdir -p "$ROOT_DIR/vendor/firmware"
        cp -rf "$PROJECT_ROOT/recovery/root/vendor/firmware/"* "$ROOT_DIR/vendor/firmware/" 2>/dev/null || true
    fi
    # Purge any conflicting duplicate vendor rc files or binaries
    rm -rf "$ROOT_DIR/vendor/bin" 2>/dev/null || true
    rm -f "$ROOT_DIR/vendor/etc/init/android.hardware.boot@1.2-service.rc" 2>/dev/null || true
    rm -f "$ROOT_DIR/vendor/etc/init/android.hardware.health@2.1-service.rc" 2>/dev/null || true
    rm -f "$ROOT_DIR/vendor/etc/init/android.hardware.gatekeeper@1.0-service-qti.rc" 2>/dev/null || true
    rm -f "$ROOT_DIR/vendor/etc/init/prepdecrypt.rc" 2>/dev/null || true
    rm -f "$ROOT_DIR/vendor/etc/init/qseecomd.rc" 2>/dev/null || true

    # 8. Complete AERA Recovery Visual & UI Rebranding
    python3 -c '
import os, re, sys

root_dir = sys.argv[1]

# A. Generate Official AERA Vector SVGs (Cyan, White, Dark)
svg_cyan = """<?xml version="1.0" encoding="utf-8"?>
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 158 228">
    <defs>
        <linearGradient id="aeraCyan" x1="0%" y1="0%" x2="100%" y2="100%">
            <stop offset="0%" stop-color="#00E5FF"/>
            <stop offset="50%" stop-color="#00B0FF"/>
            <stop offset="100%" stop-color="#0091EA"/>
        </linearGradient>
        <linearGradient id="aeraAccent" x1="0%" y1="0%" x2="100%" y2="0%">
            <stop offset="0%" stop-color="#80D8FF"/>
            <stop offset="100%" stop-color="#00E5FF"/>
        </linearGradient>
    </defs>
    <polygon points="79,20 142,185 118,185 79,85 40,185 16,185" fill="url(#aeraCyan)" stroke="#00E5FF" stroke-width="2"/>
    <polygon points="46,132 112,132 104,152 54,152" fill="url(#aeraAccent)"/>
    <polygon points="79,48 91,78 79,92 67,78" fill="#FFFFFF" opacity="0.95"/>
    <polygon points="79,165 98,208 79,200 60,208" fill="url(#aeraCyan)"/>
</svg>"""

svg_white = """<?xml version="1.0" encoding="utf-8"?>
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 158 228">
    <defs>
        <linearGradient id="aeraWhite" x1="0%" y1="0%" x2="100%" y2="100%">
            <stop offset="0%" stop-color="#FFFFFF"/>
            <stop offset="100%" stop-color="#CFD8DC"/>
        </linearGradient>
    </defs>
    <polygon points="79,20 142,185 118,185 79,85 40,185 16,185" fill="url(#aeraWhite)" stroke="#FFFFFF" stroke-width="2"/>
    <polygon points="46,132 112,132 104,152 54,152" fill="#ECEFF1"/>
    <polygon points="79,48 91,78 79,92 67,78" fill="#FFFFFF"/>
    <polygon points="79,165 98,208 79,200 60,208" fill="url(#aeraWhite)"/>
</svg>"""

svg_dark = """<?xml version="1.0" encoding="utf-8"?>
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 158 228">
    <defs>
        <linearGradient id="aeraDark" x1="0%" y1="0%" x2="100%" y2="100%">
            <stop offset="0%" stop-color="#455A64"/>
            <stop offset="100%" stop-color="#263238"/>
        </linearGradient>
    </defs>
    <polygon points="79,20 142,185 118,185 79,85 40,185 16,185" fill="url(#aeraDark)" stroke="#37474F" stroke-width="2"/>
    <polygon points="46,132 112,132 104,152 54,152" fill="#37474F"/>
    <polygon points="79,48 91,78 79,92 67,78" fill="#78909C"/>
    <polygon points="79,165 98,208 79,200 60,208" fill="url(#aeraDark)"/>
</svg>"""

logos_dir = os.path.join(root_dir, "twres/images/SVG/Logos")
if os.path.exists(logos_dir):
    with open(os.path.join(logos_dir, "logo_o.svg"), "w") as f: f.write(svg_cyan)
    with open(os.path.join(logos_dir, "logo_w.svg"), "w") as f: f.write(svg_white)
    with open(os.path.join(logos_dir, "logo_d.svg"), "w") as f: f.write(svg_dark)

# B. Patch splash screens
for s in [
    os.path.join(root_dir, "twres/splash.xml"),
    os.path.join(root_dir, "twres/themes/sed/splash.xml"),
    os.path.join(root_dir, "twres/themes/sed/splash_orig.xml")
]:
    if os.path.exists(s):
        with open(s, "r", errors="ignore") as f: c = f.read()
        c = re.sub(r"<text>OrangeFox</text>", "<text>AERA</text>", c)
        c = re.sub(r"OrangeFox Splash", "AERA Recovery Splash", c)
        c = re.sub(r"OrangeFox Team", "AERA Team", c)
        with open(s, "w") as f: f.write(c)

# C. Patch About section in settings.xml
settings_xml = os.path.join(root_dir, "twres/pages/settings.xml")
if os.path.exists(settings_xml):
    with open(settings_xml, "r", errors="ignore") as f: c = f.read()
    c = c.replace("<text>OrangeFox Recovery</text>", "<text>AERA Recovery Project</text>")
    c = c.replace("{@version}: %fox_actual_build%", "{@version}: R1.0 Clyra Unified")
    c = c.replace("{@abt_device}: %fox_compatibility_fox_device%", "{@abt_device}: Clyra (ruan &amp; dizi)")
    with open(settings_xml, "w") as f: f.write(c)

# D. Global replacement across all twres pages, languages and resources
twres_dir = os.path.join(root_dir, "twres")
if os.path.exists(twres_dir):
    for r, d, fls in os.walk(twres_dir):
        for f in fls:
            if f.endswith((".xml", ".txt")):
                fp = os.path.join(r, f)
                with open(fp, "r", encoding="utf-8", errors="ignore") as fl: orig = fl.read()
                mod = orig.replace("OrangeFox Recovery Project", "AERA Recovery Project")
                mod = mod.replace("OrangeFox Recovery", "AERA Recovery Project")
                mod = mod.replace("OrangeFox Lab", "AERA Lab")
                mod = mod.replace("OrangeFox", "AERA Recovery")
                mod = mod.replace("Orangefox", "AERA Recovery")
                mod = mod.replace("orangefox.download", "github.com/AERA-Recovery")
                mod = mod.replace("wiki.orangefox.tech", "aera-recovery.com")
                mod = mod.replace("app.orangefox.tech", "aera-recovery.com")
                if mod != orig:
                    with open(fp, "w", encoding="utf-8") as fl: fl.write(mod)

# E. Credits and changelog
for fpath, text in [
    (os.path.join(root_dir, "twres/credits.txt"), "AERA Recovery Project\nClyra Unified Edition (ruan & dizi)\nPowered by Clyra-Flip 6.6 & Clyra-Vendor\nhttps://github.com/AERA-Recovery\n"),
    (os.path.join(root_dir, "twres/changelog.txt"), "AERA Recovery v1.0 Clyra Unified Changelog\n- Native dual-device assert support for ruan & dizi\n- Integrated Novatek TS & CSOT/BOE firmware\n- Integrated Clyra-Flip Linux 6.6.162 & Clyra-Vendor pure 64-bit specs\n- Added runtime set-device switcher\n- Android 16 (API 36) baseline\n")
]:
    os.makedirs(os.path.dirname(fpath), exist_ok=True)
    with open(fpath, "w") as f: f.write(text)
' "$ROOT_DIR"

    # 6. Patch prop.default to unified multi-target configuration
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

# AERA Branding in prop.default
content = re.sub(r"ro\.build\.display\.id=.*", "ro.build.display.id=AERA Recovery v1.0 (Clyra Unified)", content)
content = re.sub(r"ro\.build\.description=.*", "ro.build.description=AERA Recovery Project v1.0 Clyra (ruan & dizi)", content)
content = re.sub(r"ro\.build\.flavor=.*", "ro.build.flavor=aera_clyra-userdebug", content)
content = re.sub(r"ro\.product\.name=.*", "ro.product.name=aera_clyra", content)
content = re.sub(r"ro\.product\.system\.name=.*", "ro.product.system.name=aera_clyra", content)
content = re.sub(r"ro\.product\.vendor\.name=.*", "ro.product.vendor.name=aera_clyra", content)
content = re.sub(r"ro\.product\.odm\.name=.*", "ro.product.odm.name=aera_clyra", content)
content = re.sub(r"ro\.product\.product\.name=.*", "ro.product.product.name=aera_clyra", content)
content = re.sub(r"ro\.product\.system_ext\.name=.*", "ro.product.system_ext.name=aera_clyra", content)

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
    echo "[4/7] Creating new CPIO ramdisk archive..."
    python3 "$TOOLS_DIR/pack_cpio.py" "$ROOT_DIR" "$STAGE_DIR/ramdisk.cpio"

    # Step E: Compress with native LZ4 Legacy
    echo "[5/7] Compressing CPIO archive with native LZ4 legacy engine..."
    "$TOOLS_DIR/lz4_legacy" "$STAGE_DIR/ramdisk.cpio" "$STAGE_DIR/ramdisk.lz4"

    # Step F: Assemble Android Boot Image v4
    echo "[6/7] Generating Android Boot Image Header Version 4..."
    local OUT_PATH="$OUTPUT_DIR/$OUT_IMG_NAME"
    local KERNEL_PAYLOAD="$UNPACK_DIR/kernel"
    if [ ! -s "$KERNEL_PAYLOAD" ]; then
        for kcand in \
            "$PROJECT_ROOT/../Clyra-Flip/out-ruan66.android17/arch/arm64/boot/Image" \
            "$PROJECT_ROOT/../Clyra-Flip/out-ruan66.android16/arch/arm64/boot/Image" \
            "$PROJECT_ROOT/../Clyra-Flip/out-ruan66/arch/arm64/boot/Image" \
            "$PROJECT_ROOT/../Clyra-Flip/arch/arm64/boot/Image"; do
            if [ -f "$kcand" ]; then
                KERNEL_PAYLOAD="$kcand"
                echo "[KERNEL] Embedding Clyra-Flip Linux 6.6 kernel into recovery: $kcand"
                break
            fi
        done
    fi
    python3 "$MKBOOTIMG" \
        --header_version 4 \
        --pagesize 4096 \
        --os_version 16.0.0 \
        --os_patch_level 2026-11 \
        --kernel "$KERNEL_PAYLOAD" \
        --ramdisk "$STAGE_DIR/ramdisk.lz4" \
        -o "$OUT_PATH"

    local IMG_SZ
    IMG_SZ=$(stat -c%s "$OUT_PATH")
    echo "[SUCCESS] Generated Recovery Image: $OUT_PATH ($IMG_SZ bytes / $(awk "BEGIN {printf \"%.2f\", $IMG_SZ/1048576}") MiB)"

    # Step G: Package Strictly Single Flashable Recovery Zip with Timestamp
    echo "[7/7] Packaging Strictly Single AERA Recovery Flashable Zip..."
    mkdir -p "$ZIP_STAGE/META-INF/com/google/android"
    cp -f "$PROJECT_ROOT/local-build/installer/META-INF/com/google/android/update-binary" "$ZIP_STAGE/META-INF/com/google/android/update-binary"
    cp -f "$PROJECT_ROOT/local-build/installer/META-INF/com/google/android/updater-script" "$ZIP_STAGE/META-INF/com/google/android/updater-script"
    chmod 0755 "$ZIP_STAGE/META-INF/com/google/android/update-binary"
    cp -f "$OUT_PATH" "$ZIP_STAGE/recovery.img"

    local OUT_TS_ZIP_NAME="AERA-Recovery-v1.0-Clyra-Unified-${BUILD_TIMESTAMP}.zip"
    rm -f "$OUTPUT_DIR"/AERA-Recovery-* 2>/dev/null || true
    (
        cd "$ZIP_STAGE"
        zip -r9 "$OUTPUT_DIR/$OUT_TS_ZIP_NAME" . >/dev/null
    )
    local ZIP_SZ
    ZIP_SZ=$(stat -c%s "$OUTPUT_DIR/$OUT_TS_ZIP_NAME")
    echo "[SUCCESS] Generated Single Flashable Zip: $OUTPUT_DIR/$OUT_TS_ZIP_NAME ($ZIP_SZ bytes / $(awk "BEGIN {printf \"%.2f\", $ZIP_SZ/1048576}") MiB)"
}

TARGET="${1:-r12}"
case "$TARGET" in
    r12|all)
        build_target "r12" "$IMG_R12_SRC" "recovery.img"
        ;;
    r11)
        build_target "r11" "$IMG_R11_SRC" "recovery.img"
        ;;
    *)
        echo "Usage: $0 [r12|r11|all]"
        exit 1
        ;;
esac

# Generate SHA256 checksums
echo ""
echo "[CHECKSUMS] Generating SHA256 checksums for single release artifact..."
(
    cd "$OUTPUT_DIR"
    sha256sum AERA-Recovery-* > SHA256SUMS.txt
)
cat "$OUTPUT_DIR/SHA256SUMS.txt"

# Step H: Copy strictly single zip directly to user Downloads folder
echo ""
echo "[DEPLOY] Copying single AERA Recovery flashable package to Downloads folder ($DOWNLOADS_DIR)..."
mkdir -p "$DOWNLOADS_DIR"
rm -f "$DOWNLOADS_DIR"/AERA-Recovery-* 2>/dev/null || true
cp -f "$OUTPUT_DIR"/AERA-Recovery-* "$DOWNLOADS_DIR/"
cp -f "$OUTPUT_DIR/SHA256SUMS.txt" "$DOWNLOADS_DIR/AERA-Recovery-SHA256SUMS.txt"

echo "[DEPLOY] Downloads storage contents (Single Flashable Zip Verified):"
ls -lh "$DOWNLOADS_DIR"/AERA-Recovery-*

echo ""
echo "================================================================================"
echo "    AERA RECOVERY CLYRA — BUILD COMPLETE WITH ZERO ERRORS                      "
echo "    Single Flashable ZIP: $DOWNLOADS_DIR/AERA-Recovery-v1.0-Clyra-Unified-${BUILD_TIMESTAMP}.zip"
echo "================================================================================"
