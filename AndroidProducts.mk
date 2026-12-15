# SPDX-License-Identifier: Apache-2.0

PRODUCT_MAKEFILES := \
    $(LOCAL_DIR)/aosp_rpi4_fliperama.mk

COMMON_LUNCH_CHOICES := \
    aosp_rpi4_fliperama-ap2a-userdebug

PRODUCT_MAKEFILES += $(LOCAL_DIR)/aosp_emu_fliperama.mk
COMMON_LUNCH_CHOICES += aosp_emu_fliperama-ap2a-userdebug
