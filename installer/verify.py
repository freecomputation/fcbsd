#!/usr/bin/env python3
# SPDX-License-Identifier: AGPL-3.0-only
"""Install a disposable copy and cold-boot it without logging credentials."""
import argparse
from contextlib import contextmanager
from hashlib import sha256
import os
from pathlib import Path
import re
import select
import subprocess
import tempfile
import time

HERE = Path(__file__).resolve().parent


@contextmanager
def console(command):
    with subprocess.Popen(command, stdin=subprocess.PIPE, stdout=subprocess.PIPE) as vm:
        try:
            yield Console(vm)
        finally:
            if vm.poll() is None:
                vm.kill()


class Console:
    def __init__(self, vm):
        self.vm = vm
        self.pending = b''

    def expect(self, marker, timeout=900):
        end = time.monotonic() + timeout
        while marker not in self.pending:
            if b'Installation aborted' in self.pending or b'Login incorrect' in self.pending:
                raise RuntimeError('installation or login failed')
            if time.monotonic() > end:
                raise TimeoutError(f'waiting for {marker!r}')
            if select.select([self.vm.stdout], [], [], 1)[0]:
                chunk = os.read(self.vm.stdout.fileno(), 65536)
                if not chunk:
                    raise RuntimeError(f'console closed before {marker!r}')
                self.pending += chunk
        before, _, self.pending = self.pending.partition(marker)
        return before

    def send(self, line):
        self.vm.stdin.write(line + b'\r')
        self.vm.stdin.flush()


def verify(image, disk, custom, lc):
    host, user = (b'labbsd', b'tester') if custom else (b'fcbsd', b'freecomputation')
    with console(['sh', HERE / 'run.sh', image, disk]) as vm:
        vm.expect(b'fcbsd amd64 - loading the kernel')
        vm.expect(b'fcbsd> ')
        print('PASS GRUB and live prompt', flush=True)
        if custom:
            vm.send(b'install --custom')
            vm.expect(b'hostname [fcbsd] > ')
            vm.send(host)
            vm.expect(b'User [freecomputation] > ')
            vm.send(user)
        else:
            vm.send(b'install')
        report = vm.expect(b'fcbsd INSTALL OK')
        if b'label: ' + host + b'\r' not in report:
            raise RuntimeError('wrong disk label')
        match = re.search(b'\n' + user + rb' ([0-9a-f]{24})\r', report)
        if not match:
            raise RuntimeError('missing user credential')
        password = match[1]
        vm.expect(b'entering state S5')
        if vm.vm.wait(timeout=60):
            raise RuntimeError('installer shutdown failed')
        print('PASS installation, label and shutdown', flush=True)

    iso = image.parent / 'vm-grub/grub.iso'
    with console(['qemu-system-x86_64', '-machine', 'pc,vmport=off', '-cpu', 'core2duo',
                  '-accel', 'tcg', '-boot', 'd', '-cdrom', iso, '-m', '1024',
                  '-nic', 'none', '-display', 'none', '-serial', 'stdio', '-monitor', 'none',
                  '-object', 'rng-random,filename=/dev/urandom,id=rng0',
                  '-device', 'virtio-rng-pci,rng=rng0', '-snapshot',
                  '-drive', f'file={disk},format=raw,if=ide,index=0']) as vm:
        vm.expect(b'fcbsd/amd64 (' + host + b')')
        vm.expect(b'login: ')
        vm.send(user)
        vm.expect(b'Password:')
        vm.send(password)
        vm.expect(b'$ ', 120)
        print('PASS cold boot and user login', flush=True)
        wallpaper = sha256((HERE.parent / 'desktop/fcbsd.png').read_bytes()).hexdigest()
        checks = [
            'test "$(id -un)" = ' + user.decode(),
            'test "$(hostname)" = ' + host.decode(),
            'test ! -e /etc/fcbsd-live.sh',
            'grep -q WorkspaceBack GNUstep/Defaults/WindowMaker',
            'test "$(sha256 -q /usr/share/fcbsd/fcbsd.png)" = ' + wallpaper,
        ]
        if lc:
            digest = sha256(lc.read_bytes()).hexdigest()
            checks.extend([
                'test "$(command -v lc)" = /usr/local/bin/lc',
                'test "$(sha256 -q /usr/local/bin/lc)" = ' + digest,
                'test -r /usr/share/fcbsd/lc/LICENSE',
                'test ! -e "$HOME/.ssh"',
                'lc --help >/dev/null',
                'lc run uname -s >/dev/null 2>&1; test "$?" = 255',
            ])
        else:
            checks.append('test ! -e /usr/local/bin/lc')
        for check in checks:
            vm.send(('( ' + check + ' ) && echo PASS || echo FAIL').encode())
            result = vm.expect(b'$ ', 60)
            if b'\nPASS\r' not in result:
                raise RuntimeError('failed check: ' + check)
        print('PASS installed files, identity and client configuration', flush=True)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('image', type=Path)
    parser.add_argument('--custom', action='store_true')
    parser.add_argument('--lc', type=Path, help='expected client file from the lc checkout')
    args = parser.parse_args()
    with tempfile.TemporaryDirectory(prefix='fcbsd-') as tmp:
        verify(args.image.resolve(), Path(tmp) / 'disk.img', args.custom, args.lc)
