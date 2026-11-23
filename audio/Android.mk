# Copyright (C) 2026 AERA Recovery Project
# SPDX-License-Identifier: Apache-2.0

LOCAL_PATH := $(call my-dir)

include $(CLEAR_VARS)
LOCAL_MODULE := libaera_tinyalsa
LOCAL_MODULE_TAGS := optional
LOCAL_MODULE_CLASS := STATIC_LIBRARIES
LOCAL_SRC_FILES := \
    tinyalsa/src/mixer.c \
    tinyalsa/src/mixer_hw.c \
    tinyalsa/src/pcm.c \
    tinyalsa/src/pcm_hw.c
LOCAL_C_INCLUDES := \
    $(LOCAL_PATH)/tinyalsa/include \
    $(LOCAL_PATH)/tinyalsa/src
LOCAL_EXPORT_C_INCLUDE_DIRS := $(LOCAL_PATH)/tinyalsa/include
LOCAL_CFLAGS := -Werror -Wno-macro-redefined -Wno-unused-parameter
include $(BUILD_STATIC_LIBRARY)

include $(CLEAR_VARS)
LOCAL_MODULE := aera-audio-bridge
LOCAL_MODULE_TAGS := optional
LOCAL_MODULE_CLASS := EXECUTABLES
LOCAL_MODULE_PATH := $(TARGET_RECOVERY_ROOT_OUT)/system/bin
LOCAL_SRC_FILES := aera_audio_bridge.cpp
LOCAL_STATIC_LIBRARIES := libaera_tinyalsa
LOCAL_CPP_STD := c++17
LOCAL_CFLAGS := -Wall -Wextra -Werror -Wno-unused-parameter
include $(BUILD_EXECUTABLE)
