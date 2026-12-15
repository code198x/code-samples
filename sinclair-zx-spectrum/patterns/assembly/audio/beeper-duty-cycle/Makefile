ASM ?= asm198x

all: demo.tap custom.tap wrong-contended.tap wrong-tick.tap

demo.tap custom.tap wrong-contended.tap: duty-tone.inc widths.inc
wrong-tick.tap: wrong-tick.inc widths.inc

%.tap: %.asm
	$(ASM) --dialect pasmonext --cpu z80 --tapbas $< -o $@

clean:
	rm -f demo.tap custom.tap wrong-contended.tap wrong-tick.tap

.PHONY: all clean
