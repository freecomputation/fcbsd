# fcbsd USB installer for amd64

Experimental. Keep the X200's everyday disk physically disconnected. Use a disposable blank SATA disk. Even a disk without a partition table may contain data. This installer has no recovery or dual-boot mode.

## Build on Linux

Prepare the 11.1 sets, sources and host tools using the [baseline guide](../baseline/README.md). From the repository root, with the same work variable and a fresh output path, run

```sh
sh usb/build.sh "$work" "$work/usb"
```

This checks the three pinned SHA-512 digests, recompresses the release tar streams with gzip for installation, and creates fcbsd-amd64-install.img. The installer runs its own startup script with a read-only root, a locked root account, temporary storage in RAM and no network configuration. The internal system receives the upstream GENERIC kernel, base and etc sets, fcbsd boot menus, wallpaper and Window Maker preferences. This is a console workstation. X and Window Maker are separate work.

## Disk handling

Only one sd0 USB stick and one fixed wd0 ATA target are supported. The root must be sd0a. The installer checks the first and last MiB of the target for zeroes, verifies the installation payload and asks for the exact disk name and sector count before repeating the disk checks. Press Enter at the confirmation to cancel. An existing MBR or GPT stops installation. Do not erase a drive just to bypass this check.

The target must report 512-byte logical sectors and a capacity of 2 GiB through 1 TiB. Installation replaces the partition layout with one active NetBSD MBR slice starting at sector 2048, a disklabel and up to 32 GiB of FFSv1. Remaining space is unallocated. No swap, encryption or firmware changes. The installer asks for root and freecomputation passwords on the local console. Do not interrupt a write. An incomplete installation requires a fresh blank target.

## Provenance

The release inputs come from [NetBSD 11.1 amd64](https://cdn.netbsd.org/pub/NetBSD/NetBSD-11.1/amd64/binary/sets/) with [corresponding source](https://cdn.netbsd.org/pub/NetBSD/NetBSD-11.1/source/sets/) and [source hashes](../baseline/SHA512.src). The base system includes /usr/share/legal/COPYRIGHT. Additional release acknowledgments, the fcbsd license and set hashes are under /fcbsd on USB and /usr/share/fcbsd on the installed disk. GRUB is supplied by the firmware or VM test CD. The USB image carries configuration for GRUB and the native NetBSD BIOS loader.
