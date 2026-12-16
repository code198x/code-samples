; SID hard restart demonstration: 16 notes on voice 3, four of each pitch.
; Target: C64 PAL, loaded at $0801 and started with RUN.
;
; Each note lasts NOTE_FRAMES frames. HR_LEAD frames before the next note,
; hr_gate_off silences the voice; then hr_note_on starts the next note from
; zero. Each frame the demo also copies voice 3's envelope level (ENV3,
; $D41C) into env_log, so you can watch it in a monitor.

* = $0801
    !byte $0b, $08, $0a, $00, $9e   ; 10 SYS 2064
    !text "2064"
    !byte $00, $00, $00

* = $0810
SID_VOICE   = $d40e                 ; voice 3, the voice ENV3 reports
NOTE_FRAMES = 8                     ; frames per note
HR_LEAD     = 2                     ; frames of hard restart before a note
TUNE_LENGTH = 16

start:
    sei                             ; a KERNAL interrupt could hide line 255
    lda #$0f                        ; volume 15, no filter, voice 3 audible
    sta $d418
    lda #$20                        ; sawtooth
    ldx #$00                        ; attack 0, decay 0
    ldy #$f8                        ; sustain 15, release 8
    jsr hr_instrument
    jsr hr_gate_off                 ; start from silence
    ldy #HR_LEAD
    jsr wait_frames

    lda #0
    sta note
    sta log_pos
next_note:
    ldy note
    lda tune_hi, y
    ldx tune_lo, y
    jsr hr_note_on
    lda #NOTE_FRAMES
    sta timer
tick:
    jsr wait_frame
    ldx log_pos                     ; record this frame's envelope level
    lda $d41c
    sta env_log, x
    inc log_pos
    dec timer
    lda timer
    cmp #HR_LEAD                    ; HR_LEAD frames left: hard restart
    bne no_restart
    jsr hr_gate_off
no_restart:
    lda timer
    bne tick
    inc note
    lda note
    cmp #TUNE_LENGTH
    bne next_note

    ldy #25                         ; the last hard restart already
    jsr wait_frames                 ; silenced the voice
    lda #1
    sta done
finished:
    jmp finished

; Wait Y frames (Y = 1-255), timing each frame by raster line 255.
wait_frames:
    jsr wait_frame
    dey
    bne wait_frames
    rts
wait_frame:
    lda $d012
    cmp #$ff
    bne wait_frame
wait_line_end:
    lda $d012
    cmp #$ff
    beq wait_line_end
    rts

!source "hard-restart.inc"

;            C4 x4                E4 x4                G4 x4                C5 x4
tune_lo: !byte $67, $67, $67, $67, $ed, $ed, $ed, $ed, $13, $13, $13, $13, $ce, $ce, $ce, $ce
tune_hi: !byte $11, $11, $11, $11, $15, $15, $15, $15, $1a, $1a, $1a, $1a, $22, $22, $22, $22

note:    !byte 0
timer:   !byte 0
log_pos: !byte 0
done:    !byte 0
env_log: !fill TUNE_LENGTH * NOTE_FRAMES, 0
