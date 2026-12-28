ASM198X ?= asm198x
BUILD198X ?= build198x
PYTHON ?= python3
# The converter numbers sprites in this order.
SPRITES = ghost shock drop boo shoes maud guy lamp hint spot what moon leave
.PHONY: all art check clean
all: build/full-house.sms
# Build198x adds the header and checksum that the console looks for.
build/full-house.sms: build/full-house.bin
	$(BUILD198X) crt --machine sega-master-system --code $< -o $@ --force
build/full-house.bin: full-house.asm build/house.chr
	$(ASM198X) --dialect pasmonext --cpu z80 full-house.asm --sym=build/full-house.sym -o $@
build/house.chr: $(wildcard art/*) Makefile
	mkdir -p build
	$(BUILD198X) tiles --machine sega-master-system --palettes art/house.palettes \
	  --font "art/font.png: !'()*,-.0123456789:?ABCDEFGHIJKLMNOPQRSTUVWXYZ" \
	  --screen art/stage.png --front art/stage-front.png --recolour bg0:art/dark.png \
	  --screen art/curtain.png --front art/curtain-front.png --recolour bg0:art/dark.png \
	  --blocks art/heads.png --block-size 16x16 \
	  --sprite-size 8x16 $(foreach s,$(SPRITES),--sprites art/$(s).png) \
	  -o build --name house --force
# Only needed after changing draw-art.py. Needs Pillow.
art:
	$(PYTHON) draw-art.py
# Needs CORE, a folder holding the Master System build of Emu198x's browser core.
check: build/full-house.sms
	node check.mjs "$(CORE)" build/full-house.sms build/full-house.sym
clean:
	rm -rf build
