; Water Car: two-day prototype for the MSX (32 KB cartridge).
; Two cars share one cable. Send them, and the top car takes just enough water to
; outweigh the bottom one, runs down the hill and pulls the other car up. People
; coming down are weight too, so they save water. Trains bring crowds to the town.
; Day two adds a second line above the first: the water drained from its cars
; refills the first line's cistern.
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
JIFFY equ $FC9E
EXPTBL equ $FCC1

LEN equ 72                      ; length of a line, in pixels up the slope
CAP equ 3                       ; people in a car
PAXW equ 2                      ; a person weighs this much water
FRIC equ 5                      ; the top car must outweigh the bottom one by more than this, so every trip costs something
BOARD equ 12                    ; frames for each person on or off
GAIN equ 5                      ; speed gained each frame, in 1/256 px
TOP equ 192                     ; and the most a car reaches
FILLT equ 3                     ; frames for each unit of water in
DRAINT equ 3                    ; and out
PATIENCE equ 80                 ; in 16-frame steps: about 26 seconds
RESTLESS equ 40                 ; halfway: hands on hips
FURIOUS equ 62                  ; the last 6 seconds: waving
MINUTE equ 8                    ; frames for each minute of the day
SPRING equ 180                  ; day two's stream if the town bought a second spring
TRICKLE equ 250                  ; on day two the lower cistern also gets a trickle
ENDHOUR equ 19
LASTTRAIN equ 16                ; trains come on every even hour from 8 to this
LBLUE equ 5
RED equ 8

; one line: 32 bytes
LPOS equ 0                      ; car 1's place, 8.8: 0 at the bottom, LEN at the top
LSPD equ 2                      ; speed, 8.8
LMOVE equ 4                      ; 0 stopped, 1 car 1 going up, 2 car 1 coming down
LW1 equ 5                       ; water in each car
LW2 equ 6
LP1 equ 7                       ; people in each car
LP2 equ 8
LCIS equ 9                      ; water in the cistern at the top
LBT equ 10                      ; frames to the next person on or off
LF equ 11                       ; how much heavier the top car is, this run
LOPEN equ 12
LFT equ 13                      ; fill timer
LDT equ 14                      ; drain timer
LSHOW equ 15                    ; cistern level last drawn
LIDX equ 16                     ; 0 the lower line, 1 the upper
LOFF equ 17                     ; 1 while people get off
LRUNS equ 18                    ; runs (tests)
LTOP equ 20                     ; which car is at the top while stopped: 0 car 1, 1 car 2
LT1 equ 24                      ; how many of the people in each car will change lines at the middle
LT2 equ 25
LPEND equ 26                    ; sent: it's taking on water, and goes when it's heavy enough
LNSHOW equ 27                   ; the water it needs, as last drawn

oam equ $C000
LINEA equ $C080
LINEB equ $C0A0
queues equ $C0C0                ; four queues of 8 bytes: how many, then how long each has waited; bit 7 is set if they'll change lines
QTOWN equ 0                     ; at the foot, for the lower line
QMIDA equ 1                     ; at the middle, for the lower line going down
QMIDB equ 2                     ; at the middle, for the upper line going up
QTOP equ 3                      ; at the top, for the upper line
mode equ $C0E0                  ; 0 title, 1 play, 2 day over
mtime equ $C0E1
day equ $C0E2
sel equ $C0E3                   ; the line you're working: 0 lower, 1 upper
stick equ $C0E4
ostick equ $C0E5
trig equ $C0E6
otrig equ $C0E7
seed equ $C0E8
tick equ $C0EA
hour equ $C0EB
minute equ $C0EC
frame equ $C0ED
fares equ $C0EE
walked equ $C0F0
target equ $C0F2
msgt equ $C0F4
fx equ $C0F5
fxt equ $C0F7
told equ $C0F8                  ; hints given: 4 walked, 16 waving, 32 full
arrd equ $C0FA
late equ $C0FB
jif equ $C0FC
strm equ $C0FD
trk equ $C0FE
qdirty equ $C0FF
hudd equ $C100
drawn equ $C101                 ; the tick whose sprites are ready (tests)
filling equ $C102
riders equ $C104                ; people who came to a station (tests)
tcol equ $C106
won equ $C107
later equ $C108                 ; the messages to show when this one ends: a list of words, ended by 0
qn equ $C10A
qc equ $C10B
qx equ $C10C
qy equ $C10D
qs equ $C10E
pcol equ $C10F
buf equ $C110
perk equ $C134                  ; what the town paid for: 0 nothing, 1 a second spring, 2 bigger cisterns
who equ $C135                   ; bit 7 for the next person to join a queue
popped equ $C136                ; the person who just left one
chg equ $C137                   ; not 0 if the person getting off will change lines
qi equ $C138                    ; which queue is being drawn
thru equ $C139                  ; bit 7 of the person being drawn
hbuf equ $C13F                  ; a head and its colours
cbuf equ $C147
stream equ $C12C                ; today: frames for each unit of water into the topmost cistern,
downs equ $C12D                 ; the least frames between people coming down,
crowd equ $C12E                 ; and people on each train
cmax equ $C131                  ; water a cistern holds today: one row of its gauge for each unit
gneed equ $C14F                 ; the water the line being drawn needs
gpat equ $C150                  ; a gauge's rows, and their colours
gcol equ $C168
qwho equ $C132                  ; the queue being drawn
two equ $C130                   ; 2 when both lines are open (day two)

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
 ld hl,spr
 ld de,$3800
 ld bc,sprend-spr
 call LDIRVM
 ld hl,$1B00
 ld bc,128
 ld a,208
 call FILVRM
 ld b,$E2                       ; 16x16 sprites
 ld c,1
 call WRTVDP
 ld e,$B1                       ; tone on B and C, noise on A
 ld a,7
 call WRTPSG
 ld e,12                        ; the rush of water
 ld a,6
 call WRTPSG
 ld e,70                        ; a tone on B, which nothing plays yet
 ld a,2
 call WRTPSG
 ld e,0
 ld a,3
 call WRTPSG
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
 jp z,onplay
 dec a
 jp nz,choosing
 ld hl,mtime                    ; the day is over: a moment, then a key
 ld a,(hl)
 or a
 jr z,over_key
 dec (hl)
 jp draw_
over_key:
 call pressed
 jp z,draw_
 ld a,(won)
 or a
 jr z,over_again
 ld a,(day)
 cp 2
 jr z,over_title
 inc a
 ld (day),a
 call choose
 jp draw_
over_again:
 call newday
 jp draw_
over_title:
 call title
 jp draw_
ontitle:
 ld a,(stick)                   ; for trying things out: up starts day two
 ld b,a
 ld a,(ostick)
 cp b
 jr z,ontitle_fire
 dec b
 jr nz,ontitle_fire
 ld a,2
 jr ontitle_go
ontitle_fire:
 call pressed
 jp z,draw_
 ld a,1
ontitle_go:
 ld (day),a
 ld a,(tick)                    ; the moment you press it seeds the day
 ld (seed),a
 xor a
 ld (perk),a
 ld a,(day)
 dec a
 jr nz,ontitle_choose
 call newday
 jp draw_
ontitle_choose:
 call choose
 jp draw_
choosing:                       ; left for the spring, right for the cisterns
 ld a,(stick)
 ld b,a
 ld a,(ostick)
 cp b
 jp z,draw_
 ld c,1
 ld a,b
 cp 7
 jr z,chosen
 inc c
 cp 3
 jp nz,draw_
chosen:
 ld a,c
 ld (perk),a
 call newday
 jp draw_
onplay:
 call clock
 ld a,(mode)
 dec a
 jp nz,draw_
 call arrivals
 call patience
 call control
 ld ix,LINEA
 call run
 ld ix,LINEB
 call run
 call streams
 call redrawq
 call gauges
 ld a,(tick)                    ; the lever at the line you're working blinks
 and 15
 call z,levers
 ld a,(hudd)
 or a
 call nz,hud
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

; ---------------------------------------------------------------- the title and each day
title:
 xor a
 ld (mode),a
 call screen
 ld hl,t_title
 call block
 ld hl,t_ctrls
 call block
 ld hl,m_start
 jp say

choose:                         ; before day two, the town pays for one improvement
 ld a,3
 ld (mode),a
 xor a
 ld (LINEA+LOPEN),a
 ld (LINEB+LOPEN),a
 call screen
 ld hl,t_choose
 call block
 ld hl,m_choose
 jp say

screen:                         ; the hillside, as drawn
 call DISSCR
 ld hl,pat
 ld de,0
 ld bc,6144
 call LDIRVM
 ld hl,col
 ld de,$2000
 ld bc,6144
 call LDIRVM
 ld hl,$1B00
 ld bc,1
 ld a,208
 call FILVRM
 jp ENASCR

newday:
 ld a,(day)
 cp 2
 ld a,0
 jr c,newday_lines
 ld a,2
newday_lines:
 ld (two),a
 ld a,(perk)
 cp 2
 ld a,16
 jr nz,newday_cistern
 ld a,24
newday_cistern:
 ld (cmax),a
 ld hl,rates1
 ld a,(two)
 or a
 jr z,newday_rates
 ld hl,rates2
newday_rates:
 ld de,stream
 ld bc,3
 ldir
 ld a,(two)
 or a
 jr z,newday_go
 ld a,(perk)
 dec a
 jr nz,newday_go
 ld a,SPRING
 ld (stream),a
newday_go:
 call screen
 ld hl,LINEA                    ; lines and queues
 ld de,LINEA+1
 ld bc,$5F
 ld (hl),0
 ldir
 ld ix,LINEA
 xor a
 call setline
 ld ix,LINEB
 ld a,1
 call setline
 xor a
 ld (sel),a
 ld (minute),a
 ld (frame),a
 ld (msgt),a
 ld hl,0
 ld (fares),hl
 ld (walked),hl
 ld (riders),hl
 ld (later),hl
 ld a,7
 ld (hour),a
 ld a,120
 ld (arrd),a
 ld a,(stream)
 ld (strm),a
 ld a,TRICKLE
 ld (trk),a
 ld a,$0F
 ld (qdirty),a
 ld a,(day)
 dec a
 add a,a
 ld e,a
 ld d,0
 ld hl,targets
 add hl,de
 ld e,(hl)
 inc hl
 ld d,(hl)
 ex de,hl
 or a
 ld b,0                         ; day one teaches everything
 jr z,newday_t
 ld b,63                        ; later days: only what's new
newday_t:
 ld (target),hl
 ld a,b
 ld (told),a
 ld a,1
 ld (mode),a
 call hudlabels
 call nexttrain
 call hud
 call levers
 call gauges
 call redrawq
 ld hl,t_ctrls
 call block
 ld a,(two)
 cp 2
 jr z,newday_two
 ld hl,t_closed
 call block
 ld hl,c_day1
 ld (later),hl
 ld hl,m_send
 jp say
newday_two:
 ld hl,t_ctrls2
 call block
 ld hl,c_day2
 ld (later),hl
 ld a,(day)
 cp 4
 ld hl,m_day2
 jp nz,say
 ld hl,0
 ld (later),hl
 ld hl,signs
 ld b,3
newday_sign:
 push bc
 ld a,(hl)
 add a,a
 add a,a
 add a,a
 ld e,a
 inc hl
 ld d,(hl)
 inc hl
 ld a,(hl)
 inc hl
 push hl
 push de
 ld hl,$2000
 add hl,de
 ld bc,8
 call FILVRM
 pop de
 pop hl
 push hl
 ld bc,8
 call LDIRVM
 pop hl
 ld bc,8
 add hl,bc
 pop bc
 djnz newday_sign
 ld hl,m_hats
 jp say

setline:                        ; IX = a line, A = which
 ld (ix+LIDX),a
 ld (ix+LPOS+1),LEN             ; car 1 at the top
 ld (ix+LCIS),12
 ld (ix+LBT),BOARD
 ld (ix+LFT),FILLT
 ld (ix+LDT),DRAINT
 ld (ix+LSHOW),$FF
 or a
 jr z,setline_open
 ld a,(two)
 cp 2
 ret nz
setline_open:
 ld (ix+LOPEN),1
 ret

clock:
 ld hl,frame
 inc (hl)
 ld a,(hl)
 cp MINUTE
 ret c
 ld (hl),0
 ld a,1
 ld (hudd),a
 ld hl,minute
 inc (hl)
 ld a,(hl)
 cp 60
 ret c
 ld (hl),0
 ld hl,hour
 inc (hl)
 ld a,(hl)
 cp ENDHOUR
 jp c,train
 ld a,2                         ; the day is over
 ld (mode),a
 ld a,100
 ld (mtime),a
 call hud
 ld hl,(fares)
 ld de,(target)
 or a
 sbc hl,de
 ld a,0
 jr c,clock_short
 inc a
clock_short:
 ld (won),a
 ld hl,m_lost
 or a
 jr z,clock_say
 ld hl,m_won
 ld a,(day)
 cp 2
 jr nz,clock_say
 ld hl,m_won2
clock_say:
 call say
 ld hl,fx_day
 jp playfx

; ---------------------------------------------------------------- people
train:                          ; A = the hour that's just begun: every other one brings a train to the town
 bit 0,a
 jr nz,nexttrain
 cp LASTTRAIN+1
 jr nc,nexttrain
 ld a,(crowd)
 ld b,a
train_each:
 push bc
 call going
 ld a,QTOWN
 call qpush
 call counted
 pop bc
 djnz train_each
 ld hl,fx_train
 call playfx
 ld hl,m_train
 call say
nexttrain:                      ; show when the next one's due
 ld hl,t_none
 ld a,(hour)
 cp LASTTRAIN
 jr nc,nexttrain_print
 ld hl,t_train
nexttrain_print:
 push af
 ld de,256
 call print
 pop af
 ret nc
 or 1
 inc a
 ld de,256+6*8
 jp num2

arrivals:
arrivals_down:
 ld hl,arrd
 dec (hl)
 ret nz
 call gap
 ld (arrd),a
 call going
 ld a,(two)
 cp 2
 ld a,QMIDA                     ; day one: the hill station is the top
 jr nz,arrivals_q
 ld a,QTOP
arrivals_q:
 call qpush
counted:
 ld hl,(riders)
 inc hl
 ld (riders),hl
 ret
going:                          ; will they change lines? On day two everyone does. Not used yet: from day three, five in eight
 xor a
 ld (who),a
 ld a,(day)
 cp 2
 ret c
 jr z,going_on
 call rnd
 and 7
 cp 5
 ret nc
going_on:
 ld a,$80
 ld (who),a
 ret
gap:                            ; A = frames until the next person comes to ride down
 call rnd
 and 31
 ld hl,downs
 add a,(hl)
 ret

patience:                       ; every 16 frames everyone waits a little longer
 ld a,(tick)
 and 15
 ret nz
 ld b,0
patience_q:
 push bc
 ld a,b
 call qaddr
 ld a,(hl)
 or a
 jr z,patience_next
 ld c,a
 push hl
patience_each:
 inc hl
 inc (hl)
 ld a,(hl)
 and $7F
 cp RESTLESS                    ; redraw when someone's mood changes, and while they wave
 jr z,patience_show
 cp FURIOUS
 jr c,patience_ok
patience_show:
 push af
 push bc
 push hl
 call qdirt
 pop hl
 pop bc
 pop af
 cp FURIOUS
 call nc,cross
patience_ok:
 dec c
 jr nz,patience_each
 pop hl
 inc hl
 ld a,(hl)                      ; the first in the queue has waited longest
 and $7F
 cp PATIENCE
 jr c,patience_next
 pop bc
 push bc
 ld a,b
 call qpop
 call walk
patience_next:
 pop bc
 inc b
 ld a,b
 cp 4
 jr c,patience_q
 ret
cross:                          ; the first time someone's about to leave, say so, once the line of words is free
 ld a,(told)
 bit 4,a
 ret nz
 ld a,(msgt)
 or a
 ret nz
 ld a,(told)
 set 4,a
 ld (told),a
 push hl
 push bc
 ld hl,m_cross
 call say
 pop bc
 pop hl
 ret
leave:                          ; count someone who took the steps
 ld hl,(walked)
 inc hl
 ld (walked),hl
 ld a,1
 ld (hudd),a
 ret
walk:                           ; someone gave up waiting
 call leave
 ld a,(told)
 bit 2,a
 ret nz
 set 2,a
 ld (told),a
 ld hl,m_walk
 jp say

qaddr:                          ; A = a queue: HL = it
 add a,a
 add a,a
 add a,a
 ld e,a
 ld d,0
 ld hl,queues
 add hl,de
 ret
qcap:                           ; B = a queue: A = its places today (keeps B, C)
 ld a,(two)
 ld hl,caps1
 cp 2
 jr nz,qcap_day
 ld hl,caps2
qcap_day:
 ld e,b
 ld d,0
 add hl,de
 ld a,(hl)
 ret
qpush:                          ; A = a queue: one more person, or carry if there's no room
 ld b,a
 call qcap
 ld c,a
 ld a,b
 call qaddr
 ld a,(hl)
 cp c
 jr nc,qpush_full
 inc (hl)
 inc hl
 ld e,a
 ld d,0
 add hl,de
 ld a,(who)
 ld (hl),a
 call qdirt
 or a
 ret
qpush_full:
 call leave                     ; no room on the platform: they walk
 ld a,(told)
 bit 5,a
 jr nz,qpush_no
 set 5,a
 ld (told),a
 ld hl,m_full
 call say
qpush_no:
 scf
 ret
qpop:                           ; A = a queue: the first person leaves it, or carry if empty
 ld b,a
 call qaddr
 ld a,(hl)
 or a
 scf
 ret z
 ld c,a
 inc hl
 ld a,(hl)
 ld (popped),a
 dec hl
 ld a,c
 dec (hl)
 dec a
 jr z,qpop_done
 inc hl                         ; everyone moves up
 ld d,h
 ld e,l
 inc hl
 ld c,a
 push bc
 ld b,0
 ldir
 pop bc
qpop_done:
 call qdirt
 or a
 ret
qdirt:                          ; B = a queue to redraw
 ld a,1
 inc b
 jr qdirt_go
qdirt_shift:
 add a,a
qdirt_go:
 djnz qdirt_shift
 ld hl,qdirty
 or (hl)
 ld (hl),a
 ret

; ---------------------------------------------------------------- the lines
control:
 ld a,(two)                     ; with two lines, left and right choose one
 cp 2
 jr nz,control_go
 ld a,(stick)
 ld b,a
 ld a,(ostick)
 cp b
 jr z,control_go
 ld a,b
 ld hl,m_lower
 ld c,0
 cp 7
 jr z,control_sel
 ld hl,m_upper
 ld c,1
 cp 3
 jr nz,control_go
control_sel:
 ld a,(sel)
 cp c
 jr z,control_go
 ld a,c
 ld (sel),a
 call say
 call levers
control_go:
 call pressed                   ; one press sends the car
 ret z
 ld ix,LINEA
 ld a,(sel)
 or a
 jr z,letgo
 ld ix,LINEB
letgo:                          ; IX = a line: off it goes, if the top car is heavy enough
 ld a,(ix+LOPEN)
 or a
 ret z
 ld a,(ix+LMOVE)
 or a
 ret nz
 or (ix+LPEND)
 ret nz
 ld a,(ix+LOFF)
 or a
 ld hl,m_wait
 jp nz,say
 call aboard
 ld hl,m_nobody
 jp z,say
 call need                      ; it takes just what it needs, if there's enough
 ld b,a
 ld a,(ix+LCIS)
 cp b
 jr c,letgo_short
 ld (ix+LPEND),1
 ld (ix+LFT),FILLT
 ret
letgo_short:
 ld hl,fx_no
 call playfx
 ld hl,m_short
 jp say
pending:                        ; a car that's been sent: wait for the bottom one to drain, then take on water, then go
 call topw
 ld a,(de)
 or a
 ret nz
 call force
 jr nc,depart
 dec (ix+LFT)
 ret nz
 ld (ix+LFT),FILLT
 call topw
 inc (hl)
 dec (ix+LCIS)
 ld a,FILLT+1
 ld (filling),a
 ret
depart:
 ld (ix+LPEND),0
 ld (ix+LF),a
 xor a
 ld (ix+LSPD),a
 ld (ix+LSPD+1),a
 inc (ix+LRUNS)
 ld a,(ix+LTOP)                 ; car 1 at the top comes down
 or a
 ld a,2
 jr z,letgo_dir
 ld a,1
letgo_dir:
 ld (ix+LMOVE),a
 ld hl,fx_go
 jp playfx

aboard:                         ; is anyone in either car? Z if not
 ld a,(ix+LP1)
 or (ix+LP2)
 ret
need:                           ; A = the water the top car needs to go, once the bottom one has drained
 call topw
 push de
 call load
 ld b,a
 pop hl
 inc hl
 inc hl
 ld a,(hl)
 add a,a
 add a,FRIC+1
 sub b
 ret nc
 xor a
 ret

topw:                           ; HL = the top car's water, DE = the bottom car's; people are two on
 push ix
 pop hl
 ld de,LW1
 add hl,de
 ld d,h
 ld e,l
 inc de
 ld a,(ix+LTOP)
 or a
 ret z
 ex de,hl
 ret
load:                           ; HL = a car's water: A = its weight (uses C)
 ld a,(hl)
 inc hl
 inc hl
 ld c,(hl)
 add a,c
 add a,c
 ret
force:                          ; A = how much the top car outweighs the bottom one, less friction; carry if it won't move
 call topw
 push de
 call load
 pop hl
 ld b,a
 call load
 ld c,a
 ld a,b
 sub c
 ret c
 sub FRIC
 ret c
 ret nz
 scf
 ret

run:                            ; IX = a line
 ld a,(ix+LOPEN)
 or a
 ret z
 ld a,(ix+LMOVE)
 or a
 jp z,stopped
 ld a,(ix+LSPD)
 add a,GAIN
 cp TOP+1
 jr c,run_speed
 ld a,TOP
run_speed:
 ld (ix+LSPD),a
 ld e,(ix+LSPD)
 ld d,(ix+LSPD+1)
 ld l,(ix+LPOS)
 ld h,(ix+LPOS+1)
 ld a,(ix+LMOVE)
 dec a
 jr nz,run_down
 add hl,de                      ; car 1 goes up
 ld a,h
 cp LEN
 jr c,run_at
 ld hl,LEN*256
 ld (ix+LPOS),l
 ld (ix+LPOS+1),h
 xor a                          ; car 1 is at the top
 jr arrive
run_down:
 or a                           ; car 1 comes down
 sbc hl,de
 jr c,run_bottom
 jr nz,run_at
run_bottom:
 ld hl,0
 ld (ix+LPOS),l
 ld (ix+LPOS+1),h
 ld a,1                         ; car 2 is at the top
 jr arrive
run_at:
 ld (ix+LPOS),l
 ld (ix+LPOS+1),h
 ret
arrive:                         ; A = the car now at the top
 ld (ix+LTOP),a
 xor a
 ld (ix+LMOVE),a
 ld (ix+LSPD),a
 ld (ix+LBT),BOARD
 ld (ix+LOFF),1
 ld hl,fx_bell
 jp playfx

stopped:
 call drain
 ld a,(ix+LPEND)
 or a
 jp nz,pending
 dec (ix+LBT)
 ret nz
 ld (ix+LBT),BOARD
 ld a,(ix+LOFF)
 or a
 jr z,boarding
 call topw                      ; one person off each car
 inc hl
 inc hl
 inc de
 inc de
 ld b,0
 ld a,(hl)
 or a
 jr z,stopped_bottom
 dec (hl)
 push de
 call change
 call offtop
 pop de
 ld b,1
stopped_bottom:
 ld a,(de)
 or a
 jr z,stopped_done
 dec a
 ld (de),a
 ex de,hl
 call change
 call offbottom
 ld b,1
stopped_done:
 ld a,b
 or a
 ret nz
 ld (ix+LOFF),a                 ; everyone's off
 ret
change:                         ; HL = a car's people, one just off: will they change lines?
 ld de,LT1-LP1
 add hl,de
 ld a,(hl)
 ld (chg),a
 or a
 ret z
 dec (hl)
 ret
offtop:                         ; someone rode up: they pay, and may change at the middle
 call pay
 ld c,QMIDB
 jr offchange
offbottom:                      ; someone rode down
 call pay
 ld c,QMIDA
offchange:
 ld a,(chg)
 or a
 ret z
 xor a
 ld (who),a
 ld a,c
 jp qpush
pay:
 ld hl,(fares)
 inc hl
 ld (fares),hl
 ld a,1
 ld (hudd),a
 ld hl,fx_fare
 jp playfx
boarding:                       ; one person on each car, from its platform
 call topw
 inc hl
 inc hl
 push de
 ld a,(ix+LIDX)
 add a,a
 inc a
 call boardone
 pop hl
 inc hl
 inc hl
 ld a,(ix+LIDX)
 add a,a
boardone:                       ; HL = a car's people, A = its queue
 ld c,a
 ld a,(hl)
 cp CAP
 ret nc
 push hl
 ld a,c
 call qpop
 pop hl
 ret c
 inc (hl)
 ld a,(popped)
 add a,a
 ret nc
 ld de,LT1-LP1
 add hl,de
 inc (hl)
 ret

drain:                          ; the bottom car's water runs out
 dec (ix+LDT)
 ret nz
 ld (ix+LDT),DRAINT
 call topw
 ld a,(de)
 or a
 ret z
 dec a
 ld (de),a
 ld a,(ix+LIDX)                 ; the upper line's water runs on down to the lower cistern
 or a
 ret z
 ld hl,LINEA+LCIS
 jp topup
topup:                          ; HL = a cistern: one unit more, if there's room
 ld a,(cmax)
 dec a
 cp (hl)
 ret c
 inc (hl)
 ret
streams:                        ; the stream fills the topmost cistern
 ld hl,strm
 dec (hl)
 jr nz,streams_trickle
 ld a,(stream)
 ld (hl),a
 ld hl,LINEA+LCIS
 ld a,(two)
 cp 2
 jr nz,streams_add
 ld hl,LINEB+LCIS
streams_add:
 call topup
streams_trickle:
 ld a,(two)
 cp 2
 ret nz
 ld hl,trk
 dec (hl)
 ret nz
 ld (hl),TRICKLE
 ld hl,LINEA+LCIS
 jp topup

; ---------------------------------------------------------------- drawing
draw:
 ld iy,oam
 ld ix,LINEA
 call drawline
 ld ix,LINEB
 call drawline
 ld (iy+0),208
 ld a,(tick)
 ld (drawn),a
 ret
drawline:                       ; IX = a line: its two cars, glass over shell
 ld a,(ix+LOPEN)
 or a
 ret z
 ld a,(ix+LIDX)
 add a,a
 ld e,a
 ld d,0
 ld hl,origin
 add hl,de
 ld b,(hl)
 inc hl
 ld c,(hl)
 ld d,(ix+LPOS+1)
 call offset
 ld e,a
 ld h,(ix+LP1)
 ld l,(ix+LW1)
 call carone
 ld a,LEN
 sub (ix+LPOS+1)
 ld d,a
 call offset
 neg
 ld e,a
 ld h,(ix+LP2)
 ld l,(ix+LW2)
carone:                         ; BC = the line's origin, D = place, E = offset, H = people, L = water
 ld a,c
 sub d
 add a,e
 dec a                          ; the chip draws a sprite one line below its y
 ld (iy+0),a
 ld (iy+4),a
 ld a,b
 add a,d
 add a,e
 ld (iy+1),a
 ld (iy+5),a
 push bc
 ld a,l                         ; water level 0-3
 add a,4
 ld b,-1
carone_level:
 inc b
 sub 5
 jr nc,carone_level
 ld a,b
 add a,a
 add a,a
 ld b,a
 ld a,h
 add a,a
 add a,a
 add a,a
 add a,a
 add a,b
 add a,S_glass00
 ld (iy+2),a
 ld (iy+3),LBLUE
 ld (iy+6),S_shell
 ld (iy+7),RED
 pop bc
 ld de,8
 add iy,de
 ret
offset:                         ; D = place: A = how far the cars stand apart there, for passing
 push hl
 ld hl,loops
 ld a,l
 add a,d
 ld l,a
 jr nc,offset_got
 inc h
offset_got:
 ld a,(hl)
 pop hl
 ret

gauges:
 ld ix,LINEA
 call gauge
 ld ix,LINEB
gauge:                          ; IX = a line: its cistern, a row for each unit. Blue is water, white is what
 ld a,(ix+LOPEN)                ; this trip will take, and red is what's missing
 or a
 ret z
 ld a,(ix+LMOVE)
 or (ix+LOFF)
 ld a,0
 jr nz,gauge_need
 call aboard
 call nz,need
gauge_need:
 ld (gneed),a
 ld c,(ix+LCIS)
 cp (ix+LNSHOW)
 jr nz,gauge_draw
 ld a,c
 cp (ix+LSHOW)
 ret z
gauge_draw:
 ld a,(gneed)
 ld (ix+LNSHOW),a
 ld (ix+LSHOW),c
 ld a,(cmax)
 ld b,a
 ld hl,gpat
 ld de,gcol
gauge_row:                      ; B = the row, counting from 1 at the bottom
 ld a,c
 sub b
 jr c,gauge_above
 push hl
 ld hl,gneed
 cp (hl)
 pop hl
 ld a,$F1
 jr c,gauge_solid
 ld a,$51
 jr gauge_solid
gauge_above:
 ld a,(gneed)
 cp b
 ld a,$81
 jr nc,gauge_solid
 ld a,$E1
 ld (hl),$42
 jr gauge_next
gauge_solid:
 ld (hl),$7E
gauge_next:
 ld (de),a
 inc hl
 inc de
 djnz gauge_row
 ld a,(cmax)                    ; two cells, or three for the bigger one
 rrca
 rrca
 rrca
 ld b,a
 and 1
 add a,a
 or (ix+LIDX)
 add a,a
 ld e,a
 ld d,0
 ld hl,gcells
 add hl,de
 ld a,(hl)
 add a,a
 add a,a
 add a,a
 ld e,a
 inc hl
 ld d,(hl)
 ld hl,gpat
gauge_cell:
 push bc
 push hl
 push de
 ld bc,8
 call LDIRVM
 pop de
 pop hl
 push hl
 push de
 ld bc,gcol-gpat
 add hl,bc
 push hl
 ld hl,$2000
 add hl,de
 ex de,hl
 pop hl
 ld bc,8
 call LDIRVM
 pop de
 pop hl
 ld bc,8
 add hl,bc
 inc d
 pop bc
 djnz gauge_cell
 ret

levers:                         ; the lever at the line you're working is lit
 ld b,0
levers_each:
 push bc
 ld a,b
 add a,a
 ld e,a
 ld d,0
 ld hl,lcells
 add hl,de
 ld a,(hl)
 add a,a
 add a,a
 add a,a
 ld e,a
 inc hl
 ld d,(hl)
 push de
 ld hl,leverpic
 ld bc,8
 call LDIRVM
 pop de
 ld hl,$2000
 add hl,de
 pop bc
 push bc
 ld a,(sel)
 cp b
 ld a,$E1
 jr nz,levers_col
 ld a,(tick)
 and 16
 ld a,$F1
 jr z,levers_col
 ld a,$A1
levers_col:
 ld c,a
 ld a,b                         ; a closed line has no lever
 or a
 jr z,levers_open
 ld a,(two)
 cp 2
 jr z,levers_open
 ld c,$11
levers_open:
 ld a,c
 ld bc,8
 call FILVRM
 pop bc
 inc b
 ld a,b
 cp 2
 jr c,levers_each
 ret

redrawq:
 ld b,0
redrawq_each:
 ld a,(qdirty)
 ld c,a
 ld a,b
 inc a
 ld d,a
 ld a,1
 jr redrawq_go
redrawq_shift:
 add a,a
redrawq_go:
 dec d
 jr nz,redrawq_shift
 and c
 push bc
 call nz,drawq
 pop bc
 inc b
 ld a,b
 cp 4
 jr c,redrawq_each
 xor a
 ld (qdirty),a
 ret
drawq:                          ; B = a queue: a person in each taken place, the wall in the rest
 ld a,b
 ld (qi),a
 call qcap
 or a
 ret z
 ld (qn),a
 ld a,b
 call qaddr
 ld (qwho),hl
 ld a,(hl)
 ld (qc),a
 ld a,b
 ld e,a
 add a,a
 add a,e
 ld e,a
 ld d,0
 ld hl,qcells
 add hl,de
 ld a,(hl)
 ld (qx),a
 inc hl
 ld a,(hl)
 ld (qy),a
 inc hl
 ld a,(hl)
 ld (qs),a
 ld c,0
drawq_each:
 push bc
 ld a,c
 ld hl,qc
 cp (hl)
 jr nc,drawq_empty
 call person
 jr drawq_next
drawq_empty:
 call empty
drawq_next:
 pop bc
 ld a,(qs)
 ld hl,qx
 add a,(hl)
 ld (hl),a
 inc c
 ld a,(qn)
 cp c
 jr nz,drawq_each
 ret
qcell:                          ; DE = the VRAM cell for (qx, qy)
 ld a,(qx)
 add a,a
 add a,a
 add a,a
 ld e,a
 ld a,(qy)
 ld d,a
 ret
person:                         ; C = which place: how they stand, and in what colour, shows how long they've waited
 ld hl,(qwho)
 inc hl
 ld b,0
 add hl,bc
 ld a,(hl)
 ld (thru),a
 and $7F
 ld c,a
 ld e,0                         ; calm
 cp RESTLESS
 jr c,person_mood
 inc e
 cp FURIOUS
 jr c,person_mood
 inc e                          ; waving: two poses in turn
 bit 0,c
 jr z,person_mood
 inc e
person_mood:
 ld d,0
 ld hl,pcols
 add hl,de
 ld a,(hl)
 ld (pcol),a
 ld l,e                         ; 16 bytes to a pose
 ld h,d
 add hl,hl
 add hl,hl
 add hl,hl
 add hl,hl
 ld de,personpic
 add hl,de
 push hl
 ld de,hbuf                     ; the head
 ld bc,8
 ldir
 ld a,(pcol)
 ld b,8
 ld hl,cbuf
person_col:
 ld (hl),a
 inc hl
 djnz person_col
 ld a,(day)                     ; not used yet: from day four, a hat says where they'll get off
 cp 4
 jr nz,person_head
 ld a,(thru)
 add a,a
 ld a,(qi)
 adc a,a
 ld e,a
 ld d,0
 ld hl,hatfor
 add hl,de
 ld l,(hl)
 ld h,0
 ld de,hats
 add hl,de
 ld de,hbuf
 ld bc,3
 ldir
 ld a,(hl)
 ld hl,cbuf
 ld (hl),a
 inc hl
 ld (hl),a
 inc hl
 ld (hl),a
person_head:
 call qcell
 push de
 ld hl,hbuf
 ld bc,8
 call LDIRVM
 pop de
 push de
 ld hl,$2000
 add hl,de
 ex de,hl
 ld hl,cbuf
 ld bc,8
 call LDIRVM
 pop de
 inc d
 pop hl
 ld bc,8
 add hl,bc
person_cell:                    ; HL = 8 pattern bytes, DE = cell
 push de
 ld bc,8
 call LDIRVM
 pop de
 push de
 ld hl,$2000
 add hl,de
 ld a,(pcol)
 ld bc,8
 call FILVRM
 pop de
 ret
empty:
 call qcell
 call restore
 inc d
restore:                        ; DE = a cell: put back the picture's pattern and colours
 push de
 ld hl,pat
 add hl,de
 ld bc,8
 call LDIRVM
 pop de
 push de
 ld hl,col
 add hl,de
 push hl
 ld hl,$2000
 add hl,de
 ex de,hl
 pop hl
 ld bc,8
 call LDIRVM
 pop de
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
say_len:
 ld a,(hl)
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
printc:                         ; the same, in the colour at tcol
 ld a,(hl)
 or a
 ret z
 push hl
 push de
 ld hl,$2000
 add hl,de
 ld a,(tcol)
 ld bc,8
 call FILVRM
 pop de
 pop hl
 push hl
 push de
 ld a,(hl)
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
 jr printc
block:                          ; HL = lines of column, row, colour, text and 0, ended by $FF
 ld a,(hl)
 cp $FF
 ret z
 add a,a
 add a,a
 add a,a
 ld e,a
 inc hl
 ld d,(hl)
 inc hl
 ld a,(hl)
 ld (tcol),a
 inc hl
 call printc
 inc hl
 jr block
messages:                       ; when a message's time is up, show the next or clear it
 ld a,(mode)
 dec a
 ret nz
 ld hl,msgt
 ld a,(hl)
 or a
 ret z
 dec (hl)
 ret nz
 ld hl,(later)
 ld a,h
 or l
 jr z,messages_clear
 ld e,(hl)
 inc hl
 ld d,(hl)
 inc hl
 ld a,d
 or e
 jr z,messages_end
 ld (later),hl
 ex de,hl
 jp say
messages_end:
 ld hl,0
 ld (later),hl
messages_clear:
 ld hl,m_none
 call say
 xor a
 ld (msgt),a
 ret
hudlabels:
 ld hl,$2000
 ld bc,512
 ld a,$F1
 call FILVRM
 ld hl,t_hud
 ld de,0
 call print
 ld hl,t_walked
 ld de,256+14*8
 call print
 ld a,(day)
 add a,'0'
 ld hl,buf
 ld (hl),a
 inc hl
 ld (hl),0
 ld hl,buf
 ld de,4*8
 call print
 ld hl,(target)
 ld de,27*8
 jp num3
hud:
 xor a
 ld (hudd),a
 ld a,(hour)
 ld de,7*8
 call num2
 ld a,(minute)
 ld de,10*8
 call num2
 ld hl,(fares)
 ld de,20*8
 call num3
 ld hl,(walked)
 ld de,256+21*8
num3:                           ; HL = 0-999, DE = cell
 push de
 ld de,buf
 ld bc,-100
 call digit
 ld bc,-10
 call digit
 ld a,l
 add a,'0'
 ld (de),a
 inc de
 xor a
 ld (de),a
 pop de
 ld hl,buf
 jp print
digit:
 ld a,'0'-1
digit_more:
 inc a
 add hl,bc
 jr c,digit_more
 sbc hl,bc
 ld (de),a
 inc de
 ret
num2:                           ; A = 0-99, DE = cell
 ld b,'0'-1
num2_more:
 inc b
 sub 10
 jr nc,num2_more
 add a,10+'0'
 ld hl,buf
 ld (hl),b
 inc hl
 ld (hl),a
 inc hl
 ld (hl),0
 ld hl,buf
 jp print

; ---------------------------------------------------------------- sound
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
 jr sound_water
sound_nextfx:
 ld hl,(fx)
 ld a,h
 or a
 jr z,sound_water
 ld a,(hl)                      ; frames, volume, period low, high
 or a
 jr nz,sound_note
 ld h,a
 ld l,a
 ld (fx),hl
 ld e,0
 ld a,10
 call psg
 jr sound_water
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
sound_water:                    ; the rush of water while it fills
 ld hl,filling
 ld a,(hl)
 or a
 jr z,sound_still
 dec (hl)
 ld a,10
sound_still:
 ld e,a
 ld a,8
 call psg
 ld e,0
 ld a,9
 jp psg

; ---------------------------------------------------------------- tables
targets: dw 72,76               ; fares needed each day
origin: db 24,160, 160,88       ; each line's car at the bottom: x, y
gcells: db 12,9, 22,2, 12,8, 22,2 ; each cistern's top cell, then the bigger ones'
lcells: db 11,9, 21,2           ; each lever's cell
qcells: db 7,20,1, 14,11,1, 19,11,-1, 28,2,-1 ; each queue's first place, and which way it grows
caps1: db 6,6,0,0
caps2: db 6,3,3,6
pcols: db $4B,$DB,$8B,$8B       ; calm in dark blue, restless in magenta, waving in red, on the wall
hatfor: db 0,4, 8,8, 4,4, 0,8   ; each queue's hats: getting off at the first stop, and going on. 0 middle, 4 top, 8 town
hats:                           ; three rows and a colour on the wall
 db %00010000,%00011000,%01111110,$CB ; green point: the middle
 db %00111100,%00111100,%01111110,$1B ; tall black: the top
 db %00000000,%01111100,%11111111,$6B ; flat red cap: the town
signs:                          ; the same hats, larger, on a white sign at each station: cell, colour, picture
 db 17,13,$CF,%00011000,%00011000,%00111100,%00111100,%01111110,%11111111,0,0
 db 24,4,$1F,%00111100,%00111100,%00111100,%00111100,%01111110,%11111111,0,0
 db 9,22,$6F,0,0,%01111000,%11111100,%11111111,%11111111,0,0
rates1: db 110,80,5             ; each day's stream, downs and crowd
rates2: db 210,115,4
loops: ; how far apart the cars stand at each place on the track, where they pass
 db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,1,1,2,2,3,3,4,4
 db 4,4,4,4,4,4,4,4,4,4,4,3,3,2,2,1,1,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
 db 0,0,0,0,0,0,0,0,0
t_title:
 db 1,2,$67,"WATER CAR",0
 db 1,4,$47,"WATER IN THE TOP CAR",0
 db 1,5,$47,"PULLS THE OTHER UP.",0
 db 1,6,$47,"SO DO PEOPLE COMING",0
 db 1,7,$47,"DOWN.",0
 db $FF
t_choose:
 db 1,2,$67,"THE TOWN IS PLEASED.",0
 db 1,3,$67,"IT WILL BUY YOU:",0
 db 1,5,$17,"LEFT: SECOND SPRING",0
 db 1,6,$47,"MORE WATER ALL DAY",0
 db 1,7,$17,"RIGHT: BIG CISTERNS",0
 db 1,8,$47,"SAVE MORE FOR TRAINS",0
 db $FF
t_ctrls:
 db 0,11,$67,"SPACE",0
 db 6,11,$47,"SEND",0
 db $FF
t_ctrls2:
 db 0,12,$67,"LEFT",0
 db 5,12,$47,"LOWER",0
 db 0,13,$67,"RIGHT",0
 db 6,13,$47,"UPPER",0
 db $FF
t_closed:
 db 23,2,$6B,"CLOSED",0
 db $FF
t_hud: db "DAY    00:00  FARES     OF",0
t_train: db "TRAIN 00:00",0
t_none: db "NO MORE TRAINS",0
t_walked: db "WALKED",0
m_start: db "PRESS SPACE TO START.",0
m_send: db "PRESS SPACE TO SEND THE CAR.",0
m_train: db "A TRAIN IS IN! THEY ALL WANT UP.",0
m_save: db "SAVE WATER FOR THE NEXT TRAIN.",0
m_white: db "WHITE IS THE WATER IT WILL USE.",0
m_weight: db "PEOPLE COMING DOWN SAVE WATER.",0
c_day1: dw m_white,m_save,m_weight,0
m_nobody: db "NOBODY'S ABOARD YET.",0
m_short: db "NOT ENOUGH WATER YET.",0
m_wait: db "WAIT FOR EVERYONE TO GET OFF.",0
m_walk: db "TIRED OF WAITING, ONE WALKED.",0
m_cross: db "WAVING? THEY'LL SOON WALK OFF.",0
m_full: db "PLATFORM FULL. ONE WALKED.",0
m_hats: db "MATCH HATS TO THE STATION SIGNS.",0
m_choose: db "PRESS LEFT OR RIGHT TO CHOOSE.",0
m_won: db "DAY OVER. ENOUGH FARES!",0
m_won2: db "DAY OVER. THE TOWN IS DELIGHTED.",0
m_lost: db "DAY OVER. NOT ENOUGH FARES.",0
m_day2: db "A SECOND LINE. LEFT AND RIGHT.",0
m_refill: db "ITS WATER REFILLS THE LOWER ONE.",0
c_day2: dw m_refill,0
m_lower: db "THE LOWER LINE.",0
m_upper: db "THE UPPER LINE.",0
m_none: db 0
; frames, volume, period
fx_go: db 3,12
 dw 300
 db 3,11
 dw 280
 db 0
fx_no: db 3,9
 dw 1800
 db 0
fx_bell: db 4,14
 dw 53
 db 4,10
 dw 53
 db 6,8
 dw 53
 db 0
fx_fare: db 2,11
 dw 143
 db 3,10
 dw 107
 db 0
fx_train: db 8,13
 dw 180
 db 3,0
 dw 180
 db 14,13
 dw 180
 db 0
fx_day: db 6,13
 dw 214
 db 6,13
 dw 170
 db 6,13
 dw 143
 db 20,13
 dw 107
 db 0
pat: incbin "art/pat.bin"
col: incbin "art/col.bin"
font: incbin "art/font.bin"
personpic: incbin "art/person.bin"
leverpic: incbin "art/lever.bin"
spr: incbin "art/spr.bin"
sprend:
 ds $C000-$
