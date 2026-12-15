# NES Makefile, built with Asm198x. Hand-maintained: generate-makefiles.sh
# leaves pattern folders alone.
ASM198X ?= asm198x
EMU ?= emu198x-nes
OUT ?= build/verify

PROGRAMS = demo custom wrong-paused wrong-order

all: $(PROGRAMS:%=build/%.nes)

build/%.nes: %.asm caller.inc sfx-driver.inc sound-frame.inc song.inc mistakes/paused-music.inc mistakes/effect-first.inc
	mkdir -p build
	$(ASM198X) --dialect ca65 --sym=build/$*.sym $< -o $@

# Runs all four in Emu198x and checks them against a no-press reference; see README.md.
verify:
	python3 verification/verify.py --assembler $(ASM198X) --emulator $(EMU) --output $(OUT)

clean:
	rm -rf build

.PHONY: all verify clean
