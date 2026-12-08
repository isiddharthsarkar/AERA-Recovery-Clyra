#
# Copyright (C) 2023-2026 The Android Open Source Project
# Copyright (C) 2024-2026 The AERA Recovery Project
#
# SPDX-License-Identifier: Apache-2.0
#
# Clyra (ruan / dizi) device makefile — real AERA Recovery device tree
#

DEVICE_PATH := device/xiaomi/ruan

# Base product configuration
$(call inherit-product, $(SRC_TARGET_DIR)/product/base.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/core_64_bit_only.mk)

# Virtual A/B OTA configuration
$(call inherit-product, $(SRC_TARGET_DIR)/product/virtual_ab_ota.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/virtual_ab_ota/compression_with_xor.mk)

# Emulated storage support
$(call inherit-product, $(SRC_TARGET_DIR)/product/emulated_storage.mk)

# Configure TWRP common.mk (AERA builds on TWRP/OrangeFox inherited recovery code)
$(call inherit-product, vendor/twrp/config/common.mk)

# Device-specific AERA configuration
$(call inherit-product, $(DEVICE_PATH)/aera_ruan.mk)

# Recovery ramdisk files.
# init.recovery.qcom.rc is imported by AERA's init via
#   import /init.recovery.${ro.hardware}.rc
# and defines the unified-script service (ruan/dizi personality engine).
# No prop.default is shipped: the personality engine sets every identity
# property at runtime.
PRODUCT_COPY_FILES += \
    $(DEVICE_PATH)/board-info.txt:$(TARGET_COPY_OUT_RECOVERY)/root/board-info.txt \
    $(DEVICE_PATH)/recovery/root/init.recovery.qcom.rc:$(TARGET_COPY_OUT_RECOVERY)/root/init.recovery.qcom.rc \
    $(DEVICE_PATH)/recovery/root/system/bin/unified-script.sh:$(TARGET_COPY_OUT_RECOVERY)/root/system/bin/unified-script.sh \
    $(DEVICE_PATH)/recovery/root/system/bin/set-device:$(TARGET_COPY_OUT_RECOVERY)/root/system/bin/set-device \
    $(DEVICE_PATH)/recovery/root/system/bin/aera-audio-bootstrap:$(TARGET_COPY_OUT_RECOVERY)/root/system/bin/aera-audio-bootstrap \
    $(DEVICE_PATH)/recovery/root/system/bin/runatboot.sh:$(TARGET_COPY_OUT_RECOVERY)/root/system/bin/runatboot.sh \
    $(DEVICE_PATH)/recovery/root/system/bin/pre_rom_flash.sh:$(TARGET_COPY_OUT_RECOVERY)/root/system/bin/pre_rom_flash.sh \
    $(DEVICE_PATH)/recovery/root/system/bin/otg-watch.sh:$(TARGET_COPY_OUT_RECOVERY)/root/system/bin/otg-watch.sh \
    $(DEVICE_PATH)/recovery/root/system/bin/logsaver.sh:$(TARGET_COPY_OUT_RECOVERY)/root/system/bin/logsaver.sh \
    $(DEVICE_PATH)/recovery/root/system/bin/setup-blockdev.sh:$(TARGET_COPY_OUT_RECOVERY)/root/system/bin/setup-blockdev.sh \
    $(DEVICE_PATH)/recovery/root/system/etc/recovery.fstab:$(TARGET_COPY_OUT_RECOVERY)/root/system/etc/recovery.fstab \
    $(DEVICE_PATH)/recovery/root/system/etc/twrp.flags:$(TARGET_COPY_OUT_RECOVERY)/root/system/etc/twrp.flags \
    $(DEVICE_PATH)/recovery/root/bbx_applets.lst:$(TARGET_COPY_OUT_RECOVERY)/root/system/etc/bbx_applets.lst \
    $(DEVICE_PATH)/recovery/root/system/etc/task_profiles.json:$(TARGET_COPY_OUT_RECOVERY)/root/system/etc/task_profiles.json

# Touch controller firmware (Novatek NT36532, BOE + CSOT panels).
# Installed to BOTH /vendor/firmware and /system/etc/firmware: the kernel
# searches /etc/firmware, /vendor/firmware, ... in order, and /vendor is a
# mount point (the real vendor partition shadows ramdisk files there).
PRODUCT_COPY_FILES += \
    $(call find-copy-subdir-files,*,$(DEVICE_PATH)/recovery/root/vendor/firmware,$(TARGET_COPY_OUT_RECOVERY)/root/vendor/firmware) \
    $(call find-copy-subdir-files,*,$(DEVICE_PATH)/recovery/root/vendor/firmware,$(TARGET_COPY_OUT_RECOVERY)/root/system/etc/firmware)

# Clyra-Flip kernel configs — staged by CI workflow into the kernel source tree
# (see .github/workflows/port.yml). Configs live in prebuilt/kernel-configs/.
KERNEL_CONFIG_FILES := \
    prebuilt/kernel-configs/parrot_GKI.config \
    prebuilt/kernel-configs/ruan_GKI.config \
    prebuilt/kernel-configs/ruan_android17.config \
    prebuilt/kernel-configs/dizi_GKI.config \
    prebuilt/kernel-configs/dizi_android17.config \
    prebuilt/kernel-configs/debugfs.config

# Noble6 ruan sources (https://github.com/noble6/)
# Device tree: device/xiaomi/ruan-6.6 (axion branch)
# Kernel:      kernel/xiaomi/ruan-6.6 (axion branch)
# Prebuilt:    device/xiaomi/ruan-kernel-6.6 (axion branch) — Image, dtb, dtbo.img, modules
# Vendor:      vendor/xiaomi/ruan-6.6 (axion branch) — HyperOS OS3.0.303.0.WFSMIXM blobs
# Toffee:      kernel/xiaomi/ruan-toffee (main branch) — alternative kernel variant
NOBLE6_RUAN_DEVICE_TREE := device/xiaomi/ruan
NOBLE6_RUAN_KERNEL_PREBUILT := device/xiaomi/ruan-kernel
NOBLE6_RUAN_VENDOR := vendor/xiaomi/ruan

# Copy noble6 vendor firmware into the recovery ramdisk when using a noble6 kernel source.
# The full noble6 LineageOS device.mk / ruan-vendor.mk are intentionally NOT inherited:
# they target a complete Android product, not a recovery-only image. The repos are
# still synced via .repo/local_manifests/noble6-ruan.xml so their paths are available
# (see TARGET_KERNEL_SOURCE / TARGET_PREBUILT_KERNEL in BoardConfig.mk).
ifeq ($(KERNEL_SOURCE),noble6)
    PRODUCT_COPY_FILES += \
        $(call find-copy-subdir-files,*,$(NOBLE6_RUAN_VENDOR)/proprietary/vendor/firmware,$(TARGET_COPY_OUT_RECOVERY)/root/vendor/firmware)
endif

PRODUCT_PACKAGES += \
    aera-audio-bridge \
    libaera_tinyalsa \
    resetprop \
    toybox \
    sh

# API level — Android 16 (API 36)
PRODUCT_SHIPPING_API_LEVEL := 36
PRODUCT_TARGET_VNDK_VERSION := 36
BOARD_SHIPPING_API_LEVEL := 36
SHIPPING_API_LEVEL := 36

# Dynamic partitions
PRODUCT_USE_DYNAMIC_PARTITIONS := true

# Soong namespaces
PRODUCT_SOONG_NAMESPACES += $(DEVICE_PATH)
