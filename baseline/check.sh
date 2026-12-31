#!/bin/sh
# SPDX-License-Identifier: AGPL-3.0-only
# Validate a normalized serial log independently of QEMU's exit status.
set -eu
log=${1:?serial log}
cpus=${2:?vCPU count}
phase=${3:?WRITE or PERSIST}
digest=${4:?kernel SHA256}
case $phase in WRITE|PERSIST) ;; *) exit 2 ;; esac
if grep -Ei '(^|[[:space:]])panic:|fatal trap|BASELINE FAIL|root device:|enter pathname of shell|components reported failures' "$log"; then exit 1; fi
for token in START "CPU $cpus" "KERNEL $digest" DHCP TCP "$phase" PASS; do
    grep -Fx "BASELINE $token" "$log"
done
if test "$phase" = WRITE; then grep -Fx 'BASELINE ATF PASS' "$log"; fi
grep -Fq 'NetBSD 11.1 (GENERIC)' "$log"
grep -Fq 'root on wd0a' "$log"
grep -Fq 'syncing disks... done' "$log"
grep -Fq 'entering state S5' "$log"
