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
        ro.boot.modem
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

    # Method 2: Check Kernel Commandline
    if [ -f /proc/cmdline ]; then
        cmdline=$(cat /proc/cmdline 2>/dev/null | tr '[:upper:]' '[:lower:]')
        case "$cmdline" in
            *androidboot.hwname=ruan*|*androidboot.device=ruan*|*androidboot.hardware.sku=ruan*|*ruan*)
                log "Matched cmdline parameter -> ruan"
                echo "ruan"
                return
                ;;
            *androidboot.hwname=dizi*|*androidboot.device=dizi*|*androidboot.hardware.sku=dizi*|*dizi*)
                log "Matched cmdline parameter -> dizi"
                echo "dizi"
                return
                ;;
        esac
    fi

    # Method 3: Devicetree model check
    for dt_path in /sys/firmware/devicetree/base/model /proc/device-tree/model; do
        if [ -f "$dt_path" ]; then
            dt_model=$(cat "$dt_path" 2>/dev/null | tr '[:upper:]' '[:lower:]')
            case "$dt_model" in
                *ruan*)
                    log "Matched DT model -> ruan ($dt_model)"
                    echo "ruan"
                    return
                    ;;
                *dizi*)
                    log "Matched DT model -> dizi ($dt_model)"
                    echo "dizi"
                    return
                    ;;
            esac
        fi
    done

    # Method 4: Cellular Modem / Baseband check
    # ruan has cellular 5G modem (qcom/mdm baseband); dizi is WiFi-only
    baseband=$(getprop "ro.boot.baseband" 2>/dev/null | tr '[:upper:]' '[:lower:]')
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

    # Method 5: Check cellular modem partition presence
    if [ -b /dev/block/bootdevice/by-name/modemst1 ] || [ -b /dev/block/by-name/modemst1 ]; then
        log "Cellular NVRAM partition detected -> ruan"
        echo "ruan"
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
    brand="Redmi"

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

# 3. Execution
DEVICE=$(detect_device)
log "Target personality selected: $DEVICE"

# Multi-device assert targets (Allows both ruan and dizi ROM packages to flash cleanly)
TARGET_DEVICES="ruan,dizi,dizi_global,dizi_in,dizi_cn,ruan_global,ruan_in,garnet,clyra"
resetprop "ro.twrp.target.devices" "$TARGET_DEVICES"
resetprop "ro.aera.target.devices" "$TARGET_DEVICES"
resetprop "ro.orangefox.target.devices" "$TARGET_DEVICES"

if [ "$DEVICE" = "ruan" ]; then
    MODEL="Redmi Pad Pro 5G"
    PRODUCT_NAME="ruan_global"
    FINGERPRINT="Redmi/ruan/ruan:16/BP2A.250305.002/OS3.0.306.0.WFSINXM:user/release-keys"
else
    MODEL="Redmi Pad Pro"
    PRODUCT_NAME="dizi_global"
    FINGERPRINT="Redmi/dizi/dizi:16/BP2A.250305.002/OS3.0.306.0.WNMINXM:user/release-keys"
fi

setdevicespecs "$DEVICE"
setproductnames "$PRODUCT_NAME"
setmodels "$MODEL" "$MODEL"

resetprop "ro.build.fingerprint" "$FINGERPRINT"
resetprop "ro.system.build.fingerprint" "$FINGERPRINT"
resetprop "ro.vendor.build.fingerprint" "$FINGERPRINT"
resetprop "ro.odm.build.fingerprint" "$FINGERPRINT"
resetprop "ro.product.build.fingerprint" "$FINGERPRINT"
resetprop "ro.system_ext.build.fingerprint" "$FINGERPRINT"

# Hardware and platform properties
resetprop "ro.product.board" "parrot"
resetprop "ro.board.platform" "parrot"
resetprop "ro.build.characteristics" "tablet"
resetprop "ro.recovery.service" "AERA"
resetprop "ro.aera.version" "1.0-Clyra"

log "Successfully configured active identity: $DEVICE ($MODEL)"
log "Assert compatibility targets: $TARGET_DEVICES"
exit 0
