# GitHub Repository About Section Configuration

To update the GitHub repository settings for [AERA-Recovery-Clyra](https://github.com/isiddharthsarkar/AERA-Recovery-Clyra):

## 1. Description
```text
Unofficial AERA Recovery for Redmi Pad Pro 5G (ruan) & Redmi Pad Pro (dizi) — Unified "Clyra". Genuine AERA Recovery core (android_bootable_recovery aera-16.0) with dynamic multi-device personality detection to resolve ROM assert mismatch bugs.
```

## 2. Website URL
```text
https://github.com/AERA-Recovery
```

## 3. Topics / Tags
Copy and paste each tag into the GitHub repository topics field:
* `aera-recovery`
* `ruan`
* `dizi`
* `clyra`
* `redmi-pad-pro`
* `redmi-pad-pro-5g`
* `sm7435`
* `snapdragon-7s-gen-2`
* `android-16`
* `custom-recovery`
* `aera`
* `clyra-flip`
* `clyra-vendor`
* `qualcomm-parrot`
* `noble6`
* `toffee-kernel`

## 4. About Section (full detail)

The complete about section is published as `about.html` in this repository, modeled on a structured build-components format:

| Section | Contents |
|---------|----------|
| **Build** | Recovery product, version, platform, build type, target device |
| **Build Components** | Recovery core, vendor, device tree, kernel, UI, audio bridge, personality engine, decryption, touch firmware, boot header, dynamic partitions, USB-OTG watcher, task profiles |
| **Legend** | SRC (source built) / BIN (prebuilt binary firmware) |

Open `about.html` for the full structured breakdown of every component in the AERA Recovery Clyra image.

---

### Key Highlights for Social Preview / About
* **Genuine AERA Recovery Core** — Built on `android_bootable_recovery` (aera-16.0), not a renamed OrangeFox recovery.
* **Unified Dual-Device Compatibility** — Eliminates the "This package is for ruan; device is dizi" assert error via the dynamic device personality engine.
* **Kernel & Vendor Harmony** — Clyra-Flip Linux 6.6.192 LTS (GKI 4.0), noble6 6.6 kernel, or noble6 toffee kernel + Clyra-Vendor pure 64-bit Android 16.
* **Multiple Kernel Sources** — Clyra-Flip (default), noble6 kernel_xiaomi_ruan-6.6, or noble6 toffee_kernel_xiaomi_ruan — selectable via `KERNEL_SOURCE`.
* **Ramdisk-Only Recovery** — ~83 MiB, under the 100 MiB recovery partition limit. Kernel is flashed separately to the boot partition via Clyra-Flip AnyKernel zip.
* **GitHub Actions Build** — AOSP-based build system; no local flashable-zip pipeline.
* **CI Validation** — `validate.yml` runs `check-tree.sh` and `shellcheck` on push/PR.
