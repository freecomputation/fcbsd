# FCBSD kernel loading screen

![Artwork and indicator preview](fcbsd-preview.gif)

The BIOS loader draws the Freecomputation emblem and five squares while reading the NetBSD kernel. Each loader activity notification checks the BIOS clock. After three ticks, the highlight moves one position. It reverses direction at the ends. This indicates activity, not a percentage. A stalled read leaves the highlight in place. There is no splash delay, countdown or skip key. The NetBSD boot menu and serial diagnostics remain available.

## Build and check

Use the [live VM build](../installer/README.md) on x86-64 Linux with GCC, GNU binutils, Python 3.10+, Pillow 10+ and the baseline host tools. The installer stages the resulting loader as /boot. To build the loader alone, use a fresh output directory.

```sh
python3 splash/build.py "$work" "$work/loader-only"
```

The loader binary is then at $work/loader-only/boot. To test the full live image from the installer build, run the command below in a working directory where splash.log and splash.png can be created.

```sh
python3 splash/test.py "$work/live/live.img"
```

The QEMU test uses a disposable snapshot with throttled reads. It sends Space during the splash, samples VGA with QMP, checks all five positions and reverse motion, compares logo pixels, checks concurrent serial output and waits for the kernel to mount wd0a. The [installer tests](../installer/README.md) cover provisioning and login separately.

## Implementation

The builder copies the i386 stand directory from the pinned [NetBSD 11.1 baseline](../baseline/README.md) into a private build directory and extends its Makefile.boot. The upstream files keep their original notices. No external boot-sector shim is required. No replacement MBR code or hidden disk sectors are used.

GNU ld wraps exec_netbsd and twiddle in the BIOS loader. The renderer enters VGA mode 12h at the start of the load and restores text mode at the kernel handoff or on failure. The display covers loader reads only. Kernel initialization and userland startup continue over serial. This implementation targets the QEMU BIOS and serial configuration. UEFI, graphical boot menus and physical machines have not been tested.

The preview is the approved AI-assisted artwork based on the Freecomputation emblem. Pillow extracts the logo from frame zero as four VGA planes. The BIOS draws the indicators directly. See the repository licensing policy before distributing any combined binaries.
