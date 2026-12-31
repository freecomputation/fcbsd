# NetBSD 11.1 amd64 validation

Run on 2026-12-31 with QEMU 10.0.13, SeaBIOS, 1 GiB guest RAM, a virtual IDE disk, virtio entropy and an isolated e1000 adapter. Logs start at the kernel banner. Serial carriage returns, trailing whitespace and the private build path are removed.

## Release control

The official GENERIC kernel SHA-256 was `dab2ca37f505ecb3a4834a7eeab3f7c98c0c02021fdd92193bc8c99d4b370a0e`.

| ATF group | Passed | Failed | Expected failures | Skipped |
| --- | ---: | ---: | ---: | ---: |
| Utilities | 29 | 0 | 0 | 0 |
| System calls | 92 | 0 | 20 | 1 |
| POSIX threads | 6 | 0 | 0 | 1 |
| Kernel | 4 | 0 | 0 | 0 |
| Total | 131 | 0 | 20 | 2 |

The [one-CPU boot](control-WRITE-1.txt) reached multiuser login, acquired a DHCP lease, transferred data over TCP loopback and verified a 4 MiB file through gzip. A [two-CPU cold boot](control-PERSIST-2.txt) checked its SHA-256 again. Under single-threaded TCG, the second CPU took several minutes to attach. A [multithreaded two-CPU run](control-multi-PERSIST-2.txt) using a copy of the first boot disk also passed. Both configurations reached ACPI S5.

An earlier 20-minute host timeout interrupted the kernel test group under contention. Only completed runs are counted above. See [bring-up notes](../README.md#bring-up-notes) for other harness failures. This selection of 19 test programs does not cover the full NetBSD suite, Wi-Fi, physical hardware or graphics.

## Source-built GENERIC

The [cross-build](build.txt) took 85 minutes and 40 seconds for the tools and unmodified GENERIC kernel. The kernel SHA-256 was `8f5dc452eaa379afe66ac1cbe52ffe6dc48f83357cb7548914c25fdf9c0818ac`. The guest used the official 11.1 release userland and tests. The serial logs omit the build host identifier.

The [one-CPU run](source-WRITE-1.txt) matched every group total in the control table above. Of 153 cases, 131 passed, 20 were expected failures, 2 were skipped and 0 failed unexpectedly. The [comparison script](../compare.sh) checked the kernel banners and digests, rejected identical control and candidate binaries and compared group totals. It does not compare individual case identities.

The [two-CPU](source-PERSIST-2.txt) and [four-CPU](source-PERSIST-4.txt) cold boots both verified the original file digest, DHCP and TCP loopback. All three boots reached ACPI S5. The multi-CPU runs exercised startup and persistence without repeating ATF. These results establish a VM baseline for future changes. Physical hardware, external connectivity and the graphical desktop remain outside this test.
