#!/bin/sh
# SPDX-License-Identifier: AGPL-3.0-only
set -eu
here=$(CDPATH= cd "$(dirname "$0")" && pwd)
cd "${1:?VM directory}"
cpus=${2:?vCPU count}
phase=${3:?WRITE or PERSIST}
mode=multi
if test "$cpus" = 1; then mode=single; fi
case $phase in WRITE|PERSIST) ;; *) exit 2 ;; esac
log="$phase-$cpus.log"
test ! -e "$log"
trap 'tail -35 "$log"' EXIT
(
    for i in $(seq 1 900); do
        if grep -q 'login: ' "$log" 2>/dev/null; then
            printf 'root\r'
            sleep 5
            printf 'sh /etc/guest.sh\r'
            exit
        fi
        sleep 1
    done
) | timeout -k 10 2400 qemu-system-x86_64 -machine pc,vmport=off -accel tcg,thread="$mode" -m 1024 -smp "$cpus" \
    -display none -monitor none -serial stdio -no-reboot \
    -object rng-random,filename=/dev/urandom,id=rng0 -device virtio-rng-pci,rng=rng0 \
    -netdev user,id=n,restrict=on -device e1000,netdev=n,romfile= \
    -drive file=disk.img,format=raw,if=ide,index=0 >"$log" 2>&1
tr -d '\r' <"$log" >"$log.txt"
log="$log.txt"
sh "$here/check.sh" "$log" "$cpus" "$phase" "$(cut -d' ' -f1 kernel.sha256)"
trap - EXIT
