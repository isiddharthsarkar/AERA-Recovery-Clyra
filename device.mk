#
# Copyright (C) 2023-2026 The Android Open Source Project
# Copyright (C) 2024-2026 The AERA Recovery Project
#
# SPDX-License-Identifier: Apache-2.0
#
# Clyra (ruan / dizi) device makefile — real AERA Recovery device tree
#

DEVICE_PATH := device/xiaomi/clyra

# Base product configuration
$(call inherit-product, $(SRC_TARGET_DIR)/product/base.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/core_64_bit_only.mk)

# Virtual A/B OTA configuration
$(call inherit-product, $(SRC_TARGET_DIR)/product/virtual_ab_ota.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/virtual_ab_ota/compression_with_xor.mk)

# Emulated storage support
$(call inherit-product, $(SRC_TARGET_DIR)/product/emulated_storage.mk)

# Configure TWRP common.mk (AERA builds on TWRP/OrangeFX inherited recovery code)
$(call inherit-product, vendor/twrp/config/common.mk)

# Device-specific AERA configuration
$(call inherit-product, $(DEVICE_PATH)/aera_clyra.mk)

# Recovery tools & multi-device scripts (OrangeFox-inspired device-support ideas)
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/board-info.txt:$(TARGET_COPY_OUT_RECOVERY)/root/board-info.txt \
    $(LOCAL_PATH)/recovery/root/system/bin/unified-script.sh:$(TARGET_COPY_OUT_RECOVERY)/root/system/bin/unified-script.sh \
    $(LOCAL_PATH)/recovery/root/system/bin/set-device:$(TARGET_COPY_OUT_RECOVERY)/root/system/bin/set-device \
    $(LOCAL_PATH)/recovery/root/system/bin/aera-audio-bootstrap:$(TARGET_COPY_OUT_RECOVERY)/root/system/bin/aera-audio-bootstrap \
    $(LOCAL_PATH)/recovery/root/system/bin/runatboot.sh:$(TARGET_COPY_OUT_RECOVERY)/root/system/bin/runatboot.sh \
    $(LOCAL_PATH)/recovery/root/system/bin/pre_rom_flash.sh:$(TARGET_COPY_OUT_RECOVERY)/root/system/bin/pre_rom_flash.sh \
    $(LOCAL_PATH)/recovery/root/system/etc/recovery.fstab:$(TARGET_COPY_OUT_RECOVERY)/root/system/etc/recovery.fstab \
    $(LOCAL_PATH)/recovery/root/system/etc/twrp.flags:$(TARGET_COPY_OUT_RECOVERY)/root/system/etc/twrp.flags

# Clyra-Flip kernel configs — staged by CI workflow into the kernel source tree
# (see .github/workflows/build.yml). Configs live in prebuilt/kernel-configs/.
KERNEL_CONFIG_FILES := \
    $(LOCAL_PATH)/prebuilt/kernel-configs/parrot_GKI.config \
    $(LOCAL_PATH)/prebuilt/kernel-configs/ruan_GKI.config \
    $(LOCAL_PATH)/prebuilt/kernel-configs/ruan_android17.config \
    $(LOCAL_PATH)/prebuilt/kernel-configs/dizi_GKI.config \
    $(LOCAL_PATH)/prebuilt/kernel-configs/dizi_android17.config \
    $(LOCAL_PATH)/prebuilt/kernel-configs/debugfs.config

PRODUCT_PACKAGES += \
    aera-audio-bridge \
    libaera_tinyalsa \
    clyra_modules \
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
