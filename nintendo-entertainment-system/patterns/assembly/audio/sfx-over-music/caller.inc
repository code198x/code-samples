; =============================================================================
; SFX OVER MUSIC - the demo caller (NTSC NES, NROM, rendering off)
; Plays the song from NMI. A new press of A on controller 1 fires the effect.
; =============================================================================

PPUCTRL    = $2000
PPUMASK    = $2001
PPUSTATUS  = $2002
JOYPAD1    = $4016
APU_FRAME  = $4017
BUTTON_A   = %10000000

.segment "HEADER"
    .byte "NES", $1A
    .byte 2             ; 2 x 16 KB PRG
    .byte 1             ; 1 x 8 KB CHR
    .byte $00, $00      ; mapper 0, horizontal mirroring
    .byte 0,0,0,0,0,0,0,0

.segment "ZEROPAGE"
frame_ready: .res 1     ; set by NMI after sound_frame
pad:         .res 1     ; buttons held this frame: A B Sel St U D L R
pad_last:    .res 1     ; buttons held last frame

.segment "CODE"
reset:
    sei
    cld
    ldx #$40
    stx APU_FRAME       ; 4-step sequence, frame IRQ inhibited
    ldx #$FF
    txs
    inx
    stx PPUCTRL         ; no NMI yet
    stx PPUMASK         ; rendering off
    stx $4010           ; no DMC IRQ
    bit PPUSTATUS
@vblank1:
    bit PPUSTATUS
    bpl @vblank1
    txa                 ; clear RAM: every driver variable starts at 0
@clear:
    sta $0000,x
    sta $0200,x
    sta $0300,x
    sta $0400,x
    sta $0500,x
    sta $0600,x
    sta $0700,x
    inx
    bne @clear
@vblank2:
    bit PPUSTATUS
    bpl @vblank2

    jsr sound_init
    jsr music_start
    lda #%10000000      ; NMI on at each vblank
    sta PPUCTRL

main:
    lda frame_ready     ; wait for the NMI's sound_frame
    beq main
    lda #0
    sta frame_ready
    jsr read_pad
    lda pad_last        ; a new press: held now, not last frame
    eor #$FF
    and pad
    and #BUTTON_A
    beq main
    lda #0              ; effect 0, the zap
    jsr sfx_play
    jmp main

read_pad:
    lda pad
    sta pad_last
    lda #1
    sta JOYPAD1
    sta pad             ; the 1 shifts out after eight buttons
    lsr a
    sta JOYPAD1
@bit:
    lda JOYPAD1
    lsr a
    rol pad
    bcc @bit
    rts

nmi:
    pha
    txa
    pha
    tya
    pha
    jsr sound_frame
sound_done:             ; marks the return, for the verification's timing
    lda #1
    sta frame_ready
    pla
    tay
    pla
    tax
    pla
irq:
    rti

.segment "VECTORS"
    .word nmi, reset, irq

.segment "CHARS"
    .res 8192, $00
