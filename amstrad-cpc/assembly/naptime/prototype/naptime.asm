; Naptime: one-street prototype for the Amstrad CPC.
; You drive the tram. The baby is forty metres tall and wants it.
; The arm comes down wherever the tram was, so mind where you tempt it.

screen equ $c000
bg equ $ad40                    ; the street as it stands now, 80 bytes by 52 lines
vars equ $bd80
stk equ $bf00
HEADY equ 36
BODYY equ 100
STREETY equ 120
ROADY equ 172
TRAMY equ 174-2
ARMY equ 102
REACH equ 16                    ; how near the tram must be before the baby grabs
CATCH equ 12                    ; how near the hand must land
NTIRED equ 200                  ; asleep at this
DROOPY equ 110
YAWNY equ 165
DAYLEN equ 180                  ; minutes from three o'clock to six
MINUTE equ 28                   ; frames

ticks equ vars+0                ; interrupts since the last frame began
frame equ vars+1
mode equ vars+2                 ; 0 title, 1 minding, 2 over
keys equ vars+3                 ; 1 left, 2 right, 4 bell
okeys equ vars+4
hit equ vars+5
tx equ vars+6                   ; tram, in fat pixels
tgone equ vars+7                ; 1 while it's in the baby's mouth
moved equ vars+8
bx equ vars+9                   ; baby, in fat pixels, always even
dcol equ vars+10                ; the column it's drawn at
need equ vars+11                ; which thirds of the baby still need drawing
top equ vars+12
bod equ vars+13
eye equ vars+14
mou equ vars+15
state equ vars+16               ; see the S_ names
stime equ vars+17
att equ vars+18                 ; attention left
excite equ vars+19
cross equ vars+20
tired equ vars+21
target equ vars+22
tbuild equ vars+23              ; building it's after, or 255
rest equ vars+24
stept equ vars+25
bellt equ vars+26
clockt equ vars+27
minutes equ vars+28
blink equ vars+29
armcol equ vars+30
armon equ vars+31
shake equ vars+32
happy equ vars+33
seed equ vars+34                ; 2
msgt equ vars+36
wide equ vars+37
late equ vars+38
fxa equ vars+40                 ; 2, then 1 timer; the same again for the second voice
fxb equ vars+43
munchn equ vars+46
bst equ vars+47                 ; 4: 0 whole, 1 knocked about, 2 gone
tmp equ vars+51
meter equ vars+52
score equ vars+53
endok equ vars+54
ink equ vars+55
said equ vars+56
gapn equ vars+57
pay equ vars+60                 ; coins left, of eight
parkn equ vars+59               ; steps taken among the flowers
lively equ vars+58              ; frames since the tram last moved or rang, counting down

S_LOOK equ 0                    ; following, or losing interest
S_RAISE equ 1                   ; arm up: your warning
S_SLAM equ 2
S_MUNCH equ 3
S_CRY equ 4
S_SLEEP equ 5
S_FLOWER equ 6
PARK equ 118                    ; the baby's middle is in the park from here

 org 0
 jp start
 ds $38-$
 jp tick
start:
 ld sp,stk
 ld hl,vars
 ld de,vars+1
 ld bc,127
 ld (hl),0
 ldir
 ld hl,$a7c3
 ld (seed),hl
 call vicious                   ; display chips and colours
 im 1
 ei
 call fresh
 call title
main:
 ld hl,frame
 ld a,(hl)
mwait: cp (hl)
 jr z,mwait
 call doshake
 call drawtram
 call drawbaby
 call sound
 call readkeys
 ld a,(mode)
 or a
 jr z,mtitle
 dec a
 jr z,mplay
 ld hl,stime                    ; over: a moment to read it, then a key
 ld a,(hl)
 or a
 jr z,mover
 dec (hl)
 jr mend
mover: ld a,(hit)
 and 4
 call nz,begin
 jr mend
mtitle:
 call blinking
 call face
 ld a,(hit)
 and 4
 call nz,begin
 jr mend
mplay:
 call drive
 call mind
 ld a,(pay)                     ; nothing left to look after
 or a
 jr nz,mplay1
 ld a,(state)
 or a
 ld hl,m_gone
 call z,over
 jr mend
mplay1: call clock
mend:
 ld hl,gapn                     ; count any frame we missed
 ld a,(frame)
 ld b,a
 sub (hl)
 ld (hl),b
 cp 2
 jp c,main
 ld hl,late
 inc (hl)
 jp main

; ---------------------------------------------------------------- the display
tick: push af
 push bc
 ld b,$f5
 in a,(c)
 rra
 jr c,tick1
 ld a,(ticks)
 inc a
 ld (ticks),a
 cp 2
 jr nz,tick2
 ld bc,$7f8c                    ; below the words: sixteen colours
 out (c),c
tick2: pop bc
 pop af
 ei
 ret
tick1: xor a
 ld (ticks),a
 ld bc,$7f8d                    ; the words: sharp, four colours
 out (c),c
 ld a,(frame)
 inc a
 ld (frame),a
 jr tick2
vicious:
 ld bc,$f782
 out (c),c
 ld hl,crtc+13
 ld a,13
vic1: ld b,$bc
 out (c),a
 ld c,(hl)
 ld b,$bd
 out (c),c
 dec hl
 dec a
 jp p,vic1
 ld hl,inks
 xor a
vic2: ld b,$7f
 out (c),a
 ld c,(hl)
 out (c),c
 inc hl
 inc a
 cp 17
 jr nz,vic2
 ld bc,$7f8d
 out (c),c
 ld e,7                         ; sound chip: two tones and a noise
 ld a,%00101100
 jp psg
crtc: db 63,40,46,$8e,38,0,25,30,0,7,0,0,$30,0
inks: db $5b,$54,$4c,$4b,$47,$4e,$4f,$4a,$56,$5a,$44,$57,$40,$5c,$43,$5e,$54
doshake:
 ld a,(ticks)                   ; only while the beam is off the picture
 or a
 ret nz
 ld hl,shake
 ld a,(hl)
 or a
 ret z
 dec (hl)
 ld e,46
 jr z,shake1
 rra
 jr c,shake1
 inc e
shake1: ld bc,$bc02
 out (c),c
 ld b,$bd
 out (c),e
 ret

; ---------------------------------------------------------------- a fresh street
fresh:
 ld hl,screen
 ld de,screen+1
 ld bc,$3fff
 ld (hl),0
 ldir
 ld hl,street
 ld de,bg
 ld bc,4160
 ldir
 xor a                          ; the road
fresh1: ld c,a
 add a,ROADY
 call rowof
 ld e,c
 ld d,0
 push hl
 ld hl,roadb
 add hl,de
 ld a,(hl)
 pop hl
 ld b,80
fresh2: ld (hl),a
 inc hl
 djnz fresh2
 ld a,c
 inc a
 cp 28
 jr nz,fresh1
 xor a                          ; and the street
 ld b,80
 call showbg
 ld hl,bst
 ld b,4
fresh3: ld (hl),0
 inc hl
 djnz fresh3
 xor a
 ld (top),a
 ld (bod),a
 ld (state),a
 ld (cross),a
 ld (tired),a
 ld (tgone),a
 ld (armon),a
 ld (excite),a
 ld (happy),a
 ld (rest),a
 ld (minutes),a
 ld (said),a
 ld (parkn),a
 ld (lively),a
 ld a,255
 ld (eye),a
 ld (mou),a
 ld (tbuild),a
 ld (meter),a
 ld a,7
 ld (need),a
 ld a,28
 ld (bx),a
 ld a,80
 ld (tx),a
 ld a,(bx)
 rrca
 sub 12
 ld (dcol),a
 ret
title:
 xor a
 ld (mode),a
 ld a,3
 ld (att),a
 call wipe
 ld a,$0f
 ld (ink),a
 ld hl,m_title
 ld de,16
 call print
 ld a,$f0
 ld (ink),a
 ld hl,m_title1
 ld de,40+6
 call print
 ld hl,m_title2
 ld de,80+14
 jp print
begin:
 call fresh
 ld a,1
 ld (mode),a
 ld a,200
 ld (att),a
 ld a,MINUTE
 ld (clockt),a
 call wipe
 ld hl,m_begin
 call say
 call showclock
 ld hl,m_pay
 ld de,0
 call print
 call showpay
 ld hl,m_sleepy
 ld de,21
 call print
 jp showmeter
rowof:                          ; A = line; HL = its address. Uses A only
 push de
 ld l,a
 ld h,0
 add hl,hl
 ld de,rows
 add hl,de
 ld a,(hl)
 inc hl
 ld h,(hl)
 ld l,a
 pop de
 ret
bgof:                           ; A = street line; HL = its copy in memory
 push de
 ld l,a
 ld h,0
 add hl,hl
 add hl,hl
 add hl,hl
 add hl,hl
 ld d,h
 ld e,l
 add hl,hl
 add hl,hl
 add hl,de
 ld de,bg
 add hl,de
 pop de
 ret
showbg:                         ; copy the street to the screen: A = column, B = how many
 ld (tmp),a
 ld a,b
 ld (wide),a
 ld c,0
showbg1: ld a,(tmp)
 ld e,a
 ld d,0
 ld a,c
 call bgof
 add hl,de
 push hl
 ld a,c
 add a,STREETY
 call rowof
 add hl,de
 pop de
 ex de,hl
 push bc
 ld a,(wide)
 ld c,a
 ld b,0
 ldir
 pop bc
 inc c
 ld a,c
 cp 52
 jr nz,showbg1
 ret

; ---------------------------------------------------------------- the baby, a third at a time
drawbaby:
 ld a,(armon)
 or a
 jp nz,drawhand
 ld a,(need)
 rra
 jr c,third0
 rra
 jr c,third1
 rra
 ret nc
 ld hl,need
 res 2,(hl)
 call bodyart                   ; the bottom third, behind the buildings
 ld bc,24*36
 add hl,bc
 ex de,hl
 ld a,16
 ld b,36
 jp behind
third1: ld hl,need
 res 1,(hl)
 call bodyart
 push hl
 ld ix,rows+BODYY*2
 ld b,20
 call insky
 pop hl
 ld bc,24*20
 add hl,bc
 ex de,hl
 xor a
 ld b,16
 jp behind
third0: ld hl,need
 res 0,(hl)
 ld a,(top)
 ld hl,tops
 ld de,24*64
 call nth
 ld ix,rows+HEADY*2
 ld b,64
insky:                          ; B lines of 24 bytes from HL, on plain sky, wiping a column each side
 ld a,b
 ld c,255
insky1: push af
 ex de,hl
 ld l,(ix+0)
 ld h,(ix+1)
 inc ix
 inc ix
 ld a,(dcol)
 dec a
 add a,l
 ld l,a
 jr nc,insky2
 inc h
insky2: ex de,hl
 xor a
 ld (de),a
 inc de
 rept 24
 ldi
 endm
 ld (de),a
 pop af
 dec a
 ld c,255
 jp nz,insky1
 ret
bodyart: ld a,(bod)
 ld hl,bodies
 ld de,24*72
nth: or a                       ; HL + A x DE
 ret z
nth1: add hl,de
 dec a
 jr nz,nth1
 ret
behind:                         ; B lines of 24 bytes from DE, starting at street line A, wherever the street lets it show
 push af
 add a,STREETY
 ld l,a
 ld h,0
 add hl,hl
 push bc
 ld bc,rows
 add hl,bc
 pop bc
 push hl
 pop ix
 pop af
 call bgof
 ld a,b
 ld (tmp),a
 ld a,(dcol)
 dec a
 ld c,a
 ld b,0
 add hl,bc
 ld b,h
 ld c,l
behind1: ld l,(ix+0)
 ld h,(ix+1)
 inc ix
 inc ix
 ld a,(dcol)
 dec a
 add a,l
 ld l,a
 jr nc,behind2
 inc h
behind2: ld a,(bc)
 ld (hl),a
 inc hl
 inc bc
 rept 24
 ld a,(bc)
 or a
 jr nz,$+3
 ld a,(de)
 ld (hl),a
 inc hl
 inc de
 inc bc
 endm
 ld a,(bc)
 ld (hl),a
 ld a,c
 add a,55
 ld c,a
 jr nc,behind3
 inc b
behind3: ld hl,tmp
 dec (hl)
 jp nz,behind1
 ret
; a new expression: paint it into the head we're using, then draw the head again
patch:                          ; HL = picture, DE = where in the head, B = lines, C = bytes across
 push hl
 push de
 push bc
 ld a,(top)
 ld hl,tops
 ld de,24*64
 call nth
 pop bc
 pop de
 add hl,de
 ex de,hl
 pop hl
patch1: push bc
 push de
 ld b,0
 ldir
 pop de
 ld a,e
 add a,24
 ld e,a
 jr nc,patch2
 inc d
patch2: pop bc
 djnz patch1
 ld hl,need
 set 0,(hl)
 ret
seteyes:                        ; A = which
 ld hl,eye
 cp (hl)
 ret z
 ld (hl),a
puteyes: ld a,(eye)
 ld hl,eyeart
 ld de,12*18
 call nth
 ld de,24*22+6
 ld bc,18*256+12
 jr patch
setmouth:
 ld hl,mou
 cp (hl)
 ret z
 ld (hl),a
putmouth: ld a,(mou)
 ld hl,mouthart
 ld de,8*14
 call nth
 ld de,24*47+8
 ld bc,14*256+8
 jr patch
setmunch: ld hl,munch
 ld de,14*26
 call nth
 ld de,24*38+5
 ld bc,26*256+14
 jr patch
settop:                         ; A = which way the arms go beside the head
 ld hl,top
 cp (hl)
 ret z
 ld (hl),a
 call puteyes
 jr putmouth
setbody: ld hl,bod
 cp (hl)
 ret z
 ld (hl),a
 ld hl,need
 set 1,(hl)
 set 2,(hl)
 ret

; ---------------------------------------------------------------- the arm that comes down
drawarm:
 ld a,(target)
 rrca
 and 127
 sub 3
 ld (armcol),a
 ld a,1
 ld (armon),a
 ld de,slamart
 ld ix,rows+ARMY*2
 ld b,70
 jr masked
drawhand:                       ; the part over the road goes on again after the tram
 ld de,slamart+70*6
 ld ix,rows+(ARMY+70)*2
 ld b,22
masked:                         ; six bytes across
 ld c,b
masked1: ld l,(ix+0)
 ld h,(ix+1)
 inc ix
 inc ix
 ld a,(armcol)
 add a,l
 ld l,a
 jr nc,masked2
 inc h
masked2: ld b,6
masked3: ld a,(de)
 or a
 jr z,masked4
 push de
 ld d,mask/256
 ld e,a
 ld a,(de)
 and (hl)
 or e
 ld (hl),a
 pop de
masked4: inc hl
 inc de
 djnz masked3
 dec c
 jr nz,masked1
 ret
cleararm:
 xor a
 ld (armon),a
 ld ix,rows+ARMY*2              ; sky
 ld c,STREETY-ARMY
cleararm1: call armline
 xor a
 ld b,6
cleararm2: ld (hl),a
 inc hl
 djnz cleararm2
 dec c
 jr nz,cleararm1
 ld a,(armcol)                  ; street
 ld b,6
 call showbg
 ld ix,rows+ROADY*2             ; road
 ld de,roadb
 ld c,22
cleararm3: call armline
 ld a,(de)
 inc de
 ld b,6
cleararm4: ld (hl),a
 inc hl
 djnz cleararm4
 dec c
 jr nz,cleararm3
 ld a,7
 ld (need),a
 ret
armline: ld l,(ix+0)
 ld h,(ix+1)
 inc ix
 inc ix
 ld a,(armcol)
 add a,l
 ld l,a
 ret nc
 inc h
 ret

; ---------------------------------------------------------------- the tram
drawtram:
 ld a,(tgone)
 or a
 ret nz
 ld a,(tx)
 sub 12+2
 srl a
 ld c,a
 ld hl,tram0
 jr nc,tram_1
 ld hl,tram1
tram_1: ld ix,rows+TRAMY*2
 ld a,22
tram_2: push af
 ex de,hl
 ld l,(ix+0)
 ld h,(ix+1)
 inc ix
 inc ix
 ld a,l
 add a,c
 ld l,a
 jr nc,tram_3
 inc h
tram_3: ex de,hl
 push bc
 rept 14
 ldi
 endm
 pop bc
 pop af
 dec a
 jr nz,tram_2
 ret
wipetram:                       ; take it off the road
 ld ix,rows+TRAMY*2
 ld de,roadb
 ld b,22
wipet1: ld l,(ix+0)
 ld h,(ix+1)
 inc ix
 inc ix
 ld a,(de)
 inc de
 ld c,80
wipet2: ld (hl),a
 inc hl
 dec c
 jr nz,wipet2
 djnz wipet1
 ret
drive:
 xor a
 ld (moved),a
 ld hl,bellt
 ld a,(hl)
 or a
 jr z,drive1
 dec (hl)
drive1: ld a,(tgone)
 or a
 ret nz
 ld a,(keys)
 ld b,a
 ld a,(tx)
 bit 0,b
 jr z,drive2
 cp 15
 jr c,drive2
 dec a
 ld (moved),a
drive2: bit 1,b
 jr z,drive3
 cp 145
 jr nc,drive3
 inc a
 ld (moved),a
drive3: ld (tx),a
 ld hl,lively
 ld a,(hl)
 or a
 jr z,drive4
 dec (hl)
drive4: ld a,(moved)
 or a
 jr z,drive5
 ld (hl),50
drive5:
 ld a,(hit)
 and 4
 ret z
 ld a,(bellt)
 or a
 ret nz
 ld a,30
 ld (bellt),a
 ld a,255                       ; ding ding
 ld (att),a
 ld a,110
 ld (excite),a
 ld (lively),a
 ld hl,x_bell
 jp playa

; ---------------------------------------------------------------- the baby's mind
mind:
 ld hl,rest
 ld a,(hl)
 or a
 jr z,mind1
 dec (hl)
mind1: ld hl,happy
 ld a,(hl)
 or a
 jr z,mind2
 dec (hl)
mind2: ld hl,excite
 ld a,(hl)
 or a
 jr z,mind3
 dec (hl)
mind3: call blinking
 ld a,(state)
 cp S_RAISE
 jp z,raising
 cp S_SLAM
 jp z,slamming
 cp S_MUNCH
 jp z,munching
 cp S_CRY
 jp z,crying
 cp S_FLOWER
 jp z,picking
 cp S_SLEEP
 ret z
 ; looking
 call face
 ld a,(tired)
 cp NTIRED
 jp nc,sleep
 ld a,(moved)                   ; a moving tram holds its attention; a still one doesn't
 or a
 jr nz,mind5
 ld hl,att
 ld a,(hl)
 or a
 jp z,bored
 dec (hl)
 jr z,mind5
 dec (hl)
mind5: ld a,(att)
 or a
 jr nz,mind6
 ld a,(moved)
 or a
 jp z,bored
 ld a,60                        ; oh, it's going again
 ld (att),a
mind6: ld a,(rest)
 or a
 ret nz
 ld a,(tgone)
 or a
 ret nz
 ld a,(tx)
 ld hl,bx
 sub (hl)
 jr nc,mind7
 neg
mind7: cp REACH+1
 jp c,grab
; shuffle after it
 ld a,(need)
 or a
 ret nz
 ld hl,stept
 dec (hl)
 ret p
 ld (hl),9
 ld a,(excite)
 or a
 jr z,step1
 ld (hl),5
step1: ld a,(tired)
 cp YAWNY
 jr c,step2
 ld a,(hl)
 add a,4
 ld (hl),a
step2: ld hl,bx
 ld a,(tx)
 cp (hl)
 ld a,(hl)
 jr c,step3
 cp 134
 ret nc
 add a,2
 jr step4
step3: cp 27
 ret c
 sub 2
step4: ld (hl),a
 rrca
 and 127
 sub 12
 ld (dcol),a
 ld a,7
 ld (need),a
 ld a,(bod)
 xor 1
 and 1
 ld (bod),a
 ld b,1
 call tire
 ld hl,x_shuffle
 call playb
 ld a,(tired)                   ; until it's really sleepy, flowers are for eating
 cp YAWNY
 ret nc
 ld a,(bx)
 cp PARK
 ret c
 ld hl,parkn
 inc (hl)
 ld a,(hl)
 cp 5
 ret c
 ld (hl),0
 ld a,S_FLOWER
 ld (state),a
 ld a,250
 ld (stime),a
 ld a,6
 call setbody
 ld hl,m_flower
 jp say
picking:
 ld hl,stime
 dec (hl)
 jr z,picked
 ld a,(hl)
 and 15
 ret nz
 ld a,(hl)
 and 16
 ld a,0
 jr z,picking1
 inc a
picking1: call setmouth
 ld a,2
 call seteyes
 ld hl,x_munch
 jp playb
picked: xor a
 call setbody
 ld a,160
 ld (att),a
 ld a,20
 jp calm
grab:                           ; near enough: up goes the arm, unless it's just sitting there
 ld a,(lively)
 or a
 ret z
 ld a,(tx)
 and 254
 ld (target),a
 ld a,255
 ld (tbuild),a
 ld a,30
 jr raise
bored:                          ; nothing to play with, so find something
 ld a,(rest)
 or a
 ret nz
 call nearest
 jr nc,bored1
 ld a,90                        ; nothing in reach either
 ld (att),a
 ret
bored1: ld (tbuild),a
 ld a,c
 ld (target),a
 ld hl,m_bored
 call say
 ld a,70
raise: ld (stime),a
 ld a,S_RAISE
 ld (state),a
 ld a,(target)
 ld hl,bx
 cp (hl)
 ld a,1
 jr c,raise1
 inc a
raise1: push af
 call settop
 pop af
 inc a
 call setbody
 ld hl,x_up
 jp playa
raising:
 call face
 ld a,(tbuild)
 inc a
 jr z,raising1
 ld a,(att)                     ; a bell changes its mind about the building
 or a
 jr z,raising1
 xor a
 ld (state),a
 call settop
 xor a
 jp setbody
raising1: ld hl,stime
 dec (hl)
 ret nz
 ld a,S_SLAM
 ld (state),a
 xor a
 ld (stime),a
 call settop
 ld a,(bod)                     ; arm out
 add a,2
 call setbody
 ld a,(target)                  ; what's underneath?
 call under
 ret nc
 ld a,(tbuild)
 inc a
 ld a,1
 jr z,smash
 inc a
smash:                          ; building E takes A knocks
 ld d,0
 ld hl,bst
 add hl,de
 ld b,a
 ld a,(hl)
 cp 2
 ret nc
 add a,b
 cp 3
 jr c,smash1
 ld a,2
smash1: ld (hl),a
 push de
 push af
 push de
 call showpay
 ld hl,x_lose
 call playa
 pop de
 ld hl,m_hits
 ld a,e
 add a,a
 ld e,a
 add hl,de
 ld a,(hl)
 inc hl
 ld h,(hl)
 ld l,a
 call say
 pop af
 pop de
 push af
 ld hl,bcols
 add hl,de
 ld a,(hl)
 ld (tmp),a
 pop af
 cp 2
 jr z,flat
 ld c,(hl)                      ; knocked about: the top comes off, unevenly
 ld b,8
 ld de,jag
smash2: push bc
 ld a,(de)
 inc de
 push de
 ld b,a
 ld l,c
 ld h,0
 ld de,bg
 add hl,de
 ld de,80
smash3: ld (hl),0
 add hl,de
 djnz smash3
 ld (hl),$c0
 add hl,de
 ld (hl),$c0
 pop de
 pop bc
 inc c
 djnz smash2
 jr smash4
flat: ld c,(hl)
 ld b,0
 ld hl,bg
 add hl,bc
 ex de,hl
 ld hl,rubble
 ld a,52
flat1: ld bc,8
 ldir
 push hl
 ld hl,72
 add hl,de
 ex de,hl
 pop hl
 dec a
 jr nz,flat1
smash4: ld a,(tmp)
 ld b,8
 call showbg
 ld hl,need
 set 1,(hl)
 set 2,(hl)
 ret
bcols: db 2,15,28,41
jag: db 22,28,24,32,26,30,22,27
under:                          ; which building is at A? carry and E
 ld e,0
 ld hl,bcols
under1: push af
 srl a
 sub (hl)
 cp 8
 jr c,under2
 pop af
 inc hl
 inc e
 bit 2,e
 jr z,under1
 or a
 ret
under2: pop af
 scf
 ret
nearest:                        ; nearest building standing within reach: A = which, C = its middle; carry if none
 ld de,$ff00                    ; D = best distance, E = which we're on
 ld a,255
 ld (tmp),a
nearest1: ld hl,bst
 ld c,e
 ld b,0
 add hl,bc
 ld a,(hl)
 cp 2
 jr nc,nearest3
 ld hl,bcols
 add hl,bc
 ld a,(hl)
 add a,4
 add a,a
 ld hl,bx
 sub (hl)
 jr nc,nearest2
 neg
nearest2: cp 25
 jr nc,nearest3
 cp d
 jr nc,nearest3
 ld d,a
 ld a,e
 ld (tmp),a
nearest3: inc e
 bit 2,e
 jr z,nearest1
 ld a,(tmp)
 cp 255
 ccf
 ret c
 ld c,a
 ld b,0
 ld hl,bcols
 add hl,bc
 ld b,a
 ld a,(hl)
 add a,4
 add a,a
 ld c,a
 ld a,b
 or a
 ret
slamming:
 ld hl,stime
 inc (hl)
 ld a,(hl)
 cp 4
 jr z,impact
 cp 18
 jr z,lift
 ret
impact: call drawarm
 ld a,8
 ld (shake),a
 ld hl,x_thump
 call playb
 ld b,2
 jp tire
lift: call cleararm
 xor a
 ld (stime),a
 call setbody
 ld a,(tbuild)
 inc a
 jr nz,eaten
 ld a,(target)                  ; was the tram under it?
 ld hl,tx
 sub (hl)
 jr nc,lift1
 neg
lift1: cp CATCH
 jr c,caught
 ld hl,cross                    ; missed
 inc (hl)
 ld a,(hl)
 cp 3
 jp nc,tantrum
 cp 2
 ld hl,m_cross
 call z,say
 ld a,45
 jr calm
eaten:
 ld a,200
 ld (att),a
 xor a
 ld (cross),a
 ld a,80
calm: ld (rest),a
 ld a,S_LOOK
 ld (state),a
 ret
caught: ld a,1
 ld (tgone),a
 call wipetram
 xor a
 ld (cross),a
 ld a,S_MUNCH
 ld (state),a
 ld a,150
 ld (stime),a
 ld a,6
 call setbody
 ld hl,m_munch
 call say
 ld hl,x_giggle
 jp playa
munching:
 ld hl,stime
 dec (hl)
 ld a,(hl)
 jr z,spit
 and 15
 ret nz
 ld a,(munchn)
 xor 1
 ld (munchn),a
 call setmunch
 ld hl,x_munch
 jp playb
spit: ld a,2
 call setmunch
 call puteyes
 call putmouth
 xor a
 ld (tgone),a
 call setbody
 ld a,(bx)
 ld (tx),a
 ld a,90
 ld (happy),a
 ld a,150
 ld (att),a
 xor a
 ld (lively),a                  ; sitting and chewing is a rest, so it's no more tired
 ld hl,m_spit
 call say
 ld a,75
 jr calm
tantrum: ld a,S_CRY
 ld (state),a
 ld a,160
 ld (stime),a
 ld hl,m_cry
 call say
 ld a,5
 call seteyes
 ld a,3
 jp setmouth
crying:
 ld hl,stime
 dec (hl)
 ld a,(hl)
 jr z,cried
 and 15
 ret nz
 ld a,(hl)
 and 16
 ld a,7
 jr nz,crying1
 xor a
crying1: call setbody
 ld a,(stime)
 and 31
 ret nz
 ld a,5
 ld (shake),a
 ld hl,x_cry
 call playa
 ld hl,x_thump
 call playb
 ld a,(stime)                   ; every other thump costs somebody a roof
 and 63
 ret nz
 call nearest
 ret c
 ld e,a
 ld a,1
 jp smash
cried: xor a
 ld (cross),a
 call setbody
 ld b,12
 call tire
 ld a,200
 ld (att),a
 ld a,50
 jp calm
tire:                           ; B more tired
 ld a,(tired)
 add a,b
 cp NTIRED
 jr c,tire1
 ld a,NTIRED
tire1: ld (tired),a
 cp YAWNY
 jr c,showmeter
 ld hl,said
 bit 0,(hl)
 jr nz,showmeter
 set 0,(hl)
 ld hl,m_yawn
 call say
 ld hl,x_yawn
 call playa
showmeter:                      ; twelve boxes
 ld a,(tired)
 ld c,0
meter1: sub 17
 jr c,meter2
 inc c
 jr meter1
meter2: ld a,(meter)
 cp c
 ret z
 ld a,c
 ld (meter),a
 ld a,$0f
 ld (ink),a
 ld hl,screen+28*2
 ld b,11
meter3: ld a,c
 or a
 ld a,NLET+1
 jr z,meter4
 dec c
 dec a
meter4: push bc
 push hl
 call glyph
 pop hl
 inc hl
 inc hl
 pop bc
 djnz meter3
 ret

showpay:                        ; two coins for each building, less one for each knock
 ld hl,bst
 ld bc,4*256+8
showpay1: ld a,c
 sub (hl)
 ld c,a
 inc hl
 djnz showpay1
showcoins:                      ; C = how many
 ld a,c
 ld (pay),a
 ld a,$f0
 ld (ink),a
 ld hl,screen+4*2
 ld b,8
showpay2: ld a,c
 or a
 ld a,NLET+3
 jr z,showpay3
 dec c
 dec a
showpay3: push bc
 push hl
 call glyph
 pop hl
 inc hl
 inc hl
 pop bc
 djnz showpay2
 ret

; ---------------------------------------------------------------- what it looks like it's thinking
blinking:
 ld hl,blink
 dec (hl)
 ret nz
 call random
 and 127
 or 64
 ld (hl),a
 ret
face:
 ld c,0                         ; mouth
 ld a,(cross)
 cp 2
 jr c,face1
 ld c,2
face1: ld a,(excite)
 or a
 jr z,face1a
 ld c,1
face1a: ld a,(happy)
 or a
 jr z,face2
 ld c,4
face2: ld a,(tired)
 cp YAWNY
 jr c,face3
 ld a,(frame)
 and $c0
 jr nz,face3
 ld c,5
face3: ld a,(state)
 cp S_RAISE
 jr nz,face4
 ld c,1
face4: ld a,c
 call setmouth
 ld a,(blink)
 cp 6
 ld a,4
 jp c,seteyes
 ld a,(state)
 cp S_RAISE
 ld a,(target)
 jr z,face5
 ld a,(att)
 or a
 ld c,3
 jr z,face8
 ld a,(mode)
 or a
 jr z,face8
 ld a,(tx)
face5: ld hl,bx
 sub (hl)
 ld c,2
 jr nc,face6
 neg
 cp 8
 jr c,face8
 ld c,0
 jr face8
face6: cp 8
 jr c,face8
 ld c,1
face8: ld a,(tired)             ; heavy lids
 cp DROOPY
 ld a,c
 jp c,seteyes
 add a,6
 jp seteyes

; ---------------------------------------------------------------- the end of the day, one way or another
clock: ld hl,clockt
 dec (hl)
 ret nz
 ld (hl),MINUTE
 ld a,(state)
 cp S_SLEEP
 ret z
 ld hl,minutes
 inc (hl)
 call showclock
 ld a,(minutes)
 cp DAYLEN
 ret c
 ld a,(state)                   ; let a swing finish first
 cp S_SLAM
 jr nz,clock1
 ld hl,clockt
 ld (hl),1
 ld hl,minutes
 dec (hl)
 ret
clock1: ld hl,m_home
 xor a
 ld (endok),a
 jr over
over: ld a,2                    ; HL = the last word
 ld (mode),a
 ld a,80
 ld (stime),a
 ld a,(endok)                   ; no nap in the park, no pay
 or a
 jp nz,say
 push hl
 ld c,0
 call showcoins
 pop hl
 jp say
showclock: ld a,$f0
 ld (ink),a
 ld a,(minutes)
 ld c,3
clock2: sub 60
 jr c,clock3
 inc c
 jr clock2
clock3: add a,60
 ld b,0
clock4: sub 10
 jr c,clock5
 inc b
 jr clock4
clock5: add a,10
 push af
 push bc
 ld a,c
 add a,DIG0
 ld hl,screen+14*2
 call glyph
 ld a,COLON
 ld hl,screen+15*2
 call glyph
 pop bc
 ld a,b
 add a,DIG0
 ld hl,screen+16*2
 call glyph
 pop af
 add a,DIG0
 ld hl,screen+17*2
 jp glyph
sleep:
 ld a,S_SLEEP
 ld (state),a
 ld hl,x_snore
 call playb
 ld a,(bx)                      ; wipe the sitting baby
 rrca
 and 127
 sub 12
 ld (armcol),a
 ld ix,rows+HEADY*2
 ld c,STREETY-HEADY
sleep1: call armline
 ld b,24
 xor a
sleep2: ld (hl),a
 inc hl
 djnz sleep2
 dec c
 jr nz,sleep1
 ld a,(armcol)
 ld b,24
 call showbg
 xor a
 ld (need),a
 ld a,(bx)                      ; lie down, to the left of the tree
 cp PARK
 ld b,52
 jr nc,sleep3
 srl a
 ld b,0
 sub 14
 jr c,sleep3
 ld b,a
 cp 46
 jr c,sleep3
 ld b,46
sleep3: ld a,b
 ld (armcol),a
 ld e,0                         ; and everything underneath is flat
sleep4: ld hl,bcols
 ld d,0
 add hl,de
 ld a,(armcol)
 ld b,a
 ld a,(hl)
 add a,7
 sub b
 jr c,sleep5
 cp 28+7
 jr nc,sleep5
 push de
 ld a,2
 call smash
 pop de
sleep5: inc e
 bit 2,e
 jr z,sleep4
 xor a
 ld (need),a
 ld de,asleepart                ; behind whatever is left
 ld ix,rows+104*2
 ld c,0
sleep6: call armline
 ld a,c
 cp 16
 jr c,sleep8
 push hl
 push de
 sub 16
 call bgof
 ld a,(armcol)
 ld e,a
 ld d,0
 add hl,de
 pop de
 ld (seed),hl                   ; (a spare pair)
 pop hl
 push bc
 ld bc,(seed)
 ld a,28
sleep7: push af
 ld a,(bc)
 or a
 jr nz,sleep7a
 ld a,(de)
sleep7a: ld (hl),a
 inc hl
 inc de
 inc bc
 pop af
 dec a
 jr nz,sleep7
 pop bc
 jr sleep9
sleep8: push bc
 ex de,hl
 ld bc,28
 ldir
 ex de,hl
 pop bc
sleep9: inc c
 ld a,c
 cp 64
 jr nz,sleep6
 ld hl,bst                      ; how did we do? two points for each whole building
 ld bc,4*256+8
sleep10: ld a,c
 sub (hl)
 ld c,a
 inc hl
 djnz sleep10
 ld a,c
 ld (score),a
 ld a,(bx)
 cp PARK
 ld a,0
 ld hl,m_oops
 jr c,sleep11
 ld a,c
 ld hl,m_good0
 cp 3
 ld a,1
 jr c,sleep11
 ld a,c
 ld hl,m_good1
 cp 7
 ld a,1
 jr c,sleep11
 ld a,c
 cp 8
 ld hl,m_good2
 ld a,1
 jr c,sleep11
 ld hl,m_good3
sleep11: ld (endok),a
 jp over

; ---------------------------------------------------------------- words
wipe: ld c,0
wipe1: ld a,c
 call rowof
 ld b,80
wipe2: ld (hl),0
 inc hl
 djnz wipe2
 inc c
 ld a,c
 cp 32
 jr nz,wipe1
 ret
say: push hl                    ; two lines under the clock
 ld a,$f0
 ld (ink),a
 pop hl
 ld de,40
 call print
 ld de,80
print:                          ; HL = text ended by 0, DE = row x 40 + column; HL moves past it
 push hl
 ld hl,screen
 add hl,de
 add hl,de
 pop de
 ex de,hl
print1: ld a,(hl)
 inc hl
 or a
 ret z
 push hl
 push de
 call letter
 pop hl
 push hl
 call glyph
 pop de
 inc de
 inc de
 pop hl
 jr print1
letter: cp 65
 jr c,letter1
 sub 64
 ret
letter1: cp 32
 jr nz,letter2
 xor a
 ret
letter2: cp 48
 jr c,letter3
 cp 58
 jr nc,letter3
 sub 48-DIG0
 ret
letter3: ld hl,marks
 ld b,27
letter4: cp (hl)
 jr z,letter5
 inc hl
 inc b
 jr letter4
letter5: ld a,b
 ret
marks: db ".,!?'-:"
COLON equ 33
DIG0 equ 34
NLET equ 44                     ; after the letters: a full box, an empty one, a coin and a spent one
glyph:                          ; A = letter at HL, in the colour in ink
 push hl
 ld l,a
 ld h,0
 add hl,hl
 add hl,hl
 add hl,hl
 ld de,font
 add hl,de
 pop de
 ld b,8
glyph1: ld a,(ink)
 ld c,a
 ld a,(hl)
 and $f0
 bit 7,c
 jr nz,glyph2
 rrca
 rrca
 rrca
 rrca
glyph2: ld (de),a
 inc de
 ld a,(hl)
 and $0f
 bit 7,c
 jr z,glyph3
 rlca
 rlca
 rlca
 rlca
glyph3: ld (de),a
 dec de
 inc hl
 ld a,d
 add a,8
 ld d,a
 djnz glyph1
 ret

; ---------------------------------------------------------------- keys and sound
random: push hl
 ld hl,(seed)
 ld a,h
 rrca
 rrca
 rrca
 xor h
 xor l
 rrca
 ld h,l
 ld l,a
 ld a,r
 xor h
 ld h,a
 ld (seed),hl
 pop hl
 ret
readkeys:
 ld a,(keys)
 ld (okeys),a
 ld bc,$f40e                    ; the sound chip carries the keyboard
 out (c),c
 ld bc,$f6c0
 out (c),c
 ld bc,$f600
 out (c),c
 ld bc,$f792
 out (c),c
 ld e,0
 ld a,$40                       ; cursor right is row 0, left is row 1
 call row
 bit 1,a
 jr nz,keys1
 set 1,e
keys1: ld a,$41
 call row
 bit 0,a
 jr nz,keys2
 set 0,e
keys2: ld a,$45                 ; space
 call row
 rla
 jr c,keys3
 set 2,e
keys3: ld a,$49                 ; joystick
 call row
 bit 2,a
 jr nz,keys4
 set 0,e
keys4: bit 3,a
 jr nz,keys5
 set 1,e
keys5: bit 4,a
 jr nz,keys6
 set 2,e
keys6: ld bc,$f782
 out (c),c
 ld bc,$f600
 out (c),c
 ld a,e
 ld (keys),a
 ld a,(okeys)
 cpl
 and e
 ld (hit),a
 ret
row: ld b,$f6
 out (c),a
 ld b,$f4
 in a,(c)
 ret
psg:                            ; register E = A
 ld b,$f4
 out (c),e
 ld bc,$f6c0
 out (c),c
 ld bc,$f600
 out (c),c
 ld b,$f4
 out (c),a
 ld bc,$f680
 out (c),c
 ld bc,$f600
 out (c),c
 ret
playa: ld (fxa),hl
 xor a
 ld (fxa+2),a
 ret
playb: ld (fxb),hl
 xor a
 ld (fxb+2),a
 ret
sound:                          ; a list for each voice: frames, pitch (2), loudness. Voice B has the noise
 ld hl,(fxa)
 ld a,h
 or l
 jr z,sound3
 ld a,(fxa+2)
 or a
 jr z,sound1
 dec a
 ld (fxa+2),a
 jr sound3
sound1: ld a,(hl)
 or a
 jr nz,sound2
 ld (fxa),a
 ld (fxa+1),a
 ld e,8
 call psg
 jr sound3
sound2: dec a
 ld (fxa+2),a
 inc hl
 ld e,0
 call sendit
 ld e,1
 call sendit
 ld e,8
 call sendit
 ld (fxa),hl
sound3: ld hl,(fxb)
 ld a,h
 or l
 ret z
 ld a,(fxb+2)
 or a
 jr z,sound4
 dec a
 ld (fxb+2),a
 ret
sound4: ld a,(hl)
 or a
 jr nz,sound5
 ld (fxb),a
 ld (fxb+1),a
 ld e,9
 jp psg
sound5: dec a
 ld (fxb+2),a
 inc hl
 ld e,6                         ; noise, then tone, then loudness
 call sendit
 ld e,3
 call sendit
 ld e,9
 call sendit
 ld (fxb),hl
 ret
sendit: ld a,(hl)
 inc hl
 jp psg
x_bell: db 3
 dw 60
 db 14,3
 dw 60
 db 9,3
 dw 60
 db 5,3
 dw 60
 db 14,4
 dw 60
 db 9,5
 dw 60
 db 4,0
x_up: db 3
 dw 400
 db 9,3
 dw 340
 db 10,3
 dw 290
 db 11,4
 dw 240
 db 10,0
x_lose: db 5
 dw 200
 db 13,5
 dw 270
 db 12,5
 dw 360
 db 11,9
 dw 480
 db 10,0
x_giggle: db 4
 dw 190
 db 12,4
 dw 150
 db 12,3
 dw 190
 db 11,4
 dw 140
 db 12,4
 dw 170
 db 11,5
 dw 120
 db 10,0
x_cry: db 4
 dw 180
 db 13,4
 dw 160
 db 14,6
 dw 150
 db 14,4
 dw 165
 db 13,4
 dw 190
 db 11,6
 dw 230
 db 8,0
x_yawn: db 8
 dw 260
 db 9,10
 dw 220
 db 11,10
 dw 260
 db 10,10
 dw 340
 db 8,12
 dw 480
 db 6,0
x_shuffle: db 2,20,6,7, 2,24,7,4, 0
x_thump: db 2,31,8,15, 3,31,10,14, 4,28,12,11, 5,31,14,7, 0
x_munch: db 2,6,3,12, 2,14,4,8, 2,4,3,10, 0
x_snore: db 20,24,9,3, 14,26,9,6, 10,30,10,8, 30,1,0,0, 20,24,9,3, 14,26,9,6, 10,30,10,8, 30,1,0,0, 20,24,9,3, 14,26,9,6, 10,30,10,8, 0
;           1234567890123456789012345678901234567890
m_title: db "NAPTIME",0
m_sleepy: db "SLEEPY",0
m_title1: db "MIND THE BABY. MIND THE TOWN.",0
m_title2: db "PRESS SPACE",0
m_pay: db "PAY",0
m_begin: db "BREAKAGES COME OUT OF YOUR PAY!         ",0
 db "WALK IT TILL IT'S SLEEPY, THEN THE PARK.",0
m_bored: db "IT'S BORED. IT WANTS THAT BUILDING!     ",0
 db "QUICK, RING THE BELL!                   ",0
m_cross: db "THAT'S TWICE. SOMEBODY'S GETTING CROSS. ",0
 db "                                        ",0
m_munch: db "THE AFTERNOON TRAM IS BEING CHEWED.     ",0
 db "                                        ",0
m_spit: db "THE TRAM IS BACK, AND RATHER DAMP.      ",0
 db "                                        ",0
m_flower: db "IT'S FOUND THE FLOWERS. DELICIOUS.       ",0
 db "                                        ",0
m_cry: db "OH DEAR. OH DEAR, OH DEAR.              ",0
 db "                                        ",0
m_yawn: db "THAT WAS A YAWN.                        ",0
 db "NOT HERE! GET IT TO THE PARK!           ",0
m_hits: dw m_h0,m_h1,m_h2,m_h3
m_h0: db "YOUR PARCEL MAY BE DELAYED.             ",0
 db "THAT COMES OUT OF YOUR PAY.             ",0
m_h1: db "THERE WILL BE NO BREAD TOMORROW.        ",0
 db "THE BAKER WILL WANT PAYING FOR THAT.    ",0
m_h2: db "THE MAYOR WAS IN A MEETING. IT'S OVER.  ",0
 db "THE BILL IS ON ITS WAY TO YOU.          ",0
m_h3: db "THE SCHOOL IS CLOSED. CHILDREN CHEER.   ",0
 db "THEY'RE NOT PAYING FOR IT. YOU ARE.     ",0
m_gone: db "THE TOWN HAS GONE, AND SO HAS YOUR PAY. ",0
 db "THE BABY HAD A LOVELY TIME.             ",0
m_home: db "SIX O'CLOCK. WHY IS THE BABY STILL UP?  ",0
 db "YOU CAN WHISTLE FOR YOUR PAY.           ",0
m_oops: db "ASLEEP AT LAST, ON TOP OF THE TOWN.     ",0
 db "NO PAY FOR THAT. NOBODY MAKE A SOUND.   ",0
m_good0: db "WAS THE BABY GOOD?  GOOD AS GOLD.       ",0
 db "WHERE'S THE TOWN?  WHERE'S YOUR PAY?    ",0
m_good1: db "WAS THE BABY GOOD?  GOOD AS GOLD.       ",0
 db "HERE'S WHAT'S LEFT OF YOUR PAY.         ",0
m_good2: db "WAS THE BABY GOOD?  GOOD AS GOLD.       ",0
 db "HERE'S YOUR PAY, LESS ONE ROOF.         ",0
m_good3: db "WAS THE BABY GOOD?  GOOD AS GOLD.       ",0
 db "HERE'S ALL YOUR PAY. SAME TIME FRIDAY?  ",0
codeend:
include "art/art.inc"
dataend:
