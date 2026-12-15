; DELIBERATELY WRONG: the demo assembled into contended memory at $6000.
; Every pass still counts 64 T-states, but the ULA stretches some of them.
PITCH   equ     512             ; about 427 Hz: 128 passes per cycle

    org     24576           ; WRONG: $6000 is contended memory
start:
    di
    ld      sp,$ff00
    call    pause           ; let the browser audio output start first
    ld      hl,notes
next_note:
    ld      e,(hl)          ; DE = pitch step; 0 ends the list
    inc     hl
    ld      d,(hl)
    inc     hl
    ld      a,d
    or      e
    jr      z,finished
    ld      c,(hl)          ; BC = width table
    inc     hl
    ld      b,(hl)
    inc     hl
    push    hl
    push    bc
    pop     ix
    ld      a,(ula_output)
    call    duty_tone
    call    pause
    pop     hl
    jr      next_note

finished:
    ld      a,1
    ld      (done),a
    ei
hold:
    halt
    jr      hold

; A fifth of a second between notes, using the stock 48K ROM interrupt.
pause:
    ld      b,10
pause_frame:
    ei
    halt
    di
    djnz    pause_frame
    ret

notes:
    defw    PITCH,width_50
    defw    PITCH,width_25
    defw    PITCH,width_12
    defw    PITCH,width_6
    defw    PITCH,width_3
    defw    PITCH,width_1
    defw    PITCH,width_25
    defw    PITCH,width_75
    defw    PITCH,sweep
    defw    PITCH,fade
    defw    0

    include "duty-tone.inc"
    include "widths.inc"
ula_output:
    defb    1               ; blue border, MIC low
done:
    defb    0
    end     start
