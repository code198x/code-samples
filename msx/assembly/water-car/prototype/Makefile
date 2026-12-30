ASM198X ?= asm198x
PYTHON ?= python3
MODEL ?= toshiba-hx-10
.PHONY: all art check clean
all: build/water-car.rom
build/water-car.rom: water-car.asm $(wildcard art/*)
	mkdir -p build
	$(ASM198X) --dialect pasmonext --cpu z80 water-car.asm --sym=build/water-car.sym -o $@
# Only needed after changing the drawings. Needs Pillow.
art:
	$(PYTHON) draw-art.py
# CORE is a folder holding the MSX build of Emu198x's browser core. BIOS is an
# MSX1 start-up ROM, such as C-BIOS's cbios_main_msx1.rom.
check: build/water-car.rom
	node check.mjs "$(CORE)" "$(BIOS)" build/water-car.rom build/water-car.sym $(MODEL)
clean:
	rm -rf build
