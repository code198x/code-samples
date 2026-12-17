; The disk's first sector: load the game to $20000 and start it.
 section code,code
 include "build/size.inc"
 bra.s go
 dc.b "198X  ",0,0,0               ; then the disk's shape, low bytes first, for TOS
 dc.b 0,2                          ; bytes in a sector
 dc.b 2                            ; sectors in a cluster
 dc.b 1,0                          ; reserved
 dc.b 2                            ; file tables
 dc.b 112,0                        ; directory entries
 dc.b $a0,$05                      ; sectors
 dc.b $f9
 dc.b 3,0                          ; sectors in a file table
 dc.b 9,0                          ; sectors on a track
 dc.b 2,0                          ; sides
 dc.b 0,0
 even
go: lea $20000,a5
 move.w #NSECT,d7                  ; to go
 moveq #1,d6                       ; side
 moveq #0,d5                       ; track
load: moveq #9,d4
 cmp.w d4,d7
 bge.s load1
 move.w d7,d4
load1: move.w d4,-(sp)             ; Floprd(buffer, 0, drive, sector, track, side, count)
 move.w d6,-(sp)
 move.w d5,-(sp)
 move.w #1,-(sp)
 clr.w -(sp)
 clr.l -(sp)
 move.l a5,-(sp)
 move.w #8,-(sp)
 trap #14
 lea 20(sp),sp
 tst.w d0
 bne.s failed
 lea 4608(a5),a5
 eor.w #1,d6
 bne.s load2
 addq.w #1,d5
load2: sub.w d4,d7
 bgt.s load
 jmp $20000
failed: rts
