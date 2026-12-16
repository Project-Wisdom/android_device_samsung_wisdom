# Copyright (C) 2018 The LineageOS Project
# SPDX-License-Identifier: Apache-2.0

# Inherit from those products. Most specific first.
$(call inherit-product, $(SRC_TARGET_DIR)/product/core_64_bit.mk)

# The SM-P205 product partition is only 416 MiB. Avoid full_base_telephony.mk
# because it pulls large generic /product apps that do not fit the real device
# layout. Keep the system/vendor pieces required for telephony bring-up and a
# small product base; Wisdom installs the large WebView provider from /system.
$(call inherit-product, $(SRC_TARGET_DIR)/product/handheld_system.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/handheld_system_ext.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/handheld_vendor.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/telephony_system.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/telephony_system_ext.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/telephony_vendor.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/media_product.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/non_ab_device.mk)

# Inherit device configuration
$(call inherit-product, device/samsung/wisdom/device.mk)

# CAM-01: Exynos 7904 prebuilt 4.4 camera blobs (fimc_is_lib/rta.bin) clobber
# x18, requiring CONFIG_SHADOW_CALL_STACK=n in wisdom_defconfig. SM-P205 ships
# at API level 28 (PRODUCT_SHIPPING_API_LEVEL := 28), so disabling kernel VINTF
# enforcement is compliant per build/make/core/product_config.mk while keeping
# full HAL/SEPolicy/APEX checkvintf validation.
PRODUCT_OTA_ENFORCE_VINTF_KERNEL_REQUIREMENTS := false

# Keep the media frontends installed. Canvas handles screenshot editing while
# FossifyGallery provides the gallery browser; Aperture is the camera frontend.
PRODUCT_PACKAGES += \
    Aperture \
    Canvas \
    PhotoTable \
    Profiles \
    SPenSettings \
    WisdomDesktopModeOverlay \
    WisdomRemovePackages

# Restore the standard Android language set; this target does not inherit
# full_base.mk because the product partition is small.
$(call inherit-product, $(SRC_TARGET_DIR)/product/languages_full.mk)

# Wisdom's initial DerpFest flavor is a trimmed vanilla tablet profile. These
# selectors must be set before common_mini_tablet imports DerpFest config.
WITH_GMS := false
WITH_GMS_COMMS_SUITE := false
TARGET_SUPPORTS_BLUR := false
TARGET_INCLUDE_ACCORD := false
TARGET_INCLUDE_FOSSIFY_GALLERY := true
TARGET_INCLUDE_CUSTOM_FONTS := false
TARGET_INCLUDE_CUSTOM_OVERLAYS := false
TARGET_FAKE_ENCRYPTION := false
TARGET_FACE_UNLOCK_SUPPORTED := true
TARGET_SUPPORTS_QUICK_TAP := false
TARGET_EXCLUDE_BACKUPTOOL := true
TARGET_INCLUDE_UPDATER := false
TARGET_INCLUDE_QUICK_ACCESS_WALLET := false
TARGET_INCLUDE_ACCESSCARD := false
TARGET_INCLUDE_ANGLE := false
TARGET_INCLUDE_AXTHEMESTORE := false
TARGET_INCLUDE_BATTERY_STATS_VIEWER := false
TARGET_INCLUDE_DERPWALLS := false
TARGET_INCLUDE_GAMESPACE := false
TARGET_INCLUDE_LMOFREEFORM := false
TARGET_INCLUDE_LMO_SYSTEMUI_CLOCK := false
TARGET_INCLUDE_MINIATURE := false
TARGET_INCLUDE_OMNISTYLE := false
TARGET_INCLUDE_PROSPECT := false
TARGET_INCLUDE_DERPFEST_CLOCKS := false
DERP_BOOTANIMATION := none

# Linux 5.10 on Exynos 7904 enables CONFIG_USERFAULTFD=y (with UFFD_USER_MODE_ONLY)
# and native MREMAP_DONTUNMAP / mmap trylock. Explicitly enable ART Concurrent
# Mark-Compact (UFFD) GC so dexpreopt compiles OAT artifacts with -Xgc:CMC.
PRODUCT_ENABLE_UFFD_GC := true

## Inherit DerpFest's common mini-tablet base without the full optional app suite.
$(call inherit-product, vendor/lineage/config/common_mini_tablet.mk)

# Keep Settings search available while staying on the mini package set.
PRODUCT_PACKAGES += \
    SettingsIntelligence

# Keep the Wisdom camera implementations after Lineage common inheritance.
PRODUCT_PACKAGES := $(filter-out \
    android.hardware.camera.provider@2.4-legacy \
    android.hardware.camera.provider@2.5-legacy \
    camera.device@1.0-impl \
    camera.device@3.2-impl \
    camera.device@3.3-impl \
    camera.device@3.4-impl \
    camera.device@3.5-impl, \
    $(PRODUCT_PACKAGES))

# AOSP's default media_product.mk places the 255 MiB WebView provider on
# /product. Wisdom has ample /system headroom, so use the equivalent system
# module while keeping the generic product module unchanged for other devices.
PRODUCT_PACKAGES := $(filter-out webview,$(PRODUCT_PACKAGES))
PRODUCT_PACKAGES += webview_system

# DerpFest's breakfast helper resolves a device codename to lineage_<device>.
# Keep this product prefix for DerpFest build integration; wisdom is the
# canonical device codename.
PRODUCT_DEVICE := wisdom
PRODUCT_NAME := lineage_wisdom
PRODUCT_MODEL := SM-P205
PRODUCT_BRAND := samsung
PRODUCT_MANUFACTURER := samsung

TARGET_DISABLE_EPPE := true
PRODUCT_CHARACTERISTICS := tablet
