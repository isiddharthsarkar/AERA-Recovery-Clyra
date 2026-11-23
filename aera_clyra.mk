#
# Copyright (C) 2024-2026 The AERA Recovery Project
#
# Device product definition for Clyra (ruan / dizi unified)
#

# Inherit from official AERA configuration
$(call inherit-product, $(SRC_TARGET_DIR)/product/generic.mk)

# Inherit from device makefile
$(call inherit-product, device/xiaomi/clyra/device.mk)

PRODUCT_NAME := aera_clyra
PRODUCT_DEVICE := clyra
PRODUCT_BRAND := Redmi
PRODUCT_MODEL := Redmi Pad Pro (Unified)
PRODUCT_MANUFACTURER := Xiaomi

PRODUCT_BUILD_PROP_OVERRIDES += \
    PRODUCT_NAME=aera_clyra \
    TARGET_DEVICE=clyra \
    BUILD_FINGERPRINT=Redmi/ruan/ruan:16/BP2A.250305.002/OS3.0.306.0.WFSINXM:user/release-keys
