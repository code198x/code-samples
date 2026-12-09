; Orchard: prototype of round 2 (apples and the magpie). Stock 48K Z80, PAL.
; State drives every rule; the screen is only a view.
; Build: asm198x --dialect pasmonext --cpu z80 --tapbas orchard.asm -o orchard.tap
 org 32768

BASKET_START equ 136
BASKET_MIN equ 32
BASKET_MAX equ 240
CAPACITY equ 6
WAKE_AT equ 4
DROPS equ 16
SHAKE_FRAMES equ 25
BANK_HOLD equ 25
HOP_FRAMES equ 3
SHADOW_FRAMES equ 40
LANDED_FRAMES equ 30
DIVE_FRAMES equ 20 ; the last frames of the warning, spent in the air
REST_FRAMES equ 50
BRUISE_LIMIT equ 5

A_SKY equ 42 ; paper cyan, ink red
A_TOP equ 40 ; paper cyan, ink black
A_TREE equ 98 ; bright, paper green, ink red
A_TREE_BIRD equ 96 ; bright, paper green, ink black
A_EARTH equ 32 ; paper green, ink black
A_SHADOW equ 7 ; paper black, ink white
A_CART equ 48 ; paper yellow, ink black
A_TALLY equ 7

start:
 di
 ld sp,$FCF0
 ; A private IM2 interrupt: HALT then waits one frame without the ROM.
 ld hl,$FE00
 ld de,$FE01
 ld bc,256
 ld (hl),$FD
 ldir
 ld a,$C3
 ld ($FDFD),a
 ld hl,interrupt
 ld ($FDFE),hl
 ld a,$FE
 ld i,a
 im 2
 ei
 ld a,1
 ld (first),a

new_round:
 call init_state
 call init_screen
 call draw_basket
 call magpie_draw
 call draw_tallies
 ld a,(first)
 or a
 jr z,play
 xor a
 ld (first),a
 ld b,8
 ld c,2
 ld de,t_title
 call print
 ld b,10
 ld c,2
 ld de,t_keys
 call print
 ld b,12
 ld c,2
 ld de,t_goal
 call print
 ld b,14
 ld c,2
 ld de,t_magpie
 call print
 ld b,16
 ld c,11
 ld de,t_key
 call print
 call wait_key
 ld b,8
 call clear_row
 ld b,10
 call clear_row
 ld b,12
 call clear_row
 ld b,14
 call clear_row
 ld b,16
 call clear_row
play:
 ld a,1
 ld (phase),a

main_loop:
 halt
 call move_basket
 ld ix,fruit0
 call fruit_step
 ld ix,fruit1
 call fruit_step
 call scheduler
 call magpie_step
 call check_loss
 ld a,(dirty)
 or a
 call nz,draw_tallies
 call check_round_end
 jr main_loop

interrupt:
 ei
 reti

; ---------------------------------------------------------------- state

init_state:
 ld hl,state_start
 ld de,state_start+1
 ld bc,state_end-state_start-1
 ld (hl),0
 ldir
 ld a,BASKET_START
 ld (bx),a
 ld a,3
 ld (baskets),a
 ld a,50
 ld (td),a
 ld a,19
 ld (mcol),a
 ret

; ---------------------------------------------------------------- basket

move_basket:
 ld a,(hold)
 or a
 jr z,mb_free
 dec a
 ld (hold),a
 ret nz
 jp bonus_clear
mb_free:
 ld bc,$DFFE
 in a,(c)
 cpl
 and 3 ; bit 0 is P, bit 1 is O
 ret z
 cp 3
 ret z ; both held: stay still
 ld d,a
 ld a,(bx)
 bit 0,d
 jr nz,mb_right
 cp BASKET_MIN
 ret z
 sub 2
 jr mb_moved
mb_right:
 cp BASKET_MAX
 ret z
 add a,2
mb_moved:
 push af
 call draw_basket ; erase at the old place
 pop af
 ld (bx),a
 call draw_basket
 ld a,(bx)
 cp BASKET_MIN
 ret nz
 ; at the cart
 ld a,(count)
 or a
 ret z
bank:
 ld b,a
 cp CAPACITY
 jr nz,bank_plain
 inc b
 ld hl,bonuses
 inc (hl)
 push bc
 call bonus_draw
 pop bc
bank_plain:
 ld a,(banked)
 add a,b
 ld (banked),a
 xor a
 ld (count),a
 ld a,BANK_HOLD
 ld (hold),a
 ld hl,trips
 inc (hl)
 ld a,1
 ld (dirty),a
 ret

; XOR the basket at (bx). Calling it twice erases it.
draw_basket:
 ld a,(bx)
 ld c,a
 and 7
 ld b,a ; shift
 ld a,c
 rrca
 rrca
 rrca
 and 31
 or $80 ; cell row 20 is the fifth row of the bottom third
 ld l,a
 ld h,$50
 ld ix,g_basket
 ld c,8
db_line:
 ld d,(ix+0)
 ld e,(ix+1)
 inc ix
 inc ix
 xor a
 push bc
 inc b
 jr db_test
db_shift:
 srl d
 rr e
 rra
db_test:
 djnz db_shift
 pop bc
 push af
 ld a,(hl)
 xor d
 ld (hl),a
 inc l
 ld a,(hl)
 xor e
 ld (hl),a
 inc l
 pop af
 xor (hl)
 ld (hl),a
 dec l
 dec l
 inc h
 dec c
 jr nz,db_line
 ret

bonus_draw:
 ld de,g_apple
 jr bonus_cell
bonus_clear:
 ld de,g_blank
bonus_cell:
 ld b,16
 ld c,1
 jp draw_cell

; ---------------------------------------------------------------- fruit
; A fruit is four bytes at IX: state (0 none, 1 shaking, 2 falling),
; column, top pixel row, shake timer.

fruit_step:
 ld a,(ix+0)
 or a
 ret z
 dec a
 jr z,fs_shake
 call fruit_draw ; erase
 ld a,(ix+2)
 add a,2
 ld (ix+2),a
 cp 153
 jr c,fs_redraw
 ; level with the basket: do the boxes overlap across?
 ld a,(ix+1)
 add a,a
 add a,a
 add a,a
 ld e,a ; the cell's left pixel; the fruit is drawn in pixels 1 to 6
 ld a,(bx)
 add a,14
 cp e
 jr c,fs_miss
 ld a,e
 add a,7
 ld d,a
 ld a,(bx)
 cp d
 jr nc,fs_miss
 ld a,(count)
 cp CAPACITY
 jr z,fs_bounce
 inc a
 ld (count),a
 ld hl,caught
 inc (hl)
 jr fs_gone
fs_miss:
 ld a,(ix+2)
 cp 160
 jr c,fs_redraw
 jr fs_bruise
fs_bounce:
 ld hl,bounces
 inc (hl)
fs_bruise:
 ld hl,bruises
 inc (hl)
 ld hl,missed
 inc (hl)
fs_gone:
 ld (ix+0),0
 ld a,1
 ld (dirty),a
 ret
fs_redraw:
 jp fruit_draw

fs_shake:
 dec (ix+3)
 jr z,fs_drop
 ld a,(ix+3)
 and 3
 ret nz
 ld de,g_apple_l
 bit 2,(ix+3)
 jr z,fs_shake_draw
 ld de,g_apple_r
fs_shake_draw:
 ld b,6
 ld c,(ix+1)
 jp draw_cell
fs_drop:
 ld de,g_blank
 ld b,6
 ld c,(ix+1)
 call draw_cell
 ld (ix+0),2
 ld (ix+2),48
 jp fruit_draw

; XOR the apple at the fruit's column and pixel row.
fruit_draw:
 ld c,(ix+1)
 ld b,(ix+2)
 ld de,g_apple
 ld a,8
fd_line:
 push af
 call pixaddr
 ld a,(de)
 xor (hl)
 ld (hl),a
 inc de
 inc b
 pop af
 dec a
 jr nz,fd_line
 ret

; Start the next drop from the table when its time comes and a fruit is free.
scheduler:
 ld a,(ti)
 cp DROPS
 ret z
 ld hl,td
 ld a,(hl)
 or a
 jr z,sc_go
 dec (hl)
 ret
sc_go:
 ld ix,fruit0
 ld a,(ix+0)
 or a
 jr z,sc_use
 ld ix,fruit1
 ld a,(ix+0)
 or a
 ret nz
sc_use:
 ld a,(ti)
 add a,a
 ld e,a
 ld d,0
 ld hl,table
 add hl,de
 ld a,(hl)
 ld (ix+1),a
 inc hl
 ld a,(hl)
 ld (td),a
 ld (ix+0),1
 ld (ix+3),SHAKE_FRAMES
 ld hl,ti
 inc (hl)
 ret

; ---------------------------------------------------------------- magpie
; mstate: 0 asleep, 1 hopping, 2 shadow down, 3 landed, 4 resting.

magpie_step:
 ld a,(mstate)
 or a
 jr z,mg_sleep
 dec a
 jr z,mg_hop
 dec a
 jr z,mg_shadow
 dec a
 jp z,mg_landed
 ; resting
 ld hl,mtimer
 dec (hl)
 ret nz
mg_to_sleep:
 call magpie_erase
 xor a
 ld (mstate),a
 ld (mrow),a
 jp magpie_draw
mg_sleep:
 ld a,(count)
 cp WAKE_AT
 ret c
 call magpie_erase
 ld a,1
 ld (mstate),a
 ld a,HOP_FRAMES
 ld (mtimer),a
 jp magpie_draw
mg_hop:
 ld a,(count)
 cp WAKE_AT
 jr c,mg_to_sleep
 ld hl,mtimer
 dec (hl)
 ret nz
 ld (hl),HOP_FRAMES
 ; the column that holds the basket's left edge, kept to 8-30
 ld a,(bx)
 rrca
 rrca
 rrca
 and 31
 cp 8
 jr nc,mg_low_ok
 ld a,8
mg_low_ok:
 cp 31
 jr c,mg_high_ok
 ld a,30
mg_high_ok:
 ld b,a
 ld a,(mcol)
 cp b
 jr z,mg_arrive
 jr c,mg_right
 dec a
 jr mg_set
mg_right:
 inc a
mg_set:
 push af
 call magpie_erase
 pop af
 ld (mcol),a
 jp magpie_draw
mg_arrive:
 ld (scol),a
 ld a,2
 ld (mstate),a
 ld a,SHADOW_FRAMES
 ld (mtimer),a
 ld a,A_SHADOW
 jp shadow_set
mg_shadow:
 ld a,(count)
 cp WAKE_AT
 jr nc,mg_shadow_wait
 ld a,A_EARTH
 call shadow_set
 jr mg_to_sleep
mg_shadow_wait:
 ld hl,mtimer
 dec (hl)
 jr z,mg_land
 ld a,(hl)
 cp DIVE_FRAMES+1
 ret nc
 ; in the air: one row down each frame, to reach the ground as the timer ends
 push af
 call magpie_erase
 pop af
 ld b,a
 ld a,DIVE_FRAMES+1
 sub b
 ld (mrow),a
 jp magpie_draw
mg_land:
 ; the magpie lands: only this frame counts
 ld hl,dives
 inc (hl)
 ld a,(scol)
 add a,a
 add a,a
 add a,a
 ld e,a ; shadow's left pixel
 ld a,(bx)
 add a,15
 cp e
 jr c,mg_no_hit
 ld a,e
 add a,16
 jr c,mg_hit ; the shadow runs to the screen's edge
 ld d,a
 ld a,(bx)
 cp d
 jr nc,mg_no_hit
mg_hit:
 ld hl,count
 dec (hl)
 ld hl,stolen
 inc (hl)
 ld a,1
 ld (dirty),a
mg_no_hit:
 call magpie_erase
 ld a,21
 ld (mrow),a
 ld a,3
 ld (mstate),a
 ld a,LANDED_FRAMES
 ld (mtimer),a
 jp magpie_draw
mg_landed:
 ld hl,mtimer
 dec (hl)
 ret nz
 call magpie_erase
 xor a
 ld (mrow),a
 ld a,A_EARTH
 call shadow_set
 ld a,4
 ld (mstate),a
 ld a,REST_FRAMES
 ld (mtimer),a
 jp magpie_draw

; The magpie is XORed onto the screen at row (mrow), column (mcol), in black.
; magpie_erase takes it off again and gives the cell its colour back.
magpie_erase:
 ld a,(mvis)
 or a
 ret z
 xor a
 ld (mvis),a
 call magpie_xor
 ; restore the cell's colour: tree, sky, or leave the other rows alone
 ld a,(mrow)
 or a
 ret z
 cp 20
 ret nc
 ld d,A_TREE
 cp 7
 jr c,me_set
 ld d,A_SKY
me_set:
 ld b,a
 ld a,(mcol)
 ld c,a
 call attraddr
 ld (hl),d
 ret
magpie_draw:
 ld hl,g_asleep
 ld a,(mstate)
 or a
 jr z,md_glyph
 ld hl,g_magpie
 cp 2
 jr nz,md_glyph
 ld a,(mrow)
 or a
 jr z,md_glyph
 ld hl,g_dive
md_glyph:
 ld (mglyph),hl
 ld a,1
 ld (mvis),a
 call magpie_xor
 ld a,(mrow)
 or a
 ret z
 cp 20
 ret nc
 ld d,A_TREE_BIRD
 cp 7
 jr c,md_set
 ld d,A_TOP
md_set:
 ld b,a
 ld a,(mcol)
 ld c,a
 call attraddr
 ld (hl),d
 ret
magpie_xor:
 ld a,(mrow)
 ld b,a
 ld a,(mcol)
 ld c,a
 call celladdr
 ld de,(mglyph)
 ld b,8
mx_line:
 ld a,(de)
 xor (hl)
 ld (hl),a
 inc de
 inc h
 djnz mx_line
 ret

; Colour the two shadow cells of the earth row with A.
shadow_set:
 push af
 ld b,21
 ld a,(scol)
 ld c,a
 call attraddr
 pop af
 ld (hl),a
 inc l
 ld (hl),a
 ret

; ---------------------------------------------------------------- losing and ending

check_loss:
 ld a,(bruises)
 cp BRUISE_LIMIT
 ret c
 ld ix,fruit0
 call fruit_clear
 ld ix,fruit1
 call fruit_clear
 ; the magpie goes back to sleep
 ld a,(mstate)
 cp 2
 jr c,cl_magpie
 cp 4
 jr nc,cl_magpie
 ld a,A_EARTH
 call shadow_set
cl_magpie:
 call mg_to_sleep
 call draw_basket
 ld a,BASKET_START
 ld (bx),a
 call draw_basket
 xor a
 ld (count),a
 ld (bruises),a
 ld (hold),a
 call bonus_clear
 ld hl,baskets
 dec (hl)
 push af
 call draw_tallies
 pop af
 jr z,game_over
 ld b,50
cl_pause:
 halt
 djnz cl_pause
 ret

fruit_clear:
 ld a,(ix+0)
 or a
 ret z
 ld (ix+0),0
 dec a
 jp nz,fruit_draw ; falling: XOR it away
 ld de,g_blank ; shaking: take it off the branch
 ld b,6
 ld c,(ix+1)
 jp draw_cell

check_round_end:
 ld a,(ti)
 cp DROPS
 ret nz
 ld a,(fruit0)
 or a
 ret nz
 ld a,(fruit1)
 or a
 ret nz
 ; the tree is bare: bank what's left, with the bonus for six
 ld a,(count)
 or a
 call nz,bank
 call draw_tallies
 ld de,t_home
 jr result
game_over:
 ld de,t_lost
result:
 ld a,2
 ld (phase),a
 ld b,8
 ld c,10
 call print
 ld a,(banked)
 ld hl,t_banked_n
 call two_digits
 ld b,10
 ld c,10
 ld de,t_banked
 call print
 ld a,(stolen)
 ld hl,t_stolen_n
 call two_digits
 ld b,12
 ld c,10
 ld de,t_stolen
 call print
 ld b,14
 ld c,11
 ld de,t_key
 call print
 ld b,100
rs_pause:
 halt
 djnz rs_pause
 call wait_key
 ld sp,$FCF0
 jp new_round

; Wait for every key to be up, then one to go down, then up again.
wait_key:
 call any_key
 jr nz,wait_key
wk_down:
 halt
 call any_key
 jr z,wk_down
wk_up:
 halt
 call any_key
 jr nz,wk_up
 ret
any_key:
 xor a
 in a,($FE)
 cpl
 and 31
 ret

; ---------------------------------------------------------------- screen

init_screen:
 xor a
 out ($FE),a
 ld hl,$4000
 ld de,$4001
 ld bc,6143
 ld (hl),0
 ldir
 ld hl,$5800
 ld de,$5801
 ld bc,767
 ld (hl),A_SKY
 ldir
 ld b,0
 ld c,0
 ld d,32
 ld a,A_TOP
 call fill_cells
 ld b,1
is_tree:
 ld c,4
 ld d,28
 ld a,A_TREE
 call fill_cells
 inc b
 ld a,b
 cp 7
 jr nz,is_tree
 ld b,17
is_cart:
 ld c,0
 ld d,4
 ld a,A_CART
 call fill_cells
 inc b
 ld a,b
 cp 21
 jr nz,is_cart
 ld b,20
 ld c,4
 ld d,28
 ld a,A_TOP
 call fill_cells
 ld b,21
 ld c,0
 ld d,32
 ld a,A_EARTH
 call fill_cells
 ld b,22
 ld c,0
 ld d,32
 ld a,A_TALLY
 call fill_cells
 ld b,23
 ld c,0
 ld d,32
 ld a,A_TALLY
 call fill_cells
 ld b,22
 ld c,5
 ld d,CAPACITY
 ld a,2 ; the basket's fruit in red
 call fill_cells
 ld b,22
 ld c,14
 ld d,BRUISE_LIMIT
 ld a,6 ; bruises in yellow
 call fill_cells
 ; hang the round's apples
 ld hl,table
 ld a,DROPS
is_hang:
 push af
 ld c,(hl)
 inc hl
 inc hl
 push hl
 ld b,6
 ld de,g_apple
 call draw_cell
 pop hl
 pop af
 dec a
 jr nz,is_hang
 ret

; Colour D cells of row B from column C with A.
fill_cells:
 push af
 call attraddr
 pop af
fc_loop:
 ld (hl),a
 inc hl
 dec d
 jr nz,fc_loop
 ret

clear_row:
 ld c,0
cr_loop:
 push bc
 ld de,g_blank
 call draw_cell
 pop bc
 inc c
 ld a,c
 cp 32
 jr nz,cr_loop
 ret

; Baskets left, the basket's fruit, the bruises, and the crates.
draw_tallies:
 xor a
 ld (dirty),a
 ld hl,g_icon
 ld (g_on),hl
 ld hl,g_blank
 ld (g_off),hl
 ld a,(baskets)
 ld d,a
 ld e,3
 ld b,22
 ld c,0
 call tally_run
 ld hl,g_apple
 ld (g_on),hl
 ld hl,g_dot
 ld (g_off),hl
 ld a,(count)
 ld d,a
 ld e,CAPACITY
 ld b,22
 ld c,5
 call tally_run
 ld hl,g_cross
 ld (g_on),hl
 ld a,(bruises)
 ld d,a
 ld e,BRUISE_LIMIT
 ld b,22
 ld c,14
 call tally_run
 ; crates: every other cell of the bottom row. An empty crate is an open box;
 ; each fruit banked fills one more pixel row, and a full crate turns bright.
 ld a,(banked)
 ld c,0
dt_crate:
 push af
 push bc
 cp 9
 jr c,dt_capped
 ld a,8
dt_capped:
 ld e,a ; fruit in this crate, 0-8
 inc a
 cp 9
 jr c,dt_rows
 ld a,8
dt_rows:
 ld b,a ; filled rows from the bottom: the base, then one for each fruit
 ld hl,crate_buf+7
 ld d,8
dt_fill:
 ld a,b
 or a
 jr z,dt_empty
 dec b
 ld (hl),$FF
 jr dt_next
dt_empty:
 ld (hl),$81
dt_next:
 dec hl
 dec d
 jr nz,dt_fill
 pop bc
 push bc
 ld b,23
 push de
 call attraddr
 pop de
 ld a,e
 cp 8
 ld a,6 ; yellow
 jr nz,dt_colour
 ld a,70 ; bright yellow when full
dt_colour:
 ld (hl),a
 ld de,crate_buf
 call draw_cell
 pop bc
 pop af
 sub 8
 jr nc,dt_more
 xor a
dt_more:
 inc c
 inc c
 ld d,a
 ld a,c
 cp 8
 ld a,d
 jr nz,dt_crate
 ; a red border says the basket is full
 ld a,(count)
 cp CAPACITY
 ld a,0
 jr nz,dt_border
 ld a,2
dt_border:
 out ($FE),a
 ret

; Draw E cells along row B from column C: the first D with (g_on), the rest (g_off).
tally_run:
 push de
 push bc
 ld a,d
 or a
 jr z,tr_off
 ld de,(g_on)
 jr tr_draw
tr_off:
 ld de,(g_off)
tr_draw:
 call draw_cell
 pop bc
 pop de
 inc c
 ld a,d
 or a
 jr z,tr_count
 dec d
tr_count:
 dec e
 jr nz,tally_run
 ret

; Copy the eight bytes at DE to the cell at row B, column C.
draw_cell:
 call celladdr
 push bc
 ld b,8
dc_line:
 ld a,(de)
 ld (hl),a
 inc de
 inc h
 djnz dc_line
 pop bc
 ret

; HL = screen address of the top line of the cell at row B, column C.
celladdr:
 ld a,b
 and $18
 or $40
 ld h,a
 ld a,b
 and 7
 rrca
 rrca
 rrca
 or c
 ld l,a
 ret

; HL = attribute address of the cell at row B, column C.
attraddr:
 ld a,b
 rrca
 rrca
 rrca
 ld l,a
 and 3
 or $58
 ld h,a
 ld a,l
 and $E0
 or c
 ld l,a
 ret

; HL = screen address of pixel row B in column C.
pixaddr:
 ld a,b
 and 7
 or $40
 ld h,a
 ld a,b
 rra
 rra
 rra
 and $18
 or h
 ld h,a
 ld a,b
 rla
 rla
 and $E0
 or c
 ld l,a
 ret

; Print the zero-ended text at DE from row B, column C, with the ROM's font.
print:
 ld a,(de)
 or a
 ret z
 inc de
 push de
 ld l,a
 ld h,0
 add hl,hl
 add hl,hl
 add hl,hl
 ld de,$3C00
 add hl,de
 ex de,hl
 call draw_cell
 pop de
 inc c
 jr print

; Write A (0-99) as two digits at HL.
two_digits:
 ld d,47 ; one below the digit 0
td_tens:
 inc d
 sub 10
 jr nc,td_tens
 add a,58 ; 10, and the digit 0
 ld (hl),d
 inc hl
 ld (hl),a
 ret

; ---------------------------------------------------------------- data

; The round's drops: column, then frames until the next drop starts to shake.
; Sixteen columns, none repeated, none left of column 8.
table:
 defb 18,70, 22,70, 14,60, 25,80, 11,60, 16,150
 defb 9,70, 20,60, 28,80, 23,60, 13,70, 30,190
 defb 10,70, 19,60, 26,70, 15,0

g_blank: defb 0,0,0,0,0,0,0,0
g_apple: defb $08,$10,$3C,$7E,$7E,$7E,$7E,$3C
g_apple_l: defb $10,$20,$78,$FC,$FC,$FC,$FC,$78
g_apple_r: defb $04,$08,$1E,$3F,$3F,$3F,$3F,$1E
g_magpie: defb $18,$3C,$6F,$3C,$7E,$FE,$24,$24
g_asleep: defb $00,$00,$3C,$7E,$FF,$FF,$7E,$00
g_dive: defb $81,$C3,$E7,$FF,$7E,$3C,$18,$18
g_dot: defb $00,$00,$00,$18,$18,$00,$00,$00
g_cross: defb $00,$42,$24,$18,$18,$24,$42,$00
g_icon: defb $00,$81,$FF,$7E,$7E,$3C,$3C,$00
g_basket:
 defb $80,$01, $80,$01, $FF,$FF, $7F,$FE
 defb $6A,$AE, $3F,$FC, $35,$5C, $1F,$F8

t_title: defb "ORCHARD: TREE 2, APPLES ONLY",0
t_keys: defb "O LEFT, P RIGHT",0
t_goal: defb "FILL THE BASKET, TIP IT IN",0
t_magpie: defb "FOUR APPLES WAKE THE MAGPIE",0
t_key: defb "PRESS A KEY",0
t_home: defb "TREE BARE",0
t_lost: defb "NO BASKETS",0
t_banked: defb "BANKED "
t_banked_n: defb "00",0
t_stolen: defb "STOLEN "
t_stolen_n: defb "00",0

first: defb 0
g_on: defw 0
g_off: defw 0
crate_buf: defb 0,0,0,0,0,0,0,0

state_start:
phase: defb 0
bx: defb 0
count: defb 0
bruises: defb 0
baskets: defb 0
banked: defb 0
hold: defb 0
ti: defb 0
td: defb 0
dirty: defb 0
fruit0: defb 0,0,0,0
fruit1: defb 0,0,0,0
mstate: defb 0
mcol: defb 0
mrow: defb 0
mvis: defb 0
mglyph: defw 0
mtimer: defb 0
scol: defb 0
; counts for the harness and the playtest record
caught: defb 0
missed: defb 0
bounces: defb 0
stolen: defb 0
dives: defb 0
trips: defb 0
bonuses: defb 0
state_end:

 end start
