# Logs

Consolidated history of workflow and build failures with their root causes.
Newest entries first. Per-run details also live in
[`logs/build-failed.md`](logs/build-failed.md) and
[`logs/build-success.md`](logs/build-success.md).

---

## Hardware report v1.0.7 (ruan): rotation glitch, Wi-Fi off, adb/MTP off

**Symptoms:** Home / Plugin Manager / Reboot pages render fine; toggling
Rotation in Quick Settings garbles the display (pixelated stripes); Wi-Fi
toggle fails ("Wi-Fi action failed", radio disabled); PC connection shows
Off (no adb/MTP).

**Analysis:**
1. Rotation: the transform is compiled into the AERA UI binary. A ported
   image reuses the donor's binary, so the runtime rotation toggle can
   mismatch the framebuffer stride on this panel. Not fixable by overlay;
   use the source build's `RUAN_LANDSCAPE`/`TW_ROTATION` instead.
2. Wi-Fi: the CNSS stack was not loaded by `runatboot.sh` (only touch /
   charger / PMIC / USB modules were). The radio stays down without
   `cnss2` + `qca_cld3_*` + firmware service.
3. adb/MTP: the port kept the donor's USB init while the rest of the
   ramdisk now uses the noble6 init/vendor stack. The proven noble6
   `init.recovery.usb.rc` is now overlaid as well.

**Fix:** Wi-Fi modules added to the `runatboot.sh` load list;
`init.recovery.usb.rc` added to the port overlay; rotation limitation
documented in README.

---

## Stuck on AERA logo (Android 16 tester, v1.0.1-v1.0.3)

**Root cause (confirmed against the working noble6
[device_xiaomi_ruan-AERA](https://github.com/noble6/device_xiaomi_ruan-AERA)
tree):** keystore2 starts before KeyMint exists and aborts in a loop
(`keystore2: panicked ... connect_keymint`), and AERA's UI waits for
keystore2 - so the UI never leaves the logo. The KeyMint stack
(`qseecomd`, `android.hardware.security.keymint-service-qti`, keymaster
libs, `ruan-crypto.rc`) was not shipped in the ramdisk.

**Fix:** ship the vendor KeyMint/qseecom stack from the noble6 tree
(`recovery/root/vendor/`), import `ruan-crypto.rc` from
`init.recovery.qcom.rc`, start qseecomd after `/firmware` mounts, start
KeyMint after `vendor.sys.listeners.registered`, and restart keystore2
once KeyMint runs. Also adopted the reference tree's fstab, twrp.flags,
init and board settings.

---

## v1.0.3 logs on hardware (logcat + dmesg from ruan, stock 5.10 kernel)

**Symptoms:** touch dead, battery `--%`, boot ~10 s slower than needed,
keystore2 panic loop.

**Root causes found in the logs:**
1. `NVT-ts spi0.0: Direct firmware load for novatek_ts_fw_boe.bin failed
   with error -2` — the Novatek firmware was only installed at
   `/vendor/firmware`, and `/vendor` is a mount point (the real vendor
   partition shadows ramdisk files there).
2. `charge_status UNKNOWN, charging 1, status NOT_SUPPORTED, capacity 0` and
   no `/sys/class/power_supply/battery` node — the charger driver never
   loaded; only 4 modules from `/lib/modules` were loaded, none from the
   ROM's vendor module dirs.
3. `Command 'wait /sys/kernel/boot_adsp/boot' ... took 5000ms and failed` and
   `Command 'wait /sys/class/power_supply/battery' ... took 5000ms and
   failed` — both sysfs nodes don't exist on the 5.10 kernel, so init
   blocked 5 s each.
4. `keystore2: panicked ... connect_keymint: Trying to connect to genuine
   KeyMint service` + `Could not find
   'android.hardware.keymaster@4.0::IKeymasterDevice/default'` — the
   KeyMaster HAL is not installed in the donor ramdisk (known limitation,
   non-fatal when /data is not encrypted).

**Fix:**
- Firmware installed to `/system/etc/firmware` in addition to
  `/vendor/firmware` (device.mk + port overlay).
- `runatboot.sh` tries every module layout (`/vendor/lib/modules[/1.1]`,
  `/vendor_dlkm/lib/modules`, `/lib/modules`) with an `insmod` fallback and
  loads charger/PMIC/USB modules.
- The two failing init waits were removed; ADSP boot stays in
  `aera-audio-bootstrap`, which checks the node exists first.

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
