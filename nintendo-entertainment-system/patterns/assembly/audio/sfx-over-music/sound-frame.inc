; =============================================================================
; SFX OVER MUSIC - the per-frame priority policy
; Call sound_frame once a frame (the demo calls it from NMI).
;
; Every active stream advances every frame, so music under an effect keeps
; its place. Streams write to the shadow in number order and the effect
; stream is the last, so on a shared channel its values are the ones the
; APU gets. In the frame the effect reads its end it writes nothing, so
; the music's values for that frame reach the APU in the same flush.
; Changes A, X, Y and the flags.
; =============================================================================

sound_frame:
    jsr shadow_clear        ; a channel no stream claims is switched off
    ldx #0
@stream:
    lda st_active,x
    beq @next
    jsr stream_tick         ; music under an effect still counts its frames
    lda st_active,x         ; the stream may have just ended
    beq @next
    jsr stream_to_shadow    ; later streams overwrite earlier ones
@next:
    inx
    cpx #STREAMS
    bne @stream
    jmp apu_flush
