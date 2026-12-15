ASM ?= asm198x

all: demo.prg mistakes/regate-in-place.prg mistakes/gate-off-only.prg

demo.prg: demo.asm hard-restart.inc
	$(ASM) --dialect acme --prg demo.asm -o $@

mistakes/%.prg: mistakes/%.asm hard-restart.inc
	cd mistakes && $(ASM) --dialect acme --prg $*.asm -o $*.prg

clean:
	rm -f demo.prg mistakes/*.prg

.PHONY: all clean
