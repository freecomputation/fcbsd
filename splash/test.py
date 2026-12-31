# SPDX-License-Identifier: AGPL-3.0-only
"""Watch real loader reads over serial and sample the simultaneous VGA sweep."""
import json
import pathlib
import subprocess
import sys
import tempfile
import time

from PIL import Image


def test(disk, tmp):
    serial = tmp / "serial.log"
    frame = tmp / "frame.ppm"
    # Limit disk throughput so a fast host also sees a complete sweep.
    with subprocess.Popen([
        "qemu-system-x86_64", "-machine", "pc,vmport=off", "-accel", "tcg",
        "-m", "1024", "-vga", "std", "-display", "none", "-no-reboot",
        "-nic", "none", "-snapshot", "-serial", f"file:{serial}", "-monitor", "none",
        "-qmp", "stdio", "-S",
        "-object", "rng-random,filename=/dev/urandom,id=rng0",
        "-device", "virtio-rng-pci,rng=rng0",
        "-drive", f"file={disk},format=raw,if=ide,index=0,throttling.bps-read=4194304"
    ], stdin=subprocess.PIPE, stdout=subprocess.PIPE) as vm:
        try:
            json.loads(vm.stdout.readline())

            def command(name, **args):
                vm.stdin.write(json.dumps(dict(execute=name, arguments=args)).encode() + b"\n")
                vm.stdin.flush()
                while True:
                    reply = json.loads(vm.stdout.readline())
                    if "error" in reply:
                        raise RuntimeError(reply)
                    if "return" in reply:
                        return

            command("qmp_capabilities")
            command("cont")
            seen = []
            logo = None
            sizes = []
            deadline = time.monotonic() + 600
            while time.monotonic() < deadline:
                command("screendump", filename=str(frame))
                with Image.open(frame) as im:
                    if im.size == (640, 480):
                        values = [im.getpixel((284+16*i, 318))[0] for i in range(5)]
                        if max(values) > 200 and values.count(max(values)) == 1:
                            index = values.index(max(values))
                            region = im.crop((192, 188, 448, 262))
                            if logo is None:
                                logo = region.tobytes()
                                im.save("splash.png")
                                command("send-key", keys=[dict(type="qcode", data="spc")])
                            if region.tobytes() != logo or not region.getbbox():
                                raise RuntimeError("missing or unstable logo")
                            sizes.append(serial.stat().st_size)
                            if not seen or index != seen[-1]:
                                seen.append(index)
                                if len(seen) <= 12:
                                    print("VGA", index, "serial bytes", sizes[-1], flush=True)
                    elif seen:
                        break
                time.sleep(.04)
            if set(seen) != set(range(5)) or len(set(sizes)) < 3:
                raise RuntimeError("missing sweep or concurrent load activity")
            if not any(seen[i-1] > seen[i] for i in range(1, len(seen))):
                raise RuntimeError("missing reverse sweep")
            print("Display handed back after", len(seen), "indicator changes", flush=True)
            while time.monotonic() < deadline:
                if b"root on wd0a" in serial.read_bytes():
                    print("PASS NetBSD mounted root after splash", flush=True)
                    return
                if vm.poll() is not None:
                    break
                time.sleep(1)
            raise RuntimeError("kernel did not mount root")
        finally:
            if vm.poll() is None:
                vm.kill()
            if serial.exists():
                pathlib.Path("splash.log").write_bytes(serial.read_bytes())


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as folder:
        test(sys.argv[1], pathlib.Path(folder))
