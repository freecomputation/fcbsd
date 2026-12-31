# lc — Linux Communicator

[Linux Communicator](https://github.com/freecomputation/lc) runs cat, echo, grep, uname and wc from a BSD terminal through an already running Linux guest.

## Include the client

Follow the [installer guide](../installer/README.md). With a local checkout of [lc](https://github.com/freecomputation/lc) in ~/src/lc, use this command in place of the normal build step.

```sh
FCBSD_LC_DIR="$HOME/src/lc" sh installer/build.sh "$work" "$work/pristine" "$work/live"
```

The build copies the client to /usr/local/bin/lc and its license to /usr/share/fcbsd/lc/LICENSE. The build directory contains lc.sha256. No Linux guest, SSH keys or network configuration are added. The installer remains offline.

## Test on an isolated link

After installation, connect only the two test VMs using a private virtual network. Follow the [guest and SSH configuration instructions](https://github.com/freecomputation/lc#set-up-a-private-test-guest) in the lc repository. As an ordinary user, run

```sh
lc list
lc run uname -s
printf 'one\ntwo\n' | lc run wc -l
printf 'a.b\naxb\n' | lc run grep -F 'a.b'
```

Expect the command list, Linux, 2 and a.b. To check the full connection, run `sh tests/smoke.sh` from the lc checkout on the BSD machine.

## Installed image test

We built the optional image, booted it through the fcbsd GRUB menu on a QEMU Core 2 Duo CPU model and entered `install`. The VM powered off after creating the fcbsd disk label, hostname and freecomputation account. On cold boot, the installer hook was gone. The ordinary user resolved `lc` to /usr/local/bin/lc and its SHA-256 matched the checkout. The test media supplied a temporary SSH identity and the smoke script only after installation. No replacement client was copied to the guest.

A second QEMU VM ran the [Linux helper with fixed-string grep](https://github.com/freecomputation/lc/commit/31b5ebf9edc68a49297d05c464de65dbad9ceba6). We connected the two virtual network adapters through a private socket pair, with no host port or external route. The fcbsd side used wm0 at 192.0.2.1/30 and Linux used eth0 at 192.0.2.2/30. The Linux SSH server forced the helper to run as an unprivileged user.

The installed client passed the Linux identity check, line counting, a byte-for-byte 1 MiB round trip, literal arguments, separate diagnostics and exit status, and fixed-string filters. A pattern starting with a dash worked. No match returned status 1 with empty output and diagnostics.

Guest startup, interruption and restart tests, graphical programs and physical X200 performance measurements remain open.
