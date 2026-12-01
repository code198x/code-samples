# Build the program this unit's lesson shows, under its own name, so the
# lesson's run strip runs exactly the listing on the page.
BUILD198X ?= build198x

all: step-02.tap

step-02.tap: ../../meet-basic/unit-15/steps/step-02.bas
	rm -f $@
	$(BUILD198X) basic $< --machine sinclair-zx-spectrum -o $@

clean:
	rm -f step-02.tap

.PHONY: all clean
