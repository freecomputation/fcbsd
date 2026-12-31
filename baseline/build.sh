#!/bin/sh
# SPDX-License-Identifier: AGPL-3.0-only
set -eu
here=$(CDPATH= cd "$(dirname "$0")" && pwd)
mkdir "${1:?provide a new work directory}"
cd "$1"
work=$PWD
release=https://cdn.netbsd.org/pub/NetBSD/NetBSD-11.1
fetch_sets() {
    while read -r hash file; do
        curl -fSsL --retry 3 "$release/$1/$file" -o "$file"
    done < "$here/SHA512.$2"
    sha512sum -c "$here/SHA512.$2"
}
fetch_sets source/sets src
fetch_sets amd64/binary/sets bin
for set in gnusrc sharesrc src syssrc; do tar xzf "$set.tgz"; done
mkdir kernels
export KERNOBJDIR="$work/kernels"
cd usr/src
sh build.sh -U -O "$work/obj" -T "$work/tools" -m amd64 -j "${JOBS:-4}" tools kernel=GENERIC
test -s "$KERNOBJDIR/GENERIC/netbsd"
sha256sum "$KERNOBJDIR/GENERIC/netbsd"
