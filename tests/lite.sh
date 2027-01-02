#!/bin/bash
set -euo pipefail
root=$1
config=$2
for opt in CC_OPTIMIZE_FOR_SIZE=y NR_CPUS=4 DMA_CMA=y CMA_SIZE_SEL_MBYTES=y CMA_SIZE_MBYTES=64 SWAP=y ZSWAP=y ZSWAP_DEFAULT_ON=y ZSWAP_COMPRESSOR_DEFAULT_LZ4=y ZRAM=y PSI=y; do
    grep -Fxq "CONFIG_$opt" "$config" || { echo "Missing kernel option $opt"; exit 1; }
done
bash "$(dirname "$0")/policy.sh" "$root"
for service in docker containerd; do
    test -f "$root/usr/lib/systemd/system/$service.service"
done
test -x "$root/usr/libexec/haos-swapfile"
test -f "$root/usr/lib/systemd/system/haos-supervisor.service"
grep -Fq 'ae57016e-82f6-459f-9357-247952be9b0c' "$root/usr/lib/udev/rules.d/99-r2s-state.rules"
echo 'PASS Lite kernel, memory policy, Supervisor and SD guard'

for feature in LEDS_GPIO LEDS_TRIGGER_HEARTBEAT LEDS_TRIGGER_TIMER LEDS_TRIGGER_NETDEV SERIAL_EARLYCON; do
    grep -Fxq "CONFIG_$feature=y" "$config"
done
test -x "$root/usr/libexec/r2s-leds"
test -f "$root/usr/lib/systemd/system/multi-user.target.wants/r2s-leds.service"
