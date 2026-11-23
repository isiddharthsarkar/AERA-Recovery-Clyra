#!/system/bin/sh
#
# Copyright (C) 2024-2026 The AERA Recovery Project
# Clyra (ruan / dizi) Post-Boot Setup Script
#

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

selected_busybox_applets
exit 0
