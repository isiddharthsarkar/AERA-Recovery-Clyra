# Logs

Consolidated history of workflow and build failures with their root causes.
Newest entries first. Per-run details also live in
[`logs/build-failed.md`](logs/build-failed.md) and
[`logs/build-success.md`](logs/build-success.md).

---

## Validate workflow failures (runs 47996766085, 47998206888, 47999580856, 48000318444)

**Failed step:** `Run check-tree.sh` (shellcheck step skipped)

**Root causes:** `scripts/check-tree.sh` had three defects:
1. It checked `ci/*.sh` for the executable bit, but this repo has no `ci/`
   directory (that layout comes from the Orangefox tree).
2. `vendorsetup.sh` was committed without the executable bit.
3. `prebuilt/kernel-configs/*.config` were flagged as "unexpected staged
   files", but they are text kernel configs that belong in git.

**Fix:** removed the `ci/*.sh` check, `chmod +x vendorsetup.sh`, allow
`prebuilt/kernel-configs/*` (commit `5889677`).

---

## Port dispatch rejected (run 48002123482, 0s)

**Error:** `HTTP 422: failed to parse workflow: Unrecognized named-value:
'RELEASE_VERSION'`

**Root cause:** `tag_name: ${{ RELEASE_VERSION }}` used a bare expression.
GitHub Actions only accepts named values such as `env.`, `inputs.`,
`steps.`, `github.` or `secrets.`.

**Fix:** `tag_name: ${{ env.RELEASE_VERSION }}` (commit `9588cfd`).

---

## Port failure (run 48002560643)

**Failed step:** `Port AERA recovery to Ruan/Dizi`

**Root cause:** the donor URL (`.../downloads/<uuid>`) has no `.zip`
extension, and the port script detected ZIPs by extension. The ZIP was
treated as a raw recovery image, so the boot header unpack failed.

**Fix:** detect the donor type by file magic (`PK`), fall back to any
`*.img` inside the ZIP, and add a toybox-compatible cpio fallback
(commit `b7357e2`).

---

## Missing ramdisk files (found by local integration test)

**Root cause:** `bbx_applets.lst` and `task_profiles.json` were referenced
by `runatboot.sh` / the overlay list but were never installed into the
ramdisk; `device.mk` also pointed at the wrong source path for
`bbx_applets.lst`. The port script's overlay list named a file that did not
exist, which aborts the port.

**Fix:** correct source path, add both files to `PRODUCT_COPY_FILES` and to
the port overlay, map `bbx_applets.lst` to `/system/etc/` (commits
`cef91a1`, `b7357e2`).

---

## Hardware: stuck at AERA logo (Android 16 device, v1.0.1)

**Symptom:** UI renders (power menu, lockscreen), volume/power keys work, but
reboot/power off hang, browsing opens nothing, battery shows `--%`.

**Root cause:** `setprop module.ignore_loads 1` in
`init.recovery.qcom.rc` skipped loading **all** vendor modules from the
installed ROM (touch, USB gadget, qseecom, charger, storage). The display
driver is built into the kernel, so the UI still came up. Additionally the
`boot-hal-1-2` and `health-hal-2-1` services were no longer started, which
breaks reboot/slot control and battery reporting.

**Fix:** removed `module.ignore_loads`, restored both HAL starts, corrected
the brightness path, expanded the vendor module list (commit `fadc65f`).

---

## Hardware: battery shows `--%` (v1.0.2)

**Root cause:** the health HAL needs `/sys/class/power_supply`, which only
appears once the charger driver is loaded. The ported image uses the
donor's module list, so the ruan charger modules never loaded.

**Fix:** `runatboot.sh` now loads charger/PMIC/USB modules via modprobe and
dumps bring-up diagnostics (kernel version, power_supply capacities,
modules, block devices) to `/tmp/recovery.log` (commit `d4f3a87`).

---

## Version display mismatch (v1.0.3 flashed, showed v1.0.2)

**Root cause:** the version shown inside recovery came from the donor's
AERA build metadata, not from this repo's release tag. Verified by
unpacking the published v1.0.3 image: it contains no `1.0.2` version
string. `ro.aera.version` was also hardcoded to an old value in
`unified-script.sh`.

**Fix:** `port-aera.sh` stamps the release version into
`/system/etc/aera-release`; `unified-script.sh` reads it at boot and sets
`ro.aera.version` (commit `86d7cb9`).

---

## AOSP full build on GitHub runner (run 47886229963)

**Error:** `No space left on device`

**Root cause:** a full AOSP sync does not fit on a standard GitHub-hosted
runner.

**Fix:** the AOSP build workflow was removed; only the low-disk port
pipeline remains. See `logs/build-failed.md` for the full analysis.
