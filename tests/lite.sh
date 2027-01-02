#!/bin/bash
set -euo pipefail
root=$1
config=$2
for opt in NR_CPUS=4 DMA_CMA=y CMA_SIZE_SEL_MBYTES=y CMA_SIZE_MBYTES=64 SWAP=y ZSWAP=y ZSWAP_DEFAULT_ON=y ZSWAP_COMPRESSOR_DEFAULT_LZ4=y ZRAM=y PSI=y; do
    grep -Fxq "CONFIG_$opt" "$config" || { echo "Missing kernel option $opt"; exit 1; }
done
grep -Fxq 'vm.swappiness=10' "$root/usr/lib/sysctl.d/15-swappiness.conf"
grep -Fxq 'vm.dirty_background_bytes=16777216' "$root/usr/lib/sysctl.d/80-r2s-lite.conf"
grep -Fxq 'vm.dirty_bytes=67108864' "$root/usr/lib/sysctl.d/80-r2s-lite.conf"
grep -Fxq 'RuntimeMaxUse=8M' "$root/usr/lib/systemd/journald.conf.d/80-r2s-lite.conf"
grep -Fxq 'RuntimeMaxFileSize=2M' "$root/usr/lib/systemd/journald.conf.d/80-r2s-lite.conf"
test -x "$root/usr/libexec/haos-swapfile"
test -f "$root/usr/lib/systemd/system/haos-supervisor.service"
grep -Fq 'ae57016e-82f6-459f-9357-247952be9b0c' "$root/usr/lib/udev/rules.d/99-r2s-state.rules"
echo 'PASS Lite kernel, memory policy, Supervisor and SD guard'

for feature in LEDS_GPIO LEDS_TRIGGER_HEARTBEAT LEDS_TRIGGER_TIMER LEDS_TRIGGER_NETDEV SERIAL_EARLYCON; do
    grep -Fxq "CONFIG_$feature=y" "$config"
done
test -x "$root/usr/libexec/r2s-leds"
test -f "$root/usr/lib/systemd/system/multi-user.target.wants/r2s-leds.service"
