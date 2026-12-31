# FCBSD live VM installer

This prototype installs into a **new private VM image**. It uses the NetBSD 11.1 amd64 baseline and the [FCBSD GRUB menu](../grub/README.md). It has no physical-disk selection or USB installer. Do not deploy these development images or run them on a network. The unconfigured template inherits a passwordless root account from the test baseline.

## Build and launch

Follow the [baseline guide](../baseline/README.md) through the host tools build. Use an x86-64 Linux host with Python 3, QEMU with SeaBIOS, grub-mkimage, grub-script-check, GRUB i386-pc modules and xorriso. Use fresh directory and file names. The example uses the official kernel. To use a local GENERIC build change the last argument of the first command to source.

```sh
sh baseline/image.sh "$work" pristine control
sh installer/build.sh "$work" "$work/pristine" "$work/live"
sh installer/run.sh "$work/live/live.img" "$work/my-fcbsd.img"
```

To include the optional [Linux Communicator client](../lc/README.md), set `FCBSD_LC_DIR` to the path of a local lc checkout for the build command. The default image omits the client.

The launcher creates a private copy before starting QEMU. It refuses existing targets. Boot messages, the installer and login appear in the terminal that started QEMU. The default is a serial console with no graphical window.

At the live prompt type a single command.

| Command | NetBSD disk pack label and hostname | Local account |
| --- | --- | --- |
| `install` | fcbsd | freecomputation |
| `install --custom` | prompt | prompt |

Custom names start with a lowercase letter, use lowercase ASCII letters, digits or interior hyphens and have a maximum length of 15 characters. Enter accepts a default. The live script provisions the running copy, creates a wheel user, sets independent random passwords for that user and root, and removes the setup hook. Record the passwords shown on the private console. Avoid recording that session. Change passwords after login. On a failed install, discard the incomplete copy and retry with a new filename.

After a successful shutdown, boot the installed disk with the same GRUB test CD. The small CD stands in for the firmware payload.

```sh
qemu-system-x86_64 -machine pc,vmport=off -cpu core2duo -boot d -cdrom "$work/live/vm-grub/grub.iso" \
  -m 1024 -nic none -display none -serial stdio \
  -monitor none -drive file="$work/my-fcbsd.img",format=raw,if=ide \
  -object rng-random,filename=/dev/urandom,id=rng0 -device virtio-rng-pci,rng=rng0
```

The current guest is console-only. The installer stages the approved [white emblem wallpaper](../desktop/fcbsd.png), derived from the Freecomputation emblem with AI assistance, under /usr/share/fcbsd and sets the user's Window Maker WorkspaceBack and .xinitrc. The X sets and Window Maker package remain separate desktop work.

## Automated VM tests

Run these from the repository root with the same QEMU setup used for the installer. The verifier creates a temporary disk, drives the serial console, checks for a clean shutdown, then cold-boots the installed disk through GRUB and signs in as the ordinary user. It keeps the generated passwords in memory and deletes the temporary disk on exit. Allow at least 800 MiB in TMPDIR.

For a standard build, run

```sh
python3 installer/verify.py "$work/live/live.img"
```

For a build with the optional lc client, pass its source file. Add `--custom` to exercise the alternate names labbsd and tester.

```sh
python3 installer/verify.py "$work/live/live.img" --lc "$HOME/src/lc/lc"
python3 installer/verify.py "$work/live/live.img" --custom --lc "$HOME/src/lc/lc"
```

The offline checks cover the disk label, hostname, user, removal of the live installer, wallpaper checksum and Window Maker preferences. For an lc image they also check the installed path, checksum, license, lack of preconfigured user keys and the SSH failure status with no guest. See the [paired VM test](../lc/README.md) for the networked checks.

## Manual smoke tests

1. Start with a new target using the commands above. Enter `install` with no arguments. Check for `label: fcbsd`, an ID line for freecomputation in wheel, `FCBSD INSTALL OK` and ACPI S5 shutdown.
2. Boot that disk directly without the template. Expect the login prompt instead of the setup prompt. Log in with the newly issued user password and run the checks below. The hostname should be fcbsd, and the SHA-256 must equal the repository copy.
3. Repeat with a second target. Enter `install --custom`, then `labbsd` and `tester`. Check the selected label, account and shutdown. Reusing either existing target with run.sh must fail before QEMU starts.

```sh
id
hostname
cat "$HOME/GNUstep/Defaults/WindowMaker"
sha256 -q /usr/share/fcbsd/fcbsd.png
test ! -e /etc/fcbsd-live.sh && echo setup-removed
```
