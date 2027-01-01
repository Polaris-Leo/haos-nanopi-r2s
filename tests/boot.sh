#!/bin/bash
# Host-side policy test. Does not execute a real U-Boot binary.
set -e
for mode in A B badcard emmc wronguuid wrongstart wrongsize badcrc exhausted; do
    result=$(
        setenv() { printf -v "$1" %s "${2-}"; }
        fdt() {
            if [[ $1 == get ]]; then
                case "$3" in
                model) model=friendlyarm,nanopi-r2s ;;
                card) card=/mmc@ff500000; if [[ $mode == badcard ]]; then card=/mmc@ff520000; fi ;;
                internal) internal=disabled; if [[ $mode == emmc ]]; then internal=okay; fi ;;
                esac
            fi
        }
        part() {
            case "$1:$3" in
            uuid:1:2) id=b3dd0952-733c-4c88-8cba-cab9b8b4377f ;;
            uuid:1:7) id=ae57016e-82f6-459f-9357-247952be9b0c; if [[ $mode == wronguuid ]]; then id=no; fi ;;
            start:*) state=128000; start7=128000; if [[ $mode == wrongstart ]]; then state=123; fi ;;
            size:*) blocks=4000; if [[ $mode == wrongsize ]]; then blocks=1; fi ;;
            esac
        }
        mmc() { if [[ $1 == write ]]; then echo "WRITE $3 $4"; fi; }
        env() { [[ $mode != badcrc ]]; }
        fatload() { :; }
        setexpr() { :; }
        load() { :; }
        booti() { echo "$bootargs"; exit 0; }
        BOOT_ORDER='A B'; BOOT_A_LEFT=3; BOOT_B_LEFT=3
        if [[ $mode == B ]]; then BOOT_A_LEFT=0; fi
        if [[ $mode == exhausted ]]; then BOOT_A_LEFT=0; BOOT_B_LEFT=0; fi
        ramdisk_addr_r=0x12180000
        source external/board/uboot-boot.ush
    ) || :
    case "$mode" in
        A|B) [[ $result == *"WRITE 128000 40"* && $result == *"rauc.slot=$mode "* ]] ;;
        *) [[ $result != *WRITE* ]] ;;
    esac
    echo "PASS $mode"
done
