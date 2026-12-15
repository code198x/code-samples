; =============================================================================
; DELIBERATELY WRONG - do not copy into a game.
; A sound_frame that pauses the music stream whose channel an effect holds.
; The effect is heard, but the paused stream stops counting frames, so it
; comes back behind the other music streams and stays behind.
; Fix: include sound-frame.inc instead, which advances every stream.
; =============================================================================

sound_frame:
    jsr shadow_clear
    ldx #0
@stream:
    lda st_active,x
    beq @next
    cpx #SFX_STREAM         ; the effect itself always runs
    beq @tick
    lda st_active + SFX_STREAM
    beq @tick
    lda st_channel,x        ; BROKEN: skip music on the effect's channel
    cmp st_channel + SFX_STREAM
    beq @next
@tick:
    jsr stream_tick
    lda st_active,x
    beq @next
    jsr stream_to_shadow
@next:
    inx
    cpx #STREAMS
    bne @stream
    jmp apu_flush
