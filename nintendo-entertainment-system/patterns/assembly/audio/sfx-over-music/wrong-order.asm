; =============================================================================
; SFX OVER MUSIC - DELIBERATELY WRONG: the effect is written first
; Identical to demo.asm except for the sound_frame it includes.
; =============================================================================

    .include "caller.inc"
    .include "sfx-driver.inc"
    .include "mistakes/effect-first.inc"   ; BROKEN; demo.asm has the fix
    .include "song.inc"
