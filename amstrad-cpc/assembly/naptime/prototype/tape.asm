; What the tape loads: Naptime packed small, and the code to unpack it. The game wants all of
; memory from 0 up, which is where the CPC keeps its own workspace while it reads the tape.
; So the packed game waits in the screen memory while the rest is filled in below it.
 org $4000
 di
 ld sp,$bff8
 ld bc,$7f8c                    ; both ROMs away: memory everywhere, for good
 out (c),c
 ld hl,unpack
 ld de,$be00
 ld bc,unpackend-unpack
 ldir
 ld hl,packed
 ld de,$c000
 ld bc,packedend-packed
 jp $be00
unpack: ldir
 ld hl,$c000
 ld de,0
 call $be00+lz-unpack
 jp 0
 include "unpack.inc"
unpackend:
packed: incbin "build/naptime.lz"
packedend:
