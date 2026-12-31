# lc — Linux Communicator

[Linux Communicator](https://github.com/freecomputation/lc) runs cat, echo, uname and wc from a BSD terminal through an already running Linux guest.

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
```

Expect the command list, Linux and 2. To check the full connection, run `sh tests/smoke.sh` from the lc checkout on the BSD machine.

We tested [the first client](https://github.com/freecomputation/lc/commit/18a745a0666eccd3cffd77bafbf448679ff97760) as freecomputation on an installed FCBSD VM. A second QEMU VM ran the Linux helper under a dedicated unprivileged account. The VMs shared a private socket connection. The test checked Linux identity, line counting, a 1 MiB binary round trip, literal arguments, diagnostics and exit status. The client was copied into the test VM separately. The optional installer build was checked by comparing the staged client with its source.

Guest startup, interruption and restart tests, graphical programs and physical X200 performance measurements remain open.
