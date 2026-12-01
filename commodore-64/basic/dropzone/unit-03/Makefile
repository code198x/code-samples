# Build the program this unit's lesson shows, under its own name, so the
# lesson's run strip runs exactly the listing on the page.
BUILD198X ?= build198x

all: thrust.prg

thrust.prg: thrust.bas
	rm -f $@
	$(BUILD198X) basic $< --machine commodore-c64 -o $@

clean:
	rm -f thrust.prg

.PHONY: all clean
