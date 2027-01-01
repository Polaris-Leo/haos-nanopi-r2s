#!/bin/bash
set -euo pipefail
if [[ $EUID == 0 ]]; then
    for d in /repo /cache /build/output /export; do mountpoint -q "$d" || { echo "Missing mount $d"; exit 1; }; done
    df -h /repo /export
    test -c /dev/loop-control
    truncate -s 32M /tmp/test.ext4
    mkfs.ext4 -q -F /tmp/test.ext4
    mount -o loop /tmp/test.ext4 /mnt
    echo ok >/mnt/check
    grep -qx ok /mnt/check
    umount /mnt
    echo 'PASS loop mount'
    export BUILDER_UID=1001 BUILDER_GID=1001
    chown 1001:1001 /repo
    exec /usr/sbin/entry.sh bash /usr/sbin/desktop.sh
fi
cd /repo
pin=9fd61ea0f6952c49d6a65fc84023b75a62670a64
if [[ ! -d src/.git ]]; then
    git clone --no-checkout https://github.com/Polaris-Leo/haos-nanopi-r2s.git src
    git -C src checkout --detach "$pin"
fi
cd src
test "$(git rev-parse HEAD)" = "$pin"
git diff --quiet HEAD --
make init
make check keys
bash tests/boot.sh
bash tests/metadata.sh
docker info >/dev/null
make -C operating-system BR2_EXTERNAL_EXTRA=/repo/src/external O=/build/output SOURCE_DATE_EPOCH=1797941970 BR2_JLEVEL=16 nanopi_r2s 2>&1 | tee /build/output/build.log
cd /build/output/images
sha256sum -c SHA256SUMS
image=haos_nanopi-r2s-19.0.rc1.img.xz
xz -t "$image"
sha256sum "$image" | tee "$image.sha256"
cp "$image" "$image.sha256" /export/
cd /export
sha256sum -c "$image.sha256"
