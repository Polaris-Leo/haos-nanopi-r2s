#!/usr/bin/env bash
# Run in a fresh clone under ~/ on WSL2, never under /mnt/c.
set -euo pipefail
cd "$(dirname "$0")"
fail() { echo "STOP: $*" >&2; exit 1; }
[[ $EUID != 0 && $PWD == "$HOME/"* && $PWD != /mnt/* && $PWD != *" "* ]] || fail 'Use a normal Linux user and a folder under ~/ without spaces'
for cmd in git docker make openssl xz; do command -v "$cmd" >/dev/null || fail "Missing $cmd in Ubuntu"; done
[[ $(git rev-parse --show-toplevel) == "$PWD" && -z $(git status --porcelain --untracked-files=no) ]] || fail 'Use a clean checkout'
[[ $(docker info --format '{{.OSType}}/{{.Architecture}}') == linux/x86_64 ]] || fail 'Check Docker Desktop Ubuntu integration'
[[ $(docker context inspect --format '{{.Endpoints.docker.Host}}') == unix:///var/run/docker.sock && -z ${DOCKER_HOST:-} ]] || fail 'Use the local Docker socket only'
df -h .
(( $(df -Pk . | awk 'END{print $4}') >= 50*1024*1024 )) || fail 'Allow 50 GiB free inside Ubuntu'
docker run --rm --privileged -v "$PWD:/probe:ro" ubuntu:24.04 bash -euc '
  test -f /probe/build-wsl.sh
  test -c /dev/loop-control
  truncate -s 32M /tmp/test.ext4
  mkfs.ext4 -q -F /tmp/test.ext4
  mount -o loop /tmp/test.ext4 /mnt
  trap "umount /mnt" EXIT
  echo ok >/mnt/check
  grep -qx ok /mnt/check
  df -h /
'
echo 'PASS Docker, bind mount and loop'
[[ ${1:-} == --build ]] || exit 0
make init
make check keys
bash tests/boot.sh
docker build -t local/haos-r2s:19-rc1 operating-system
mkdir -p cache output
docker run --rm --privileged -e BUILDER_UID="$(id -u)" -e BUILDER_GID="$(id -g)" \
  -v "$PWD:/repo" -v "$PWD/cache:/cache" -v "$PWD/output:/build/output" \
  local/haos-r2s:19-rc1 bash -ec '
    cd /repo
    bash tests/metadata.sh
    for attempt in {1..30}; do docker info >/dev/null 2>&1 && break; sleep 1; done
    docker info >/dev/null
    make -C /repo/operating-system BR2_EXTERNAL_EXTRA=/repo/external O=/build/output SOURCE_DATE_EPOCH=1797941970 BR2_JLEVEL=16 nanopi_r2s
  ' 2>&1 | tee output/build.log
cd output/images
sha256sum -c SHA256SUMS
image=haos_nanopi-r2s-19.0.rc1.img.xz
xz -t "$image"
sha256sum "$image" | tee "$image.sha256"
echo "Verified $PWD/$image"
