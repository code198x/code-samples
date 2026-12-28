BUILD198X ?= build198x
.PHONY: all clean
all: build/fairway.uef
build/fairway.uef: fairway.bas
	mkdir -p build
	$(BUILD198X) basic fairway.bas --machine acorn-bbc-micro --name FAIRWAY --force -o build/fairway.uef
clean:
	rm -rf build
