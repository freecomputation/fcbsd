# NetBSD 11.1 amd64 baseline

The control uses the official GENERIC kernel. The candidate uses GENERIC built from the unmodified release source. Both use the same NetBSD release userland and tests. The only guest customizations are the boot, startup and test configuration. No FCBSD kernel patches or Wi-Fi drivers are included.

## Build on Linux

Use an unprivileged account and a new work directory on a case-sensitive filesystem. Allow at least 18 GiB free and avoid spaces in paths. The host needs a C and C++ toolchain, GNU make, binutils, curl, GNU tar, gzip, xz, coreutils and a POSIX shell. VM tests also need QEMU x86 system emulation with SeaBIOS and user networking. Run from the repository root.

```sh
work="$HOME/fcbsd-11.1"
JOBS=4 sh baseline/build.sh "$work" >build.log 2>&1
```

Check the exit status and the end of build.log before proceeding. The build compiles NetBSD host tools, cross compiler and kernel. It does not rebuild userland. The kernel is at `$work/kernels/GENERIC/netbsd`.

## Inputs

The pin is the [11.1 release source](https://cdn.netbsd.org/pub/NetBSD/NetBSD-11.1/source/sets/) (CVS tag `netbsd-11-1-RELEASE`) with exact archive hashes in [SHA512.src](SHA512.src). The [amd64 release sets](https://cdn.netbsd.org/pub/NetBSD/NetBSD-11.1/amd64/binary/sets/) are pinned in [SHA512.bin](SHA512.bin). The hashes check file integrity against the recorded release manifests. This does not independently authenticate the initial manifests or guarantee byte-identical compiler output.

## Validation status

The eight input archives matched their SHA-512 digests. The [validation results](results/README.md) include serial transcripts and the checks performed.

## Run the VM checks

After a successful build, run these commands from the same checkout. Each image command needs a fresh subdirectory name. Save the log files before deleting the work directory.

```sh
set -e
for kind in control source; do
    sh baseline/image.sh "$work" "$kind" "$kind"
    sh baseline/run.sh "$work/$kind" 1 WRITE
    sh baseline/regress.sh "$work/$kind"
    sh baseline/run.sh "$work/$kind" 2 PERSIST
done
sh baseline/run.sh "$work/source" 4 PERSIST
sh baseline/compare.sh "$work/control" "$work/control/root/netbsd" \
    "$work/source" "$work/kernels/GENERIC/netbsd"
```

The builder creates a raw, BIOS-bootable FFS disk using the NetBSD host tools. The first boot runs tests and writes a file with a saved digest. A new QEMU process boots the same disk, checks the digest, and shuts down. The host checks the serial transcript, including CPU count, the on-disk kernel digest, the expected phase, and ACPI poweroff.

**Use the image only in an isolated test VM.** The console has a passwordless root account for automation. The VM uses QEMU TCG and restricted user networking without port forwarding. The test covers a DHCP lease and an on-link route over emulated Ethernet, plus local ICMP and TCP. It cannot establish Internet connectivity or physical Wi-Fi support. The disk is disposable and has no swap partition.

## Bring-up notes

The release control reached multiuser login on a raw disk. The first test mistakenly required a default route even though restricted QEMU DHCP supplied a lease without that route. The harness now checks the selected interface for an on-link address. A nonzero script exit or absent completion marker is a failure.

The control originally lacked ptyfs and reported eight unexpected pseudo-terminal failures. With ptyfs, kernfs and procfs mounted, the same system-call group reported 92 passes, 20 expected failures, one skip and zero unexpected failures. NetBSD marks known issues such as kern/59056 in the report. Expected failures and skips are separate from passes.

Run the guests sequentially. On a heavily loaded host a 30-second DHCP timeout was too short during a two-CPU boot. The current harness allows 120 seconds and uses single-threaded TCG with one CPU and multithreaded TCG for SMP.
