ASM198X ?= asm198x
PYTHON ?= python3
.PHONY: all art check clean
all: build/cement.st
build/cement.st: cement.asm disk-start.asm rom-start.asm build.py $(wildcard art/*)
	ASM198X="$(ASM198X)" $(PYTHON) build.py
# Only needed after changing the drawings. Needs Pillow.
art:
	$(PYTHON) draw-art.py
# CORE is a folder holding the Atari ST build of Emu198x's browser core.
check: build/cement.st
	node check.mjs "$(CORE)"
clean:
	rm -rf build
