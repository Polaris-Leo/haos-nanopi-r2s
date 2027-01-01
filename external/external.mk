# HAOS binds NEEDS_ATF_BL31 to rockchip-blobs before external.mk is read.
# Use TF-A's image list and an explicit configure prerequisite instead.
ifeq ($(BR2_TARGET_ARM_TRUSTED_FIRMWARE_PLATFORM),"rk3328")
UBOOT_DEPENDENCIES += arm-trusted-firmware
$(UBOOT_TARGET_CONFIGURE): | arm-trusted-firmware
uboot-depends: arm-trusted-firmware
uboot-show-build-order: arm-trusted-firmware-show-build-order
UBOOT_MAKE_OPTS += BL31=bl31.elf
define R2S_COPY_BL31
	cp $(BINARIES_DIR)/bl31.elf $(@D)/
endef
UBOOT_PRE_BUILD_HOOKS += R2S_COPY_BL31
endif
