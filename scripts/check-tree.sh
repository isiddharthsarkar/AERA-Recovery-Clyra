#!/usr/bin/env bash
#
# Fast, source-less sanity checks for the device tree. Runs locally and in
# .github/workflows/validate.yml.
#
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

FAILED=0
ok()   { printf '  ok   %s\n' "$*"; }
fail() { printf '  FAIL %s\n' "$*"; FAILED=$((FAILED + 1)); }

echo "== required files =="
for f in \
    AndroidProducts.mk BoardConfig.mk device.mk aera_ruan.mk twrp_ruan.mk twrp_dizi.mk \
    vendorsetup.sh \
    recovery/root/system/etc/recovery.fstab \
    recovery/root/system/etc/twrp.flags \
    recovery/root/system/etc/task_profiles.json \
    recovery/root/system/etc/vintf/manifest.xml \
    recovery/root/init.recovery.qcom.rc \
    recovery/root/init.recovery.usb.rc \
    recovery/root/vendor/etc/init/ruan-crypto.rc \
    recovery/root/vendor/bin/qseecomd \
    recovery/root/vendor/bin/hw/android.hardware.security.keymint-service-qti \
    recovery/root/system/bin/otg-watch.sh \
    recovery/root/system/bin/otg-mode.sh \
    recovery/root/system/bin/adsp-charger.sh \
    recovery/root/system/bin/cpu-temp.sh \
    recovery/root/system/bin/select-modules.sh \
    recovery/root/system/bin/usb-rebind.sh \
    recovery/root/system/bin/logsaver.sh \
    recovery/root/system/bin/setup-blockdev.sh \
    recovery/root/system/bin/unified-script.sh \
    recovery/root/system/bin/set-device \
    recovery/root/system/bin/runatboot.sh \
    recovery/root/system/bin/pre_rom_flash.sh \
    recovery/root/system/bin/aera-audio-bootstrap \
    scripts/fetch-prebuilts.sh README.md; do
    [ -e "$f" ] && ok "$f" || fail "missing $f"
done

echo "== shell syntax =="
while IFS= read -r script; do
    if bash -n "$script" 2>/dev/null; then
        ok "$script"
    else
        fail "bash -n $script"
    fi
done < <(find . -path ./.git -prune -o -name '*.sh' -print | sort)

echo "== fstab syntax =="
for f in recovery/root/system/etc/recovery.fstab recovery/root/system/etc/twrp.flags; do
    while IFS= read -r line; do
        case "$line" in ''|'#'*) continue ;; esac
        set -- $line
        if [ "$#" -lt 4 ]; then
            fail "$f: too few fields: $line"
        fi
    done < "$f"
    ok "$f parsed"
done

echo "== executables =="
for f in vendorsetup.sh recovery/root/system/bin/*.sh scripts/*.sh; do
    [ -x "$f" ] && ok "$f is executable" || fail "$f is not executable"
done

echo "== no binaries committed in prebuilt =="
while IFS= read -r f; do
    case "$f" in
        prebuilt/Android.mk|prebuilt/modules.seed|prebuilt/kernel-configs/*) ;;
        *) fail "unexpected staged file: $f (run scripts/fetch-prebuilts.sh instead)" ;;
    esac
done < <(find prebuilt -type f | sort)

echo
if [ "$FAILED" -gt 0 ]; then
    echo "E: $FAILED check(s) failed"
    exit 1
fi
echo "All checks passed."
