ASM198X ?= asm198x
.PHONY: all clean
all:
	mkdir -p build
	$(ASM198X) --dialect pasmonext --cpu z80 demo.asm -o build/demo.bin
clean:
	rm -rf build
