; SPDX-License-Identifier: MIT
; TMS9918A sprite layer: SAT entries, pattern blocks, size/magnify, status.
; No system firmware. Caller owns the VDP, VRAM layout, register image and
; the S context; IRQs disabled or coordinated by the caller.
;
; Caller defines before include:
;   S           context base, 24 caller-RAM bytes (layout below)
;   SAT_BASE    sprite attribute table VRAM address (R5-selected)
;   SPG_BASE    sprite pattern generator table VRAM address (R6-selected)
;
; Context fields; inputs survive every call:
;   S+0/1   source pointer (CPU RAM)   in   pattern bytes for upload commands
;   S+2     sprite entry 0-31          in   place/hide
;   S+3     pattern name 0-255         in   place/pattern/pattern16
;   S+4     vertical position Y        in   place
;   S+5     horizontal position X      in   place
;   S+6     attribute byte 3           in   place: bit 7 early clock, bits 3-0 colour
;   S+7     accepted flag              out  1 accepted, 0 rejected
;   S+8/9   VDP data bytes written     out  LE word, address-latch writes excluded
;   S+10    data-write port            in   set once by the caller
;   S+11    control-write port         in   set once by the caller
;   S+12    status register value      out  sprite_status; reading cleared F/5S/C
;   S+13    R1 register image          in+out  caller initialises to the value
;                                        written to R1 at startup; kernel keeps
;                                        it current (registers are write-only)
;   S+14    size selector              in   pattern16/size: bit 1 = 16x16,
;                                        bit 0 = magnify, values 0-3
;
; AF/BC/DE/HL/flags destroyed; non-reentrant; exclusive VDP latch for the
; whole call. Fixed conservative port delay, safe at standard TMS clocks.
; Park every unused SAT entry at Y=$D0: entries left at other values gather
; on the same scanlines and consume the four-per-line budget and 5S flag.

sprite_blank:
    xor a
    ld (S+7),a
    ld (S+8),a
    ld (S+9),a
    ld hl,SAT_BASE
    call spr_address
    ld a,$d0
    call spr_out
    ld hl,1
    ld (S+8),hl
    ld a,1
    ld (S+7),a
    ret
sprite_pattern:
    xor a
    ld (S+7),a
    ld (S+8),a
    ld (S+9),a
    ld a,(S+3)
    ld l,a
    ld h,0
    add hl,hl
    add hl,hl
    add hl,hl
    ld de,SPG_BASE
    add hl,de
    call spr_address
    call spr_source
    ld b,8
    call spr_copy
    ld hl,8
    ld (S+8),hl
    ld a,1
    ld (S+7),a
    ret
sprite_pattern16:
    xor a
    ld (S+7),a
    ld (S+8),a
    ld (S+9),a
    ld a,(S+3)
    and $fc
    ld l,a
    ld h,0
    add hl,hl
    add hl,hl
    add hl,hl
    ld de,SPG_BASE
    add hl,de
    call spr_address
    call spr_source
    ld b,32
    call spr_copy
    ld hl,32
    ld (S+8),hl
    ld a,1
    ld (S+7),a
    ret
sprite_place:
    xor a
    ld (S+7),a
    ld (S+8),a
    ld (S+9),a
    ld a,(S+2)
    cp 32
    ret nc
    ld l,a
    ld h,0
    add hl,hl
    add hl,hl
    ld de,SAT_BASE
    add hl,de
    call spr_address
    ld a,(S+4)
    call spr_out
    ld a,(S+5)
    call spr_out
    ld a,(S+3)
    call spr_out
    ld a,(S+6)          ; attribute byte 3
    call spr_out
    ld hl,4
    ld (S+8),hl
    ld a,1
    ld (S+7),a
    ret
sprite_hide:
    xor a
    ld (S+7),a
    ld (S+8),a
    ld (S+9),a
    ld a,(S+2)
    cp 32
    ret nc
    ld l,a
    ld h,0
    add hl,hl
    add hl,hl
    ld de,SAT_BASE
    add hl,de
    call spr_address
    ld a,$d0
    call spr_out
    ld hl,1
    ld (S+8),hl
    ld a,1
    ld (S+7),a
    ret
sprite_size:
    xor a
    ld (S+7),a
    ld (S+8),a
    ld (S+9),a
    ld a,(S+14)
    cp 4
    ret nc
    and $03
    ld e,a
    ld a,(S+13)
    and $fc
    or e
    ld (S+13),a
    push af
    ld a,(S+11)
    ld c,a
    pop af
    call spr_port
    ld a,$81
    call spr_port
    ld hl,0
    ld (S+8),hl
    ld a,1
    ld (S+7),a
    ret
sprite_status:
    xor a
    ld (S+7),a
    ld (S+8),a
    ld (S+9),a
    ld a,(S+11)
    ld c,a
    in a,(c)
    ld (S+12),a
    ld a,1
    ld (S+7),a
    ret
spr_zero:
    xor a
    call spr_out
    dec de
    ld a,d
    or e
    jr nz,spr_zero
    ret
spr_source:
    ld hl,(S)
    ret
spr_copy:
    ld a,(hl)
    call spr_out
    inc hl
    djnz spr_copy
    ret
spr_address:
    ld a,(S+11)
    ld c,a
    ld a,l
    call spr_port
    ld a,h
    or $40
    call spr_port
    ret
spr_out:
    push af
    ld a,(S+10)
    ld c,a
    pop af
spr_port:
    out (c),a
    nop
    nop
    nop
    nop
    ret
