# FCBSD BIOS splash

![Approved animation preview](fcbsd-preview.gif)

Build a variant of a **fresh, unbooted** NetBSD 11.1 amd64 [baseline](../baseline/README.md) disk. Leave the upstream control image unchanged. Use Linux, GNU binutils for x86, Python 3.10+, Pillow 10+ and QEMU with SeaBIOS and standard VGA.

```sh
python3 splash/build.py "$work/control/disk.img" "$work/fcbsd.img"
python3 splash/test.py "$work/fcbsd.img"
```

To watch the animation, run with a graphical QEMU display and keep the terminal open for the NetBSD serial console.

```sh
qemu-system-x86_64 -machine pc,vmport=off -m 1024 -vga std -nic none \
  -snapshot -serial stdio -monitor none -drive file="$work/fcbsd.img",format=raw,if=ide
```

This test disk retains the baseline's passwordless root. Keep it offline. For a VM with a new user and local passwords, use the [installer](../installer/README.md).

## Boot sequence

The builder validates the expected bootxx prefix, MBR signature, single active NetBSD partition at sector 63 and empty sectors 32–62. It refuses existing destinations. It saves the original first sector at LBA 32, places the renderer at 33 and four VGA bitplanes from 34 onward. It preserves the original disk label and the partition contents. Never apply it to physical disks, GPT or UEFI images.

The first stage relocates to 0x600, reads the reserved area via BIOS extended disk services and calls the renderer. Its first four bytes must match the saved NetBSD boot sector for bootxx's sector-zero check. The second stage uses VGA mode 12h, a 256 × 74 monochrome logo and a five-square sweep timed by BIOS ticks. A local key skips the sweep. The renderer returns to text mode and chains to the saved boot sector.

This is a fixed pre-loader animation of about 1.3 seconds. NetBSD startup messages remain on serial. The preview is the approved AI-assisted artwork derived from the project emblem. Pillow converts its first frame into planar logo data at build time. The BIOS draws the indicators directly.

The test takes disposable snapshots, samples VGA through QMP, checks the logo stays fixed, checks the normal sweep and Space skip, then checks serial login, root mount and shutdown. Run it in a scratch directory for the PNG captures and logs. The live installer has a different prompt and is tested separately.
