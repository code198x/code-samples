ASM198X ?= asm198x
PYTHON ?= python3
MODEL ?= commodore-vic-20-pal
.PHONY: all art check clean
all: build/oh-do-have-it.rom build/next-door.rom
# Plain 8 KB cartridge images for $A000, with no load address in front.
build/oh-do-have-it.rom: oh-do-have-it.a $(wildcard art/*)
	mkdir -p build
	$(ASM198X) --dialect acme oh-do-have-it.a --sym=build/oh-do-have-it.sym -o $@
build/next-door.rom: next-door.a next-door-words.a oh-do-have-it.a $(wildcard art/next-door/*)
	mkdir -p build
	$(ASM198X) --dialect acme next-door.a --sym=build/next-door.sym -o $@
build/start.prg: start.a
	mkdir -p build
	$(ASM198X) --dialect acme start.a -o $@
# Only needed after changing the drawings. Needs Pillow.
art:
	$(PYTHON) draw-art.py
# CORE is a folder holding the VIC-20 build of Emu198x's browser core.
check: all build/start.prg
	node check.mjs "$(CORE)" build/start.prg build/oh-do-have-it.rom build/oh-do-have-it.sym $(MODEL)
	node check.mjs "$(CORE)" build/start.prg build/next-door.rom build/next-door.sym $(MODEL)
clean:
	rm -rf build
