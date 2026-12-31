#!/bin/sh
# SPDX-License-Identifier: AGPL-3.0-only
# Usage: sh installer/build.sh WORK FRESH_BASELINE_DIRECTORY NEW_DIRECTORY
set -eu
repo=$(CDPATH= cd "$(dirname "$0")/.." && pwd)
work=$(cd "$1" && pwd)
base=$(cd "$2" && pwd)
export PATH="$work/tools/bin:$PATH" MACHINE=amd64 MACHINE_ARCH=x86_64
if [ -n "${FCBSD_LC_DIR:-}" ]; then
    FCBSD_LC_DIR=$(cd "$FCBSD_LC_DIR" && pwd)
fi
mkdir -m 700 "$3"
cd "$3"
cp -R "$base/root" .
cp "$base/spec" spec
mkdir root/grub
cp "$repo/grub/boot.cfg" root/boot.cfg
sh "$repo/grub/build.sh" vm-grub
cp "$repo/grub/grub.cfg" root/grub/
echo "./grub type=dir uname=root gname=wheel mode=0755" >>spec
echo "./grub/grub.cfg type=file uname=root gname=wheel mode=0644" >>spec
sed 's/^label:.*/label: fcbsd/' "$base/label" >label
# Keep kernel diagnostics and upstream notices intact.
sed 's|%s/%m|fcbsd/%m|' root/etc/gettytab >gettytab
cat gettytab >root/etc/gettytab
printf 'Welcome to fcbsd.\n' >root/etc/motd
printf '\nupdate_motd=NO\nhostname=fcbsd\n' >>root/etc/rc.conf
cp root/etc/rc.local root/etc/rc.before-live
echo 'sh /etc/fcbsd-live.sh </dev/console >/dev/console 2>&1' >>root/etc/rc.local
cp "$repo/installer/live.sh" root/etc/fcbsd-live.sh
cp "$repo/desktop/WindowMaker" root/etc/fcbsd-wmaker
mkdir root/usr/share/fcbsd
cp "$repo/desktop/fcbsd.png" root/usr/share/fcbsd/
echo './usr/share/fcbsd type=dir uname=root gname=wheel mode=0755' >>spec
for file in etc/rc.before-live etc/fcbsd-live.sh etc/fcbsd-wmaker usr/share/fcbsd/fcbsd.png; do
    echo "./$file type=file uname=root gname=wheel mode=0644" >>spec
done
if [ -n "${FCBSD_LC_DIR:-}" ]; then
    sh "$repo/lc/stage.sh" "$FCBSD_LC_DIR"
fi
nbmakefs -rx -N root/etc -t ffs -O 63b -o d=4096,f=2048,b=16384,v=1 -F spec -s 768m live.img root
truncate -s 769M live.img
nbdisklabel -m -R -F live.img label
x86_64--netbsd-fdisk -c root/usr/mdec/mbr -f -i live.img
x86_64--netbsd-fdisk -c root/usr/mdec/mbr -f -a -u -0 -s 169/63 live.img
nbinstallboot -m amd64 -f -o console=pc live.img root/usr/mdec/bootxx_ffsv1
