#!/system/bin/sh
#
# The CPU thermal zone number depends on the device tree, so link the first
# CPU zone to a stable path. TW_CUSTOM_CPU_TEMP_PATH points at /tmp/cpu_temp.

LINK=/tmp/cpu_temp
rm -f "$LINK"

# Preferred: the CPU cluster sensor.
for z in /sys/class/thermal/thermal_zone*; do
    [ -r "$z/type" ] || continue
    case "$(cat "$z/type" 2>/dev/null)" in
        cpu-0-0*|*cpu-0-0*)
            ln -s "$z/temp" "$LINK"
            exit 0
            ;;
    esac
done

# Fallback: any zone whose type mentions cpu.
for z in /sys/class/thermal/thermal_zone*; do
    [ -r "$z/type" ] || continue
    case "$(cat "$z/type" 2>/dev/null)" in
        *cpu*|*CPU*)
            ln -s "$z/temp" "$LINK"
            exit 0
            ;;
    esac
done

# Last resort: zone 0.
[ -e /sys/class/thermal/thermal_zone0/temp ] && ln -s /sys/class/thermal/thermal_zone0/temp "$LINK"

exit 0
