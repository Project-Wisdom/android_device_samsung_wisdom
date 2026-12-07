#
# Copyright (C) 2026 The LineageOS Project
#
# SPDX-License-Identifier: Apache-2.0
#

DEVICE_PATH := device/samsung/wisdom

# Enable Exynos7885 fimc-is2 camera HAL/provider for 5.10 bring-up.
TARGET_ENABLE_CAMERA_BRINGUP ?= true

TARGET_OTA_ASSERT_DEVICE := p205,wisdom,wisdomx

# SM-P205 uses a non-A/B partition layout. Keep OTA packaging on the
# non-A/B updater path so target-files does not require META/ab_partitions.txt.
AB_OTA_UPDATER := false
TARGET_RELEASETOOLS_EXTENSIONS := $(DEVICE_PATH)

BOARD_ROOT_EXTRA_SYMLINKS := \
    /mnt/vendor/efs:/efs \
    /mnt/vendor/efs:/factory

# Recovery
BOARD_INCLUDE_RECOVERY_DTBO := true
BOARD_USES_FULL_RECOVERY_IMAGE := true
TARGET_RECOVERY_FSTAB := $(DEVICE_PATH)/rootdir/etc/fstab.recovery
TARGET_RECOVERY_PIXEL_FORMAT := ABGR_8888
# XZ keeps the Android 17 recovery ramdisk and kernel within 38 MiB.
BOARD_RAMDISK_USE_XZ := true

# Bootloader Control Block (BCB) offset in /misc for Samsung Exynos
BOARD_RECOVERY_BLDRMSG_OFFSET := 2048
TARGET_RECOVERY_BLDRMSG_OFFSET := 2048
$(call soong_config_set,lineage_recovery,bootloader_message_offset,2048)

BOARD_RECOVERY_IMAGE_PREPARE += \
    grep -q '^ro.adb.secure.recovery=' $(TARGET_RECOVERY_ROOT_OUT)/prop.default || echo 'ro.adb.secure.recovery=0' >> $(TARGET_RECOVERY_ROOT_OUT)/prop.default; \
    grep -q '^service.adb.root=' $(TARGET_RECOVERY_ROOT_OUT)/prop.default || echo 'service.adb.root=1' >> $(TARGET_RECOVERY_ROOT_OUT)/prop.default; \
    cp -f $(TARGET_RECOVERY_ROOT_OUT)/system/etc/recovery.fstab $(TARGET_RECOVERY_ROOT_OUT)/system/etc/recovery.fstab.exynos7904; \
    cp -f $(TARGET_RECOVERY_ROOT_OUT)/system/etc/recovery.fstab $(TARGET_RECOVERY_ROOT_OUT)/system/etc/fstab.exynos7904; \
    cp -f $(TARGET_RECOVERY_ROOT_OUT)/system/etc/recovery.fstab $(TARGET_RECOVERY_ROOT_OUT)/system/etc/fstab; \
    rm -f $(TARGET_RECOVERY_ROOT_OUT)/system/bin/nano $(TARGET_RECOVERY_ROOT_OUT)/system/lib64/libncurses_recovery.so; \
    rm -rf $(TARGET_RECOVERY_ROOT_OUT)/system/etc/nano $(TARGET_RECOVERY_ROOT_OUT)/system/etc/terminfo/x;

# The isolated hardware-check image opts into a storage-isolated Recovery loop.
ifeq ($(WISDOM_RECOVERY_DIAGNOSTIC),true)
BOARD_RECOVERY_IMAGE_PREPARE += \
    grep -q '^ro.wisdom.recovery.diagnostic=' $(TARGET_RECOVERY_ROOT_OUT)/prop.default || echo 'ro.wisdom.recovery.diagnostic=1' >> $(TARGET_RECOVERY_ROOT_OUT)/prop.default;
else
BOARD_RECOVERY_IMAGE_PREPARE += \
    sed -i '/^ro.wisdom.recovery.diagnostic=/d' $(TARGET_RECOVERY_ROOT_OUT)/prop.default;
endif

# Sepolicy
BOARD_SEPOLICY_TEE_FLAVOR := mobicore

# SPL
VENDOR_SECURITY_PATCH := 2023-02-01

BOARD_VENDOR := samsung

# Platform
TARGET_BOARD_PLATFORM := universal7904
TARGET_SOC := exynos7904
TARGET_BOOTLOADER_BOARD_NAME := universal7904
TARGET_NO_BOOTLOADER := true
TARGET_NO_RADIOIMAGE := true

# Adapt the LineageOS samsung_slsi-linaro media/graphics stack for Exynos7904.
# The shape follows the maintained Exynos9610/9611 configuration, with the
# kernel and codec capabilities adjusted to the SM-P205 stock 4.4 baseline.

TARGET_LINUX_KERNEL_VERSION := 5.10
# samsung_slsi-linaro has no dedicated exynos7904 graphics platform. Exynos7904
# belongs to the 7885 family, and the maintained HWC/gralloc headers are under
# the exynos7885 profile.
TARGET_SOC_BASE := exynos7885

BOARD_USES_EXYNOS_GRALLOC_VERSION := 3
BOARD_USES_ALIGN_RESTRICTION := true
BOARD_USES_GRALLOC_ION_SYNC := true
BOARD_EXYNOS_S10B_FORMAT_ALIGN := 64
BOARD_USES_EXYNOS_DATASPACE_FEATURE := true

# Samsung OpenMAX Video
BOARD_USE_DMA_BUF := true
BOARD_USE_NON_CACHED_GRAPHICBUFFER := true
BOARD_USE_GSC_RGB_ENCODER := true
BOARD_USE_CSC_HW := false
BOARD_USE_S3D_SUPPORT := false
BOARD_USE_DEINTERLACING_SUPPORT := true
BOARD_USE_HEVCENC_SUPPORT := true
BOARD_USE_HEVC_HWIP := false
BOARD_USE_VP9DEC_SUPPORT := true
BOARD_USE_VP9ENC_SUPPORT := false
BOARD_USE_WFDENC_SUPPORT := false
BOARD_USE_CUSTOM_COMPONENT_SUPPORT := true
BOARD_USE_VIDEO_EXT_FOR_WFD_HDCP := true
BOARD_USE_SINGLE_PLANE_IN_DRM := true
BOARD_USE_WA_ION_BUF_REF := true

# HWComposer config is consumed by the linaro common file. Wisdom still ships
# the known-working exynos7904 composer service, so no linaro HWC package is
# selected from product makefiles yet.
BOARD_USES_EXYNOS_AFBC_FEATURE := true

# SCALER
BOARD_DEFAULT_CSC_HW_SCALER := 4
BOARD_USES_SCALER_M2M1SHOT := true
BOARD_HAS_SCALER_ALIGN_RESTRICTION := true

# Acryl
BOARD_LIBACRYL_DEFAULT_COMPOSITOR := fimg2d_9610
BOARD_LIBACRYL_DEFAULT_SCALER := mscl_9810
BOARD_LIBACRYL_DEFAULT_BLTER := fimg2d_9810_blter

include hardware/samsung_slsi-linaro/config/BoardConfigCommon.mk

# Architecture
TARGET_ARCH := arm64
TARGET_ARCH_VARIANT := armv8-a
TARGET_CPU_ABI := arm64-v8a
TARGET_CPU_ABI2 :=
TARGET_CPU_VARIANT := generic
TARGET_CPU_VARIANT_RUNTIME := cortex-a53

TARGET_2ND_ARCH := arm
TARGET_2ND_ARCH_VARIANT := armv8-a
TARGET_2ND_CPU_ABI := armeabi-v7a
TARGET_2ND_CPU_ABI2 := armeabi
TARGET_2ND_CPU_VARIANT := generic
TARGET_2ND_CPU_VARIANT_RUNTIME := cortex-a53

# Bluetooth
BOARD_HAVE_BLUETOOTH_SLSI := true

# Display
TARGET_SCREEN_DENSITY := 320

# SM-P205 uses Samsung's gralloc3 stack with a HIDL mapper 2.1 passthrough
# implementation. Android 17 otherwise expects mapper 4.x and aborts before
# it can use this device's legacy mapper.
$(call soong_config_set_bool,libui,legacy_gralloc,true)

# Filesystem
TARGET_USERIMAGES_USE_EXT4 := true
TARGET_USERIMAGES_USE_F2FS := false
BOARD_CACHEIMAGE_FILE_SYSTEM_TYPE := ext4

# Include
TARGET_SPECIFIC_HEADER_PATH := $(DEVICE_PATH)/include

# Kernel
BOARD_KERNEL_IMAGE_NAME := Image
BOARD_KERNEL_BASE := 0x10000000
BOARD_KERNEL_PAGESIZE := 2048
TARGET_KERNEL_SOURCE := kernel/samsung/wisdom
# This 5.10 Kbuild derives Clang's target from CROSS_COMPILE; the Lineage
# CLANG_TRIPLE argument alone is not consumed by this kernel's Makefile.
KERNEL_CROSS_COMPILE := CROSS_COMPILE=aarch64-linux-gnu-
TARGET_KERNEL_ADDITIONAL_FLAGS += LD=ld.lld AR=llvm-ar NM=llvm-nm OBJCOPY=llvm-objcopy OBJDUMP=llvm-objdump STRIP=llvm-strip
KERNEL_SUPPORTS_LLVM_TOOLS := true
TARGET_KERNEL_OPTIONAL_LD := true
TARGET_KERNEL_CONFIG := wisdom_defconfig
BOARD_CUSTOM_BOOTIMG := true
BOARD_CUSTOM_BOOTIMG_MK := $(DEVICE_PATH)/mkbootimg.mk
BOARD_BOOT_HEADER_VERSION := 1
BOARD_KERNEL_CMDLINE := androidboot.hardware=exynos7904 firmware_class.path=/vendor/firmware

# DTBO
# Android installs this source-built table to the standalone DTBO partition.
WISDOM_NORMAL_DTBO_IMAGE := $(PRODUCT_OUT)/obj/DTBO_OBJ/wisdom-normal.dtbo.img
BOARD_PREBUILT_DTBOIMAGE := $(WISDOM_NORMAL_DTBO_IMAGE)

# This peripheral-mode overlay enables display, touch, and S Pen in recovery only.
WISDOM_RECOVERY_DTBO_IMAGE := $(PRODUCT_OUT)/obj/DTBO_OBJ/wisdom-recovery.dtbo.img
BOARD_PREBUILT_RECOVERY_DTBOIMAGE := $(WISDOM_RECOVERY_DTBO_IMAGE)

# DTB
# Pack the source-built dt.img into target_files (RADIO/ -> IMAGES/) so
# releasetools.py can include and flash it to the standalone DTB partition.
BOARD_PACK_RADIOIMAGES += dt.img

# HIDL
DEVICE_MANIFEST_FILE := $(DEVICE_PATH)/manifest.xml
DEVICE_MATRIX_FILE := $(DEVICE_PATH)/compatibility_matrix.xml

# Lineage Health
$(call soong_config_set,lineage_health,charging_control_charging_path,/sys/class/power_supply/battery/batt_slate_mode)
$(call soong_config_set,lineage_health,charging_control_charging_enabled,0)
$(call soong_config_set,lineage_health,charging_control_charging_disabled,1)
$(call soong_config_set,lineage_health,charging_control_supports_bypass,false)

# Metadata
BOARD_USES_METADATA_PARTITION := true

# Properties
BOARD_PROPERTY_OVERRIDES_SPLIT_ENABLED := true
TARGET_PRODUCT_PROP += $(DEVICE_PATH)/product.prop
TARGET_VENDOR_PROP += $(DEVICE_PATH)/vendor.prop

# Recovery
BOARD_HAS_DOWNLOAD_MODE := true

# RIL
ENABLE_VENDOR_RIL_SERVICE := true

# Sepolicy
include device/lineage/sepolicy/exynos/sepolicy.mk
include device/samsung_slsi/sepolicy/sepolicy.mk
SYSTEM_EXT_PRIVATE_SEPOLICY_DIRS += $(DEVICE_PATH)/sepolicy/private
BOARD_VENDOR_SEPOLICY_DIRS += $(DEVICE_PATH)/sepolicy/vendor

# Vendor
TARGET_COPY_OUT_VENDOR := vendor

# Vibrator
$(call soong_config_set,samsungVibratorVars,duration_amplitude,true)

# VNDK
BOARD_VNDK_VERSION := current

# Wifi
BOARD_WLAN_DEVICE                := slsi
WPA_SUPPLICANT_VERSION           := VER_0_8_X
BOARD_WPA_SUPPLICANT_DRIVER      := NL80211
BOARD_WPA_SUPPLICANT_PRIVATE_LIB := lib_driver_cmd_$(BOARD_WLAN_DEVICE)
BOARD_HOSTAPD_DRIVER             := NL80211
BOARD_HOSTAPD_PRIVATE_LIB        := lib_driver_cmd_$(BOARD_WLAN_DEVICE)
# The Android 13 1.6 Wi-Fi service crashes in the SLSI legacy link-layer
# stats path on SM-P205. Use Lineage's legacy service until the driver/HAL
# statistics ABI is audited against the selected stock firmware baseline.
WIFI_HIDL_FEATURE_DUAL_INTERFACE :=
WIFI_HIDL_UNIFIED_SUPPLICANT_SERVICE_RC_ENTRY := true

# VINTF Compatibility Matrix Override
DEVICE_FRAMEWORK_COMPATIBILITY_MATRIX_FILE := \
    hardware/samsung/vintf/samsung_framework_compatibility_matrix.xml \
    device/samsung/wisdom/framework_compatibility_matrix.xml

# The SM-P205 bootloader expects the v1 second-stage address even when the
# second stage is empty. mkbootimg.mk writes it after generating the image.
WISDOM_BOOTIMAGE_EMPTY_SECOND_ADDR := 0x10f00000
BOARD_MKBOOTIMG_ARGS := --kernel_offset 0x00008000 --ramdisk_offset 0x01000000 --second_offset 0x00f00000 --tags_offset 0x00000100 --header_version 1 --board SRPSA16A009RU --os_version 12.0.0 --os_patch_level 2099-12
BOARD_RECOVERY_MKBOOTIMG_ARGS := $(BOARD_MKBOOTIMG_ARGS)

# SM-P205 partition layout
BOARD_BOOTIMAGE_PARTITION_SIZE := 33554432
BOARD_VENDORIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_FLASH_BLOCK_SIZE := 131072
TARGET_COPY_OUT_PRODUCT := product
BOARD_SYSTEMIMAGE_PARTITION_SIZE := 4227858432
BOARD_VENDORIMAGE_PARTITION_SIZE := 570425344
BOARD_PRODUCTIMAGE_PARTITION_SIZE := 436207616
# This product image contains a few hundred files; the ext4 default creates
# one inode per 4 KiB block and wastes about 25 MiB on the inode table. Keep
# generous inode headroom for later IMS overlays without shrinking the app set.
BOARD_PRODUCTIMAGE_EXTFS_INODE_COUNT := 8192
BOARD_CACHEIMAGE_PARTITION_SIZE := 367001600
BOARD_USERDATAIMAGE_PARTITION_SIZE := 25354567680
BOARD_DTBIMG_PARTITION_SIZE := 8388608
BOARD_DTBOIMG_PARTITION_SIZE := 8388608
BOARD_PRODUCTIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_RECOVERYIMAGE_PARTITION_SIZE := 39845888

# This legacy layout uses a standalone disabled vbmeta image.
BOARD_AVB_ENABLE := false
BOARD_BUILD_DISABLED_VBMETAIMAGE := true

# VINTF
DEVICE_MANIFEST_FILE += \
    $(DEVICE_PATH)/configs/android.hardware.keymaster@3.0-service.xml \
    $(DEVICE_PATH)/configs/radio_manifest.xml

ifeq ($(TARGET_ENABLE_CAMERA_BRINGUP),true)
DEVICE_MANIFEST_FILE += \
    $(DEVICE_PATH)/configs/camera-provider.xml
endif
