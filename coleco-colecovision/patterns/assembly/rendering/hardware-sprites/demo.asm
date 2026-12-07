; SPDX-License-Identifier: MIT
; Original Graphics I sprite diagnostic for coleco-colecovision; no system firmware.
; Own foreground CPU, private S context, VDP registers/VRAM and its address latch.
; IRQs disabled; coordinate NMI/other VDP users separately. No OS coexistence.
S equ $6200
COMMAND equ $6228
DUMP_ADDRESS equ $622c
BUFFER equ $6000
READ_PORT equ $be
SAT_BASE equ $1b00
SPG_BASE equ $3800
org 0
jp start
org $100
start:
    di
    ld sp,$63f0
    ld a,$be
    ld (S+10),a
    ld a,$bf
    ld (S+11),a
    ld hl,registers
    ld e,0
register_loop:
    ld a,(S+11)
    ld c,a
    ld a,(hl)
    call spr_port
    ld a,e
    or $80
    call spr_port
    inc hl
    inc e
    ld a,e
    cp 8
    jr nz,register_loop
; Blank all VRAM once, then seed distinctive bytes outside the owned tables.
    ld hl,0
    call spr_address
    ld de,$4000
    call spr_zero
    ld hl,$0800
    call spr_address
    ld b,16
seed_guards:
    ld a,$a5
    call spr_out
    djnz seed_guards
; Park every unused sprite entry at the $D0 terminator before anything else:
; entries left addressable at other Y values gather on the same scanlines.
; One byte per entry: only each entry's Y byte, at SAT_BASE + entry*4.
    ld hl,SAT_BASE
    ld b,32
park_entries:
    push hl
    call spr_address
    ld a,$d0
    call spr_out
    pop hl
    inc hl
    inc hl
    inc hl
    inc hl
    djnz park_entries
; Background seed: four glyph shapes in separate colour groups, a few name-table
; cells, so sprite compositing and colour-0 transparency have something to
; stand in front of. The oracle mirrors this data independently.
    ld hl,0
    call spr_address
    ld hl,bg_glyphs
    ld b,32
    call spr_copy
    ld hl,$2000
    call spr_address
    ld hl,bg_colours
    ld b,4
colours:
    ld a,(hl)
    call spr_out
    inc hl
    djnz colours
    ld hl,name_seed
seed_names:
    ld a,(hl)
    inc hl
    cp $ff
    jr z,seed_done
    ld d,a
    ld e,(hl)
    inc hl
    ld b,(hl)
    inc hl
    push hl
    push bc
    ld l,e
    ld h,d
    ld de,$1800
    add hl,de
    call spr_address
    pop af
    call spr_out
    pop hl
    jr seed_names
seed_done:
; Kernel context: caller initialises the R1 register image to the value the
; kernel and caller agree the VDP holds once setup ends.
    ld a,$c0
    ld (S+13),a
; Enable the display only now that the SAT is parked and the background is
; seeded: setup frames must not evaluate an unparked sprite table, or the
; fifth-sprite latch keeps a stale number for the life of the program.
    ld a,(S+11)
    ld c,a
    ld a,$c0
    call spr_port
    ld a,$81
    call spr_port
; Diagnostic transport below is not required by a game.
    xor a
    ld (COMMAND),a
    ld a,239
    ld (COMMAND+1),a
mailbox:
    ld a,(COMMAND)
    or a
    jr z,mailbox
    cp 1
    jr nz,command_2
    call sprite_blank
    jr complete
command_2:
    cp 2
    jr nz,command_3
    call sprite_pattern
    jr complete
command_3:
    cp 3
    jr nz,command_4
    call sprite_pattern16
    jr complete
command_4:
    cp 4
    jr nz,command_5
    call sprite_place
    jr complete
command_5:
    cp 5
    jr nz,command_6
    call sprite_hide
    jr complete
command_6:
    cp 6
    jr nz,command_7
    call sprite_size
    jr complete
command_7:
    cp 7
    jr nz,command_8
    call sprite_status
    jr complete
command_8:
    cp 8
    jr nz,complete
; Snapshot exactly 256 VRAM bytes into the private CPU buffer. Set read address,
; not write address; the VDP prefetches its first byte before the first IN.
    ld a,(S+11)
    ld c,a
    ld a,(DUMP_ADDRESS)
    call spr_port
    ld a,(DUMP_ADDRESS+1)
    call spr_port
    ld c,READ_PORT
    ld hl,BUFFER
    ld b,0
read_vram:
    in a,(c)
    ld (hl),a
    nop
    nop
    nop
    nop
    inc hl
    djnz read_vram
complete:
    xor a
    ld (COMMAND),a
    jr mailbox
registers:
    db 0,$80,6,$80,0,$36,7,$f1
kernel_start:
    include "../../../../../cross-platform/patterns/rendering/tms-sprites/sprites.inc"
kernel_end:
bg_glyphs:
; Pattern slots 0-3 (32 consecutive bytes from $0000): invisible, checker,
; cross, arrow. Slot 0 stays blank so name-0 cells show the backdrop.
    db 0,0,0,0,0,0,0,0
    db $aa,$55,$aa,$55,$aa,$55,$aa,$55
    db $81,$42,$24,$18,$18,$24,$42,$81
    db $08,$0c,$fe,$ff,$fe,$0c,$08,0
bg_colours:
; One colour byte per eight-pattern group; pairs are foreground<<4|background.
; Background nibble 1 (black) everywhere; foregrounds 3, 3, 8, 11. Group 0
; must carry a visible foreground: every seeded cell uses names 1-3, and a
; zero foreground nibble is colour 0, which renders as the backdrop.
    db $31,$31,$81,$b1
name_seed:
; Cell index word then name byte, terminated by $ff: high byte, low byte, name.
    db 0,202,1
    db 0,203,2
    db 0,204,3
    db 1,70,3
    db 1,88,1
    db 1,24,3
    db $ff
