ASM198X ?= asm198x
BUILD198X ?= build198x
PYTHON ?= python3
.PHONY: all art check clean
all: build/naptime.rom build/naptime.cdt
# One run of build.py makes both.
build/naptime.cdt: build/naptime.rom
build/naptime.rom: naptime.asm start.asm tape.asm unpack.inc build.py $(wildcard art/*)
	ASM198X="$(ASM198X)" BUILD198X="$(BUILD198X)" $(PYTHON) build.py
# Only needed after changing the drawings. Needs Pillow.
art:
	$(PYTHON) draw-art.py
# CORE is a folder holding the CPC build of Emu198x's browser core.
check: build/naptime.rom
	node check.mjs "$(CORE)" build/naptime.rom build/naptime.sym
clean:
	rm -rf build
