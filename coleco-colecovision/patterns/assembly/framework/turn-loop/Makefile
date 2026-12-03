ASM198X ?= asm198x
.PHONY: all clean
all: build/demo.cv
build/demo.cv: demo.asm settings.inc turn.inc edge.inc frame.inc picture.inc ../../../../../cross-platform/patterns/rendering/bitmap-text/font-z80.inc
	mkdir -p build
	$(ASM198X) --dialect pasmonext --cpu z80 demo.asm --sym=build/demo.sym -o $@
clean:
	rm -rf build
