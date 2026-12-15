; Width tables for duty_tone: one byte per tick (about 4.7 ms), 0 ends.
; Width W is W/256 of each cycle. At pitch 512 the phase's high byte
; moves 2 per pass, so even widths are the distinct ones.

; Fixed widths, 48 ticks each (about 0.23 s).
width_50:
    ds      48,128          ; 50%
    defb    0
width_25:
    ds      48,64           ; 25%
    defb    0
width_12:
    ds      48,32           ; 12.5%
    defb    0
width_6:
    ds      48,16           ; 6.25%
    defb    0
width_3:
    ds      48,8            ; 3.125%
    defb    0
width_1:
    ds      48,4            ; 1.5625%
    defb    0
width_75:
    ds      48,192          ; 75%: the 25% wave turned upside down
    defb    0

; Timbre sweep: 50% down to 9.4% in steps of 4, then held.
sweep:
    defb    128,124,120,116,112,108,104,100,96,92,88,84,80,76
    defb    72,68,64,60,56,52,48,44,40,36,32,28,24
    ds      21,24
    defb    0

; Volume-style fade, never wider than 6.25%. A four-tick attack, then
; each halving of the width takes twice as long as the one before:
; 16 to 8 over 8 ticks, 8 to 4 over 16 ticks.
fade:
    defb    4,8,12,16
    defb    16,14,14,12,12,10,10,8
    defb    8,8,8,8,6,6,6,6,6,6,6,4,4,4,4,4
    defb    0
