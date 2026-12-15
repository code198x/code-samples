; =============================================================================
; SFX OVER MUSIC - NES (NROM)
; A three-voice song plays from NMI. Press A and a falling "zap" takes
; pulse 2 for 20 frames; the harmony under it keeps time and comes back
; on the right note. Rendering stays off: listen, do not look.
; =============================================================================

    .include "caller.inc"       ; reset, NMI, controller, iNES header
    .include "sfx-driver.inc"   ; streams, shadow and APU flush
    .include "sound-frame.inc"  ; the priority policy: effect last
    .include "song.inc"         ; the song and the effect
