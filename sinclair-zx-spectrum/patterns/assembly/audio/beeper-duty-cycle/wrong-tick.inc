; DELIBERATELY WRONG copy of duty-tone.inc for wrong-tick.asm. Only the
; tick step differs; use duty-tone.inc in your own programs.
;
; duty_tone: play one beeper note whose pulse width follows a table.
;
; In:  A  = border/MIC output (bits 0-3), kept on every write
;      DE = pitch step, 1-32767: the phase added on each 64 T-state pass
;      IX = width table: one byte per tick, 1-255, ended by a 0 byte
; Out: speaker bit low; IX points just past the 0 byte.
; Clobbers AF, BC, HL, IX. Preserves DE, IY and the alternate registers.
;
; A width W keeps the speaker high while the phase's high byte is below W,
; so for W/256 of each cycle: 128 is 50%, 64 is 25%, 16 is 6.25%.
; A tick is 256 passes plus one step, 16,448 T-states (about 4.7 ms).
;
; Call with maskable interrupts disabled. Keep this code at $8000 or above:
; contended memory ($4000-$7FFF) stretches the passes unevenly.
; The routine writes the border/MIC bits into its own OR instruction.
duty_tone:
    and     $0f
    ld      (dt_border+1),a ; patch the OR below with border/MIC
    ld      hl,0            ; phase starts at the top of a cycle
    ld      b,0             ; 256 passes in the first tick
    ld      c,(ix+0)        ; C = first width
    inc     ix
    inc     c
    dec     c
    jr      z,dt_end        ; an empty table plays nothing

; One pass: 64 T-states, so one write to port $FE every 64 T-states.
dt_pass:
    add     hl,de           ; 11  advance the phase
    ld      a,h             ;  4
    cp      c               ;  4  carry while the high byte is below C
    sbc     a,a             ;  4  A = $FF in the pulse, $00 outside it
    and     $10             ;  7  keep only the speaker bit
dt_border:
    or      0               ;  7  add the border/MIC bits (patched)
    out     ($fe),a         ; 11
    dec     b               ;  4
    jr      nz,dt_pass      ; 12  (7 when the tick ends)

; WRONG tick step: it fetches the next width and goes straight back.
; This pass has used 59 T-states; these 54 make 113, so the next OUT comes
; 113 T-states after the last one, not 128, and the phase advances once.
    ld      c,(ix+0)        ; 19  next width
    inc     ix              ; 10
    inc     c               ;  4
    dec     c               ;  4  zero ends the note
    jr      z,dt_end        ;  7
    jp      dt_pass         ; 10

dt_end:
    ld      a,(dt_border+1)
    out     ($fe),a         ; speaker low, border/MIC unchanged
    ret
