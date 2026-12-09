#!/system/bin/sh
#
# Copyright (C) 2024-2026 The AERA Recovery Project
# Ruan/Dizi Post-Boot Setup Script
#

DEBUG=0
[ "$DEBUG" = "1" ] && set -o xtrace

LOGMSG() {
    echo "I:$@" >> /tmp/recovery.log
}

isloaded() {
    # lsmod lists kernel names with underscores (dwc3_msm), while module
    # files and modprobe use dashes (dwc3-msm): normalize before matching.
    # Presence of the module line is enough - the "used" column may be 0.
    name=$(echo "$1" | tr '-' '_')
    lsmod | grep -q "^${name} " && echo "1" || echo "0"
}

# Load a module from the installed ROM's module directories.
# The recovery boots the ROM's kernel, so the ROM's modules are the ones
# that match it (stock 5.10 or custom 6.6). Layouts differ per ROM:
#   /vendor/lib/modules/1.1   (versioned, TWRP-style)
#   /vendor/lib/modules      (flat)
#   /vendor_dlkm/lib/modules
#   /lib/modules             (bundled in the recovery ramdisk)
try_modprobe() {
    mod="$1"
    [ "$(isloaded "$mod")" = "1" ] && { LOGMSG "$mod is already loaded"; return 0; }
    for d in /vendor/lib/modules/1.1 /vendor/lib/modules /vendor_dlkm/lib/modules /tmp/vendor/lib/modules /lib/modules; do
        [ -d "$d" ] || continue
        modprobe -d "$d" "$mod" 2>/dev/null
        [ "$(isloaded "$mod")" = "1" ] && { LOGMSG "$mod loaded from $d"; return 0; }
    done
    # Last resort: insmod the .ko directly (dependencies may be built-in).
    ko=$(find /vendor/lib/modules /vendor_dlkm/lib/modules /lib/modules -name "$mod.ko" 2>/dev/null | head -1)
    if [ -n "$ko" ]; then
        insmod "$ko" 2>/dev/null
        [ "$(isloaded "$mod")" = "1" ] && { LOGMSG "$mod insmod from $ko"; return 0; }
    fi
    LOGMSG "$mod not available"
    return 1
}

# Touch/pen, charger/battery, Wi-Fi, Bluetooth and mobile-data/IPC glue.
# Dependency modules (QMI/QRTR/GLink/remoteproc) are loaded before leaf
# drivers so insmod fallback works even without modules.dep.
load_vendor_drivers() {
    for mod in \
        qmi_helpers qrtr qrtr-smd qcom_glink qcom_glink_smem qcom_smd \
        pdr_interface rproc_qcom_common qcom_sysmon qcom_q6v5 qcom_q6v5_pas \
        qcom_q6v5_mss \
        nt36532_spi nt36xxx-spi nt36xxx-i2c xiaomi_touch \
        focaltech_touch focaltech_fts goodix_core goodix_fod \
        qseecom-mod qseecom_dlkm \
        qti_battery_charger_main qti_battery_charger pmic_glink_altmode pmic_glink \
        altmode-glink ucsi_glink fsa4480-i2c \
        dwc3-msm phy-msm-ssusb-qmp phy-msm-snps-hs usb_bam \
        cnss_prealloc cnss_utils cnss_nl mi_cnss_statistic \
        cnss_plat_ipc_qmi_svc wlan_firmware_service cnss2 qca_cld3_qca6750 \
        btpower bluetooth_power bt_fm_slim \
        ipa_fmwk ipa3 rmnet_core rmnet_ctl rmnet_offload
    do
        try_modprobe "$mod"
    done

    # Ensure touch/pen device nodes and active pen scanning are usable once modules load.
    [ -e /dev/xiaomi-touch ] && { chown system:system /dev/xiaomi-touch; chmod 0660 /dev/xiaomi-touch; } 2>/dev/null
    [ -e /dev/mipp_pen0 ] && { chown system:system /dev/mipp_pen0; chmod 0660 /dev/mipp_pen0; } 2>/dev/null
    if [ -e /sys/class/touch/touch_dev/pen_connect_strategy ]; then
        chown system:system /sys/class/touch/touch_dev/pen_connect_strategy 2>/dev/null
        chmod 0664 /sys/class/touch/touch_dev/pen_connect_strategy 2>/dev/null
        echo 1 > /sys/class/touch/touch_dev/pen_connect_strategy 2>/dev/null
    fi
}

# Create symlinks for busybox applets from predefined list
selected_busybox_applets() {
    bb=/sbin/busybox
    list=/bbx_applets.lst
    [ ! -f "$bb" ] && bb=/system/bin/busybox
    [ ! -f "$bb" ] && return
    [ ! -f "$list" ] && list=/system/etc/bbx_applets.lst
    [ ! -f "$list" ] && return

    for applet in $(cat "$list"); do
        [ ! -e "/sbin/$applet" ] && ln -sf "$bb" "/sbin/$applet" 2>/dev/null
    done
}

run_ksu_spoof() {
    if [ -f /system/bin/ksu_spoof.sh ]; then
        LOGMSG "- Running KSU spoof script"
        /system/bin/ksu_spoof.sh 12 2>/dev/null || true
    fi
}

# Dump bring-up state to the recovery log so failures can be diagnosed from
# an adb pull of /tmp/recovery.log without re-flashing.
dump_diagnostics() {
    {
        echo "--- runatboot diagnostics $(date) ---"
        echo "kernel: $(uname -r)"
        echo "power_supply:"
        ls /sys/class/power_supply/ 2>/dev/null
        for ps in /sys/class/power_supply/*/capacity; do
            [ -f "$ps" ] && echo "  $ps=$(cat "$ps" 2>/dev/null)"
        done
        echo "loaded modules (touch/charger/usb):"
        lsmod | grep -E "touch|charger|pmic|dwc3|qseecom|ufs" 2>/dev/null
        echo "block by-name:"
        ls /dev/block/by-name/ 2>/dev/null | head -30
        echo "--- end diagnostics ---"
    } >> /tmp/recovery.log 2>&1
}

LOGMSG "- Running $0 on $(date)"
selected_busybox_applets
run_ksu_spoof
load_vendor_drivers
dump_diagnostics

# Create USB-OTG mount point
mkdir -p /usb_otg 2>/dev/null

exit 0
