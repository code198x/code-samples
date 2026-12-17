ASM198X ?= asm198x
PYTHON ?= python3
MODEL ?= commodore-vic-20-pal
.PHONY: all art check clean
all: build/oh-do-have-it.rom
# A plain 8 KB cartridge image for $A000, with no load address in front.
build/oh-do-have-it.rom: oh-do-have-it.a $(wildcard art/*)
	mkdir -p build
	$(ASM198X) --dialect acme oh-do-have-it.a --sym=build/oh-do-have-it.sym -o $@
build/start.prg: start.a
	mkdir -p build
	$(ASM198X) --dialect acme start.a -o $@
# Only needed after changing the drawings. Needs Pillow.
art:
	$(PYTHON) draw-art.py
# CORE is a folder holding the VIC-20 build of Emu198x's browser core.
check: build/oh-do-have-it.rom build/start.prg
	node check.mjs "$(CORE)" build/start.prg build/oh-do-have-it.rom build/oh-do-have-it.sym $(MODEL)
clean:
	rm -rf build
