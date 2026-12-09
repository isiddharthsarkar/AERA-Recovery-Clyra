#!/system/bin/sh
#
# Force the dwc3 controller into host (OTG) or peripheral (adb) mode.
#
# Usually the Type-C role switch does this automatically. Use this helper if
# USB-OTG storage is not detected while adb works:
#
#   otg-mode.sh host     # release the gadget, act as USB host
#   otg-mode.sh device   # back to peripheral + adb
#
# From recovery: TWRP terminal, or
#   adb shell otg-mode.sh host

MODE_PATH=/sys/bus/platform/devices/a600000.ssusb/mode

usage() {
    echo "usage: $0 host|device"
    exit 1
}

[ -e "$MODE_PATH" ] || { echo "E: $MODE_PATH not found"; exit 1; }

case "$1" in
    host)
        # Unbind the gadget first, otherwise the mode write is rejected.
        setprop sys.usb.config none
        sleep 1
        echo host > "$MODE_PATH"
        echo "I: USB mode: host (OTG). Run '$0 device' to get adb back."
        ;;
    device)
        echo peripheral > "$MODE_PATH"
        setprop sys.usb.config adb
        echo "I: USB mode: peripheral (adb)."
        ;;
    *)
        usage
        ;;
esac
