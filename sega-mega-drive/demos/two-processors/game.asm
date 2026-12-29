; The 68000's program. It starts the Z80, asks it a question, and turns the
; screen green when the right answer comes back.

        include "sound.inc"     ; the Z80's labels, at the addresses seen here

VERSION         equ     $a10001
Z80_BUS         equ     $a11100
Z80_RESET       equ     $a11200
TMSS            equ     $a14000
VDP_DATA        equ     $c00000
VDP_CONTROL     equ     $c00004

QUESTION        equ     $5a
ANSWER          equ     $a5

; The vectors: the stack, where to start, then one for each exception.
        dc.l    $00fffe00,start
        dcb.l   62,ignore

; Sega's header, 256 bytes from $100. Build198x fills in the zeros.
        dc.b    "SEGA MEGA DRIVE "
        dc.b    "(C)198X 2026.DEC"
        dc.b    "TWO PROCESSORS                                  "
        dc.b    "TWO PROCESSORS                                  "
        dc.b    "GM 00000000-00"
        dc.w    0               ; checksum
        dc.b    "J               "
        dc.l    0,0             ; where the ROM starts and ends
        dc.l    $00ff0000,$00ffffff
        dcb.b   64," "
        dc.b    "JUE             "

start:
        move.w  #$2700,sr       ; no interrupts

; Later consoles keep the display off until they are shown this word.
        move.b  VERSION,d0
        and.b   #$0f,d0
        beq.s   display
        move.l  #$53454741,TMSS ; "SEGA"

display:
        move.w  #$8004,VDP_CONTROL
        move.w  #$8144,VDP_CONTROL
        move.w  #$8700,VDP_CONTROL      ; the background is colour 0
        move.w  #$8f02,VDP_CONTROL
        move.w  #$000e,d0       ; red until the Z80 answers
        bsr     background

; Hold the Z80 still and copy its program into its memory.
        move.w  #$0100,Z80_BUS
        move.w  #$0100,Z80_RESET
        bsr     wait_for_bus
        lea     sound,a0
        lea     z80_start,a1
        move.w  #sound_end-sound-1,d0
copy:
        move.b  (a0)+,(a1)+
        dbra    d0,copy

; Reset it, then let it go. It starts from address 0.
        move.w  #0,Z80_RESET
        moveq   #40,d0
hold:
        dbra    d0,hold
        move.w  #$0100,Z80_RESET
        move.w  #0,Z80_BUS

        bsr     take_bus
        move.b  #QUESTION,z80_question
        move.w  #0,Z80_BUS

; Look for the answer. The Z80 only runs while the 68000 is off its bus.
poll:
        move.w  #200,d0
pause:
        dbra    d0,pause
        bsr     take_bus
        move.b  z80_answer,d1
        move.w  #0,Z80_BUS
        cmp.b   #ANSWER,d1
        bne.s   poll

        move.w  #$00e0,d0       ; green
        bsr     background
finished:
        bra.s   finished

; Take the Z80's bus, and wait until it is free.
take_bus:
        move.w  #$0100,Z80_BUS
wait_for_bus:
        btst    #0,Z80_BUS
        bne.s   wait_for_bus
        rts

; Set the background to the colour in d0.
background:
        move.l  #$c0000000,VDP_CONTROL
        move.w  d0,VDP_DATA
        rts

ignore:
        rte

sound:
        incbin  "sound.bin"
sound_end:
