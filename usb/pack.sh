#!/bin/sh
# SPDX-License-Identifier: AGPL-3.0-only
set -eu
img=fcbsd-amd64-install.img
nbmakefs -rx -N root/etc -t ffs -O 63b -o d=4096,f=2048,b=16384,v=1 -F spec -s 768m "$img" root
truncate -s 769M "$img"
nbdisklabel -m -R -F "$img" label
x86_64--netbsd-fdisk -c root/usr/mdec/mbr -f -i "$img"
x86_64--netbsd-fdisk -c root/usr/mdec/mbr -f -a -u -0 -s 169/63 "$img"
nbinstallboot -m amd64 -f -o console=pc "$img" root/usr/mdec/bootxx_ffsv1
