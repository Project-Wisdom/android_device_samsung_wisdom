DEVICE_PACKAGE_OVERLAYS += $(LOCAL_PATH)/overlay

# Enable Exynos7885 fimc-is2 camera HAL/service for 5.10 bring-up.
TARGET_ENABLE_CAMERA_BRINGUP ?= true

LINEAGE_SKIP_CUSTOM_LOCALES := true

PRODUCT_SHIPPING_API_LEVEL := 28
PRODUCT_USE_DYNAMIC_PARTITIONS := false

# Keep uncompressed APEX packages for the legacy data-label path.
PRODUCT_COMPRESSED_APEX := false

# Release diagnostics. Keep larger log buffers for field debugging, but do not
# force insecure or always-on ADB in normal Android. Lineage common properties
# keep ADB authentication enabled for non-eng builds, and users can opt in from
# Developer options when they need host debugging.
PRODUCT_SYSTEM_DEFAULT_PROPERTIES += \
    persist.logd.size=8M \
    ro.logd.size=8M \
    persist.bluetooth.enablenewavrcp=false \
    ro.fastbootd.available=true \
    ro.product_ship=true

PRODUCT_VENDOR_PROPERTIES += \
    ro.recovery.usb.vid=04E8 \
    ro.recovery.usb.adb.pid=685D \
    ro.recovery.usb.fastboot.pid=685D

$(call inherit-product, device/samsung/wisdom/platform.mk)

$(call inherit-product, vendor/samsung/wisdom/wisdom-vendor.mk)

# Samsung RIL looks up CSC data under /product/omc. Keep the existing
# package list for the encoded CSC files. The vendor OMC module definitions
# are currently outside the Android.mk include graph.
include vendor/samsung/wisdom/omc-packages.mk

PRODUCT_PRODUCT_PROPERTIES += \
    ro.omc.build.version=P205OLM6CWA2 \
    ro.omc.build.id=61127026 \
    ro.omc.changetype=NONE \
    ro.simbased.changetype=NONE \
    ro.omc.disabler=FALSE

# The Wisdom camera provider uses Samsung's prebuilt camera.device/provider
# legacy implementations. Do not install AOSP stubs with the same stems.
PRODUCT_PACKAGES := $(filter-out \
    android.hardware.camera.provider@2.4-legacy \
    android.hardware.camera.provider@2.5-legacy \
    camera.device@1.0-impl \
    camera.device@3.2-impl \
    camera.device@3.3-impl \
    camera.device@3.4-impl \
    camera.device@3.5-impl, \
    $(PRODUCT_PACKAGES))

ifneq ($(TARGET_ENABLE_CAMERA_BRINGUP),true)
PRODUCT_PACKAGES += z-wisdom-camera-disabled.rc
endif

# Bootable bring-up: use the generated Samsung radio HIDL interface libraries
# that Lineage-side RIL helpers link against, and avoid installing proprietary
# prebuilts with the same vendor/lib stems.
PRODUCT_PACKAGES := $(filter-out \
    vendor.samsung.hardware.radio@2.0-vendorblob \
    vendor.samsung.hardware.radio@2.1-vendorblob, \
    $(PRODUCT_PACKAGES))

# Prefer the maintained samsung_slsi-linaro media/gralloc stack over legacy
# proprietary OMX/gralloc blobs with the same module names.
PRODUCT_PACKAGES := $(filter-out \
    gralloc.exynos7904 \
    libExynosOMX_Core \
    libExynosOMX_Resourcemanager \
    libOMX.Exynos.AVC.Decoder \
    libOMX.Exynos.AVC.Encoder \
    libOMX.Exynos.HEVC.Decoder \
    libOMX.Exynos.HEVC.Encoder \
    libOMX.Exynos.MPEG4.Decoder \
    libOMX.Exynos.MPEG4.Encoder \
    libOMX.Exynos.VP8.Decoder \
    libOMX.Exynos.VP8.Encoder \
    libOMX.Exynos.VP9.Decoder \
    libOMX.Exynos.WMV.Decoder, \
    $(PRODUCT_PACKAGES))

PRODUCT_PACKAGES += \
    gralloc.universal7904 \
    libExynosOMX_Core \
    libExynosOMX_Resourcemanager \
    libOMX.Exynos.AVC.Decoder \
    libOMX.Exynos.AVC.Encoder \
    libOMX.Exynos.HEVC.Decoder \
    libOMX.Exynos.HEVC.Encoder \
    libOMX.Exynos.MPEG4.Decoder \
    libOMX.Exynos.MPEG4.Encoder \
    libOMX.Exynos.VP8.Decoder \
    libOMX.Exynos.VP8.Encoder \
    libOMX.Exynos.VP9.Decoder \
    libOMX.Exynos.WMV.Decoder

PRODUCT_VENDOR_PROPERTIES += \
    ro.vendor.multisim.simslotcount=1 \
    ro.vendor.radio.voice_capable=1 \
    ro.vendor.telephony.force_legacy_voice_capability=1

# The Wisdom RIL init actions use the Lineage Samsung property loader.
PRODUCT_PACKAGES += secril_config_svc

# Keymaster
PRODUCT_PACKAGES += \
    android.hardware.keymaster@3.0-service \
    android.hardware.keymaster@3.0-impl \
    libkeymaster3device

# Rootdir
PRODUCT_PACKAGES += \
	fstab.exynos7904 \
	init.target.rc \
	init.baseband.rc

# Navigation bar mode overlays. The 2-button overlay is inherited from the
# Lineage tablet config and is harmless to keep for now.
PRODUCT_PACKAGES += \
    Dialer \
    NavigationBarMode3ButtonOverlay \
    NavigationBarModeGesturalOverlay \
    TransparentNavigationBarOverlay \
    PhhImsFrameworkOverlay \
    framework_compatibility_matrix.wisdom_kernel_2.xml \
    framework_compatibility_matrix.wisdom_fcm_5.xml
