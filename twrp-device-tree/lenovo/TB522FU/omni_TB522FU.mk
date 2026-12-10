#
# Copyright (C) 2026 The Android Open Source Project
# Copyright (C) 2026 SebaUbuntu's TWRP device tree generator
#
# SPDX-License-Identifier: Apache-2.0
#

# Inherit from those products. Most specific first.
$(call inherit-product, $(SRC_TARGET_DIR)/product/core_64_bit.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/full_base_telephony.mk)

# Inherit some common Omni stuff.
$(call inherit-product, vendor/omni/config/common.mk)

# Inherit from TB522FU device
$(call inherit-product, device/lenovo/TB522FU/device.mk)

PRODUCT_DEVICE := TB522FU
PRODUCT_NAME := omni_TB522FU
PRODUCT_BRAND := Lenovo
PRODUCT_MODEL := TB522FU
PRODUCT_MANUFACTURER := lenovo

PRODUCT_GMS_CLIENTID_BASE := android-lenovo

PRODUCT_BUILD_PROP_OVERRIDES += \
    PRIVATE_BUILD_DESC="TB522FU-user 15 AQ3A.250604.001 15 release-keys"

BUILD_FINGERPRINT := Lenovo/TB522FU/TB522FU:15/AQ3A.250604.001/12.015.260523C:user/release-keys
