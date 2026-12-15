; =============================================================================
; SFX OVER MUSIC - NES stream driver
; Music and sound effects are both "streams" of note data. Each stream keeps
; its own position, timer and volume, and writes the register values it wants
; into a RAM shadow of the APU. sound_frame (in sound-frame.inc) decides the
; order; apu_flush copies the shadow to the APU once a frame.
;
; Channels owned: pulse 1, pulse 2 and triangle ($4000-$400B, $4015).
; Noise, DMC and the sweep units are left alone after sound_init.
; NTSC periods. Every routine changes A, Y and the flags; X is kept except
; where a routine says otherwise.
; =============================================================================

CH_PULSE1   = 0
CH_PULSE2   = 1
CH_TRIANGLE = 2
CHANNELS    = 3

STREAMS     = 4         ; streams 0-2 are music; the last one is the effect
SFX_STREAM  = 3

; Stream data bytes
REST        = $60       ; silence for the current length
LEN         = $80       ; LEN+n: later notes last n frames (n = 1-63)
VOL         = $C0       ; VOL+v: later notes start at volume v (0-15)
JUMP        = $FE       ; JUMP, lo, hi: carry on from another address
END         = $FF       ; the stream stops; its channel is free

.segment "ZEROPAGE"
snd_ptr:    .res 2      ; header or data pointer while a routine runs
snd_y:      .res 1      ; scratch: bytes read in this fetch

.segment "BSS"
; One byte per stream, indexed by stream number in X
st_active:  .res STREAMS    ; 0 = idle
st_channel: .res STREAMS    ; CH_* this stream writes
st_ptr_lo:  .res STREAMS    ; next data byte
st_ptr_hi:  .res STREAMS
st_wait:    .res STREAMS    ; frames until the next fetch
st_len:     .res STREAMS    ; frames per note (sticky)
st_inst:    .res STREAMS    ; register-0 value a note starts with
st_floor:   .res STREAMS    ; lowest volume the per-frame decay reaches
st_reg0:    .res STREAMS    ; this frame's duty/volume (triangle: linear)
st_lo:      .res STREAMS    ; this frame's period, low 8 bits
st_hi:      .res STREAMS    ; this frame's period, top 3 bits

; One byte per channel: what the APU will be given this frame
sh_reg0:    .res CHANNELS
sh_lo:      .res CHANNELS
sh_hi:      .res CHANNELS
last_hi:    .res CHANNELS   ; last value written to $4003/$4007/$400B

.segment "CODE"

; --- Once, after reset and before the first sound_frame --------------------
sound_init:
    lda #%00000111          ; pulse 1, pulse 2 and triangle on
    sta $4015
    lda #$08                ; sweep off, negate set: low notes are not muted
    sta $4001
    sta $4005
    ldx #STREAMS - 1
@streams:
    lda #0
    sta st_active,x
    dex
    bpl @streams
    ldx #CHANNELS - 1
@channels:
    lda #$FF                ; no period written yet: the first one always goes
    sta last_hi,x
    dex
    bpl @channels
    rts

; --- Start the song's three music streams -----------------------------------
; song_streams (in the song data) holds one header address per music stream.
music_start:
    ldx #0
@each:
    txa
    asl a
    tay
    lda song_streams,y
    sta snd_ptr
    lda song_streams + 1,y
    sta snd_ptr + 1
    jsr stream_start
    inx
    cpx #SFX_STREAM
    bne @each
    rts

; --- Start effect A on the effect stream ------------------------------------
; Call it between frames, not while sound_frame runs. A new effect replaces
; one that is still playing. Changes X.
sfx_play:
    asl a
    tay
    lda sfx_table,y
    sta snd_ptr
    lda sfx_table + 1,y
    sta snd_ptr + 1
    ldx #SFX_STREAM
    ; fall through

; --- Load the header at snd_ptr into stream X -------------------------------
; Header: channel, start register-0 value, decay floor, data address (word).
stream_start:
    lda #0
    sta st_active,x         ; idle while its fields change
    ldy #0
    lda (snd_ptr),y
    sta st_channel,x
    iny
    lda (snd_ptr),y
    sta st_inst,x
    and #$F0
    sta st_reg0,x           ; silent until the first note
    iny
    lda (snd_ptr),y
    sta st_floor,x
    iny
    lda (snd_ptr),y
    sta st_ptr_lo,x
    iny
    lda (snd_ptr),y
    sta st_ptr_hi,x
    lda #1
    sta st_wait,x           ; fetch on the next frame
    sta st_len,x
    sta st_active,x
    rts

; --- Advance stream X by one frame ------------------------------------------
stream_tick:
    dec st_wait,x
    beq @fetch
    lda st_reg0,x           ; between notes: fall one volume step a frame
    and #$0F
    cmp st_floor,x
    beq @done
    bcc @done
    dec st_reg0,x
@done:
    rts

@fetch:
    lda st_ptr_lo,x
    sta snd_ptr
    lda st_ptr_hi,x
    sta snd_ptr + 1
    ldy #0
@next:
    lda (snd_ptr),y
    iny
    cmp #END
    beq @end
    cmp #JUMP
    beq @jump
    cmp #VOL
    bcs @volume
    cmp #LEN
    bcs @length
    cmp #REST
    beq @rest
    sty snd_y               ; a note: look up its period
    tay
    lda period_lo,y
    sta st_lo,x
    lda period_hi,y
    sta st_hi,x
    lda st_inst,x           ; and start it at full volume
    sta st_reg0,x
    ldy snd_y
    jmp @hold
@rest:
    lda st_inst,x
    and #$F0
    sta st_reg0,x           ; volume 0; triangle: linear reload 0
@hold:
    tya                     ; step past the bytes read
    clc
    adc st_ptr_lo,x
    sta st_ptr_lo,x
    bcc @wait
    inc st_ptr_hi,x
@wait:
    lda st_len,x
    sta st_wait,x
    rts
@length:
    and #$3F
    sta st_len,x
    jmp @next
@volume:
    and #$0F
    sta snd_y
    lda st_inst,x
    and #$F0
    ora snd_y
    sta st_inst,x
    jmp @next
@jump:
    lda (snd_ptr),y
    pha
    iny
    lda (snd_ptr),y
    sta st_ptr_hi,x
    pla
    sta st_ptr_lo,x
    jmp @fetch
@end:
    lda #0
    sta st_active,x
    rts

; --- Put stream X's values in its channel's shadow --------------------------
stream_to_shadow:
    ldy st_channel,x
    lda st_reg0,x
    sta sh_reg0,y
    lda st_lo,x
    sta sh_lo,y
    lda st_hi,x
    sta sh_hi,y
    rts

; --- Switch every channel off in the shadow; streams then claim theirs ------
shadow_clear:
    lda #$30                ; pulse: constant volume 0, length halted
    sta sh_reg0 + CH_PULSE1
    sta sh_reg0 + CH_PULSE2
    lda #$80                ; triangle: linear reload 0
    sta sh_reg0 + CH_TRIANGLE
    rts

; --- Copy the shadow to the APU ---------------------------------------------
; Writing $4003/$4007 restarts a pulse's waveform, which clicks, so a high
; byte is written only when it changes.
apu_flush:
    lda sh_reg0 + CH_PULSE1
    sta $4000
    lda sh_lo + CH_PULSE1
    sta $4002
    lda sh_hi + CH_PULSE1
    cmp last_hi + CH_PULSE1
    beq @pulse2
    sta last_hi + CH_PULSE1
    sta $4003
@pulse2:
    lda sh_reg0 + CH_PULSE2
    sta $4004
    lda sh_lo + CH_PULSE2
    sta $4006
    lda sh_hi + CH_PULSE2
    cmp last_hi + CH_PULSE2
    beq @triangle
    sta last_hi + CH_PULSE2
    sta $4007
@triangle:
    lda sh_reg0 + CH_TRIANGLE
    sta $4008
    lda sh_lo + CH_TRIANGLE
    sta $400A
    lda sh_hi + CH_TRIANGLE
    cmp last_hi + CH_TRIANGLE
    beq @done
    sta last_hi + CH_TRIANGLE
    sta $400B
@done:
    rts

.segment "CODE"           ; tables live in PRG ROM with the code
; NTSC pulse periods, C2 (index 0) to B6 (index 59): 1789773 / (16 f) - 1,
; rounded, with A4 = 440 Hz. The triangle plays each an octave lower.
period_lo:
    .byte $AD, $4D, $F3, $9D, $4C, $00, $B8, $74, $34, $F8, $BF, $89
    .byte $56, $26, $F9, $CE, $A6, $80, $5C, $3A, $1A, $FB, $DF, $C4
    .byte $AB, $93, $7C, $67, $52, $3F, $2D, $1C, $0C, $FD, $EF, $E1
    .byte $D5, $C9, $BD, $B3, $A9, $9F, $96, $8E, $86, $7E, $77, $70
    .byte $6A, $64, $5E, $59, $54, $4F, $4B, $46, $42, $3F, $3B, $38
period_hi:
    .byte $06, $06, $05, $05, $05, $05, $04, $04, $04, $03, $03, $03
    .byte $03, $03, $02, $02, $02, $02, $02, $02, $02, $01, $01, $01
    .byte $01, $01, $01, $01, $01, $01, $01, $01, $01, $00, $00, $00
    .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00
    .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00
