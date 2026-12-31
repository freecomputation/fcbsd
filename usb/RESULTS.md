# fcbsd USB alpha 1 • 31 December 2026

This development build is for an offline trial on a disposable disk. The installer source is at 166dd8357c4b28afc16b1c33cef7fbed83cef507. The [checksums](SHA256) identify this build only. The gzip archive is 206,674,533 bytes and expands to 806,354,944 bytes. A decompression and byte comparison against the tested image passed.

## VM observations

QEMU 10.0.13, pc machine, Core 2 Duo CPU model, 1 GiB RAM, EHCI mass storage, no NIC. Automated cases used a virtual entropy source. Positive target was a 2 GiB virtual AHCI drive.

| Check | Result |
| --- | --- |
| Direct SeaBIOS boot with local video and no CD or target | USB menu, sd0a root, no wd0 refusal and poweroff prompt |
| GRUB CD reading the USB menu and kernel | sd0a root and exact confirmation prompt |
| Incomplete confirmation via GRUB boot | Cancelled, entire disk digest unchanged |
| No target | Refused and powered off |
| 1 GiB target | Refused, entire disk digest unchanged |
| MBR signature at byte 510 | Refused, entire disk digest unchanged |
| EFI PART marker in the last sector | Refused, entire disk digest unchanged |
| Full installation from USB root using the matching CD kernel | Three sets extracted, both passwords set, success and clean shutdown |
| MBR on the target | Active type 169 at sector 2048, length 4,192,256 sectors |
| New VM without USB, GRUB CD reading the installed disk | Root wd0a, freecomputation login, wheel membership, hostname, desktop preferences, no /fcbsd, su to root and poweroff passed |
| Direct SeaBIOS on a copy of the installed disk, no USB or CD | MBR, FFS bootstrap, fcbsd menu and kernel mounting wd0a through to local login prompt |

The refusal cases use individual signatures, not fully populated filesystems. NetBSD reported a hardware detection warning in QEMU with a VMware backdoor probe failure. This did not prevent USB boot. Tests do not validate actual Libreboot modules, X200 hardware, a complete login through the native BIOS loader, larger disks, entropy availability on the laptop, networking, suspend or graphical sessions. Do not install over a working system.

The additional BIOS check used a scratch copy taken while the separate GRUB test was running. Filesystem checks repaired the scratch copy after interrupted test runs. The original GRUB installation and cold-boot test used the original disk, not that copy. The BIOS trial without a virtual random device printed an early entropy warning and then loaded a seed saved by the prior VM boot. If startup pauses waiting for entropy on real hardware, record the message and do not disable the entropy check.
