#!/bin/sh
# SPDX-License-Identifier: AGPL-3.0-only
# Called from rc.local on a new private QEMU disk only.
set -eu
export PATH=/bin:/sbin:/usr/bin:/usr/sbin LC_ALL=C
umask 077
trap 'echo "Installation aborted. Discard this VM disk."; poweroff' EXIT
medium=fcbsd
user=freecomputation
printf '\nfcbsd live VM. Type install or install --custom.\nfcbsd> '
IFS= read -r command
case "$command" in
install) ;;
'install --custom')
    printf 'Disk label and hostname [fcbsd] > '
    IFS= read -r name
    medium=${name:-$medium}
    printf 'User [freecomputation] > '
    IFS= read -r name
    user=${name:-$user}
    ;;
*) exit 1 ;;
esac
for name in "$medium" "$user"; do
    case "$name" in
    ''|[!a-z]*|*[!a-z0-9-]*|*-) exit 1 ;;
    esac
    test "${#name}" -le 15
done
if id "$user" >/dev/null 2>&1; then exit 1; fi
test -f /etc/fcbsd-live.sh
if [ "$medium" != fcbsd ]; then
    disklabel wd0 >/tmp/oldlabel
    sed "s/^label:.*/label: $medium/" /tmp/oldlabel >/tmp/newlabel
    disklabel -R wd0 /tmp/newlabel
fi
disklabel wd0 | grep "^label: $medium$"
echo "hostname=$medium" >>/etc/rc.conf
secret=$(openssl rand -hex 12)
admin=$(openssl rand -hex 12)
test "${#secret}" -eq 24 && test "${#admin}" -eq 24 || exit 1
hash=$(printf '%s\n' "$secret" | pwhash -b 10)
root_hash=$(printf '%s\n' "$admin" | pwhash -b 10)
test -n "$hash" && test -n "$root_hash" || exit 1
usermod -p "$root_hash" root
# useradd would otherwise create the shared parent under umask 077.
mkdir -p /home
chmod 0755 /home
useradd -m -G wheel -s /bin/sh -p "$hash" "$user"
home=/home/$user
mkdir -p "$home/GNUstep/Defaults"
cp /etc/fcbsd-wmaker "$home/GNUstep/Defaults/WindowMaker"
printf '%s\n' 'exec /usr/pkg/bin/wmaker' >"$home/.xinitrc"
chown -R "$user" "$home/GNUstep" "$home/.xinitrc"
id "$user"
su - "$user" -c 'test "$PWD" = "$HOME" && test -r GNUstep/Defaults/WindowMaker && test -r /usr/share/fcbsd/fcbsd.png'
mv /etc/rc.before-live /etc/rc.local
rm -f /etc/fcbsd-live.sh /etc/fcbsd-wmaker /etc/guest.sh
sync
echo "Installed $medium. Record these unique local passwords before closing."
echo "$user $secret"
echo "root $admin"
echo 'fcbsd INSTALL OK'
trap - EXIT
poweroff
