ASM198X ?= asm198x
PYTHON ?= python3
.PHONY: all art check clean
all: build/full-house.sms
build/full-house.sms: full-house.asm $(wildcard art/*)
	mkdir -p build
	$(ASM198X) --dialect pasmonext --cpu z80 full-house.asm --sym=build/full-house.sym -o $@
	$(PYTHON) ../../../../scripts/build-sega-probe.py $@
# Only needed after changing the drawings. Needs Pillow.
art:
	$(PYTHON) draw-art.py
# Needs CORE, a folder holding the Master System build of Emu198x's browser core.
check: build/full-house.sms
	node check.mjs "$(CORE)" build/full-house.sms build/full-house.sym
clean:
	rm -rf build
