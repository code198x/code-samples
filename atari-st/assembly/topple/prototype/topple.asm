; Topple: a domino run, a record to beat and a cat. For the Atari ST, colour monitor, 512 KB.
; Loaded at $20000 by disk-start.asm, or by rom-start.asm on a machine with no TOS. It uses nothing from TOS.
 section code,code
BACK equ $50000                    ; the empty room
WORK equ $58000                    ; the room with everything in it
SCREEN equ $60000
V equ $68000                       ; variables, always in a6
STACK equ $70000
TOP equ $70000                     ; where the hand and a carried cat are added
HANDFUL equ 12                     ; how many you can carry
CRATEX equ 30                      ; the box
CRATEY equ 180
N equ 101                          ; the start domino, and a hundred in the box
TARGET equ 60                      ; the record to begin with
STEP equ 8                         ; how far apart dominoes are stood
REACH equ 14                       ; how far a falling one can reach
FALLT equ 4                        ; frames between one stage of a fall and the next
ROUND equ 100                      ; seconds
BELLX equ 296
BELLY equ 184
STARTX equ 24
STARTY equ 66
HUD equ 16
 include "art/art.inc"
; one domino
 rsreset
D_X rs.w 1
D_Y rs.w 1
D_SX rs.w 1                        ; where its picture goes
D_SY rs.w 1
D_SPR rs.l 1
D_DIR rs.b 1                       ; sixteenths of a turn, clockwise from right
D_ST rs.b 1                        ; 0 in the box, 1 standing, 2 and 3 falling, 4 down
D_COL rs.b 1
D_T rs.b 1
D_LINK rs.w 1                      ; when it fell in the run
D_PAD rs.w 1
D_SIZE equ 20
; variables
 rsreset
ticks rs.w 1                       ; counts fields
frame rs.w 1                       ; counts trips round the main loop
late rs.w 1
mode rs.w 1                        ; 0 title, 1 building, 2 the big push, 3 result, 4 title push, 5 clearing up
held rs.w 1                        ; mouse button
press rs.w 1                       ; just pressed
release rs.w 1
hx rs.w 1
hy rs.w 1
rawb rs.w 1
rawx rs.w 1
rawy rs.w 1
ikn rs.w 1
drawing rs.w 1                     ; 0 no, 1 laying dominoes, 2 holding the cat, 3 pressed the first domino
anchor rs.l 1                      ; the domino we're laying on from
fresh rs.w 1                       ; it was just put down, so it can still turn
cool rs.w 1
carried rs.w 1                     ; dominoes in the hand
rung rs.w 1                        ; the line's reached the bell
ardx rs.w 1                        ; where the arrow is
placed rs.w 1                      ; stood up so far, for colours and notes
standing rs.w 1
falling rs.w 1
down rs.w 1
quiet rs.w 1
toll rs.w 1                        ; how many this accident has cost
told rs.w 1                        ; explained gaps yet?
count rs.w 1                       ; the run's length
rang rs.w 1
bellt rs.w 1
bellf rs.w 1
record rs.w 1
secs rs.w 1
sect rs.w 1
timeup rs.w 1
wait rs.w 1
zoomat rs.w 1
seed rs.w 1
best rs.w 1
wins rs.w 1
cst rs.w 1                         ; the cat: see C_ below
ct rs.w 1
cx rs.w 1
cy rs.w 1
cfx rs.w 1
cfy rs.w 1
cvx rs.w 1
cvy rs.w 1
csteps rs.w 1
cface rs.w 1                       ; 0 right, 1 left
cspr rs.w 1
cross rs.w 1                       ; how fed up it is
crosst rs.w 1
cprey rs.l 1                       ; the domino it has its eye on
clegs rs.w 1                       ; laps left
busyx rs.w 1                       ; where the interesting thing is happening
busyy rs.w 1
busy rs.w 1
cdirt rs.w 1
orect rs.w 4
nrect rs.w 4
ohand rs.w 4
nhand rs.w 4
crx0 rs.w 1
cry0 rs.w 1
crx1 rs.w 1
cry1 rs.w 1
bflag rs.w 1
brows rs.w 1
stride rs.l 1
onto rs.l 1                        ; which screen we're drawing on
only rs.w 1                        ; only the top layer moved
catdone rs.w 1
belldone rs.w 1
arrow rs.w 1
arrowy rs.w 1
num rs.w 1
fx rs.b 36                       ; three sounds: period, change, volume, fade, noise, script
ordn rs.w 1
order rs.l 103                      ; what is on the floor, furthest first
doms rs.w 1010                      ; N records of D_SIZE bytes
VSIZE rs.w 0
C_SLEEP equ 0
C_SIT equ 1
C_WALK equ 2
C_WARN equ 3
C_PAT equ 4
C_HELD equ 5
C_ZWARN equ 6
C_ZOOM equ 7
C_SMUG equ 8

start: move.w #$2700,sr
 lea STACK,sp
 lea V,a6
 move.l a6,a0
 move.w #VSIZE/2,d0
clear: clr.w (a0)+
 dbra d0,clear
 ; the machine
 clr.b $fffffa07.w                 ; no interrupts but the keyboard's
 move.b #$40,$fffffa09.w
 clr.b $fffffa13.w
 move.b #$40,$fffffa15.w
 move.b #$40,$fffffa17.w
 move.l #vbl,$70.w
 move.l #ikbd,$118.w
 move.l #nothing,$68.w
 move.b #3,$fffffc00.w             ; both serial chips
 move.b #3,$fffffc04.w
 move.b #$96,$fffffc00.w
 move.b #$15,$fffffc04.w
 move.b #2,$ffff820a.w             ; 50 Hz, sixteen colours
 clr.b $ffff8260.w
 move.b #SCREEN>>16,$ffff8201.w
 move.b #(SCREEN>>8)&255,$ffff8203.w
 lea a_pal,a0
 lea $ffff8240.w,a1
 moveq #15,d0
pal: move.w (a0)+,(a1)+
 dbra d0,pal
 moveq #7,d0                       ; sound: three tones, quiet, and let go of the disk drive
 bsr ymread
 and.b #$c0,d1
 or.b #$78,d1
 move.b d1,$ffff8802.w
 moveq #14,d0
 bsr ymread
 or.b #7,d1
 move.b d1,$ffff8802.w
 ; the room
 lea a_room,a0
 lea BACK,a1
 lea WORK,a2
 lea SCREEN,a3
 move.w #7999,d0
room1: move.l (a0)+,d1
 move.l d1,(a1)+
 move.l d1,(a2)+
 move.l d1,(a3)+
 dbra d0,room1
 move.w #TARGET,record(a6)
 move.w #160,hx(a6)
 move.w #120,hy(a6)
 move.w hx(a6),rawx(a6)
 move.w hy(a6),rawy(a6)
 move.w #$4d3,seed(a6)
 bsr handrect
 bsr keephand
 bsr title
 move.w #$2300,sr

main: move.w frame(a6),d0          ; wait for the next picture
main1: cmp.w ticks(a6),d0
 beq.s main1
 move.w ticks(a6),d1
 sub.w d0,d1
 subq.w #1,d1
 beq.s main2
 add.w d1,late(a6)
main2: move.w ticks(a6),frame(a6)
 bsr readhand
 bsr handrect
 bsr fall
 move.w mode(a6),d0
 add.w d0,d0
 move.w modes(pc,d0.w),d0
 jsr modes(pc,d0.w)
 bsr bells
 bsr showhand
 bsr sound
 bra main
modes: dc.w mtitle-modes,mplay-modes,mpush-modes,mresult-modes,mpush-modes,mclear-modes

; ---------------------------------------------------------------- interrupts
vbl: addq.w #1,V+ticks
nothing: rte
ikbd: movem.l d0-d1/a6,-(sp)
 lea V,a6
ikbd1: btst #0,$fffffc00.w
 beq ikbd9
 move.b $fffffc02.w,d0
 move.w ikn(a6),d1
 bne.s ikbd2
 move.b d0,d1                      ; a mouse report starts $F8 to $FB, with the buttons in it
 and.b #$fc,d1
 cmp.b #$f8,d1
 bne.s ikbd1
 and.w #3,d0
 move.w d0,rawb(a6)
 move.w #1,ikn(a6)
 bra.s ikbd1
ikbd2: ext.w d0
 subq.w #1,d1
 bne.s ikbd3
 add.w rawx(a6),d0
 bpl.s ikbx1
 moveq #0,d0
ikbx1: cmp.w #319,d0
 ble.s ikbx2
 move.w #319,d0
ikbx2: move.w d0,rawx(a6)
 move.w #2,ikn(a6)
 bra.s ikbd1
ikbd3: add.w rawy(a6),d0
 cmp.w #20,d0
 bge.s ikby1
 moveq #20,d0
ikby1: cmp.w #198,d0
 ble.s ikby2
 move.w #198,d0
ikby2: move.w d0,rawy(a6)
 clr.w ikn(a6)
 bra ikbd1
ikbd9: btst #0,$fffffc04.w         ; nothing should arrive by MIDI, but don't get stuck if it does
 beq.s ikbd10
 move.b $fffffc06.w,d0
ikbd10: movem.l (sp)+,d0-d1/a6
 rte

readhand: move.w rawx(a6),hx(a6)
 move.w rawy(a6),hy(a6)
 move.w rawb(a6),d0
 and.w #3,d0
 sne d0
 and.w #1,d0
 move.w held(a6),d1
 move.w d0,held(a6)
 clr.w press(a6)
 clr.w release(a6)
 cmp.w d0,d1
 beq.s readh9
 tst.w d0
 beq.s readh1
 move.w #1,press(a6)
 rts
readh1: move.w #1,release(a6)
readh9: rts

; ---------------------------------------------------------------- drawing
; Put right everything in a rectangle: D0,D1 to D2,D3 (not included), in pixels.
redraw: movem.l d0-d7/a0-a5,-(sp)
 asr.w #4,d0
 bpl.s redr1
 moveq #0,d0
redr1: add.w #15,d2
 asr.w #4,d2
 cmp.w #20,d2
 ble.s redr2
 moveq #20,d2
redr2: cmp.w #HUD,d1
 bge.s redr3
 moveq #HUD,d1
redr3: cmp.w #200,d3
 ble.s redr4
 move.w #200,d3
redr4: cmp.w d0,d2
 ble redr99
 cmp.w d1,d3
 ble redr99
 movem.w d0-d3,crx0(a6)
 tst.w only(a6)
 bne redr30
 move.l #WORK,onto(a6)
 lea BACK,a0
 lea WORK,a1
 bsr copyrect
 clr.w catdone(a6)
 clr.w belldone(a6)
 cmp.w #C_HELD,cst(a6)
 bne.s redr5
 move.w #1,catdone(a6)
redr5: movem.w crx0(a6),d4-d7       ; now the edges in pixels, less a domino's width
 asl.w #4,d4
 sub.w #16,d4
 asl.w #4,d6
 sub.w #20,d5
 lea order(a6),a4
 move.w ordn(a6),d3
 bra redr19
redr10: move.l (a4)+,a2
 tst.w catdone(a6)
 bne.s redr11
 move.w cy(a6),d0
 cmp.w D_Y(a2),d0
 bge.s redr11
 bsr drawcat
redr11: tst.w belldone(a6)
 bne.s redr12
 cmp.w #BELLY,D_Y(a2)
 ble.s redr12
 bsr drawbell
redr12: move.w D_SX(a2),d0
 cmp.w d4,d0
 ble.s redr19
 cmp.w d6,d0
 bge.s redr19
 move.w D_SY(a2),d1
 cmp.w d5,d1
 ble.s redr19
 cmp.w d7,d1
 bge.s redr19
 move.l D_SPR(a2),a0
 move.w d3,-(sp)
 moveq #1,d2
 moveq #20,d3
 bsr blit
 move.w (sp)+,d3
redr19: dbra d3,redr10
 tst.w catdone(a6)
 bne.s redr20
 bsr drawcat
redr20: tst.w belldone(a6)
 bne.s redr21
 bsr drawbell
redr21: tst.w arrow(a6)
 beq.s redr22
 lea a_arrow,a0
 move.w ardx(a6),d0
 move.w arrowy(a6),d1
 moveq #1,d2
 moveq #20,d3
 bsr blit
redr22:
redr30: lea nhand(a6),a0           ; does the top layer come into it?
 bsr touches
 bne.s redr31
 cmp.w #C_HELD,cst(a6)
 bne.s redr29
 bsr catrect
 lea nrect(a6),a0
 bsr touches
 bne.s redr31
redr29: lea WORK,a0                ; no: straight to the screen
 lea SCREEN,a1
 bsr copyrect
 bra redr99
redr31: lea WORK,a0
 lea TOP,a1
 bsr copyrect
 move.l #TOP,onto(a6)
 cmp.w #C_HELD,cst(a6)
 bne.s redr23
 lea a_held,a0
 move.w cx(a6),d0
 sub.w #16,d0
 move.w cy(a6),d1
 sub.w #60,d1
 moveq #2,d2
 moveq #64,d3
 bsr blit
redr23: lea a_hand,a0
 tst.w held(a6)
 beq.s redr24
 lea 480(a0),a0
redr24: move.w hx(a6),d0
 sub.w #9,d0
 move.w hy(a6),d1
 sub.w #18,d1
 moveq #2,d2
 moveq #24,d3
 bsr blit
 lea TOP,a0
 lea SCREEN,a1
 bsr copyrect
redr99: movem.l (sp)+,d0-d7/a0-a5
 rts
; Does the box at A0 (x,y,x,y) overlap the current rectangle? NZ if so.
touches: movem.w crx0(a6),d0-d3
 asl.w #4,d0
 asl.w #4,d2
 cmp.w 4(a0),d0
 bge.s touc1
 cmp.w 6(a0),d1
 bge.s touc1
 cmp.w (a0),d2
 ble.s touc1
 cmp.w 2(a0),d3
 ble.s touc1
 moveq #1,d0
 rts
touc1: moveq #0,d0
 rts
drawcat: movem.l d0-d3/a0,-(sp)
 move.w #1,catdone(a6)
 move.w cspr(a6),d0
 tst.w cface(a6)
 beq.s drawc1
 add.w #13,d0
drawc1: mulu #1200,d0
 lea a_cat,a0
 add.l d0,a0
 move.w cx(a6),d0
 sub.w #24,d0
 move.w cy(a6),d1
 sub.w #36,d1
 moveq #3,d2
 moveq #40,d3
 bsr blit
 movem.l (sp)+,d0-d3/a0
 rts
drawbell: movem.l d0-d3/a0,-(sp)
 move.w #1,belldone(a6)
 lea a_bell,a0
 tst.w bellf(a6)
 beq.s drawb1
 lea 480(a0),a0
drawb1: move.w #BELLX-16,d0
 move.w #BELLY-19,d1
 moveq #2,d2
 moveq #24,d3
 bsr blit
 movem.l (sp)+,d0-d3/a0
 rts
; Copy the current rectangle from one screen (A0) to another (A1).
copyrect: movem.w crx0(a6),d0-d3
 sub.w d1,d3
 subq.w #1,d3
 sub.w d0,d2
 mulu #160,d1
 asl.w #3,d0
 ext.l d0
 add.l d0,d1
 add.l d1,a0
 add.l d1,a1
 move.w d2,d4
 asl.w #3,d4
 neg.w d4
 add.w #160,d4
 subq.w #1,d2
copyr1: move.w d2,d0
copyr2: move.l (a0)+,(a1)+
 move.l (a0)+,(a1)+
 dbra d0,copyr2
 add.w d4,a0
 add.w d4,a1
 dbra d3,copyr1
 rts

; Draw a picture into WORK, inside the current rectangle. A0 picture, D0,D1 where, D2 columns, D3 rows.
blit: movem.l d0-d7/a0-a5,-(sp)
 move.w d3,d4
 mulu #10,d4
 move.l d4,stride(a6)
 move.w cry0(a6),d5
 sub.w d1,d5
 ble.s blit1
 add.w d5,d1                       ; above the top: skip some rows
 sub.w d5,d3
 mulu #10,d5
 add.l d5,a0
blit1: move.w cry1(a6),d5
 sub.w d1,d5
 cmp.w d3,d5
 bge.s blit2
 move.w d5,d3
blit2: tst.w d3
 ble blit99
 subq.w #1,d3
 move.w d3,brows(a6)
 move.w d0,d7
 and.w #15,d7
 asr.w #4,d0
 mulu #160,d1
 move.w d0,d5
 ext.l d5
 asl.l #3,d5
 add.l d5,d1
 move.l onto(a6),a1
 add.l d1,a1
 move.w d2,d6
 subq.w #1,d6
blit3: moveq #0,d5                 ; which halves of this column can be seen?
 cmp.w crx0(a6),d0
 blt.s blit4
 cmp.w crx1(a6),d0
 bge.s blit4
 moveq #1,d5
blit4: addq.w #1,d0
 tst.w d7
 beq.s blit5
 cmp.w crx0(a6),d0
 blt.s blit5
 cmp.w crx1(a6),d0
 bge.s blit5
 addq.w #2,d5
blit5: move.l a0,a2
 move.l a1,a3
 move.w brows(a6),d3
 subq.w #1,d5
 bmi blit90
 beq blitl
 subq.w #1,d5
 beq blitr
 move.w d0,-(sp)
blitb: moveq #0,d4                 ; both halves
 move.w (a2)+,d4
 beq blitb8
 swap d4
 lsr.l d7,d4
 tst.w d4
 beq blitb5                        ; often only one half has anything in it
 swap d4
 tst.w d4
 beq blitb6
 swap d4
 not.l d4
 rept 4
 moveq #0,d5
 move.w (a2)+,d5
 swap d5
 lsr.l d7,d5
 move.w 8(a3),d1
 and.w d4,d1
 or.w d5,d1
 move.w d1,8(a3)
 swap d4
 swap d5
 move.w (a3),d1
 and.w d4,d1
 or.w d5,d1
 move.w d1,(a3)+
 swap d4
 endr
 lea 152(a3),a3
 dbra d3,blitb
 bra blitb9
blitb5: swap d4
 not.w d4
 rept 4
 move.w (a2)+,d5
 lsr.w d7,d5
 move.w (a3),d1
 and.w d4,d1
 or.w d5,d1
 move.w d1,(a3)+
 endr
 lea 152(a3),a3
 dbra d3,blitb
 bra blitb9
blitb6: swap d4
 not.w d4
 moveq #16,d1                      ; the right half is the word shifted the other way
 sub.w d7,d1
 rept 4
 move.w (a2)+,d5
 lsl.w d1,d5
 move.w 8(a3),d0
 and.w d4,d0
 or.w d5,d0
 move.w d0,8(a3)
 addq.l #2,a3
 endr
 lea 152(a3),a3
 dbra d3,blitb
 bra blitb9
blitb8: addq.l #8,a2
 lea 160(a3),a3
 dbra d3,blitb
 bra blitb9
blitb9: move.w (sp)+,d0
 bra blit90
blitl: move.w (a2)+,d4             ; the left half only
 beq.s blitl8
 lsr.w d7,d4
 not.w d4
 rept 4
 move.w (a2)+,d5
 lsr.w d7,d5
 move.w (a3),d1
 and.w d4,d1
 or.w d5,d1
 move.w d1,(a3)+
 endr
 lea 152(a3),a3
 dbra d3,blitl
 bra blit90
blitl8: addq.l #8,a2
 lea 160(a3),a3
 dbra d3,blitl
 bra blit90
blitr: addq.l #8,a3                ; the right half only
blitr1: moveq #0,d4
 move.w (a2)+,d4
 beq.s blitr8
 swap d4
 lsr.l d7,d4
 not.w d4
 rept 4
 moveq #0,d5
 move.w (a2)+,d5
 swap d5
 lsr.l d7,d5
 move.w (a3),d1
 and.w d4,d1
 or.w d5,d1
 move.w d1,(a3)+
 endr
 lea 152(a3),a3
 dbra d3,blitr1
 bra blit90
blitr8: addq.l #8,a2
 lea 160(a3),a3
 dbra d3,blitr1
blit90: add.l stride(a6),a0
 addq.l #8,a1
 dbra d6,blit3
blit99: movem.l (sp)+,d0-d7/a0-a5
 rts

; Something moved: A0 where it was (x,y,x,y), A1 where it is now. One redraw if they're close, two if not.
moved: movem.w (a0),d0-d3
 movem.w (a1),d4-d7
 move.w d4,-(sp)
 sub.w d0,d4
 bpl.s moved1
 neg.w d4
moved1: cmp.w #40,d4
 bgt.s moved5
 move.w d5,d4
 sub.w d1,d4
 bpl.s moved2
 neg.w d4
moved2: cmp.w #40,d4
 bgt.s moved5
 move.w (sp)+,d4
 cmp.w d0,d4
 bge.s moved3
 move.w d4,d0
moved3: cmp.w d1,d5
 bge.s moved4
 move.w d5,d1
moved4: cmp.w d2,d6
 ble.s moved41
 move.w d6,d2
moved41: cmp.w d3,d7
 ble.s moved42
 move.w d7,d3
moved42: move.l (a1)+,(a0)+
 move.l (a1)+,(a0)+
 bra redraw
moved5: addq.l #2,sp
 move.l (a1),(a0)
 move.l 4(a1),4(a0)
 bsr redraw
 movem.w (a1),d0-d3
 bra redraw

handrect: lea nhand(a6),a1
 move.w hx(a6),d0
 sub.w #9,d0
 move.w d0,(a1)
 add.w #32,d0
 move.w d0,4(a1)
 move.w hy(a6),d0
 sub.w #18,d0
 move.w d0,2(a1)
 add.w #24,d0
 move.w d0,6(a1)
 rts
keephand: move.l nhand(a6),ohand(a6)
 move.l nhand+4(a6),ohand+4(a6)
 rts
showhand: bsr handrect
 lea ohand(a6),a0
 move.w press(a6),d0
 or.w release(a6),d0
 bne.s showh1
 move.l (a0),d0
 cmp.l (a1),d0
 beq.s showh9
showh1: move.w #1,only(a6)
 bsr moved
 clr.w only(a6)
showh9: rts
catrect: lea nrect(a6),a1
 moveq #24,d2
 moveq #36,d3
 moveq #48,d4
 moveq #40,d5
 cmp.w #C_HELD,cst(a6)
 bne.s catr1
 moveq #16,d2
 moveq #60,d3
 moveq #32,d4
 moveq #64,d5
catr1: move.w cx(a6),d0
 sub.w d2,d0
 move.w d0,(a1)
 add.w d4,d0
 move.w d0,4(a1)
 move.w cy(a6),d0
 sub.w d3,d0
 move.w d0,2(a1)
 add.w d5,d0
 move.w d0,6(a1)
 rts
showcat: bsr catrect
 lea orect(a6),a0
 bra moved

; Draw a domino's place again: A2.
showdom: movem.l d0-d3,-(sp)
 move.w D_SX(a2),d0
 move.w D_SY(a2),d1
 move.w d0,d2
 add.w #16,d2
 move.w d1,d3
 add.w #20,d3
 bsr redraw
 movem.l (sp)+,d0-d3
 rts
; Give A2 its new picture, and put right the places of both the old one and the new.
change: movem.l d0-d5,-(sp)
 move.w D_SX(a2),d0
 move.w D_SY(a2),d1
 bsr setspr
 move.w D_SX(a2),d4
 move.w D_SY(a2),d5
 move.w d0,d2
 move.w d1,d3
 cmp.w d4,d0
 ble.s chan1
 move.w d4,d0
chan1: cmp.w d4,d2
 bge.s chan2
 move.w d4,d2
chan2: cmp.w d5,d1
 ble.s chan3
 move.w d5,d1
chan3: cmp.w d5,d3
 bge.s chan4
 move.w d5,d3
chan4: add.w #16,d2
 add.w #20,d3
 bsr redraw
 movem.l (sp)+,d0-d5
 rts
; Choose A2's picture from the way it faces and how far it's fallen.
setspr: movem.l d0-d1/a0,-(sp)
 moveq #0,d0
 move.b D_COL(a2),d0
 mulu #56,d0
 moveq #0,d1
 move.b D_DIR(a2),d1
 cmp.b #1,D_ST(a2)
 bne.s setsp1
 and.w #7,d1
 bra.s setsp2
setsp1: add.w #8,d1
 add.w d1,d0
 move.b D_ST(a2),d1
 subq.b #2,d1
 asl.w #4,d1
setsp2: add.w d1,d0
 lea a_domhot,a0
 add.w d0,a0
 add.w d0,a0
 move.b (a0)+,d1
 ext.w d1
 add.w D_X(a2),d1
 move.w d1,D_SX(a2)
 move.b (a0),d1
 ext.w d1
 add.w D_Y(a2),d1
 move.w d1,D_SY(a2)
 mulu #200,d0
 add.l #a_dom,d0
 move.l d0,D_SPR(a2)
 movem.l (sp)+,d0-d1/a0
 rts

; ---------------------------------------------------------------- arithmetic
random: move.w seed(a6),d0         ; D0 = 0 to 65535
 mulu #25173,d0
 add.w #13849,d0
 move.w d0,seed(a6)
 rol.w #7,d0
 rts
; D0,D1 = across and down. Make D1 floor distance: the floor is seen at a slant.
slant: muls #85,d1
 asr.l #6,d1
 rts
; D0 = how far D0,D1 is, near enough.
length: tst.w d0
 bpl.s leng1
 neg.w d0
leng1: tst.w d1
 bpl.s leng2
 neg.w d1
leng2: cmp.w d1,d0
 bge.s leng3
 exg d0,d1
leng3: mulu #3,d1
 lsr.w #3,d1
 add.w d1,d0
 rts
; D0 = which sixteenth of a turn D0,D1 points to.
facing: movem.l d1-d6/a0-a1,-(sp)
 lea a_cos,a0
 lea a_sin,a1
 moveq #0,d2
 move.l #-$7fffffff,d3
 moveq #0,d6
faci1: move.w (a0)+,d4
 muls d0,d4
 move.w (a1)+,d5
 muls d1,d5
 add.l d5,d4
 cmp.l d3,d4
 ble.s faci2
 move.l d4,d3
 move.w d2,d6
faci2: addq.w #1,d2
 cmp.w #16,d2
 bne.s faci1
 move.w d6,d0
 movem.l (sp)+,d1-d6/a0-a1
 rts
; Nearest standing domino to D0,D1 within D2 (floor distance), ignoring A3. A2 = it, or 0. D2 = how far.
nearest: movem.l d0-d1/d3-d7/a0,-(sp)
 move.w d0,d4
 move.w d1,d5
 move.w d2,d6
 moveq #0,d7
 lea doms(a6),a0
 moveq #N-1,d3
near1: cmp.b #1,D_ST(a0)
 bne.s near5
 cmp.l a3,a0
 beq.s near5
 move.w D_X(a0),d0
 sub.w d4,d0
 bpl.s near2
 neg.w d0
near2: cmp.w d6,d0
 bgt.s near5
 move.w D_Y(a0),d1
 sub.w d5,d1
 bsr slant
 bsr length
 cmp.w d6,d0
 bgt.s near5
 move.w d0,d6
 move.l a0,d7
near5: lea D_SIZE(a0),a0
 dbra d3,near1
 move.w d6,d2
 move.l d7,a2
 movem.l (sp)+,d0-d1/d3-d7/a0
 rts

; ---------------------------------------------------------------- standing dominoes up
; Stand one at D0,D1 facing D2. A2 = it, or 0 if there isn't one.
stand: movem.l d0-d4/a0-a1,-(sp)
 lea doms+D_SIZE(a6),a2
 moveq #N-2,d3
stand1: tst.b D_ST(a2)
 beq.s stand2
 lea D_SIZE(a2),a2
 dbra d3,stand1
 sub.l a2,a2
 bra stand9
stand2: move.w d0,D_X(a2)
 move.w d1,D_Y(a2)
 move.b d2,D_DIR(a2)
 move.b #1,D_ST(a2)
 clr.w D_LINK(a2)
 move.w placed(a6),d0              ; six of each colour
 addq.w #1,placed(a6)
 ext.l d0
 divu #6,d0
 and.l #$ffff,d0
 divu #5,d0
 swap d0
 move.b d0,D_COL(a2)
 bsr setspr
 bsr enlist
 addq.w #1,standing(a6)
 bsr showdom
stand9: movem.l (sp)+,d0-d4/a0-a1
 rts
enlist: movem.l d0-d1/a0-a1,-(sp)  ; put A2 in the drawing order
 move.w ordn(a6),d0
 addq.w #1,ordn(a6)
 lea order(a6),a0
 add.w d0,a0
 add.w d0,a0
 add.w d0,a0
 add.w d0,a0
 move.w D_Y(a2),d1
 bra.s enli2
enli1: move.l -(a0),a1
 cmp.w D_Y(a1),d1
 bge.s enli3
 move.l a1,4(a0)
enli2: dbra d0,enli1
 move.l a2,(a0)
 bra.s enli9
enli3: move.l a2,4(a0)
enli9: movem.l (sp)+,d0-d1/a0-a1
 rts
delist: movem.l d0/a0,-(sp)
 lea order(a6),a0
 move.w ordn(a6),d0
 bra.s deli2
deli1: cmp.l (a0)+,a2
 beq.s deli3
deli2: dbra d0,deli1
 bra.s deli9
deli3: subq.w #1,ordn(a6)
 bra.s deli5
deli4: move.l (a0),-4(a0)
 addq.l #4,a0
deli5: dbra d0,deli4
deli9: movem.l (sp)+,d0/a0
 rts
; Back in the box: A2.
box: bsr delist
 clr.b D_ST(a2)
 bra showdom

; ---------------------------------------------------------------- falling down
; Push A2 the way D0 points. It can only fall forwards or backwards.
knock: cmp.b #1,D_ST(a2)
 bne.s knock9
 movem.l d0-d2/a0-a1,-(sp)
 move.b D_DIR(a2),d1
 sub.b d1,d0
 and.b #15,d0
 cmp.b #4,d0
 bls.s knock1
 cmp.b #12,d0
 bhs.s knock1
 eor.b #8,d1
 move.b d1,D_DIR(a2)
knock1: move.b #2,D_ST(a2)
 move.b #FALLT,D_T(a2)
 addq.w #1,falling(a6)
 subq.w #1,standing(a6)
 addq.w #1,toll(a6)
 clr.w quiet(a6)
 addq.w #1,count(a6)
 move.w count(a6),D_LINK(a2)
 bsr clack
 bsr change
 movem.l (sp)+,d0-d2/a0-a1
knock9: rts

fall: addq.w #1,quiet(a6)
 tst.w falling(a6)
 beq.s fall9
 lea doms(a6),a2
 moveq #N-1,d7
fall1: move.b D_ST(a2),d0
 subq.b #2,d0
 bmi.s fall5
 cmp.b #2,d0
 bhs.s fall5
 subq.b #1,D_T(a2)
 bne.s fall5
 move.b #FALLT,D_T(a2)
 addq.b #1,D_ST(a2)
 cmp.b #4,D_ST(a2)
 bne.s fall2
 subq.w #1,falling(a6)
 addq.w #1,down(a6)
fall2: bsr change
 cmp.b #3,D_ST(a2)
 bne.s fall5
 bsr strike
fall5: lea D_SIZE(a2),a2
 dbra d7,fall1
fall9: rts
; A2 has fallen far enough to hit things. Look at everything in front of it.
strike: movem.l d0-d7/a0-a3,-(sp)
 move.l a2,a3
 moveq #0,d7
 move.b D_DIR(a3),d7
 lea a_cos,a0
 add.w d7,a0
 move.w 0(a0,d7.w),d4              ; which way it fell
 move.w 32(a0,d7.w),d5
 lea doms(a6),a2
 moveq #N-1,d6
stri1: cmp.b #1,D_ST(a2)
 bne.s stri5
 move.w D_X(a2),d0
 sub.w D_X(a3),d0
 cmp.w #REACH+2,d0
 bgt.s stri5
 cmp.w #-REACH-2,d0
 blt.s stri5
 move.w D_Y(a2),d1
 sub.w D_Y(a3),d1
 cmp.w #REACH+2,d1
 bgt.s stri5
 cmp.w #-REACH-2,d1
 blt.s stri5
 bsr ahead
 ble.s stri5
 cmp.w #REACH,d2
 bgt.s stri5
 cmp.w #7,d3
 bgt.s stri5
 move.w d7,d0
 bsr knock
stri5: lea D_SIZE(a2),a2
 dbra d6,stri1
 move.w #BELLX,d0                  ; and the bell
 sub.w D_X(a3),d0
 move.w #BELLY-2,d1
 sub.w D_Y(a3),d1
 bsr ahead
 ble.s stri9
 cmp.w #24,d2
 bgt.s stri9
 cmp.w #12,d3
 bgt.s stri9
 move.w #1,rang(a6)
 move.w #70,bellt(a6)
 lea s_bell,a0
 bsr playb
stri9: movem.l (sp)+,d0-d7/a0-a3
 rts
; D0,D1 away: D2 = how far in front, D3 = how far to one side, if it fell along D4,D5.
ahead: bsr slant
 move.w d0,d2
 muls d4,d2
 move.w d1,d3
 muls d5,d3
 add.l d3,d2
 asr.l #6,d2
 muls d4,d1
 muls d5,d0
 sub.l d0,d1
 bpl.s ahead1
 neg.l d1
ahead1: asr.l #6,d1
 move.w d1,d3
 tst.w d2
 rts

; ---------------------------------------------------------------- the bell and the arrow
bells: move.w bellt(a6),d0
 beq.s bells9
 subq.w #1,d0
 move.w d0,bellt(a6)
 lsr.w #2,d0
 and.w #1,d0
 cmp.w bellf(a6),d0
 beq.s bells9
 move.w d0,bellf(a6)
 move.w #BELLX-16,d0
 move.w #BELLY-19,d1
 move.w #BELLX+16,d2
 move.w #BELLY+5,d3
 bra redraw
bells9: rts
; The arrow says what to click: the first domino, or the box when your hand's empty.
bounce: move.w ticks(a6),d0
 and.w #7,d0
 bne bounc9
 moveq #0,d4
 tst.w mode(a6)
 beq.s bounc1
 tst.w rung(a6)
 bne.s bounc1
 tst.w carried(a6)
 bne.s bounc3                      ; busy: no arrow
 bsr stock
 tst.w d0
 beq.s bounc1
 moveq #1,d4
bounc1: move.w #STARTX-8,d0
 move.w #STARTY-38,d1
 tst.w d4
 beq.s bounc2
 move.w #CRATEX-8,d0
 move.w #CRATEY-46,d1
bounc2: move.w ticks(a6),d2
 lsr.w #3,d2
 and.w #3,d2
 cmp.w #3,d2
 bne.s bounc25
 moveq #1,d2
bounc25: add.w d2,d1
 movem.w d0-d1,-(sp)
 cmp.w ardx(a6),d0
 beq.s bounc26
 bsr noarrow
bounc26: movem.w (sp)+,d0-d1
 move.w d0,ardx(a6)
 move.w d1,arrowy(a6)
 move.w #1,arrow(a6)
arrowbox: move.w ardx(a6),d0
 move.w arrowy(a6),d1
 subq.w #2,d1
 move.w d0,d2
 add.w #16,d2
 move.w d1,d3
 add.w #24,d3
 bra redraw
bounc3: tst.w arrow(a6)
 bne.s noarrow
bounc9: rts
noarrow: clr.w arrow(a6)
 bra.s arrowbox
; D0 = how many are in the box.
stock: moveq #N-1,d0
 sub.w standing(a6),d0
 addq.w #1,d0
 sub.w falling(a6),d0
 sub.w down(a6),d0
 sub.w carried(a6),d0
 bpl.s stock1
 moveq #0,d0
stock1: rts

; ---------------------------------------------------------------- the title: one run, ready to go
title: clr.w mode(a6)
 move.w #STARTX-8,ardx(a6)
 bsr newfloor
 move.w #C_SLEEP,cst(a6)
 lea a_demo,a4
 move.w #NDEMO-1,d7
 addq.l #6,a4
 subq.w #1,d7
titl1: movem.w (a4)+,d0-d2
 bsr stand
 dbra d7,titl1
 bsr whole
 bsr status
 lea m_title,a0
 bra say
whole: moveq #0,d0
 moveq #HUD,d1
 move.w #320,d2
 move.w #200,d3
 bra redraw
newfloor: lea doms(a6),a2          ; everything back in the box but the first domino
 moveq #N-1,d0
newf1: clr.b D_ST(a2)
 lea D_SIZE(a2),a2
 dbra d0,newf1
 clr.w ordn(a6)
 clr.w placed(a6)
 clr.w standing(a6)
 clr.w falling(a6)
 clr.w down(a6)
 clr.w toll(a6)
 clr.w count(a6)
 clr.w rang(a6)
 clr.w bellt(a6)
 clr.w bellf(a6)
 clr.w drawing(a6)
 lea doms(a6),a2
 move.w #STARTX,D_X(a2)
 move.w #STARTY,D_Y(a2)
 bsr restart
 bsr enlist
 move.w #281,cx(a6)
 move.w #70,cy(a6)
 clr.w cface(a6)
 move.w #11,cspr(a6)
 clr.w cst(a6)
 clr.w cross(a6)
 clr.l cprey(a6)
 bsr catrect
 move.l nrect(a6),orect(a6)
 move.l nrect+4(a6),orect+4(a6)
 rts
restart: clr.b D_DIR(a2)           ; stand the first domino up again
 clr.b D_COL(a2)
 move.b #1,D_ST(a2)
 addq.w #1,standing(a6)
 bra setspr

mtitle: bsr bounce
 bsr dozing
 tst.w press(a6)
 beq.s mtit9
 bsr onfirst
 bne.s mtit9
 bsr noarrow
 move.w #4,mode(a6)
 bra push
mtit9: rts
; Is the hand on the first domino? Z if so.
onfirst: move.w hx(a6),d0
 sub.w #STARTX,d0
 add.w #13,d0
 cmp.w #26,d0
 bhi.s onfi1
 move.w hy(a6),d0
 sub.w #STARTY-20,d0
 cmp.w #30,d0
 bhi.s onfi1
 moveq #0,d0
 rts
onfi1: moveq #1,d0
 rts

; ---------------------------------------------------------------- building
begin: move.w #1,mode(a6)
 move.w ticks(a6),d0               ; no two games alike
 add.w d0,seed(a6)
 bsr newfloor
 bsr whole
 move.w #ROUND,secs(a6)
 move.w #50,sect(a6)
 clr.w timeup(a6)
 clr.w busy(a6)
 clr.w rung(a6)
 move.w #HANDFUL,carried(a6)
 move.w #170,ct(a6)                 ; asleep, for now
 bsr random
 and.w #7,d0
 add.w #66,d0
 move.w d0,zoomat(a6)            ; the first mad half-minute
 bsr status
 lea m_begin,a0
 bra say

mplay: bsr clock
 bsr cat
 bsr tidy
 bsr bounce
 tst.w timeup(a6)
 beq.s mpla1
 tst.w falling(a6)                 ; out of time: off it goes, as soon as the floor's settled
 bne.s mpla0
 tst.w down(a6)
 bne.s mpla0
 bra gopush
mpla0: rts
mpla1: tst.w cool(a6)
 beq.s mpla2
 subq.w #1,cool(a6)
mpla2: bsr refill
 tst.w press(a6)
 bne pressed
 move.w drawing(a6),d0
 beq.s mpla9
 tst.w release(a6)
 bne released
 cmp.w #1,d0
 beq lay
 cmp.w #3,d0
 bne.s mpla9
 move.w hx(a6),d0                  ; pressed the first domino: is it a click or a drag?
 sub.w #STARTX,d0
 move.w hy(a6),d1
 sub.w #STARTY,d1
 bsr slant
 bsr length
 cmp.w #9,d0
 blt.s mpla9
 lea doms(a6),a2
 cmp.b #1,D_ST(a2)
 bne.s mpla9
 move.l a2,anchor(a6)
 clr.w fresh(a6)
 move.w #1,drawing(a6)
mpla9: rts

refill: btst #0,frame+1(a6)
 bne.s refi9
 cmp.w #HANDFUL,carried(a6)
 bge.s refi9
 cmp.w #2,drawing(a6)
 beq.s refi9
 move.w hx(a6),d0
 sub.w #CRATEX-22,d0
 cmp.w #44,d0
 bhi.s refi9
 cmp.w #CRATEY-22,hy(a6)
 blt.s refi9
 bsr stock
 tst.w d0
 beq.s refi9
 clr.w drawing(a6)
 addq.w #1,carried(a6)
 move.w carried(a6),d1
 asl.w #4,d1
 move.w #420,d0
 sub.w d1,d0
 moveq #9,d1
 bsr tick
 bra status
refi9: rts

pressed: move.w hx(a6),d0          ; on the cat?
 sub.w cx(a6),d0
 add.w #17,d0
 cmp.w #34,d0
 bhi.s pres2
 move.w hy(a6),d0
 sub.w cy(a6),d0
 add.w #34,d0
 cmp.w #37,d0
 bhi.s pres2
 cmp.w #C_ZOOM,cst(a6)
 beq.s pres2
 bra grab
pres2: bsr onfirst
 bne.s pres3
 move.w #3,drawing(a6)
 rts
pres3: move.w #1,drawing(a6)
 clr.w fresh(a6)
 sub.l a3,a3
 move.w hx(a6),d0
 move.w hy(a6),d1
 moveq #11,d2
 bsr nearest
 move.l a2,anchor(a6)
 move.l a2,d3
 bne.s pres9                       ; carry on from that one
 bsr allowed
 bne.s pres8
 moveq #30,d2                      ; a new one: face it towards whatever's nearest
 bsr nearest
 moveq #0,d2
 move.l a2,d3
 beq.s pres4
 movem.w d0-d1,-(sp)
 sub.w D_X(a2),d0
 sub.w D_Y(a2),d1
 bsr slant
 bsr facing
 move.w d0,d2
 movem.w (sp)+,d0-d1
pres4: tst.w carried(a6)
 beq empty
 subq.w #1,carried(a6)
 bsr stand
 move.l a2,anchor(a6)
 move.l a2,d3
 beq empty
 move.w #1,fresh(a6)
 bra placedone
pres8: clr.w drawing(a6)
pres9: rts
empty: clr.w drawing(a6)
 lea m_more,a0
 bsr stock
 tst.w d0
 bne.s empt1
 lea m_empty,a0
empt1: bra say
; May a domino stand at D0,D1? Z if so.
allowed: cmp.w #CRATEX+26,d0      ; not in the box
 bgt.s allo2
 cmp.w #CRATEY-18,d1
 bgt allo1
allo2: cmp.w #8,d0
 blt.s allo1
 cmp.w #312,d0
 bgt.s allo1
 cmp.w #56,d1
 blt.s allo1
 cmp.w #196,d1
 bgt.s allo1
 cmp.w #C_HELD,cst(a6)
 beq.s allo0
 move.w d0,d3
 sub.w cx(a6),d3
 add.w #13,d3
 cmp.w #26,d3
 bhi.s allo0
 move.w d1,d3
 sub.w cy(a6),d3
 add.w #7,d3
 cmp.w #11,d3
 bls.s allo1
allo0: moveq #0,d3
 rts
allo1: moveq #1,d3
 rts
; One's just gone up.
placedone: move.w D_X(a2),busyx(a6)
 move.w rung(a6),d0                ; near enough to ring the bell?
 bsr checkbell
 tst.w d0
 bne.s plac1
 tst.w rung(a6)
 beq.s plac1
 lea m_bell,a0
 bsr say
plac1:
 move.w D_Y(a2),busyy(a6)
 move.w #1,busy(a6)
 move.w #3,cool(a6)
 move.w placed(a6),d0
 bsr note
 move.w #9,fx+4(a6)                ; quieter than a fall
 bra status

; Is there a domino standing where it would ring the bell?
checkbell: movem.l d0-d2/a2-a3,-(sp)
 sub.l a3,a3
 move.w #BELLX,d0
 move.w #BELLY-2,d1
 moveq #21,d2
 bsr nearest
 move.l a2,d0
 sne d0
 and.w #1,d0
 move.w d0,rung(a6)
 movem.l (sp)+,d0-d2/a2-a3
 rts

; Dragging: one more every few steps, towards the hand.
lay: tst.w cool(a6)
 bne lay9
 tst.w carried(a6)
 beq empty
 move.l anchor(a6),d0
 beq lay9
 move.l d0,a4
 cmp.b #1,D_ST(a4)
 bne lay8                          ; somebody's knocked it over
 move.w hx(a6),d0
 sub.w D_X(a4),d0
 move.w hy(a6),d1
 sub.w D_Y(a4),d1
 movem.w d0-d1,-(sp)
 bsr slant
 move.w d0,d4
 move.w d1,d5
 bsr length
 move.w d0,d6                      ; how far the hand is
 movem.w (sp)+,d0-d1
 cmp.w #STEP,d6
 blt lay9
 muls #STEP*2,d0
 divs d6,d0
 addq.w #1,d0
 asr.w #1,d0
 add.w D_X(a4),d0
 muls #STEP*2,d1
 divs d6,d1
 addq.w #1,d1
 asr.w #1,d1
 add.w D_Y(a4),d1
 move.l a4,a3
 moveq #5,d2                       ; met another one? carry on from there
 bsr nearest
 move.l a2,d3
 beq.s lay1
 move.l a2,anchor(a6)
 clr.w fresh(a6)
 rts
lay1: bsr allowed
 bne lay9
 movem.w d0-d1,-(sp)
 move.w d4,d0
 move.w d5,d1
 bsr facing
 move.w d0,d2
 tst.w fresh(a6)                   ; turn the last one half way to the new direction
 bne.s lay3
 move.b D_DIR(a4),d0
 ext.w d0
 move.w d2,d3
 sub.w d0,d3
 and.w #15,d3
 cmp.w #8,d3
 blt.s lay2
 sub.w #16,d3
lay2: asr.w #1,d3
 add.w d3,d0
 and.w #15,d0
 bra.s lay4
lay3: move.w d2,d0
 clr.w fresh(a6)
lay4: lea doms(a6),a0
 cmp.l a0,a4                       ; the first domino stays as it is
 beq.s lay5
 cmp.b D_DIR(a4),d0
 beq.s lay5
 move.b d0,D_DIR(a4)
 move.l a4,a2
 bsr change
lay5: movem.w (sp)+,d0-d1
 subq.w #1,carried(a6)
 bsr stand
 move.l a2,d3
 beq empty
 move.l a2,anchor(a6)
 bra placedone
lay8: clr.w drawing(a6)
lay9: rts

released: move.w drawing(a6),d0
 clr.w drawing(a6)
 cmp.w #2,d0
 beq putdown
 cmp.w #3,d0
 bne.s rele9
 lea doms(a6),a2
 cmp.b #1,D_ST(a2)
 bne.s rele9
 bsr checkbell
 tst.w rung(a6)
 bne gopush
 lea m_notyet,a0
 bra say
rele9: rts

clock: subq.w #1,sect(a6)
 bne.s cloc9
 move.w #50,sect(a6)
 tst.w secs(a6)
 beq.s cloc9
 subq.w #1,secs(a6)
 bne.s cloc1
 move.w #1,timeup(a6)
 cmp.w #2,drawing(a6)
 bne.s cloc0
 bsr putdown
cloc0: clr.w drawing(a6)
 lea m_time,a0
 bsr say
cloc1: move.w secs(a6),d0
 cmp.w zoomat(a6),d0
 bne.s cloc2
 cmp.w #C_HELD,cst(a6)
 beq.s cloc2
 bsr zoomies
 sub.w #30,zoomat(a6)              ; and the next
cloc2: bra status
cloc9: rts

; After an accident, the fallen ones go back in the box.
tidy: tst.w down(a6)
 beq.s tidy9
 cmp.w #70,quiet(a6)
 blt.s tidy9
 bne.s tidy1
 move.w toll(a6),num(a6)           ; say what it cost
 lea m_toll,a0
 cmp.w #8,num(a6)
 blt.s tidy0
 tst.w told(a6)
 bne.s tidy0
 move.w #1,told(a6)
 lea m_gap,a0
tidy0: bsr say
tidy1: btst #0,quiet+1(a6)
 bne.s tidy9
 bsr sweep
 tst.w down(a6)
 bne.s tidy9
 clr.w toll(a6)
 bsr checkbell
 bra status
tidy9: rts
sweep: lea doms(a6),a2             ; pick up one
 moveq #N-1,d0
swee1: cmp.b #4,D_ST(a2)
 beq.s swee2
 lea D_SIZE(a2),a2
 dbra d0,swee1
 clr.w down(a6)
 rts
swee2: subq.w #1,down(a6)
 move.w #300,d0
 moveq #7,d1
 bsr tick
 lea doms(a6),a0
 cmp.l a0,a2
 bne box
 move.b #1,D_ST(a2)                ; the first one is always there
 clr.b D_DIR(a2)
 addq.w #1,standing(a6)
 bra change

; ---------------------------------------------------------------- the big push
gopush: move.w #2,mode(a6)
 bsr noarrow
 lea m_go,a0
 bsr say
 cmp.w #C_HELD,cst(a6)
 bne.s gopu1
 bsr putdown
gopu1: move.w #C_SIT,cst(a6)       ; even the cat stops to watch
 move.w #6,cspr(a6)
 bsr showcat
push: clr.w count(a6)
 clr.w rang(a6)
 clr.w wait(a6)
 lea doms(a6),a2
 moveq #0,d0
 bsr knock
 clr.w drawing(a6)
 rts
mpush: move.w count(a6),num(a6)
 btst #0,ticks+1(a6)
 bne.s mpus0
 lea m_count,a0
 bsr say
mpus0: cmp.w #4,mode(a6)
 bne.s mpus1
 bsr dozing
mpus1: tst.w falling(a6)
 beq.s mpus2
 clr.w wait(a6)
 rts
mpus2: addq.w #1,wait(a6)
 cmp.w #70,wait(a6)
 blt.s mpus9
 cmp.w #4,mode(a6)
 beq toclear
 ; how did it go?
 move.w #3,mode(a6)
 clr.w wait(a6)
 move.w count(a6),d0
 move.w d0,num(a6)
 move.w d0,best(a6)
 lea m_stop,a0
 move.w #10,cspr(a6)
 tst.w rang(a6)
 beq.s mpus5
 lea m_short,a0
 cmp.w record(a6),d0
 ble.s mpus5
 move.w d0,record(a6)
 addq.w #1,wins(a6)
 lea m_record,a0
 move.l a0,-(sp)
 lea s_fanfare,a0
 bsr playb
 move.l (sp)+,a0
mpus5: bsr say
 move.w #6,cspr(a6)
 bsr showcat
 bra status
mpus9: rts
toclear: move.w #5,mode(a6)
 clr.w wait(a6)
 lea m_clear,a0
 bra say
mclear: bsr dozing                 ; the title run goes back in the box
 addq.w #1,wait(a6)
 cmp.w #40,wait(a6)
 blt.s mcle9
 bsr sweep
 tst.w down(a6)
 bne.s mcle9
 bra begin
mcle9: rts
mresult: addq.w #1,wait(a6)
 cmp.w #110,wait(a6)
 blt.s mres9
 bne.s mres1
 lea m_again,a0
 bsr say2
mres1: tst.w press(a6)
 bne begin
mres9: rts

; ---------------------------------------------------------------- the cat
dozing: move.w ticks(a6),d0
 and.w #31,d0
 bne.s dozi9
 moveq #11,d0
 btst #5,ticks+1(a6)
 beq.s dozi1
 moveq #12,d0
dozi1: move.w d0,cspr(a6)
 bra showcat
dozi9: rts

cat: move.w cst(a6),d0
 add.w d0,d0
 move.w cats(pc,d0.w),d0
 jmp cats(pc,d0.w)
cats: dc.w csleep-cats,csit-cats,cwalk-cats,cwarn-cats,cpat-cats,cheld-cats,czwarn-cats,cwalk-cats,csmug-cats
csleep: subq.w #1,ct(a6)
 bne dozing
 lea m_awake,a0
 bsr say
 lea s_miaow,a0
 bsr playb
 move.w #60,ct(a6)
; Sit: D0 is the picture.
sits: move.w #C_SIT,cst(a6)
 move.w #6,cspr(a6)
 bra showcat
csit: subq.w #1,ct(a6)
 beq csit2
 move.w ct(a6),d0                  ; blink, then look where it's going next
 cmp.w #35,d0
 bne.s csit1
 bsr choose
 move.w #7,cspr(a6)
 bra showcat
csit1: rts
csit2: move.w cfx(a6),d0
 move.w cfy(a6),d1
 moveq #3,d2
 bra goto

; Where next? The cat wants to see whatever you're doing. Puts the place in CFX,CFY until it sets off.
choose: clr.l cprey(a6)
 tst.w busy(a6)
 beq wander
 bsr random
 and.w #7,d0
 beq wander
 move.w cx(a6),d0
 sub.w busyx(a6),d0
 move.w cy(a6),d1
 sub.w busyy(a6),d1
 movem.w d0-d1,-(sp)
 bsr slant
 bsr length
 move.w d0,d2
 movem.w (sp)+,d0-d1
 cmp.w #44,d2
 ble.s choo5
 muls #30,d0                       ; come and sit close by
 divs d2,d0
 muls #30,d1
 divs d2,d1
 add.w busyx(a6),d0
 add.w busyy(a6),d1
 bra aimat
choo5: move.w cx(a6),d0            ; already close by. What does this one do?
 move.w cy(a6),d1
 moveq #48,d2
 sub.l a3,a3
 bsr nearest
 move.l a2,d3
 beq.s wander
 move.l a2,cprey(a6)
 moveq #21,d2
 move.w D_X(a2),d0
 cmp.w cx(a6),d0
 bge.s choo6
 neg.w d2
choo6: sub.w d2,d0
 move.w D_Y(a2),d1
 addq.w #3,d1
 bra aimat
wander: bsr random
 and.w #255,d0
 add.w #32,d0
 move.w d0,d1
 bsr random
 and.w #127,d0
 cmp.w #100,d0
 blt.s wand1
 sub.w #60,d0
wand1: add.w #88,d0
 exg d0,d1
aimat: cmp.w #28,d0
 bge.s aima1
 moveq #28,d0
aima1: cmp.w #292,d0
 ble.s aima2
 move.w #292,d0
aima2: cmp.w #72,d1
 bge.s aima3
 moveq #72,d1
aima3: cmp.w #194,d1
 ble.s aima4
 move.w #194,d1
aima4: move.w d0,cfx(a6)
 move.w d1,cfy(a6)
facex: cmp.w cx(a6),d0             ; look that way
 beq.s facex2
 slt d0
 and.w #1,d0
 move.w d0,cface(a6)
facex2: rts

; Walk to D0,D1 at D2 pixels a step.
goto: move.w d2,d4
 bsr facex0
 sub.w cx(a6),d0
 sub.w cy(a6),d1
 movem.w d0-d1,-(sp)
 bsr length
 move.w d0,d3
 movem.w (sp)+,d0-d1
 ext.l d3
 divu d4,d3
 addq.w #1,d3
 move.w d3,csteps(a6)
 asl.w #4,d0
 asl.w #4,d1
 ext.l d0
 divs d3,d0
 move.w d0,cvx(a6)
 ext.l d1
 divs d3,d1
 move.w d1,cvy(a6)
 move.w cx(a6),d0
 asl.w #4,d0
 move.w d0,cfx(a6)
 move.w cy(a6),d0
 asl.w #4,d0
 move.w d0,cfy(a6)
 cmp.w #C_ZOOM,cst(a6)
 beq.s goto9
 move.w #C_WALK,cst(a6)
goto9: rts
facex0: move.w d0,-(sp)
 bsr facex
 move.w (sp)+,d0
 rts
cwalk: btst #0,frame+1(a6)
 beq.s goto9
 move.w cvx(a6),d0
 add.w d0,cfx(a6)
 move.w cvy(a6),d0
 add.w d0,cfy(a6)
 move.w cfx(a6),d0
 asr.w #4,d0
 move.w d0,cx(a6)
 move.w cfy(a6),d0
 asr.w #4,d0
 move.w d0,cy(a6)
 move.w csteps(a6),d0
 cmp.w #C_ZOOM,cst(a6)
 beq.s cwal1
 lsr.w #1,d0
 and.w #3,d0
 eor.w #3,d0
 bra.s cwal2
cwal1: and.w #1,d0
 addq.w #4,d0
cwal2: move.w d0,cspr(a6)
 move.w cvx(a6),d0
 move.w cvy(a6),d1
 bsr slant
 bsr facing
 bsr barge
 subq.w #1,csteps(a6)
 bne showcat
 cmp.w #C_ZOOM,cst(a6)
 beq.s cwal5
 move.l cprey(a6),d0               ; got there. Is this about a domino?
 beq.s cwal4
 move.l d0,a2
 cmp.b #1,D_ST(a2)
 bne.s cwal4
 move.w #C_WARN,cst(a6)
 move.w #75,ct(a6)
 move.w #9,cspr(a6)
 move.w D_X(a2),d0
 bsr facex
 bsr showcat
 lea m_dare,a0
 bra say
cwal4: bsr random
 and.w #31,d0
 add.w #45,d0
 move.w d0,ct(a6)
 bra sits
cwal5: subq.w #1,clegs(a6)         ; another lap
 beq.s cwal4
lap: bsr wander
 move.w #30,d0                     ; from one side of the room to the other
 cmp.w #160,cx(a6)
 bgt.s lap1
 move.w #290,d0
lap1: move.w cfy(a6),d1
 moveq #8,d2
 bra goto
; Anything in the cat's way goes over, the way D0 points.
barge: movem.l d0-d3/a2,-(sp)
 move.w d0,d3
 lea doms(a6),a2
 moveq #N-1,d2
barg1: cmp.b #1,D_ST(a2)
 bne.s barg2
 move.w D_X(a2),d0
 sub.w cx(a6),d0
 add.w #12,d0
 cmp.w #24,d0
 bhi.s barg2
 move.w D_Y(a2),d0
 sub.w cy(a6),d0
 addq.w #4,d0
 cmp.w #7,d0
 bhi.s barg2
 move.w d3,d0
 bsr knock
barg2: lea D_SIZE(a2),a2
 dbra d2,barg1
 movem.l (sp)+,d0-d3/a2
 rts

cwarn: move.l cprey(a6),a2
 cmp.b #1,D_ST(a2)
 bne cwal4
 subq.w #1,ct(a6)
 beq.s cwar1
 move.w ct(a6),d0                  ; the paw wavers
 and.w #15,d0
 bne.s cwar9
 moveq #9,d0
 btst #4,ct+1(a6)
 beq.s cwar0
 moveq #7,d0
cwar0: move.w d0,cspr(a6)
 bra showcat
cwar1: move.w #C_PAT,cst(a6)
 move.w #14,ct(a6)
 move.w #10,cspr(a6)
 bsr showcat
 moveq #0,d0
 tst.w cface(a6)
 beq.s cwar2
 moveq #8,d0
cwar2: move.b D_DIR(a2),d1         ; whichever way it's facing, down it goes
 bra knock
cwar9: rts
cpat: subq.w #1,ct(a6)
 bne.s cwar9
 move.w #C_SMUG,cst(a6)
 move.w #110,ct(a6)
 move.w #8,cspr(a6)
 clr.l cprey(a6)
 bsr showcat
 lea m_notme,a0
 bra say
csmug: subq.w #1,ct(a6)
 bne.s cwar9
 bra cwal4

grab: move.w #2,drawing(a6)
 move.w #C_HELD,cst(a6)
 move.w #130,ct(a6)
 clr.l cprey(a6)
 addq.w #1,cross(a6)
 lea s_miaow,a0
 bsr playb
 lea m_grab,a0
 cmp.w #4,cross(a6)
 blt.s grab1
 lea m_grab3,a0
grab1: bsr say
 bsr showcat                       ; lift it off the floor
carry: move.w hx(a6),d0
 cmp.w #28,d0
 bge.s carr1
 moveq #28,d0
carr1: cmp.w #292,d0
 ble.s carr2
 move.w #292,d0
carr2: move.w d0,cx(a6)
 move.w hy(a6),d0
 add.w #46,d0
 cmp.w #78,d0
 bge.s carr3
 moveq #78,d0
carr3: cmp.w #194,d0
 ble.s carr4
 move.w #194,d0
carr4: move.w d0,cy(a6)
 move.w #1,only(a6)
 bsr showcat
 clr.w only(a6)
 rts
cheld: subq.w #1,ct(a6)
 beq.s cheld1
 btst #0,frame+1(a6)
 bne carry
 rts
cheld1:
 lea m_wriggle,a0                  ; that's quite enough of that
 bsr say
putdown: clr.w drawing(a6)
 move.w #C_SIT,cst(a6)
 move.w #6,cspr(a6)
 move.w #260,ct(a6)                ; and it'll sit there and sulk
 bsr showcat
 bsr random                        ; four feet come down wherever they come down
 and.w #15,d0
 bsr barge
 cmp.w #4,cross(a6)
 blt putd8
zoomies: clr.w cross(a6)
 move.w #C_ZWARN,cst(a6)
 move.w #70,ct(a6)
 move.w #4,cspr(a6)
 clr.l cprey(a6)
 lea m_zoom,a0
 bsr say
 lea s_miaow,a0
 bsr playb
 bra showcat
putd8: lea m_sulk,a0
 bra say
putd9: rts
czwarn: subq.w #1,ct(a6)
 beq.s czwa1
 move.w ct(a6),d0                  ; wiggle
 and.w #3,d0
 bne.s putd9
 btst #2,ct+1(a6)
 beq.s czwa0
 addq.w #2,cx(a6)
 bra showcat
czwa0: subq.w #2,cx(a6)
 bra showcat
czwa1: move.w #C_ZOOM,cst(a6)
 move.w #3,clegs(a6)
 bra lap

; ---------------------------------------------------------------- words
; Print A0 on row D1 from column D0, until a zero. # is the number in NUM.
print: movem.l d0-d7/a0-a3,-(sp)
 mulu #1280,d1
 lea SCREEN,a1
 add.l d1,a1
 move.w d0,d7
prin1: moveq #0,d2
 move.b (a0)+,d2
 beq prin9
 cmp.b #'#',d2
 bne.s prin3
 moveq #0,d3
 move.w num(a6),d3
 moveq #0,d4                       ; no leading zeros
 move.w #100,d5
prin2: divu d5,d3
 move.w d3,d2
 swap d3
 and.l #$ffff,d3
 or.w d2,d4
 cmp.w #1,d5
 beq.s prin21
 tst.w d4
 beq.s prin22
prin21: add.w #'0',d2
 bsr char
prin22: ext.l d5
 divu #10,d5
 tst.w d5
 bne.s prin2
 bra prin1
prin3: bsr char
 bra prin1
prin9: movem.l (sp)+,d0-d7/a0-a3
 rts
char: cmp.w #40,d7
 bge.s char9
 move.w d2,-(sp)
 sub.w #32,d2
 asl.w #3,d2
 lea a_font,a2
 add.w d2,a2
 move.w d7,d2
 lsr.w #1,d2
 asl.w #3,d2
 lea 0(a1,d2.w),a3
 move.w d7,d2
 and.w #1,d2
 add.w d2,a3
 moveq #7,d6
 lea 160(a3),a3                    ; a line of space above
 moveq #6,d6
char1: move.b (a2)+,d2
 not.b d2
 move.b #$ff,(a3)
 move.b d2,2(a3)
 move.b d2,4(a3)
 move.b d2,6(a3)
 lea 160(a3),a3
 dbra d6,char1
 move.w (sp)+,d2
 addq.w #1,d7
char9: rts
say: move.l a0,-(sp)               ; a whole line on the second row
 bsr.s wipeline
 move.l (sp)+,a0
 moveq #0,d0
 moveq #1,d1
 bra print
wipeline: lea SCREEN+1280,a1
 moveq #-1,d1
 move.w #319,d0
wipel1: move.l d1,(a1)+
 dbra d0,wipel1
 rts
say2: lea m_again,a0
 moveq #22,d0
 moveq #0,d1
 bra print
status: movem.l d0-d2/a0,-(sp)
 lea m_stand,a0
 moveq #0,d0
 moveq #0,d1
 move.w standing(a6),num(a6)
 bsr print
 lea m_rec,a0
 moveq #13,d0
 move.w record(a6),num(a6)
 bsr print
 cmp.w #1,mode(a6)
 bne.s stat9
 move.w carried(a6),num(a6)
 lea m_hand,a0
 moveq #24,d0
 bsr print
 move.w secs(a6),d2
 ext.l d2
 divu #60,d2
 move.w d2,num(a6)
 lea m_secs,a0
 moveq #33,d0
 bsr print
 swap d2
 move.w d2,num(a6)
 lea m_num,a0
 moveq #35,d0
 cmp.w #10,d2
 bge.s stat1
 lea m_num0,a0
stat1: bsr print
stat9: movem.l (sp)+,d0-d2/a0
 rts

; ---------------------------------------------------------------- sound
ymread: move.b d0,$ffff8800.w
 move.b $ffff8800.w,d1
 rts
; Each voice: period, change, volume*256, fade*256... in words, then a script.
note: ext.l d0                     ; the D0th note of the tune
 and.w #NLINKS-1,d0
 add.w d0,d0
 lea a_tune,a0
 move.w 0(a0,d0.w),fx(a6)
 clr.w fx+2(a6)
 move.w #14,fx+4(a6)
 rts
clack: movem.l d0/a0,-(sp)         ; a domino goes over. Its place in the run is its note
 move.w count(a6),d0
 tst.w mode(a6)
 beq.s clac1
 cmp.w #1,mode(a6)
 bne.s clac1
 move.w #7,fx+24+4(a6)             ; an accident is only a clatter
 move.w #14,fx+24(a6)
 bra.s clac2
clac1: bsr note
clac2: movem.l (sp)+,d0/a0
 rts
tick: move.w d0,fx(a6)
 clr.w fx+2(a6)
 move.w d1,fx+4(a6)
 rts
playb: move.l a0,fx+12+6(a6)
 clr.w fx+12+10(a6)
 rts
sound: lea $ffff8800.w,a1
 move.w fx(a6),d0                  ; voice 1: dominoes
 move.b #0,(a1)
 move.b d0,2(a1)
 lsr.w #8,d0
 move.b #1,(a1)
 move.b d0,2(a1)
 move.b #8,(a1)
 move.b fx+5(a6),2(a1)
 tst.w fx+4(a6)
 beq.s soun1
 btst #0,frame+1(a6)
 beq.s soun1
 subq.w #1,fx+4(a6)
soun1: move.l fx+12+6(a6),d0       ; voice 2: the cat and the bell, from a script
 beq.s soun3
 move.l d0,a0
 tst.w fx+12+10(a6)
 bne.s soun2
 move.b (a0)+,fx+12+11(a6)         ; frames, volume, period
 beq.s soun25
 moveq #0,d1
 move.b (a0)+,d1
 move.w (a0)+,d0
 move.l a0,fx+12+6(a6)
 move.b #2,(a1)
 move.b d0,2(a1)
 lsr.w #8,d0
 move.b #3,(a1)
 move.b d0,2(a1)
 move.b #9,(a1)
 move.b d1,2(a1)
soun2: subq.w #1,fx+12+10(a6)
 bra.s soun3
soun25: clr.l fx+12+6(a6)
 move.b #9,(a1)
 move.b #0,2(a1)
soun3: move.w fx+24+4(a6),d0       ; voice 3: clatter
 move.b #10,(a1)
 move.b d0,2(a1)
 move.b #6,(a1)
 move.b fx+25(a6),2(a1)
 tst.w d0
 beq.s soun4
 subq.w #1,fx+24+4(a6)
soun4: moveq #7,d0
 bsr ymread
 and.b #$c0,d1
 or.b #$1c,d1                      ; tones on 1 and 2, noise on 3
 move.b d1,2(a1)
 rts
s_bell: dc.b 3,15,0,60,3,13,0,60,3,15,0,60,4,12,0,60,4,10,0,60,5,8,0,60,6,6,0,60,8,4,0,60,10,2,0,60,0
 even
s_miaow: dc.b 2,9,0,210,2,11,0,190,2,12,0,172,3,13,0,160,4,13,0,154,4,12,0,160,3,11,0,174,3,10,0,192,3,8,0,214,3,5,0,240,0
 even
s_fanfare: dc.b 6,13,0,239,2,0,0,239,6,13,0,190,2,0,0,190,6,13,0,159,2,0,0,159,14,14,0,119,4,10,0,119,6,13,0,142,20,15,0,119,6,10,0,119,8,5,0,119,0
 even

m_stand: dc.b "STANDING # ",0
m_rec: dc.b "RECORD # ",0
m_secs: dc.b "#:",0
m_hand: dc.b "HAND # ",0
m_more: dc.b "THAT'S A HANDFUL. GET MORE FROM THE BOX.",0
m_bell: dc.b "ALL JOINED UP? THEN PUSH THE RED ONE.",0
m_notyet: dc.b "IT DOESN'T REACH THE BELL YET.",0
m_num: dc.b "# ",0
m_num0: dc.b "0#",0
m_title: dc.b "CLICK THE RED DOMINO.",0
m_clear: dc.b "LOVELY. NOW BUILD YOUR OWN.",0
m_begin: dc.b "HOLD AND DRAG. LEAD A LINE TO THE BELL.",0
m_awake: dc.b "THE CAT'S AWAKE.",0
m_dare: dc.b "DON'T YOU DARE.",0
m_notme: dc.b "IT WASN'T ME.",0
m_grab: dc.b "COME HERE, YOU.",0
m_grab3: dc.b "IT'S HAD ENOUGH OF BEING CARRIED.",0
m_sulk: dc.b "NOW IT'S SULKING.",0
m_wriggle: dc.b "IT'S GOT AWAY.",0
m_zoom: dc.b "OH NO. ZOOMIES!",0
m_toll: dc.b "THAT'S # BACK IN THE BOX.",0
m_gap: dc.b "# GONE. A GAP WOULD HAVE SAVED SOME.",0
m_empty: dc.b "THAT'S ALL OF THEM. PUSH THE RED ONE!",0
m_time: dc.b "OUT OF TIME. HERE GOES!",0
m_go: dc.b "NOBODY BREATHE.",0
m_count: dc.b "#",0
m_stop: dc.b "IT STOPPED AFTER #. NO BELL, NO RECORD.",0
m_short: dc.b "DING! #. THE RECORD'S SAFE.",0
m_record: dc.b "DING! # IN ONE GO. A NEW RECORD!",0
m_again: dc.b " CLICK TO GO AGAIN",0
 even
art: incbin "art/art.bin"
the_end:
