; =============================================================================
; TEMPO TICKER - NES (NROM): the tune at tempo $40
; $100 / $40 = 4 exactly: every row lasts 4 frames, as a countdown of 4 would.
; =============================================================================
MUSIC_TEMPO = $40
ONE_TICKER  = 0
    .include "player.inc"
