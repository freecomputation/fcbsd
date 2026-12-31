#!/bin/sh
# SPDX-License-Identifier: AGPL-3.0-only
set -eu
here=$(CDPATH= cd "$(dirname "$0")" && pwd)
cd "${1:?build directory}"
work=$PWD
export PATH="$work/tools/bin:$PATH" MACHINE=amd64 MACHINE_ARCH=x86_64
sha512sum -c "$here/SHA512.bin"
mkdir "${2:?new VM directory under build directory}"
cd "$2"
mkdir root
mkdir root/proc root/kern
for set in base etc tests; do
    tar --no-same-owner --no-same-permissions -xf "$work/$set.tar.xz" -C root
done
chmod -R u+rwX root
case "${3:?control or source}" in
control) tar -xf "$work/kern-GENERIC.tar.xz" -C root ./netbsd ;;
source) cp "$work/kernels/GENERIC/netbsd" root/netbsd ;;
*) exit 2 ;;
esac
cp root/usr/mdec/boot root/boot
echo 'timeout=1' >root/boot.cfg
echo '/dev/wd0a / ffs rw 1 1' >root/etc/fstab
echo "ptyfs /dev/pts ptyfs rw 0 0" >>root/etc/fstab
echo "kernfs /kern kernfs rw 0 0" >>root/etc/fstab
echo "procfs /proc procfs rw 0 0" >>root/etc/fstab
cat >>root/etc/rc.conf <<'RC'
rc_configured=YES
hostname=baseline.test
sendmail=NO
postfix=NO
sshd=NO
no_swap=YES
savecore=NO
inetd=NO
RC
cp "$here/guest.sh" root/etc/guest.sh
cat root/etc/mtree/set.base root/etc/mtree/set.etc root/etc/mtree/set.tests |
    sed -E 's/ (size|sha256)=[^ ]+//g' >spec
for dir in proc kern; do echo "./$dir type=dir uname=root gname=wheel mode=0755" >>spec; done
sh root/dev/MAKEDEV -s all >dev.spec
sed -n 's|^\./|./dev/|p' dev.spec >>spec
for f in boot boot.cfg etc/fstab etc/guest.sh netbsd; do
    echo "./$f type=file uname=root gname=wheel mode=0644" >>spec
done
sha256sum root/netbsd >kernel.sha256
nbmakefs -rx -N root/etc -t ffs -O 63b -o d=4096,f=2048,b=16384,v=1 -F spec -s 768m disk.img root
truncate -s 769M disk.img
# Generate a disklabel with the same geometry as the NetBSD x86 image builder.
(
    src=$work/usr/src release=$PWD/root board=amd64
    . "$src/distrib/utils/embedded/conf/x86.conf"
    size=$((769*1024*1024)) fsize=2048 bsize=16384
    make_label
) >label
nbdisklabel -m -R -F disk.img label
x86_64--netbsd-fdisk -c root/usr/mdec/mbr -f -i disk.img
x86_64--netbsd-fdisk -c root/usr/mdec/mbr -f -a -u -0 -s 169/63 disk.img
nbinstallboot -m amd64 -f -o console=com0,speed=115200 disk.img root/usr/mdec/bootxx_ffsv1
