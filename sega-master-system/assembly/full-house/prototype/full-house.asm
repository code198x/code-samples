; FULL HOUSE: prototype, one scene. Sega Master System, PasmoNext syntax.
; You're a real ghost, playing the ghost. Be seen on cue, and only on cue.
; The one idea: every cell of the picture carries two bits that are also the rules.
;   bit 3 of its high byte picks the bright palette: the cell is in the light.
;   bit 4 puts it in front of the sprites: the cell is cover.
; The house can see the ghost when part of it is in the light and not behind cover.
VDATA   equ $be
VCTRL   equ $bf
PSG     equ $7f
MAP     equ $c100            ; our copy of the name table, 32 x 24 words
QUEUE   equ $c700            ; cells waiting to be sent to the display (128)
SATY    equ $c800
SATX    equ $c840
VARS    equ $c900

vbl     equ VARS+0
qhead   equ VARS+1           ; next free byte in the queue
qtail   equ VARS+2           ; next byte to send
nspr    equ VARS+3
pad     equ VARS+4           ; held
padnew  equ VARS+5           ; newly pressed
frame   equ VARS+6
gx      equ VARS+7           ; 8.8
gy      equ VARS+9
gvx     equ VARS+11
gvy     equ VARS+12
vis     equ VARS+13          ; can the house see us?
shock   equ VARS+14
boot    equ VARS+15          ; boo cooldown
lightc  equ VARS+16          ; centre column of the light
lightt  equ VARS+17          ; where it wants to be
lightm  equ VARS+18          ; 255 = follow the speaker, else a fixed column
ovt     equ VARS+19          ; something more interesting, for this many frames
ovc     equ VARS+20          ;   and its column
speaker equ VARS+21
scptr   equ VARS+22
scwait  equ VARS+24
typing  equ VARS+25
tptr    equ VARS+26
tpos    equ VARS+28
cueon   equ VARS+31          ; 1 = this is our moment
cuecol  equ VARS+32          ; where it is or will be, 0 = nothing coming
thrill  equ VARS+33          ; at 180 somebody comes in to see
doubt   equ VARS+34          ; at 160 somebody works it out
got     equ VARS+35          ; thrills given in this cue
shod    equ VARS+36          ; 1 = on the floor in our shoes
mstate  equ VARS+37          ; 0 hidden 1 rising 2 up
my      equ VARS+38
joining equ VARS+39          ; waiting to come in
grace   equ VARS+40          ; time to get off after a cue
boon    equ VARS+41          ; boos in this cue
actor   equ VARS+42          ; per actor: x, target x, frightened, spare (4 bytes each)
leaving equ VARS+50
seats   equ VARS+51          ; 16 bytes, 1 = someone in it
clapt   equ VARS+73
clapf   equ VARS+74
rnd     equ VARS+75
playing equ VARS+77
curt    equ VARS+78          ; curtain: 0 still 1 rising 2 falling
curr    equ VARS+79
palreq  equ VARS+80          ; 1 = lights down, 2 = lights up
holding equ VARS+81
c1per   equ VARS+82
c1d     equ VARS+84
c1t     equ VARS+85
c0per   equ VARS+86
c0t     equ VARS+88
nzt     equ VARS+89
nzk     equ VARS+90
mus     equ VARS+91
must    equ VARS+93
stayed  equ VARS+94
bcol    equ VARS+96
brow    equ VARS+97
bw      equ VARS+98
bh      equ VARS+99
retry   equ VARS+101
lv      equ VARS+102         ; two people on the move: 0/1 out/2 in, x, direction, seat
VARLEN  equ 112

STEND   equ MAP+1088          ; the first row below the stage
ACT1    equ actor+1
FLOORY  equ 120
ACTY    equ 100

        org 0
        di
        im 1
        ld sp,$dff0
        jp start
        defs $38-$,0
irq:    push af
        in a,(VCTRL)
        ld a,1
        ld (vbl),a
        pop af
        ei
        reti
        defs $66-$,0
        retn
        defs $100-$,0

; ------------------------------------------------------------------ set up
start:  ld hl,$c000
        ld de,$c001
        ld bc,$1f00
        ld (hl),0
        ldir
        call hush
        in a,(VCTRL)
        ld hl,vregs
        ld b,11
        ld c,$80
stv:    ld a,(hl)
        out (VCTRL),a
        ld a,c
        out (VCTRL),a
        inc hl
        inc c
        djnz stv
        ld de,$4000                  ; clear video memory
        call vaddr
        ld bc,$4000
stc:    xor a
        out (VDATA),a
        dec bc
        ld a,b
        or c
        jr nz,stc
        ld de,$4000
        ld hl,tiles
        ld bc,TILE_BYTES
        call vcopy
        ld hl,$1234
        ld (rnd),hl

newgame:
        di
        ld a,$a0                     ; display off while the map is sent
        out (VCTRL),a
        ld a,$81
        out (VCTRL),a
        ld hl,(rnd)
        push hl
        ld a,(retry)
        push af
        ld hl,VARS
        ld de,VARS+1
        ld bc,VARLEN
        ld (hl),0
        ldir
        pop af
        ld (retry),a
        pop hl
        ld (rnd),hl
        ld hl,m_curtain
        ld de,MAP
        ld bc,1536
        ldir
        ld hl,seats
        ld b,16
nsea:   ld a,b                       ; half empty: every other seat
        and 1
        ld (hl),a
        inc hl
        djnz nsea
        call allheads
        ld hl,0                      ; everything queued is sent whole instead
        ld (qhead),hl
        ld de,$7800
        ld hl,MAP
        ld bc,1536
        call vcopy
        ld de,$c000                  ; house lights: both palettes bright
        call vaddr
        ld hl,pal_lit
        call pal16
        ld hl,pal_lit
        call pal16
        ld hl,$9800
        ld (gx),hl
        ld hl,$1c00
        ld (gy),hl
        ld a,-8
        ld (lightc),a
        ld (lightt),a
        ld (lightm),a
        ld a,80
        ld (actor),a
        ld (actor+1),a
        ld a,240
        ld (actor+4),a
        ld (actor+5),a
        ld hl,script
        ld (scptr),hl
        ld hl,blankcell
        in a,(VCTRL)
        ld a,$e2
        out (VCTRL),a
        ld a,$81
        out (VCTRL),a
        ei

; ------------------------------------------------------------------ every frame
main:   xor a
        ld (vbl),a
mw:     halt
        ld a,(vbl)
        or a
        jr z,mw
        call upload
        ld hl,frame
        inc (hl)
        call readpad
        call sound
        xor a
        ld (nspr),a
        call script_step
        call typer
        call curtain_step
        ld a,(playing)
        or a
        jr z,mnog
        call ghost
        call moon
        call seen
        call light
        call actors
        call draw_play
mnog:   call leavers
        call claps
        call endspr
        jp main

; ---- send sprites, then waiting cells, inside the vertical blank
upload: ld de,$7f00
        call vaddr
        ld a,(nspr)
        inc a
        ld b,a
        ld c,VDATA
        ld hl,SATY
        otir
        ld a,(nspr)
        or a
        jr z,upq
        ld de,$7f80
        call vaddr
        ld a,(nspr)
        add a,a
        ld b,a
        ld c,VDATA
        ld hl,SATX
        otir
upq:    ld a,(palreq)
        or a
        jr z,upc
        ld de,$c000
        call vaddr
        ld a,(palreq)
        dec a
        ld hl,pal_dim
        jr z,upp
        ld hl,pal_lit
upp:    call pal16
        xor a
        ld (palreq),a
upc:    ld a,(qtail)
        ld l,a
        ld h,QUEUE/256
        ld b,60
upl:    ld a,(qhead)
        cp l
        jr z,upx
        ld e,(hl)
        inc l
        ld d,(hl)
        inc l
        ld a,e
        out (VCTRL),a
        ld a,d
        add a,$78-$c1
        out (VCTRL),a
        ld a,(de)
        out (VDATA),a
        inc e
        ld a,(de)
        out (VDATA),a
        djnz upl
upx:    ld a,l
        ld (qtail),a
        ret
vaddr:  ld a,e
        out (VCTRL),a
        ld a,d
        out (VCTRL),a
        ret
vcopy:  call vaddr
vcl:    ld a,(hl)
        out (VDATA),a
        inc hl
        dec bc
        ld a,b
        or c
        jr nz,vcl
        ret
pal16:  ld b,16
p16:    ld a,(hl)
        out (VDATA),a
        inc hl
        djnz p16
        ret

; ---- set cell: HL = address in MAP, BC = new word. Stage cells keep their light.
setcell:
        ld a,h
        cp STEND/256
        jr c,scs
        jr nz,sct
        ld a,l
        cp STEND AND 255
        jr nc,sct
scs:    inc l
        ld a,(hl)
        dec l
        and 8
        ld e,a
        ld a,b
        and $f7
        or e
        ld b,a
sct:    ld a,(hl)
        cp c
        jr nz,scw
        inc l
        ld a,(hl)
        dec l
        cp b
        ret z
scw:    ld (hl),c
        inc l
        ld (hl),b
        dec l
queue_hl:
        push hl
        ex de,hl
        ld a,(qhead)
        ld l,a
        ld h,QUEUE/256
        ld (hl),e
        inc l
        ld (hl),d
        inc l
        ld a,l
        ld (qhead),a
        pop hl
        ret
; ---- how many cells are waiting? A = bytes used
qused:  ld a,(qtail)
        ld b,a
        ld a,(qhead)
        sub b
        ret
; ---- B = row, C = column -> HL = address in MAP
celladr:
        ld a,b
        rrca
        rrca
        ld h,a
        and $c0
        ld l,a
        ld a,h
        and $3f
        add a,MAP/256
        ld h,a
        ld a,c
        add a,a
        add a,l
        ld l,a
        ret
; ---- copy a block of cells: HL = words, (bcol,brow,bw,bh)
blit:   push hl
        ld a,(brow)
        ld b,a
        ld a,(bcol)
        ld c,a
        call celladr
        pop de
        ld a,(bh)
blr:    push af
        push hl
        ld a,(bw)
blc:    push af
        ld a,(de)
        ld c,a
        inc de
        ld a,(de)
        ld b,a
        inc de
        push de
        call setcell
        pop de
        inc hl
        inc hl
        pop af
        dec a
        jr nz,blc
        pop hl
        ld bc,64
        add hl,bc
        pop af
        dec a
        jr nz,blr
        ret

; ------------------------------------------------------------------ the pad
readpad:
        in a,($dc)
        cpl
        and $3f
        ld b,a
        ld a,(pad)
        cpl
        and b
        ld (padnew),a
        ld a,b
        ld (pad),a
        ret

random: push hl
        ld hl,(rnd)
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
        ld (rnd),hl
        pop hl
        ret

; ------------------------------------------------------------------ the ghost
; It drifts: the pad sets the speed it wants, and the speed creeps towards that.
ghost:  ld a,(pad)
        and $10
        ld (holding),a
        ld c,32                      ; nobody floats in shoes
        jr z,gh0
        ld c,14
gh0:    ld a,(pad)
        ld b,0
        bit 2,a
        jr z,gh1
        xor a
        sub c
        ld b,a
        ld a,(pad)
gh1:    bit 3,a
        jr z,gh2
        ld b,c
gh2:    ld hl,gvx
        call ease
        ld a,(pad)
        ld b,0
        bit 0,a
        jr z,gh3
        ld b,-32
gh3:    bit 1,a
        jr z,gh4
        ld b,32
gh4:    ld a,(holding)
        or a
        jr z,gh4a
        ld b,60                      ; shoes are heavy
gh4a:   ld hl,gvy
        call ease
        ld a,(gvx)
        ld hl,gx
        call drift
        ld a,(gx+1)
        cp 250
        jr c,gh5
        ld hl,0
        ld (gx),hl
        xor a
        ld (gvx),a
        jr gh6
gh5:    cp 241
        jr c,gh6
        ld hl,240*256
        ld (gx),hl
        xor a
        ld (gvx),a
gh6:    ld a,(gvy)
        ld hl,gy
        call drift
        ld a,(gy+1)
        cp 16
        jr nc,gh7
        ld hl,16*256
        ld (gy),hl
        xor a
        ld (gvy),a
gh7:    ld a,(gy+1)
        cp FLOORY+1
        jr c,gh8
        ld hl,FLOORY*256
        ld (gy),hl
        xor a
        ld (gvy),a
gh8:    ld a,(gy+1)
        cp FLOORY-6
        ld a,0
        jr c,gh8a
        ld a,(holding)
        or a
        jr z,gh8a
        ld a,1
gh8a:   ld (shod),a
        ; boo
        ld a,(boot)
        or a
        jr z,gh9
        dec a
        ld (boot),a
        ret
gh9:    ld a,(padnew)
        bit 5,a
        ret z
        ld a,70
        ld (boot),a
        ld hl,900
        ld a,-20
        ld b,16
        call tone1
        ld ix,actor
        ld b,2
ghb:    push bc
        call nearact
        jr nc,ghn
        ld (ix+2),50
        ld hl,160
        ld a,-4
        ld b,24
        call tone1
        ld a,(cueon)                 ; in our scene, that's acting
        or a
        jr nz,ghc
        ld a,150                     ; in theirs, everybody looks at who jumped
        ld (ovt),a
        ld a,(ix+0)
        add a,8
        srl a
        srl a
        srl a
        ld (ovc),a
        pop bc
        ret
ghc:    pop bc
        ld a,(vis)
        or a
        ret z
        ld hl,boon
        ld a,(hl)
        inc (hl)
        or a
        ld b,60                      ; the second one is never as good
        jr z,ghd
        ld b,15
ghd:    call addthrill
        ld b,40
        jp adddoubt
ghn:    ld de,4
        add ix,de
        pop bc
        djnz ghb
        ret
; carry set if the ghost is close to actor IX
nearact:
        ld a,(ix+0)
        cp 240
        ret nc
        ld hl,gx+1
        sub (hl)
        jr nc,na1
        neg
na1:    cp 44
        ret nc
        ld a,(gy+1)
        cp 52
        ccf
        ret

ease:   ld a,b
        sub (hl)
        ret z
        jp m,ea1
        cp 6
        jr c,ea2
        ld a,6
        jr ea2
ea1:    cp -6
        jr nc,ea2
        ld a,-6
ea2:    add a,(hl)
        ld (hl),a
        ret
; add speed A (sixteenths of a pixel) to the 8.8 position at HL
drift:  ld e,a
        rla
        sbc a,a
        ld d,a
        ex de,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ex de,hl
        ld a,(hl)
        add a,e
        ld (hl),a
        inc hl
        ld a,(hl)
        adc a,d
        ld (hl),a
        ret

; ------------------------------------------------------------------ seen?
; Four points inside the ghost. Each asks the picture: lit, and not in front?
seen:   ld a,(grace)
        or a
        jr z,sn0
        dec a
        ld (grace),a
sn0:    ld a,(frame)
        and 3
        ret nz
        ld de,$0303
        call peek
        jr c,sn1
        ld de,$030c
        call peek
        jr c,sn1
        ld de,$0c03
        call peek
        jr c,sn1
        ld de,$0c0c
        call peek
        jr c,sn1
        xor a
        ld (vis),a
        ld a,(frame)                 ; out of sight, they slowly forget
        and 15
        ret nz
        ld b,2
        jr calm
sn1:    ld a,1
        ld (vis),a
        ld a,(cueon)
        or a
        jr nz,sncue
        ; the wrong scene
        ld a,(grace)
        or a
        ret nz
        ld a,8
        ld (shock),a
        ld b,7
        ld a,(shod)                  ; a person in the wrong place is less odd
        or a
        jr z,adddoubt
        ld b,3
        jr adddoubt
sncue:  ld a,(shod)
        or a
        jr z,snfly
        ld hl,got                    ; a person in a sheet. Nice enough, but
        inc (hl)                     ;   nobody ever crossed town to see one
        jr nz,snshoe
        dec (hl)
snshoe: ld b,11
calm:   ld a,(doubt)
        sub b
        jr nc,cm1
        xor a
cm1:    ld (doubt),a
        ret
snfly:  ; the higher, the better, and the harder to explain
        ld a,(gy+1)
        ld bc,$0101
        cp 100
        jr nc,snf
        ld bc,$0202
        cp 60
        jr nc,snf
        ld bc,$0403
snf:    push bc
        call addthrill
        pop bc
        ld b,c
; B more doubt. At 160 somebody works it out, and runs
adddoubt:
        ld a,(doubt)
        add a,b
        ld (doubt),a
        cp 160
        ret c
        ld a,64
        ld (doubt),a
        ld hl,leaving
        inc (hl)
        ld a,40
        ld (shock),a
        ld hl,700
        ld a,-16
        ld b,18
        call tone1
        ld a,24
        ld b,1
        jp noise
; B more thrills. Every 180 brings somebody in
addthrill:
        ld a,(got)
        add a,b
        jr nc,at1
        ld a,255
at1:    ld (got),a
        ld a,(thrill)
        add a,b
        cp 180
        jr c,at2
        sub 180
        ld (thrill),a
        ld hl,joining
        inc (hl)
        ld a,56
        ld (clapt),a
        ld a,50
        ld b,2
        jp noise
at2:    ld (thrill),a
        ret
; D = y offset, E = x offset. Carry if that point is lit and uncovered.
peek:   ld a,(gy+1)
        add a,d
        rrca
        rrca
        rrca
        and 31
        ld b,a
        ld a,(gx+1)
        add a,e
        rrca
        rrca
        rrca
        and 31
        ld c,a
        call celladr
        inc l
        ld a,(hl)
        and $18
        cp 8
        scf
        ret z
        or a
        ret

; ------------------------------------------------------------------ the light
light:  ld a,(ovt)
        or a
        jr z,lt1
        dec a
        ld (ovt),a
        ld a,(ovc)
        jr lt3
lt1:    ld a,(lightm)
        cp 254
        jr z,ltw
        cp 255
        jr nz,lt3
        ld a,(speaker)
        add a,a
        add a,a
        ld hl,actor
        add a,l
        ld l,a
        ld a,(hl)
        add a,8
        srl a
        srl a
        srl a
        jr lt3
ltw:    ; nobody's speaking, and whoever works the light is bored
        ld a,(scwait)
        or a
        jr nz,ltv
        ld a,255
        ld (lightm),a
        jr lt1
ltv:    ld a,(lightt)                ; wander from side to side
        ld b,a
        ld a,(lightc)
        cp b
        ld a,b
        jr nz,ltx
        ld a,3
        bit 4,b
        jr nz,ltx
        ld a,28
ltx:    ld (lightt),a
        ld a,(frame)                 ; and take your time about it
        and 3
        ret nz
        jr ltm
lt3:    ld (lightt),a
        ld a,(frame)
        and 1
        ret nz
ltm:
        call qused
        cp 150
        ret nc
        ld a,(lightt)
        ld b,a
        ld a,(lightc)
        cp b
        ret z
        sub b
        jp p,lt_left
        ; move right: lose the left edge, gain the right
        ld b,2
        ld hl,halfw
lr1:    push bc
        push hl
        ld d,(hl)
        ld a,(lightc)
        sub d
        ld c,a
        ld e,0
        call relight
        ld a,(lightc)
        add a,d
        ld c,a
        ld e,8
        call relight
        pop hl
        inc hl
        pop bc
        inc b
        ld a,b
        cp 17
        jr nz,lr1
        ld hl,lightc
        inc (hl)
        ret
lt_left:
        ld hl,lightc
        dec (hl)
        ld b,2
        ld hl,halfw
ll1:    push bc
        push hl
        ld d,(hl)
        ld a,(lightc)
        sub d
        ld c,a
        ld e,8
        call relight
        ld a,(lightc)
        add a,d
        ld c,a
        ld e,0
        call relight
        pop hl
        inc hl
        pop bc
        inc b
        ld a,b
        cp 17
        jr nz,ll1
        ret
; row B, column C (may be off the screen), E = 8 lit, 0 dim. Keeps B and D.
relight:
        ld a,c
        cp 32
        ret nc
        push bc
        push de
        call celladr
        inc l
        ld a,(hl)
        and $f7
        or e
        cp (hl)
        jr z,rl1
        ld (hl),a
        dec l
        call queue_hl
rl1:    pop de
        pop bc
        ret
halfw:  db 2,2,2,2,3,3,3,3,4,4,4,4,5,5,5

; ------------------------------------------------------------------ the moon
moon:   ld a,(mstate)
        dec a
        ret nz
        ld a,(frame)                 ; rising on its rope
        and 1
        ret nz
        ld hl,my
        dec (hl)
        ld a,(hl)
        cp 36
        ret nz
        ld a,2
        ld (mstate),a
        ret

; ------------------------------------------------------------------ the cast
actors: ld ix,actor
        call act1
        ld ix,actor+4
act1:   ld a,(ix+2)
        or a
        jr z,ac1
        dec (ix+2)
        ret
ac1:    ld a,(ix+1)
        sub (ix+0)
        ret z
        jr c,ac2
        inc (ix+0)
        ret
ac2:    dec (ix+0)
        ret

; ------------------------------------------------------------------ draw what moves
; spr: D = x, E = y, A = place in spr_tiles
spr:    push hl
        push af
        ld a,(nspr)
        cp 63
        jr nc,spx
        ld l,a
        inc a
        ld (nspr),a
        ld h,SATY/256
        ld a,e
        dec a
        ld (hl),a
        ld a,l
        add a,a
        add a,$40
        ld l,a
        ld (hl),d
        inc l
        pop af
        push de
        push hl
        ld e,a
        ld d,0
        ld hl,spr_tiles
        add hl,de
        ld a,(hl)
        pop hl
        ld (hl),a
        ld a,e
        pop de
        pop hl
        ret
spx:    pop af
        pop hl
        ret
endspr: ld a,(nspr)
        ld l,a
        ld h,SATY/256
        ld (hl),$d0
        ret
; meta: D = x, E = y, A = first place in spr_tiles, B = columns, C = 16-line rows
meta:   push bc
        push de
mt1:    push de
        push bc
mt2:    call spr
        inc a
        ld l,a
        ld a,d
        add a,8
        ld d,a
        jr c,mt3                     ; off the right edge
        ld a,l
        djnz mt2
        jr mt4
mt3:    ld a,l
        dec b
        jr z,mt4
mt5:    inc a
        djnz mt5
mt4:    pop bc
        pop de
        ld l,a
        ld a,e
        add a,16
        ld e,a
        ld a,l
        dec c
        jr nz,mt1
        pop de
        pop bc
        ret

draw_play:
        ; the ghost first, so nothing can hide it but scenery
        ld a,(gx+1)
        ld d,a
        ld a,(frame)
        rrca
        rrca
        rrca
        rrca
        and 1
        ld b,a
        ld a,(gy+1)
        add a,b
        ld e,a
        ld a,(shock)
        or a
        jr z,dp1
        dec a
        ld (shock),a
        ld c,SP_SHOCK
        jr dp2
dp1:    ld a,(boot)
        cp 45
        ld c,SP_BOO
        jr nc,dp3
        ld a,(shod)
        or a
        jr z,dp1a
        ld c,SP_SHOES
        ld a,(gvx)
        or a
        jr z,dp3
        ld a,(frame)
        and 8
        jr z,dp3
        ld c,SP_SHOES+2
        jr dp3
dp1a:   ld a,(holding)
        or a
        ld c,SP_DROP
        jr nz,dp3
        ld c,SP_GHOST
dp2:    ld a,(frame)
        and 16
        jr z,dp3
        ld a,c
        add a,2
        ld c,a
dp3:    ld a,c
        ld bc,$0201
        call meta
        ; Maud
        ld ix,actor
        ld c,0
        call pose
        add a,a
        add a,a
        add a,SP_MAUD
        call drawact
        ld ix,actor+4
        ld c,1
        call pose
        add a,a
        add a,a
        add a,SP_GUY
        call drawact
        ; people are wondering: time those shoes went on
        ld a,(cueon)
        or a
        jr z,dp6
        ld a,(doubt)
        cp 90
        jr c,dp6
        ld a,(holding)
        or a
        jr nz,dp6
        ld a,(frame)
        and 8
        jr z,dp6
        ld a,(gx+1)
        ld d,a
        ld a,(gy+1)
        add a,14
        ld e,a
        ld a,SP_HINT
        ld bc,$0201
        call meta
dp6:    ; our cue light, red for wait and green for go, and the spot to stand on
        ld a,(cuecol)
        or a
        jr z,dp7
        add a,a
        add a,a
        add a,a
        sub 4
        ld d,a
        ld e,1                       ; up on the curtain, where no cloud can hide it
        ld c,SP_LAMP+4
        ld a,(cueon)
        or a
        jr nz,dp5
        ld c,SP_LAMP
        ld a,(frame)
        and 16
        jr z,dp5
        ld c,SP_LAMP+2
dp5:    ld a,c
        ld bc,$0201
        call meta
        ld e,128
        ld a,SP_SPOT
        call meta
dp7:    ; the moon last, so it goes behind everyone
        ld a,(mstate)
        or a
        ret z
        ld a,(my)
        ld e,a
        ld d,112
        ld a,SP_MOON
        ld bc,$0302
        jp meta
drawact:
        ld l,a
        ld a,(ix+0)
        cp 250
        ret nc
        ld d,a
        ld e,ACTY
        ld a,(ix+2)                  ; a fright lifts you off the floor
        cp 40
        jr c,da1
        ld b,a
        ld a,e
        sub 6
        ld e,a
da1:    ld a,l
        ld bc,$0202
        jp meta
; which picture? C = actor number. 0 still 1 talking 2 walking 3 frightened
pose:   ld a,(ix+2)
        or a
        ld a,3
        ret nz
        ld a,(ix+0)
        cp (ix+1)
        jr z,po1
        ld a,(frame)
        and 8
        ret z
        ld a,2
        ret
po1:    ld a,(typing)
        or a
        ret z
        ld a,(speaker)
        cp c
        ld a,0
        ret nz
        ld a,(frame)
        and 4
        ret z
        ld a,1
        ret

; ------------------------------------------------------------------ the house
; people come in, and people run, one at a time
leavers:
        ld a,(frame)
        and 15
        jp nz,lego
        ld ix,lv
        ld a,(ix+0)
        or a
        jr z,le1
        ld ix,lv+4
        ld a,(ix+0)
        or a
        jp nz,lego
le1:    ld hl,leaving
        ld a,(hl)
        or a
        jp z,le3
        dec (hl)
        ld d,1
        call pickseat
        jr c,le2
        xor a                        ; nobody left to leave
        ld (leaving),a
        jr lego
le2:    ld (hl),0
        call seatx
        ld (ix+0),1
        ld (ix+1),a
        ld b,3
        cp 128
        jr nc,leh
        ld b,-3
leh:    ld (ix+2),b
        ld a,c
        call onehead
        ld hl,420
        ld a,12
        ld b,12
        call tone1
        jr lego
le3:    ld hl,joining
        ld a,(hl)
        or a
        jp z,lego
        dec (hl)
        ld d,0
        call pickseat
        jr c,le4
        xor a                        ; not a seat to be had
        ld (joining),a
        jr lego
le4:    ld (hl),2                    ; taken, but not sat in yet
        ld (ix+0),2
        ld (ix+3),c
        ld (ix+1),0
        ld (ix+2),2
        ld a,c
        cp 8
        jr c,lego
        ld (ix+1),240
        ld (ix+2),-2
lego:   ld ix,lv
        call lem
        ld ix,lv+4
        call lem
; a question mark over everybody who's wondering
        ld a,(doubt)
        rlca
        rlca
        rlca
        and 7
        ret z
        ld b,a
        ld hl,wonder
wo1:    ld c,(hl)
        bit 7,c
        ret nz
        inc hl
        push hl
        ld hl,seats
        ld a,c
        add a,l
        ld l,a
        ld a,(hl)
        pop hl
        dec a
        jr nz,wo1
        call seatx
        add a,4
        ld d,a
        ld e,160
        ld a,SP_WHAT
        call spr
        djnz wo1
        ret
wonder: db 10,3,13,6,1,8,15,4,11,0,7,14,2,9,5,12,255
seatx:  ld a,c
        add a,a
        add a,a
        add a,a
        add a,a
        ret
; find a seat holding D, starting anywhere. Carry if there is one: C = seat, HL -> it
pickseat:
        call random
        and 15
        ld c,a
        ld b,16
ps1:    ld hl,seats
        ld a,c
        add a,l
        ld l,a
        ld a,(hl)
        cp d
        scf
        ret z
        inc c
        ld a,c
        and 15
        ld c,a
        djnz ps1
        or a
        ret
lem:    ld a,(ix+0)
        or a
        ret z
        dec a
        jr z,le5
        ld c,(ix+3)                  ; arriving: is this me?
        call seatx
        cp (ix+1)
        jr nz,le5
        ld (ix+0),0
        ld hl,seats
        ld a,c
        add a,l
        ld l,a
        ld (hl),1
        ld hl,200
        ld a,-6
        ld b,6
        call tone1
        ld a,(ix+3)
        jp onehead
le5:    ld a,(ix+1)
        add a,(ix+2)
        ld (ix+1),a
        cp 246
        jr c,len
        ld (ix+0),0
        ret
len:    ld d,a
        rrca
        rrca
        rrca
        and 1
        add a,158
        ld e,a
        ld a,SP_LEAVE
        ld bc,$0201
        jp meta
claps:  ld a,(clapt)
        or a
        ret z
        dec a
        ld (clapt),a
        jr nz,cl1
        ld (clapf),a
        jp allheads
cl1:    and 7
        ret nz
        call qused
        cp 100
        ret nc
        ld a,(clapf)
        xor 1
        ld (clapf),a
allheads:
        ld a,15
ah1:    push af
        call onehead
        pop af
        dec a
        jp p,ah1
        ret
; draw seat A
onehead:
        ld c,a
        add a,a
        ld (bcol),a
        ld a,20
        ld (brow),a
        ld a,2
        ld (bw),a
        ld (bh),a
        ld hl,seats
        ld a,c
        add a,l
        ld l,a
        ld a,(hl)
        dec a
        ld hl,m_heads+64
        jr nz,oh1
        ld hl,headkind
        ld b,0
        add hl,bc
        ld a,(hl)
        add a,a
        ld b,a
        ld a,c                       ; neighbours clap out of step
        ld hl,clapf
        and 1
        xor (hl)
        ld c,a
        ld a,(clapt)
        or a
        jr nz,oh2
        ld c,0
oh2:    ld a,b
        add a,c
        add a,a
        add a,a
        add a,a
        ld c,a
        ld b,0
        ld hl,m_heads
        add hl,bc
oh1:    jp blit
headkind: db 0,2,0,3,1,3,2,0,2,1,3,1,0,2,0,3

; ------------------------------------------------------------------ the curtain
curtain_step:
        ld a,(curt)
        or a
        ret z
        call qused
        cp 130
        ret nc
        ld a,(frame)
        and 1
        ret nz
        ld a,(curt)
        dec a
        jr nz,cs_down
        ld a,(curr)                  ; rising: uncover from the bottom
        ld b,a
        ld de,m_stage
        call cur_row
        ld hl,curr
        dec (hl)
        ld a,(hl)
        cp 1
        ret nz
        xor a
        ld (curt),a
        ret
cs_down:
        ld a,(curr)
        ld b,a
        ld de,m_curtain
        call cur_row
        ld hl,curr
        inc (hl)
        ld a,(hl)
        cp 17
        ret nz
        xor a
        ld (curt),a
        ret
cur_row:                             ; copy row B of the map at DE
        ld c,0
        call celladr
        push hl
        ld bc,0-MAP
        add hl,bc
        add hl,de
        ex de,hl
        pop hl
        ld a,32
cr1:    push af
        ld a,(de)
        ld c,a
        inc de
        ld a,(de)
        ld b,a
        inc de
        push de
        call setcell
        pop de
        inc hl
        inc hl
        pop af
        dec a
        jr nz,cr1
        ret

; ------------------------------------------------------------------ words
; HL = text. '|' starts the second line.
say:    ld (tptr),hl
        ld hl,MAP+18*64
        ld b,64
sy1:    push bc
        ld bc,$0801
        call setcell
        pop bc
        inc hl
        inc hl
        djnz sy1
        ld hl,MAP+18*64+2
        ld (tpos),hl
        ld a,1
        ld (typing),a
        ret
typer:  ld a,(typing)
        or a
        ret z
        ld a,(frame)
        and 1
        ret nz
        ld hl,(tptr)
        ld a,(hl)
        inc hl
        ld (tptr),hl
        or a
        jr nz,ty1
        ld (typing),a
        ret
ty1:    cp '|'
        jr nz,ty2
        ld hl,MAP+19*64+2
        ld (tpos),hl
        ret
ty2:    push af
        sub 32
        ld c,a
        ld b,0
        ld hl,glyphs
        add hl,bc
        ld c,(hl)
        ld b,8
        ld hl,(tpos)
        call setcell
        inc hl
        inc hl
        ld (tpos),hl
        pop af
        cp 65
        ret c
        ld a,(frame)
        and 2
        ret nz
        ; everyone has their own squeak
        ld a,(speaker)
        ld hl,230
        or a
        jr z,ty5
        ld hl,560
        dec a
        jr z,ty5
        ret
ty5:    call random
        and 63
        ld e,a
        ld d,0
        add hl,de
        ld (c0per),hl
        ld a,5
        ld (c0t),a
        ret

; ------------------------------------------------------------------ the play itself
; a list of cues. Each runs until one of them has to wait.
script_step:
        ld a,(typing)
        or a
        ret nz
        ld a,(curt)
        or a
        ret nz
        ld a,(scwait)
        or a
        jr z,ss1
        ld b,a
        ld a,(frame)
        and 3
        ret nz
        ld a,b
        dec a
        ld (scwait),a
        ret
ss1:    ; has everybody gone?
        ld a,(playing)
        or a
        jr z,ss2
        call count
        or a
        jr nz,ss2
        ld hl,script_end
        ld (scptr),hl
ss2:    ld hl,(scptr)
        ld a,(hl)
        inc hl
        ld e,a
        ld d,0
        push hl
        ld hl,optab
        add hl,de
        add hl,de
        ld a,(hl)
        inc hl
        ld h,(hl)
        ld l,a
        pop de
        push hl
        ex de,hl
        ret                          ; jump to the cue, HL = its arguments
done:   ld (scptr),hl
        ret
next:   ld (scptr),hl
        jr script_step
optab:  dw op_say,op_wait,op_walk,op_standby,op_cue,op_jump,op_curt,op_light,op_text,op_end,op_result,op_button,op_again,op_play,op_tune,op_howl,op_moon

op_say: ld a,(hl)                    ; SAY who,text
        inc hl
        ld (speaker),a
optx:   ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        push hl
        ex de,hl
        call say
        pop hl
        ld a,20
        ld (scwait),a
        jp done
op_text:
        ld a,2
        ld (speaker),a
        jr optx
op_wait:
        ld a,(hl)
        inc hl
        ld (scwait),a
        jp done
op_walk:                             ; WALK who,x
        ld a,(hl)
        inc hl
        add a,a
        add a,a
        add a,ACT1 AND 255
        ld e,a
        ld d,ACT1/256
        ld a,(hl)
        inc hl
        ld (de),a
        jp next
op_standby:                          ; STANDBY column: the lamp comes on, red
        ld a,(hl)
        inc hl
        ld (cuecol),a
        push hl
        ld hl,500
        xor a
        ld b,8
        call tone1
        pop hl
        jp next
op_cue:                              ; CUE: green. It's us
        ld a,1
        ld (cueon),a
        xor a
        ld (got),a
        ld (boon),a
        ld (ovt),a
        ld a,(cuecol)
        ld (lightm),a
        push hl
        ld hl,t_cue
        call tune
        pop hl
        jp next
op_end:                              ; ENDCUE where to go if nobody saw a ghost
        ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        push hl
        push de
        xor a
        ld (cueon),a
        ld (cuecol),a
        ld a,120
        ld (grace),a
        ld a,255
        ld (lightm),a
        ld a,(got)
        cp 60
        jr c,oe1
        ld hl,t_save
        call tune
        pop de
        pop hl
        jp next
oe1:    ld hl,leaving
        inc (hl)
        inc (hl)
        ld hl,t_wah
        call tune
        pop hl
        pop de
        jp next
op_jump:
        ld e,(hl)
        inc hl
        ld d,(hl)
        ex de,hl
        jp next
op_curt:                             ; CURTAIN 1 up, 2 down
        ld a,(hl)
        inc hl
        ld (curt),a
        dec a
        ld b,16
        jr z,ocu
        ld b,2
ocu:    ld a,b
        ld (curr),a
        ld a,(curt)
        ld (palreq),a
        xor a                        ; whatever they were wondering, it's over
        ld (doubt),a
        jp done
op_light:
        ld a,(hl)
        inc hl
        ld (lightm),a
        jp next
op_play:
        ld a,(hl)
        inc hl
        ld (playing),a
        jp next
op_tune:
        ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        push hl
        ex de,hl
        call tune
        pop hl
        jp next
op_howl:
        push hl
        ld hl,420
        ld a,-5
        ld b,50
        call tone1
        pop hl
        jp next
op_moon:
        ld a,1
        ld (mstate),a
        ld a,108
        ld (my),a
        jp next
op_button:
        ld a,(padnew)
        and $30
        ret z
        call random
        jp next
op_again:
        ld a,1
        ld (retry),a
        jp newgame
count:  ld hl,seats
        ld b,16
        ld c,0
cn1:    ld a,(hl)
        inc hl
        dec a
        jr nz,cn2
        inc c
cn2:    djnz cn1
        ld a,c
        ret
op_result:
        push hl                      ; let everyone in or out first
        ld hl,leaving
        ld a,(joining)
        or (hl)
        ld hl,lv
        or (hl)
        ld hl,lv+4
        or (hl)
        pop hl
        ret nz
        push hl
        call count
        ld (stayed),a
        ld hl,v_full
        cp 16
        jr z,or1
        ld hl,v_good
        cp 11
        jr nc,or1
        ld hl,v_poor
        cp 5
        jr nc,or1
        ld hl,v_bad
or1:    push hl                      ; "nn OF 16 SEATS FILLED."
        ld hl,numtxt
        ld de,$c000
        ld bc,numend-numtxt
        ldir
        push de
        ld a,(stayed)
        ld b,' '
        cp 10
        jr c,or2
        sub 10
        ld b,'1'
or2:    add a,'0'
        ld ($c001),a
        ld a,b
        ld ($c000),a
        pop de
        pop hl
or3:    ld a,(hl)
        ld (de),a
        inc hl
        inc de
        or a
        jr nz,or3
        ld a,2
        ld (speaker),a
        ld hl,$c000
        call say
        pop hl
        ld a,10
        ld (scwait),a
        jp done
numtxt: db "00 OF 16 SEATS FILLED.|"
numend:

; ------------------------------------------------------------------ sound
; tone1: HL = period, A = change each frame, B = frames
tone1:  ld (c1per),hl
        ld (c1d),a
        ld a,b
        ld (c1t),a
        ret
; noise: A = frames, B = 0 crash 1 gasp 2 applause
noise:  ld (nzt),a
        ld a,b
        ld (nzk),a
        ld a,$e5
        dec b
        dec b
        jr z,nz1
        ld a,$e6
        inc b
        inc b
        jr z,nz1
        ld a,$e4
nz1:    out (PSG),a
        ret
tune:   ld (mus),hl
        ld a,1
        ld (must),a
        ret
hush:   ld a,$9f
        out (PSG),a
        ld a,$bf
        out (PSG),a
        ld a,$df
        out (PSG),a
        ld a,$ff
        out (PSG),a
        ret
setper: ; HL = period, C = channel bits
        ld a,l
        and 15
        or c
        out (PSG),a
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld a,h
        and 63
        out (PSG),a
        ret
sound:  ; voices
        ld a,(c0t)
        or a
        jr z,so1
        dec a
        ld (c0t),a
        jr nz,so0
        ld a,$9f
        out (PSG),a
        jr so1
so0:    add a,a
        ld b,a
        ld a,$9d
        sub b
        out (PSG),a
        ld hl,(c0per)
        ld c,$80
        call setper
so1:    ; effects
        ld a,(c1t)
        or a
        jr z,so3
        dec a
        ld (c1t),a
        jr nz,so2
        ld a,$bf
        out (PSG),a
        jr so3
so2:    cp 11
        jr c,so2a
        ld a,11
so2a:   ld b,a
        ld a,$be
        sub b
        out (PSG),a
        ld hl,(c1per)
        push hl
        ld c,$a0
        call setper
        pop hl
        ld a,(c1d)
        ld e,a
        rla
        sbc a,a
        ld d,a
        add hl,de
        ld (c1per),hl
so3:    ; noise
        ld a,(nzt)
        or a
        jr z,so5
        dec a
        ld (nzt),a
        ld b,a
        ld a,$ff
        jr z,so4
        ld a,(nzk)
        cp 2
        ld a,b
        jr nz,so3a
        call random                  ; hands don't keep time
        and 7
        ld c,a
        ld a,b
        srl a
        srl a
        sub c
        jr nc,so3a
        xor a
so3a:   srl a
        cp 13
        jr c,so3b
        ld a,13
so3b:   ld b,a
        ld a,$ff
        sub b
so4:    out (PSG),a
so5:    ; tunes
        ld a,(must)
        or a
        ret z
        dec a
        ld (must),a
        jr z,so6
        cp 7
        ret nc
        ld b,a
        ld a,$de
        sub b
        out (PSG),a
        ret
so6:    ld hl,(mus)
        ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        ld a,d
        or e
        jr nz,so7
        ld a,$df
        out (PSG),a
        ret
so7:    ld a,(hl)
        inc hl
        ld (must),a
        ld (mus),hl
        ld a,$d4
        out (PSG),a
        ex de,hl
        ld c,$c0
        jp setper
; period, frames
t_open: dw 285
        db 10
        dw 214
        db 10
        dw 170
        db 10
        dw 143
        db 20
        dw 170
        db 10
        dw 143
        db 34
        dw 0
t_save: dw 170
        db 6
        dw 143
        db 6
        dw 107
        db 16
        dw 0
t_cue:  dw 340
        db 8
        dw 320
        db 8
        dw 340
        db 8
        dw 269
        db 26
        dw 0
t_wah:  dw 226
        db 16
        dw 240
        db 16
        dw 254
        db 16
        dw 285
        db 44
        dw 0
t_end:  dw 143
        db 10
        dw 143
        db 10
        dw 127
        db 10
        dw 113
        db 10
        dw 107
        db 40
        dw 0

; ------------------------------------------------------------------ THE DREADFUL MOAT, a play
SAY     equ 0
WAIT    equ 1
WALK    equ 2
STANDBY equ 3
CUE     equ 4
JUMP    equ 5
CURTAIN equ 6
LIGHT   equ 7
TEXT    equ 8
ENDCUE  equ 9
RESULT  equ 10
BUTTON  equ 11
AGAIN   equ 12
PLAY    equ 13
TUNE    equ 14
HOWL    equ 15
MOON    equ 16
MAUD    equ 0
GUY     equ 1

script:
        db TEXT
        dw x_1
        db BUTTON
        db TEXT
        dw x_2
        db BUTTON
        db TEXT
        dw x_3
        db BUTTON
        db TUNE
        dw t_open
        db CURTAIN,1
        db PLAY,1,LIGHT,255
        db SAY,MAUD
        dw x_4
        db STANDBY,11
        db SAY,MAUD
        dw x_5
        db SAY,MAUD
        dw x_6
; the first appearance
        db CUE
        db SAY,MAUD
        dw x_7
        db WAIT,60
        db SAY,MAUD
        dw x_8
        db WAIT,40
        db ENDCUE
        dw b_1
        db SAY,MAUD
        dw x_9
        db JUMP
        dw s_2
b_1:    db SAY,MAUD
        dw x_10
; the second, behind Guy
s_2:    db WALK,GUY,150
        db SAY,GUY
        dw x_11
        db STANDBY,21
        db SAY,MAUD
        dw x_12
        db SAY,GUY
        dw x_13
        db SAY,GUY
        dw x_14
        db CUE
        db SAY,GUY
        dw x_15
        db WAIT,50
        db SAY,MAUD
        dw x_16
        db WAIT,50
        db ENDCUE
        dw b_2
        db SAY,GUY
        dw x_17
        db JUMP
        dw s_3
b_2:    db SAY,GUY
        dw x_18
; the third: back the way we came, and not long to get there
s_3:    db STANDBY,10
        db WALK,MAUD,64
        db SAY,MAUD
        dw x_19
        db LIGHT,254,WAIT,40
        db SAY,GUY
        dw x_20
        db CUE
        db SAY,MAUD
        dw x_21
        db WAIT,90
        db ENDCUE
        dw b_3
        db SAY,MAUD
        dw x_22
        db JUMP
        dw s_4
b_3:    db SAY,MAUD
        dw x_23
; the big finish, in front of the moon
s_4:    db MOON
        db WALK,MAUD,88,WALK,GUY,152
        db STANDBY,15
        db SAY,GUY
        dw x_24
        db HOWL
        db SAY,GUY
        dw x_25
        db SAY,MAUD
        dw x_26
        db CUE
        db SAY,GUY
        dw x_27
        db WAIT,70
        db SAY,MAUD
        dw x_28
        db WAIT,80
        db ENDCUE
        dw b_4
        db SAY,GUY
        dw x_29
        db JUMP
        dw script_end
b_4:    db SAY,GUY
        dw x_30
script_end:
        db PLAY,0
        db TUNE
        dw t_end
        db CURTAIN,2
        db WAIT,10
        db RESULT
        db WAIT,30
        db BUTTON
        db AGAIN

x_1:    db "THIS PLAY NEEDS A GHOST. YOU|ARE ONE. DON'T TELL ANYBODY.",0
x_2:    db "GREEN LAMP: BE SEEN, AND FLY!|RED LAMP: STAY OUT OF SIGHT.",0
x_3:    db "IF THEY WONDER HOW YOU FLY,|LAND. (1) SHOES   (2) BOO",0
x_4:    db "MAUD: ALAS! I AM ALONE|IN MY CASTLE.",0
x_5:    db "MAUD: THEY SAY A GHOST|WALKS HERE AT NIGHT.",0
x_6:    db "MAUD: IT GENERALLY APPEARS|AT ABOUT... NOW.",0
x_7:    db "MAUD: EEK! A GHOST!|WHAT A REALISTIC SHEET.",0
x_8:    db "MAUD: SPIRIT! WHAT DO|YOU WANT OF ME?",0
x_9:    db "MAUD: IT WANTS A BISCUIT.|I COULD TELL.",0
x_10:   db "MAUD: ANY MINUTE NOW.|IT'S A VERY SHY GHOST.",0
x_11:   db "GUY: MAUD! IT IS I,|SIR GUY THE SUDDEN!",0
x_12:   db "MAUD: SIR GUY! THE GHOST!|IS IT BEHIND YOU?",0
x_13:   db "GUY: THERE IS NO GHOST.|I'D HAVE NOTICED.",0
x_14:   db "GUY: LOOK, I SHALL|TURN ROUND. SLOWLY.",0
x_15:   db "GUY: AAARGH!|...THEY'RE GOOD, AREN'T THEY?",0
x_16:   db "MAUD: I CAN'T EVEN|SEE THE WIRES.",0
x_17:   db "GUY: IT'S GONE.|I FRIGHTENED IT OFF.",0
x_18:   db "GUY: AS I SAID. NO GHOST.|NONE WHATSOEVER. SORRY.",0
x_19:   db "MAUD: IT'S COMING BACK!|I'LL HIDE BY MY CASTLE!",0
x_20:   db "GUY: GOOD PLAN. IT'LL|NEVER LOOK THERE.",0
x_21:   db "MAUD: IT LOOKED HERE!|IT LOOKED HERE!",0
x_22:   db "MAUD: I'M MOVING.|THIS CASTLE'S HAUNTED.",0
x_23:   db "MAUD: IT DIDN'T LOOK HERE.|WE HAD AN AGREEMENT.",0
x_24:   db "GUY: MAUD! BENEATH THIS|RISING MOON...",0
x_25:   db "GUY: ...WILL YOU|MARRY ME?",0
x_26:   db "MAUD: YES! UNLESS|ANYBODY OBJECTS.",0
x_27:   db "GUY: OH, COME ON.",0
x_28:   db "MAUD: IT'S ONLY JEALOUS.|IT'S GOT NO LEGS.",0
x_29:   db "GUY: THE END! A BIG HAND|FOR THE GHOST, WHOEVER IT IS!",0
x_30:   db "GUY: NOBODY? THE END, THEN.|PLEASE CLAP.",0
v_full: db "A FULL HOUSE! TAKE A BOW.",0
v_good: db "THEY WANT YOU TOMORROW.",0
v_poor: db "THEY'RE TRYING A JUGGLER.",0
v_bad:  db "THEY'VE SENT FOR A PRIEST.",0
blankcell: dw $0800+GLYPH_SPACE
vregs:  db $04,$a2,$ff,$ff,$ff,$ff,$ff,$01,0,0,$ff

        include "build/house.inc"
; The converter keeps one copy of a tile that's drawn twice, so a picture's tiles
; needn't be in a row. These tables turn a letter or a sprite into its tile.
glyphs:                              ; from space to underscore; spaces for letters we don't have
        db GLYPH_SPACE,GLYPH_U0021,GLYPH_SPACE,GLYPH_SPACE,GLYPH_SPACE,GLYPH_SPACE,GLYPH_SPACE,GLYPH_U0027
        db GLYPH_U0028,GLYPH_U0029,GLYPH_U002A,GLYPH_SPACE,GLYPH_U002C,GLYPH_U002D,GLYPH_U002E,GLYPH_SPACE
        db GLYPH_0,GLYPH_1,GLYPH_2,GLYPH_3,GLYPH_4,GLYPH_5,GLYPH_6,GLYPH_7
        db GLYPH_8,GLYPH_9,GLYPH_U003A,GLYPH_SPACE,GLYPH_SPACE,GLYPH_SPACE,GLYPH_SPACE,GLYPH_U003F
        db GLYPH_SPACE,GLYPH_A,GLYPH_B,GLYPH_C,GLYPH_D,GLYPH_E,GLYPH_F,GLYPH_G
        db GLYPH_H,GLYPH_I,GLYPH_J,GLYPH_K,GLYPH_L,GLYPH_M,GLYPH_N,GLYPH_O
        db GLYPH_P,GLYPH_Q,GLYPH_R,GLYPH_S,GLYPH_T,GLYPH_U,GLYPH_V,GLYPH_W
        db GLYPH_X,GLYPH_Y,GLYPH_Z,GLYPH_SPACE,GLYPH_SPACE,GLYPH_SPACE,GLYPH_SPACE,GLYPH_SPACE
spr_tiles:                           ; each picture's 8x16 columns, left to right then down
        db SPRITE_GHOST_0,SPRITE_GHOST_1,SPRITE_GHOST_2,SPRITE_GHOST_3
        db SPRITE_SHOCK_0,SPRITE_SHOCK_1,SPRITE_SHOCK_2,SPRITE_SHOCK_3
        db SPRITE_DROP_0,SPRITE_DROP_1
        db SPRITE_BOO_0,SPRITE_BOO_1
        db SPRITE_SHOES_0,SPRITE_SHOES_1,SPRITE_SHOES_2,SPRITE_SHOES_3
        db SPRITE_MAUD_0,SPRITE_MAUD_1,SPRITE_MAUD_2,SPRITE_MAUD_3
        db SPRITE_MAUD_4,SPRITE_MAUD_5,SPRITE_MAUD_6,SPRITE_MAUD_7
        db SPRITE_MAUD_8,SPRITE_MAUD_9,SPRITE_MAUD_10,SPRITE_MAUD_11
        db SPRITE_MAUD_12,SPRITE_MAUD_13,SPRITE_MAUD_14,SPRITE_MAUD_15
        db SPRITE_GUY_0,SPRITE_GUY_1,SPRITE_GUY_2,SPRITE_GUY_3
        db SPRITE_GUY_4,SPRITE_GUY_5,SPRITE_GUY_6,SPRITE_GUY_7
        db SPRITE_GUY_8,SPRITE_GUY_9,SPRITE_GUY_10,SPRITE_GUY_11
        db SPRITE_GUY_12,SPRITE_GUY_13,SPRITE_GUY_14,SPRITE_GUY_15
        db SPRITE_LAMP_0,SPRITE_LAMP_1,SPRITE_LAMP_2,SPRITE_LAMP_3
        db SPRITE_LAMP_4,SPRITE_LAMP_5
        db SPRITE_HINT_0,SPRITE_HINT_1
        db SPRITE_SPOT_0,SPRITE_SPOT_1
        db SPRITE_WHAT_0
        db SPRITE_MOON_0,SPRITE_MOON_1,SPRITE_MOON_2,SPRITE_MOON_3
        db SPRITE_MOON_4,SPRITE_MOON_5
        db SPRITE_LEAVE_0,SPRITE_LEAVE_1
; where each picture starts in spr_tiles
SP_GHOST equ 0
SP_SHOCK equ 4
SP_DROP  equ 8
SP_BOO   equ 10
SP_SHOES equ 12
SP_MAUD  equ 16
SP_GUY   equ 32
SP_LAMP  equ 48
SP_HINT  equ 54
SP_SPOT  equ 56
SP_WHAT  equ 58
SP_MOON  equ 59
SP_LEAVE equ 65
pal_dim:   incbin "build/house.pal"  ; bg0, then bg1
pal_lit    equ pal_dim+16
m_stage:   incbin "build/stage.nam"
m_curtain: incbin "build/curtain.nam"
m_heads:   incbin "build/heads.blk"
tiles:     incbin "build/house.chr"
