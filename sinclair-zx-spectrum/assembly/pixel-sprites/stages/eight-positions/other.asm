; A sprite at any pixel, stage 2: prepare eight positions.
; All eight copies, worked out by the program before it shows them.
 org 32768
start:
 di
 ld sp,$FCF0
 call clear
 ld ix,copies
 ld h,%11111101
 ld l,0
 ld b,8
make:
 ld (ix+0),h
 ld (ix+1),l
 srl h
 rr l
 inc ix
 inc ix
 djnz make
 ld hl,copies
 ld de,$4800         ; row 64, column 0
 ld b,8
show:
 ld a,(hl)
 ld (de),a           ; the first byte of this copy
 inc hl
 inc e
 ld a,(hl)
 ld (de),a           ; and the second
 inc hl
 dec e
 inc d               ; the next row of pixels is 256 bytes on
 djnz show
hold:
 jr hold

; The wing, moved right by 0 to 7 pixels. Each copy is two bytes.
copies:
 defs 16

; Clear the screen: black paper, white ink.
clear:
 xor a
 out ($FE),a
 ld hl,$4000
 ld de,$4001
 ld bc,6143
 ld (hl),a
 ldir
 ld hl,$5800
 ld de,$5801
 ld bc,767
 ld (hl),$47
 ldir
 ret
 end start
