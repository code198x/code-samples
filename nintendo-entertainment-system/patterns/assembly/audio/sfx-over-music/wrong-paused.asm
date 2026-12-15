; =============================================================================
; SFX OVER MUSIC - DELIBERATELY WRONG: the music pauses under the effect
; Identical to demo.asm except for the sound_frame it includes.
; =============================================================================

    .include "caller.inc"
    .include "sfx-driver.inc"
    .include "mistakes/paused-music.inc"   ; BROKEN; demo.asm has the fix
    .include "song.inc"
