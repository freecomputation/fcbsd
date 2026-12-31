#!/bin/sh
# SPDX-License-Identifier: AGPL-3.0-only
set -eu
repo=$(CDPATH= cd "$(dirname "$0")/.." && pwd)
work=$(cd "${1:?NetBSD build directory}" && pwd)
export PATH="$work/tools/bin:$PATH" MACHINE=amd64 MACHINE_ARCH=x86_64
mkdir -m 700 "${2:?new output directory}"
cd "$2"
mkdir -p root/fcbsd root/grub
grep -v ' tests.tar.xz$' "$repo/baseline/SHA512.bin" >pins
(cd "$work" && sha512sum -c -) <pins
for set in base etc kern-GENERIC; do
    tar --no-same-owner -xf "$work/$set.tar.xz" -C root
    xz -dc "$work/$set.tar.xz" >set.tar
    gzip -1n <set.tar >"root/fcbsd/$set.tar.gz"
    rm set.tar
done
chmod -R u+rwX root
sed "s/^root::/root:*:/" root/etc/master.passwd >root/etc/master.new
nbpwd_mkdb -p -d "$PWD/root" "$PWD/root/etc/master.new"
cp "$work/usr/src/distrib/notes/common/legal.common" "$repo/LICENSE" "$repo/baseline/SHA512.bin" root/fcbsd/
cp root/usr/mdec/boot root/boot
cp "$repo"/desktop/WindowMaker "$repo"/desktop/fcbsd.png "$repo"/grub/boot.cfg "$repo"/grub/grub.cfg root/fcbsd/
cp "$repo/usb/grub.cfg" root/grub/
cp "$repo/usb/boot.cfg" root/
cp "$repo/usb/install.sh" root/fcbsd/
printf '#!/bin/sh\nexec sh /fcbsd/install.sh </dev/console >/dev/console 2>&1\n' >root/etc/rc
: >root/etc/fstab
(cd root/fcbsd && sha256sum * >../SHA256)
cat root/etc/mtree/set.base root/etc/mtree/set.etc | sed -E 's/ (size|sha256)=[^ ]+//g' >spec
sh root/dev/MAKEDEV -s all >dev.spec
sed -n 's|^\./|./dev/|p' dev.spec >>spec
for dir in grub fcbsd; do echo "./$dir type=dir uname=root gname=wheel mode=0755" >>spec; done
for file in root/boot root/boot.cfg root/netbsd root/SHA256 root/grub/* root/fcbsd/*; do
    echo "./${file#root/} type=file uname=root gname=wheel mode=0644" >>spec
done
(
    src=$work/usr/src release=$PWD/root board=amd64
    . "$src/distrib/utils/embedded/conf/x86.conf"
    size=$((769*1024*1024)) fsize=2048 bsize=16384
    make_label
) >label
sh "$repo/usb/pack.sh"
