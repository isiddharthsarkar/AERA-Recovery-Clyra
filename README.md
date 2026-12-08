# AERA Recovery — Clyra Unified (`ruan` & `dizi`)

<p align="center">
  <img src="https://img.shields.io/badge/AERA%20Recovery-v1.0--Clyra-FF5722?style=for-the-badge&logo=android&logoColor=white" alt="AERA Recovery" />
  <img src="https://img.shields.io/badge/Android-16%20(API%2036)-3DDC84?style=for-the-badge&logo=android&logoColor=white" alt="Android 16" />
  <img src="https://img.shields.io/badge/Architecture-Pure%2064--Bit%20(arm64)-8A2BE2?style=for-the-badge&logo=arm&logoColor=white" alt="Pure 64-Bit" />
  <img src="https://img.shields.io/badge/Kernel-6.6.192--Clyra--Flip-blue?style=for-the-badge&logo=linux&logoColor=white" alt="Kernel 6.6.192 Clyra-Flip" />
  <img src="https://img.shields.io/badge/Platform-Qualcomm%20SM7435-D32F2F?style=for-the-badge&logo=qualcomm&logoColor=white" alt="Qualcomm SM7435" />
  <img src="https://img.shields.io/badge/Device%20Target-RUAN%20%26%20DIZI%20Unified-00ACC1?style=for-the-badge" alt="Unified Target" />
  <img src="https://img.shields.io/badge/Build-GitHub%20Actions-success?style=for-the-badge&logo=githubactions&logoColor=white" alt="GitHub Actions" />
</p>

---

## Overview

**AERA Recovery Clyra** is a genuine [AERA Recovery Project](https://github.com/AERA-Recovery) device tree for the **Redmi Pad Pro 5G (`ruan`)** and **Redmi Pad Pro Wi-Fi (`dizi`)** family, powered by the **Qualcomm SM7435 (Snapdragon 7s Gen 2 / `parrot`)** platform and **Android 16 (API 36)**.

This is a real AERA Recovery device tree (`device/xiaomi/ruan`) built on the AERA core (`android_bootable_recovery`, branch `aera-16.0`) — not a renamed OrangeFox recovery. It is built via **GitHub Actions** from the AOSP-based AERA build system.

This tree solves the historical device assert incompatibility found in earlier OrangeFox ports where recovery falsely reported the device as `dizi` on `ruan` hardware, causing ROM installations to abort with assertion errors.

---

## Dynamic Device Personality Engine

AERA Recovery Clyra implements a dynamic device personality engine (`system/bin/unified-script.sh`) that detects the active hardware at boot and sets compatible properties, so both `ruan` and `dizi` ROM packages pass assertion checks:

| Layer | Check | `ruan` (5G) | `dizi` (Wi-Fi) |
|-------|-------|-------------|----------------|
| Bootloader props | `ro.boot.hwname`, `ro.boot.device`, etc. | `*ruan*` | `*dizi*` |
| Kernel cmdline | `/proc/cmdline` | `androidboot.hwname=ruan` | `androidboot.hwname=dizi` |
| Devicetree | `/sys/firmware/devicetree/base/model` | `*ruan*` | `*dizi*` |
| Baseband | `ro.boot.baseband` | `qcom/mdm/msm/sdx` | `none/apq` |
| Modem NVRAM | `/dev/block/bootdevice/by-name/modemst1` | present | absent |

Multi-device assert targets are registered so either personality passes:

```
ro.twrp.target.devices=ruan,dizi,dizi_global,dizi_in,dizi_cn,
ruan_global,ruan_in
```

---

## Runtime Device Switcher (`set-device`)

If you are cross-testing a ROM with strict single-device assertion checks, force the recovery identity from a recovery terminal or `adb shell`:

```bash
# Check current active device identity
set-device

# Force personality to RUAN (Redmi Pad Pro 5G, 5G)
set-device ruan

# Force personality to DIZI (Redmi Pad Pro, Wi-Fi)
set-device dizi
```

The script updates all Android property namespaces (`ro.product.device`, `ro.build.product`, `ro.product.model`, fingerprints, etc.) in live memory via `resetprop` and persists the selection so the installer updater process observes the expected identity.

---

## Device & Platform Specifications

| Feature | Redmi Pad Pro 5G (`ruan`) | Redmi Pad Pro (`dizi`) |
|---------|---------------------------|------------------------|
| **Form Factor** | Tablet | Tablet |
| **SoC** | Qualcomm SM7435 (Snapdragon 7s Gen 2) | Qualcomm SM7435 (Snapdragon 7s Gen 2) |
| **CPU** | 64-bit ARMv8-A (`arm64-v8a`) | 64-bit ARMv8-A (`arm64-v8a`) |
| **GPU** | Adreno 710 | Adreno 710 |
| **Radio** | 5G NR / LTE Cellular | Wi-Fi Only |
| **Display** | 1600 × 2560 native portrait (120 Hz) | 1600 × 2560 native portrait (120 Hz) |
| **Storage** | UFS 2.2 Dynamic Partitions (Super) | UFS 2.2 Dynamic Partitions (Super) |
| **Decryption** | Qualcomm FBE v2 (`wrappedkey_v0`) | Qualcomm FBE v2 (`wrappedkey_v0`) |
| **Boot Header** | Version 4 (4096-byte page) | Version 4 (4096-byte page) |
| **Kernel** | Clyra-Flip Linux 6.6.192 LTS (GKI 4.0) | Clyra-Flip Linux 6.6.192 LTS (GKI 4.0) |

---

## Building from source (AOSP)

Genuine AERA Recovery is an AOSP-based build system:

```bash
source build/envsetup.sh
lunch twrp_ruan-eng
mka adbd recoveryimage
fastboot flash recovery out/target/product/ruan/recovery.img
fastboot reboot recovery
```

The device tree provides:
- `BoardConfig.mk` — AERA `AERA_*` config namespace, SM7435/parrot, boot header v4, A/B + dynamic super partitions, FBE v2 crypto
- `device.mk` / `aera_ruan.mk` / `twrp_ruan.mk` — AERA product definition
- `AndroidProducts.mk` — lunch choices (`twrp_ruan-eng`, `twrp_ruan-userdebug`, `twrp_dizi-eng`, `twrp_dizi-userdebug`)
- `vendorsetup.sh` — AERA environment variables

> The AOSP build workflow was removed from this repository: a full AOSP sync does
> not fit the disk of a standard GitHub-hosted runner. Use the **port pipeline**
> below to produce a recovery image, or build on a server with a large disk
> (see `BUILD-AERA.md`). The run history and root causes are recorded in
> `logs/build-failed.md`.

---

## Porting an existing AERA recovery (no full AOSP build)

When a full AOSP build is not possible (runner disk, no build server), an
existing AERA recovery image can be **ported** to ruan/dizi instead. This needs
only a few hundred MB of disk and runs on a standard GitHub runner.

Files:
- `port/port-aera.sh` — the port script
- `port/bootimg_v4.py` — minimal Android boot header v4 unpack/pack
- `.github/workflows/port.yml` — manual workflow (Actions → *Port AERA Recovery to Clyra*)

The port:
1. takes `recovery.img` from an AERA release ZIP of a donor device,
2. keeps the recovery **ramdisk-only** (no embedded kernel — the Clyra-Flip
   kernel lives in the boot partition and is flashed separately),
3. overlays the Clyra device fixes into the ramdisk
   (`init.recovery.qcom.rc`, `unified-script.sh`, `set-device`,
   `aera-audio-bootstrap`, `runatboot.sh`, `pre_rom_flash.sh`,
   `otg-watch.sh`, `recovery.fstab`, `twrp.flags`, `task_profiles.json`,
   `bbx_applets.lst`, Novatek touch firmware),
4. repacks the boot image (header v4, same geometry as the donor) as
   **`AERA-Unofficial-R1.0-RUAN-DIZI-v1.0.1-<build date>-recovery.img`**
   and verifies magic, header version and the 100 MiB partition limit.

### CI Validation

Before porting, the tree is validated by `.github/workflows/validate.yml`
(runs on push/PR and `workflow_dispatch`), which executes `scripts/check-tree.sh`
and `shellcheck` on all shell scripts. Use `scripts/fetch-prebuilts.sh` to
stage kernel Image, dtb, modules and Novatek touch firmware (not committed to
git).

Install the result in two steps:
1. Flash **`AERA-Unofficial-R1.0-RUAN-DIZI-v1.0.1-<date>-recovery.img`** to
   the recovery partition:
   ```bash
   fastboot flash recovery AERA-Unofficial-R1.0-RUAN-DIZI-v1.0.1-<date>-recovery.img
   ```
2. Flash the **Clyra-Flip kernel** to the boot partition separately
   (e.g. the Clyra-Flip AnyKernel zip) — the recovery image is ramdisk-only
   and contains no kernel of its own.
3. Reboot to recovery.

### Output Assets

The port workflow publishes to **GitHub Actions artifacts** (not GitHub
Releases):

| Asset | Name |
|-------|------|
| Recovery image | `AERA-Unofficial-R1.0-RUAN-DIZI-v1.0.1-<date>-recovery.img` (~83 MiB) |
| Flashable ZIP | `AERA-Unofficial-R1.0-RUAN-DIZI-v1.0.1-<date>-recovery.zip` (~90–95 MiB) |
| Checksums | `.sha256` files for each artifact |
| Port log | `port.log` |

Artifact name: `AERA-Unofficial-R1.0-RUAN-DIZI-v1.0.1-<run_id>` (30-day
retention). To publish to GitHub Releases, add a release step using
`softprops/action-gh-release` or publish manually from the downloaded
artifacts.

### Recommended donor

**POCO F6 (`peridot`)** is the best match among the official AERA builds:

| Requirement | peridot | ruan/dizi |
|---|---|---|
| Manufacturer / vendor conventions | Xiaomi | Xiaomi |
| SoC vendor | Qualcomm (SM8635) | Qualcomm (SM7435) |
| A/B with dedicated recovery partition | yes, 100 MiB | yes, 100 MiB |
| Boot header | v4 | v4 |
| AERA device tree available | yes | this repo |

No AERA build exists on SM7435 itself, so peridot is the closest available
donor; `dada` (Xiaomi 15) is the fallback if peridot's build disappears.

Run locally with:

```bash
port/port-aera.sh <donor.zip|donor.img|url> out/AERA-Unofficial-R1.0-RUAN-DIZI-v1.0.1-20261208-recovery.img
```

> Porting reuses the donor's recovery binaries and vendor HALs, so some
> device-specific services (e.g. decryption) may need further fixes after
> the first boot. It is a bring-up path, not a substitute for an official
> build.
>
> The AERA UI is compiled into the donor's `recovery` binary with a fixed
> 1440-px phone canvas. A ported image therefore keeps the donor's UI
> scaling and orientation; the 16:10 tablet canvas (1980 wide) and forced
> landscape (`RUAN_LANDSCAPE=true`, `TW_ROTATION := 90`) require a source
> build with
> `patches/bootable/recovery/0001-aeraui-Use-a-16-10-canvas-for-ruan.patch`
> applied (see `BUILD-AERA.md`). The runtime rotation toggle in Quick
> Settings can also corrupt the display in ported builds (compiled UI
> transform mismatch) - prefer the source-build rotation setting.

## Tree Scripts & CI Validation

- `scripts/fetch-prebuilts.sh` — stages kernel Image, dtb, vendor modules
  (per kernel version) and Novatek touch firmware from noble6 repos into
  `prebuilt/` (not committed to git).
- `scripts/check-tree.sh` — fast sanity check: required files, shell syntax,
  fstab/twrp.flags parsing, executable bits, no binaries committed.
- `.github/workflows/validate.yml` — CI validation running `check-tree.sh`
  and `shellcheck` on push/PR and `workflow_dispatch`.

### Retrieving logs without a computer

The recovery runs `logsaver.sh`, which keeps a readable snapshot at
**`<storage>/AERA/logs.md`** (internal `Download`, microSD or USB-OTG —
whichever is writable first, retried until storage mounts). It contains the
recovery log, kernel log tail and boot/identity properties, so a tester can
copy it from device storage without `adb pull`.

---

## Repository About Section

The full repository about section (build summary, components, and legend) is published as:

* **[`about.html`](about.html)** — Structured build/components breakdown (Build table, Build Components table, Legend), modeled on a standard build-components format.
* **[`ABOUT.md`](ABOUT.md)** — Markdown version: description, website, topics/tags, and key highlights for the GitHub repository About / social preview.

**Quick reference:**
* **Description**: Unofficial AERA Recovery for Redmi Pad Pro 5G (ruan) & Redmi Pad Pro (dizi) — Unified "Clyra". Genuine AERA Recovery core (`android_bootable_recovery` aera-16.0) with dynamic multi-device personality detection to resolve ROM assert mismatch bugs.
* **Website**: `https://github.com/AERA-Recovery`
* **Topics / Tags**: `aera-recovery`, `ruan`, `dizi`, `redmi-pad-pro`, `redmi-pad-pro-5g`, `sm7435`, `snapdragon-7s-gen-2`, `android-16`, `custom-recovery`, `aera`, `clyra-flip`, `clyra-vendor`, `qualcomm-parrot`

---

## Credits & Upstream Projects

* [AERA Recovery Project](https://github.com/AERA-Recovery) — Native Android recovery environment with LVGL interface, device-aware OTA updates, networking, and runtime plugins.
* [Clyra-Flip Kernel](https://github.com/isiddharthsarkar/Clyra-Flip) — Linux 6.6.192 LTS kernel tree for Qualcomm SM7435 (GKI 4.0, Android 17). Default kernel source.
* [noble6 kernel_xiaomi_ruan-6.6](https://github.com/noble6/kernel_xiaomi_ruan-6.6) — Linux 6.6 kernel source for ruan (axion branch). Alternative kernel source.
* [noble6 device_xiaomi_ruan-6.6](https://github.com/noble6/device_xiaomi_ruan-6.6) — Device tree for ruan with Linux 6.6 support.
* [noble6 device_xiaomi_ruan-kernel-6.6](https://github.com/noble6/device_xiaomi_ruan-kernel-6.6) — Prebuilt kernel Image, dtb, dtbo.img, and modules for ruan.
* [noble6 vendor_xiaomi_ruan-6.6](https://github.com/noble6/vendor_xiaomi_ruan-6.6) — Vendor blobs from HyperOS OS3.0.303.0.WFSMIXM.
* [noble6 toffee_kernel_xiaomi_ruan](https://github.com/noble6/toffee_kernel_xiaomi_ruan) — Toffee kernel variant for ruan.
* [Clyra-Vendor](https://github.com/isiddharthsarkar/Clyra-Vendor) — Pure 64-bit Android 16 vendor HAL tree.
* [Android Open Source Project](https://source.android.com/) — AOSP recovery foundation.
* [TeamWin Recovery Project (TWRP)](https://twrp.me) — Inherited recovery code (preserved copyright/license notices).
* [OrangeFox Recovery Project](https://orangefox.download) — Inherited recovery code (preserved copyright/license notices).

AERA builds on Android Recovery and inherited work from TWRP and OrangeFox. Original copyright and license notices are preserved in the relevant source files.

## Kernel Source Selection

The build supports three kernel sources, selectable via `KERNEL_SOURCE`:

| Source | Kernel | Config | Prebuilt Image |
|--------|--------|--------|----------------|
| `clyra` (default) | Clyra-Flip 6.6.192 LTS (GKI 4.0) | parrot_GKI + ruan_GKI + android17 | Clyra-Flip release |
| `noble6` | noble6 6.6 (axion) | ruan_defconfig | device_xiaomi_ruan-kernel-6.6 |
| `toffee` | noble6 toffee kernel | ruan_defconfig | device_xiaomi_ruan-kernel-6.6 |

Set `KERNEL_SOURCE=noble6` or `KERNEL_SOURCE=toffee` in the build environment or via GitHub Actions workflow_dispatch input.
