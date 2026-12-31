# fcbsd USB installer for amd64

[Alpha 1 VM results](RESULTS.md) · [SHA-256 checksums](SHA256)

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

## VM regression tests

Use Python 3.11 or newer with pexpect, QEMU x86 with SeaBIOS, grub-mkimage, grub-script-check, GRUB i386-pc modules and xorriso. Use a temporary filesystem with at least 3 GiB free. Keep the build output including root/netbsd. From the checkout run

```sh
python3 usb/verify.py "$work/usb/fcbsd-amd64-install.img" missing small occupied backup grub install
```

The verifier creates fresh files only. QEMU sees the installer as read-only EHCI USB storage. The grub case reads the USB menu and kernel via a GRUB CD that models the firmware, submits an incomplete confirmation and checks the entire target digest. Other cases use a CD copy of the same kernel for speed, still mounting the USB root. The install case provisions a 2 GiB AHCI disk, shuts down and starts a new QEMU process with the SATA image and a GRUB CD, without USB. Both passwords are generated only for the disposable VM. Never enter personal credentials in these tests.

## First X200 trial

1. Back up anything important and remove the regular internal disk. Fit a disposable blank SATA drive. Disconnect other storage, including SD cards, and connect AC power. Leave networking unplugged.
2. Check the downloaded archive digest against the published checksum. Decompress the .img.gz file with gzip. Write the resulting raw image to a spare USB stick of at least 1 GB using a raw image writer. Verify the selected USB by model and size. Writing the image overwrites the stick.
3. For SeaBIOS, select the USB drive from the boot menu. With a Libreboot GRUB payload, press c for the GRUB prompt and use ls to identify disks. Inspect the candidate partition with ls (hd1,msdos1)/, substituting the actual device. The USB contains /fcbsd/install.sh, /grub/grub.cfg and /netbsd. The installed disk has no /fcbsd directory. Only after identifying the stick, use the following example with the correct partition.

```
set root=(hd1,msdos1)
configfile /grub/grub.cfg
```

4. The firmware GRUB needs MBR, UFS1 and BSD kernel loader support. If it cannot read the filesystem or load knetbsd, stop and record the exact error. Do not flash firmware. If the kernel asks for a root device, stop instead of guessing.
5. Inspect the printed model, serial and sector count. On the first run, press Enter to cancel and confirm that shutdown works. On a later boot, enter the exact confirmation only if the target is the intended spare disk. Choose distinct local passwords. Wait for fcbsd INSTALL OK, press Enter and wait for shutdown before unplugging the stick.
6. Boot the internal disk. For GRUB, identify its partition again and load /grub/grub.cfg from that disk. Log in as freecomputation. Check id, hostname, mount and dmesg. Record the payload version, controller mode, exact boot messages and the result of a second cold boot. Never share passwords or drive serial numbers.
