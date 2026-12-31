# fcbsd boot menu

The target is a ThinkPad X200 with a Libreboot GRUB payload, local keyboard and display, and an internal SATA disk. A five-second text menu starts fcbsd automatically. Use the arrow keys and Enter to choose single-user recovery or verbose hardware diagnostics. There is no splash screen.

## Boot paths

The disk contains /grub/grub.cfg. The local entry uses the console selected by the kernel. The VM harness starts a small GRUB test CD that selects the first MBR partition on the first hard disk, reads the same configuration and requests com0 at 115200 baud. The CD contains GRUB, not the operating system. Both paths use knetbsd to load /netbsd from FFS and set the root device to wd0a. See [GNU GRUB's manual](https://www.gnu.org/software/grub/manual/grub/grub.html) for the loader interface.

The disk also includes a matching /boot.cfg for the standard BIOS loader with a local console. Keep diagnostics and kernel identity intact for troubleshooting.

## X200 validation

This is an internal-disk layout for VM tests, not a USB installer. The virtual CPU model and GRUB CD do not reproduce Libreboot firmware or the X200 chipset. No firmware or physical disk is modified by the build.

Before attempting a hardware test, identify the existing payload and check whether it can read the partition and load the BSD kernel. Its GRUB build needs the partition parser, ufs1 and bsd support. Availability and configuration discovery depend on the installed firmware. See the [Libreboot GRUB notes](https://libreboot.org/docs/linux/grub_cbfs.html). Do not change firmware for a VM test.

For a matching disposable test disk, at the GRUB prompt inspect the disk list with `ls`. If the correct partition is (hd0,msdos1), inspect it with `ls (hd0,msdos1)/`. Only when both the kernel and the fcbsd configuration are present and this is the intended first SATA disk, select the root and read its menu.

```
set root=(hd0,msdos1)
configfile /grub/grub.cfg
```

Before declaring hardware support, record the firmware version, display mode, keyboard response, SATA device name, boot logs, root mount, and a second cold boot. Test wireless and suspend separately.
