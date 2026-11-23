#
# Copyright (C) 2024-2026 The AERA Recovery Project
#
# Clyra (ruan / dizi) device makefile
#

# Dynamic Partitions
PRODUCT_USE_DYNAMIC_PARTITIONS := true

# Pure 64-bit architecture
$(call inherit-product, $(SRC_TARGET_DIR)/product/core_64_bit_only.mk)

# Recovery tools & multi-device scripts
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/recovery/root/system/bin/unified-script.sh:$(TARGET_COPY_OUT_RECOVERY)/root/system/bin/unified-script.sh \
    $(LOCAL_PATH)/recovery/root/system/bin/set-device:$(TARGET_COPY_OUT_RECOVERY)/root/system/bin/set-device \
    $(LOCAL_PATH)/recovery/root/system/bin/aera-audio-bootstrap:$(TARGET_COPY_OUT_RECOVERY)/root/system/bin/aera-audio-bootstrap \
    $(LOCAL_PATH)/recovery/root/system/etc/recovery.fstab:$(TARGET_COPY_OUT_RECOVERY)/root/system/etc/recovery.fstab \
    $(LOCAL_PATH)/recovery/root/system/etc/twrp.flags:$(TARGET_COPY_OUT_RECOVERY)/root/system/etc/twrp.flags

# Additional dependencies
PRODUCT_PACKAGES += \
    aera-audio-bridge \
    libaera_tinyalsa \
    resetprop \
    toybox \
    sh
