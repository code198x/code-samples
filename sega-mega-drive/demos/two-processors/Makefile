ASM198X ?= asm198x
BUILD198X ?= build198x

.PHONY: all clean
all: two-processors.bin

# The Z80's program, and a debug file that lists its labels.
sound.bin: sound.asm
	$(ASM198X) --dialect pasmonext --cpu z80 $< -o $@ --debug

# Those labels again, at the addresses the 68000 sees.
sound.inc: sound.bin
	$(ASM198X) share --machine mega-drive --to 68000 --prefix z80_ sound.debug198x -o $@

# The 68000's program, with the Z80's inside it.
game.bin: game.asm sound.bin sound.inc
	$(ASM198X) --dialect vasm $< -o $@

# The finished cartridge.
two-processors.bin: game.bin
	$(BUILD198X) crt --machine sega-mega-drive --code $< -o $@ --force

clean:
	rm -f sound.bin sound.debug198x sound.inc game.bin two-processors.bin
