# Build the program this unit's lesson shows, under its own name, so the
# lesson's run strip runs exactly the listing on the page.
BUILD198X ?= build198x

all: step-01.tap

step-01.tap: ../../meet-basic/unit-14/steps/step-01.bas
	rm -f $@
	$(BUILD198X) basic $< --machine sinclair-zx-spectrum -o $@

clean:
	rm -f step-01.tap

.PHONY: all clean
