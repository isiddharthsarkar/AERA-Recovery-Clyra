#
# Copyright (C) 2024-2026 The AERA Recovery Project
# Clyra (ruan / dizi) Prebuilt Modules Package Definition
#

LOCAL_PATH := $(call my-dir)

include $(CLEAR_VARS)
LOCAL_MODULE := clyra_modules
LOCAL_MODULE_TAGS := optional
LOCAL_MODULE_CLASS := ETC
LOCAL_MODULE_PATH := $(TARGET_RECOVERY_ROOT_OUT)
LOCAL_HOST_REQUIRED_MODULES := depmod
LOCAL_POST_INSTALL_CMD += \
    mkdir -p $(TARGET_RECOVERY_ROOT_OUT)/vendor; \
    if [ -d $(LOCAL_PATH)/vendor ]; then \
        cp -rf $(LOCAL_PATH)/vendor $(TARGET_RECOVERY_ROOT_OUT)/; \
        rm -f $(TARGET_RECOVERY_ROOT_OUT)/vendor/lib/modules/1.1/camera.ko; \
        [ -f $(TARGET_RECOVERY_ROOT_OUT)/vendor/lib/modules/1.1/modules.load ] && sed -i '/camera\.ko/d' $(TARGET_RECOVERY_ROOT_OUT)/vendor/lib/modules/1.1/modules.load; \
        echo "Running depmod on clyra_modules"; \
        $(DEPMOD) -b $(TARGET_RECOVERY_ROOT_OUT)/vendor 1.1; \
    fi;
include $(BUILD_PHONY_PACKAGE)
