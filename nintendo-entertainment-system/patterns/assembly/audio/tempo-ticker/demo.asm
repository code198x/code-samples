; =============================================================================
; TEMPO TICKER - NES (NROM): the tune at tempo $39
; $100 / $39 = 4.49 frames a row: rows alternate 5 and 4 frames, between
; the 4- and 5-frame speeds a frame countdown can give.
; =============================================================================
MUSIC_TEMPO = $39
ONE_TICKER  = 0
    .include "player.inc"
