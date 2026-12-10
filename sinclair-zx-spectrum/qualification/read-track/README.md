# Guest Read Track boundaries

This MIT fixture is cold-loaded from DISK/DIAG.BIN through the +3 ROM. The Z80
then seeks to cylinder 39 and reads authored fields using the public FDC ports.
The host observes RAM; it does not inject code, restore a snapshot or drive the
controller on behalf of the guest.

`fixture.py` freezes six cases: N0 DTL1/127, N5, commanded N0/recorded N2,
represented 128-byte data against N2, and reversed two fields with EOT3 wrap.
The builder takes a freshly mastered standard 180 KiB Build198x disk. It retains
all first 39 tracks' bytes except for the explicit 512-byte EDSK length metadata,
and replaces track39. The small loader/CODE files fit in the preserved tracks;
the umbrella verifier checks the original filesystem and exact boot payloads.
This is fixture rearrangement, not a production mastering option.

A checked-in `case.inc` selects N0/DTL1 for standalone sample builds.
The recipe writes a case-specific `case.inc` with nine command bytes alongside a copy of
`diagnostic.asm`; Asm198x assembles that source at $8000. Build198x `plus3`
masters `loader.bas` and CODE, then `fixture.make` authors the EDSK test track.
`$7000`/`$7001` receive a constructed completion signature; `$7002` holds the
returned payload length; `$7004` counts seven result bytes. `$7010` holds the
result and `$7017` the subsequent Sense Drive Status. Payload is captured at
`$a000`, bounded below `$e000`. Polling is bounded by the runner's emulated-frame
and host limits; send/receive helpers also have finite polling counters.

From a checkout of the private 198x family repository, use the read-track guest script in its qualification runner (unpublished) with
explicit released tool manifest and local English v4.0 firmware. Its README and
retained evidence document exact commands, versions, expectations and reference
observations. These are regression expectations for the current sector-image
model. They do not establish physical timing, raw gaps/flux or all Read Track
semantics. Firmware is never included.

Run fixture checks here with `python3.14 -m unittest test_fixture`.


The v2 umbrella campaign also calls the additive `missing_entry_case()` fixture.
Its track39 EDSK table entry is zero and there is no track block. This is a valid
container omission decoded as an empty track placeholder, not a raw missing DAM
or ID mark. The guest seeds16 bytes of $c3 at $a000 before command service. The
new case must return zero payload bytes, leave those guards unchanged, drain
seven result bytes, recover with a real next command and signal completion.
The existing `cases()` list and checked-in N0/DTL1 default remain unchanged.
The missing-entry raw reference result is recorded separately from the released
Emu regression expectation; no physical search-time or chip equivalence follows.

The v3 campaign additionally calls `reverse_size_case()`: the guest commands N2
(512 bytes) while the EDSK descriptor records N0 with128 data bytes. The existing
program and standalone default are unchanged. The host checks the full512-byte
Emu-model transfer, including every zero-padding byte after the128 represented
bytes, all seven result bytes and recovery. Independent MAME observations remain
separate; this does not establish magnetic field length or hardware CRC/timing.

`n2_dtl_cases()` adds the v4 paired contrast: an ordinary recorded N2 field
with 512 represented bytes of $21, commanded as N2 with DTL255 and DTL1.
The native test track is identical; only the last guest command byte differs.
The umbrella campaign checks every byte, all seven results and command recovery,
and compares the pair within each runtime. This is bounded sector-image evidence.

`n0_dtl_cases()` completes the v5 N0 DTL boundary values: 0, 128 and 255,
beside the existing 1 and 127 cases. All five use identical recorded N0 fields
with 128 represented bytes of $21; only the final guest command byte changes.
The umbrella checks every returned byte, seven results and recovery, then
compares the five cases within each runtime. Hardware timing remains unqualified.

`ordinary_size_cases()` adds matching commanded/recorded N1, N3 and N4 fields
for the v6 campaign, completing ordinary N0–5 sizes beside existing N0/N2/N5.
Single R1 fields contain 256, 1024 and 2048 bytes of $21, with EOT1 and DTL255.
The guest transfers every byte and all seven results before a following command.
N6/N7 density/safety and other field/order/timing questions remain separate.

`duplicate_id_cases()` adds the v7 physical-order contrast: two fields both
recorded R1/N2, with EOT2 and DTL255. Distinct 512-byte payloads of $21/$22
are reversed in the second disk. Commands and native descriptors are identical;
only the physical payload order changes. The guest must return both copies,
drain seven results and recover with a following command. This does not qualify
all duplicate-ID software or physical timing.

`distinct_id_cases()` adds physical R1/$21 then R2/$22, and the reversed
R2/$22 then R1/$21 order. Both command R1/N2, EOT2, DTL255 and carry two512-byte
fields. ID descriptors and data move together; boot tracks and guest command stay
identical. This differs from `reverse-wrap`, which consumes three fields. The
umbrella v8 campaign records complete payload/results per engine; no raw timing
or whole-operation claim follows from this finite sector-image fixture.
