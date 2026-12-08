#!/system/bin/sh
#
# Copyright (C) 2024-2026 The AERA Recovery Project
# Ruan/Dizi log persistence.
#
# The recovery log lives in /tmp (tmpfs) and is lost on reboot. Testers may
# not have a computer to `adb pull` it, but they can read device storage, so
# this service keeps a readable snapshot at:
#
#   <storage>/AERA/logs.md
#
# Storage candidates are tried in order: internal Download (needs /data to
# mount and decrypt), microSD, USB-OTG. If none is writable yet the loop
# simply retries, so the snapshot appears as soon as storage comes up.

LOG_SRC=/tmp/recovery.log
OUT_NAME=AERA
SLEEP_SECS=60

write_snapshot() {
    target="$1"
    mkdir -p "$target/$OUT_NAME" 2>/dev/null || return 1
    out="$target/$OUT_NAME/logs.md"
    {
        echo "# AERA Recovery logs"
        echo
        echo "Saved: $(date)"
        echo "Kernel: $(uname -r)"
        echo
        echo "## Identity / boot properties"
        echo '```'
        getprop 2>/dev/null | grep -E "ro\.aera|ro\.product\.(device|model)|ro\.boot\.(hwname|device|slot_suffix|baseband)" | head -30
        echo '```'
        echo
        echo "## Recovery log (tail)"
        echo '```'
        tail -400 "$LOG_SRC" 2>/dev/null
        echo '```'
        echo
        echo "## Kernel log (tail)"
        echo '```'
        dmesg 2>/dev/null | tail -150
        echo '```'
    } > "$out" 2>/dev/null
}

while true; do
    for d in /sdcard/Download /sdcard /external_sd /usb_otg /usb_storage; do
        [ -d "$d" ] || continue
        if touch "$d/.aera-logtest" 2>/dev/null; then
            rm -f "$d/.aera-logtest"
            write_snapshot "$d"
            break
        fi
    done
    sleep "$SLEEP_SECS"
done
