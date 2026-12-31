# SPDX-License-Identifier: AGPL-3.0-only
# GNU as, linked at 0x600. Keep the initial disk identity and partition table.
.code16
.global _start
_start:
    # bootxx compares the first four bytes with sector zero on re-entry.
    jmp 1f
    .byte 0x90,0x4e
    .org 0x3e
1:
    cli
    xor %ax,%ax
    mov %ax,%ss
    mov $0x7c00,%sp
    mov %ax,%ds
    mov %ax,%es
    cld
    mov %sp,%si
    mov $0x600,%di
    mov $256,%cx
    rep movsw
    ljmp $0,$relocated
relocated:
    sti
    mov %dl,drive
    mov $packet,%si
    mov $0x42,%ah
    int $0x13
    jc fail
    cmpw $0xaa55,0x7dfe
    jne fail
    cmpw $0xfcbd,0x7e00
    jne chain
    call *entry
chain:
    xor %ax,%ax
    mov %ax,%es
    mov %ax,%ds
    mov drive,%dl
    cld
    ljmp $0,$0x7c00
fail:
    int $0x18
drive: .byte 0
entry: .word 0x7e02
.balign 4
packet:
    .byte 16,0
    .word 31,0x7c00,0
    .quad 32
