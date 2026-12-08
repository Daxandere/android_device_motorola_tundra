#
# Copyright (C) 2023 The AwakenOS Project
# SPDX-License-Identifier: Apache-2.0
#

# Inherit from those products. Most specific first.
$(call inherit-product, $(SRC_TARGET_DIR)/product/core_64_bit.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/full_base_telephony.mk)

# Inherit from tundra device
$(call inherit-product, device/motorola/tundra/device.mk)

# Inherit common XPerience configurations
$(call inherit-product, vendor/xperience/config/common.mk)

PRODUCT_NAME := xperience_tundra
PRODUCT_DEVICE := tundra
PRODUCT_MANUFACTURER := motorola
PRODUCT_BRAND := motorola
PRODUCT_MODEL := motorola edge 30 fusion

PRODUCT_GMS_CLIENTID_BASE := android-motorola

PRODUCT_BUILD_PROP_OVERRIDES += \
    BuildDesc="tundra_g-user 14 U1SJS34.2-92-10-9 40971b-55161 release-keys" \
    BuildFingerprint=motorola/tundra_g/tundra:14/U1SJS34.2-92-10-9/40971b-55161:user/release-keys \
    DeviceProduct=tundra_g

XPERIENCE_MAINTAINER := Daxandere
WITH_GMS := true
EXTRA_UDFPS_ANIMATIONS := true

# Avoid Soong partition mismatch with vendor/motorola/tundra prebuilt vendor.qti.hardware.fm@1.0
PRODUCT_SOURCE_ROOT_DIRS += -vendor/xperience/interfaces/qcom/fm/1.0
