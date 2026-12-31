#!/bin/sh
# SPDX-License-Identifier: AGPL-3.0-only
# Called from installer/build.sh in a new staging directory.
set -eu
src=${1:?path to the Linux Communicator checkout}
test -f root/etc/rc.conf
test -f spec
test -f "$src/LICENSE"
test -f "$src/lc"
sh -n "$src/lc"
mkdir -p root/usr/local/bin root/usr/share/fcbsd/lc
cp "$src/lc" root/usr/local/bin/lc
cp "$src/LICENSE" root/usr/share/fcbsd/lc/LICENSE
chmod 755 root/usr/local/bin/lc
cat >>spec <<'SPEC'
./usr/local type=dir uname=root gname=wheel mode=0755
./usr/local/bin type=dir uname=root gname=wheel mode=0755
./usr/local/bin/lc type=file uname=root gname=wheel mode=0755
./usr/share/fcbsd/lc type=dir uname=root gname=wheel mode=0755
./usr/share/fcbsd/lc/LICENSE type=file uname=root gname=wheel mode=0644
SPEC
sha256sum root/usr/local/bin/lc >lc.sha256
