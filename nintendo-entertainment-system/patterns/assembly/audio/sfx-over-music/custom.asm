; =============================================================================
; SFX OVER MUSIC - customised: the effect takes the lead instead
; The only change is the effect header's channel. Pulse 1 now carries the
; zap and pulse 2's harmony plays on undisturbed.
; =============================================================================

SFX_CHANNEL = 0                 ; CH_PULSE1; the demo uses 1, CH_PULSE2

    .include "caller.inc"
    .include "sfx-driver.inc"
    .include "sound-frame.inc"
    .include "song.inc"
