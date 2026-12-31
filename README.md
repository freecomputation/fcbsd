# FCBSD · Free Computation BSD

*Freedom through reciprocity.*

FCBSD is a workstation operating system for amd64 computers. Our first hardware target is the **ThinkPad X200 running Libreboot**. Development and testing currently take place in virtual machines. Physical installation on the X200 remains unverified.

## Getting started

Follow the [VM installation guide](installer/README.md) to build a fresh test disk. The [GRUB menu](grub/README.md) offers normal startup, single-user recovery and verbose hardware diagnostics. Boot messages stay visible.

At the live prompt, type `install` for the disk label and hostname `fcbsd` and the account `freecomputation`. Use `install --custom` to choose your own names. The VM creates a console system and stages the [default wallpaper](desktop/fcbsd.png) and Window Maker preferences. The graphical desktop is still in development.

## Development

We maintain a separate [reference build](baseline/README.md) to compare changes against the upstream system. The next steps are to test the X200 display, keyboard, storage and networking, then package the desktop and development tools.

The [USB Wi-Fi driver](https://github.com/freecomputation/mt7921u) for the NETGEAR A8000 is a separate experiment. Its hardware results do not establish FCBSD support.

[Linux Communicator (lc)](https://github.com/freecomputation/lc) is a planned command-line bridge for running Linux applications from BSD systems through a Linux guest. The [integration notes](lc/README.md) describe the first command-line test. This feature is not available in the installer.

## Licensing

Original FCBSD code uses [GNU AGPLv3 only](LICENSE). All imported components retain their own licenses and notices. See the [licensing policy](LICENSING.md) for attribution and redistribution requirements.
