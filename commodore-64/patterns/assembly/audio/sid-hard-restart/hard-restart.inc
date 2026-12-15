; Hard restart: start every note on one SID voice from a silent envelope.
;
; Before including this file, set SID_VOICE to the voice's first register:
; $D400 for voice 1, $D407 for voice 2, $D40E for voice 3.
; Include it once; it defines one set of routines for that voice.
;
; The routines write only SID_VOICE+0, +1 and +4 to +6, and three bytes of
; their own state below. They never read a SID register ($D400-$D418 are
; write-only). Pulse width (+2, +3), master volume, filter routing and the
; other voices belong to the caller. If an interrupt handler also writes
; this voice, the caller must stop the two from interleaving.
;
; Call hr_gate_off a couple of frames before each note, then hr_note_on
; when the note is due. Each routine changes A and the flags. hr_gate_off
; and hr_note_on preserve X and Y; hr_instrument keeps the X and Y it is
; given.

SID_GATE = $01

; A = waveform bits with the gate clear ($10 triangle, $20 sawtooth,
; $40 pulse, $80 noise). X = attack/decay, Y = sustain/release, in the
; $D405/$D406 layout. Stores them for hr_note_on; writes no SID register.
hr_instrument:
    sta hr_wave
    stx hr_ad
    sty hr_sr
    rts

; The hard restart. Sets attack, decay, sustain and release to 0 and clears
; the gate, so the envelope falls to zero at the fastest release rate.
; The waveform stays selected.
hr_gate_off:
    lda #$00
    sta SID_VOICE+5
    sta SID_VOICE+6
    lda hr_wave
    sta SID_VOICE+4
    rts

; A = frequency high byte, X = frequency low byte.
; Sets the frequency, then writes the waveform with the gate set, then
; attack/decay, then sustain/release. The attack starts from the level
; hr_gate_off left, which is zero if it ran early enough.
hr_note_on:
    stx SID_VOICE+0
    sta SID_VOICE+1
    lda hr_wave
    ora #SID_GATE
    sta SID_VOICE+4
    lda hr_ad
    sta SID_VOICE+5
    lda hr_sr
    sta SID_VOICE+6
    rts

hr_wave: !byte $20
hr_ad:   !byte $00
hr_sr:   !byte $f0
