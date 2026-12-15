; Tempo ticker: one running total per stream, advanced once per frame.
;
; ticker_step adds the stream's tempo to its 8-bit running total. When the
; sum passes 255 the 6502 sets the carry: that carry is the tick. A tempo
; of $40 ticks every 4 frames (4 x $40 = $100); smaller values tick less
; often, and values that do not divide $100 give an uneven mix of whole
; frames whose average is $100 / tempo frames per tick.
;
; In:  X = stream number (0 to the number of streams - 1)
; Out: C = 1 on a tick, C = 0 otherwise
; Changes A and the flags. Preserves X and Y.
;
; The caller reserves one byte per stream in each of two arrays:
;   ticker_total - the running total, kept between frames
;   ticker_tempo - ticks per 256 frames (1-255); 0 never ticks
; Call it once per frame for each active stream, and only once.

ticker_step:
    lda ticker_total,x
    clc                 ; the carry must hold this add's overflow only
    adc ticker_tempo,x
    sta ticker_total,x  ; keep the remainder; STA and RTS leave C alone
    rts
