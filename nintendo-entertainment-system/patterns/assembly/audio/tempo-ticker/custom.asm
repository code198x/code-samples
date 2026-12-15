; =============================================================================
; TEMPO TICKER - NES (NROM): the tune at tempo $33
; $100 / $33 = 5.02 frames a row: 5 frames, with a 6-frame row about once
; every 51 rows.
; =============================================================================
MUSIC_TEMPO = $33
ONE_TICKER  = 0
    .include "player.inc"
