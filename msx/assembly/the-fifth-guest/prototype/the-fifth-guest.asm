; The Fifth Guest: one-scene prototype for the MSX (32 KB cartridge).
; The video chip draws four sprites on a line. The player is always the last
; sprite in the list, so four other people on a floor make the player vanish.
 include "art/spr.inc"
ENASLT equ $0024
RSLREG equ $0138
WRTVDP equ $0047
DISSCR equ $0041
ENASCR equ $0044
LDIRVM equ $005C
FILVRM equ $0056
INIGRP equ $0072
WRTPSG equ $0093
GTSTCK equ $00D5
GTTRIG equ $00D8
KILBUF equ $0156
JIFFY equ $FC9E
EXPTBL equ $FCC1

; one person: 16 bytes
FL equ 0                        ; floor: 0 top, 1 middle, 2 ground
XF equ 1                        ; x, fraction then pixels
XP equ 2
FC equ 3                        ; 0 faces right, 1 left
ST equ 4                        ; 0 on the floor, 1 on the stairs
TM equ 5                        ; pause or stairs timer
GF equ 6                        ; where they want to be
GX equ 7
HU equ 8                        ; hurrying
SY equ 9                        ; how long they'll stay on this floor (16-frame units)
PH equ 10                       ; walking phase
YO equ 11                       ; height of a jump
MV equ 12                       ; moved this frame
NX equ 13                       ; the floor these stairs lead to
HOST equ ents
DOG equ ents+96
YOU equ ents+112
WALKL equ 12                    ; stairs, as a sprite x
WALKR equ 228
SEARCH equ 250                  ; frames the host looks about at a bell, second trip
SHOOFIRST equ 20                ; then the first guest he moves along leaves
SHOOGAP equ 30                  ; and the next, this many frames later

; variables
why equ $C130                   ; a special reason for being shown out
ents equ $C000
oam equ $C080
mode equ $C100                  ; 0 title, 1 play, 2 shown out, 3 won, 4 out of tries
mtime equ $C101
tries equ $C102
cake equ $C103                  ; 1 = you have it
hidden equ $C104
was equ $C105
hmood equ $C106                 ; host: 0 doing the rounds, 1 after you, 2 puzzled
htime equ $C107
seen equ $C108
bellt equ $C109
barkt equ $C10A
jmp_ equ $C10B
stick equ $C10C
ostick equ $C10D
trig equ $C10E
otrig equ $C10F
seed equ $C110
tick equ $C112
secs equ $C113
mins equ $C114
sfr equ $C115
late equ $C116
jif equ $C117
msgt equ $C118
fx equ $C119
fxt equ $C11B
mpos equ $C11C
mbeat equ $C11D
vola equ $C11E
volb equ $C11F
buf equ $C120
crowds equ $C128                ; how many times you've vanished (tests)
trip equ $C129                  ; 0 the cake, 1 the present
drawn equ $C12A                 ; the tick whose sprites are ready (tests)
told equ $C12B                  ; 1 once you've been told you vanished

 org $4000
 db "AB"
 dw init
 ds 12
init:
 di
 ld sp,$F380
 call RSLREG                    ; put the rest of the cartridge at $8000
 rrca
 rrca
 and 3
 ld c,a
 ld b,0
 ld hl,EXPTBL
 add hl,bc
 ld a,(hl)
 and $80
 or c
 ld c,a
 inc hl
 inc hl
 inc hl
 inc hl
 ld a,(hl)
 and $0C
 or c
 ld h,$80
 call ENASLT
 ld hl,$C000
 ld de,$C001
 ld bc,$0400
 ld (hl),0
 ldir
 call INIGRP
 call DISSCR
 ld b,1
 ld c,7
 call WRTVDP
 ld hl,pat
 ld de,0
 ld bc,6144
 call LDIRVM
 ld de,$2000                    ; colours are packed as count, value
 call setvram
 di
 ld hl,col
unpack:
 ld b,(hl)
 inc hl
 ld a,b
 or a
 jr z,unpacked
 ld a,(hl)
 inc hl
unpack_each:
 out ($98),a
 nop
 nop
 djnz unpack_each
 jr unpack
unpacked:
 ld hl,spr
 ld de,$3800
 ld bc,sprend-spr
 call LDIRVM
 ld hl,$1B00
 ld bc,128
 ld a,209
 call FILVRM
 ld b,$E2
 ld c,1
 call WRTVDP
 ld e,$B8
 ld a,7
 call WRTPSG                    ; three tones, no noise
 ld hl,$A55A
 ld (seed),hl
 call title
 ei
 ld a,(JIFFY)
 ld (jif),a
loop:
 halt
 ld a,(JIFFY)                   ; count any frame we took too long over
 ld b,a
 ld a,(jif)
 inc a
 cp b
 jr z,loop_ontime
 ld hl,late
 inc (hl)
loop_ontime:
 ld a,b
 ld (jif),a
 ld hl,oam
 ld de,$1B00
 call setvram
 ld b,128
 ld c,$98
loop_up: outi
 jp nz,loop_up
 call sound
 call input
 ld hl,tick
 inc (hl)
 ld a,(mode)
 or a
 jr z,ontitle
 dec a
 jr z,onplay
 call people
 ld hl,mtime
 ld a,(hl)
 or a
 jr z,loop_wait
 dec (hl)
 jp draw_
loop_wait:
 ld a,(mode)
 cp 2
 jr nz,loop_key
 call comein                    ; shown out: have another go
 jp draw_
loop_key:
 call pressed
 jr z,draw_
 ld a,(mode)                    ; out with the cake: back for the present
 cp 3
 jr nz,loop_title
 ld a,(trip)
 or a
 jr nz,loop_title
 call nexttrip
 jp draw_
loop_title:
 call title
 jp draw_
ontitle:
 ld a,(tick)                    ; the title takes turns with the rule
 and 127
 jr nz,ontitle_people
 ld a,(tick)
 or a
 ld hl,m_title
 jr z,ontitle_say
 ld hl,m_rule
ontitle_say:
 call say
ontitle_people:
 call people
 ld a,(stick)                   ; up starts at the second trip, to try it
 cp 1
 jr nz,ontitle_fire
 ld a,(ostick)
 cp 1
 jr z,draw_
 ld a,1
 ld (trip),a
 jr ontitle_go
ontitle_fire:
 call pressed
 jr z,draw_
ontitle_go:
 ld a,(tick)                    ; the moment you press it seeds the guests
 ld (seed),a
 call newgame
 jr draw_
onplay:
 call clock
 call player
 call people
 call crowd
 call watch
 call doglogic
draw_:
 call messages
 call draw
 jp loop

pressed:
 ld a,(trig)
 ld b,a
 ld a,(otrig)
 cpl
 and b
 ret

setvram:                        ; DE = VRAM address to write
 di
 ld a,e
 out ($99),a
 ld a,d
 or $40
 out ($99),a
 ei
 ret

rnd:                            ; A = random, keeps everything but HL
 ld hl,(seed)
 ld a,h
 rra
 ld a,l
 rra
 xor h
 ld h,a
 ld a,l
 rra
 ld a,h
 rra
 xor l
 ld l,a
 xor h
 ld h,a
 ld (seed),hl
 ret

input:
 ld a,(stick)
 ld (ostick),a
 ld a,(trig)
 ld (otrig),a
 xor a
 call GTSTCK
 or a
 jr nz,input_got
 ld a,1
 call GTSTCK
input_got:
 ld (stick),a
 xor a
 call GTTRIG
 or a
 jr nz,input_fire
 ld a,1
 call GTTRIG
input_fire:
 ld (trig),a
 ret

; ---------------------------------------------------------------- games and visits
title:
 xor a
 ld (mode),a
 ld (cake),a
 ld (trip),a
 call cakeback
 call places
 ld ix,YOU
 ld (ix+ST),1                   ; not here yet
 ld (ix+TM),0
 ld hl,m_title
 jp say
newgame:
 ld a,3
 ld (tries),a
 xor a
 ld (secs),a
 ld (mins),a
 ld (sfr),a
 ld (crowds),a
 ld (told),a
 call places
 call showtries
 call showtime
 call comein
 ld a,(trip)
 or a
 ret z
 ld hl,m_trip2
 jp say
nexttrip:                       ; everyone back in place, and the host by the door
 ld a,1
 ld (trip),a
 call places
 call comein
 ld hl,m_trip2
 jp say
comein:                         ; through the front door
 ld a,1
 ld (mode),a
 xor a
 ld (cake),a
 ld (hmood),a
 ld (seen),a
 ld (jmp_),a
 ld (hidden),a
 ld (was),a
 ld (bellt),a
 call cakeback
 ld hl,startyou
 ld de,YOU
 ld bc,16
 ldir
 ld hl,startdog
 ld de,DOG
 ld bc,16
 ldir
 ld hl,m_none
 jp say
places:                         ; everyone to their opening places
 ld hl,starts
 ld de,ents
 ld bc,128
 ldir
 ld a,(trip)
 or a
 ret z
 ld hl,starts2
 ld de,ents
 ld bc,96
 ldir
 ret
cakeback:
 ld hl,cakepic
 ld a,(trip)
 or a
 jr z,putcake
 ld hl,giftpic
 jr putcake
cakegone:
 ld hl,nocakepic
putcake:                        ; 4 x 4 cells at 208,32: patterns, then colours
 ld de,4*256+208
 call putcake_half
 ld de,$2000+4*256+208
putcake_half:
 ld b,4
putcake_row:
 push bc
 push hl
 push de
 ld bc,32
 call LDIRVM
 pop de
 pop hl
 ld bc,32
 add hl,bc
 inc d
 pop bc
 djnz putcake_row
 ret

; ---------------------------------------------------------------- words
say:                            ; HL = text on the bottom line, ended by 0
 push hl
 ld hl,23*256
 ld bc,256
 xor a
 call FILVRM
 ld hl,$2000+23*256
 ld bc,256
 ld a,$F1
 call FILVRM
 pop hl
 ld b,0                         ; centre it
 push hl
say_len: ld a,(hl)
 or a
 jr z,say_got
 inc hl
 inc b
 jr say_len
say_got:
 pop hl
 ld a,32
 sub b
 and $FE
 add a,a
 add a,a
 ld e,a
 ld d,23
 ld a,160
 ld (msgt),a
print:                          ; HL = text, DE = VRAM cell
 ld a,(hl)
 or a
 ret z
 push hl
 push de
 sub 32
 ld l,a
 ld h,0
 add hl,hl
 add hl,hl
 add hl,hl
 ld bc,font
 add hl,bc
 ld bc,8
 call LDIRVM
 pop de
 ld hl,8
 add hl,de
 ex de,hl
 pop hl
 inc hl
 jr print
messages:                       ; clear a message when its time is up
 ld a,(mode)
 dec a
 ret nz
 ld hl,msgt
 ld a,(hl)
 or a
 ret z
 dec (hl)
 ret nz
 ld hl,m_none
 call say
 xor a
 ld (msgt),a
 ret
showtries:
 ld hl,m_tries
 ld de,17*8
 call topcol
 ld hl,m_tries
 ld de,17*8
 call print
 ld a,(tries)
 add a,'0'
 jr putdig
topcol:
 ld hl,$2000+17*8
 ld bc,15*8
 ld a,$F1
 jp FILVRM
putdig:                         ; A = character, DE = cell; DE moves on
 ld hl,buf
 ld (hl),a
 inc hl
 ld (hl),0
 ld hl,buf
 jp print
showtime:
 ld de,27*8
 ld a,(mins)
 add a,'0'
 call putdig
 ld a,':'
 call putdig
 ld a,(secs)
 ld b,'0'-1
showtime_tens: inc b
 sub 10
 jr nc,showtime_tens
 add a,10+'0'
 push af
 ld a,b
 call putdig
 pop af
 jr putdig
clock:
 ld hl,sfr
 inc (hl)
 ld a,(hl)
 cp 60
 ret c
 ld (hl),0
 ld hl,secs
 inc (hl)
 ld a,(hl)
 cp 60
 jr c,showtime
 ld (hl),0
 ld hl,mins
 ld a,(hl)
 cp 9
 jr z,showtime
 inc (hl)
 jr showtime

; ---------------------------------------------------------------- you
player:
 ld ix,YOU
 ld (ix+MV),0
 ld a,(ix+ST)
 or a
 jp nz,stairs
 ld a,(jmp_)                    ; a jump lets you see yourself over the crowd
 or a
 jr nz,player_up
 call pressed
 jr z,player_ground
 ld hl,fx_jump
 call playfx
 xor a
player_up:
 ld e,a
 ld d,0
 ld hl,arc
 add hl,de
 ld b,(hl)
 ld (ix+YO),b
 inc a
 cp arcend-arc
 jr c,player_keep
 xor a
 ld (ix+YO),0
player_keep:
 ld (jmp_),a
player_ground:
 ld de,$0180
 ld a,(trip)
 or a
 jr nz,player_fast
 ld a,(cake)
 or a
 jr z,player_fast
 ld de,$0110                    ; the cake is heavy
player_fast:
 ld a,(stick)
 or a
 jr z,player_use
 cp 5
 jr z,player_use
 cp 1
 jr z,player_use
 cp 5
 jr c,player_right
 ld (ix+FC),1
 call left
 ld a,(ix+XP)
 cp 8
 jr nc,player_walked
 ld (ix+XP),8
 jr player_use
player_right:
 ld (ix+FC),0
 call right
 ld a,(ix+XP)
 cp 233
 jr c,player_walked
 ld (ix+XP),232
 jr player_use
player_walked:
 ld a,(ix+PH)                   ; your own footsteps tell you you're still moving
 and 7
 jr nz,player_use
 ld a,(jmp_)
 or a
 jr nz,player_use
 ld hl,fx_step
 call playfx
player_use:
 ld a,(ix+FL)                   ; out of the front door with the cake?
 cp 2
 jr nz,player_door
 ld a,(cake)
 or a
 jr z,player_door
 ld a,(ix+XP)
 cp 12
 jr nc,player_door
 ld a,3
 ld (mode),a
 ld a,100
 ld (mtime),a
 ld (ix+ST),1
 ld hl,fx_win
 call playfx
 ld hl,m_won
 ld a,(trip)
 or a
 jp z,say
 ld hl,m_won2
 jp say
player_door:
 ld a,(jmp_)
 or a
 ret nz
 ld a,(stick)
 cp 1
 jr z,player_try
 cp 5
 ret nz
player_try:
 ld b,a
 ld a,(ostick)
 cp b
 ret z
 ld a,(ix+FL)                   ; stairs: left joins 0 and 1, right joins 1 and 2
 cp 2
 jr z,player_notleft
 ld a,(ix+XP)
 cp 26
 jr nc,player_notleft
 ld a,(ix+FL)
 xor 1
 jr climb
player_notleft:
 ld a,(ix+FL)
 or a
 jr z,player_notright
 ld a,(ix+XP)
 cp 214
 jr c,player_notright
 ld a,(ix+FL)
 xor 3
 jr climb
player_notright:
 ld a,(ix+FL)
 ld e,a
 ld d,0
 ld hl,bells
 add hl,de
 ld a,(ix+XP)
 sub (hl)
 add a,16
 cp 33
 jp c,ring
 ld a,(ix+FL)
 or a
 jr nz,player_nothing
 ld a,(cake)
 or a
 jr nz,player_nothing
 ld a,(ix+XP)
 cp 188
 jr c,player_nothing
 ld a,1                         ; the cake
 ld (cake),a
 ld a,60
 ld (barkt),a
 call cakegone
 ld hl,fx_cake
 call playfx
 ld ix,HOST                     ; and the host goes to the door
 ld a,(hmood)
 or a
 call z,guard
 ld ix,YOU
 ld hl,m_cake
 ld a,(trip)
 or a
 jp z,say
 ld hl,m_gift
 jp say
player_nothing:
 ld hl,fx_no
 jp playfx
climb:                          ; IX goes to floor A
 ld (ix+NX),a
 ld (ix+ST),1
 ld (ix+TM),36
 ld (ix+YO),0
 ret
stairs:                         ; IX is between floors
 dec (ix+TM)
 ret nz
 ld (ix+ST),0
 ld a,(ix+FL)
 ld b,a
 ld a,(ix+NX)
 ld (ix+FL),a
 add a,b                        ; 0+1 = left stairs, 1+2 = right stairs
 cp 2
 ld a,WALKL
 jr c,stairs_at
 ld a,WALKR
stairs_at:
 ld (ix+XP),a
 ret
left:                           ; IX moves by DE (8.8)
 ld l,(ix+XF)
 ld h,(ix+XP)
 or a
 sbc hl,de
 jr moved
right:
 ld l,(ix+XF)
 ld h,(ix+XP)
 add hl,de
moved:
 ld (ix+XF),l
 ld (ix+XP),h
 inc (ix+PH)
 ld (ix+MV),1
 ret

ring:
 ld a,(bellt)
 or a
 ret nz
 ld a,100
 ld (bellt),a
 ld hl,fx_bell
 call playfx
 ld hl,m_ding
 ld a,(trip)
 or a
 jr z,ring_say
 ld hl,m_ding2
ring_say:
 call say
 ld a,(YOU+FL)
 ld c,a                         ; those already here stay; the nearest three others come
 ld e,3                         ; how many more may come
 ld d,0                         ; floors away
ring_far:
 ld ix,ents+16
 ld b,5
ring_each:
 push bc
 push de
 ld a,(ix+FL)
 sub c
 jp p,ring_above
 neg
ring_above:
 cp d
 jr nz,ring_next
 or a
 jr z,ring_call                 ; already here
 ld a,e
 or a
 jr z,ring_next                 ; enough
 pop de
 dec e
 push de
ring_call:
 ld (ix+GF),c
 ld (ix+HU),1
 ld (ix+TM),1
 ld (ix+SY),34
 call nearbell
ring_next:
 ld de,16
 add ix,de
 pop de
 pop bc
 djnz ring_each
 inc d
 ld a,d
 cp 3
 jr c,ring_far
 ld ix,HOST
 ld a,(hmood)
 cp 1
 ret z
 ld (ix+GF),c
 ld a,(trip)
 or a
 jr nz,ring_wise
 ld (ix+HU),1
 ld (ix+TM),40                  ; after a moment's thought
 xor a
 ld (hmood),a
 jr nearbell
ring_wise:                      ; second trip: he comes at once, straight to the bell
 ld (ix+HU),2
 ld (ix+TM),1
 xor a
 ld (hmood),a
 ld hl,bells
 ld b,0
 add hl,bc
 ld a,(hl)
 ld (ix+GX),a
 ret
nearbell:                       ; a place within 64 of this floor's bell
 ld hl,bells
 ld b,0
 add hl,bc
 ld b,(hl)
 call rnd
 and 127
 sub 64
 add a,b
 ld (ix+GX),a
 ret

; ---------------------------------------------------------------- everyone else
people:
 ld hl,bellt
 ld a,(hl)
 or a
 jr z,people_quiet
 dec (hl)
people_quiet:
 ld ix,ents
 ld b,7
people_each:
 push bc
 call one
 ld de,16
 add ix,de
 pop bc
 djnz people_each
 ret
one:
 ld (ix+MV),0
 ld a,(ix+ST)
 or a
 jp nz,stairs
 ld a,(tick)
 and 15
 jr nz,one_same
 ld a,(ix+SY)
 or a
 jr z,one_same
 dec (ix+SY)
one_same:
 ld a,(ix+TM)                   ; standing about
 or a
 jr z,one_go
 dec (ix+TM)
 ret nz
 ld a,(ix+HU)
 or a
 ret nz
 ld a,(ix+FL)
 cp (ix+GF)
 ret nz
 jp choose
one_go:
 ld a,(ix+FL)
 cp (ix+GF)
 ld c,(ix+GX)
 jr z,one_walk
 ld c,WALKL                     ; which stairs?
 or a
 jr z,one_walk
 cp 2
 jr z,one_r
 ld a,(ix+GF)
 or a
 jr z,one_walk
one_r: ld c,WALKR
one_walk:
 ld a,c
 sub (ix+XP)
 jr z,one_there
 jr c,one_l
 cp 2
 jr c,one_there
 ld (ix+FC),0
 call speed
 jp right
one_l: cp $FF
 jr nc,one_there
 ld (ix+FC),1
 call speed
 jp left
one_there:
 ld a,(ix+FL)
 cp (ix+GF)
 jr z,one_arrived
 cp 1                           ; one flight at a time, so always by the middle floor
 ld a,1
 jp nz,climb
 ld a,(ix+GF)
 jp climb
one_arrived:
 ld a,(ix+HU)                   ; the host at a bell he ran to: he looks about
 cp 2
 jr nz,one_settle
 ld a,2
 ld (hmood),a
 ld a,SEARCH
 ld (htime),a
 ld hl,fx_what
 call playfx
 call shoo
one_settle:
 ld (ix+HU),0
 call rnd
 and 127
 add a,24
 ld (ix+TM),a
 ret
shoo:                           ; second trip: he breaks up the gathering at the bell, one by one
 push ix
 ld hl,m_along
 call say
 pop ix
 ld c,(ix+FL)
 push ix
 ld ix,ents+16
 ld b,5
 ld h,SHOOFIRST
shoo_each:
 ld a,(ix+GF)
 cp c
 jr nz,shoo_next
 ld a,1                         ; off to the middle floor, or from it up or down
 cp c
 jr nz,shoo_to
 ld a,b
 and 1
 add a,a
shoo_to:
 ld (ix+GF),a
 ld a,b
 add a,a
 add a,a
 add a,a
 add a,a
 add a,a
 add a,40
 ld (ix+GX),a
 ld (ix+HU),1
 ld (ix+TM),h
 ld (ix+SY),20
 ld a,h
 add a,SHOOGAP
 ld h,a
shoo_next:
 ld de,16
 add ix,de
 djnz shoo_each
 pop ix
 ret
speed:                          ; DE = how fast IX walks
 ld a,ixl
 cp low HOST
 jr z,speed_host
 cp low DOG
 ld de,$0130
 ret z
 ld de,$0068
 ld a,(ix+HU)
 or a
 ret z
 ld de,$0120
 ret
speed_host:
 ld a,(hmood)
 dec a
 ld de,$0148
 ret z
 ld a,(ix+HU)
 cp 2                           ; running to a bell
 ret z
 ld de,$00B0
 or a
 ret z
 ld de,$0100
 ret
guard:                          ; with the cake gone, the host stands by the front door
 ld (ix+GF),2
 ld (ix+GX),40
 ld (ix+HU),1
 ret
choose:                         ; somewhere new to stand
 ld a,(cake)
 or a
 jr z,choose_any
 ld a,ixl
 cp low HOST
 jr z,guard
choose_any:
 ld a,ixl
 cp low DOG
 ret z
 call rnd
 and 127
 ld b,a
 call rnd
 and 63
 add a,b
 add a,28
 ld (ix+GX),a
 ld a,ixl
 cp low HOST
 jr z,choose_roam
 ld a,(ix+SY)
 or a
 ret nz
 call rnd
 and 1
 ret nz                         ; half the time, another floor
choose_roam:
 call rnd
 and 3
 cp 3
 ret z
 ld (ix+GF),a
 ret

; ---------------------------------------------------------------- are you the fifth?
crowd:
 ld a,(YOU+ST)
 or a
 ld a,0
 jr nz,crowd_set
 ld a,(YOU+FL)
 ld c,a
 ld hl,ents
 ld de,16
 ld b,7
 ld e,0                         ; E counts the others on your floor
crowd_each:
 ld a,(hl)
 cp c
 jr nz,crowd_no
 inc hl
 inc hl
 inc hl
 inc hl
 ld a,(hl)
 dec hl
 dec hl
 dec hl
 dec hl
 or a
 jr nz,crowd_no
 inc e
crowd_no:
 ld a,l
 add a,16
 ld l,a
 djnz crowd_each
 ld a,(YOU+YO)                  ; head above the crowd
 cp 3
 ld a,0
 jr nc,crowd_set
 ld a,e
 cp 4
 ld a,0
 jr c,crowd_set
 inc a
crowd_set:
 ld (hidden),a
 ld hl,was
 cp (hl)
 ret z
 ld (hl),a
 or a
 ld hl,fx_seen
 jr z,crowd_cue
 ld hl,crowds
 inc (hl)
 ld a,(told)                    ; the first time, say what happened
 or a
 jr nz,crowd_told
 inc a
 ld (told),a
 ld hl,m_vanish
 call say
crowd_told:
 ld hl,fx_gone
crowd_cue:
 ld a,(YOU+YO)
 or a
 ret nz
 jp playfx

; ---------------------------------------------------------------- the host
watch:
 ld ix,HOST
 ld a,(ix+ST)
 or a
 jr z,watch_floor
 ld a,(YOU+ST)                  ; both on the stairs: the same stairs?
 or a
 ret z
 ld a,(YOU+FL)
 ld b,a
 ld a,(YOU+NX)
 add a,b
 ld b,a
 ld a,(ix+FL)
 add a,(ix+NX)
 cp b
 ret nz
 ld hl,m_stairs
 ld (why),hl
 jp caught
watch_floor:
 ld hl,0
 ld (why),hl
 ld a,(hmood)                   ; standing about, he glances over his shoulder
 or (ix+MV)
 jr nz,watch_mood
 ld a,(trip)                    ; second trip: he glances round twice as often
 or a
 ld b,31
 jr z,watch_often
 ld b,15
watch_often:
 ld a,(tick)
 and b
 jr nz,watch_mood
 ld a,(cake)                    ; on guard, or by the door, he only looks inward
 or a
 jr nz,watch_inward
 ld a,(trip)
 or a
 jr z,watch_either
 ld a,(ix+FL)
 cp 2
 jr nz,watch_either
 ld a,(ix+XP)
 cp 48
 jr nc,watch_either
watch_inward:
 xor a
 jr watch_turn
watch_either:
 call rnd
 and 1
watch_turn:
 ld (ix+FC),a
watch_mood:
 ld a,(hmood)
 cp 2
 jr nz,watch_look
 ld hl,htime                    ; puzzled: looks both ways, then gets on
 dec (hl)
 jr nz,watch_glance
 xor a
 ld (hmood),a
 ld (ix+TM),1
 ret
watch_glance:
 ld (ix+TM),2
 ld a,(hl)
 and 31
 jr nz,watch_look
 ld a,(ix+FC)
 xor 1
 ld (ix+FC),a
watch_look:
 ld a,(YOU+ST)
 or a
 jr nz,watch_lost
 ld a,(YOU+FL)
 cp (ix+FL)
 jr nz,watch_lost
 ld a,(hidden)
 or a
 jr nz,watch_lost
 ld a,(YOU+XP)
 sub (ix+XP)
 ld b,0
 jr nc,watch_ahead
 neg
 inc b
watch_ahead:
 ld c,a                         ; distance, and B = which side
 ld a,(hmood)
 dec a
 jr z,watch_sees                     ; once he's after you he doesn't need to turn round
 ld a,b
 cp (ix+FC)
 jr nz,watch_lost
 ld a,c
 cp 120
 jr nc,watch_lost
 ld hl,seen
 inc (hl)
 ld a,(hl)
 cp 12
 ret c
 ld a,1
 ld (hmood),a
 ld hl,fx_bang
 call playfx
watch_sees:
 ld a,200
 ld (htime),a
 ld a,(YOU+XP)
 ld (ix+GX),a
 ld a,(YOU+FL)
 ld (ix+GF),a
 ld (ix+TM),0
 ld a,c
 cp 10
 ret nc
 ld a,(YOU+YO)                  ; you can't be caught in mid-air
 or a
 ret nz
 jp caught
watch_lost:
 xor a
 ld (seen),a
 ld a,(hmood)
 dec a
 ret nz
 ld a,(YOU+FL)                  ; on another floor: follow for a while
 cp (ix+FL)
 jr z,watch_vanished
 ld (ix+GF),a
 ld (ix+TM),0
 ld hl,htime
 dec (hl)
 ret nz
watch_vanished:
 ld a,(YOU+ST)
 or a
 jr nz,watch_follow
 ld a,2
 ld (hmood),a
 ld a,130
 ld (htime),a
 ld hl,fx_what
 jp playfx
watch_follow:
 ld a,(YOU+NX)
 ld (ix+GF),a
 ld (ix+TM),0
 ret
caught:
 ld a,2
 ld (mode),a
 ld a,150
 ld (mtime),a
 xor a
 ld (hmood),a
 ld (ix+GF),a
 ld (ix+TM),60
 ld hl,tries
 dec (hl)
 push af
 call showtries
 ld hl,fx_out
 call playfx
 pop af
 ld a,(tries)
 or a
 jr nz,caught_again
 ld a,4
 ld (mode),a
 ld hl,m_over
 jp say
caught_again:
 dec a
 ld hl,m_out2
 jr z,caught_say
 ld hl,m_out1
caught_say:
 ld de,(why)
 ld a,d
 or a
 jp z,say
 ex de,hl
 jp say

; ---------------------------------------------------------------- the dog
doglogic:
 ld a,(trip)                    ; full of cake, the dog stays put
 or a
 ret nz
 ld a,(cake)
 or a
 ret z
 ld ix,DOG
 ld a,(YOU+ST)
 or a
 ret nz
 ld a,(YOU+FL)
 ld (ix+GF),a
 cp (ix+FL)
 ld a,0
 ld (ix+TM),a
 jr nz,doglogic_bark
 ld a,(YOU+XP)                  ; keeps about 20 pixels behind the cake
 sub (ix+XP)
 ld b,-20
 jr nc,doglogic_right
 neg
 ld b,20
doglogic_right:
 cp 24
 jr nc,doglogic_come
 ld (ix+TM),2
 jr doglogic_bark
doglogic_come:
 ld a,(YOU+XP)
 add a,b
 ld (ix+GX),a
doglogic_bark:
 ld hl,barkt
 dec (hl)
 ret nz
 ld (hl),0
 ld a,(ix+ST)
 or a
 ret nz
 ld hl,fx_bark
 call playfx
 ld hl,m_woof
 call say
 ret

; ---------------------------------------------------------------- sprites
draw:
 ld ix,ents
 ld iy,cast
 ld hl,oam
 ld b,8
draw_each:
 push bc
 ld a,(ix+ST)
 or a
 jr z,draw_here
 ld b,8
draw_off: ld (hl),209
 inc hl
 djnz draw_off
 jr draw_next
draw_here:
 call top
 ld c,a
 ld (hl),a                      ; head
 inc hl
 ld a,(ix+XP)
 ld (hl),a
 inc hl
 ld a,(iy+0)
 bit 0,(ix+FC)
 jr z,draw_hr
 add a,4
draw_hr: ld (hl),a
 inc hl
 ld a,(iy+1)
 ld (hl),a
 inc hl
 ld a,c                         ; body
 add a,16
 ld (hl),a
 inc hl
 ld a,(ix+XP)
 ld (hl),a
 inc hl
 ld a,(ix+PH)
 rrca
 and 4
 bit 0,(ix+MV)
 jr nz,draw_step
 xor a
draw_step:
 bit 0,(ix+FC)
 jr z,draw_br
 add a,8
draw_br: ld c,a
 ld a,b
 cp 1
 jr nz,draw_usual
 ld a,(cake)
 or a
 ld a,B_carry0
 jr nz,draw_lift
draw_usual:
 ld a,(iy+2)
draw_lift:
 add a,c
 ld (hl),a
 inc hl
 ld a,(iy+3)
 ld (hl),a
 inc hl
draw_next:
 ld de,16
 add ix,de
 ld de,4
 add iy,de
 pop bc
 dec b
 jp nz,draw_each
 ld ix,YOU                      ; the cake rides above your head, whoever else is here
 ld a,(cake)
 or a
 jr z,draw_nocake
 ld a,(ix+ST)
 or a
 jr nz,draw_nocake
 ld a,(mode)
 cp 1
 jr nz,draw_nocake
 call top
 sub 10
 ld (hl),a
 inc hl
 ld a,(ix+XP)
 ld (hl),a
 inc hl
 ld a,(trip)
 or a
 ld a,S_cake
 ld b,15
 jr z,draw_carry
 ld a,S_gift
 ld b,13
draw_carry:
 ld (hl),a
 inc hl
 ld (hl),b
 inc hl
draw_nocake:
 ld a,(hidden)                  ; hidden: a marker above the crowd shows where you are
 or a
 jr z,draw_nohere
 ld a,(cake)                    ; carrying, the cake or present shows it already
 or a
 jr nz,draw_nohere
 ld a,(mode)
 cp 1
 jr nz,draw_nohere
 call top
 sub 11
 ld (hl),a
 inc hl
 ld a,(ix+XP)
 ld (hl),a
 inc hl
 ld (hl),S_here
 inc hl
 ld (hl),15
 inc hl
draw_nohere:
 ld ix,HOST
 ld a,(hmood)
 or a
 jr z,draw_nomark
 ld b,a
 ld a,(ix+ST)
 or a
 jr nz,draw_nomark
 call top
 sub 14
 ld (hl),a
 inc hl
 ld a,(ix+XP)
 ld (hl),a
 inc hl
 ld a,S_bang
 dec b
 jr z,draw_mark
 ld a,S_what
draw_mark:
 ld (hl),a
 inc hl
 ld (hl),15
 inc hl
draw_nomark:
 ld ix,ents                     ; people on the stairs stand in the doorway: the one they left, then
 ld iy,cast                     ; the one they're reaching. They come after you in the list, so they
 ld bc,8*256+6                  ; can never push you off a line. Six fit in what's left of the 32.
draw_climb:
 ld a,(ix+ST)
 or a
 jp z,draw_climb_next
 ld a,c
 or a
 jp z,draw_climb_next
 ld a,b                         ; you, only while playing
 dec a
 jr nz,draw_climb_ok
 ld a,(mode)
 cp 1
 jp nz,draw_climb_next
draw_climb_ok:
 dec c
 push bc
 ld b,(ix+FL)
 ld c,(ix+NX)
 ld a,b
 add a,c
 cp 2
 ld a,WALKL
 jr c,draw_climb_x
 ld a,WALKR
draw_climb_x:
 ld e,a
 ld a,(ix+TM)
 cp 19
 ld a,b
 jr nc,draw_climb_y
 ld a,c
draw_climb_y:
 push hl
 ld c,a
 ld b,0
 ld hl,floory
 add hl,bc
 ld d,(hl)
 pop hl
 ld (hl),d                      ; head
 inc hl
 ld (hl),e
 inc hl
 ld a,(iy+0)
 bit 0,(ix+FC)
 jr z,draw_climb_h
 add a,4
draw_climb_h:
 ld (hl),a
 inc hl
 ld a,(iy+1)
 ld (hl),a
 inc hl
 ld a,d                         ; body
 add a,16
 ld (hl),a
 inc hl
 ld (hl),e
 inc hl
 ld a,(iy+2)
 bit 0,(ix+FC)
 jr z,draw_climb_b
 add a,8
draw_climb_b:
 ld (hl),a
 inc hl
 ld a,(iy+3)
 ld (hl),a
 inc hl
 pop bc
draw_climb_next:
 ld de,16
 add ix,de
 ld de,4
 add iy,de
 dec b
 jp nz,draw_climb
 ld (hl),208                    ; nothing after this
 ld a,(tick)
 ld (drawn),a
 ret
top:                            ; A = sprite y for IX's head
 push hl
 ld e,(ix+FL)
 ld d,0
 ld hl,floory
 add hl,de
 ld a,(hl)
 sub (ix+YO)
 pop hl
 ret

; ---------------------------------------------------------------- sound: a waltz on two voices, effects on the third
playfx:
 ld (fx),hl
 xor a
 ld (fxt),a
 ret
psg:                            ; register A = E
 out ($A0),a
 ld a,e
 out ($A1),a
 ret
sound:
 ld hl,fxt
 ld a,(hl)
 or a
 jr z,sound_nextfx
 dec (hl)
 jr sound_music
sound_nextfx:
 ld hl,(fx)
 ld a,h
 or a
 jr z,sound_music
 ld a,(hl)                      ; frames, volume, period low, high
 or a
 jr nz,sound_note
 ld h,a
 ld l,a
 ld (fx),hl
 ld e,0
 ld a,10
 call psg
 jr sound_music
sound_note:
 dec a
 ld (fxt),a
 inc hl
 ld e,(hl)
 ld a,10
 call psg
 inc hl
 ld e,(hl)
 ld a,4
 call psg
 inc hl
 ld e,(hl)
 ld a,5
 call psg
 inc hl
 ld (fx),hl
sound_music:
 ld hl,mbeat
 dec (hl)
 jp p,sound_fade
 ld a,(hmood)                   ; the band plays faster when he's after you
 dec a
 ld a,17
 jr nz,sound_slow
 ld a,10
sound_slow: ld (hl),a
 ld a,(mpos)
 ld e,a
 inc a
 cp 48
 jr c,sound_on
 xor a
sound_on: ld (mpos),a
 ld d,0
 ld hl,bass
 add hl,de
 ld a,(hl)
 or a
 jr z,sound_nobass
 push de
 ld c,0
 call setnote
 ld a,9
 ld (vola),a
 pop de
sound_nobass:
 ld hl,tune
 add hl,de
 ld a,(hl)
 or a
 jr z,sound_fade
 ld c,2
 call setnote
 ld a,10
 ld (volb),a
sound_fade:
 ld a,(tick)
 and 3
 jr nz,sound_vol
 ld hl,vola
 call sound_down
 ld hl,volb
 call sound_down
sound_vol:
 ld a,(vola)
 ld e,a
 ld a,8
 call psg
 ld a,(volb)
 ld e,a
 ld a,9
 jp psg
sound_down:
 ld a,(hl)
 or a
 ret z
 dec (hl)
 ret
setnote:                        ; note A to the voice whose period is register C
 add a,a
 ld e,a
 ld d,0
 ld hl,notes-2
 add hl,de
 ld e,(hl)
 ld a,c
 call psg
 inc hl
 ld e,(hl)
 ld a,c
 inc a
 jp psg

; ---------------------------------------------------------------- tables
floory: db 31,87,143
bells: db 88,128,168
arc: db 3,6,8,10,12,13,14,14,15,15,15,14,14,13,12,10,8,6,3,0
arcend:
;        head     colour body      colour
cast: db H_host,15,B_tails0,1
 db H_lady,11,B_gown0,7
 db H_gent,15,B_suit0,14
 db H_hat,1,B_gown0,13
 db H_curls,11,B_gown0,15
 db H_tall,1,B_suit0,11
 db H_dog,15,B_dog0,15
 db H_you,15,B_suit0,11
;   fl xf  x  di st tm gf gx  hu sy
starts:
 db 1,0, 40, 0,0,20, 2, 60,0, 0,0,0,0,0,0,0
 db 2,0, 92, 0,0,90, 2,110,0,38,0,0,0,0,0,0
 db 2,0,130, 1,0,60, 2,120,0,38,0,0,0,0,0,0
 db 2,0,160, 1,0,70, 2,150,0,38,0,0,0,0,0,0
 db 1,0,196, 0,0, 8, 2,180,0,38,0,0,0,0,0,0
 db 0,0,140, 1,0,90, 0, 80,0,30,0,0,0,0,0,0
startdog:
 db 0,0,176, 1,0, 0, 0,176,0, 0,0,0,0,0,0,0
startyou:
 db 2,0, 14, 0,0, 0, 2, 14,0, 0,0,0,0,0,0,0
starts2:                        ; second trip: he's by the front door, two guests are about to go up,
 db 2,0, 40, 0,0,200, 2, 40,0, 0,0,0,0,0,0,0
 db 2,0, 92, 0,0,150, 1, 60,0,38,0,0,0,0,0,0
 db 2,0,130, 1,0,170, 1,120,0,38,0,0,0,0,0,0
 db 1,0,228, 1,1, 50, 2,180,0,38,0,0,0,2,0,0  ; and one is coming down: when she arrives, you vanish
 db 1,0,196, 0,0, 8, 2,180,0,38,0,0,0,0,0,0
 db 0,0,140, 1,0,90, 0, 80,0,30,0,0,0,0,0,0
m_title: db "STEAL THE CAKE. PRESS SPACE.",0
m_rule: db "FOUR OTHERS ON A FLOOR HIDE YOU.",0
m_vanish: db "YOU'VE VANISHED INTO THE CROWD.",0
m_none: db 0
m_tries: db "TRIES ",0
m_ding: db "DING DING!",0
m_cake: db "YOU HAVE THE CAKE. SO DOES HE.",0
m_woof: db "WOOF!",0
m_out1: db "SO SORRY. PRIVATE PARTY.",0
m_out2: db "OH. IT'S YOU AGAIN.",0
m_stairs: db "YOU MET ON THE STAIRS.",0
m_over: db "THE HOST IS KEEPING YOUR HAT.",0
m_won: db "NOBODY SAW A THING. WOOF.",0
m_trip2: db "NOW FOR THE DOG'S PRESENT.",0
m_gift: db "YOU HAVE THE PRESENT.",0
m_ding2: db "DING DING! HE'S ON HIS WAY.",0
m_along: db "MOVE ALONG, PLEASE.",0
m_won2: db "NOBODY SAW A THING. AGAIN.",0
; frames, volume, period
fx_jump: db 2,9
 dw 420
 db 2,9
 dw 360
 db 2,8
 dw 300
 db 0
fx_step: db 1,6
 dw 1400
 db 0
fx_no: db 3,9
 dw 1800
 db 0
fx_bell: db 4,14
 dw 53
 db 4,10
 dw 53
 db 4,14
 dw 53
 db 4,11
 dw 53
 db 6,8
 dw 53
 db 8,5
 dw 53
 db 0
fx_cake: db 4,12
 dw 214
 db 4,12
 dw 170
 db 4,12
 dw 143
 db 8,12
 dw 107
 db 0
fx_gone: db 3,9
 dw 200
 db 3,8
 dw 280
 db 3,6
 dw 400
 db 0
fx_seen: db 3,9
 dw 400
 db 3,9
 dw 280
 db 3,9
 dw 200
 db 0
fx_bang: db 3,14
 dw 160
 db 3,14
 dw 120
 db 8,13
 dw 80
 db 0
fx_what: db 6,11
 dw 260
 db 6,11
 dw 210
 db 0
fx_bark: db 2,14
 dw 500
 db 3,13
 dw 700
 db 5,0
 dw 700
 db 2,14
 dw 480
 db 4,13
 dw 720
 db 0
fx_out: db 8,13
 dw 285
 db 8,13
 dw 320
 db 8,13
 dw 381
 db 20,12
 dw 428
 db 0
fx_win: db 6,13
 dw 214
 db 6,13
 dw 170
 db 6,13
 dw 143
 db 6,13
 dw 107
 db 6,13
 dw 143
 db 20,13
 dw 107
 db 0
; 1 C3 2 D3 3 E3 4 F3 5 G3 6 A3 7 B3 8 C4 9 D4 10 E4 11 F4 12 G4 13 A4 14 B4 15 C5 16 D5 17 E5 18 F5 19 G5
notes: dw 855,762,679,641,571,508,453,428,381,339,320,285,254,226,214,190,170,160,143
bass: db 1,8,8, 5,8,8, 2,9,9, 5,9,9, 2,11,11, 5,9,9, 1,10,10, 5,8,8
 db 1,8,8, 3,8,8, 4,11,11, 6,11,11, 5,9,9, 7,9,9, 1,8,5, 1,0,0
tune: db 17,0,15, 12,0,15, 16,0,14, 12,0,0, 16,0,18, 14,0,16, 17,0,15, 12,0,0
 db 17,0,19, 15,0,17, 18,0,17, 16,0,13, 14,0,16, 12,0,14, 15,0,0, 0,0,0
pat: incbin "art/pat.bin"
col: incbin "art/col.bin"
cakepic: incbin "art/cake.bin"
nocakepic: incbin "art/nocake.bin"
giftpic: incbin "art/gift.bin"
font: incbin "art/font.bin"
spr: incbin "art/spr.bin"
sprend:
 ds $C000-$
