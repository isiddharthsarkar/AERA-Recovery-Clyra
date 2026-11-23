#
# Copyright (C) 2024-2026 The AERA Recovery Project
#
# Clyra (ruan / dizi) TWRP Product Definition
#

# Identifier for common platform
COMMON_SOC := sm7435
PRODUCT_PLATFORM := parrot

# Custom vendor used in build tree
CUSTOM_VENDOR := twrp
BOARD_VENDOR := xiaomi
PRODUCT_DEVICE := clyra
PRODUCT_NAME := twrp_clyra
PRODUCT_BRAND := Xiaomi
PRODUCT_MODEL := Redmi Pad Pro (Unified)
PRODUCT_MANUFACTURER := Xiaomi

DEVICE_PATH := device/xiaomi/clyra

# Inherit from hardware-specific part of the product configuration
$(call inherit-product, $(DEVICE_PATH)/device.mk)
