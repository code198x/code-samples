; A bare start for an ST with no TOS: copy the game to $20000 and go.
 org $fc0000
 dc.l $70000,go
go: move.w #$2700,sr
 move.b #5,$ffff8001.w             ; memory: up to 512 KB a bank
 lea payload,a0
 lea $20000,a1
 move.w #(the_end-payload)/4,d0
copy: move.l (a0)+,(a1)+
 subq.w #1,d0
 bne.s copy
 jmp $20000
 even
payload: incbin "build/game.bin"
the_end:
 dcb.b $30000-(the_end-$fc0000),$ff   ; the ROM is 192 KB
