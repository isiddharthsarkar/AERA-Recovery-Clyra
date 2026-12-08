#
# Copyright (C) 2023-2026 The Android Open Source Project
# Copyright (C) 2024-2026 The AERA Recovery Project
#
# SPDX-License-Identifier: Apache-2.0
#

PRODUCT_MAKEFILES := \
    $(LOCAL_DIR)/twrp_ruan.mk \
    $(LOCAL_DIR)/twrp_dizi.mk

COMMON_LUNCH_CHOICES := \
    twrp_ruan-eng \
    twrp_ruan-userdebug \
    twrp_dizi-eng \
    twrp_dizi-userdebug
