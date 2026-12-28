ASM198X ?= asm198x
BUILD198X ?= build198x
PYTHON ?= python3
ASM = $(ASM198X) --dialect vasm
.PHONY: all art check clean
all: build/cement.st build/cement.rom
# The disk: TOS runs whatever is in its AUTO folder.
build/cement.st: build/cement.prg
	$(BUILD198X) gemdos --program $< -o $@ --force
build/cement.prg: tos-start.asm build/game.bin
	$(ASM) --tos tos-start.asm -o $@
# The same game in place of TOS.
build/cement.rom: rom-start.asm build/game.bin
	$(ASM) rom-start.asm -o $@
build/game.bin: cement.asm $(wildcard art/*)
	mkdir -p build
	$(ASM) cement.asm -o $@
# Only needed after changing the drawings. Needs Pillow.
art:
	$(PYTHON) draw-art.py
# CORE is a folder holding the Atari ST build of Emu198x's browser core.
check: all
	node check.mjs "$(CORE)"
clean:
	rm -rf build
