#
# Copyright (C) 2023-2026 The Android Open Source Project
# Copyright (C) 2024-2026 The AERA Recovery Project
#
# SPDX-License-Identifier: Apache-2.0
#
# Device: Xiaomi Redmi Pad Pro 5G (ruan) & Redmi Pad Pro (dizi) — Unified "Clyra"
# Platform: Qualcomm SM7435 (Snapdragon 7s Gen 2 / parrot)
# Recovery: AERA Recovery (real AERA core, android_bootable_recovery)
# Device tree: device/xiaomi/ruan
#

# Allow building with a minimal manifest
ALLOW_MISSING_DEPENDENCIES := true
BUILD_BROKEN_DUP_RULES := true
BUILD_BROKEN_ELF_PREBUILT_PRODUCT_COPY_FILES := true
BUILD_BROKEN_PLUGIN_VALIDATION := soong-libaosprecovery_defaults soong-libguitwrp_defaults

# Architecture — Pure 64-bit (arm64 only)
TARGET_ARCH := arm64
TARGET_ARCH_VARIANT := armv8-a
TARGET_CPU_ABI := arm64-v8a
TARGET_CPU_VARIANT := kryo
TARGET_2ND_ARCH :=
TARGET_2ND_ARCH_VARIANT :=
TARGET_2ND_CPU_ABI :=
TARGET_2ND_CPU_VARIANT :=
TARGET_USES_64_BIT_BINDER := true

# Bootloader
TARGET_NO_BOOTLOADER := true
TARGET_BOOTLOADER_BOARD_NAME := parrot
TARGET_USES_UEFI := true

# Platform — Qualcomm SM7435 (parrot)
TARGET_BOARD_PLATFORM := parrot
TARGET_BOARD_COMMON_PLATFORM := parrot
TARGET_BOARD_PLATFORM_GPU := qcom-adreno710
QCOM_BOARD_PLATFORMS += sm7435
BOARD_USES_QCOM_HARDWARE := true
TARGET_USES_QCOM_BSP := true

# Kernel source selection
# Clyra-Flip (default): Linux 6.6.192 LTS, GKI 4.0, Android 17
# noble6: Linux 6.6 (kernel_xiaomi_ruan-6.6), with prebuilt Image from device_xiaomi_ruan-kernel-6.6
# toffee: toffee_kernel_xiaomi_ruan alternative kernel variant
# Set KERNEL_SOURCE := clyra (default), noble6, or toffee
KERNEL_SOURCE ?= clyra

ifeq ($(KERNEL_SOURCE),noble6)
# Kernel — noble6 kernel_xiaomi_ruan-6.6 (Linux 6.6)
TARGET_KERNEL_SOURCE := kernel/xiaomi/ruan-6.6
TARGET_KERNEL_VERSION := 6.6
TARGET_KERNEL_CONFIG := ruan_defconfig
TARGET_PREBUILT_KERNEL := device/xiaomi/ruan-kernel/Image
BOARD_PREBUILT_DTBIMAGE_DIR := device/xiaomi/ruan-kernel/dtb
BOARD_PREBUILT_DTBOIMAGE := device/xiaomi/ruan-kernel/dtbo.img
BOARD_VENDOR_KERNEL_MODULES := $(wildcard device/xiaomi/ruan-kernel/modules/vendor_dlkm/*.ko)
BOARD_KERNEL_SEPARATED_DTBO := true
else ifeq ($(KERNEL_SOURCE),toffee)
# Kernel — noble6 toffee_kernel_xiaomi_ruan
TARGET_KERNEL_SOURCE := kernel/xiaomi/ruan-toffee
TARGET_KERNEL_VERSION := 6.6
TARGET_KERNEL_CONFIG := ruan_defconfig
TARGET_PREBUILT_KERNEL := device/xiaomi/ruan-kernel/Image
BOARD_PREBUILT_DTBIMAGE_DIR := device/xiaomi/ruan-kernel/dtb
BOARD_PREBUILT_DTBOIMAGE := device/xiaomi/ruan-kernel/dtbo.img
BOARD_VENDOR_KERNEL_MODULES := $(wildcard device/xiaomi/ruan-kernel/modules/vendor_dlkm/*.ko)
BOARD_KERNEL_SEPARATED_DTBO := true
else
# Kernel — Clyra-Flip (default): https://github.com/isiddharthsarkar/Clyra-Flip
# Linux 6.6.192 LTS, Android 17 / GKI 4.0, Qualcomm SM7435 (parrot)
TARGET_KERNEL_SOURCE := https://github.com/isiddharthsarkar/Clyra-Flip
TARGET_KERNEL_VERSION := 6.6.192
TARGET_KERNEL_CONFIG := \
    gki_defconfig \
    vendor/parrot_GKI.config \
    vendor/ruan_GKI.config \
    vendor/ruan_android17.config \
    vendor/debugfs.config

# Kernel config files are staged in prebuilt/kernel-configs/ and copied
# into the kernel source tree during the build by the GitHub Actions workflow.
# The kernel Image (prebuilt/kernel) is downloaded from Clyra-Flip releases
# and is not stored in git.
TARGET_PREBUILT_KERNEL := prebuilt/kernel
endif

# Kernel config files for Clyra-Flip are staged in prebuilt/kernel-configs/
KERNEL_CONFIG_FILES := $(wildcard prebuilt/kernel-configs/*.config)

BOARD_KERNEL_PAGESIZE := 4096
TARGET_KERNEL_ARCH := arm64
TARGET_KERNEL_HEADER_ARCH := arm64
BOARD_KERNEL_IMAGE_NAME := Image
BOARD_BOOT_HEADER_VERSION := 4
BOARD_MKBOOTIMG_ARGS += --header_version $(BOARD_BOOT_HEADER_VERSION)
BOARD_MKBOOTIMG_ARGS += --pagesize $(BOARD_KERNEL_PAGESIZE)
BOARD_RAMDISK_USE_LZ4 := true
BOARD_USES_GENERIC_KERNEL_IMAGE := true

# Vendor source — noble6 vendor_xiaomi_ruan-6.6 (HyperOS OS3.0.303.0.WFSMIXM)
TARGET_VENDOR_SOURCE := vendor/xiaomi/ruan

# Device tree source — noble6 device_xiaomi_ruan-6.6
TARGET_DEVICE_SOURCE := device/xiaomi/ruan

# A/B with recovery partition
AB_OTA_UPDATER := true
BOARD_EXCLUDE_KERNEL_FROM_RECOVERY_IMAGE := true
AB_OTA_PARTITIONS += \
    boot \
    init_boot \
    recovery \
    vendor_boot \
    dtbo \
    vbmeta \
    vbmeta_system \
    odm \
    product \
    system \
    system_ext \
    vendor \
    vendor_dlkm

# Verified Boot
BOARD_AVB_ENABLE := true

# Partition sizes
BOARD_RECOVERYIMAGE_PARTITION_SIZE := 104857600    # 100 MiB
BOARD_BOOTIMAGE_PARTITION_SIZE     := 201326592    # 192 MiB
BOARD_VENDOR_BOOTIMAGE_PARTITION_SIZE := 100663296 # 96 MiB
BOARD_DTBOIMG_PARTITION_SIZE       := 25165824     # 24 MiB

# Dynamic Partitions (Qualcomm Super Partition)
BOARD_SUPER_PARTITION_SIZE := 9126805504
BOARD_SUPER_PARTITION_GROUPS := qti_dynamic_partitions
BOARD_QTI_DYNAMIC_PARTITIONS_SIZE := 9122611200
BOARD_QTI_DYNAMIC_PARTITIONS_PARTITION_LIST := \
    system \
    system_ext \
    product \
    vendor \
    vendor_dlkm \
    odm \
    mi_ext

BOARD_PARTITION_LIST := $(call to-upper, $(BOARD_QTI_DYNAMIC_PARTITIONS_PARTITION_LIST))
$(foreach p, $(BOARD_PARTITION_LIST), $(eval BOARD_$(p)IMAGE_FILE_SYSTEM_TYPE := erofs))
$(foreach p, $(BOARD_PARTITION_LIST), $(eval TARGET_COPY_OUT_$(p) := $(call to-lower, $(p))))

BOARD_USERDATAIMAGE_FILE_SYSTEM_TYPE := f2fs
BOARD_VENDORIMAGE_FILE_SYSTEM_TYPE := ext4
TARGET_COPY_OUT_VENDOR := vendor
BOARD_USES_VENDOR_DLKMIMAGE := true

# File systems
TARGET_USERIMAGES_USE_EXT4 := true
TARGET_USERIMAGES_USE_F2FS := true
BOARD_HAS_LARGE_FILESYSTEM := true
TARGET_RECOVERY_PIXEL_FORMAT := RGBX_8888

# Crypto — Qualcomm FBE v2 (wrappedkey_v0)
FIXED_DECRYPT := true
AERA_INCLUDE_CRYPTO := $(FIXED_DECRYPT)
AERA_INCLUDE_CRYPTO_FBE := $(FIXED_DECRYPT)
AERA_INCLUDE_FBE_METADATA_DECRYPT := $(FIXED_DECRYPT)
BOARD_USES_QCOM_FBE_DECRYPTION := $(FIXED_DECRYPT)
AERA_USE_FSCRYPT_POLICY := 2
BOARD_USES_METADATA_PARTITION := true

# Platform version must match the installed ROM: KeyMint binds keys to these
# values and takes them once per boot. With AERA's usual 99.87.36/2099-12-31 it
# wants a key upgrade, which it then refuses. Build for an Android 16 ROM with
# RUAN_OS_VERSION=16.
RUAN_OS_VERSION ?= 17
PLATFORM_VERSION := $(RUAN_OS_VERSION)
PLATFORM_VERSION_LAST_STABLE := 99.87.36
PLATFORM_SECURITY_PATCH := 2026-11-01
VENDOR_SECURITY_PATCH := $(PLATFORM_SECURITY_PATCH)
BOOT_SECURITY_PATCH := $(PLATFORM_SECURITY_PATCH)

# Recovery fstab (the copy installed into the ramdisk by device.mk)
TARGET_RECOVERY_FSTAB := $(DEVICE_PATH)/recovery/root/system/etc/recovery.fstab

# Board info
TARGET_BOARD_INFO_FILE := $(DEVICE_PATH)/board-info.txt

# Tools
AERA_INCLUDE_REPACKTOOLS := true
AERA_INCLUDE_RESETPROP := true
AERA_INCLUDE_LIBRESETPROP := true
AERA_INCLUDE_LPDUMP := true
AERA_INCLUDE_LPTOOLS := true
AERA_INCLUDE_FASTBOOTD := true
AERA_INCLUDE_LOGCAT := true

# Debug
TARGET_USES_LOGD := true

# Haptics — the tablet has no vibration motor
FIXED_HAPTICS := false
ifneq ($(FIXED_HAPTICS),true)
   AERA_NO_HAPTICS := true
else
   AERA_SUPPORT_INPUT_AIDL_HAPTICS := true
   AERA_SUPPORT_INPUT_AIDL_HAPTICS_FQNAME := "IVibrator/vibratorfeature"
endif

# === AERA Recovery UI / Display / Device config ===
AERA_THEME := portrait_hdpi
AERA_FRAMERATE := 60
AERA_UI_ADAPTIVE_RESOLUTION := true
# UI orientation. The NT36532 panel is natively 1600x2560 portrait.
# RUAN_LANDSCAPE=true forces the UI to landscape (rotated 90 degrees).
# Only a portrait theme ships, so rotation turns the whole portrait layout -
# it does not reflow it into a landscape design. Touch axes are swapped and
# flipped to match the rotation (values proven in the Orangefox ruan tree).
RUAN_LANDSCAPE ?= true
ifeq ($(RUAN_LANDSCAPE),true)
    TW_ROTATION := 90
    RECOVERY_TOUCHSCREEN_SWAP_XY := true
    RECOVERY_TOUCHSCREEN_FLIP_Y := true
endif
RECOVERY_SDCARD_ON_DATA := true
TARGET_RECOVERY_QCOM_RTC_FIX := true
AERA_EXCLUDE_DEFAULT_USB_INIT := true
AERA_INCLUDE_NTFS_3G := true
AERA_NO_EXFAT_FUSE := false
AERA_USE_TOOLBOX := true
TARGET_USES_MKE2FS := true
AERA_BRIGHTNESS_PATH := "/sys/class/backlight/panel0-backlight/brightness"
AERA_MAX_BRIGHTNESS := 4095
AERA_DEFAULT_BRIGHTNESS := 1200
AERA_EXTRA_LANGUAGES := true
AERA_DEFAULT_LANGUAGE := en
AERA_NO_SCREEN_BLANK := true
AERA_EXCLUDE_APEX := true
AERA_HAS_EDL_MODE := true
AERA_CUSTOM_CPU_TEMP_PATH := "/sys/class/thermal/thermal_zone30/temp"
AERA_BATTERY_SYSFS_WAIT_SECONDS := 6
AERA_DEVICE_VERSION := Redmi_Pad_Pro
AERA_USE_SERIALNO_PROPERTY_FOR_DEVICE_ID := true
AERA_SKIP_ADDITIONAL_FSTAB := true
BOARD_PROPERTY_OVERRIDES_SPLIT_ENABLED := true

# Screen size is set in aera_ruan.mk (AERA_SCREEN_H); the panel is natively
# 1600×2560 portrait and the AERA UI is adaptive.

# Multi-Device assert targets (OrangeFox-inspired device-support idea:
# single recovery image serves both ruan & dizi; unified-script.sh picks
# the active personality at runtime, set-device lets the user override)
TARGET_OTA_ASSERT_DEVICE := ruan,dizi,dizi_global,dizi_in,dizi_cn,ruan_global,ruan_in

# Vendor modules loaded into the recovery ramdisk.
# Union of the AERA core modules and the modules the Orangefox tree loads on
# this hardware: display (msm_drm), GPU, touch/pen (NT36532 + vendor drivers),
# crypto (qseecom for FBE decryption), USB gadget/OTG, charger, Wi-Fi.
# The loader skips names the running kernel does not provide, so one list
# works for both the stock 5.10 and the 6.6 kernel.
AERA_LOAD_VENDOR_MODULES := "msm_drm.ko msm_kgsl.ko rproc_qcom_common.ko qcom_q6v5.ko qcom_q6v5_pas.ko qcom_esoc.ko qcom_sysmon.ko qcom_smd.ko qcom_glink_smem.ko qcom_glink.ko pdr_interface.ko qmi_helpers.ko audio_pkt_dlkm.ko audio_prm_dlkm.ko wsa883x_dlkm.ko nt36532_spi.ko nt36xxx-spi.ko nt36xxx-i2c.ko xiaomi_touch.ko goodix_core.ko focaltech_touch.ko focaltech_fts.ko qseecom-mod.ko qseecom_dlkm.ko dwc3-msm.ko phy-msm-ssusb-qmp.ko phy-msm-snps-hs.ko usb_bam.ko usb_f_gsi.ko usb_f_diag.ko usb_f_cdev.ko usb_f_qdss.ko altmode-glink.ko ucsi_glink.ko pmic_glink.ko fsa4480-i2c.ko qti_battery_charger_main.ko cnss2.ko cnss_prealloc.ko cnss_utils.ko cnss_nl.ko mi_cnss_statistic.ko cnss_plat_ipc_qmi_svc.ko wlan_firmware_service.ko qca_cld3_qca6750.ko"
AERA_LOAD_VENDOR_MODULES_EXCLUDE_GKI := true

# libexpat is needed by the recovery's key handling on this platform.
TARGET_RECOVERY_DEVICE_MODULES += libexpat
RECOVERY_LIBRARY_SOURCE_FILES += $(TARGET_OUT_SHARED_LIBRARIES)/libexpat.so

# System & Vendor properties
TARGET_SYSTEM_PROP += $(DEVICE_PATH)/system.prop
TARGET_VENDOR_PROP += $(DEVICE_PATH)/vendor.prop
