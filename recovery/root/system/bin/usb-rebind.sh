#!/system/bin/sh
#
# dwc3 can fail a UDC bind with -77 (EBADFD) if FunctionFS endpoints are not
# ready yet, leaving adb/MTP offline even though adbd is running. Retry the
# bind after boot and whenever sys.usb.config changes (e.g. MTP / sideload).

UDC="$(getprop sys.usb.controller 2>/dev/null)"
[ -n "$UDC" ] || UDC=a600000.dwc3
CFG=/config/usb_gadget/g1/UDC
LOG=/tmp/usb-rebind.log

[ -e "$CFG" ] || exit 0
[ "$(getprop sys.usb.config 2>/dev/null)" = "none" ] && exit 0

# Give adbd/mtp a moment to open their FunctionFS ep0 before checking.
sleep 1

i=0
while [ $i -lt 20 ]; do
    [ "$(getprop sys.usb.config 2>/dev/null)" = "none" ] && exit 0
    i=$((i + 1))
    cur="$(cat "$CFG" 2>/dev/null)"
    if [ "$cur" != "$UDC" ]; then
        echo "" > "$CFG" 2>/dev/null
        echo "$UDC" > "$CFG" 2>/dev/null
        echo "usb-rebind: attempt $i: wrote $UDC (was '${cur:-empty}')" >> "$LOG"
    else
        echo "usb-rebind: $UDC bound after $i check(s)" >> "$LOG"
        exit 0
    fi
    sleep 2
done

echo "usb-rebind: gave up after $i attempts" >> "$LOG"
exit 0
