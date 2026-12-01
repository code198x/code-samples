; Load from cassette, show a prompt, then wait for the learner to press A.
        org $4000

km_wait_char equ $BB06
txt_output   equ $BB5A

        ld hl, prompt
        call print_string

wait_for_a:
        call km_wait_char
        and $DF
        cp 'A'
        jr nz, wait_for_a

        ld hl, result
        call print_string
        jr wait_for_a

print_string:
        ld a, (hl)
        or a
        ret z
        push hl
        call txt_output
        pop hl
        inc hl
        jr print_string

prompt: db 13, 10, "PRESS A", 13, 10, 0
result: db "YOU PRESSED A", 13, 10, 0
