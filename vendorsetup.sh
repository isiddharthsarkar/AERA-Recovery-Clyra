#
# Copyright (C) 2024-2026 The AERA Recovery Project
#
# Clyra (ruan / dizi) Vendorsetup Script
# Target: Xiaomi Redmi Pad Pro 5G & Redmi Pad Pro Wi-Fi
#

FDEVICE="clyra"

aera_get_target_device() {
	local script_path
	script_path="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
	if echo "$script_path" | grep -q "/$FDEVICE$"; then
		AERA_BUILD_DEVICE="$FDEVICE"
	elif echo "$0" | grep -q "$FDEVICE"; then
		AERA_BUILD_DEVICE="$FDEVICE"
	fi
}

if [ -z "$AERA_BUILD_DEVICE" ]; then
	aera_get_target_device
fi

if [ "$1" = "$FDEVICE" ] || [ "$AERA_BUILD_DEVICE" = "$FDEVICE" ] || [ "$1" = "ruan" ] || [ "$1" = "dizi" ]; then
	export LC_ALL="C"
	export AERA_AB_DEVICE=1
	export AERA_VIRTUAL_AB_DEVICE=1
	export AERA_VANILLA_BUILD=1
	export AERA_PRODUCT_PREFIX=AERA
	export AERA_BUILD_STATUS=Official
	export AERA_BUILD_TYPE=Release
	export AERA_RECOVERY_SYSTEM_PARTITION="/dev/block/mapper/system"
	export AERA_RECOVERY_VENDOR_PARTITION="/dev/block/mapper/vendor"

	# AERA Native Toolchain Integration
	export AERA_USE_BASH_SHELL=1
	export AERA_USE_TAR_BINARY=1
	export AERA_USE_SED_BINARY=1
	export AERA_USE_LZ4_BINARY=1
	export AERA_USE_ZSTD_BINARY=1
	export AERA_USE_DATE_BINARY=1
	export AERA_USE_GREP_BINARY=1
	export AERA_USE_BUSYBOX_BINARY=1
	export AERA_USE_XZ_UTILS=1
	export AERA_USE_NANO_EDITOR=1
	export AERA_DELETE_AROMAFM=1
	export AERA_DELETE_MAGISK_ADDON=1
	export AERA_USE_UPDATED_MAGISKBOOT=1
	export AERA_USE_FSCK_EROFS_BINARY=1
	export AERA_USE_PATCHELF_BINARY=1

	export AERA_SETTINGS_ROOT_DIRECTORY=/data/recovery
	export AERA_MISCELLANEOUS_ROOT_DIRECTORY=/sdcard
	export AERA_ALLOW_EARLY_SETTINGS_LOAD=1

	# Unified Multi-Device Assert Target Registration
	export TARGET_DEVICE_ALT="ruan,dizi,dizi_global,dizi_in,dizi_cn,ruan_global,ruan_in,garnet,clyra,2405CRPFDL,2405CRPFDG,2405CRPFDI"
	export AERA_TARGET_DEVICES="$TARGET_DEVICE_ALT"
	export AERA_ENABLE_ROOT_MANAGER=1

	# Versioning
	export AERA_VERSION="1.0-Clyra-Unified"
	unset AERA_VARIANT
	unset AERA_MAINTAINER_PATCH_VERSION
fi
