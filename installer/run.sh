#!/bin/sh
# SPDX-License-Identifier: AGPL-3.0-only
# Provision only a new VM file. A second boot uses the resulting image directly.
set -eu
umask 077
test -f "${1:?live.img}"
target=${2:?new disk image}
iso=$(dirname "$1")/vm-grub/grub.iso
test -f "$iso" || { echo "Missing FCBSD GRUB test CD" >&2; exit 1; }
case "$target" in *,*) echo 'Avoid commas in disk paths.' >&2; exit 2 ;; esac
python3 - "$1" "$target" <<'PY'
import shutil, sys
with open(sys.argv[1], "rb") as src, open(sys.argv[2], "xb") as dst:
    shutil.copyfileobj(src, dst, 1024 * 1024)
PY
exec qemu-system-x86_64 -machine pc,vmport=off -accel tcg -m 1024 \
    -cpu core2duo -boot d -cdrom "$iso" \
    -nic none -monitor none -serial stdio -display none \
    -object rng-random,filename=/dev/urandom,id=rng0 -device virtio-rng-pci,rng=rng0 \
    -drive "file=$target,format=raw,if=ide,index=0"
