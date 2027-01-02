#!/bin/sh
set -eu
# Buildroot must pass a staged tree. Never apply to the build host.
test -n "$1" && test "$(realpath -e "$1")" != / || exit 1
mkdir -p "$1/usr/lib/udev/rules.d"
cat >"$1/usr/lib/udev/rules.d/99-r2s-state.rules" <<'RULE'
SUBSYSTEM=="block", KERNEL=="mmcblk0p7", ATTRS{type}=="SD", ATTR{start}=="1212416", ATTR{size}=="16384", ENV{ID_PART_ENTRY_UUID}=="ae57016e-82f6-459f-9357-247952be9b0c", ENV{ID_PART_ENTRY_NAME}=="hassos-bootstate", SYMLINK+="r2s-bootstate"
RULE
printf '/dev/r2s-bootstate\t0x0000\t0x8000\n' >"$1/etc/fw_env.config"

# Keep the HAOS swapfile and compressed cache. Apply only to the staged root.
test -f "$1/usr/lib/sysctl.d/15-swappiness.conf"
printf 'vm.swappiness=10\n' > "$1/usr/lib/sysctl.d/15-swappiness.conf"
cat > "$1/usr/lib/sysctl.d/80-r2s-lite.conf" <<'SYSCTL'
# Start writeback around 8 MiB and throttle at about 32 MiB.
vm.dirty_background_bytes=8388608
vm.dirty_bytes=33554432
SYSCTL
mkdir -p "$1/usr/lib/systemd/journald.conf.d"
cat > "$1/usr/lib/systemd/journald.conf.d/80-r2s-lite.conf" <<'JOURNAL'
[Journal]
Compress=256
SystemMaxUse=128M
SystemMaxFileSize=16M
RuntimeMaxUse=8M
RuntimeMaxFileSize=2M
JOURNAL

board=$(dirname "$0")
units="$1/usr/lib/systemd/system"
# Keep the existing Docker network, data directory and journald setup.
daemon="$1/etc/docker/daemon.json"
test -f "$daemon" && test ! -L "$daemon" || exit 1
jq -e '."max-concurrent-downloads" = 1' "$daemon" > "$daemon.r2s"
mv "$daemon.r2s" "$daemon"

# Prefer earlier Go GC in the host services without hard cgroup limits.
for service in docker containerd; do
    dropin="$units/$service.service.d"
    mkdir -p "$dropin"
    printf '[Service]\nEnvironment=GOGC=65\n' > "$dropin/80-r2s-lite.conf"
done

# Defer timestamp-only I/O on the HAOS ext4 data mount. Preserve its
# normal metadata commit interval, fsync and the journal.
mount_unit="$units/mnt-data.mount"
sed -i 's/^Options=commit=30$/Options=commit=30,lazytime/' "$mount_unit"
grep -Fxq 'Options=commit=30,lazytime' "$mount_unit"

# Upstream preset-all has already run. This helper should never block boot.
install -D -m 0755 "$board/r2s-leds" "$1/usr/libexec/r2s-leds"
install -D -m 0644 "$board/r2s-leds.service" "$units/r2s-leds.service"
mkdir -p "$units/multi-user.target.wants"
ln -snf ../r2s-leds.service "$units/multi-user.target.wants/r2s-leds.service"
