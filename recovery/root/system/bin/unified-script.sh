#!/system/bin/sh
#
# AERA Recovery Project — Unified Dynamic Device Personality Engine
# Device: Xiaomi Redmi Pad Pro 5G (ruan) & Redmi Pad Pro Wi-Fi (dizi)
# Codename: Clyra (Unified)
#
# Resolves ROM assert mismatch ("This package is for ruan; device is dizi")
# by dynamically recognizing the active hardware and setting compatible properties.
#

LOG_FILE="/tmp/unified-script.log"

log() {
    echo "[AERA-UNIFIED] $*" | tee -a "$LOG_FILE"
}

log "Initializing AERA Recovery Unified Device Personality Engine..."

# 1. Device Detection Logic
detect_device() {
    # Method 0: Check persistent user manual override
    for override_path in \
        /tmp/.device \
        /data/recovery/.device \
        /sdcard/Fox/.device \
        /sdcard/.device
    do
        if [ -s "$override_path" ]; then
            user_dev=$(cat "$override_path" 2>/dev/null | tr '[:upper:]' '[:lower:]' | tr -d ' \r\n\t')
            case "$user_dev" in
                *ruan*)
                    log "Detected manual user override: ruan (from $override_path)"
                    echo "ruan"
                    return
                    ;;
                *dizi*)
                    log "Detected manual user override: dizi (from $override_path)"
                    echo "dizi"
                    return
                    ;;
            esac
        fi
    done

    # Method 1: Check Xiaomi standard bootloader hardware name properties
    for prop_name in \
        ro.boot.hwname \
        ro.boot.product.hardware.sku \
        ro.boot.hardware.sku \
        ro.boot.product.vendor.sku \
        ro.boot.product.device \
        ro.boot.product.vendor.device \
        ro.boot.device \
        ro.boot.project.name
    do
        prop_val=$(getprop "$prop_name" 2>/dev/null | tr '[:upper:]' '[:lower:]' | tr -d ' \r\n\t')
        case "$prop_val" in
            *ruan*)
                log "Matched $prop_name -> ruan ($prop_val)"
                echo "ruan"
                return
                ;;
            *dizi*)
                log "Matched $prop_name -> dizi ($prop_val)"
                echo "dizi"
                return
                ;;
        esac
    done

    # Method 2: Check kernel commandline, key by key
    if [ -f /proc/cmdline ]; then
        cmdline=$(cat /proc/cmdline 2>/dev/null | tr '[:upper:]' '[:lower:]')
        for key in \
            androidboot.hwname \
            androidboot.device \
            androidboot.hardware.sku \
            androidboot.product.device \
            androidboot.qcom_device
        do
            val=$(echo "$cmdline" | tr ' ' '\n' | grep "^${key}=" | head -1 | cut -d= -f2-)
            case "$val" in
                *ruan*)
                    log "Matched cmdline $key -> ruan ($val)"
                    echo "ruan"
                    return
                    ;;
                *dizi*)
                    log "Matched cmdline $key -> dizi ($val)"
                    echo "dizi"
                    return
                    ;;
            esac
        done
    fi

    # Method 3: Devicetree model / compatible check
    for dt_path in \
        /sys/firmware/devicetree/base/model \
        /proc/device-tree/model \
        /sys/firmware/devicetree/base/compatible \
        /proc/device-tree/compatible
    do
        if [ -f "$dt_path" ]; then
            dt_model=$(tr '\0' '\n' < "$dt_path" 2>/dev/null | tr '[:upper:]' '[:lower:]')
            case "$dt_model" in
                *ruan*)
                    log "Matched DT $dt_path -> ruan ($dt_model)"
                    echo "ruan"
                    return
                    ;;
                *dizi*)
                    log "Matched DT $dt_path -> dizi ($dt_model)"
                    echo "dizi"
                    return
                    ;;
            esac
        fi
    done

    # Method 4: Cellular Modem / Baseband check
    # ruan has cellular 5G modem (qcom/mdm baseband); dizi is WiFi-only
    baseband=$(getprop "ro.boot.baseband" 2>/dev/null | tr '[:upper:]' '[:lower:]' | tr -d ' \r\n')
    case "$baseband" in
        qcom|mdm|msm|sdx*)
            log "Cellular baseband active ($baseband) -> ruan"
            echo "ruan"
            return
            ;;
        none|unknown|apq)
            log "WiFi-only baseband ($baseband) -> dizi"
            echo "dizi"
            return
            ;;
    esac

    # Method 5: Cellular NVRAM partition check
    # A missing modem NVRAM conclusively means WiFi-only (dizi). Its presence is
    # NOT conclusive (the partition exists on the shared platform layout).
    # /dev/block/by-name is guaranteed by setup-blockdev.sh.
    if [ ! -b /dev/block/by-name/modemst1 ] && [ ! -b /dev/block/by-name/modemst2 ]; then
        log "No cellular NVRAM partition -> dizi"
        echo "dizi"
        return
    fi

    # Default fallback: Default to ruan to avoid assert failures on cellular models
    log "Fallback triggered -> defaulting to ruan"
    echo "ruan"
}

# 2. Property setters
setdevicespecs() {
    target_dev="$1"
    resetprop "ro.product.device" "$target_dev"
    resetprop "ro.product.vendor.device" "$target_dev"
    resetprop "ro.product.odm.device" "$target_dev"
    resetprop "ro.build.product" "$target_dev"
    resetprop "ro.product.system.device" "$target_dev"
    resetprop "ro.product.system_ext.device" "$target_dev"
    resetprop "ro.product.product.device" "$target_dev"
    resetprop "ro.product.bootimage.device" "$target_dev"
}

setproductnames() {
    target_pname="$1"
    resetprop "ro.product.name" "$target_pname"
    resetprop "ro.product.bootimage.name" "$target_pname"
    resetprop "ro.product.system.name" "$target_pname"
    resetprop "ro.product.system_ext.name" "$target_pname"
    resetprop "ro.product.product.name" "$target_pname"
    resetprop "ro.product.vendor.name" "$target_pname"
    resetprop "ro.product.odm.name" "$target_pname"
}

setmodels() {
    target_model="$1"
    target_desc="$2"
    brand="${3:-Redmi}"

    resetprop "ro.product.model" "$target_model"
    resetprop "ro.product.odm.model" "$target_model"
    resetprop "ro.product.system.model" "$target_model"
    resetprop "ro.product.vendor.model" "$target_model"
    resetprop "ro.product.system_ext.model" "$target_model"
    resetprop "ro.product.product.model" "$target_model"
    resetprop "ro.product.bootimage.model" "$target_model"

    resetprop "ro.product.marketname" "$target_desc"
    resetprop "ro.product.odm.marketname" "$target_desc"
    resetprop "ro.product.vendor.marketname" "$target_desc"
    resetprop "bluetooth.device.default_name" "$target_desc"
    resetprop "vendor.usb.product_string" "$target_desc"

    resetprop "ro.product.brand" "$brand"
    resetprop "ro.product.odm.brand" "$brand"
    resetprop "ro.product.system.brand" "$brand"
    resetprop "ro.product.system_ext.brand" "$brand"
    resetprop "ro.product.product.brand" "$brand"
    resetprop "ro.product.vendor.brand" "$brand"
}

setfingerprints() {
    target_fp="$1"
    resetprop "ro.build.fingerprint" "$target_fp"
    resetprop "ro.system.build.fingerprint" "$target_fp"
    resetprop "ro.vendor.build.fingerprint" "$target_fp"
    resetprop "ro.odm.build.fingerprint" "$target_fp"
    resetprop "ro.product.build.fingerprint" "$target_fp"
    resetprop "ro.system_ext.build.fingerprint" "$target_fp"
    resetprop "ro.bootimage.build.fingerprint" "$target_fp"
}

# 3. Execution
DEVICE=$(detect_device)
log "Target personality selected: $DEVICE"

# Multi-device assert targets (Allows both ruan and dizi ROM packages to flash cleanly)
TARGET_DEVICES="ruan,dizi,dizi_global,dizi_in,dizi_cn,ruan_global,ruan_in"
resetprop "ro.twrp.target.devices" "$TARGET_DEVICES"
resetprop "ro.aera.target.devices" "$TARGET_DEVICES"
resetprop "ro.orangefox.target.devices" "$TARGET_DEVICES"

SKU="$(getprop ro.boot.product.hardware.sku 2>/dev/null)"
[ -n "$SKU" ] || SKU="$(getprop ro.boot.hardware.sku 2>/dev/null)"
BOOT_BRAND="$(getprop ro.boot.brand 2>/dev/null)"
BRAND_HINT="$(printf '%s %s' "$SKU" "$BOOT_BRAND" | tr '[:upper:]' '[:lower:]')"
case "$BRAND_HINT" in
    *poco*) BRAND="POCO" ;;
    *)      BRAND="Redmi" ;;
esac

if [ "$DEVICE" = "ruan" ]; then
    if [ "$BRAND" = "POCO" ]; then
        MODEL="POCO Pad 5G"
    else
        MODEL="Redmi Pad Pro 5G"
    fi
    PRODUCT_NAME="ruan_global"
    FINGERPRINT="Redmi/ruan/ruan:16/BP2A.250305.002/OS3.0.306.0.WFSINXM:user/release-keys"
else
    if [ "$BRAND" = "POCO" ]; then
        MODEL="POCO Pad"
    else
        MODEL="Redmi Pad Pro"
    fi
    PRODUCT_NAME="dizi_global"
    FINGERPRINT="Redmi/dizi/dizi:16/BP2A.250305.002/OS3.0.306.0.WNMINXM:user/release-keys"
fi

setdevicespecs "$DEVICE"
setproductnames "$PRODUCT_NAME"
setmodels "$MODEL" "$MODEL" "$BRAND"
setfingerprints "$FINGERPRINT"

# Hardware and platform properties
resetprop "ro.product.board" "parrot"
resetprop "ro.board.platform" "parrot"
resetprop "ro.build.characteristics" "tablet"
resetprop "ro.recovery.service" "AERA"

# Release version: stamped by the port/build into /system/etc/aera-release
# so the recovery always reports the version that was actually shipped.
# ro.aera.release.version is the property the AERA UI displays.
AERA_VERSION="1.0.1-Ruan-Dizi"
[ -f /system/etc/aera-release ] && AERA_VERSION=$(cat /system/etc/aera-release 2>/dev/null | tr -d ' \r\n')
resetprop "ro.aera.version" "$AERA_VERSION"
resetprop "ro.aera.release.version" "$AERA_VERSION"

# Display properties for Redmi Pad Pro (1600x2560 native portrait, rotated 90 deg to landscape, 120Hz)
resetprop "ro.sf.lcd_density" "320"
resetprop "ro.sf.hwrotation" "90"
resetprop "ro.sf.fake_camera" "0"

log "Successfully configured active identity: $DEVICE ($MODEL)"
log "Assert compatibility targets: $TARGET_DEVICES"
exit 0
