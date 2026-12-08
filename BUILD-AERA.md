# Building Real AERA Recovery for Ruan/Dizi

This document describes how to build **genuine AERA Recovery** (the real
`android_bootable_recovery` core from https://github.com/AERA-Recovery) for the
Ruan/Dizi device tree (`device/xiaomi/ruan`) in this repo.

## ⚠️ Important: this cannot be built on this phone

Real AERA Recovery is an **AOSP-based build system**, not a standalone flashable-zip
script. It requires:

- A full **AOSP source tree** (`android-16.0.0_r1` superproject) — ~100+ GB
- `repo` tool, Java (JDK 17+), clang, ninja, and the full AOSP toolchain
- ~100–200 GB of free disk space and a fast x86_64 Linux host

**This phone (Termux) has none of these.** Do not attempt to run `mka` here.
Build on a proper Linux workstation/server instead.

## What is already in this repo

The real AERA device tree has been added under `device/xiaomi/ruan`:

| File | Purpose |
|------|---------|
| `BoardConfig.mk` | AERA `AERA_*` config namespace, SM7435/parrot, boot header v4, A/B, dynamic partitions, FBE crypto, multi-device assert targets |
| `device.mk` | Product inheritance (`base.mk`, `core_64_bit_only`, `virtual_ab_ota`, `vendor/twrp/config/common.mk`, `aera_ruan.mk`) |
| `aera_ruan.mk` | AERA UI/display settings for Redmi Pad Pro 12.1" 2560×1600 120Hz |
| `twrp_ruan.mk` | Product definition (`PRODUCT_NAME := twrp_ruan`) |
| `twrp_dizi.mk` | Product definition (`PRODUCT_NAME := twrp_dizi`) |
| `AndroidProducts.mk` | Product makefiles + lunch choices (`twrp_ruan-eng`, `twrp_ruan-userdebug`, `twrp_dizi-eng`, `twrp_dizi-userdebug`) |
| `vendorsetup.sh` | AERA env vars (`AERA_BUILD_STATUS`, `AERA_TARGET_DEVICES`, etc.) |
| `system.prop` / `vendor.prop` | Device properties |
| `board-info.txt` | `require board=parrot|ruan|dizi` |
| `Android.mk` / `Android.bp` | Soong/Blueprint module definitions |
| `prebuilt/kernel-configs/` | Clyra-Flip kernel configs (parrot_GKI, ruan_GKI, dizi_GKI, *_android17, debugfs) |

The Clyra-Flip kernel (**Linux 6.6.192 LTS, GKI 4.0**) is sourced from
https://github.com/isiddharthsarkar/Clyra-Flip. The kernel Image is downloaded
from Clyra-Flip releases during the CI build (not stored in git). Kernel config
files are staged in `prebuilt/kernel-configs/` and copied into the kernel source
tree by the GitHub Actions workflow.

The recovery ramdisk files (kept from the Clyra tree, carrying the OrangeFox-inspired
device-support ideas) live in `recovery/root/`:

- `system/bin/unified-script.sh` — 6-layer dynamic device personality engine
  (bootloader props, cmdline, devicetree, baseband, modem partition) that picks
  `ruan` or `dizi` at runtime
- `system/bin/set-device` — runtime identity switcher (`set-device ruan` /
  `set-device dizi`) for forcing assert personality per-ROM
- `system/bin/aera-audio-bootstrap` — AERA audio bridge (PR #41)
- `system/etc/recovery.fstab`, `system/etc/twrp.flags`
- Vendor firmware for Novatek touch panels (BOE/CSOT)

## Build steps (on a proper Linux build server)

### 1. Initialize the AOSP + AERA source tree

```bash
mkdir aera-build && cd aera-build
repo init -u https://github.com/AERA-Recovery/android_manifest.git -b aera-16.0 \
          -m default.xml
repo sync -c -j$(nproc) --force-sync --no-clone-bundle --optimized-fetch --prune
```

This syncs the AOSP superproject at `android-16.0.0_r1`.

### 2. Overlay the AERA core and vendor trees

```bash
# AERA recovery core replaces AOSP bootable/recovery
rm -rf bootable/recovery
git clone https://github.com/AERA-Recovery/android_bootable_recovery.git \
          -b aera-16.0 bootable/recovery

# AERA vendor build integration
git clone https://github.com/AERA-Recovery/android_vendor_recovery.git \
          -b aera-16.0 vendor/aera

# Clyra device tree (this repo)
git clone <this-repo-url> device/xiaomi/ruan

# Optional: the AERA UI is authored for a 1440x3168 phone canvas. The tree
# already sets AERA_SCREEN_W := 1485 / AERA_SCREEN_H := 2376 (1980x3168,
# matching the 1600x2560 panel). This patch changes the compiled default
# canvas as well; apply it only if the UI still renders narrow.
# (cd bootable/recovery && git am ../../device/xiaomi/ruan/patches/bootable/recovery/*.patch)
```

### Kernel source selection

The build supports three kernel sources via `KERNEL_SOURCE`:

| `KERNEL_SOURCE` | Kernel repo | Branch | Notes |
|---|---|---|---|
| `clyra` (default) | [Clyra-Flip](https://github.com/isiddharthsarkar/Clyra-Flip) | main | Linux 6.6.192 LTS, GKI 4.0. Image resolved from the latest release asset. |
| `noble6` | [kernel_xiaomi_ruan-6.6](https://github.com/noble6/kernel_xiaomi_ruan-6.6) | axion | Linux 6.6 source, `ruan_defconfig`. |
| `toffee` | [toffee_kernel_xiaomi_ruan](https://github.com/noble6/toffee_kernel_xiaomi_ruan) | main | Alternative kernel variant. |

For `noble6`/`toffee` the following companion repos are also synced via
`.repo/local_manifests/noble6-ruan.xml`:

- [device_xiaomi_ruan-6.6](https://github.com/noble6/device_xiaomi_ruan-6.6) (axion) → `device/xiaomi/ruan`
- [device_xiaomi_ruan-kernel-6.6](https://github.com/noble6/device_xiaomi_ruan-kernel-6.6) (axion) → `device/xiaomi/ruan-kernel` (prebuilt Image, dtb, dtbo.img, modules)
- [vendor_xiaomi_ruan-6.6](https://github.com/noble6/vendor_xiaomi_ruan-6.6) (axion) → `vendor/xiaomi/ruan` (HyperOS OS3.0.303.0.WFSMIXM blobs)

```bash
# Copy the local manifest before syncing
mkdir -p .repo/local_manifests
cp .repo/local_manifests/noble6-ruan.xml .repo/local_manifests/
repo sync -c -j$(nproc) --force-sync --no-clone-bundle --optimized-fetch --prune

# Select the kernel source
export KERNEL_SOURCE=noble6   # or toffee, or clyra (default)
```

### Clyra-Flip kernel configs

Kernel config files live in `prebuilt/kernel-configs/` at the repository root and
are staged into the kernel source tree during CI. The kernel Image is downloaded
from Clyra-Flip releases and placed at `prebuilt/kernel` (not stored in git).



### 3. Build

```bash
cd aera-build
source build/envsetup.sh
lunch twrp_ruan-eng
mka adbd recoveryimage
```

Artifacts appear in `out/target/product/ruan/` as `recovery.img`.

### 4. Flash

```bash
fastboot flash recovery out/target/product/ruan/recovery.img
fastboot reboot recovery
```

## Device-support ideas preserved (from OrangeFox → AERA)

The Ruan/Dizi tree keeps these OrangeFox-inspired device-support features inside the
real AERA structure:

- **Multi-device personality** — `unified-script.sh` detects `ruan` (5G, cellular
  baseband `qcom/mdm`) vs `dizi` (Wi-Fi, baseband `none`/`apq`) via bootloader
  properties, kernel cmdline, devicetree model, baseband eval, and modem NVRAM
  partition, then sets matching `ro.product.device`, `ro.build.product`, model,
  and fingerprint.
- **Runtime switcher** — `set-device ruan | set-device dizi` lets you force the
  identity from a recovery terminal or `adb shell`, so ROM install asserts for
  either device pass.
- **Multi-device assert targets** — `ro.twrp.target.devices` /
  `TARGET_OTA_ASSERT_DEVICE` includes `ruan,dizi,dizi_global,dizi_in,dizi_cn,
  ruan_global,ruan_in`.
