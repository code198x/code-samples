; =============================================================================
; TEMPO TICKER - NES (NROM): DELIBERATELY WRONG
; The same tune at tempo $39, but one ticker drives both streams
; (mistakes/one-ticker.inc), so the effect steps at the tune's tempo.
; =============================================================================
MUSIC_TEMPO = $39
ONE_TICKER  = 1
    .include "player.inc"
