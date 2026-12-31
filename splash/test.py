# SPDX-License-Identifier: AGPL-3.0-only
"""Check the BIOS animation and the serial handoff on a disposable snapshot."""
import json
import pathlib
import os
import select
import subprocess
import sys
import tempfile
import time
from PIL import Image


def run(disk, skip, tmp):
    os.mkfifo(tmp / "serial.in")
    os.mkfifo(tmp / "serial.out")
    serial = os.open(tmp / "serial.in", os.O_RDWR)
    log = tmp / "serial"
    frame = tmp / "frame.ppm"
    with subprocess.Popen([
        "qemu-system-x86_64", "-machine", "pc,vmport=off", "-accel", "tcg",
        "-m", "1024", "-vga", "std", "-display", "none", "-no-reboot",
        "-nic", "none", "-snapshot", "-serial", f"pipe:{log}", "-monitor", "none",
        "-qmp", "stdio", "-S",
        "-object", "rng-random,filename=/dev/urandom,id=rng0",
        "-device", "virtio-rng-pci,rng=rng0",
        "-drive", f"file={disk},format=raw,if=ide,index=0"
    ], stdin=subprocess.PIPE, stdout=subprocess.PIPE) as vm:
        try:
            with open(str(log)+".out", "rb", buffering=0) as output:
                until = time.monotonic() + 120
                stream = vm.stdout
                json.loads(stream.readline())

                def command(name, **args):
                    vm.stdin.write(json.dumps(dict(execute=name, arguments=args)).encode() + b"\n")
                    vm.stdin.flush()
                    while True:
                        reply = json.loads(stream.readline())
                        if "error" in reply:
                            raise RuntimeError(reply)
                        if "return" in reply:
                            return

                command("qmp_capabilities")
                command("cont")
                seen = []
                logo = None
                while time.monotonic() < until:
                    command("stop")
                    command("screendump", filename=str(frame))
                    with Image.open(frame) as im:
                        if im.size == (640, 480):
                            values = [im.getpixel((284+16*i, 318))[0] for i in range(5)]
                            if max(values) > 200 and values.count(max(values)) == 1:
                                index = values.index(max(values))
                                region = im.crop((192, 188, 448, 262))
                                if logo is None:
                                    logo = region.tobytes()
                                    im.save("skip.png" if skip else "splash.png")
                                if region.tobytes() != logo or not region.getbbox():
                                    raise RuntimeError("missing or unstable logo")
                                if not seen or index != seen[-1]:
                                    seen.append(index)
                                    if skip and len(seen) == 1:
                                        command("cont")
                                        command("send-key", keys=[dict(type="qcode", data="spc")])
                                        command("stop")
                        elif seen:
                            command("cont")
                            break
                    command("cont")
                    time.sleep(.025)
                print("VGA", seen, flush=True)
                if seen != ([0] if skip else [0, 1, 2, 3, 4, 3, 2, 1]):
                    raise RuntimeError("unexpected indicator sequence")
                until = time.monotonic() + 1200
                data = bytearray()
                sent = False
                while time.monotonic() < until:
                    if vm.poll() is not None and not select.select([output], [], [], 0)[0]:
                        break
                    if select.select([output], [], [], 1)[0]:
                        chunk = output.read(65536)
                        if not chunk:
                            break
                        data.extend(chunk)
                        log.write_bytes(data)
                        if not sent and b"login: " in data:
                            os.write(serial, b"root\r")
                            time.sleep(5)
                            os.write(serial, b"uname -sr; poweroff\r")
                            sent = True
                log.write_bytes(data)
                if not sent:
                    raise RuntimeError("no login")
                if vm.wait(180):
                    raise RuntimeError("VM error")
                for token in (b"NetBSD 11.1 (GENERIC)", b"root on wd0a",
                              b"NetBSD 11.1", b"syncing disks... done", b"entering state S5"):
                    if token not in log.read_bytes():
                        raise RuntimeError(token)
                print("PASS login and poweroff", flush=True)
        finally:
            if vm.poll() is None:
                vm.kill()
            os.close(serial)
            if log.exists():
                pathlib.Path("skip.log" if skip else "splash.log").write_bytes(log.read_bytes())


if __name__ == "__main__":
    for skip in (False, True):
        with tempfile.TemporaryDirectory() as folder:
            run(sys.argv[1], skip, pathlib.Path(folder))
