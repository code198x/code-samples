; Wet Cement: keep it perfect until it sets. For the Atari ST, colour monitor, 512 KB.
; Loaded at $20000 by disk-start.asm, or by rom-start.asm on a machine with no TOS. It uses nothing from TOS.
 org $20000                         ; where it always runs
BACK equ $50000                    ; the square and the cement, with nobody in it
WORK equ $58000                    ; the same with everybody in it
SCREEN equ $60000
V equ $68000                       ; variables, always in a6
MARK equ $69000                    ; every mark in the cement: 112 rows of 14 dark words, then 14 light
STACK equ $70000
TOP equ $70000                     ; where the hand is added
HUD equ 16
X0 equ 48                          ; the cement
Y0 equ 68
W equ 224
H equ 112
CELLS equ 196                      ; patches, 14 by 14, each 16 pixels by 8
NEED equ 90                        ; per cent
OPENS equ 100                      ; seconds
REWET equ 32                       ; how long a patch takes to set after you've smoothed it
NA equ 14
 include "art/art.inc"
; one person, animal or ball. Places are in sixteenths of a pixel.
 rsreset
A_KIND rs.w 1
A_ST rs.w 1
A_T rs.w 1
A_PX rs.w 1                        ; feet
A_PY rs.w 1
A_X rs.w 1                         ; the same in pixels
A_Y rs.w 1
A_TX rs.w 1                        ; where it's going
A_TY rs.w 1
A_FACE rs.w 1                      ; 0 right, 1 left
A_FR rs.w 1                        ; which picture
A_OFR rs.w 1
A_STEP rs.w 1                      ; how far since the last footprint
A_FOOT rs.w 1
A_N rs.w 1
A_Z rs.w 1                         ; off the ground
A_WAS rs.w 4
A_NOW rs.w 4
A_PIC rs.l 1
A_SPARE rs.w 1
A_LOOK rs.w 1                      ; which of four people with maps
A_SIZE equ 56
K_NONE equ 0
K_READ equ 1
K_KID equ 2
K_BALL equ 3
K_DOG equ 4
K_PIG equ 5
K_MAYOR equ 6
; variables
 rsreset
ticks rs.w 1                       ; counts fields
frame rs.w 1                       ; counts trips round the main loop
late rs.w 1
mode rs.w 1                        ; 0 title, 1 waiting for it to set, 2 the opening, 3 result
held rs.w 1                        ; mouse button
press rs.w 1
release rs.w 1
hx rs.w 1
hy rs.w 1
rawb rs.w 1
rawx rs.w 1
rawy rs.w 1
ikn rs.w 1
doing rs.w 1                       ; 0 nothing, 1 rubbing, 2 holding the ball
handf rs.w 1                       ; which hand
ohandf rs.w 1
shoot rs.w 1                       ; how long the shooing hand stays
spoilt rs.w 1                      ; patches with marks in
nset rs.w 1                        ; patches that have set
perfect rs.w 1                     ; per cent
secs rs.w 1                        ; until the opening
sect rs.w 1
gone rs.w 1                        ; seconds since the start
sched rs.l 1
dryi rs.w 1
rubt rs.w 1                        ; how long you've been rubbing, for the dog
rubline rs.w 1
toldset rs.w 1
toldshoo rs.w 1
toldrub rs.w 1
told rs.w 8                        ; who's been introduced
msgt rs.w 1
wait rs.w 1
seed rs.w 1
best rs.w 1
rounds rs.w 1
stuck rs.w 1
num rs.w 1
ohand rs.w 4
nhand rs.w 4
crx0 rs.w 1
cry0 rs.w 1
crx1 rs.w 1
cry1 rs.w 1
brows rs.w 1
stride rs.l 1
onto rs.l 1
only rs.w 1
people rs.w 1
stx rs.w 1
sty rs.w 1
smooths rs.w 1                     ; for testing: patches rubbed clean
fx rs.b 36
ordn rs.w 1
order rs.l 16
acts rs.w 392                      ; NA records of A_SIZE bytes
wet rs.b 196                       ; seconds until each patch sets
spoil rs.b 196                     ; has it got a mark in it?
VSIZE rs.w 0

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
 move.w #206,hx(a6)
 move.w #160,hy(a6)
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
 move.w mode(a6),d0
 add.w d0,d0
 move.w modes(pc,d0.w),d0
 jsr modes(pc,d0.w)
 bsr everybody
 bsr handpic
 bsr showhand
 bsr sound
 bra main
modes: dc.w mtitle-modes,mplay-modes,mopen-modes,mresult-modes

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
 asl.w crx0(a6)                    ; everybody, furthest first. The edges in pixels for now
 asl.w crx0(a6)
 asl.w crx0(a6)
 asl.w crx0(a6)
 asl.w crx1(a6)
 asl.w crx1(a6)
 asl.w crx1(a6)
 asl.w crx1(a6)
 movem.w crx0(a6),d4-d7
 asr.w crx0(a6)
 asr.w crx0(a6)
 asr.w crx0(a6)
 asr.w crx0(a6)
 asr.w crx1(a6)
 asr.w crx1(a6)
 asr.w crx1(a6)
 asr.w crx1(a6)
 lea order(a6),a4
 move.w ordn(a6),d3
 bra.s redr19
redr10: move.l (a4)+,a2
 movem.w A_WAS(a2),d0-d1
 cmp.w d6,d0
 bge.s redr19
 cmp.w d7,d1
 bge.s redr19
 cmp.w A_WAS+4(a2),d4
 bge.s redr19
 cmp.w A_WAS+6(a2),d5
 bge.s redr19
 move.l A_PIC(a2),a0
 move.w d3,-(sp)
 move.w A_WAS+4(a2),d2
 sub.w d0,d2
 asr.w #4,d2
 move.w A_WAS+6(a2),d3
 sub.w d1,d3
 bsr blit
 move.w (sp)+,d3
redr19: dbra d3,redr10
redr30: lea nhand(a6),a0           ; does the hand come into it?
 bsr touches
 bne.s redr31
 lea WORK,a0                       ; no: straight to the screen
 lea SCREEN,a1
 bsr copyrect
 bra redr99
redr31: lea WORK,a0
 lea TOP,a1
 bsr copyrect
 move.l #TOP,onto(a6)
 lea a_hand,a0
 move.w handf(a6),d0
 mulu #640,d0
 add.l d0,a0
 movem.w nhand(a6),d0-d1
 moveq #2,d2
 moveq #32,d3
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
 sub.w #11,d0
 move.w d0,(a1)
 add.w #32,d0
 move.w d0,4(a1)
 move.w hy(a6),d0
 sub.w #17,d0
 move.w d0,2(a1)
 add.w #32,d0
 move.w d0,6(a1)
 rts
keephand: move.l nhand(a6),ohand(a6)
 move.l nhand+4(a6),ohand+4(a6)
 rts
showhand: bsr handrect
 lea ohand(a6),a0
 move.w handf(a6),d0
 cmp.w ohandf(a6),d0
 bne.s showh1
 move.l (a0),d0
 cmp.l (a1),d0
 beq.s showh9
showh1: move.w d0,ohandf(a6)
 move.w #1,only(a6)
 bsr moved
 clr.w only(a6)
showh9: rts
random: move.w seed(a6),d0         ; D0 = 0 to 65535
 mulu #25173,d0
 add.w #13849,d0
 move.w d0,seed(a6)
 rol.w #7,d0
 rts

; ---------------------------------------------------------------- the cement
; Draw patch D0 across, D1 down, into BACK: its colour shows how dry it is.
patch: movem.l d0-d7/a0-a4,-(sp)
 move.w d1,d2
 mulu #14,d2
 add.w d0,d2
 lea wet(a6),a0
 moveq #0,d3
 move.b 0(a0,d2.w),d3
 bsr stage
 asl.w #5,d4
 lea a_stage,a2
 add.w d4,a2
 move.w d1,d2
 mulu #448,d2                      ; its marks: 8 rows of 56 bytes
 move.l #MARK,a0
 add.l d2,a0
 add.w d0,d0
 add.w d0,a0
 move.l #BACK+Y0*160+X0/2,a1
 mulu #1280,d1
 add.l d1,a1
 asl.w #2,d0
 add.w d0,a1
 moveq #3,d7
patc1: move.l a2,a3                ; an even row, then an odd one
 bsr.s patrow
 lea 8(a2),a3
 bsr.s patrow
 dbra d7,patc1
 movem.l (sp)+,d0-d7/a0-a4
 rts
patrow: move.w (a0),d3
 move.w 28(a0),d4
 move.w d3,d5
 or.w d4,d5
 not.w d5
 lea 16(a2),a4
 rept 4
 move.w (a3)+,d0
 and.w d5,d0
 move.w (a4),d1
 and.w d3,d1
 or.w d1,d0
 move.w 8(a4),d1
 and.w d4,d1
 or.w d1,d0
 addq.l #2,a4
 move.w d0,(a1)+
 endr
 lea 56(a0),a0
 lea 152(a1),a1
 rts
; D3 seconds left: D4 = 0 (wet) to 4 (set)
stage: moveq #4,d4
 tst.w d3
 beq.s stag9
 moveq #3,d4
 cmp.w #10,d3
 blt.s stag9
 moveq #2,d4
 cmp.w #19,d3
 blt.s stag9
 moveq #1,d4
 cmp.w #28,d3
 blt.s stag9
 moveq #0,d4
stag9: rts
; Draw patches D0,D1 to D2,D3 (included) and put them on the screen.
patches: movem.l d0-d7,-(sp)
 tst.w d0
 bpl.s pats1
 moveq #0,d0
pats1: tst.w d1
 bpl.s pats2
 moveq #0,d1
pats2: cmp.w #13,d2
 ble.s pats3
 moveq #13,d2
pats3: cmp.w #13,d3
 ble.s pats4
 moveq #13,d3
pats4: cmp.w d0,d2
 blt.s pats9
 cmp.w d1,d3
 blt.s pats9
 move.w d0,d6
 move.w d1,d7
pats5: move.w d6,d0
pats6: bsr patch
 addq.w #1,d0
 cmp.w d2,d0
 ble.s pats6
 addq.w #1,d1
 cmp.w d3,d1
 ble.s pats5
 move.w d6,d0
 move.w d7,d1
 addq.w #1,d2
 addq.w #1,d3
 asl.w #4,d0
 asl.w #4,d2
 asl.w #3,d1
 asl.w #3,d3
 add.w #X0,d0
 add.w #X0,d2
 add.w #Y0,d1
 add.w #Y0,d3
 bsr redraw
pats9: movem.l (sp)+,d0-d7
 rts

; Press a shape into the cement: D0,D1 its middle on the screen, D2 which. Patches that have set don't take it.
stamp: movem.l d0-d7/a0-a4,-(sp)
 sub.w #X0+5,d0
 sub.w #Y0+3,d1
 cmp.w #-15,d0
 blt stam99
 cmp.w #W,d0
 bge stam99
 cmp.w #-7,d1
 blt stam99
 cmp.w #H,d1
 bge stam99
 move.w d0,stx(a6)
 move.w d1,sty(a6)
 lea a_marks,a0
 asl.w #5,d2
 add.w d2,a0
 moveq #7,d7
stam1: move.w sty(a6),d1
 bmi.s stam8
 cmp.w #H,d1
 bge.s stam8
 move.w stx(a6),d0
 move.w d0,d6
 and.w #15,d6
 asr.w #4,d0
 move.w (a0),d2
 move.w 16(a0),d3
 lsr.w d6,d2
 lsr.w d6,d3
 bsr.s dent
 addq.w #1,d0
 neg.w d6
 add.w #16,d6
 move.w (a0),d2
 move.w 16(a0),d3
 lsl.w d6,d2                       ; a shift of 16 leaves nothing, which is right
 lsl.w d6,d3
 bsr.s dent
stam8: addq.l #2,a0
 addq.w #1,sty(a6)
 dbra d7,stam1
 move.w stx(a6),d0
 asr.w #4,d0
 move.w d0,d2
 addq.w #1,d2
 move.w sty(a6),d3
 subq.w #1,d3
 move.w d3,d1
 subq.w #7,d1
 asr.w #3,d1
 asr.w #3,d3
 bsr patches
stam99: movem.l (sp)+,d0-d7/a0-a4
 rts
; Column D0, row of pixels D1: add the dark bits D2 and the light bits D3.
dent: cmp.w #13,d0
 bhi.s dent9
 move.w d2,d4
 or.w d3,d4
 beq.s dent9
 move.w d1,d5
 lsr.w #3,d5
 mulu #14,d5
 add.w d0,d5
 lea wet(a6),a1
 add.w d5,a1
 tst.b (a1)
 beq.s dent9
 tst.w d2                          ; only an edge, in a patch with no mark: leave it out
 bne.s dent05
 tst.b 196(a1)
 beq.s dent9
 bra.s dent1
dent05: tst.b 196(a1)
 bne.s dent1
 move.b #1,196(a1)
 addq.w #1,spoilt(a6)
dent1: not.w d4
 move.w d1,d5
 mulu #56,d5
 move.l #MARK,a2
 add.l d5,a2
 add.w d0,a2
 add.w d0,a2
 move.w (a2),d5
 and.w d4,d5
 or.w d2,d5
 move.w d5,(a2)
 move.w 28(a2),d5
 and.w d4,d5
 or.w d3,d5
 move.w d5,28(a2)
dent9: rts

; The trowel: it covers two patches each way. Each frame takes one line out of their marks.
rub: btst #0,frame+1(a6)
 bne rub9
 move.w hx(a6),d0
 sub.w #X0+8,d0
 asr.w #4,d0
 move.w hy(a6),d1
 sub.w #Y0+4,d1
 asr.w #3,d1
 addq.w #1,rubline(a6)
 moveq #0,d7                       ; has anything changed?
 bsr.s rub1
 addq.w #1,d0
 bsr.s rub1
 addq.w #1,d1
 bsr.s rub1
 subq.w #1,d0
 bsr.s rub1
 subq.w #1,d1
 tst.w d7
 beq.s rub9
 move.w d0,d2
 move.w d1,d3
 addq.w #1,d2
 addq.w #1,d3
 bra patches
rub9: rts
rub1: cmp.w #13,d0
 bhi rub19
 cmp.w #13,d1
 bhi rub19
 move.w d1,d2
 mulu #14,d2
 add.w d0,d2
 lea wet(a6),a1
 add.w d2,a1
 moveq #0,d3
 move.b (a1),d3
 bne.s rub2
 tst.b 196(a1)                     ; set, with a mark in it
 beq rub19
 tst.w toldset(a6)
 bne rub19
 move.w #1,toldset(a6)
 lea m_set,a0
 bra say
rub2: cmp.w #REWET,d3
 bge.s rub3
 bsr stage
 tst.w d4
 beq.s rub25
 moveq #1,d7
 cmp.w #1,mode(a6)
 bne.s rub25
 tst.w toldrub(a6)
 bne.s rub25
 move.w #1,toldrub(a6)
 lea m_rewet,a0
 movem.l d0-d1/a1,-(sp)
 bsr say
 movem.l (sp)+,d0-d1/a1
rub25: move.b #REWET,(a1)
rub3: tst.b 196(a1)
 beq.s rub19
 moveq #1,d7
 move.w d1,d2
 mulu #448,d2
 move.l #MARK,a2
 add.l d2,a2
 add.w d0,a2
 add.w d0,a2
 move.w rubline(a6),d2
 and.w #3,d2
 mulu #112,d2
 clr.w 0(a2,d2.w)
 clr.w 28(a2,d2.w)
 clr.w 56(a2,d2.w)
 clr.w 84(a2,d2.w)
 moveq #7,d2
 moveq #0,d3
rub4: or.w (a2),d3
 lea 56(a2),a2
 dbra d2,rub4
 tst.w d3
 bne.s rub19
 clr.b 196(a1)
 subq.w #1,spoilt(a6)
 addq.w #1,smooths(a6)
 moveq #7,d2                       ; and the last of the light edges
rub5: lea -56(a2),a2
 clr.w 28(a2)
 dbra d2,rub5
rub19: rts

; A second passes for every patch, four patches at a time.
dry: moveq #3,d7
dry1: move.w dryi(a6),d6
 addq.w #1,dryi(a6)
 cmp.w #CELLS,dryi(a6)
 blt.s dry2
 clr.w dryi(a6)
dry2: lea wet(a6),a1
 add.w d6,a1
 moveq #0,d3
 move.b (a1),d3
 beq.s dry9
 bsr stage
 move.w d4,d5
 subq.w #1,d3
 move.b d3,(a1)
 bne.s dry3
 addq.w #1,nset(a6)
 cmp.w #6,nset(a6)
 bne.s dry3
 tst.w rounds(a6)
 bne.s dry3
 lea m_pale,a0
 bsr say
dry3: bsr stage
 cmp.w d4,d5
 beq.s dry9
 ext.l d6
 divu #14,d6
 move.w d6,d1
 swap d6
 move.w d6,d0
 move.w d0,d2
 move.w d1,d3
 bsr patches
dry9: dbra d7,dry1
 rts

; Pour a new lot.
pour: move.l #MARK,a0
 move.w #1567,d0
pour1: clr.l (a0)+
 dbra d0,pour1
 lea wet(a6),a0
 lea a_first,a1
 move.w #CELLS-1,d0
pour2: move.b (a1)+,(a0)
 clr.b 196(a0)
 addq.l #1,a0
 dbra d0,pour2
 clr.w spoilt(a6)
 clr.w nset(a6)
 clr.w doing(a6)
 lea acts(a6),a5
 moveq #NA-1,d7
pour3: clr.w A_KIND(a5)
 lea A_SIZE(a5),a5
 dbra d7,pour3
 clr.w ordn(a6)
 moveq #0,d0
 moveq #0,d1
 moveq #13,d2
 moveq #13,d3
 bsr patches
 moveq #0,d0                       ; and nobody about
 moveq #HUD,d1
 move.w #320,d2
 move.w #200,d3
 bra redraw

; ---------------------------------------------------------------- everybody
; Half of them move on each frame.
everybody: bsr sort
 lea acts(a6),a5
 moveq #0,d7
ever1: tst.w A_KIND(a5)
 beq.s ever9
 move.w d7,d0
 add.w frame(a6),d0
 btst #0,d0
 bne.s ever9
 move.w d7,-(sp)
 move.w A_KIND(a5),d0
 add.w d0,d0
 move.w kinds(pc,d0.w),d0
 jsr kinds(pc,d0.w)
 tst.w A_KIND(a5)
 beq.s ever8
 bsr show
ever8: move.w (sp)+,d7
ever9: lea A_SIZE(a5),a5
 addq.w #1,d7
 cmp.w #NA,d7
 blt.s ever1
 rts
kinds: dc.w 0,reader-kinds,kid-kinds,ball-kinds,dog-kinds,pigeon-kinds,mayor-kinds
sort: movem.l d0-d7/a0-a5,-(sp)
 lea acts(a6),a5
 lea order(a6),a0
 moveq #0,d6
 moveq #NA-1,d7
sort1: tst.w A_KIND(a5)
 beq.s sort5
 move.w d6,d5
 asl.w #2,d5
 lea 0(a0,d5.w),a1
 move.w d6,d4
 move.w A_Y(a5),d0
 bra.s sort3
sort2: move.l -(a1),a2
 cmp.w A_Y(a2),d0
 bge.s sort4
 move.l a2,4(a1)
sort3: dbra d4,sort2
 subq.l #4,a1
sort4: move.l a5,4(a1)
 addq.w #1,d6
sort5: lea A_SIZE(a5),a5
 dbra d7,sort1
 move.w d6,ordn(a6)
 movem.l (sp)+,d0-d7/a0-a5
 rts
; What each kind looks like: pictures, bytes in one, how many before the mirrored ones, width, height, where the feet are
looks: dc.l 0,0,0,0
 dc.l a_read
 dc.w 960,9,32,48,16,45
 dc.l a_kid
 dc.w 640,8,32,32,16,29
 dc.l a_ball
 dc.w 160,3,16,16,8,14
 dc.l a_dog
 dc.w 640,5,32,32,16,29
 dc.l a_pig
 dc.w 160,5,16,16,8,14
 dc.l a_mayor
 dc.w 960,6,32,48,16,45
; Work out A5's picture and box.
box: move.w A_KIND(a5),d0
 asl.w #4,d0
 lea looks(pc),a0
 add.w d0,a0
 move.l (a0)+,a1
 move.w A_FR(a5),d0
 tst.w A_FACE(a5)
 beq.s box1
 add.w 2(a0),d0
box1: mulu (a0),d0
 add.l d0,a1
 move.w A_LOOK(a5),d0
 mulu #17280,d0
 add.l d0,a1
 move.l a1,A_PIC(a5)
 move.w A_PX(a5),d0
 asr.w #4,d0
 move.w d0,A_X(a5)
 sub.w 8(a0),d0
 move.w d0,A_NOW(a5)
 add.w 4(a0),d0
 move.w d0,A_NOW+4(a5)
 move.w A_PY(a5),d0
 asr.w #4,d0
 move.w d0,A_Y(a5)
 sub.w A_Z(a5),d0
 sub.w 10(a0),d0
 move.w d0,A_NOW+2(a5)
 add.w 6(a0),d0
 move.w d0,A_NOW+6(a5)
 rts
show: bsr.s box
 lea A_WAS(a5),a0
 lea A_NOW(a5),a1
 move.w A_FR(a5),d0
 asl.w #1,d0
 or.w A_FACE(a5),d0
 cmp.w A_OFR(a5),d0
 bne.s show1
 move.l (a0),d1
 cmp.l (a1),d1
 bne.s show1
 rts
show1: move.w d0,A_OFR(a5)
 bra moved
vanish: clr.w A_KIND(a5)
 bsr sort
 movem.w A_WAS(a5),d0-d3
 bra redraw
; Find room for somebody new: D0 kind, D1,D2 where, D3,D4 where to. A5, or Z if there's none.
arrive: lea acts(a6),a5
 moveq #NA-1,d5
arri1: tst.w A_KIND(a5)
 beq.s arri2
 lea A_SIZE(a5),a5
 dbra d5,arri1
 moveq #0,d5
 rts
arri2: move.l a5,a0
 moveq #A_SIZE/2-1,d5
arri3: clr.w (a0)+
 dbra d5,arri3
 move.w d0,A_KIND(a5)
 asl.w #4,d1
 asl.w #4,d2
 move.w d1,A_PX(a5)
 move.w d2,A_PY(a5)
 movem.w d3-d4,A_TX(a5)
 move.w #-1,A_OFR(a5)
 bsr facing
 bsr box
 move.l A_NOW(a5),A_WAS(a5)
 move.l A_NOW+4(a5),A_WAS+4(a5)
 bsr sort
 moveq #1,d5
 rts
facing: move.w A_PX(a5),d5
 asr.w #4,d5
 sub.w A_TX(a5),d5
 beq.s faci9
 smi d5
 not.b d5
 and.w #1,d5
 move.w d5,A_FACE(a5)
faci9: rts
; Go towards A_TX,A_TY at D2 sixteenths a turn. D0 is 0 on arriving.
goto: movem.w A_TX(a5),d0-d1
 asl.w #4,d0
 asl.w #4,d1
 sub.w A_PX(a5),d0
 sub.w A_PY(a5),d1
 move.w d0,d3
 bpl.s goto1
 neg.w d3
goto1: move.w d1,d4
 bpl.s goto2
 neg.w d4
goto2: cmp.w d4,d3                 ; distance, near enough: the longer side and half the shorter
 bge.s goto3
 exg d3,d4
goto3: asr.w #1,d4
 add.w d4,d3
 cmp.w d2,d3
 bgt.s goto4
 movem.w A_TX(a5),d0-d1
 asl.w #4,d0
 asl.w #4,d1
 movem.w d0-d1,A_PX(a5)
 moveq #0,d0
 rts
goto4: muls d2,d0
 divs d3,d0
 muls d2,d1
 divs d3,d1
 add.w d0,A_PX(a5)
 add.w d1,A_PY(a5)
 add.w d2,A_STEP(a5)
 moveq #1,d0
 rts
; Footprints: shape D2 every D3 sixteenths, D4 pixels either side.
tread: cmp.w A_STEP(a5),d3
 bgt.s trea9
 clr.w A_STEP(a5)
 move.w A_PX(a5),d0
 asr.w #4,d0
 move.w A_PY(a5),d1
 asr.w #4,d1
 not.w A_FOOT(a5)
 beq.s trea1
 neg.w d4
trea1: add.w d4,d1
 bsr stamp
 bsr onwet
 beq.s trea9
 tst.w fx+4(a6)
 bne.s trea9
 move.w #1500,fx(a6)               ; squelch
 move.w #12,fx+4(a6)
 move.w #20,fx+24(a6)
 move.w #9,fx+28(a6)
trea9: rts
; Are A5's feet on cement that hasn't set? NZ if so.
onwet: move.w A_PX(a5),d0
 asr.w #4,d0
 move.w A_PY(a5),d1
 asr.w #4,d1
wetat: sub.w #X0,d0
 bmi.s onwe0
 cmp.w #W,d0
 bge.s onwe0
 sub.w #Y0,d1
 bmi.s onwe0
 cmp.w #H,d1
 bge.s onwe0
 lsr.w #4,d0
 lsr.w #3,d1
 mulu #14,d1
 add.w d0,d1
 lea wet(a6),a0
 tst.b 0(a0,d1.w)
 rts
onwe0: moveq #0,d0
 rts
; Which of four walking pictures, changing every D0 turns
walk4: move.w A_N(a5),d1
 addq.w #1,A_N(a5)
 ext.l d1
 divu d0,d1
 and.w #3,d1
 move.w d1,A_FR(a5)
 rts

; Somebody with a map. 0 not looking, 1 oh!, 2 going back, 3 come for the opening
reader: move.w A_ST(a5),d0
 beq.s read0
 subq.w #1,d0
 beq.s read1
 moveq #30,d2
 cmp.w #1,d0
 beq.s readb
 moveq #26,d2
readb: bsr goto
 beq vanish
 moveq #4,d0
 bsr walk4
 addq.w #4,A_FR(a5)
 bra.s readt
read0: moveq #17,d2
 bsr goto
 beq vanish
 moveq #6,d0
 bsr walk4
readt: moveq #0,d2
 move.w #150,d3
 moveq #3,d4
 bra tread
read1: move.w #8,A_FR(a5)
 subq.w #1,A_T(a5)
 bne.s read19
 move.w #2,A_ST(a5)
 bra facing
read19: rts

; A child who wants the ball back. 0 running to it, 1 going home with it
kid: tst.w A_ST(a5)
 bne.s kid5
 bsr findball
 bne.s kid1
 move.w #1,A_ST(a5)                ; it's gone!
 bra.s kid4
kid1: move.w A_X(a1),A_TX(a5)
 move.w A_Y(a1),A_TY(a5)
 bsr facing
 moveq #36,d2
 bsr goto
 bne.s kid3
 move.w A_ST(a1),d0
 cmp.w #1,d0
 bne.s kid3
 move.l a5,-(sp)                   ; got it
 move.l a1,a5
 bsr vanish
 move.l (sp)+,a5
 move.w #1,A_ST(a5)
 move.w #4,A_T(a5)
 lea s_yay,a0
 bsr playb
kid4: moveq #-20,d0
 cmp.w #160*16,A_PX(a5)
 blt.s kid41
 move.w #340,d0
kid41: move.w d0,A_TX(a5)
 bra facing
kid3: moveq #3,d0
 bsr walk4
 bra.s kidt
kid5: moveq #30,d2
 bsr goto
 beq vanish
 moveq #3,d0
 bsr walk4
 move.w A_T(a5),d0
 add.w d0,A_FR(a5)
kidt: moveq #1,d2
 moveq #112,d3
 moveq #2,d4
 bra tread
findball: lea acts(a6),a1          ; A1, and NZ if there is one
 moveq #NA-1,d0
find1: cmp.w #K_BALL,A_KIND(a1)
 beq.s find2
 lea A_SIZE(a1),a1
 dbra d0,find1
 moveq #0,d0
 rts
find2: moveq #1,d0
 rts

; The ball: 0 bouncing in, 1 lying there, 2 in your hand
ball: move.w A_ST(a5),d0
 beq.s ball0
 subq.w #1,d0
 beq.s ball9
 move.w hx(a6),d0
 asl.w #4,d0
 move.w d0,A_PX(a5)
 move.w hy(a6),d0
 add.w #18,d0
 asl.w #4,d0
 move.w d0,A_PY(a5)
 clr.w A_Z(a5)
ball9: rts
ball0: moveq #40,d2
 bsr goto
 move.w d0,-(sp)
 move.w A_N(a5),d1
 addq.w #1,d1
 cmp.w #16,d1
 blt.s ball1
 moveq #0,d1
ball1: move.w d1,A_N(a5)
 move.w d1,d0
 lsr.w #2,d0
 cmp.w #3,d0
 blt.s ball15
 moveq #1,d0
ball15: move.w d0,A_FR(a5)
 lea hop(pc),a0
 moveq #0,d0
 move.b 0(a0,d1.w),d0
 move.w d0,A_Z(a5)
 bne.s ball2
 bsr dentball
ball2: tst.w (sp)+
 bne.s ball9
 clr.w A_Z(a5)
 move.w #1,A_ST(a5)
dentball: move.w A_PX(a5),d0
 asr.w #4,d0
 move.w A_PY(a5),d1
 asr.w #4,d1
 moveq #4,d2
 bsr stamp
 move.w #700,fx(a6)
 move.w #12,fx+4(a6)
 rts
hop: dc.b 0,5,9,12,14,16,17,18,18,17,16,14,12,9,5,2

; The dog. 0 arriving, 1 sitting watching, 2 about to, 3 playing, 4 going home
dog: move.w A_ST(a5),d0
 add.w d0,d0
 move.w dogs(pc,d0.w),d0
 jmp dogs(pc,d0.w)
dogs: dc.w dog0-dogs,dog1-dogs,dog2-dogs,dog3-dogs,dog4-dogs
dogrun: move.w A_N(a5),d0
 addq.w #1,A_N(a5)
 lsr.w #2,d0
 and.w #1,d0
 move.w d0,A_FR(a5)
 moveq #3,d2
 moveq #96,d3
 moveq #2,d4
 bra tread
dog0: moveq #40,d2
 bsr goto
 bne.s dogrun
dogsit: move.w #1,A_ST(a5)
 clr.w rubt(a6)
 move.w #500,A_T(a5)
 rts
dog1: move.w ticks(a6),d0
 lsr.w #3,d0
 and.w #1,d0
 addq.w #2,d0
 move.w d0,A_FR(a5)
 move.w hx(a6),A_TX(a5)
 bsr facing
 subq.w #1,A_T(a5)
 beq doghome
  cmp.w #45,rubt(a6)               ; rubbing looks like a wonderful game
 blt.s dog19
 move.w #2,A_ST(a5)
 move.w #28,A_T(a5)
 lea s_bark,a0
 bsr playb
 lea m_bow,a0
 bra say
dog19: rts
dog2: move.w #4,A_FR(a5)
 subq.w #1,A_T(a5)
 bne.s dog19
dogplay: move.w #3,A_ST(a5)
 move.w #150,A_T(a5)
 rts
dog3: move.w hx(a6),A_TX(a5)
 move.w hy(a6),d0
 addq.w #6,d0
 move.w d0,A_TY(a5)
 subq.w #1,A_T(a5)
 beq dogsit
 move.w A_X(a5),d0                 ; taken to the edge of the square, it remembers something
 cmp.w #22,d0
 blt.s doghome
 cmp.w #298,d0
 bgt.s doghome
 bsr facing
 moveq #52,d2
 bsr goto
 bne dogrun
 move.w A_N(a5),d0
 addq.w #1,A_N(a5)
 lsr.w #3,d0
 and.w #1,d0
 addq.w #2,d0
 move.w d0,A_FR(a5)
 rts
doghome: move.w #4,A_ST(a5)
 moveq #-20,d0
 cmp.w #160,A_X(a5)
 blt.s dogh1
 move.w #340,d0
dogh1: move.w d0,A_TX(a5)
 move.w A_Y(a5),A_TY(a5)
 bsr facing
 lea m_gooddog,a0
 bra say
dog4: moveq #52,d2
 bsr goto
 beq vanish
 bra dogrun

; A pigeon. 0 flying to a spot, 1 walking about on it, 2 flying off, 3 away
pigeon: move.w A_ST(a5),d0
 beq.s pig0
 subq.w #1,d0
 beq.s pig1
 subq.w #1,d0
 beq pig2
 subq.w #1,A_T(a5)
 bne.s pig99
 clr.w A_ST(a5)
 clr.w A_SPARE(a5)
 bra spot
pig99: rts
flap: move.w A_N(a5),d0
 addq.w #1,A_N(a5)
 lsr.w #1,d0
 and.w #1,d0
 addq.w #3,d0
 move.w d0,A_FR(a5)
 rts
pig0: bsr.s flap
 moveq #72,d2
 bsr goto
 bne.s pig99
 move.w #1,A_ST(a5)
 bsr random
 and.w #63,d0
 add.w #70,d0
 move.w d0,A_T(a5)
 clr.w A_N(a5)
 lea s_coo,a0
 bra playb
pig1: subq.w #1,A_T(a5)
 bne.s pig11
 addq.w #1,A_SPARE(a5)
 cmp.w #3,A_SPARE(a5)
 bge shooed
 clr.w A_ST(a5)
 bra spot
pig11: move.w A_N(a5),d0
 addq.w #1,A_N(a5)
 and.w #31,d0
 bne.s pig12
 bsr random                        ; somewhere near
 move.w d0,d1
 and.w #63,d0
 sub.w #32,d0
 add.w A_X(a5),d0
 lsr.w #8,d1
 and.w #31,d1
 sub.w #16,d1
 add.w A_Y(a5),d1
 bsr inside
 movem.w d0-d1,A_TX(a5)
 bra facing
pig12: cmp.w #22,d0
 bge.s pig13
 lsr.w #2,d0
 and.w #1,d0
 move.w d0,A_FR(a5)
 moveq #20,d2
 bsr goto
 moveq #2,d2
 moveq #80,d3
 moveq #1,d4
 bra tread
pig13: lsr.w #2,d0
 and.w #1,d0
 addq.w #1,d0
 move.w d0,A_FR(a5)
 rts
pig2: bsr flap
 moveq #88,d2
 bsr goto
 bne pig99
 move.w #3,A_ST(a5)
 bsr random
 and.w #127,d0
 add.w #130,d0
 move.w d0,A_T(a5)
 rts
; Choose a spot to land: wet cement, if a few tries find some.
spot: moveq #5,d6
spot1: bsr random
 move.w d0,d4
 and.w #255,d0
 add.w #40,d0
 lsr.w #8,d4
 move.w d4,d1
 and.w #127,d1
 add.w #66,d1
 bsr inside
 movem.w d0-d1,A_TX(a5)
 bsr wetat
 bne.s spot2
 dbra d6,spot1
spot2: bra facing
inside: cmp.w #X0+6,d0
 bge.s insi1
 moveq #X0+6,d0
insi1: cmp.w #X0+W-6,d0
 ble.s insi2
 move.w #X0+W-6,d0
insi2: cmp.w #Y0+5,d1
 bge.s insi3
 moveq #Y0+5,d1
insi3: cmp.w #Y0+H-4,d1
 ble.s insi4
 move.w #Y0+H-4,d1
insi4: rts
shooed: move.w #2,A_ST(a5)
 bsr random
 and.w #255,d0
 add.w #32,d0
 move.w d0,A_TX(a5)
 clr.w A_TY(a5)
 bra facing

; The mayor. 0 walking on, 1 stopped
mayor: tst.w A_ST(a5)
 bne.s mayo9
 moveq #20,d2
 bsr goto
 beq.s mayo1
 moveq #5,d0
 bsr walk4
 moveq #0,d2
 move.w #150,d3
 moveq #3,d4
 bra tread
mayo1: move.w #1,A_ST(a5)
 move.w #4,A_FR(a5)
 bsr onwet
 beq.s mayo9
 move.w #5,A_FR(a5)
 move.w #1,stuck(a6)
mayo9: rts

; ---------------------------------------------------------------- your hand
handpic: moveq #0,d0
 cmp.w #1,doing(a6)
 bne.s hand1
 move.w ticks(a6),d1
 btst #2,d1
 beq.s hand2
 moveq #1,d0
 bra.s hand2
hand1: tst.w shoot(a6)
 beq.s hand2
 subq.w #1,shoot(a6)
 moveq #2,d0
hand2: move.w d0,handf(a6)
 rts
; The button went down. Is it on somebody?
pressed: moveq #0,d6
 lea acts(a6),a5
 moveq #NA-1,d7
pres1: move.w A_KIND(a5),d0
 beq.s pres8
 cmp.w #K_MAYOR,d0
 beq.s pres8
 moveq #3,d1                       ; a bit of leeway, and more for pigeons
 cmp.w #K_PIG,d0
 bne.s pres2
 moveq #16,d1
pres2: move.w hx(a6),d2
 move.w hy(a6),d3
 movem.w A_WAS(a5),d4-d5
 sub.w d1,d4
 sub.w d1,d5
 cmp.w d4,d2
 blt.s pres8
 cmp.w d5,d3
 blt.s pres8
 movem.w A_WAS+4(a5),d4-d5
 add.w d1,d4
 add.w d1,d5
 cmp.w d4,d2
 bgt.s pres8
 cmp.w d5,d3
 bgt.s pres8
 movem.l d6-d7,-(sp)
 bsr tell
 movem.l (sp)+,d6-d7
 tst.w d0
 beq.s pres8
 moveq #1,d6
 tst.w doing(a6)
 bne.s pres9
pres8: lea A_SIZE(a5),a5
 dbra d7,pres1
 tst.w d6
 bne.s pres85
 move.w hx(a6),d0
 sub.w #X0-6,d0
 cmp.w #W+12,d0
 bhs.s pres9
 move.w hy(a6),d0
 sub.w #Y0-6,d0
 cmp.w #H+12,d0
 bhs.s pres9
 move.w #1,doing(a6)
 rts
pres85: move.w #12,shoot(a6)
pres9: rts
; Tell A5 to go away. D0 is 0 if it takes no notice.
tell: move.w A_KIND(a5),d0
 add.w d0,d0
 move.w tells(pc,d0.w),d0
 jmp tells(pc,d0.w)
tells: dc.w tellno-tells,telread-tells,tellno-tells,telball-tells,teldog-tells,telpig-tells,tellno-tells
tellno: moveq #0,d0
 rts
telread: tst.w A_ST(a5)
 bne.s tellno
 move.w #1,A_ST(a5)
 move.w #13,A_T(a5)
 moveq #-18,d0                     ; back the way it came
 tst.w A_FACE(a5)
 beq.s telr1
 move.w #338,d0
telr1: move.w d0,A_TX(a5)
 move.w A_Y(a5),A_TY(a5)
 lea s_oi,a0
 bsr playb
 lea m_oh,a0
 bsr onwet
 beq.s telr2
 lea m_ohwet,a0
telr2: bsr say
 moveq #1,d0
 rts
telball: cmp.w #2,A_ST(a5)
 beq.s tellno
 move.w #2,A_ST(a5)
 move.w #2,doing(a6)
 clr.w A_FR(a5)
 moveq #1,d0
 rts
teldog: cmp.w #4,A_ST(a5)
 beq.s tellno
 cmp.w #3,A_ST(a5)
 beq.s tellno
 bsr dogplay
 move.w #200,A_T(a5)
 lea s_bark,a0
 bsr playb
 lea m_dog2,a0
 bsr say
 moveq #1,d0
 rts
telpig: cmp.w #2,A_ST(a5)
 bge tellno
 bsr shooed
 move.w #4,fx+24(a6)               ; a clap
 move.w #13,fx+28(a6)
 moveq #1,d0
 rts
letgo: cmp.w #2,doing(a6)
 bne.s letg9
 bsr findball
 beq.s letg9
 move.l a1,a5
 move.w #1,A_ST(a5)
 clr.w A_Z(a5)
 bsr dentball
 bsr show
letg9: clr.w doing(a6)
 rts
; What the hand does in play, and on the title
handwork: tst.w press(a6)
 beq.s hwor1
 bsr pressed
hwor1: tst.w release(a6)
 beq.s hwor2
 bsr letgo
hwor2: cmp.w #1,doing(a6)
 bne.s hwor9
 addq.w #1,rubt(a6)
 btst #2,frame+1(a6)               ; scrape
 beq.s hwor3
 move.w #6,fx+24(a6)
 move.w #9,fx+28(a6)
hwor3: bra rub
hwor9: rts

; ---------------------------------------------------------------- the day
title: clr.w mode(a6)
 bsr pour
 clr.w wait(a6)
 lea prints(pc),a4                 ; somebody's already been
titl1: movem.w (a4)+,d0-d1
 tst.w d0
 beq.s titl2
 moveq #0,d2
 bsr stamp
 bra.s titl1
titl2: bsr status
 lea m_title,a0
 bra say
prints: dc.w 124,122,134,127,144,121,154,126,164,120,174,125,0,0
mtitle: bsr handwork
 move.w spoilt(a6),d0
 beq.s mtit1
 rts
mtit1: cmp.w #1,doing(a6)          ; let them finish
 beq.s mtit9
 bra begin
mtit9: rts

begin: move.w #1,mode(a6)
 bsr pour
 move.w #OPENS,secs(a6)
 move.w #50,sect(a6)
 clr.w gone(a6)
 clr.w stuck(a6)
 clr.w rubt(a6)
 move.l #timetable,sched(a6)
 move.w ticks(a6),d0
 eor.w d0,seed(a6)
 bsr status
 lea m_begin,a0
 bra say

mplay: bsr handwork
 bsr dry
 subq.w #1,sect(a6)
 bne.s mpla5
 move.w #50,sect(a6)
 addq.w #1,gone(a6)
 subq.w #1,secs(a6)
 beq opening
 bsr status
 cmp.w #CELLS,nset(a6)             ; all set: no need to wait
 beq opening
mpla1: move.l sched(a6),a0
 move.w (a0),d0
 cmp.w gone(a6),d0
 bgt.s mpla9
 move.w 2(a0),d0
 addq.l #4,sched(a6)
 bsr comeon
 bra.s mpla1
mpla5: move.w sect(a6),d0
 and.w #7,d0
 bne.s mpla9
 bra status
mpla9: rts
; when they come, in seconds
timetable: dc.w 2,1,9,1,15,5,21,1,25,1,30,2,37,5,42,1,45,1,50,4,56,1,60,2,64,1,68,5,71,1,75,1,79,4,83,2,86,1,89,1,93,1,999,0

; Somebody turns up: D0 what kind.
comeon: move.w d0,d6
 add.w d0,d0
 lea told(a6),a0
 add.w d0,a0
 tst.w (a0)
 bne.s come1
 move.w #1,(a0)
 lea intros(pc),a1
 add.w d0,d0
 move.l 0(a1,d0.w),a0
 bsr say
come1: cmp.w #K_READ,d6
 beq.s come2
 cmp.w #K_KID,d6
 beq comekid
 cmp.w #K_DOG,d6
 beq comedog
 moveq #K_PIG,d0                   ; a pigeon
 move.w #160,d1
 moveq #0,d2
 move.w d1,d3
 move.w d2,d4
 bsr arrive
 beq.s come9
 bra spot
come9: rts
come2: bsr random                  ; somebody with a map
 move.w d0,d6
 moveq #-16,d1
 move.w #336,d3
 tst.w d6
 bpl.s come3
 exg d1,d3
come3: move.w d6,d2
 and.w #127,d2
 cmp.w #98,d2
 ble.s come4
 sub.w #64,d2
come4: add.w #Y0+8,d2
 lsr.w #8,d6
 and.w #63,d6
 sub.w #32,d6
 move.w d2,d4
 add.w d6,d4
 cmp.w #Y0+8,d4
 bge.s come5
 moveq #Y0+8,d4
come5: cmp.w #Y0+H-4,d4
 ble.s come6
 move.w #Y0+H-4,d4
come6: moveq #K_READ,d0
 bsr arrive
 beq.s come7
 addq.w #1,people(a6)
 move.w people(a6),d0
 and.w #3,d0
 move.w d0,A_LOOK(a5)
 bsr box
come7: rts
intros: dc.l 0,m_reader,m_kid,0,m_dog,m_pig,0
comekid: bsr random                ; the ball first, then whoever lost it
 move.w d0,d6
 moveq #-10,d1
 tst.w d6
 bpl.s comk1
 move.w #330,d1
comk1: move.w d6,d3
 and.w #127,d3
 add.w #96,d3
 move.w d6,d4
 lsr.w #8,d4
 and.w #63,d4
 add.w #Y0+20,d4
 move.w d4,d2
 moveq #K_BALL,d0
 movem.w d1-d2,-(sp)
 bsr arrive
 movem.w (sp)+,d1-d2
 beq.s comk9
 moveq #-60,d3
 tst.w d1
 bmi.s comk2
 move.w #380,d3
comk2: move.w d3,d1
 moveq #K_KID,d0
 move.w d2,d4
 bra arrive
comk9: rts
comedog: bsr random
 move.w d0,d6
 moveq #-16,d1
 moveq #30,d3
 tst.w d6
 bpl.s comd1
 move.w #336,d1
 move.w #290,d3
comd1: and.w #63,d6
 add.w #100,d6
 move.w d6,d2
 move.w d6,d4
 moveq #K_DOG,d0
 bra arrive

; Four o'clock. Everyone clears off, and then they all come to look.
opening: move.w #2,mode(a6)
 bsr letgo
 clr.w wait(a6)
 bsr status
 lea acts(a6),a5
 moveq #NA-1,d7
open1: move.w A_KIND(a5),d0
 beq.s open9
 cmp.w #K_PIG,d0
 bne.s open2
 move.w d7,-(sp)
 bsr shooed
 move.w (sp)+,d7
 bra.s open9
open2: movem.l d7/a5,-(sp)
 bsr vanish
 movem.l (sp)+,d7/a5
open9: lea A_SIZE(a5),a5
 dbra d7,open1
 lea s_clock,a0
 bsr playb
 lea m_open,a0
 cmp.w #CELLS-5,nset(a6)
 bge.s open10
 lea m_openwet,a0
open10:  bra say
mopen: addq.w #1,wait(a6)
 move.w wait(a6),d6
 lea crowd(pc),a4
mope1: movem.w (a4)+,d0-d5         ; when, what, from, to
 tst.w d0
 beq.s mope5
 cmp.w d0,d6
 bne.s mope1
 move.w d1,d0
 move.w d2,d1
 move.w d3,d2
 move.w d4,d3
 move.w d5,d4
 bsr arrive
 beq.s mope5
 cmp.w #K_MAYOR,A_KIND(a5)
 beq.s mope5
 move.w #3,A_ST(a5)
 addq.w #1,people(a6)
 move.w people(a6),d0
 and.w #3,d0
 move.w d0,A_LOOK(a5)
 bsr box
mope5: cmp.w #230,d6
 blt.s mope9
 lea acts(a6),a5                   ; is the mayor there yet?
 moveq #NA-1,d7
mope6: cmp.w #K_MAYOR,A_KIND(a5)
 bne.s mope7
 tst.w A_ST(a5)
 bne.s mope8
mope7: lea A_SIZE(a5),a5
 dbra d7,mope6
mope9: rts
mope8: cmp.w #560,d6
 blt.s mope9
 bra result
crowd: dc.w 60,K_MAYOR,-16,124,160,124
 dc.w 80,K_READ,336,84,-18,90
 dc.w 130,K_READ,-16,104,338,98
 dc.w 170,K_READ,336,146,-18,140
 dc.w 210,K_READ,-16,170,338,164,0,0,0,0,0,0

result: move.w #3,mode(a6)
 clr.w wait(a6)
 addq.w #1,rounds(a6)
 bsr status
 move.w perfect(a6),d1
 cmp.w best(a6),d1
 ble.s resu1
 move.w d1,best(a6)
resu1: bsr status
 move.w d1,num(a6)
 lea m_r0,a0
 lea s_sad,a1
 cmp.w #50,d1
 blt.s resu8
 lea m_r1,a0
 cmp.w #NEED,d1
 blt.s resu8
 lea s_fanfare,a1
 lea m_stuck,a0
 tst.w stuck(a6)
 bne.s resu8
 lea m_r2,a0
 cmp.w #100,d1
 blt.s resu8
 lea m_r3,a0
resu8: bsr say
 move.l a1,a0
 bra playb
mresult: addq.w #1,wait(a6)
 cmp.w #110,wait(a6)
 blt.s mres9
 bne.s mres1
 lea m_again,a0
 moveq #22,d0
 moveq #0,d1
 bsr print
mres1: tst.w press(a6)
 bne begin
mres9: rts

; ---------------------------------------------------------------- words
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
status: movem.l d0-d2/a0,-(sp)
 move.w #CELLS,d0
 sub.w spoilt(a6),d0
 mulu #100,d0
 divu #CELLS,d0
 move.w d0,perfect(a6)
 move.w d0,num(a6)
 lea m_perf,a0
 moveq #0,d0
 moveq #0,d1
 bsr print
 move.w mode(a6),d0
 beq.s stat9
 move.w #NEED,num(a6)
 lea m_need,a0
 moveq #14,d0
 cmp.w #1,mode(a6)
 beq.s stat1
 move.w best(a6),num(a6)
 lea m_best,a0
stat1: bsr print
 cmp.w #1,mode(a6)
 beq.s stat2
 cmp.w #2,mode(a6)
 bne.s stat9
 lea m_blank,a0
 bra.s stat3
stat2: move.w secs(a6),num(a6)
 lea m_secs,a0
stat3: moveq #27,d0
 bsr print
stat9: movem.l (sp)+,d0-d2/a0
 rts

; ---------------------------------------------------------------- sound
ymread: move.b d0,$ffff8800.w
 move.b $ffff8800.w,d1
 rts
; Each voice: period, change, volume*256, fade*256... in words, then a script.
playb: move.l a0,fx+18(a6)
 clr.w fx+22(a6)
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
s_fanfare: dc.b 6,13,0,239,2,0,0,239,6,13,0,190,2,0,0,190,6,13,0,159,2,0,0,159,14,14,0,119,4,10,0,119,6,13,0,142,20,15,0,119,6,10,0,119,8,5,0,119,0
 even
s_sad: dc.b 12,13,1,28,3,0,1,28,12,13,1,45,3,0,1,45,12,13,1,64,3,0,1,64,20,13,1,84,8,9,1,90,8,5,1,96,0
 even
s_clock: dc.b 4,15,0,239,8,12,0,239,10,8,0,239,10,4,0,239,4,15,1,64,8,12,1,64,10,8,1,64,10,4,1,64,0
 even
s_oi: dc.b 3,13,1,20,5,14,0,200,3,10,0,220,0
 even
s_bark: dc.b 2,14,1,40,2,12,1,100,4,0,1,1,2,14,1,30,2,12,1,90,0
 even
s_coo: dc.b 4,7,1,90,6,9,1,70,4,0,1,1,4,8,1,80,8,7,1,95,0
 even
s_yay: dc.b 3,12,0,142,3,12,0,119,5,13,0,95,0
 even

m_perf: dc.b "PERFECT #%  ",0
m_need: dc.b "NEED #%  ",0
m_best: dc.b "BEST #%  ",0
m_secs: dc.b "OPENS IN # ",0
m_title: dc.b "FOOTPRINTS! HOLD THE BUTTON AND RUB.",0
m_begin: dc.b "GOOD AS NEW. KEEP IT SO TILL IT SETS.",0
m_blank: dc.b "             ",0
m_pale: dc.b "THE PALE BITS HAVE SET. THEY'RE SAFE.",0
m_rewet: dc.b "RUBBING MAKES IT WET AGAIN.",0
m_openwet: dc.b "HERE'S THE MAYOR, AND IT'S STILL WET!",0
m_reader: dc.b "CLICK ON PEOPLE TO STOP THEM.",0
m_kid: dc.b "SOMEBODY WILL WANT THAT BALL. MOVE IT!",0
m_dog: dc.b "THE DOG THINKS RUBBING IS A GAME.",0
m_pig: dc.b "PIGEONS. SHOO!",0
m_bow: dc.b "OH NO. IT WANTS TO PLAY.",0
m_dog2: dc.b "IT'LL FOLLOW YOUR HAND. LEAD IT AWAY.",0
m_gooddog: dc.b "GOOD DOG. OFF YOU GO.",0
m_oh: dc.b "OH! SORRY.",0
m_ohwet: dc.b "OH! SORRY. I'LL GO BACK...",0
m_set: dc.b "THAT BIT'S SET. IT'S THERE FOR EVER.",0
m_open: dc.b "IT'S TIME! HERE COMES THE MAYOR.",0
m_r0: dc.b "#%. THEY'RE CALLING IT MODERN ART.",0
m_r1: dc.b "#%. IT'S GOT CHARACTER, SAYS THE MAYOR.",0
m_r2: dc.b "#%. THE MAYOR'S DELIGHTED!",0
m_r3: dc.b "100%. NOT ONE MARK. HOW?",0
m_stuck: dc.b "#%! LOVELY. BUT THE MAYOR'S STUCK.",0
m_again: dc.b " CLICK TO GO AGAIN",0
 even
art: incbin "art/art.bin"
the_end:
