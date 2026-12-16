ASM198X ?= asm198x
PYTHON ?= python3
MODEL ?= toshiba-hx-10
.PHONY: all art check clean
all: build/the-fifth-guest.rom
build/the-fifth-guest.rom: the-fifth-guest.asm $(wildcard art/*)
	mkdir -p build
	$(ASM198X) --dialect pasmonext --cpu z80 the-fifth-guest.asm --sym=build/the-fifth-guest.sym -o $@
# Only needed after changing the drawings. Needs Pillow.
art:
	$(PYTHON) draw-art.py
# CORE is a folder holding the MSX build of Emu198x's browser core. BIOS is an
# MSX1 start-up ROM, such as C-BIOS's cbios_main_msx1.rom.
check: build/the-fifth-guest.rom
	node check.mjs "$(CORE)" "$(BIOS)" build/the-fifth-guest.rom build/the-fifth-guest.sym $(MODEL)
clean:
	rm -rf build
