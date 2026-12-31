# fcbsd USB bring-up

Target the Libreboot X200 with one USB mass-storage device and one disposable internal SATA disk. Keep the VM installer separate. A USB boot must select sd0a explicitly. The installed system uses wd0a. No firmware writes, networking, or automatic disk writes.

Use an MBR, NetBSD disklabel and FFSv1 so both the native loader and a GRUB payload with part_msdos, ufs1 and bsd can read the kernel. Test with QEMU EHCI mass storage and an independent AHCI disk. Check cancellation, refusal of unsafe targets, payload integrity, offline installation, clean shutdown and a cold boot without the stick. An emulated CD supplying GRUB cannot validate the actual Libreboot payload.
