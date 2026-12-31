# FCBSD · Free Computation BSD

*Freedom through reciprocity.*

FCBSD is an independent project to build a NetBSD-derived desktop system for amd64. The first goal is a reproducible installation that boots into Window Maker, connects to Wi-Fi after a reboot, and includes the tools to rebuild the system.

**Status — baseline development.** The [build and test guide](baseline/README.md) tracks the unmodified NetBSD 11.1/amd64 baseline. The [live VM installer](installer/README.md) creates a console system with `install` or `install --custom`. It stages the [white emblem wallpaper](desktop/fcbsd.png) for Window Maker. Desktop packages and physical installation are still pending.

## FCBSD boot

The [animated BIOS splash](splash/README.md) tracks kernel reads in the live VM loader. It has no skip key or fixed play time. NetBSD diagnostics remain on the serial console.

## First milestone

1. Pin a NetBSD source revision and document how to build and boot an unmodified baseline in a VM.
2. Keep FCBSD changes separate from the baseline so each change can be reviewed, tested, and reapplied after upstream updates.
3. Package the desktop and development tools with pkgsrc. Test a fresh installation and a reboot.
4. Test networking on physical hardware and publish the adapter model, firmware version, test procedure, results, and known limits.

## Related experiments

- [netbsd-cs](https://github.com/freecomputation/netbsd-cs) explores a Window Maker desktop on NetBSD.
- [mt7921u](https://github.com/freecomputation/mt7921u) is an experimental USB Wi-Fi driver tested with the NETGEAR A8000 on NetBSD. Those results apply to the standalone driver. FCBSD integration is pending.

## Licensing

Original FCBSD code uses [GNU AGPLv3 only](LICENSE). NetBSD and third-party components retain their own licenses and notices. See the [licensing policy](LICENSING.md) for how to handle new files, patches, and imports.
