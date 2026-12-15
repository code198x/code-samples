; =============================================================================
; DELIBERATELY WRONG - do not copy into a game.
; A sound_frame that runs the streams from the last to the first. The effect
; writes the shadow first and the music on its channel overwrites it, so the
; effect plays in RAM but never reaches the APU.
; Fix: include sound-frame.inc instead, which writes the effect last.
; =============================================================================

sound_frame:
    jsr shadow_clear
    ldx #STREAMS - 1        ; BROKEN: the effect stream goes first
@stream:
    lda st_active,x
    beq @next
    jsr stream_tick
    lda st_active,x
    beq @next
    jsr stream_to_shadow
@next:
    dex
    bpl @stream
    jmp apu_flush
