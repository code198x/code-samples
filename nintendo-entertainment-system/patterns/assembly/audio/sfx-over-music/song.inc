; =============================================================================
; SFX OVER MUSIC - the demo's song and its one effect
; Note numbers index the period table: C2 = 0, one per semitone.
; =============================================================================

F2 = 5
G2 = 7
A2 = 9
C3 = 12
D3 = 14
E3 = 16
F3 = 17
G3 = 19
A3 = 21
B3 = 23
C4 = 24
D4 = 26
E4 = 28
F4 = 29
FS4 = 30
G4 = 31
GS4 = 32
A4 = 33
AS4 = 34
B4 = 35
C5 = 36
CS5 = 37
D5 = 38
DS5 = 39
E5 = 40
F5 = 41
FS5 = 42
G5 = 43
GS5 = 44
A5 = 45
AS5 = 46
B5 = 47
C6 = 48
D6 = 50

; The channel the effect takes. custom.asm sets it before this file.
.ifndef SFX_CHANNEL
SFX_CHANNEL = CH_PULSE2
.endif

.segment "CODE"           ; tables live in PRG ROM with the code

song_streams:
    .word lead_header, harmony_header, bass_header

; Header: channel, start register-0 value, decay floor, data address
lead_header:                ; 25% duty, volume 15 falling to 5
    .byte CH_PULSE1, %01111111, 5
    .word lead
harmony_header:             ; 12.5% duty, volume 9 falling to 3
    .byte CH_PULSE2, %00111001, 3
    .word harmony
bass_header:                ; triangle: control set, reload 1 = on
    .byte CH_TRIANGLE, %10000001, 15
    .word bass

; Eight frames a row, 32 rows: C, A minor, F, G.
lead:
    .byte LEN+8
    .byte E5, G5, C6, G5, E5, D5, C5, D5
    .byte E5, A5, C6, A5, E5, C5, A4, C5
    .byte F5, A5, C6, A5, F5, E5, C5, A4
    .byte G5, B5, D6, B5, G5, F5, D5, REST
    .byte JUMP
    .word lead
harmony:
    .byte LEN+8
    .byte C4, E4, G4, E4, C4, E4, G4, E4
    .byte A3, C4, E4, C4, A3, C4, E4, C4
    .byte F3, A3, C4, A3, F3, A3, C4, A3
    .byte G3, B3, D4, B3, G3, B3, D4, B3
    .byte JUMP
    .word harmony
bass:                       ; two rows a note
    .byte LEN+16
    .byte C3, G3, C3, G3
    .byte A2, E3, A2, E3
    .byte F2, C3, F2, C3
    .byte G2, D3, G2, D3
    .byte JUMP
    .word bass

sfx_table:
    .word zap_header

zap_header:                 ; 50% duty; the data sets each frame's volume
    .byte SFX_CHANNEL, %10111111, 0
    .word zap
zap:                        ; 20 frames: a falling semitone a frame
    .byte LEN+1
    .byte VOL+15, C6,  VOL+15, B5,  VOL+14, AS5, VOL+14, A5
    .byte VOL+13, GS5, VOL+12, G5,  VOL+11, FS5, VOL+10, F5
    .byte VOL+9,  E5,  VOL+8,  DS5, VOL+7,  D5,  VOL+6,  CS5
    .byte VOL+5,  C5,  VOL+4,  B4,  VOL+4,  AS4, VOL+3,  A4
    .byte VOL+3,  GS4, VOL+2,  G4,  VOL+2,  FS4, VOL+1,  F4
    .byte END
