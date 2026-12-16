ASM198X ?= asm198x
PYTHON ?= python3
MODEL ?= commodore-vic-20-pal
.PHONY: all art check clean
all: build/the-last-biscuit.prg
# A cartridge image for $A000, with the usual two-byte load address in front.
build/the-last-biscuit.prg: the-last-biscuit.a $(wildcard art/*)
	mkdir -p build
	$(ASM198X) --dialect acme the-last-biscuit.a --sym=build/the-last-biscuit.sym -o $@
build/start.prg: start.a
	mkdir -p build
	$(ASM198X) --dialect acme start.a -o $@
# Only needed after changing the drawings. Needs Pillow.
art:
	$(PYTHON) draw-art.py
# CORE is a folder holding the VIC-20 build of Emu198x's browser core.
check: build/the-last-biscuit.prg build/start.prg
	node check.mjs "$(CORE)" build/start.prg build/the-last-biscuit.prg build/the-last-biscuit.sym $(MODEL)
clean:
	rm -rf build
