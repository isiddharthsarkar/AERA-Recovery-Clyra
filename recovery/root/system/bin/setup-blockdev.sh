#!/system/bin/sh
#
# Copyright (C) 2024-2026 The AERA Recovery Project
# Ruan/Dizi block device symlink setup.
#
# Recovery fstab entries use /dev/block/bootdevice/by-name/... and
# /dev/block/by-name/... . Some ROMs do not export ro.boot.bootdevice to
# recovery (or name the UFS host differently), in which case the plain init
# `wait`/`symlink` lines leave /dev/block/bootdevice missing: nothing mounts,
# file browsing opens nothing and reboot/power-off hang (they need /misc).
#
# This script finds the real by-name directory whatever the layout is and
# creates both symlinks. It runs synchronously from init (`exec_start`) in
# the `on fs` stage, before the recovery binary reads the fstab.

log() { echo "I:$*" >> /tmp/recovery.log 2>/dev/null; }

link() {
    # link <target> <link>
    [ -e "$1" ] || return 0
    if [ "$(readlink "$2" 2>/dev/null)" = "$1" ]; then
        return 0
    fi
    rm -f "$2" 2>/dev/null
    ln -s "$1" "$2" 2>/dev/null && log "blockdev: $2 -> $1"
}

done_ok() {
    [ -d /dev/block/bootdevice/by-name ] && [ -d /dev/block/by-name ]
}

for i in 1 2 3 4 5 6 7 8 9 10; do
    done_ok && break

    # 1. Path from the bootloader property (normal case).
    BOOTDEV="$(getprop ro.boot.bootdevice 2>/dev/null)"
    if [ -n "$BOOTDEV" ]; then
        link "/dev/block/platform/soc/$BOOTDEV" /dev/block/bootdevice
    fi

    # 2. Known SM7435 UFS host path.
    link /dev/block/platform/soc/1d84000.ufshc /dev/block/bootdevice

    # 3. Whatever by-name directory ueventd actually created.
    if [ ! -d /dev/block/bootdevice/by-name ]; then
        for p in /dev/block/platform/*/*/by-name /dev/block/platform/soc/*/by-name /dev/block/*/by-name; do
            [ -d "$p" ] || continue
            case "$p" in
                /dev/block/by-name) continue ;;
            esac
            link "$p" /dev/block/by-name
            link "$(dirname "$p")" /dev/block/bootdevice
            break
        done
    fi

    done_ok && break
    sleep 1
done

# Always provide /dev/block/by-name when one of the two exists.
if [ ! -e /dev/block/by-name ] && [ -d /dev/block/bootdevice/by-name ]; then
    link /dev/block/bootdevice/by-name /dev/block/by-name
fi

if done_ok; then
    log "blockdev: by-name ready"
else
    log "blockdev: WARNING by-name not found"
    ls /dev/block/ >> /tmp/recovery.log 2>&1
fi
exit 0
