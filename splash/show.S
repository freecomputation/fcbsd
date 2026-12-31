/* SPDX-License-Identifier: AGPL-3.0-only */
/* The i386 loader links real-mode calls below the first 64 KiB. */
.text
.code32
.global fc_begin, fc_pulse, fc_end
fc_begin:
    pushal
    call prot_to_real
    .code16
    movb $0,active
    mov $0x12,%ax
    int $0x10
    mov $0x0f,%ah
    int $0x10
    cmp $0x12,%al
    jne leave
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
    mov $logo,%si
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


    movb $1,active
    movb $0,position
    jmp paint
.code32
fc_pulse:
    pushal
    call prot_to_real
    .code16
    cmpb $0,active
    je leave
    xor %ax,%ax
    mov %ax,%es
    mov %es:0x46c,%ax
    sub last_tick,%ax
    cmp $3,%ax
    jb leave
    incb position
    andb $7,position
paint:
    xor %ax,%ax
    mov %ax,%es
    mov %es:0x46c,%ax
    mov %ax,last_tick
    mov $0xa000,%ax
    mov %ax,%es
    movzbw position,%si
    mov steps(%si),%bl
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

leave:
    calll real_to_prot
    .code32
    popal
    ret
fc_end:
    pushal
    call prot_to_real
    .code16
    cmpb $0,active
    je leave
    movb $0,active
    mov $3,%ax
    int $0x10
    jmp leave
active: .byte 0
position: .byte 0
last_tick: .word 0
steps: .byte 5,4,3,2,1,2,3,4
logo: .incbin "logo.bin"
.section .note.GNU-stack,"",@progbits
