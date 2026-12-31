#!/bin/sh
# SPDX-License-Identifier: AGPL-3.0-only
# Build a small BIOS test CD to stand in for firmware-resident GRUB.
set -eu
here=$(CDPATH= cd "$(dirname "$0")" && pwd)
out=${1:?new output directory}
mkdir -m 700 "$out"
mkdir "$out/cd"
grub-script-check "$here/grub.cfg"
grub-script-check "$here/vm.cfg"
grub-mkimage -O i386-pc-eltorito -d "${GRUB_DIR:-/usr/lib/grub/i386-pc}" \
    -c "$here/vm.cfg" -p "(hd0,msdos1)/grub" -o "$out/cd/grub.img" \
    biosdisk part_msdos part_bsd ufs1 ufs2 bsd normal echo serial terminal boot configfile test
xorriso -as mkisofs -o "$out/grub.iso" -b grub.img -no-emul-boot \
    -boot-load-size 4 -boot-info-table "$out/cd"
