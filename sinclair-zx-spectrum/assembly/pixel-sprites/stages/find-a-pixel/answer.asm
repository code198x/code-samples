; A sprite at any pixel, stage 4: find a pixel in memory.
; Every star in the table is lit.
 org 32768
start:
 di
 ld sp,$FCF0
 call clear
 call draw_stars
hold:
 jr hold

; Light every star in the table.
draw_stars:
 ld ix,stars
 ld c,STARS
draw_stars_next:
 ld e,(ix+0)
 ld d,(ix+1)
 call plot
 inc ix
 inc ix
 dec c
 jr nz,draw_stars_next
 ret

; Light the pixel at row D, column E.
plot:
 call pixel_address
 ld a,e
 and 7
 ld b,a
 ld a,$80
 jr z,plot_set
plot_shift:
 rrca
 djnz plot_shift
plot_set:
 or (hl)
 ld (hl),a
 ret

; Find the screen byte that holds a pixel. D is the row, 0 to 191, and E is
; the column, 0 to 255. HL comes back holding the address. BC and DE are kept.
pixel_address:
 ld a,d
 and 7
 or $40
 ld h,a
 ld a,d
 and $C0
 rrca
 rrca
 rrca
 or h
 ld h,a
 ld a,d
 and $38
 rlca
 rlca
 ld l,a
 ld a,e
 rrca
 rrca
 rrca
 and 31
 or l
 ld l,a
 ret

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

 include "../../stars.inc"
 end start
