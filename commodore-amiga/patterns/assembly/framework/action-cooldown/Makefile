ASM198X ?= asm198x
BUILD198X ?= build198x
.PHONY: all
all:
	mkdir -p build
	$(ASM198X) --dialect vasm --exe --sym=build/demo.sym demo.asm -o build/demo
	rm -f build/demo.adf
	$(BUILD198X) adf build/demo -o build/demo.adf --name cooldown --volume Cooldown
	$(ASM198X) --dialect vasm --exe --sym=build/custom.sym custom.asm -o build/custom
	rm -f build/custom.adf
	$(BUILD198X) adf build/custom -o build/custom.adf --name cooldown --volume Cooldown
	$(ASM198X) --dialect vasm --exe --sym=build/wrong.sym wrong.asm -o build/wrong
	rm -f build/wrong.adf
	$(BUILD198X) adf build/wrong -o build/wrong.adf --name cooldown --volume Cooldown
	$(ASM198X) --dialect vasm --exe --sym=build/repaired.sym repaired.asm -o build/repaired
	rm -f build/repaired.adf
	$(BUILD198X) adf build/repaired -o build/repaired.adf --name cooldown --volume Cooldown
