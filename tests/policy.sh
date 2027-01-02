#!/bin/bash
# Check the same policy on both the upstream overlay fixture and the
# target tree after all packages and post-build scripts have run.
set -euo pipefail
root=${1:?staged root}
lib="$root/usr/lib"
units="$lib/systemd/system"
journal="$lib/systemd/journald.conf.d/80-r2s-lite.conf"
for opt in Compress=256 SystemMaxUse=128M SystemMaxFileSize=16M RuntimeMaxUse=8M RuntimeMaxFileSize=2M; do
    grep -Fxq "$opt" "$journal"
done
grep -Fxq 'Storage=auto' "$root/etc/systemd/journald.conf"
grep -Fxq 'What=/mnt/data/logs' "$units/var-log-journal.mount"
grep -Fxq 'Type=ext4' "$units/mnt-data.mount"
grep -Fxq 'Options=commit=30,lazytime' "$units/mnt-data.mount"
for service in docker containerd; do
    grep -Fxq 'Environment=GOGC=65' "$units/$service.service.d/80-r2s-lite.conf"
done
jq -e '."max-concurrent-downloads" == 1 and ."log-driver" == "journald"
    and ."log-opts".tag == "{{.Name}}" and ."data-root" == "/mnt/data/docker"
    and .bip == "172.30.232.1/23" and .ipv6 == true' "$root/etc/docker/daemon.json" >/dev/null
grep -Fxq 'vm.swappiness=10' "$lib/sysctl.d/15-swappiness.conf"
grep -Fxq 'vm.dirty_background_bytes=8388608' "$lib/sysctl.d/80-r2s-lite.conf"
grep -Fxq 'vm.dirty_bytes=33554432' "$lib/sysctl.d/80-r2s-lite.conf"
echo 'PASS Lite 3 download, GC, writeback, data mount and journal policy'
