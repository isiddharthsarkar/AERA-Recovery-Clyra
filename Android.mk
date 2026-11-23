#
# Copyright (C) 2024-2026 The AERA Recovery Project
#

LOCAL_PATH := $(call my-dir)

ifneq ($(filter clyra ruan dizi,$(TARGET_DEVICE)),)
include $(call all-subdir-makefiles,$(LOCAL_PATH))
endif
