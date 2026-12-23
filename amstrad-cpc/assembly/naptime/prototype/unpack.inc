; Unpack from HL to DE, up to a zero. Runs as a copy at $be00, so jumps are worked out from there.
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
