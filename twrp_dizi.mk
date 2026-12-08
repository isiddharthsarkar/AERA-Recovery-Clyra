#
# Copyright (C) 2023-2026 The Android Open Source Project
# Copyright (C) 2024-2026 The AERA Recovery Project
#
# SPDX-License-Identifier: Apache-2.0
#

DEVICE_PATH := device/xiaomi/ruan

# Inherit from device.mk configuration
$(call inherit-product, $(DEVICE_PATH)/device.mk)

# Release name
PRODUCT_RELEASE_NAME := dizi

## Device identifier
PRODUCT_DEVICE := dizi
PRODUCT_NAME := twrp_dizi
PRODUCT_BRAND := Redmi
PRODUCT_MODEL := Redmi Pad Pro
PRODUCT_MANUFACTURER := Xiaomi

# Assert — multi-device unified target (ruan & dizi)
TARGET_OTA_ASSERT_DEVICE := ruan,dizi,dizi_global,dizi_in,dizi_cn,ruan_global,ruan_in

# Theme
AERA_STATUS_ICONS_ALIGN := center

# Strongbox Device Decryption
AERA_INCLUDE_OMAPI := true

# Build fingerprint overrides
PRODUCT_BUILD_PROP_OVERRIDES += \
    PRODUCT_NAME=twrp_dizi \
    TARGET_DEVICE=dizi \
    BUILD_FINGERPRINT=Redmi/dizi/dizi:16/BP2A.250305.002/OS3.0.306.0.WNMINXM:user/release-keys
