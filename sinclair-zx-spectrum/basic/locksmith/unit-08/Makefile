# Build the program this unit's lesson shows, under its own name, so the
# lesson's run strip runs exactly the listing on the page.
BUILD198X ?= build198x

all: locksmith.tap

locksmith.tap: ../teaching/finished/locksmith.bas
	rm -f $@
	$(BUILD198X) basic $< --machine sinclair-zx-spectrum -o $@

clean:
	rm -f locksmith.tap

.PHONY: all clean
