#!/usr/bin/env bash
#
# Copyright (C) 2024-2026 The AERA Recovery Project
# Ruan/Dizi vendorsetup script
# Based on the working noble6 device_xiaomi_ruan-AERA tree.
#

FDEVICES="ruan dizi"

aera_get_target_device() {
    local haystack="$* ${BASH_ARGV[*]:-} $BASH_SOURCE"
    # lunch twrp_dizi-eng wins even inside device/xiaomi/ruan
    case "$haystack" in
        *dizi*) AERA_BUILD_DEVICE="dizi" ;;
        *ruan*) AERA_BUILD_DEVICE="ruan" ;;
    esac
}

if [ -z "$AERA_BUILD_DEVICE" ]; then
    aera_get_target_device
fi

if [ -n "$AERA_BUILD_DEVICE" ]; then
    echo "Detected build device: $AERA_BUILD_DEVICE"
    export LC_ALL="C"
    export ALLOW_MISSING_DEPENDENCIES=true
    export AERA_BUILD_STATUS=Unofficial
    # Stable builds turn on advanced security, which stops adbd during startup.
    export AERA_BUILD_TYPE=Beta
    export AERA_SETTINGS_ROOT_DIRECTORY=/data/recovery
    export AERA_MISCELLANEOUS_ROOT_DIRECTORY=/sdcard

    # Multi-device assert target registration (ruan & dizi)
    export TARGET_DEVICE_ALT="ruan,dizi,dizi_global,dizi_in,dizi_cn,ruan_global,ruan_in"
    export AERA_TARGET_DEVICES="$TARGET_DEVICE_ALT"

    export AERA_VERSION="1.0.1-Ruan-Dizi-Unified"
else
    echo "I: vendorsetup.sh skipped; device mismatch or environment issue."
fi
