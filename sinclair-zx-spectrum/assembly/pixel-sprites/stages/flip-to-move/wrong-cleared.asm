; A sprite at any pixel, stage 6: flip pixels to move.
; Wrong: the ship is removed by clearing its bytes, which takes the stars with it.
 org 32768
SHIP_ROW equ 160
start:
 ld sp,$FCF0
 call clear
 call draw_stars
 ld a,(ship_x)
 ld e,a
 ld d,SHIP_ROW
 call draw_ship
main:
 halt                ; wait for the next frame
 call wipe_ship
 call steer
 ld a,(ship_x)
 ld e,a
 ld d,SHIP_ROW
 call draw_ship      ; flip it on at its new place
 jr main

; O moves the ship left and P moves it right, two pixels at a time.
steer:
 ld bc,$DFFE
 in a,(c)
 and 3
 cp 1
 jr z,steer_left
 cp 2
 ret nz
 ld a,(ship_x)
 add a,2
 cp 225
 jr c,steer_store
 ld a,224
 jr steer_store
steer_left:
 ld a,(ship_x)
 sub 2
 cp 8
 jr nc,steer_store
 ld a,8
steer_store:
 ld (ship_x),a
 ret

; Remove the ship by clearing the bytes it sits in.
wipe_ship:
 ld a,(ship_x)
 ld e,a
 ld d,SHIP_ROW
 call pixel_address
 ld b,16
wipe_row:
 push hl
 xor a
 ld (hl),a
 inc hl
 ld (hl),a
 inc hl
 ld (hl),a
 inc hl
 ld (hl),a
 pop hl
 call next_row
 djnz wipe_row
 ret

; Draw the ship with its top-left corner at row D, column E.
draw_ship:
 push de
 ld a,e
 and 7
 ld l,a
 ld h,0
 add hl,hl
 add hl,hl
 add hl,hl
 add hl,hl
 add hl,hl
 add hl,hl
 ld de,ship_sprites
 add hl,de
 ld (copy),hl
 pop de
 call pixel_address
 ld de,(copy)
 ld b,16
draw_ship_row:
 push hl
 ld a,(de)
 xor (hl)
 ld (hl),a
 inc de
 inc hl
 ld a,(de)
 xor (hl)
 ld (hl),a
 inc de
 inc hl
 ld a,(de)
 xor (hl)
 ld (hl),a
 inc de
 inc hl
 ld a,(de)
 xor (hl)
 ld (hl),a
 inc de
 inc hl
 pop hl
 call next_row
 djnz draw_ship_row
 ret
copy: defw 0

; Move HL down one row of pixels.
next_row:
 inc h
 ld a,h
 and 7
 ret nz
 ld a,l
 add a,32
 ld l,a
 ret c
 ld a,h
 sub 8
 ld h,a
 ret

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

ship_x: defb 116
 include "../../ship.inc"
 include "../../stars.inc"
 end start
