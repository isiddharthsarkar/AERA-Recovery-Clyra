#
# Copyright (C) 2024-2026 The AERA Recovery Project
#
# Device: Xiaomi Redmi Pad Pro 5G (ruan) & Redmi Pad Pro (dizi) — Unified "Clyra"
# Platform: Qualcomm SM7435 (Snapdragon 7s Gen 2 / parrot)
# Kernel Integration: Clyra-Flip (Linux 6.6.162)
# Vendor Integration: Clyra-Vendor (Pure 64-Bit / Android 16 API 36)
#

DEVICE_PATH := device/xiaomi/clyra

# Architecture & Pure 64-Bit Profile
TARGET_ARCH := arm64
TARGET_ARCH_VARIANT := armv8-a
TARGET_CPU_ABI := arm64-v8a
TARGET_CPU_VARIANT := generic
TARGET_2ND_ARCH :=
TARGET_2ND_ARCH_VARIANT :=
TARGET_2ND_CPU_ABI :=
TARGET_2ND_CPU_VARIANT :=
TARGET_USES_64_BIT_BINDER := true

# Platform & Bootloader Identifiers
TARGET_BOARD_PLATFORM := parrot
TARGET_BOARD_COMMON_PLATFORM := parrot
TARGET_BOOTLOADER_BOARD_NAME := ruan
TARGET_BOARD_TYPE := tablet
TARGET_DEVICE_ALT := dizi,ruan,garnet,organ,flute

# Target Assert Devices (Multi-Device Unification: Resolves ruan/dizi assert conflicts)
TARGET_OTA_ASSERT_DEVICE := ruan,dizi,dizi_global,dizi_in,dizi_cn,ruan_global,ruan_in,garnet

# Boot Image Header Version 4 (Android 12+ GKI Standard)
BOARD_BOOT_HEADER_VERSION := 4
BOARD_KERNEL_PAGESIZE := 4096
BOARD_RAMDISK_OFFSET := 0x01000000
BOARD_KERNEL_TAGS_OFFSET := 0x00000100
BOARD_INCLUDE_RECOVERY_DTBO := true
BOARD_BOOTCONFIG := androidboot.hardware=qcom androidboot.memcg=1

# Kernel Source & Clyra-Flip Configuration (https://github.com/isiddharthsarkar/Clyra-Flip)
TARGET_KERNEL_ARCH := arm64
TARGET_KERNEL_VERSION := 6.6.162
TARGET_LINUX_KERNEL_VERSION := 6.6
TARGET_KERNEL_SOURCE := kernel/xiaomi/ruan
TARGET_KERNEL_CONFIG := gki_defconfig vendor/parrot_GKI.config vendor/ruan_GKI.config vendor/ruan_android16.config
BOARD_KERNEL_IMAGE_NAME := Image

# Partition Size Targets (UFS 2.2 / SM7435 Partition Layout)
BOARD_RECOVERYIMAGE_PARTITION_SIZE := 104857600    # 100 MiB
BOARD_BOOTIMAGE_PARTITION_SIZE     := 201326592    # 192 MiB
BOARD_VENDOR_BOOTIMAGE_PARTITION_SIZE := 100663296 # 96 MiB
BOARD_DTBOIMG_PARTITION_SIZE       := 25165824     # 24 MiB

# Dynamic Partitions (Qualcomm Super Partition)
BOARD_SUPER_PARTITION_SIZE := 9126805504
BOARD_SUPER_PARTITION_GROUPS := qti_dynamic_partitions
BOARD_QTI_DYNAMIC_PARTITIONS_PARTITION_LIST := \
    system \
    system_ext \
    product \
    vendor \
    vendor_dlkm \
    odm \
    mi_ext

# Filesystem Support
TARGET_USERIMAGES_USE_EXT4 := true
TARGET_USERIMAGES_USE_F2FS := true
BOARD_FLASH_BLOCK_SIZE := 262144

# Qualcomm Hardware & CAF Compatibility (Clyra-Vendor Standard)
BOARD_USES_QCOM_HARDWARE := true
TARGET_USES_QCOM_BSP := true
BOARD_VNDK_VERSION := current
BOARD_API_LEVEL := 36
BOARD_SHIPPING_API_LEVEL := 36
PRODUCT_SHIPPING_API_LEVEL := 36

# Decryption & Keymaster / Keystore (Qualcomm FBE v2 / wrappedkey_v0)
TW_INCLUDE_CRYPTO := true
TW_INCLUDE_CRYPTO_FBE := true
TW_INCLUDE_FBE_METADATA_DECRYPT := true
BOARD_USES_QCOM_FBE_DECRYPTION := true
TARGET_CRYPTFS_HW_PATH := vendor/qcom/opensource/commonsys/cryptfs_hw
TW_LOAD_VENDOR_MODULES := "nt36532_spi.ko xiaomi_touch.ko lct_tp.ko panel_event_notifier.ko leds-qpnp-vibrator-ldo.ko swr_haptics_dlkm.ko touchscreen.ko nt36523.ko goodix_ts.ko synaptics_tcm.ko"

# AERA / TWRP Graphical & Hardware UI Configuration
RECOVERY_VARIANT := aera
TW_THEME := landscape_hdpi
TARGET_SCREEN_WIDTH := 2560
TARGET_SCREEN_HEIGHT := 1600
TARGET_SCREEN_DENSITY := 280
TW_FRAMERATE := 120
TW_MAX_BRIGHTNESS := 4095
TW_DEFAULT_BRIGHTNESS := 1500
TW_BRIGHTNESS_PATH := "/sys/class/backlight/panel0-backlight/brightness"
TW_CUSTOM_CPU_TEMP_PATH := "/sys/class/thermal/thermal_zone45/temp"
TW_VIBRATOR_PATH := "/sys/class/leds/vibrator/activate"
TW_USE_QCOM_HAPTICS_VIBRATOR := true
TW_USE_LEDS_HAPTICS := true
TW_SCREEN_BLANK_ON_BOOT := false
TW_NO_SCREEN_BLANK := true
TW_EXCLUDE_DEFAULT_USB_INIT := true
TW_EXTRA_LANGUAGES := true
TW_INCLUDE_NTFS_3G := true
TW_INCLUDE_RESETPROP := true
TW_OVERRIDE_SYSTEM_PROPS := true

# Multi-Device Identity & Brand Specifications
TW_DEVICE_VERSION := AERA-v1.0-Clyra-Unified
OF_MAINTAINER := AERA-Recovery
FOX_BUILD_TYPE := Official
FOX_USE_TWRP_RECOVERY_IMAGE_BUILDER := 1
FOX_USE_SPECIFIC_ORANGEFOX_SETTINGS := 1

# AERA Project Display & Audio Integration
AERA_FRAMERATE := 120
AERA_UI_ADAPTIVE_RESOLUTION := true
AERA_DEFAULT_BRIGHTNESS := 1023
AERA_MAX_BRIGHTNESS := 2047
AERA_NO_SCREEN_BLANK := true
BOARD_USES_GENERIC_KERNEL_IMAGE := true
AERA_USE_LEGACY_BATTERY_SERVICES := true

# System & Vendor Properties
TARGET_SYSTEM_PROP += $(DEVICE_PATH)/system.prop
TARGET_VENDOR_PROP += $(DEVICE_PATH)/vendor.prop

# AERA Vendor Modules Configuration
AERA_LOAD_VENDOR_MODULES := "rproc_qcom_common.ko qcom_q6v5.ko qcom_q6v5_pas.ko qcom_esoc.ko qcom_sysmon.ko qcom_smd.ko qcom_glink_smem.ko qcom_glink.ko pdr_interface.ko qmi_helpers.ko audio_pkt_dlkm.ko audio_prm_dlkm.ko wsa883x_dlkm.ko xiaomi_touch.ko goodix_core.ko focaltech_fts.ko cnss2.ko msm_kgsl.ko"
AERA_LOAD_VENDOR_MODULES_EXCLUDE_GKI := true
