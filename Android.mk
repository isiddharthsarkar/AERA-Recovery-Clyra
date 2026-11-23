#
# Copyright (C) 2024-2026 The AERA Recovery Project
#

LOCAL_PATH := $(call my-dir)

ifeq ($(TARGET_DEVICE),clyra)
include $(call all-subdir-makefiles,$(LOCAL_PATH))
endif
