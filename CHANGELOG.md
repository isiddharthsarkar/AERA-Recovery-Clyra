# Changelog

All notable changes to **AERA Recovery Ruan/Dizi** (`ruan` & `dizi`).

## [v1.0.8] - 2026-12-09

### Fixed

- Ported AERA recovery from donor device via GitHub Actions port pipeline
- Unified ramdisk-only recovery (~83 MiB, under 100 MiB partition limit)
- Kernel flashed separately to boot partition via Clyra-Flip AnyKernel zip

## [v1.0.7] - 2026-12-08

### Fixed

- Ported AERA recovery from donor device via GitHub Actions port pipeline
- Unified ramdisk-only recovery (~83 MiB, under 100 MiB partition limit)
- Kernel flashed separately to boot partition via Clyra-Flip AnyKernel zip

## [v1.0.6] - 2026-12-08

### Fixed

- Ported AERA recovery from donor device via GitHub Actions port pipeline
- Unified ramdisk-only recovery (~83 MiB, under 100 MiB partition limit)
- Kernel flashed separately to boot partition via Clyra-Flip AnyKernel zip

## [v1.0.5] - 2026-12-08

### Fixed

- Ported AERA recovery from donor device via GitHub Actions port pipeline
- Unified ramdisk-only recovery (~83 MiB, under 100 MiB partition limit)
- Kernel flashed separately to boot partition via Clyra-Flip AnyKernel zip

## [v1.0.4] - 2026-12-08

### Fixed

- Ported AERA recovery from donor device via GitHub Actions port pipeline
- Unified ramdisk-only recovery (~83 MiB, under 100 MiB partition limit)
- Kernel flashed separately to boot partition via Clyra-Flip AnyKernel zip

## [v1.0.3] - 2026-12-08

### Fixed

- Ported AERA recovery from donor device via GitHub Actions port pipeline
- Unified ramdisk-only recovery (~83 MiB, under 100 MiB partition limit)
- Kernel flashed separately to boot partition via Clyra-Flip AnyKernel zip

## [v1.0.2] - 2026-12-08

### Fixed

- Ported AERA recovery from donor device via GitHub Actions port pipeline
- Unified ramdisk-only recovery (~83 MiB, under 100 MiB partition limit)
- Kernel flashed separately to boot partition via Clyra-Flip AnyKernel zip

## [v1.0.1] - 2026-12-08

### Fixed

- Ported AERA recovery from donor device via GitHub Actions port pipeline
- Unified ramdisk-only recovery (~83 MiB, under 100 MiB partition limit)
- Kernel flashed separately to boot partition via Clyra-Flip AnyKernel zip
- Resolved CI validation failures in `check-tree.sh` (removed nonexistent `ci/*.sh` check, allowed `prebuilt/kernel-configs/*`, made `vendorsetup.sh` executable)
- Renamed device codename from `clyra` to `ruan/dizi` product naming (`twrp_ruan`, `twrp_dizi`, `aera_ruan.mk`)
- Removed `garnet` and `clyra` from OTA assert targets
- Added `import /init.recovery.qcom_decrypt.rc` for FBE v2 decryption
- Added `otg-watch.sh` USB-OTG watcher service
- Corrected display resolution to native 1600×2560 portrait
- Corrected brightness path to `ae00000.qcom,mdss_mdp` backlight node
- Disabled haptics (tablet has no vibration motor)
- Added `libexpat` device module for key handling
- Added `task_profiles.json` and `bbx_applets.lst` to ramdisk
- Added `scripts/fetch-prebuilts.sh` and `scripts/check-tree.sh`
- Added `.github/workflows/validate.yml` for CI validation
- Bumped version from v1.0.0 to v1.0.1

## [v1.0.0] - 2026-12-07

First unified release for the Redmi Pad Pro 5G (`ruan`) and Redmi Pad Pro Wi-Fi
(`dizi`) on Qualcomm SM7435 (`parrot`).

### Added

- Genuine AERA Recovery device tree for Ruan/Dizi (`device/xiaomi/ruan`), built on
  `android_bootable_recovery` (`aera-16.0`), Android 16 (API 36).
- Unified multi-device personality engine (`unified-script.sh`) with six
  detection layers: manual override, bootloader properties, kernel cmdline,
  devicetree model/compatible, cellular baseband, modem NVRAM.
- Runtime identity switcher `set-device ruan|dizi`.
- Multi-device assert targets: `ruan,dizi,dizi_global,dizi_in,dizi_cn,
  ruan_global,ruan_in`.
- AERA audio bridge with quad-speaker rotation (AERA PR #41).
- Novatek NT36532 touch firmware for BOE and CSOT panels.
- Clyra-Flip Linux 6.6.192 LTS (GKI 4.0) kernel configs, kept byte-identical
  to upstream.
- noble6 ruan sources (kernel, device tree, prebuilt kernel, vendor blobs,
  toffee kernel), selectable with `KERNEL_SOURCE=clyra|noble6|toffee`.
- GitHub Actions pipelines: three-job AOSP build (`kernel-image`,
  `build-recovery`, `verify-image`) and a low-disk port workflow.
- Porting toolchain (`port/bootimg_v4.py`, `port/port-aera.sh`) that ports an
  existing AERA recovery from a donor device, overlays the device fixes and
  repacks a boot header v4 image.

### Changed

- Replaced the OrangeFox re-skin pipeline with a real AERA device tree
  structure (`AERA_*` namespace, `aera_ruan.mk`, `twrp_ruan.mk`).
- Recovery fstab now tries erofs first (the actual filesystem on these
  devices), with ext4 fallback entries.
- Documentation: README, ABOUT.md, structured `about.html`, BUILD-AERA.md.

### Fixed

- USB controller corrected to `a600000.ssusb` from `ro.boot.usbcontroller`.
- ADSP firmware booted only after `/firmware` is mounted.
- Recovery scripts made executable and init files actually installed into the
  ramdisk.
- Restored the `qcom_decrypt` import (provided by `device/qcom/twrp-common`).
- cpio repack fallbacks and donor detection by file magic in the port script.
- Port keeps the ramdisk-only recovery layout: 82 MiB, under the 100 MiB
  recovery partition.

### Removed

- OrangeFox-based local build pipeline (`local-build/`) and stale build
  artifacts (`output/`, `prebuilt/Android.mk`).
- Legacy `init.recovery.usb.rc` and `prop.default` (superseded by AERA's base
  USB init and the runtime personality engine).
