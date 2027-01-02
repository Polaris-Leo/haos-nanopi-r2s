#!/bin/bash
set -euo pipefail
overlay=operating-system/buildroot-external/rootfs-overlay
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
root=$tmp/target
mkdir "$root"
for file in etc/docker/daemon.json etc/systemd/journald.conf usr/lib/sysctl.d/15-swappiness.conf \
    usr/lib/systemd/system/{mnt-data,var-log-journal}.mount; do
    install -D -m 0644 "$overlay/$file" "$root/$file"
done
sh external/board/guard.sh "$root"
bash tests/policy.sh "$root"
cp -a "$root" "$tmp/first"
sh external/board/guard.sh "$root"
diff -ru "$tmp/first" "$root"
daemon=etc/docker/daemon.json
diff -u <(jq -S . "$overlay/$daemon") <(jq -S 'del(."max-concurrent-downloads")' "$root/$daemon")
dockerd --validate --config-file="$root/$daemon"
echo 'PASS repeated staged install and Docker configuration'
