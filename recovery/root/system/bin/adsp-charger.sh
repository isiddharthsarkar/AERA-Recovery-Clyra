#!/system/bin/sh
#
# Boot ADSP so pmic_glink and qti_battery_charger_main can register
# /sys/class/power_supply/battery, then restart health-hal-2-1 so recovery
# receives live battery percentage and charging state.

LOG=/tmp/adsp-charger.log
MOUNTED_FW=0

log() {
    echo "adsp-charger: $*" >> "$LOG"
}

: > "$LOG"

SLOT="$(getprop ro.boot.slot_suffix)"
MODEM_BLK="/dev/block/bootdevice/by-name/modem${SLOT}"

if [ ! -d /firmware/image ] && [ -e "$MODEM_BLK" ]; then
    mkdir -p /firmware
    if mount -t vfat -o ro "$MODEM_BLK" /firmware 2>/dev/null; then
        MOUNTED_FW=1
        log "mounted $MODEM_BLK at /firmware"
    else
        log "failed to mount $MODEM_BLK at /firmware"
    fi
fi

# Legacy sysfs trigger (if present on downstream kernels).
if [ -e /sys/kernel/boot_adsp/boot ]; then
    echo 1 > /sys/kernel/boot_adsp/boot 2>/dev/null
    log "triggered /sys/kernel/boot_adsp/boot"
fi

# Upstream qcom_q6v5_pas remoteproc trigger (5.10 / 6.6 GKI).
for rp in /sys/class/remoteproc/remoteproc*; do
    [ -r "$rp/name" ] || continue
    name="$(cat "$rp/name" 2>/dev/null)"
    case "$name" in
        *adsp*)
            state="$(cat "$rp/state" 2>/dev/null)"
            if [ "$state" = "offline" ]; then
                echo start > "$rp/state" 2>/dev/null
                log "started $name ($rp)"
            else
                log "$name ($rp) already in state '$state'"
            fi
            ;;
    esac
done

# Wait for qti_battery_charger_main to register the battery power_supply.
i=0
while [ $i -lt 20 ]; do
    if [ -d /sys/class/power_supply/battery ]; then
        log "battery power_supply appeared after ${i}x0.5s"
        break
    fi
    i=$((i + 1))
    sleep 0.5
done

if [ ! -d /sys/class/power_supply/battery ]; then
    log "timed out waiting for /sys/class/power_supply/battery"
fi

# healthd only scans /sys/class/power_supply at startup; restart it so it
# picks up the newly registered battery device.
setprop ctl.restart health-hal-2-1
log "restarted health-hal-2-1"

if [ "$MOUNTED_FW" = 1 ]; then
    umount /firmware 2>/dev/null
    log "unmounted /firmware"
fi

exit 0
