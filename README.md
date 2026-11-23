# AERA Recovery — Clyra Unified (`ruan` & `dizi`)

<p align="center">
  <img src="https://img.shields.io/badge/AERA%20Recovery-v1.0--Clyra-FF5722?style=for-the-badge&logo=android&logoColor=white" alt="AERA Recovery" />
  <img src="https://img.shields.io/badge/Android-16%20(API%2036)-3DDC84?style=for-the-badge&logo=android&logoColor=white" alt="Android 16" />
  <img src="https://img.shields.io/badge/Architecture-Pure%2064--Bit%20(arm64)-8A2BE2?style=for-the-badge&logo=arm&logoColor=white" alt="Pure 64-Bit" />
  <img src="https://img.shields.io/badge/Kernel-6.6.162--Clyra--Flip-blue?style=for-the-badge&logo=linux&logoColor=white" alt="Kernel 6.6.162" />
  <img src="https://img.shields.io/badge/Platform-Qualcomm%20SM7435-D32F2F?style=for-the-badge&logo=qualcomm&logoColor=white" alt="Qualcomm SM7435" />
  <img src="https://img.shields.io/badge/Device%20Target-RUAN%20%26%20DIZI%20Unified-00ACC1?style=for-the-badge" alt="Unified Target" />
  <img src="https://img.shields.io/badge/Build%20System-Local%20Corporate%20Pipeline-success?style=for-the-badge" alt="Local Corporate Pipeline" />
</p>

---

## Executive Overview

**AERA Recovery Clyra** is an enterprise-grade custom recovery environment built for the **Redmi Pad Pro 5G (`ruan`)** and **Redmi Pad Pro Wi-Fi (`dizi`)** family, powered by the **Qualcomm SM7435 (Snapdragon 7s Gen 2 / `parrot`)** platform.

Engineered under the **[AERA Recovery Project](https://github.com/AERA-Recovery)** framework, this tree solves the historical device assert incompatibility found in earlier OrangeFox R11.3 and R12 ports where recovery falsely reported the device as `dizi` on `ruan` hardware, causing ROM installations to abort with assertion errors.

By synthesizing the [**Clyra-Flip Linux 6.6.162 Kernel**](https://github.com/isiddharthsarkar/Clyra-Flip) and [**Clyra-Vendor**](https://github.com/isiddharthsarkar/Clyra-Vendor) pure 64-bit architecture with a **Centralised Corporate Structure Tree** workflow, this project delivers a robust, multi-device unified recovery image built and verified entirely locally without relying on GitHub Actions compute credits.

---

## The Assert Issue & Architectural Resolution

### The Problem
Earlier recovery builds (OrangeFox R11.3 and OrangeFox R12 ported from Garnet) exhibited a critical failure on **Redmi Pad Pro 5G (`ruan`)**:
1. When flashing ROMs tailored for `ruan`, the installer updater-script assert checked `getprop("ro.product.device")` or `getprop("ro.build.product")`.
2. OrangeFox R11.3 forcefully hardcoded `device="dizi"` in `system/bin/unified-script.sh` and `prop.default`.
3. OrangeFox R12 contained a device detection loop that omitted the primary Xiaomi bootloader property (`ro.boot.hwname`) and `/proc/cmdline` parameters, thereby falling back unconditionally to `"dizi"`.
4. As a result, the recovery proclaimed:
   ```text
   assert failed: getprop("ro.product.device") == "ruan" || ...
   Error: This package is for "ruan" devices; this is a "dizi".
   Updater process ended with ERROR: 1
   ```

### The Architectural Solution
AERA Recovery Clyra implements a 6-layer **Dynamic Device Personality Engine** (`system/bin/unified-script.sh`) coupled with a multi-device assert target registration:

```
┌────────────────────────────────────────────────────────────────────────┐
│                   AERA DYNAMIC DEVICE PERSONALITY ENGINE               │
├────────────────────────────────────────────────────────────────────────┤
│ Layer 0: User Manual Override   (/data/recovery/.device, /tmp/.device) │
│ Layer 1: Bootloader Properties  (ro.boot.hwname, hardware.sku)         │
│ Layer 2: Kernel Cmdline Checks  (androidboot.hwname, androidboot.device)│
│ Layer 3: Devicetree Node Check  (/sys/firmware/devicetree/base/model)  │
│ Layer 4: Cellular Baseband Eval (ro.boot.baseband: qcom/mdm vs none)   │
│ Layer 5: Modem NVRAM Partition  (/dev/block/bootdevice/by-name/modemst1│
└────────────────────────────────────────────────────────────────────────┘
                                    │
           ┌────────────────────────┴────────────────────────┐
           ▼                                                 ▼
   [ RUAN IDENTIFIED ]                               [ DIZI IDENTIFIED ]
 • ro.product.device=ruan                            • ro.product.device=dizi
 • ro.build.product=ruan                             • ro.build.product=dizi
 • ro.product.model=Redmi Pad Pro 5G                 • ro.product.model=Redmi Pad Pro
 • ro.product.name=ruan_global                       • ro.product.name=dizi_global
           │                                                 │
           └────────────────────────┬────────────────────────┘
                                    ▼
       [ ro.twrp.target.devices & ro.aera.target.devices ]
       "ruan,dizi,dizi_global,dizi_in,dizi_cn,ruan_global,ruan_in,garnet,clyra"
```

In addition, an interactive command-line utility `/system/bin/set-device` is integrated directly into the recovery root filesystem, allowing users to toggle assert identities dynamically on-the-fly (`set-device ruan` or `set-device dizi`) directly from recovery terminal or adb shell.

---

## Centralised Corporate Structure Tree

This project was engineered and executed following a centralized corporate organizational structure, where specialized departments execute distinct stages of the recovery pipeline:

```
                       ┌─────────────────────────────────────────────────────────┐
                       │           OFFICE OF THE CTO / CHIEF ARCHITECT           │
                       │   System Design, Governance, Specifications Sign-Off    │
                       └────────────────────────────┬────────────────────────────┘
                                                    │
        ┌───────────────────────────────────────────┼───────────────────────────────────────────┐
        │                                           │                                           │
┌───────┴───────────────────────────┐   ┌───────────┴───────────────────────────┐   ┌───────────┴───────────────────────────┐
│ DEPT 1: HAL & KERNEL INTEGRATION  │   │  DEPT 2: DEVICE TREE ARCHITECTURE     │   │ DEPT 3: RAMDISK & ASSERT RESOLUTION   │
│ • Clyra-Flip (Linux 6.6.162)      │   │ • BoardConfig.mk / aera_clyra.mk      │   │ • Dynamic Multi-Device Detection      │
│ • Clyra-Vendor HAL definitions    │   │ • recovery.fstab & twrp.flags         │   │ • system/bin/unified-script.sh        │
│ • Boot Image Header Version 4     │   │ • Android.mk / AndroidProducts.mk     │   │ • system/bin/set-device utility       │
│ • GKI 3.1 & CAF Standards         │   │ • init.recovery.qcom.rc               │   │ • Cleanse prop.default of single locks│
└───────────────────────────────────┘   └───────────────────────────────────────┘   └───────────────────────────────────────┘
        │                                           │                                           │
        └───────────────────────────────────────────┼───────────────────────────────────────────┘
                                                    │
                       ┌────────────────────────────┴────────────────────────────┐
                       │          DEPT 4: QUALITY ASSURANCE & VERIFICATION       │
                       │ • Android Boot v4 Geometry & Magic Validation           │
                       │ • CPIO Archive Integrity & Boundary Checks (<100 MiB)   │
                       │ • Dual-Assert Matrix Simulation (RUAN & DIZI Packages)  │
                       │ • test-asserts.py Automated Test Suite                  │
                       └────────────────────────────┬────────────────────────────┘
                                                    │
                       ┌────────────────────────────┴────────────────────────────┐
                       │      DEPT 5: TECHNICAL COMMUNICATIONS & RELEASE         │
                       │ • Production Artifact Generation (R12 & R11.3 Unified)  │
                       │ • SHA256 Verification Checksums                         │
                       │ • Comprehensive README & About Section Metadata         │
                       │ • Main Branch Git Tracking & Synchronization            │
                       └─────────────────────────────────────────────────────────┘
```

---

## Device & Platform Specifications

| Feature | Redmi Pad Pro 5G (`ruan`) | Redmi Pad Pro Wi-Fi (`dizi`) |
|---|---|---|
| **Form Factor** | Tablet (`ro.build.characteristics=tablet`) | Tablet (`ro.build.characteristics=tablet`) |
| **SoC** | Qualcomm SM7435 (Snapdragon 7s Gen 2) | Qualcomm SM7435 (Snapdragon 7s Gen 2) |
| **CPU Architecture** | 64-bit ARMv8-A (`arm64-v8a`) | 64-bit ARMv8-A (`arm64-v8a`) |
| **GPU** | Adreno 710 | Adreno 710 |
| **Telephony / Radio** | 5G NR / LTE Cellular Modem (`qcom` baseband) | Wi-Fi Only (`none` / `apq` baseband) |
| **Display Resolution** | 2560 × 1600 (120Hz IPS LCD) | 2560 × 1600 (120Hz IPS LCD) |
| **Storage Technology** | UFS 2.2 Dynamic Partitions (Super) | UFS 2.2 Dynamic Partitions (Super) |
| **Decryption Support** | Qualcomm FBE v2 (`wrappedkey_v0`) | Qualcomm FBE v2 (`wrappedkey_v0`) |
| **Kernel Baseline** | [Clyra-Flip](https://github.com/isiddharthsarkar/Clyra-Flip) (Linux 6.6.162 / GKI 3.1) | [Clyra-Flip](https://github.com/isiddharthsarkar/Clyra-Flip) (Linux 6.6.162 / GKI 3.1) |
| **Vendor Baseline** | [Clyra-Vendor](https://github.com/isiddharthsarkar/Clyra-Vendor) (Android 16 API 36) | [Clyra-Vendor](https://github.com/isiddharthsarkar/Clyra-Vendor) (Android 16 API 36) |
| **Boot Header** | Version 4 (4096-byte page size) | Version 4 (4096-byte page size) |
| **Cross-Port Targets** | `garnet` (Note 13 Pro 5G), `organ`/`flute` | `garnet` (Note 13 Pro 5G), `organ`/`flute` |

---

## Production Release Artifacts

All recovery images and flashable zip installers are compiled locally, verified through the QA test suite, and stored under `output/` as well as automatically deployed to `/storage/emulated/0/Download/`:

| Artifact | Base Lineage | Type | File Size | Description |
|---|---|---|---|---|
| **`AERA-Recovery-v1.0-Clyra-Unified-20261123-2359.zip`** | OrangeFox R12 Base | **Flashable ZIP** | **62.93 MiB** | **Timestamped recovery-flashable installer zip** for both `ruan` and `dizi` |
| **`AERA-Recovery-v1.0-Clyra-Unified-20261123-2359.img`** | OrangeFox R12 Base | **Boot Image v4** | **81.73 MiB** | **Timestamped fastboot-flashable recovery image** |
| **`AERA-Recovery-v1.0-Clyra-Unified.zip`** | OrangeFox R12 Base | **Flashable ZIP** | **62.93 MiB** | Primary recovery-flashable installer zip (RUAN + DIZI) |
| **`AERA-Recovery-v1.0-Clyra-Unified.img`** | OrangeFox R12 Base | **Boot Image v4** | **81.73 MiB** | Primary fastboot-flashable recovery image |
| **`AERA-Recovery-v1.0-Clyra-Unified-R12.zip`** | OrangeFox R12 Base | **Flashable ZIP** | **62.93 MiB** | R12 unified flashable zip installer |
| **`AERA-Recovery-v1.0-Clyra-Unified-R12.img`** | OrangeFox R12 Base | **Boot Image v4** | **81.73 MiB** | R12 unified boot image v4 |
| **`AERA-Recovery-v1.0-Clyra-Unified-R11.3.zip`** | OrangeFox R11.3 Base | **Flashable ZIP** | **57.93 MiB** | R11.3 legacy fallback flashable zip installer |
| **`AERA-Recovery-v1.0-Clyra-Unified-R11.3.img`** | OrangeFox R11.3 Base | **Boot Image v4** | **76.32 MiB** | R11.3 legacy fallback boot image v4 |

### SHA256 Verification Checksums
```text
23663d4fd19ab1f4a4dd65b0e9b1dec80106140ee78657dc9c9314ace049806c  AERA-Recovery-v1.0-Clyra-Unified-20261123-2359.zip
6288eeb8b17e5ce36b68417d877c4b162c57a8f7436ca28b8e3aeb35c26aa23d  AERA-Recovery-v1.0-Clyra-Unified-20261123-2359.img
23663d4fd19ab1f4a4dd65b0e9b1dec80106140ee78657dc9c9314ace049806c  AERA-Recovery-v1.0-Clyra-Unified.zip
6288eeb8b17e5ce36b68417d877c4b162c57a8f7436ca28b8e3aeb35c26aa23d  AERA-Recovery-v1.0-Clyra-Unified.img
23663d4fd19ab1f4a4dd65b0e9b1dec80106140ee78657dc9c9314ace049806c  AERA-Recovery-v1.0-Clyra-Unified-R12.zip
6288eeb8b17e5ce36b68417d877c4b162c57a8f7436ca28b8e3aeb35c26aa23d  AERA-Recovery-v1.0-Clyra-Unified-R12.img
5ef51dcfe28af102882463c99d7f7c341bff4153660bf0361144172505ec353d  AERA-Recovery-v1.0-Clyra-Unified-R11.3.zip
c95d4c6dcb2022cd8e849c096d9986245dd8a3d37ca397a4479805d7afa299ae  AERA-Recovery-v1.0-Clyra-Unified-R11.3.img
```

---

## Installation & Flashing Guide

### Method 1: Flashing the AERA Flashable ZIP via Current Recovery (Recommended)
1. The flashable installer is ready in your internal storage: `/storage/emulated/0/Download/AERA-Recovery-v1.0-Clyra-Unified.zip`.
2. Boot your tablet into your current custom recovery (TWRP / OrangeFox).
3. Tap **Install** (or **Install ZIP**).
4. Navigate to `/sdcard/Download/` and select **`AERA-Recovery-v1.0-Clyra-Unified.zip`**.
5. Swipe to confirm flash. The installer will automatically:
   * Verify device hardware compatibility (`ruan` and `dizi`).
   * Extract and flash `recovery.img` to the active recovery partitions (both `_a` and `_b` slots).
6. Tap **Reboot Recovery** to launch directly into AERA Recovery.

### Method 2: Flashing via Fastboot
1. Reboot your tablet into Fastboot mode (`Power + Volume Down`).
2. Connect your device to your host machine or Termux via USB.
3. Flash the recovery image to the active recovery partition:
   ```bash
   fastboot flash recovery /sdcard/Download/AERA-Recovery-v1.0-Clyra-Unified.img
   ```
4. Boot into AERA Recovery:
   ```bash
   fastboot reboot recovery
   ```

### Method 2: Installing from an Existing Recovery
1. Copy `AERA-Recovery-v1.0-Clyra-Unified-Latest.img` to your device's internal storage, MicroSD card, or USB-OTG drive.
2. In your current custom recovery, navigate to **Install** → Select **Install Image**.
3. Choose `AERA-Recovery-v1.0-Clyra-Unified-Latest.img`.
4. Select the **Recovery** partition as the target.
5. Swipe to confirm flash, then reboot to recovery.

---

## Runtime Device Switcher (`set-device`)

If you are cross-testing a ROM that has strict single-device assertion checks or you wish to force the recovery into a specific personality:

Open the recovery **Terminal** or connect via `adb shell`:

```bash
# Check current active device identity and supported targets
set-device

# Force active personality to RUAN (Redmi Pad Pro 5G)
set-device ruan

# Force active personality to DIZI (Redmi Pad Pro Wi-Fi)
set-device dizi
```

The script updates all Android property namespaces (`ro.product.device`, `ro.build.product`, `ro.product.*.device`, `ro.product.model`, and fingerprints) in live memory via `resetprop` and persists the selection so the installer updater process immediately observes the expected identity.

---

## AERA Audio Bridge & Quad-Speaker Rotation Engine (PR #41)

In alignment with upstream [AERA Recovery Pull Request #41](https://github.com/AERA-Recovery/android_bootable_recovery/pull/41) (*"aeraui: expose display rotation state to audio bridge"*), Clyra features a native, real-time quad-speaker stereo channel swapping engine.

### Quad-Speaker Acoustic Geometry on Clyra:
The Redmi Pad Pro 12.1" hardware features 4 independent speaker transducers:
- **TL** (Top-Left) & **TR** (Top-Right)
- **BL** (Bottom-Left) & **BR** (Bottom-Right)

Driven by Qualcomm SM7435 WSA883x smart amplifiers and/or high-performance smart PAs.

```
┌─────────────────────────────────────────────────────────────┐
│                    AERA AUDIO BRIDGE ENGINE                 │
├─────────────────────────────────────────────────────────────┤
│   AERA UI Engine (`aeraui/core/engine.cpp` - PR #41)        │
│   Writes active display rotation to `/tmp/aera-audio-rotation` │
│                      (0°, 90°, 180°, 270°)                  │
└──────────────────────────────┬──────────────────────────────┘
                               │
                               ▼
┌─────────────────────────────────────────────────────────────┐
│         `aera-audio-bridge` Native Rotation Daemon          │
│   • Inotify / Polling watcher on /tmp/aera-audio-rotation   │
│   • Dynamically swaps WSA883x SWR DAC ports & WSA_RXx INP0  │
│   • Universal PCM stereo sample interleaving inversion      │
└──────────────────────────────┬──────────────────────────────┘
                               │
            ┌──────────────────┴──────────────────┐
            ▼                                     ▼
   [ PORTRAIT (0° / 180°) ]             [ LANDSCAPE (90° / 270°) ]
 • Left:  TL, BL (or TR, BR)          • Left:  BL, BR (or TL, TR)
 • Right: TR, BR (or TL, BL)          • Right: TL, TR (or BL, BR)
```

### Command-Line Audio Bridge Controls:
```bash
# Prepare sound card 0 mixer and apply initial orientation
aera-audio-bridge --prepare

# Force immediate one-shot stereo channel synchronization
aera-audio-bridge --sync-rotation

# Launch background rotation daemon (automatically started by init.recovery.qcom.rc)
aera-audio-bridge --daemon
```

---

## Local Build Pipeline (Zero GitHub Actions)

Because GitHub Actions compute credits are exhausted, AERA Recovery Clyra includes an automated, zero-dependency local build system:

```bash
# Build both R12 and R11.3 unified images
./local-build/build-recovery.sh all

# Build only the R12 base image
./local-build/build-recovery.sh r12

# Build only the R11.3 base image
./local-build/build-recovery.sh r11

# Run the Quality Assurance & Assert Validation test suite
python3 local-build/test-asserts.py
```

### Pipeline Stages
1. **Tool Verification**: Automatically checks/compiles the native C `lz4_legacy` compressor using `clang -O3`.
2. **Boot v4 Unpack**: Dissects Android Boot Header v4 images into kernel and ramdisk payloads.
3. **Decompression**: Extracts the LZ4 legacy compressed ramdisk stream into staging rootfs.
4. **Patch Application**: Installs `unified-script.sh`, `set-device`, cleanses `prop.default`, updates `recovery.fstab` and `twrp.flags`.
5. **CPIO Packaging**: Serializes the root filesystem with strict reproducible `0:0` ownership and normalized permissions.
6. **Native LZ4 Legacy Compression**: Compresses the 184MB raw CPIO stream down to ~80-85MB (46% ratio).
7. **Boot v4 Assembly**: Uses `mkbootimg.py` to create the final compliant boot image header version 4.
8. **Automated QA Validation**: Validates image boundaries, partition limits (<100 MiB), header versions, and simulates ROM asserts.

---

## Repository About Section Metadata

For updating the GitHub Repository About section:

* **Description**:
  > Official AERA Recovery for Redmi Pad Pro 5G (ruan) & Redmi Pad Pro (dizi) — Unified "Clyra". Powered by Clyra-Flip 6.6 kernel & Clyra-Vendor, resolves ROM assert mismatch bugs with dynamic multi-device personality detection.
* **Website**:
  > `https://github.com/AERA-Recovery`
* **Topics / Tags**:
  > `aera-recovery`, `ruan`, `dizi`, `clyra`, `redmi-pad-pro`, `redmi-pad-pro-5g`, `sm7435`, `snapdragon-7s-gen-2`, `android-16`, `custom-recovery`, `orangefox`, `twrp`, `clyra-flip`, `clyra-vendor`

---

## Credits & Upstream Projects

* [AERA Recovery Project](https://github.com/AERA-Recovery) — Next-generation native Android recovery environment.
* [Clyra-Flip Kernel](https://github.com/isiddharthsarkar/Clyra-Flip) — Linux 6.6.162 GKI kernel tree for Qualcomm SM7435.
* [Clyra-Vendor](https://github.com/isiddharthsarkar/Clyra-Vendor) — Pure 64-bit Android 16 proprietary vendor HAL tree.
* [OrangeFox Recovery Project](https://orangefox.download) — Base recovery foundation.
* [TeamWin Recovery Project (TWRP)](https://twrp.me) — Open-source custom recovery standard.
