# Copyright (C) 2026 The LineageOS Project
# SPDX-License-Identifier: Apache-2.0

# Build Samsung-compatible v1 boot and recovery images for SM-P205.

# The custom recovery rule below replaces core's `recoveryimage-deps` edge.
# Keep the generated recovery DTBO table as an explicit prerequisite.
RECOVERYIMAGE_EXTRA_DEPS += $(BOARD_PREBUILT_RECOVERY_DTBOIMAGE)

WISDOM_RECOVERY_DTBO_SRC := $(DEVICE_PATH)/dtbo/wisdom-recovery.dtso
WISDOM_RECOVERY_DTBO_PAYLOAD := $(PRODUCT_OUT)/obj/DTBO_OBJ/wisdom-recovery.dtbo
WISDOM_NORMAL_DTBO_SRC := $(DEVICE_PATH)/dtbo/wisdom-normal.dtso
WISDOM_NORMAL_DTBO_PAYLOAD := $(PRODUCT_OUT)/obj/DTBO_OBJ/wisdom-normal.dtbo
WISDOM_DTBO_COMMON := $(DEVICE_PATH)/dtbo/wisdom-boot-common.dtsi
WISDOM_DTBO_DISPLAY := $(DEVICE_PATH)/dtbo/wisdom-display.dtsi
WISDOM_DTBO_INPUT := $(DEVICE_PATH)/dtbo/wisdom-input.dtsi
WISDOM_DTBO_THERMAL := $(DEVICE_PATH)/dtbo/wisdom-thermal.dtsi
WISDOM_DTBO_CPUFREQ := $(DEVICE_PATH)/dtbo/wisdom-cpufreq.dtsi
WISDOM_DTBO_POWER := $(DEVICE_PATH)/dtbo/wisdom-power.dtsi
WISDOM_DTBO_SDCARD := $(DEVICE_PATH)/dtbo/wisdom-sdcard.dtsi
WISDOM_DTBO_MODEM := $(DEVICE_PATH)/dtbo/wisdom-modem.dtsi
WISDOM_DTBO_AUDIO := $(DEVICE_PATH)/dtbo/wisdom-audio.dtsi
WISDOM_DTBO_SENSORS := $(DEVICE_PATH)/dtbo/wisdom-sensors.dtsi
WISDOM_DTBO_GNSS := $(DEVICE_PATH)/dtbo/wisdom-gnss.dtsi
WISDOM_DTBO_CAMERA := $(DEVICE_PATH)/dtbo/wisdom-camera.dtsi
WISDOM_DTBO_MOTOR := $(DEVICE_PATH)/dtbo/wisdom-motor.dtsi
WISDOM_DTBO_DTC := $(TOP)/prebuilts/kernel-build-tools/linux-x86/bin/dtc
WISDOM_MKDTIMG := $(TOP)/prebuilts/kernel-build-tools/linux-x86/bin/mkdtimg

$(WISDOM_RECOVERY_DTBO_PAYLOAD): $(WISDOM_RECOVERY_DTBO_SRC) $(WISDOM_DTBO_COMMON) $(WISDOM_DTBO_DISPLAY) $(WISDOM_DTBO_INPUT) $(WISDOM_DTBO_THERMAL) $(WISDOM_DTBO_CPUFREQ) $(WISDOM_DTBO_DTC)
	@mkdir -p $(dir $@)
	$(hide) $(WISDOM_DTBO_DTC) -@ -Wno-chosen_node_is_root -I dts -O dtb -o $@ $<

$(WISDOM_NORMAL_DTBO_PAYLOAD): $(WISDOM_NORMAL_DTBO_SRC) $(WISDOM_DTBO_COMMON) $(WISDOM_DTBO_DISPLAY) $(WISDOM_DTBO_INPUT) $(WISDOM_DTBO_THERMAL) $(WISDOM_DTBO_CPUFREQ) $(WISDOM_DTBO_POWER) $(WISDOM_DTBO_SDCARD) $(WISDOM_DTBO_MODEM) $(WISDOM_DTBO_AUDIO) $(WISDOM_DTBO_SENSORS) $(WISDOM_DTBO_GNSS) $(WISDOM_DTBO_CAMERA) $(WISDOM_DTBO_MOTOR) $(WISDOM_DTBO_DTC)
	@mkdir -p $(dir $@)
	$(hide) $(WISDOM_DTBO_DTC) -@ -Wno-chosen_node_is_root -I dts -O dtb -o $@ $<

$(WISDOM_RECOVERY_DTBO_IMAGE): $(WISDOM_RECOVERY_DTBO_PAYLOAD) $(WISDOM_MKDTIMG)
$(WISDOM_NORMAL_DTBO_IMAGE): $(WISDOM_NORMAL_DTBO_PAYLOAD) $(WISDOM_MKDTIMG)
$(WISDOM_RECOVERY_DTBO_IMAGE) $(WISDOM_NORMAL_DTBO_IMAGE):
	$(hide) $(WISDOM_MKDTIMG) create $@ --page_size=2048 --id=0 --rev=0 --custom0=3 --custom1=255 --custom2=0 --custom3=0 $<
	@echo "Made Wisdom DTBO image: $@"

.PHONY: wisdom-normal-dtbo
wisdom-normal-dtbo: $(WISDOM_NORMAL_DTBO_IMAGE)

WISDOM_DTB_OBJ := $(PRODUCT_OUT)/obj/KERNEL_OBJ/arch/arm64/boot/dts/exynos/exynos7904-wisdom.dtb
WISDOM_DTB_IMAGE := $(PRODUCT_OUT)/dt.img

$(WISDOM_DTB_IMAGE): $(INSTALLED_KERNEL_TARGET) $(WISDOM_MKDTIMG)
	$(hide) test -f $(WISDOM_DTB_OBJ) || { echo "Missing $(WISDOM_DTB_OBJ)"; exit 1; }
	$(hide) $(WISDOM_MKDTIMG) create $@ --page_size=2048 --id=0 --rev=0 --custom0=0 --custom1=255 --custom2=0 --custom3=0 $(WISDOM_DTB_OBJ)
	$(hide) $(call assert-max-image-size,$@,$(BOARD_DTBIMG_PARTITION_SIZE),raw)
	@echo "Made Wisdom DTB image: $@"

INSTALLED_RADIOIMAGE_TARGET += $(WISDOM_DTB_IMAGE)

.PHONY: wisdom-dtimage
wisdom-dtimage: $(WISDOM_DTB_IMAGE)

ifeq ($(strip $(BOARD_KERNEL_SEPARATED_DT)),true)
ifneq ($(strip $(BOARD_KERNEL_PREBUILT_DT)),true)
ifeq ($(strip $(BUILD_TINY_ANDROID)),true)
include system/tools/dtbtool/Android.mk
endif

ifeq ($(strip $(TARGET_CUSTOM_DTBTOOL)),)
DTBTOOL_NAME := dtbToolLineage
else
DTBTOOL_NAME := $(TARGET_CUSTOM_DTBTOOL)
endif

DTBTOOL := $(HOST_OUT_EXECUTABLES)/$(DTBTOOL_NAME)$(HOST_EXECUTABLE_SUFFIX)

INSTALLED_DTIMAGE_TARGET := $(PRODUCT_OUT)/dt.img

ifeq ($(strip $(TARGET_CUSTOM_DTBTOOL)),)
possible_dtb_dirs = $(KERNEL_OUT)/arch/$(KERNEL_ARCH)/boot/
else
possible_dtb_dirs = $(KERNEL_OUT)/arch/$(KERNEL_ARCH)/boot/dts/exynos/ $(KERNEL_OUT)/arch/$(KERNEL_ARCH)/boot/dts/ $(KERNEL_OUT)/arch/$(KERNEL_ARCH)/boot/
endif

define build-dtimage-target
    $(call pretty,"Target dt image: $@")
    $(hide) for dir in $(possible_dtb_dirs); do \
        if [ -d "$$dir" ]; then \
            dtb_dir="$$dir"; \
            break; \
        fi; \
    done; \
    $(DTBTOOL) $(BOARD_DTBTOOL_ARGS) -o $@ -s $(BOARD_KERNEL_PAGESIZE) -p $(KERNEL_OUT)/scripts/dtc/ "$$dtb_dir";
    $(hide) chmod a+r $@
endef

$(INSTALLED_DTIMAGE_TARGET): $(DTBTOOL) $(INSTALLED_KERNEL_TARGET)
	$(build-dtimage-target)
	@echo "Made DT image: $@"

.PHONY: dtimage
dtimage: $(INSTALLED_DTIMAGE_TARGET)

endif
endif

ifeq ($(strip $(TARGET_NEEDS_LOKI)),true)
LOKI_TOOL := loki_tool
else
LOKI_TOOL :=
TARGET_LOKI_ABOOT_IMAGE :=
endif

$(INSTALLED_BOOTIMAGE_TARGET): $(MKBOOTIMG) $(INTERNAL_BOOTIMAGE_FILES) $(BOOTIMAGE_EXTRA_DEPS) $(INSTALLED_KERNEL_TARGET)
	$(call pretty,"Target boot image: $@")
	$(hide) $(MKBOOTIMG) --kernel $(call bootimage-to-kernel,$(1)) $(INTERNAL_BOOTIMAGE_ARGS) $(INTERNAL_MKBOOTIMG_VERSION_ARGS) $(BOARD_MKBOOTIMG_ARGS) --output $@
	$(hide) python3 -c 'import struct,sys; f=open(sys.argv[1],"r+b"); assert f.read(8)==b"ANDROID!"; f.seek(24); assert struct.unpack("<I",f.read(4))[0]==0; f.seek(40); assert struct.unpack("<I",f.read(4))[0]==1; f.seek(28); f.write(struct.pack("<I",int(sys.argv[2],0))); f.close()' $@ $(WISDOM_BOOTIMAGE_EMPTY_SECOND_ADDR)
	$(hide) echo -n "SEANDROIDENFORCE" >> $@
ifeq ($(strip $(TARGET_NEEDS_LOKI)),true)
	$(hide) $(LOKI_TOOL) patch boot $(TARGET_LOKI_ABOOT_IMAGE) $@ $@.lok
	$(hide) cp $@.lok $@ || true
endif
	$(hide) $(call assert-max-image-size,$@,$(BOARD_BOOTIMAGE_PARTITION_SIZE),raw)
	@echo "Made boot image: $@"

ifndef BOARD_RECOVERY_MKBOOTIMG_ARGS
BOARD_RECOVERY_MKBOOTIMG_ARGS := $(BOARD_MKBOOTIMG_ARGS)
endif

ifneq ($(strip $(BOARD_PREBUILT_RECOVERYIMAGE)),)
$(INSTALLED_RECOVERYIMAGE_TARGET): $(BOARD_PREBUILT_RECOVERYIMAGE) $(recovery_ramdisk) $(RECOVERYIMAGE_EXTRA_DEPS)
	@echo "----- Installing prebuilt recovery image ------"
	$(hide) mkdir -p $(dir $@)
	$(hide) cp $(BOARD_PREBUILT_RECOVERYIMAGE) $@
	$(hide) $(call assert-max-image-size,$@,$(BOARD_RECOVERYIMAGE_PARTITION_SIZE),raw)
	@echo "Installed prebuilt recovery image: $@"
else
$(INSTALLED_RECOVERYIMAGE_TARGET): $(MKBOOTIMG) $(recovery_ramdisk) $(recovery_kernel) $(RECOVERYIMAGE_EXTRA_DEPS)
	@echo "----- Making recovery image ------"
	$(hide) $(MKBOOTIMG) $(INTERNAL_RECOVERYIMAGE_ARGS) $(INTERNAL_MKBOOTIMG_VERSION_ARGS) $(BOARD_RECOVERY_MKBOOTIMG_ARGS) --output $@
	$(hide) python3 -c 'import struct,sys; f=open(sys.argv[1],"r+b"); assert f.read(8)==b"ANDROID!"; f.seek(24); assert struct.unpack("<I",f.read(4))[0]==0; f.seek(40); assert struct.unpack("<I",f.read(4))[0]==1; f.seek(28); f.write(struct.pack("<I",int(sys.argv[2],0))); f.close()' $@ $(WISDOM_BOOTIMAGE_EMPTY_SECOND_ADDR)
	$(hide) echo -n "SEANDROIDENFORCE" >> $@
ifeq ($(strip $(TARGET_NEEDS_LOKI)),true)
	$(hide) $(LOKI_TOOL) patch recovery $(TARGET_LOKI_ABOOT_IMAGE) $@ $@.lok
	$(hide) cp $@.lok $@ || true
endif
	$(hide) $(call assert-max-image-size,$@,$(BOARD_RECOVERYIMAGE_PARTITION_SIZE),raw)
	@echo "Made recovery image: $@"
endif
