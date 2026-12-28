; Start from TOS: a standard program, run from the disk's AUTO folder.
; TOS loads this wherever there's room. The game only runs at $20000, so move it there.
GAME equ $20000
 section text,code
 lea game,a0
 cmp.l #GAME,a0                    ; any higher, and the copy would land on itself
 bhi.s no_room
 clr.l -(sp)                       ; Super: take over the machine
 move.w #$20,-(sp)
 trap #1
 addq.l #6,sp
 move.w #$2700,sr
 lea the_end,a0                    ; copy backwards, because the two places overlap
 lea GAME+the_end-game,a1
 move.l #(the_end-game)/2,d0
copy: move.w -(a0),-(a1)
 subq.l #1,d0
 bne.s copy
 jmp GAME
no_room: pea sorry                 ; Cconws: say so
 move.w #9,-(sp)
 trap #1
 addq.l #6,sp
 move.w #7,-(sp)                   ; Crawcin: wait for a key
 trap #1
 addq.l #2,sp
 clr.w -(sp)                       ; Pterm0
 trap #1
 section data,data
sorry: dc.b "Wet Cement needs more room.",13,10,"Start it from its own disk.",13,10,0
 even
game: incbin "build/game.bin"
 even
the_end:
