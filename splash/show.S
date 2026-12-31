# SPDX-License-Identifier: AGPL-3.0-only
# At 0x7e00, above the saved MBR. Standard VGA planar 640x480.
.code16
.global _start
_start:
    .word 0xfcbd
    mov $0x12,%ax
    int $0x10
    mov $0x0f,%ah
    int $0x10
    cmp $0x12,%al
    jne restore
    xor %bx,%bx
palette:
    mov %bl,%bh
    mov $0x1000,%ax
    int $0x10
    inc %bl
    cmp $16,%bl
    jb palette
    mov $0x3c8,%dx
    xor %al,%al
    out %al,%dx
    inc %dx
    mov $16,%cx
gray:
    out %al,%dx
    out %al,%dx
    out %al,%dx
    add $4,%al
    loop gray
    mov $0xa000,%ax
    mov %ax,%es
    mov $0x8000,%si
    mov $0x0102,%ax
plane:
    mov $0x3c4,%dx
    out %ax,%dx
    mov $(188*80+24),%di
    mov $74,%bx
row:
    mov $32,%cx
    rep movsb
    add $48,%di
    dec %bx
    jnz row
    shl %ah
    cmp $16,%ah
    jb plane
    mov $0x0f02,%ax
    out %ax,%dx
    mov $steps,%si
frame:
    lodsb
    mov %al,%bl
    mov $(315*80+35),%di
    mov $5,%cx
square:
    mov $0x3ce,%dx
    mov $0x0f01,%ax
    out %ax,%dx
    xor %ax,%ax
    cmp %cl,%bl
    mov $3,%ah
    jne dim
    mov $15,%ah
dim:
    out %ax,%dx
    mov $8,%bp
pixel:
    movb $255,%es:(%di)
    add $80,%di
    dec %bp
    jnz pixel
    sub $638,%di
    loop square
    mov 0x46c,%bx
wait_tick:
    mov $1,%ah
    int $0x16
    jnz skip
    hlt
    mov 0x46c,%ax
    sub %bx,%ax
    cmp $3,%ax
    jb wait_tick
    cmp $end,%si
    jb frame
    jmp restore
skip:
    xor %ah,%ah
    int $0x16
restore:
    mov $3,%ax
    int $0x10
    ret
steps: .byte 5,4,3,2,1,2,3,4
end:
