ASM198X ?= asm198x
PYTHON ?= python3
.PHONY: all clean
all: build/demo.dsk
build/demo.bin: demo.asm sample.inc picture.inc sound.inc
	mkdir -p build
	$(ASM198X) --dialect pasmonext --cpu z80 demo.asm --sym=build/demo.sym -o $@
build/demo.dsk: build/demo.bin ../../../../../scripts/build-stock-probe.py
	$(PYTHON) ../../../../../scripts/build-stock-probe.py --system tatung-einstein --binary $< --output $@
clean:
	rm -rf build
