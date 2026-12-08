#!/system/bin/sh
#
# Keep /dev/block/usb_otg pointing at the first partition of the first
# USB mass-storage disk.
#
# On this platform UFS exposes several SCSI disks (sda..sdf), so a USB stick
# is usually sdg - but the letter shifts with the number of UFS LUNs, with USB
# hubs and with sticks that have no partition table. twrp.flags uses
# /dev/block/usb_otg as the alternate device, so TWRP can mount whichever
# device actually appeared.
#
# Runs from init (service otg_watch) for the lifetime of recovery.

USB_LINK=/dev/block/usb_otg
DISK_LINK=/dev/block/usb_otg_disk

link_to() {
    # link_to <link> <target>
    [ "$(readlink "$1" 2>/dev/null)" = "$2" ] && return 0
    rm -f "$1"
    [ -n "$2" ] && ln -s "$2" "$1"
    return 0
}

while true; do
    target=""
    disk=""

    for sysdev in /sys/block/sd*; do
        [ -e "$sysdev" ] || continue

        # Only USB disks. UFS lives under .../ufshc, USB under .../usbN.
        case "$(readlink -f "$sysdev" 2>/dev/null)" in
            *usb*) ;;
            *) continue ;;
        esac

        name="${sysdev##*/}"
        disk="/dev/block/$name"

        # First partition (sdX1, ...), or the whole disk for superfloppy sticks.
        for part in "$sysdev/$name"*; do
            [ -e "$part" ] || continue
            pname="${part##*/}"
            if [ -b "/dev/block/$pname" ]; then
                target="/dev/block/$pname"
                break
            fi
        done
        [ -n "$target" ] || target="$disk"
        break
    done

    link_to "$USB_LINK" "$target"
    link_to "$DISK_LINK" "$disk"

    sleep 2
done
