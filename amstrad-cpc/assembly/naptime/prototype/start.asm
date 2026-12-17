; The least a CPC needs to start the game without Amstrad's firmware. 32 KB: the first half
; appears at 0, the second at $C000. Each half carries packed data, copied to the screen
; memory first so it can be unpacked over everything below.
 org 0
 di
 ld sp,$bff8
 jr boot
 ds $38-$
 ei
 ret
boot: ld hl,unpack
 ld de,$be00
 ld bc,unpackend-unpack
 ldir
 ld hl,part1
 ld de,$c000
 ld bc,$4000-part1
 jp $be00
unpack: ldir
 ld bc,$7f8c                    ; both ROMs away
 out (c),c
 ld hl,$c000
 ld de,0
 call $be00+lz-unpack
 push de
 ld bc,$7f84+0                  ; second ROM in: copy it under itself
 out (c),c
 ld hl,$c000
 ld de,$c000
 ld bc,$4000
 ldir
 ld bc,$7f8c
 out (c),c
 pop de
 ld hl,$c000
 call $be00+lz-unpack
 jp 0
lz: ld a,(hl)
 inc hl
 or a
 ret z
 ld b,0
 jp m,$be00+lzcopy-unpack
 ld c,a
 ldir
 jr lz
lzcopy: and 127
 add a,3
 ld c,a
 push bc
 ld c,(hl)
 inc hl
 ld b,(hl)
 inc hl
 ex (sp),hl                     ; HL = length, stack = next packed byte
 push hl
 ld h,d
 ld l,e
 or a
 sbc hl,bc
 pop bc
 ldir
 pop hl
 jr lz
unpackend:
part1: incbin "build/part1.lz"
 ds $4000-$
 incbin "build/part2.lz"
 ds $8000-$
