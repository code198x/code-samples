ASM198X ?= asm198x
PYTHON ?= python3
.PHONY: all art check clean
all: build/naptime.rom
build/naptime.rom: naptime.asm start.asm build.py $(wildcard art/*)
	ASM198X="$(ASM198X)" $(PYTHON) build.py
# Only needed after changing the drawings. Needs Pillow.
art:
	$(PYTHON) draw-art.py
# CORE is a folder holding the CPC build of Emu198x's browser core.
check: build/naptime.rom
	node check.mjs "$(CORE)" build/naptime.rom build/naptime.sym
clean:
	rm -rf build
