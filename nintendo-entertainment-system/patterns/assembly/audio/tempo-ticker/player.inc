; =============================================================================
; TEMPO TICKER - NES (NROM), the complete caller
; Two streams, each with its own ticker: stream 0 steps a 16-row tune on
; pulse 1, stream 1 steps a short effect on pulse 2. The NMI runs both
; once per frame. Rendering stays off; the screen is black.
;
; The file that includes this one sets:
;   MUSIC_TEMPO - the tune's ticks per 256 frames
;   ONE_TICKER  - 0 for the working player; 1 selects the deliberate
;                 mistake in mistakes/one-ticker.inc
; =============================================================================

PPUCTRL    = $2000
PPUMASK    = $2001
PPUSTATUS  = $2002
APU_STATUS = $4015
APU_FRAME  = $4017
PULSE1_CTRL  = $4000
PULSE1_SWEEP = $4001
PULSE1_LO    = $4002
PULSE1_HI    = $4003
PULSE2_CTRL  = $4004
PULSE2_SWEEP = $4005
PULSE2_LO    = $4006
PULSE2_HI    = $4007

STREAMS    = 2
MUSIC      = 0              ; stream numbers index the ticker arrays
EFFECT     = 1
EFFECT_TEMPO = $80          ; the effect steps every 2 frames
EFFECT_FRAME = 240          ; the frame on which the demo starts the effect
ROWS       = 16
IDLE       = $FF            ; effect_step when no effect is playing

.segment "HEADER"
    .byte "NES", $1A
    .byte 2                 ; 2 x 16 KB PRG
    .byte 1                 ; 1 x 8 KB CHR
    .byte $00, $00          ; mapper 0, horizontal mirroring
    .byte 0,0,0,0,0,0,0,0

.segment "ZEROPAGE"
ticker_total: .res STREAMS  ; running totals, one per stream
ticker_tempo: .res STREAMS  ; tempos, one per stream
frame_count:  .res 2        ; NMIs since start, low byte first
music_row:    .res 1        ; the row now sounding, 0-15
effect_step:  .res 1        ; the effect step now sounding, or IDLE

.segment "CODE"
reset:
    sei
    cld
    ldx #$40
    stx APU_FRAME           ; 4-step sequence, frame IRQ inhibited
    ldx #$FF
    txs
    inx
    stx PPUCTRL             ; no NMI yet
    stx PPUMASK             ; rendering off
    stx $4010               ; no DMC IRQ
    bit PPUSTATUS
@vblank1:
    bit PPUSTATUS           ; let the PPU warm up for two frames
    bpl @vblank1
@vblank2:
    bit PPUSTATUS
    bpl @vblank2

    lda #0
    tax
@clear:
    sta $00,x               ; clear zero page
    inx
    bne @clear

    lda #%00000011          ; pulse 1 and pulse 2 on, before any $4003/$4007
    sta APU_STATUS
    lda #%00001000          ; sweep off, negate set: low notes are not muted
    sta PULSE1_SWEEP
    sta PULSE2_SWEEP
    lda #IDLE
    sta effect_step
    lda #MUSIC_TEMPO
    jsr music_start

    lda #%10000000          ; NMI on: from here the NMI runs the sound
    sta PPUCTRL
idle:
    jmp idle                ; a game's main loop would run here

nmi:
    pha
    txa
    pha
    tya
    pha
    inc frame_count
    bne @counted
    inc frame_count+1
@counted:
    jsr sound_frame
    lda frame_count+1       ; the demo's own trigger: start the effect once
    bne @done
    lda frame_count
    cmp #EFFECT_FRAME
    bne @done
    jsr effect_start
@done:
    pla
    tay
    pla
    tax
    pla
irq:
    rti

; --- Start the tune at A = tempo: sound row 0 now, tick from zero --------------
music_start:
    sta ticker_tempo+MUSIC
    lda #0
    sta ticker_total+MUSIC
    sta music_row
    jmp music_play_row

; --- Start the effect: sound step 0 now, tick from zero ------------------------
effect_start:
    lda #EFFECT_TEMPO
    sta ticker_tempo+EFFECT
    lda #0
    sta ticker_total+EFFECT
    sta effect_step
    jmp effect_play_step

.if ONE_TICKER
    .include "mistakes/one-ticker.inc"
.else
; --- Once per frame: each stream asks its own ticker ---------------------------
sound_frame:
    ldx #MUSIC
    jsr ticker_step
    bcc @effect             ; no tick: the row keeps sounding
    jsr music_next_row
@effect:
    lda effect_step
    cmp #IDLE
    beq @done               ; an idle stream does not tick
    ldx #EFFECT
    jsr ticker_step
    bcc @done
    jsr effect_next_step
@done:
    rts
.endif

; --- Advance the tune one row and sound it --------------------------------------
music_next_row:
    ldx music_row
    inx
    cpx #ROWS
    bne @store
    ldx #0                  ; loop the tune
@store:
    stx music_row
music_play_row:
    ldx music_row
    ldy tune,x              ; note number for this row
    lda #%10000001          ; 50% duty, envelope decays from 15, period 1
    sta PULSE1_CTRL
    lda note_lo,y
    sta PULSE1_LO
    lda note_hi,y
    ora #%00001000          ; length index 1: 254 half-frames, outlasts a row
    sta PULSE1_HI           ; restarts the envelope: each row is a new pluck
    rts

; --- Advance the effect one step; past its last step, silence pulse 2 ----------
effect_next_step:
    ldx effect_step
    inx
    cpx #EFFECT_STEPS
    bne @store
    lda #%00110000          ; constant volume 0: pulse 2 silent
    sta PULSE2_CTRL
    lda #IDLE
    sta effect_step
    rts
@store:
    stx effect_step
effect_play_step:
    ldx effect_step
    ldy effect,x
    lda #%01111010          ; 25% duty, length halted, constant volume 10
    sta PULSE2_CTRL
    lda note_lo,y
    sta PULSE2_LO
    lda note_hi,y
    sta PULSE2_HI
    rts

    .include "tempo-ticker.inc"

; Tables stay in CODE: the NROM layout has no separate read-only segment.
; NTSC pulse timers, 1789773 / (16 x (timer + 1)) Hz.
;               C4   D4   E4   F4   G4   A4   C5   D5   E5   G5   C6
note_lo: .byte $AB, $7C, $52, $3F, $1C, $FD, $D5, $BD, $A9, $8E, $6A
note_hi: .byte $01, $01, $01, $01, $01, $00, $00, $00, $00, $00, $00
N_C4 = 0
N_D4 = 1
N_E4 = 2
N_F4 = 3
N_G4 = 4
N_A4 = 5
N_C5 = 6
N_D5 = 7
N_E5 = 8
N_G5 = 9
N_C6 = 10

tune:   .byte N_C4, N_E4, N_G4, N_C5,  N_G4, N_E4, N_C4, N_E4
        .byte N_D4, N_F4, N_A4, N_D5,  N_A4, N_F4, N_D4, N_F4
effect: .byte N_C5, N_E5, N_G5, N_C6,  N_G5, N_E5, N_C5, N_E5
EFFECT_STEPS = 8

.segment "VECTORS"
    .word nmi, reset, irq

.segment "CHARS"
    .res 8192, $00
