; DELIBERATELY WRONG: one ticker drives every stream.
; Only wrong.asm selects this. The effect now steps on the tune's ticks, so
; it plays at the tune's tempo, and its length changes with the song.
; The working sound_frame is in player.inc.
sound_frame:
    ldx #MUSIC
    jsr ticker_step         ; the tune's ticker, and nothing else
    bcc @done               ; no tick: neither stream moves
    jsr music_next_row
    lda effect_step
    cmp #IDLE
    beq @done
    jsr effect_next_step    ; WRONG: the effect waits for the tune's tick
@done:
    rts
