ASM198X ?= asm198x
.PHONY: all clean
all: build/demo.bin
build/demo.bin: demo.asm sample.inc picture.inc sound.inc
	mkdir -p build
	$(ASM198X) --dialect pasmonext --cpu z80 demo.asm --sym=build/demo.sym -o $@
clean:
	rm -rf build
