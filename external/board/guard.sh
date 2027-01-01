#!/bin/sh
set -eu
mkdir -p "$1/usr/lib/udev/rules.d"
cat >"$1/usr/lib/udev/rules.d/99-r2s-state.rules" <<'RULE'
SUBSYSTEM=="block", KERNEL=="mmcblk0p7", ATTRS{type}=="SD", ATTR{start}=="1212416", ATTR{size}=="16384", ENV{ID_PART_ENTRY_UUID}=="ae57016e-82f6-459f-9357-247952be9b0c", ENV{ID_PART_ENTRY_NAME}=="hassos-bootstate", SYMLINK+="r2s-bootstate"
RULE
printf '/dev/r2s-bootstate\t0x0000\t0x8000\n' >"$1/etc/fw_env.config"

# Keep the HAOS swapfile and compressed cache. Apply only to the staged root.
test -f "$1/usr/lib/sysctl.d/15-swappiness.conf"
printf 'vm.swappiness=10\n' > "$1/usr/lib/sysctl.d/15-swappiness.conf"
cat > "$1/usr/lib/sysctl.d/80-r2s-lite.conf" <<'SYSCTL'
# Start writeback around 16 MiB and throttle at about 64 MiB.
vm.dirty_background_bytes=16777216
vm.dirty_bytes=67108864
SYSCTL
mkdir -p "$1/usr/lib/systemd/journald.conf.d"
cat > "$1/usr/lib/systemd/journald.conf.d/80-r2s-lite.conf" <<'JOURNAL'
[Journal]
RuntimeMaxUse=8M
RuntimeMaxFileSize=2M
JOURNAL
