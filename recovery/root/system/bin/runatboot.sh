#!/system/bin/sh
#
# Copyright (C) 2024-2026 The AERA Recovery Project
# Clyra (ruan / dizi) Post-Boot Setup Script
#

DEBUG=0
[ "$DEBUG" = "1" ] && set -o xtrace

LOGMSG() {
    echo "I:$@" >> /tmp/recovery.log
}

substring() {
    echo "$1" | cut -d ' ' -f "$2"
}

isloaded() {
    local f=$(lsmod | grep ^"$1")
    local c=$(substring "$f" 3)
    local c2=$(substring "$f" 4)
    if [ -n "$c2" ] || [ -n "$c" -a "$c" != "0" ]; then
        echo "1"
    else
        echo "0"
    fi
}

# Load touch drivers
load_touch_drivers() {
    local path1=/vendor/lib/modules/1.1
    local path2=/tmp/vendor/lib/modules
    local path3=/lib/modules
    local modules="xiaomi_touch focaltech_touch focaltech_fts goodix_core goodix_fod"

    for mod in $modules; do
        if [ "$(isloaded $mod)" = "1" ]; then
            LOGMSG "$mod is already loaded"
            continue
        fi
        modprobe -d "$path1" "$mod" 2>/dev/null
        [ "$(isloaded $mod)" = "1" ] && continue
        modprobe -d "$path2" "$mod" 2>/dev/null
        [ "$(isloaded $mod)" = "1" ] && continue
        modprobe -d "$path3" "$mod" 2>/dev/null
    done
}

# Create symlinks for busybox applets from predefined list
selected_busybox_applets() {
    local bb=/sbin/busybox
    local list=/bbx_applets.lst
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

LOGMSG "- Running $0 on $(date)"
selected_busybox_applets
run_ksu_spoof
load_touch_drivers

# Create USB-OTG mount point
mkdir -p /usb_otg 2>/dev/null

exit 0
