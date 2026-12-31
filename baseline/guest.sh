#!/bin/sh
# SPDX-License-Identifier: AGPL-3.0-only
set -eu
export PATH=/bin:/sbin:/usr/bin:/usr/sbin
trap 'echo "BASELINE FAIL"; poweroff' EXIT
echo "BASELINE START"
uname -a
test "$(uname -r)" = 11.1
test "$(uname -m)" = amd64
echo "BASELINE CPU $(sysctl -n hw.ncpu)"
echo "BASELINE KERNEL $(sha256 -q /netbsd)"
mount | grep '^/dev/wd0a on / type ffs'
test "$(id -u)" = 0
ping -n -c 3 127.0.0.1
dhcpcd -4 -w -t 120 wm0
ifconfig wm0 | grep 'inet 10\.0\.2\.'
route -n get 10.0.2.2 | grep 'interface: wm0'
echo "BASELINE DHCP"
nc -l 127.0.0.1 18731 > /tmp/received </dev/null &
listener=$!
sleep 3
echo baseline | nc -N -w 20 127.0.0.1 18731
wait "$listener"
grep -qx baseline /tmp/received
echo "BASELINE TCP"
cd /var/tmp
if test -f proof.sha; then
    test "$(sha256 -q proof)" = "$(cat proof.sha)"
    echo "BASELINE PERSIST"
else
    dd if=/dev/urandom of=proof bs=65536 count=64
    sha256 -q proof >proof.sha
    gzip -c proof >proof.gz
    gzip -dc proof.gz >copy
    cmp proof copy
    sync
    echo "BASELINE WRITE"
    suite() (
        cd "/usr/tests/$1"
        echo "BASELINE ATF $*"
        shift
        atf-run "$@" >/var/tmp/atf.out || {
            atf-report </var/tmp/atf.out | grep -Ei 'Failed|Skipped|Summary|passed test|timed out'
            exit 1
        }
        atf-report </var/tmp/atf.out | tail -8
    )
    suite bin cat cp dd expr
    suite lib/libc/sys t_fork t_pipe t_pipe2 t_poll t_select t_socketpair t_dup t_mmap
    suite lib/libpthread t_barrier t_join t_equal t_once
    suite kernel t_fcntl t_fdpass t_filedesc
    echo "BASELINE ATF PASS"
fi
sync
trap - EXIT
echo "BASELINE PASS"
poweroff
