#!/bin/bash
haos_pre_image() {
    local boot dt ub
    bash "$BR2_EXTERNAL_R2S_PATH/../tests/trees.sh" "$BUILD_DIR/uboot-2026.04/u-boot.dtb" "$BINARIES_DIR/rk3328-nanopi-r2s.dtb"
    boot="$(path_boot_dir)"
    dt="$BINARIES_DIR/rk3328-nanopi-r2s.dtb"
    ub="$BUILD_DIR/uboot-2026.04"
    grep -qx 'CONFIG_BOOTDELAY=5' "$ub/.config"
    grep -qx 'CONFIG_ENV_IS_NOWHERE=y' "$ub/.config"
    for option in USB_RTL8152=m DWMAC_ROCKCHIP=y REALTEK_PHY=y USB_DWC3=y USB_XHCI_PLATFORM=y MMC_DW_ROCKCHIP=y; do
        grep -qx "CONFIG_$option" "$BUILD_DIR/linux-6.18.70/.config"
    done
    for fw in a-2 a-3 a-4 b-2 c-1; do
        test -s "$TARGET_DIR/usr/lib/firmware/rtl_nic/rtl8153$fw.fw"
    done
    test -s "$BINARIES_DIR/bl31.elf"
    grep -qx 'CONFIG_CMD_SETEXPR=y' "$ub/.config"
    grep -qx 'CONFIG_LZ4=y' "$ub/.config"
    grep -qx '# CONFIG_ENV_IS_IN_MMC is not set' "$ub/.config"
    grep -qx 'VARIANT_ID=nanopi-r2s-lite' "$TARGET_DIR/usr/lib/os-release"
    grep -qx 'SUPERVISOR_MACHINE=qemuarm-64' "$TARGET_DIR/usr/lib/os-release"
    grep -qx 'compatible=haos-nanopi-r2s-lite' "$TARGET_DIR/etc/rauc/system.conf"
    cmp "$RAUC_CERT" "$TARGET_DIR/etc/rauc/keyring.pem"
    bash "$BR2_EXTERNAL_R2S_PATH/../tests/lite.sh" "$TARGET_DIR" "$BUILD_DIR/linux-6.18.70/.config" || return 1
    cp "$BINARIES_DIR/boot.scr" "$dt" "$boot/"
}
haos_post_image() {
    local img
    img="$(haos_image_name img)"
    cmp -n 32768 -i 620756992:0 "$img" "$BINARIES_DIR/uboot-env.bin"
    convert_disk_image_xz
    xz -t "$img.xz"
    (cd "$BINARIES_DIR" && sha256sum "$(basename "$img").xz" "$(basename "${img%.img}").raucb" > SHA256SUMS)
}
