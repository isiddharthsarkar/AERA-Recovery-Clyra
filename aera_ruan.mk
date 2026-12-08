#
# Copyright (C) 2024-2026 The AERA Recovery Project
#
# Clyra (ruan / dizi) AERA product configuration
#

# screen settings
AERA_MAINTAINER := AERA-Recovery Team
AERA_UI_ADAPTIVE_RESOLUTION := true
# Canvas size in the stock theme's 1080-wide units; the UI scales both by 4/3.
# 1485 x 2376 -> 1980 x 3168 UI, which matches the 1600x2560 panel aspect
# exactly (1.6). If width and height do not keep the panel proportion the
# picture is stretched. AERA_SCREEN_W is required for that: without it the
# UI stays 1440 wide (phone canvas, stretched on this tablet).
# Landscape is a runtime rotation that swaps the logical dimensions - the
# same values describe the panel in both orientations.
AERA_SCREEN_W := 1485
AERA_SCREEN_H := 2376
AERA_STATUS_H := 100
AERA_HIDE_NOTCH := 0
AERA_CLOCK_POS := 1
AERA_ALLOW_DISABLE_NAVBAR := 0
AERA_USE_GREEN_LED := 0

# other stuff
AERA_QUICK_BACKUP_LIST := /boot;/data;
AERA_ENABLE_LPTOOLS := 1
AERA_NO_TREBLE_COMPATIBILITY_CHECK := 1
AERA_DYNAMIC_FULL_SIZE := 9126805504

# number of list options before scrollbar creation
AERA_OPTIONS_LIST_NUM := 8

# A/B with recovery partition
AERA_AB_DEVICE_WITH_RECOVERY_PARTITION := 1

# ----- data format stuff -----
AERA_UNBIND_SDCARD_F2FS := 1
AERA_WIPE_METADATA_AFTER_DATAFORMAT := 1
AERA_BIND_MOUNT_SDCARD_ON_FORMAT := 1
AERA_UNMOUNT_SDCARDS_BEFORE_REBOOT := 1
AERA_LOOP_DEVICE_ERRORS_TO_LOG := 1
AERA_USE_LZ4_COMPRESSION := 1
AERA_ENABLE_ALL_PARTITION_TOOLS := 1

ifeq ($(FIXED_DECRYPT),false)
    AERA_SKIP_FBE_DECRYPTION := 1
endif

# Lockscreen disabled by default: on first bring-up the touch driver may not
# be loaded yet, and a lockscreen that cannot be swiped leaves the UI stuck.
# Set to 1 to enable it once touch is verified on hardware.
AERA_USE_LOCKSCREEN_BUTTON := 0
AERA_USE_DMCTL := 1
AERA_FORCE_PREBUILT_KERNEL := 1
AERA_USE_AIDL_BOOT_CONTROL := 1
AERA_DISABLE_ORS_AUTO_REBOOT := 1
AERA_FORCE_DATA_FORMAT_F2FS := 1
AERA_ENABLE_FRP_WIPE := 1
AERA_FORCE_CASEFOLDING := 1
AERA_FLASHLIGHT_ENABLE := 1
AERA_FL_PATH1 := /tmp/flashlight
AERA_BLOCK_OPERATIONS_AFTER_ROM_FLASH := 1
AERA_ENABLE_WLAN := 1

# Only ship root-provider modules for the device's Android kernel version
AERA_ROOT_MODULE_KERNELS := 5.10

AERA_DEFAULT_TIMEZONE := IST-5:30
