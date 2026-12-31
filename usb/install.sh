#!/bin/sh
# SPDX-License-Identifier: AGPL-3.0-only
set -eu
export PATH=/bin:/sbin:/usr/bin:/usr/sbin LC_ALL=C
phase=inspection
mounted=no
finish() {
    trap - EXIT
    stty echo || :
    if [ "$mounted" = yes ]; then sync; umount /mnt || :; fi
    case $phase in
    inspection) echo 'Stopped before writing to the target.' ;;
    writing) echo 'Incomplete installation. Do not boot the target.' ;;
    done) echo 'fcbsd INSTALL OK. Remove USB after poweroff.' ;;
    esac
    printf 'Press Enter to power off. '
    read -r answer || :
    poweroff -q
}
trap finish EXIT
trap 'exit 1' INT HUP TERM
check_disks() {
    test "$(sysctl -n kern.root_device)" = sd0
    test "$(sysctl -n kern.root_partition)" = 0
    disks=$(sysctl -n hw.disknames)
    echo "Devices: $disks"
    found=no
    for disk in $disks; do
        case $disk in
        wd0) found=yes ;;
        sd0|fd[0-9]*|cd[0-9]*) ;;
        *) echo "Unexpected disk $disk. Disconnect additional drives."; exit 1 ;;
        esac
    done
    [ "$found" = yes ] || { echo 'No wd0 target.'; exit 1; }
    atactl wd0 identify >/tmp/ata
    head -3 /tmp/ata
    grep -q 'ATA, fixed' /tmp/ata
    sectors=$(awk '/^Capacity / && /512 bytes\/sector/ {print $4}' /tmp/ata)
    case "$sectors" in ''|*[!0-9]*) echo 'Need 512 byte sectors.'; exit 1 ;; esac
    [ "$sectors" -ge 4194304 ] && [ "$sectors" -le 2147483648 ] ||
        { echo 'Supported capacity is 2 GiB through 1 TiB.'; exit 1; }
    # Guard against partition tables, backup GPT and common disk signatures.
    dd if=/dev/zero of=/tmp/zero bs=512 count=2048 2>/dev/null
    for start in 0 "$((sectors-2048))"; do
        dd if=/dev/rwd0d of=/tmp/probe bs=512 skip="$start" count=2048 2>/dev/null
        cmp -s /tmp/zero /tmp/probe || { echo 'Disk edges are not blank. Refusing wd0.'; exit 1; }
    done
}
echo 'fcbsd | X200 experimental USB installer'
mount -t tmpfs tmpfs /tmp
check_disks
echo 'Checking installation files...'
cd /fcbsd
sha256 -c /SHA256
echo 'All data on wd0 will be lost. Root uses up to 32 GiB. Use a disposable blank drive only.'
printf 'Type ERASE wd0 %s to install or press Enter to cancel: ' "$sectors"
IFS= read -r answer
[ "$answer" = "ERASE wd0 $sectors" ] || exit 1
cp /tmp/ata /tmp/selected
check_disks
cmp /tmp/ata /tmp/selected
size=$((sectors-2048))
if [ "$size" -gt 67108864 ]; then size=67108864; fi
cat >/tmp/label <<LABEL
type: ESDI
disk: fcbsd
label: fcbsd
flags:
bytes/sector: 512
sectors/track: 32
tracks/cylinder: 64
sectors/cylinder: 2048
cylinders: $((sectors/2048))
total sectors: $sectors
rpm: 3600
interleave: 1
8 partitions:
 a: $size 2048 4.2BSD 2048 16384 0
 c: $size 2048 unused 0 0
 d: $sectors 0 unused 0 0
LABEL
phase=writing
fdisk -f -i -c /usr/mdec/mbr wd0
fdisk -f -a -u -0 -s "169/2048/$size" wd0
disklabel -r -R wd0 /tmp/label
disklabel wd0 >/tmp/actual
awk -v n="$size" '$1=="a:" && $2==n && $3==2048 {ok=1} END {exit !ok}' /tmp/actual
newfs -i 65536 -O 1 -b 16384 -f 2048 /dev/rwd0a
mount -o async -t ffs /dev/wd0a /mnt
mounted=yes
for set in base etc kern-GENERIC; do
    echo "Extracting $set"
    tar -xpf "$set.tar.gz" -C /mnt
done
mkdir -p /mnt/grub /mnt/usr/share/fcbsd /mnt/proc /mnt/kern /mnt/home
cp grub.cfg /mnt/grub/
cp boot.cfg /mnt/
cp legal.common LICENSE SHA512.bin fcbsd.png /mnt/usr/share/fcbsd/
cp /mnt/usr/mdec/boot /mnt/boot
cat >/mnt/etc/fstab <<FSTAB
/dev/wd0a / ffs rw 1 1
ptyfs /dev/pts ptyfs rw 0 0
kernfs /kern kernfs rw 0 0
procfs /proc procfs rw 0 0
FSTAB
(cd /mnt/dev && sh MAKEDEV all)
chroot /mnt usermod -p '*************' root
chroot /mnt useradd -m -G wheel -s /bin/sh freecomputation
home=/mnt/home/freecomputation
mkdir -p "$home/GNUstep/Defaults"
cp WindowMaker "$home/GNUstep/Defaults/"
echo 'exec /usr/pkg/bin/wmaker' >"$home/.xinitrc"
chroot /mnt chown -R freecomputation /home/freecomputation
for account in root freecomputation; do
    echo "Choose a password for $account."
    chroot /mnt passwd -l "$account"
done
awk -F: '($1=="root" || $1=="freecomputation") && length($2)>20 {n++} END {exit n!=2}' /mnt/etc/master.passwd
echo 'Welcome to fcbsd.' >/mnt/etc/motd
cat >>/mnt/etc/rc.conf <<RC
hostname=fcbsd
inetd=NO
sshd=NO
postfix=NO
sendmail=NO
no_swap=YES
savecore=NO
update_motd=NO
rc_configured=YES
RC
sync
umount /mnt
mounted=no
installboot -o console=pc /dev/rwd0a /usr/mdec/bootxx_ffsv1
sync
phase=done
