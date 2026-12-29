; The Z80's program. It runs from its own 8 KB of memory, starting at 0.
; It waits for a question from the 68000, answers it, then plays a note.

PSG     equ     $7f11           ; the simple sound chip, as the Z80 sees it

        org     0
start:
        di
        ld      sp,$2000        ; the stack works down from the top

wait:
        ld      a,(question)
        or      a
        jr      z,wait          ; still 0, so nothing has been asked
        cpl                     ; the answer is the question with every bit flipped
        ld      (answer),a

        ld      a,$8e           ; channel 0's pitch, low part
        ld      (PSG),a
        ld      a,$0f           ; and high part: 440 Hz
        ld      (PSG),a
        ld      a,$90           ; channel 0 at full volume
        ld      (PSG),a
done:
        jr      done

; The 68000 reads and writes these two, using addresses from sound.inc.
question:
        db      0
answer:
        db      0
