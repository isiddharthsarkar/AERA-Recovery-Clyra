#!/system/bin/sh
#
# TWRP only indexes prebuilt modules from /vendor/lib/modules/1.1, while our
# staged modules are grouped by kernel release (the module vermagic). Copy the
# exact release set into 1.1 before the module loader runs; fall back to the
# major.minor set if there is one.
#
# A set built for a different kernel is never copied - the kernel would reject
# it on vermagic anyway, and an empty 1.1 lets the installed ROM's own modules
# load instead.
#
# The modules.dep files are generated on the build host by depmod, so no
# depmod is needed at runtime.

SRC_ROOT=/vendor/lib/modules
DST="$SRC_ROOT/1.1"
LOG=/tmp/select-modules.log

REL="$(uname -r)"
KVER="${REL%%.*}.$(printf '%s' "${REL#*.}" | cut -d. -f1)"

SRC=""
for cand in "$REL" "$KVER"; do
    if [ -d "$SRC_ROOT/$cand" ]; then
        SRC="$SRC_ROOT/$cand"
        USED="$cand"
        break
    fi
done

rm -rf "$DST"
mkdir -p "$DST"

if [ -n "$SRC" ]; then
    cp -f "$SRC"/* "$DST"/ 2>/dev/null
    echo "select-modules: using $USED module set for $REL" > "$LOG"
else
    echo "select-modules: no staged module set for $REL (using ROM modules / kernel built-ins)" > "$LOG"
fi

exit 0
