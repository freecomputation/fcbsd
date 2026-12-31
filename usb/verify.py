#!/usr/bin/env python3
# SPDX-License-Identifier: AGPL-3.0-only
"""Exercise a real emulated USB stick and separate AHCI target. Requires pexpect."""
from pathlib import Path
import argparse
import hashlib
import secrets
import subprocess
import tempfile
import pexpect
import time

repo = Path(__file__).resolve().parents[1]
parser = argparse.ArgumentParser()
parser.add_argument('image', type=Path)
parser.add_argument('cases', nargs='+', choices=['small','occupied','backup','cancel','missing','install','grub'])
args = parser.parse_args()
image = args.image.resolve(strict=True)
if not image.is_file():
    raise ValueError('expected an installer image file')
start = time.monotonic()


def report(message):
    print(f'{time.monotonic()-start:.1f}s {message}', flush=True)


def digest(path):
    with path.open('rb') as data:
        return hashlib.file_digest(data, 'sha256').digest()


def exercise(directory, case):
    disk = directory / 'sata.raw'
    with disk.open('xb') as f:
        f.truncate(1024**3 if case == 'small' else 2*1024**3)
        if case in ('occupied', 'backup'):
            f.seek(-512, 2) if case == 'backup' else f.seek(510)
            f.write(b'EFI PART' if case == 'backup' else b'\x55\xaa')
    original = digest(disk) if case not in ('install','missing') else None
    base = ['-machine','pc','-cpu','core2duo','-m','1024','-nic','none',
            '-display','none','-serial','stdio','-monitor','none',
            '-object','rng-random,filename=/dev/urandom,id=rng0',
            '-device','virtio-rng-pci,rng=rng0']
    if case != 'missing':
        base += ['-device','ich9-ahci,id=ahci','-drive',
                 f'file={disk},if=none,id=sata,format=raw',
                 '-device','ide-hd,bus=ahci.0,drive=sata']
    usb = ['-device','usb-ehci,id=ehci','-drive',
           f'file={image},if=none,id=stick,format=raw,readonly=on',
           '-device','usb-storage,bus=ehci.0,drive=stick']
    source = directory / 'grub'
    source.mkdir()
    for file in ('build.sh', 'grub.cfg', 'vm.cfg'):
        (source/file).write_bytes((repo/'grub'/file).read_bytes())
    vmcfg = source/'vm.cfg'
    if case == 'grub':
        vmcfg.write_text(vmcfg.read_text().replace('hd0,','hd1,'))
    else:
        # Use a CD kernel for fast negative tests. The root remains the USB.
        vmcfg.write_text('serial --unit=0 --speed=115200\nterminal_input serial\n'
                         'terminal_output serial\nknetbsd --serial=com0,115200 --root=sd0a (cd)/netbsd\nboot\n')
    script = source/'build.sh'
    script.write_text(script.read_text().replace('biosdisk ', 'biosdisk iso9660 '))
    output = directory/'cd'
    subprocess.run(['sh',script,output],check=True)
    iso = output/'grub.iso'
    if case != 'grub':
        kernel = image.parent/'root/netbsd'
        subprocess.run(['xorriso','-as','mkisofs','-o',iso,'-b','grub.img',
                        '-no-emul-boot','-boot-load-size','4','-boot-info-table',
                        '-graft-points',f'grub.img={output}/cd/grub.img',f'netbsd={kernel}'],check=True)
    passwords = [secrets.token_hex(12)+'A!' for _ in range(2)]
    with pexpect.spawn('qemu-system-x86_64',base+usb+['-cdrom',str(iso),'-boot','d'],
                       timeout=900, encoding='utf-8',codec_errors='replace') as vm:
        def send(text):
            vm.send(text+'\r')
        vm.expect_exact('root on sd0a', timeout=240)
        report(case+' USB root')
        if case in ('small','occupied','backup','missing'):
            vm.expect_exact({'missing':'No wd0 target.', 'small':'Supported capacity',
                             'occupied':'Disk edges are not blank.', 'backup':'Disk edges are not blank.'}[case])
        else:
            if vm.expect_exact(['Type ERASE wd0 4194304','Stopped before writing']):
                raise RuntimeError(vm.before[-600:])
            report('confirmed target prompt')
            send('ERASE wd0 4194304' if case=='install' else 'ERASE wd0')
        if case == 'install':
            for name in ['base','etc','kern-GENERIC']:
                if vm.expect_exact(['Extracting '+name,'Incomplete installation','Stopped before writing']):
                    raise RuntimeError(vm.before[-800:])
                report('extracting '+name)
            for account, secret in zip(('root','freecomputation'),passwords):
                if vm.expect_exact(['Choose a password for '+account, 'Incomplete installation', 'Stopped before writing']):
                    raise RuntimeError('Account provisioning failed: '+vm.before[-300:])
                report('setting '+account+' password')
                vm.expect('(?i)new password:')
                send(secret)
                vm.expect('(?i)retype.*password:')
                send(secret)
            vm.expect_exact('fcbsd INSTALL OK')
        else:
            vm.expect_exact('Stopped before writing')
        vm.expect_exact('Press Enter to power off.')
        send('')
        vm.expect(pexpect.EOF)
        vm.close()
        if vm.exitstatus != 0:
            raise RuntimeError('QEMU failed')
    if case != 'install':
        if original is not None and original != digest(disk):
            raise RuntimeError('Target changed')
        report('PASS '+case+' unchanged target')
        return
    report('installation finished')
    installed = directory/'installed'
    subprocess.run(['sh',repo/'grub/build.sh',installed],check=True)
    with pexpect.spawn('qemu-system-x86_64',base+['-cdrom',str(installed/'grub.iso'),'-boot','d'],
                       timeout=600, encoding='utf-8',codec_errors='replace') as vm:
        vm.expect_exact('root on wd0a')
        vm.expect_exact('login:')
        vm.send('freecomputation\r')
        vm.expect_exact('Password:')
        vm.send(passwords[1]+'\r')
        vm.expect_exact('$ ')
        vm.send('id; hostname; test -r GNUstep/Defaults/WindowMaker && test ! -e /fcbsd && echo COLD-\'\'OK\r')
        vm.expect_exact('uid=')
        vm.expect_exact('wheel')
        vm.expect_exact('fcbsd')
        vm.expect_exact('COLD-OK')
        vm.send('su -\r')
        vm.expect_exact('Password:')
        vm.send(passwords[0]+'\r')
        vm.expect_exact('# ')
        vm.send('poweroff\r')
        vm.expect(pexpect.EOF)
        vm.close()
        if vm.exitstatus != 0:
            raise RuntimeError('QEMU failed')
    report('PASS cold boot without USB, user and root credentials')


for case in args.cases:
    with tempfile.TemporaryDirectory() as tmp:
        exercise(Path(tmp),case)
