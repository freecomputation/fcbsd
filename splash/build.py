# SPDX-License-Identifier: AGPL-3.0-only
"""Build a new BIOS test disk from a fresh baseline image."""
import pathlib
import shutil
import subprocess
import sys
import tempfile
from PIL import Image

HERE = pathlib.Path(__file__).resolve().parent


def assemble(name, address):
    with tempfile.TemporaryDirectory() as tmp:
        obj = pathlib.Path(tmp) / "boot.o"
        out = obj.with_suffix(".bin")
        subprocess.run(["as", "--32", "-o", obj, HERE / (name + ".S")], check=True)
        subprocess.run(["ld", "-m", "elf_i386", "-Ttext", address,
                        "--oformat", "binary", "-o", out, obj], check=True)
        return out.read_bytes()


def planes():
    with Image.open(HERE / "fcbsd-preview.gif") as preview:
        logo = preview.convert("L").crop((573, 365, 1099, 517))
    logo = logo.resize((256, 74), Image.Resampling.LANCZOS)
    return b"".join(logo.point([255 if i >> bit & 1 else 0
                                for i in range(256)], "1").tobytes()
                    for bit in range(4, 8))


def build(src, dest):
    with open(src, "rb") as disk:
        head = disk.read(63 * 512)
        if (head[:4] != bytes.fromhex("eb3c904e") or len(head) != 63 * 512 or head[510:512] != b"\x55\xaa"
                or head[446] != 128 or head[450] != 169
                or int.from_bytes(head[454:458], "little") != 63
                or any(head[462:510]) or any(head[32*512:])):
            raise ValueError("expected a fresh baseline disk with free LBAs 32-62")
        boot = assemble("boot", "0x600")
        show = assemble("show", "0x7e00")
        payload = head[:512] + show.ljust(512, b"\0") + planes()
        if len(boot) > 440 or len(show) > 512 or len(payload) > 31*512:
            raise ValueError("splash exceeds reserved space")
        with open(dest, "xb") as image:
            image.write(boot + head[len(boot):32*512])
            image.write(payload.ljust(31*512, b"\0"))
            shutil.copyfileobj(disk, image, 1024*1024)


if __name__ == "__main__":
    build(*sys.argv[1:])
