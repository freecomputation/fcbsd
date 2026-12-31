# fcbsd · Free Computation BSD

*Freedom through reciprocity.*

fcbsd is a workstation operating system for amd64 computers. Our first hardware target is the **ThinkPad X200 running Libreboot**. Development and testing currently take place in virtual machines. Physical installation on the X200 remains unverified.

## Getting started

The [experimental USB installer](usb/README.md) targets a single disposable, blank internal SATA disk. It uses a separate read-only USB system. Physical X200 validation is still pending. The VM disk images described below are not USB media.

Follow the [VM installation guide](installer/README.md) to build a fresh test disk. The [GRUB menu](grub/README.md) offers normal startup, single-user recovery and verbose hardware diagnostics. Boot messages stay visible.

At the live prompt, type `install` for the disk label and hostname `fcbsd` and the account `freecomputation`. Use `install --custom` to choose your own names. The VM creates a console system and stages the [default wallpaper](desktop/fcbsd.png) and Window Maker preferences. The graphical desktop is still in development.

## Development

We maintain a separate [reference build](baseline/README.md) to compare changes against the upstream system. The NetBSD 11.1 amd64 kernel built from source matched the release kernel’s [test totals](baseline/results/README.md) across 153 cases and booted with 1, 2 and 4 virtual CPUs. The next steps are to test the X200 display, keyboard, storage and networking, then package the desktop and development tools.

The [USB Wi-Fi driver](https://github.com/freecomputation/mt7921u) for the NETGEAR A8000 is a separate experiment. Its hardware results do not establish fcbsd support.

[Linux Communicator (lc)](https://github.com/freecomputation/lc) runs cat, echo, grep, uname and wc through a Linux guest. You can [include the client](lc/README.md) when building the VM image.

## Licensing

Original fcbsd code uses [GNU AGPLv3 only](LICENSE). All imported components retain their own licenses and notices. See the [licensing policy](LICENSING.md) for attribution and redistribution requirements.
