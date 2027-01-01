# HAOS Buildroot assumes BL31 comes from rockchip-blobs. Build it from TF-A for RK3328.
ifeq ($(BR2_TARGET_ARM_TRUSTED_FIRMWARE_PLATFORM),"rk3328")
UBOOT_DEPENDENCIES := $(filter-out rockchip-blobs,$(UBOOT_DEPENDENCIES)) arm-trusted-firmware
endif
