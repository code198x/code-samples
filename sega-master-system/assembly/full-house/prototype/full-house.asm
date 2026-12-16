; FULL HOUSE: prototype, one scene. Sega Master System, PasmoNext syntax.
; The one idea: every cell of the picture carries two bits that are also the rules.
;   bit 3 of its high byte picks the bright palette: the cell is in the light.
;   bit 4 puts it in front of the sprites: the cell is cover.
; The ghost is seen when part of it is in the light and not behind cover.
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
seenn   equ VARS+13          ; frames in plain sight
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
tcol0   equ VARS+30
fstate  equ VARS+31          ; wall, moon, sword: 0 fine 1 wrong 2 saved 3 failed
prog    equ VARS+34
walldn  equ VARS+35
lean    equ VARS+36
mstate  equ VARS+37          ; 0 hidden 1 rising 2 waiting 3 up 4 falling 5 gone
my      equ VARS+38
swst    equ VARS+39          ; 0 lying 1 carried 2 with Guy 3 in his hand
swx     equ VARS+40
swy     equ VARS+41
actor   equ VARS+42          ; per actor: x, target x, scared, pose (4 bytes each)
leaving equ VARS+50
seats   equ VARS+51          ; 16 bytes, 1 = someone in it
lv      equ VARS+67          ; two leavers: on, x, direction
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
everseen equ VARS+95
bcol    equ VARS+96
brow    equ VARS+97
bw      equ VARS+98
bh      equ VARS+99
tmp     equ VARS+100
retry   equ VARS+101
saves   equ VARS+102
VARLEN  equ 110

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
        ld hl,tiles_lo
        ld bc,TLO
        call vcopy
        ld de,$6000
        ld hl,tiles_hi
        ld bc,THI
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
nsea:   ld (hl),1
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
        ld hl,$7000
        ld (gx),hl
        ld hl,$1800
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
        ld a,224
        ld (swx),a
        ld a,FLOORY
        ld (swy),a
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
        ld (holding),a
        call script_step
        call typer
        call curtain_step
        ld a,(playing)
        or a
        jr z,mnog
        call ghost
        call faults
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
        ld b,0
        bit 2,a
        jr z,gh1
        ld b,-32
gh1:    bit 3,a
        jr z,gh2
        ld b,32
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
gh4:    ld hl,gvy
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
gh8:    ; boo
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
        ld a,150
        ld (ovt),a
        ld a,(ix+0)
        add a,8
        srl a
        srl a
        srl a
        ld (ovc),a
        pop bc
        ret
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
        cp 4
        jr c,ea2
        ld a,4
        jr ea2
ea1:    cp -4
        jr nc,ea2
        ld a,-4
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
seen:   ld de,$0303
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
        ld hl,seenn
        ld a,(hl)
        or a
        ret z
        jp m,sn0
        dec (hl)
        ret
sn0:    inc (hl)
        ret
sn1:    ld a,6
        ld (shock),a
        ld hl,seenn
        inc (hl)
        ld a,(hl)
        bit 7,a                      ; still getting over the last gasp
        ret nz
        cp 16
        ret c
        ld (hl),-30
    ld a,1
        ld (everseen),a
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

; ------------------------------------------------------------------ things that go wrong
faults: ld a,(boot)                  ; booing hands are busy
        cp 50
        jr nc,fl0
        ld a,(pad)
        and $10
        jr z,fl0
        ld a,1
        ld (holding),a
fl0:
; the sword
        ld a,(swst)
        cp 2
        jp nc,fwall
        or a
        jp nz,fsc
        ; lying or falling
        ld a,(swy)
        cp FLOORY
        jr nc,fsg
        add a,3
        cp FLOORY
        jr c,fsf
        ld a,FLOORY
fsf:    ld (swy),a
        cp FLOORY
        jr nz,fsg
        ld hl,120                    ; it lands
        ld a,3
        ld b,10
        call tone1
fsg:    ; does Guy notice it at his feet?
        ld a,(swy)
        cp FLOORY
        jr nz,fsp
        ld a,(actor+4)
        cp 240
        jr nc,fsp
        ld hl,ACT1+4                 ; he never looks down while he's walking
        cp (hl)
        jr nz,fsp
        ld hl,swx
        sub (hl)
        jr nc,fs1
        neg
fs1:    cp 26
        jr nc,fsp
        ld a,2
        ld (swst),a
        ld hl,t_save
        call tune
        ld hl,fstate+2
        ld a,(hl)
        cp 1
        jr nz,fwall
        ld (hl),2
        jr fwall
fsp:    ld a,(padnew)                ; pick it up
        and $10
        jr z,fwall
        ld a,(gx+1)
        ld hl,swx
        sub (hl)
        jr nc,fs2
        neg
fs2:    cp 18
        jr nc,fwall
        ld a,(gy+1)
        ld hl,swy
        sub (hl)
        jr nc,fs3
        neg
fs3:    cp 18
        jr nc,fwall
        ld a,1
        ld (swst),a
        ld hl,90
        ld a,-2
        ld b,8
        call tone1
fsc:    ld a,(gx+1)
        ld (swx),a
        ld a,(gy+1)
        add a,2
        ld (swy),a
        ld a,(holding)
        or a
        jr nz,fsk
        ld (swst),a
fsk:    jp fmoon                     ; hands full
; the wall
fwall:  ld a,(fstate)
        cp 1
        jr nz,fmoon
        ld a,(holding)
        or a
        jr z,fwo
        ld a,(gx+1)
        cp 56
        jr nc,fwo
        ld a,(gy+1)
        cp 44
        jr c,fwo
        ; holding it up: it stands still while we do
        ld a,(lean)
        or a
        call nz,wall_up
        ld hl,prog
        inc (hl)
        ld a,(hl)
        and 15
        jr nz,fwk
        push hl
        ld hl,300                    ; tok
        ld a,40
        ld b,4
        call tone1
        pop hl
fwk:    ld a,(hl)
        cp 100
        jr c,fmoon
        ld a,2
        ld (fstate),a
        ld hl,t_save
        call tune
        jr fmoon
fwo:    ld a,(frame)
        and 15
        jr nz,fmoon
        call qused
        cp 80
        jr nc,fmoon
        ld a,(lean)
        or a
        jr nz,fwu
        inc a
        ld (lean),a
        ld hl,w_lean
        call wallblit
        ld hl,620
        ld a,6
        ld b,8
        call tone1
        jr fmoon
fwu:    call wall_up
; the moon
fmoon:  ld a,(mstate)
        or a
        ret z
        cp 1
        jr nz,fm2
        ld a,(frame)                 ; rising on its rope
        and 1
        ret nz
        ld hl,my
        dec (hl)
        ld a,(hl)
        cp 66
        ret nz
        ld a,2
        ld (mstate),a
        ret
fm2:    cp 2
        jr nz,fm4
        ld a,(fstate+1)
        cp 1
        ret nz
        ld a,(holding)
        or a
        ret z
        ld a,(swst)
        cp 1
        ret z
        ld a,(gx+1)
        sub 116
        jr nc,fm5
        neg
fm5:    cp 24
        ret nc
        ld a,(my)
        add a,4
        ld b,a
        ld a,(gy+1)
        sub b
        jr nc,fm6
        neg
fm6:    cp 26
        ret nc
        ld a,(frame)
        and 1
        ret nz
        ld hl,my
        dec (hl)
        ld a,(gy+1)                  ; we go up with it
        dec a
        ld (gy+1),a
        ld a,(hl)
        and 7
        jr nz,fm7
        push hl
        ld h,0
        ld l,(hl)
        add hl,hl
        ld a,-3
        ld b,5
        call tone1
        pop hl
fm7:    ld a,(hl)
        cp 18
        ret nz
        ld a,3
        ld (mstate),a
        ld a,2
        ld (fstate+1),a
        ld hl,t_save
        jp tune
fm4:    cp 4
        ret nz
        ld hl,my
        ld a,(hl)
        add a,4
        ld (hl),a
        cp 112
        ret c
        ld a,5
        ld (mstate),a
        ld a,30
        ld b,0
        jp noise
wall_up:
        xor a
        ld (lean),a
        ld hl,w_up
wallblit:
        ld a,1
        ld (bcol),a
        ld a,6
        ld (brow),a
        ld a,9
        ld (bw),a
        ld a,11
        ld (bh),a
        jp blit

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
; spr: D = x, E = y, A = tile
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
        ld (hl),a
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
; meta: D = x, E = y, A = first tile, B = columns, C = 16-line rows
meta:   push bc
        push de
mt1:    push de
        push bc
mt2:    call spr
        add a,2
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
mt5:    add a,2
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
        ld a,(holding)
        or a
        ld c,SP_HOLD
        jr nz,dp3
        ld c,SP_GHOST
dp2:    ld a,(frame)
        and 16
        jr z,dp3
        ld a,c
        add a,4
        ld c,a
dp3:    ld a,c
        ld bc,$0201
        call meta
        ; the sword
        ld a,(swst)
        cp 2
        jr nc,dp4
        ld a,(swx)
        ld d,a
        ld a,(swy)
        ld e,a
        ld a,SP_SWORD
        ld bc,$0201
        call meta
dp4:    ; Maud
        ld ix,actor
        ld c,0
        call pose
        add a,a
        add a,a
        add a,a
        add a,SP_MAUD
        call drawact
        ld ix,actor+4
        ld c,1
        call pose
        add a,a
        add a,a
        add a,a
        add a,SP_GUY
        call drawact
        ; marks over whatever is wrong
        ld a,(frame)
        and 8
        jr z,dp7
        ld a,(fstate)
        cp 1
        ld de,$2420
        call z,mark
        ld a,(fstate+1)
        cp 1
        jr nz,dp5
        ld a,(my)
        sub 18
        ld e,a
        ld d,120
        call mark
dp5:    ld a,(fstate+2)
        cp 1
        jr nz,dp7
        ld a,(swst)
        or a
        jr nz,dp7
        ld a,(swx)
        add a,4
        ld d,a
        ld a,(swy)
        sub 12
        ld e,a
        call mark
dp7:    ; the moon last, so it goes behind everyone
        ld a,(mstate)
        or a
        ret z
        cp 5
        ret z
        ld a,(my)
        ld e,a
        ld a,(fstate+1)
        cp 1
        ld d,112
        jr nz,dp8
        ld a,(mstate)
        cp 2
        jr nz,dp8
        ld a,(frame)
        rrca
        rrca
        and 1
        add a,d
        ld d,a
dp8:    ld a,SP_MOON
        ld bc,$0302
        jp meta
mark:   ld a,SP_BANG
        jp spr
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
; which picture? C = actor number. 0 still 1 talking 2 walking 3 frightened 4+ posed
pose:   ld a,(ix+2)
        or a
        ld a,3
        ret nz
        ld a,(ix+3)
        or a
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
; people who have had enough get up one at a time
leavers:
        ld a,(leaving)
        or a
        jr z,le2
        ld a,(frame)
        and 15
        jr nz,le2
        ld ix,lv
        ld a,(ix+0)
        or a
        jr z,le1
        ld ix,lv+3
        ld a,(ix+0)
        or a
        jr nz,le2
le1:    ld hl,leaving
        dec (hl)
        call random
        and 15
        ld c,a
        ld b,16
lef:    ld hl,seats
        ld a,c
        add a,l
        ld l,a
        ld a,(hl)
        or a
        jr nz,leg
        inc c
        ld a,c
        and 15
        ld c,a
        djnz lef
        xor a                        ; nobody left to leave
        ld (leaving),a
        jr le2
leg:    ld (hl),0
        ld a,c
        add a,a
        add a,a
        add a,a
        add a,a
        ld (ix+1),a
        ld (ix+0),1
        ld b,2
        cp 128
        jr nc,leh
        ld b,-2
leh:    ld (ix+2),b
        ld a,c
        call onehead
        ld hl,420
        ld a,12
        ld b,12
        call tone1
le2:    ld ix,lv
        call lem
        ld ix,lv+3
lem:    ld a,(ix+0)
        or a
        ret z
        ld a,(ix+1)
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
        or a
        ld hl,m_heads+64
        jr z,oh1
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
        ld b,8
        jr z,ty3
        add a,FONT
        ld c,a
        jr ty4
ty3:    ld c,1
ty4:    ld hl,(tpos)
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
optab:  dw op_say,op_wait,op_walk,op_fault,op_check,op_jump,op_curt,op_light,op_text,op_pose,op_result,op_button,op_again,op_play,op_tune,op_howl,op_gone,op_moon,op_join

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
op_fault:
        ld a,(hl)
        inc hl
        push hl
        or a
        jr nz,of1
        ld a,(walldn)                ; nothing left to wobble
        or a
        jr nz,ofx
        ld (prog),a
        inc a
        ld (fstate),a
        jr ofx
of1:    dec a
        jr nz,of2
        ld a,(mstate)
        cp 5
        jr z,ofx
        cp 3
        jr nz,of1a
        ld a,66                      ; it slips back down
        ld (my),a
        ld hl,200
        ld a,12
        ld b,30
        call tone1
of1a:   ld a,2
        ld (mstate),a
        ld a,1
        ld (fstate+1),a
        jr ofx
of2:    ld a,(swst)
        cp 2
        ld a,2
        jr nc,of3
        dec a
of3:    ld (fstate+2),a
ofx:    pop hl
        jp next
op_check:                            ; CHECK fault,where to go if it wasn't fixed
        ld a,(hl)
        inc hl
        ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        push hl
        push de
        ld c,a
        ld b,0
        ld hl,fstate
        add hl,bc
        ld a,(hl)
        cp 2
        jr nz,oc1
        ld (hl),0
        pop de
        ld hl,saves
        inc (hl)
        ld a,100
        ld (clapt),a
        ld a,80
        ld b,2
        call noise
        pop hl
        jp next
oc1:    ld (hl),3
        ld hl,leaving
        inc (hl)
        inc (hl)
        inc (hl)
        ld a,110
        ld (ovt),a
        ld a,c
        or a
        jr nz,oc2
        ld a,1
        ld (walldn),a
        ld hl,w_down
        call wallblit
        ld a,4
        ld (ovc),a
        ld a,40
        ld b,0
        call noise
        jr ocx
oc2:    dec a
        jr nz,oc3
        ld a,4
        ld (mstate),a
        ld a,15
        ld (ovc),a
        ld hl,120
        ld a,10
        ld b,30
        call tone1
        jr ocx
oc3:    xor a
        ld (ovt),a
ocx:    ld hl,t_wah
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
        jp done
op_light:
        ld a,(hl)
        inc hl
        ld (lightm),a
        jp next
op_pose:
        ld a,(hl)
        inc hl
        ld (actor+7),a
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
op_gone:                             ; GONE 0 wall/1 moon, where
        ld a,(hl)
        inc hl
        ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        or a
        jr nz,og1
        ld a,(walldn)
        or a
        jp z,next
        ex de,hl
        jp next
og1:    ld a,(mstate)
        cp 5
        jp nz,next
        ex de,hl
        jp next
op_moon:
        ld a,1
        ld (mstate),a
        ld a,108
        ld (my),a
        jp next
op_join:                             ; people come in off the street after a good bit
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
        xor a
cn1:    add a,(hl)
        inc hl
        djnz cn1
        ret
op_result:
        ld a,(leaving)               ; let the last ones out first
        or a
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
or1:    push hl
        ; "nn OF 16 STAYED"
        ld hl,numtxt
        ld de,$c000
        ld bc,24
        ldir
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
        pop hl
        ld de,$c013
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
numtxt: db "00 OF 16 STAYED.  |     "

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

; ------------------------------------------------------------------ THE DREADFUL MOON, a play
SAY     equ 0
WAIT    equ 1
WALK    equ 2
FAULT   equ 3
CHECK   equ 4
JUMP    equ 5
CURTAIN equ 6
LIGHT   equ 7
TEXT    equ 8
POSE    equ 9
RESULT  equ 10
BUTTON  equ 11
AGAIN   equ 12
PLAY    equ 13
TUNE    equ 14
HOWL    equ 15
GONE    equ 16
MOON    equ 17
MAUD    equ 0
GUY     equ 1
WALL    equ 0
MOONF   equ 1
SWORD   equ 2

script:
        db TEXT
        dw x_1
        db BUTTON
        db TEXT
        dw x_2
        db BUTTON
        db TUNE
        dw t_open
        db CURTAIN,1
        db PLAY,1,LIGHT,255
        db SAY,MAUD
        dw x_3
        db SAY,MAUD
        dw x_4
        db FAULT,WALL
        db SAY,MAUD
        dw x_5
        db WAIT,40
        db SAY,MAUD
        dw x_6
        db WAIT,10
        db CHECK,WALL
        dw b_1
        db SAY,MAUD
        dw x_7
        db JUMP
        dw s_2
b_1:    db SAY,MAUD
        dw x_8
s_2:    db WALK,GUY,160
        db SAY,GUY
        dw x_9
        db SAY,GUY
        dw x_10
        db MOON
        db SAY,GUY
        dw x_11
        db FAULT,MOONF
        db SAY,MAUD
        dw x_12
        db LIGHT,254,WAIT,40
        db SAY,GUY
        dw x_13
        db LIGHT,254,WAIT,30
        db CHECK,MOONF
        dw b_2
        db SAY,MAUD
        dw x_14
        db JUMP
        dw s_3
b_2:    db SAY,MAUD
        dw x_15
s_3:    db HOWL
        db WAIT,15
        db SAY,MAUD
        dw x_16
        db FAULT,SWORD
        db SAY,GUY
        dw x_17
        db SAY,GUY
        dw x_18
        db WAIT,10
        db SAY,MAUD
        dw x_19
        db LIGHT,254,WAIT,70
        db SAY,GUY
        dw x_20
        db WAIT,15
        db CHECK,SWORD
        dw b_3
        db POSE,4
        db SAY,GUY
        dw x_21
        db JUMP
        dw s_4
b_3:    db POSE,5
        db SAY,GUY
        dw x_22
        db SAY,MAUD
        dw x_23
s_4:    db WAIT,15
        db POSE,0
        db SAY,GUY
        dw x_24
        db WALK,GUY,128
        db WALK,MAUD,96
        ; the big finish: whatever is still standing goes wrong together
        db FAULT,WALL
        db FAULT,MOONF
        db SAY,GUY
        dw x_25
        db LIGHT,254,WAIT,50
        db SAY,MAUD
        dw x_26
        db LIGHT,254,WAIT,60
        db SAY,GUY
        dw x_27
        db WAIT,20
        db GONE,0
        dw s_5
        db CHECK,WALL
        dw b_4
        db JUMP
        dw s_5
b_4:    db SAY,MAUD
        dw x_28
s_5:    db GONE,1
        dw s_6
        db CHECK,MOONF
        dw b_5
        db JUMP
        dw s_6
b_5:    db SAY,GUY
        dw x_29
s_6:    db SAY,MAUD
        dw x_30
        db WAIT,10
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

x_1:    db "THE PLAY TONIGHT IS TERRIBLE.|IF IT CLOSES, YOU'RE HOMELESS.",0
x_2:    db "SO HELP. BUT YOU'RE A GHOST.|(1) HOLD THINGS   (2) BOO",0
x_3:    db "MAUD: ALAS! I AM ALONE|IN MY CASTLE.",0
x_4:    db "MAUD: MY EXTREMELY|STURDY CASTLE.",0
x_5:    db "MAUD: THESE WALLS HAVE|STOOD A THOUSAND YEARS.",0
x_6:    db "MAUD: NOTHING COULD EVER,|EVER...",0
x_7:    db "MAUD: ...KNOCK THEM DOWN!",0
x_8:    db "MAUD: ...OH.|IT'S HAVING A LIE DOWN.",0
x_9:    db "GUY: MAUD! IT IS I,|SIR GUY THE SUDDEN!",0
x_10:   db "GUY: I HAVE RIDDEN ALL NIGHT.|MY HORSE IS... OUTSIDE.",0
x_11:   db "GUY: BUT SEE!|THE MOON IS RISING!",0
x_12:   db "MAUD: HOW IT CLIMBS!|HIGHER! AND HIGHER!",0
x_13:   db "GUY: SURELY IT CAN|GO NO HIGHER!",0
x_14:   db "MAUD: IT'S AS FULL|AS MY HEART.",0
x_15:   db "MAUD: AND NOW IT IS|MORNING. SUDDENLY.",0
x_16:   db "MAUD: A WOLF! QUICK,|SIR GUY! YOUR SWORD!",0
x_17:   db "GUY: FEAR NOT! MY SWORD|IS ALWAYS AT MY SIDE.",0
x_18:   db "GUY: I SHALL DRAW IT...|...NOW.",0
x_19:   db "MAUD: ANY MOMENT,|I'M SURE. ANY MOMENT.",0
x_20:   db "GUY: HERE IT COMES!|BEHOLD...",0
x_21:   db "GUY: ...EXCALIGUY!|BEGONE, WOLF!",0
x_22:   db "GUY: ...MY SPOON!|I'LL SOUP YOU, WOLF!",0
x_23:   db "MAUD: HE'S VERY|GOOD WITH SOUP.",0
x_24:   db "GUY: THE WOLF HAS FLED.|OFFSTAGE. TRUST ME.",0
x_25:   db "GUY: MAUD! BENEATH THIS|MOON, BY THIS WALL...",0
x_26:   db "MAUD: YES? GO ON.|BENEATH THE MOON. YES?",0
x_27:   db "GUY: ...MARRY ME!",0
x_28:   db "MAUD: WE'LL NEED|A NEW HOUSE.",0
x_29:   db "GUY: MIND THE MOON.",0
x_30:   db "MAUD: I WILL! THE END.|PLEASE CLAP.",0
v_full: db "|A FULL HOUSE! NOBODY LEFT.",0
v_good: db "|THEY'LL BE BACK TOMORROW.",0
v_poor: db "|THE ROOF WILL HAVE TO WAIT.",0
v_bad:  db "|THEY'RE KNOCKING IT DOWN.",0
blankcell: dw $0801
vregs:  db $04,$a2,$ff,$ff,$ff,$ff,$ff,$01,0,0,$ff

        include "art/art.inc"
m_stage:   incbin "art/stage.bin"
m_curtain: incbin "art/curtain.bin"
w_up:      incbin "art/wallup.bin"
w_lean:    incbin "art/walllean.bin"
w_down:    incbin "art/walldown.bin"
m_heads:   incbin "art/heads.bin"
tiles_lo:  incbin "art/tiles_lo.bin"
tiles_hi:  incbin "art/tiles_hi.bin"
        defs $7ff0-$,0
        db "TMR SEGA"
        db 0,0,0,0,0,0,0,$4c
