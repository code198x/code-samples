# NES Makefile — built with Asm198x. Hand-maintained: generate-makefiles.sh
# leaves it alone because of the verify target.
ASM ?= asm198x
EMU ?= emu198x-nes
OUT ?= /tmp/tempo-ticker
PROGRAMS = demo.nes whole-frame.nes custom.nes wrong.nes

all: $(PROGRAMS)

%.nes: %.asm player.inc tempo-ticker.inc mistakes/one-ticker.inc
	$(ASM) --dialect ca65 $< -o $@

# Builds the four programs, runs them in Emu198x and checks them; see README.md.
verify:
	python3 verification/verify.py --emulator $(EMU) --assembler $(ASM) --output $(OUT)

clean:
	rm -f $(PROGRAMS)

.PHONY: all verify clean
