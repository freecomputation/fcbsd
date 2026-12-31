# NetBSD 11.1 amd64 baseline

The control uses the official GENERIC kernel. The candidate uses GENERIC built from the unmodified release source. Both use the same NetBSD release userland and tests. The only guest customizations are the boot, startup and test configuration. No FCBSD kernel patches or Wi-Fi drivers are included.

## Build on Linux

Use an unprivileged account and a new work directory on a case-sensitive filesystem. Allow at least 18 GiB free and avoid spaces in paths. The host needs a C and C++ toolchain, GNU make, curl, GNU tar, gzip, xz, coreutils and a POSIX shell. VM tests also need QEMU x86 system emulation with SeaBIOS and user networking. Run from the repository root.

```sh
work="$HOME/fcbsd-11.1"
JOBS=4 sh baseline/build.sh "$work" >build.log 2>&1
```

Check the exit status and the end of build.log before proceeding. The build compiles NetBSD host tools, cross compiler and kernel. It does not rebuild userland. The kernel is at `$work/kernels/GENERIC/netbsd`.

## Inputs

The pin is the [11.1 release source](https://cdn.netbsd.org/pub/NetBSD/NetBSD-11.1/source/sets/) (CVS tag `netbsd-11-1-RELEASE`) with exact archive hashes in [SHA512.src](SHA512.src). The [amd64 release sets](https://cdn.netbsd.org/pub/NetBSD/NetBSD-11.1/amd64/binary/sets/) are pinned in [SHA512.bin](SHA512.bin). The hashes check file integrity against the recorded release manifests. This does not independently authenticate the initial manifests or guarantee byte-identical compiler output.

## Validation status

The eight input archives matched their SHA-512 digests. VM results are pending.
