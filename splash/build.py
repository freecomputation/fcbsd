# SPDX-License-Identifier: AGPL-3.0-only
"""Build a private copy of the NetBSD 11.1 BIOS loader on x86-64 Linux."""
import pathlib
import shutil
import subprocess
import sys

from PIL import Image

HERE = pathlib.Path(__file__).resolve().parent


def planes():
    with Image.open(HERE / "fcbsd-preview.gif") as preview:
        logo = preview.convert("L").crop((573, 365, 1099, 517))
    logo = logo.resize((256, 74), Image.Resampling.LANCZOS)
    return b"".join(logo.point([255 if i >> bit & 1 else 0
                                for i in range(256)], "1").tobytes()
                    for bit in range(4, 8))


def build(work, out):
    src = work / "usr/src/sys"
    # Mirror just the path to stand. Keep object files outside the baseline.
    out.mkdir()
    dst = out / "sys"
    for name in ("arch", "i386", "stand"):
        dst.mkdir()
        for item in src.iterdir():
            if item.name != name:
                (dst / item.name).symlink_to(item)
        src, dst = src / name, dst / name
    shutil.copytree(src, dst, symlinks=True)
    boot = dst / "boot/biosboot"
    for name in ("show.S", "activity.c"):
        shutil.copyfile(HERE / name, boot / name)
    (boot / "logo.bin").write_bytes(planes())
    makefile = boot.parent / "Makefile.boot"
    rules = makefile.read_text()
    anchor = "SRCS= ${SOURCES}\n"
    if rules.count(anchor) != 1:
        raise ValueError("unexpected NetBSD BIOS makefile")
    makefile.write_text(rules.replace(anchor, anchor +
        "SRCS+= show.S activity.c\n"
        "LDFLAGS+= -Wl,--wrap=twiddle,--wrap=exec_netbsd\n"))

    # Freestanding 32-bit x86 code, no host libc or runtime startup.
    cc = ("gcc -fno-pie -no-pie -fno-stack-protector -Ulinux -U__linux__ "
          "-D__NetBSD__ -Wl,--build-id=none")
    subprocess.run([work / "tools/bin/nbmake-amd64", "-j4", "CC=" + cc,
                    "MKGCC=no", "MKLLVM=no", "HAVE_GCC=14", "USETOOLS=yes",
                    "all"], cwd=boot, check=True)
    shutil.copyfile(boot / "boot", out / "boot")


if __name__ == "__main__":
    build(*(pathlib.Path(arg).resolve() for arg in sys.argv[1:]))
