"""Run the hard-restart routines on Emu198x's C64 and record what they do.

Every program is built from hard-restart.inc and run on a PAL C64 booted
from its own ROMs, each started with a typed RUN:

- ownership: the routines aimed at a RAM copy of a voice, to show which
  bytes they write and which registers they keep;
- probe: the routines on voice 3 with the screen blanked, sampling ENV3
  ($D41C) around a note start for the hard restart and for the two
  mistakes, with the first mistake at sustain 14;
- sweep: the first mistake at sustain 15, with the gate cleared on each of
  nine neighbouring cycles;
- demo and the two mistakes: the maintained programs, with the envelope
  level each one logs every frame and their audio captured and measured.

Results are emulator observations, not original-hardware measurements.
Nobody has listened to the captured audio as part of this check.
"""
import argparse
import hashlib
import importlib.util
import json
import shutil
import subprocess
import sys
import wave
from array import array
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
# The assembler every program is built with; main() sets it from --assembler.
ASSEMBLER = 'asm198x'
# Each program the machine loads, relative to the output folder.
PROGRAMS = ('ownership/ownership.prg', 'probe/probe.prg',
            *(f'sweep/sweep-{later}.prg' for later in range(9)), 'demo/demo.prg',
            'regate-in-place/regate-in-place.prg', 'gate-off-only/gate-off-only.prg',
            'pluck/pluck.prg', 'pluck-lead1/pluck-lead1.prg')
# The maintained programs: output name and source, relative to ROOT.
MAINTAINED = (('demo', 'demo.asm'), ('regate-in-place', 'mistakes/regate-in-place.asm'),
              ('gate-off-only', 'mistakes/gate-off-only.asm'))
# The page's "make it your own" edits to demo.asm, applied exactly as shown.
PLUCK = ('''    ldx #$00                        ; attack 0, decay 0
    ldy #$f8                        ; sustain 15, release 8
''', '''    ldx #$09                        ; attack 0, decay 9
    ldy #$48                        ; sustain 4, release 8
''')
LEAD1 = ('HR_LEAD     = 2 ', 'HR_LEAD     = 1 ')
VARIANTS = {'pluck': (PLUCK,), 'pluck-lead1': (PLUCK, LEAD1)}
PAL_HZ = 985_248          # PAL C64 system clock (phi2)
FRAME_CYCLES = 312 * 63   # PAL VIC-II frame: 312 lines of 63 cycles
NOTES, NOTE_FRAMES, HR_LEAD = 16, 8, 2

STUB = '''* = $0801
    !byte $0b, $08, $0a, $00, $9e
    !text "2064"
    !byte $00, $00, $00
* = $0810
'''

OWNERSHIP = STUB + '''SID_VOICE = $0c07          ; mirror + 7: a RAM stand-in for voice 2
start:
    lda #$20
    ldx #$12
    ldy #$34
    jsr hr_instrument
    stx after + 0
    sty after + 1
    ldx #$56
    ldy #$78
    jsr hr_gate_off
    stx after + 2
    sty after + 3
    ldx #31
copy1:
    lda mirror, x
    sta snap1, x
    dex
    bpl copy1
    lda #$11
    ldx #$67
    ldy #$9a
    jsr hr_note_on
    stx after + 4
    sty after + 5
    ldx #31
copy2:
    lda mirror, x
    sta snap2, x
    dex
    bpl copy2
    lda #1
    sta done
hold:
    jmp hold
!source "hard-restart.inc"
* = $0c00
mirror: !fill 32, $a5
snap1: !fill 32, 0
snap2: !fill 32, 0
after: !fill 6, 0
done: !byte 0
'''

# Each case plays C4 with sawtooth, attack 0, decay 0 and the stated
# sustain/release, holds it for six frames, prepares the next note as the
# case describes, then starts C4 again and samples ENV3.
PROBE = STUB + '''SID_VOICE = $d40e          ; voice 3, whose envelope ENV3 reports
PTR = $fb
start:
    sei
    lda #$0b                ; blank the screen so no VIC-II DMA pauses the samples
    sta $d011
    ldy #2
    jsr wait_frames
    lda #$0f
    sta $d418
    lda #$20                ; sawtooth; attack 0, decay 0; sustain 15, release 8
    ldx #$00
    ldy #$f8
    jsr hr_instrument
    jsr hr_gate_off
    ldy #2
    jsr wait_frames

    ; Hard restart two frames before the note.
    jsr hold_note
    jsr hr_gate_off
    ldy #2
    jsr wait_frames
    lda #<hr2
    ldx #>hr2
    jsr start_and_sample

    ; Hard restart one frame before the note.
    jsr hold_note
    jsr hr_gate_off
    ldy #1
    jsr wait_frames
    lda #<hr1
    ldx #>hr1
    jsr start_and_sample

    ; Mistake: the gate clears two frames early; the envelope settings stay.
    jsr hold_note
    lda hr_wave
    sta SID_VOICE + 4
    ldy #2
    jsr wait_frames
    lda #<gate_only
    ldx #>gate_only
    jsr start_and_sample

    ; Mistake: the gate clears and sets a few cycles apart, sustain 14.
    lda #$20
    ldx #$00
    ldy #$e8
    jsr hr_instrument
    jsr hold_note
    lda hr_wave
    sta SID_VOICE + 4
    lda #<regate14
    ldx #>regate14
    jsr start_and_sample

    lda #1
    sta done
hold:
    jmp hold

; Start C4 and hold it for six frames.
hold_note:
    lda #$11
    ldx #$67
    jsr hr_note_on
    ldy #6
    jmp wait_frames

; A/X = record address. Record layout: +0 ENV3 just before the note,
; +1 ENV3 just after it, +2/+3 polls before ENV3 changed, +4 to +259
; fast samples, +260 to +269 one sample a frame.
start_and_sample:
    sta PTR
    stx PTR + 1
    ldy #0
    lda $d41c
    sta (PTR), y
    lda #$11
    ldx #$67
    jsr hr_note_on
    lda $d41c
    ldy #1
    sta (PTR), y
    jsr wait_change
    tya
    ldy #3
    sta (PTR), y
    txa
    dey
    sta (PTR), y
    lda PTR
    clc
    adc #4
    sta PTR
    bcc fast_ready
    inc PTR + 1
fast_ready:
    jsr sample_fast
    inc PTR + 1
    ldy #0
frame_loop:
    jsr wait_frame
    lda $d41c
    sta (PTR), y
    iny
    cpy #10
    bne frame_loop
    rts

!source "hard-restart.inc"

* = $0e00                   ; one page, so no branch crosses a page boundary
; X/Y = number of 15-cycle polls before ENV3 differed from A.
wait_change:
    sta reference
    ldx #0
    ldy #0
change_loop:
    lda $d41c               ; 4
    cmp reference           ; 4
    bne change_end          ; 2
    inx                     ; 2
    bne change_loop         ; 3
    iny
    bne change_loop
change_end:
    rts
; 256 ENV3 samples, 15 cycles apart, into (PTR).
sample_fast:
    ldy #0
fast_loop:
    lda $d41c               ; 4
    sta (PTR), y            ; 6
    iny                     ; 2
    bne fast_loop           ; 3
    rts
wait_frames:
    jsr wait_frame
    dey
    bne wait_frames
    rts
wait_frame:
    lda $d012
    cmp #$ff
    bne wait_frame
frame_end:
    lda $d012
    cmp #$ff
    beq frame_end
    rts
reference: !byte 0

* = $1000
hr2: !fill 270, 0
* = $1200
hr1: !fill 270, 0
* = $1400
gate_only: !fill 270, 0
* = $1600
regate14: !fill 270, 0
done: !byte 0
'''
CASES = ('hr2', 'hr1', 'gate_only', 'regate14')

# The same mistake with sustain 15, where the cycle the gate clears decides
# what happens. At decay rate 0 the envelope's rate counter matches every nine
# cycles, so nine programs, each clearing the gate one cycle later than the
# last, cover every case.
SWEEP_CYCLES = 9
SWEEP = PROBE[:PROBE.index('    ; Hard restart two frames')] + '''    jsr hold_note
PAD
    lda hr_wave
    sta SID_VOICE + 4
    lda #<regate15
    ldx #>regate15
    jsr start_and_sample
''' + PROBE[PROBE.index('''
    lda #1
    sta done'''):PROBE.index('* = $1000')] + '''* = $1000
regate15: !fill 270, 0
done: !byte 0
'''


def sweep_source(later):
    """The sweep program that clears the gate `later` cycles after the first."""
    cycles = later + 2      # the shortest delay an instruction can make
    odd = cycles % 2
    pad = ['    bit $ea                 ; 3'] * odd
    pad += ['    nop                     ; 2'] * ((cycles - 3 * odd) // 2)
    return SWEEP.replace('PAD', '\n'.join(pad))


def sha(path):
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()


def assemble(source, output, name):
    output.mkdir(parents=True, exist_ok=True)
    prg = output / (name + '.prg')
    symbols = output / (name + '.sym')
    listing = output / (name + '.lst.json')
    subprocess.run([ASSEMBLER, '--dialect', 'acme', '--prg', '-I', str(ROOT),
                    '--sym=' + str(symbols),
                    '--listing-json=' + str(listing), str(source), '-o', str(prg)],
                   check=True, capture_output=True, cwd=Path(source).parent)
    table = {}
    for line in symbols.read_text().splitlines():
        label, value = line.split(' = $')
        table[label] = int(value, 16)
    return prg, table, json.loads(listing.read_text())


def write_variant(output, name):
    """Write demo.asm with the variant's edits applied, each exactly once."""
    text = (ROOT / 'demo.asm').read_text()
    for old, new in VARIANTS[name]:
        assert text.count(old) == 1, (name, old)
        text = text.replace(old, new)
    output.mkdir(parents=True, exist_ok=True)
    path = output / (name + '.asm')
    path.write_text(text)
    return path


def write_sweep(output, later):
    """Write and assemble one of the sweep's programs."""
    output.mkdir(parents=True, exist_ok=True)
    source = output / f'sweep-{later}.asm'
    source.write_text(sweep_source(later))
    return assemble(source, output, source.stem)


def build_programs(assembler, output):
    """Assemble every program the record lists into output, without the emulator."""
    global ASSEMBLER
    ASSEMBLER = assembler
    out = Path(output).resolve()
    for name, text in (('ownership', OWNERSHIP), ('probe', PROBE)):
        (out / name).mkdir(parents=True, exist_ok=True)
        (out / name / (name + '.asm')).write_text(text)
        assemble(out / name / (name + '.asm'), out / name, name)
    for later in range(SWEEP_CYCLES):
        write_sweep(out / 'sweep', later)
    for name, source in MAINTAINED:
        assemble(ROOT / source, out / name, name)
    for name in VARIANTS:
        assemble(write_variant(out / name, name), out / name, name)


def evidence_bytes():
    """The shared evidence module, loaded only when recording."""
    found = importlib.util.spec_from_file_location(
        'evidence_bytes', ROOT.parents[4] / 'scripts/evidence_bytes.py')
    value = importlib.util.module_from_spec(found)
    found.loader.exec_module(value)
    return value


def run(emulator, prg, output, name, frames, reads, audio=None):
    """Type RUN after the PRG import, run, then read memory (and audio)."""
    script = [] if audio is None else [{'action': 'clear_audio_capture'}]
    for key in ['R', 'U', 'N', 'RETURN']:
        for pressed, hold in [(True, 4), (False, 3)]:
            script += [{'action': 'input', 'events': [{'Key': {'name': key, 'pressed': pressed}}]},
                       {'action': 'run_frames', 'frames': hold}]
    script.append({'action': 'run_frames', 'frames': frames})
    script += [{'action': 'memory_read', 'addr': addr, 'len': length} for addr, length in reads]
    if audio is not None:
        script.append({'action': 'save_audio_capture', 'path': str(audio)})
    path = output / (name + '.script.json')
    path.write_text(json.dumps(script, indent=2) + '\n')
    result = subprocess.run([str(emulator), '--model', 'pal', '--load', str(prg),
                             '--script', str(path)], capture_output=True, text=True, check=True)
    report = json.loads(result.stdout)
    assert report['boot_detected'], report['boot_reason']
    return [o['bytes'] for o in report['observations'] if o['kind'] == 'memory_read']


def check_costs(listing):
    labels = {item['name']: item for item in listing['labels']}
    costs = {}
    for name, size, cycles in [('hr_instrument', 10, 18), ('hr_gate_off', 15, 24),
                               ('hr_note_on', 27, 40)]:
        item = labels[name]
        assert item['bytes'] == size, (name, item)
        assert item['cycles'] == {'min': cycles, 'max': cycles}, (name, item)
        costs[name] = {'bytes': size, 'cycles_through_rts': cycles}
    print('PASS listing costs', costs, flush=True)
    return costs


def check_ownership(emulator, output):
    output.mkdir(parents=True, exist_ok=True)
    source = output / 'ownership.asm'
    source.write_text(OWNERSHIP)
    prg, symbols, listing = assemble(source, output, 'ownership')
    snap1, snap2, after, done = run(emulator, prg, output, 'ownership', 20, [
        (symbols['snap1'], 32), (symbols['snap2'], 32), (symbols['after'], 6),
        (symbols['done'], 1)])
    assert done == [1]
    untouched = [0xa5] * 7

    def voice(*registers):
        return untouched + list(registers) + [0xa5] * 18
    # Pulse width (+2, +3) is never written.
    assert snap1 == voice(0xa5, 0xa5, 0xa5, 0xa5, 0x20, 0x00, 0x00), snap1
    assert snap2 == voice(0x67, 0x11, 0xa5, 0xa5, 0x21, 0x12, 0x34), snap2
    assert after == [0x12, 0x34, 0x56, 0x78, 0x67, 0x9a], after
    print('PASS ownership: only voice bytes +0, +1 and +4 to +6 change; X and Y kept',
          flush=True)
    return {'source_sha256': sha(source), 'prg_sha256': sha(prg),
            'after_gate_off': snap1[7:14], 'after_note_on': snap2[7:14]}


def check_probe(emulator, output):
    output.mkdir(parents=True, exist_ok=True)
    source = output / 'probe.asm'
    source.write_text(PROBE)
    prg, symbols, listing = assemble(source, output, 'probe')
    # memory_read returns at most 256 bytes, so read each record in two parts.
    reads = [part for name in CASES
             for part in ((symbols[name], 256), (symbols[name] + 256, 14))]
    values = run(emulator, prg, output, 'probe', 200, reads + [(symbols['done'], 1)])
    assert values[-1] == [1]
    cases = {}
    for index, name in enumerate(CASES):
        record = values[2 * index] + values[2 * index + 1]
        assert len(record) == 270, (name, len(record))
        polls = record[2] | record[3] << 8
        cases[name] = {
            'env3_before_note': record[0], 'env3_after_note_on': record[1],
            'polls_before_change': polls,
            'ms_before_change': round(polls * 15 / PAL_HZ * 1000, 2),
            'fast_samples': record[4:260], 'frame_samples': record[260:270]}
    # The hard restart: the envelope is at zero when the note starts, and the
    # attack starts at once and climbs to peak.
    for name in ('hr2', 'hr1'):
        case = cases[name]
        assert case['env3_before_note'] == 0, (name, case['env3_before_note'])
        assert case['polls_before_change'] < 20, (name, case['polls_before_change'])
        fast = case['fast_samples']
        assert fast[0] < 0x10 and max(fast) >= 0xfe, (name, fast[:8])
        rise = fast.index(max(fast))
        assert all(b >= a for a, b in zip(fast, fast[1:rise + 1])), (name, fast)
        case['rise_cycles'] = rise * 15
        assert case['frame_samples'] == [0xff] * 10, (name, case['frame_samples'])
    print(f"PASS hard restart: ENV3 was 0 before the note and changed after "
          f"{cases['hr2']['polls_before_change']} polls; peak within "
          f"{cases['hr2']['rise_cycles']} cycles (one-frame lead: "
          f"{cases['hr1']['polls_before_change']} polls, {cases['hr1']['rise_cycles']} cycles)",
          flush=True)
    # Gate cleared early, settings kept: the note starts from a partly
    # released level and the attack waits for the rate counter to wrap.
    gate = cases['gate_only']
    assert 0x40 <= gate['env3_before_note'] < 0xff, gate['env3_before_note']
    assert gate['ms_before_change'] > 10, gate['ms_before_change']
    assert gate['frame_samples'][-1] == 0xff, gate['frame_samples']
    print(f"PASS gate off only: ENV3 was ${gate['env3_before_note']:02X} before the note; "
          f"the attack began {gate['ms_before_change']} ms after the gate", flush=True)
    # Re-gated in place at sustain 14, the note never drops far below its own
    # level: the release may take one step before the attack.
    kept = cases['regate14']
    lowest = min(kept['fast_samples'] + kept['frame_samples'])
    assert lowest >= 0xed, kept
    assert kept['frame_samples'][-1] == 0xee, kept['frame_samples']
    print(f"PASS re-gated in place, sustain 14: ENV3 never read below ${lowest:02X}",
          flush=True)
    return {'source_sha256': sha(source), 'prg_sha256': sha(prg), 'cases': cases}


def check_sweep(emulator, output):
    """Re-gate a sustain-15 note on nine neighbouring cycles."""
    results = []
    for later in range(SWEEP_CYCLES):
        prg, symbols, listing = write_sweep(output, later)
        first, second, done = run(emulator, prg, output, prg.stem, 60, [
            (symbols['regate15'], 256), (symbols['regate15'] + 256, 14), (symbols['done'], 1)])
        assert done == [1], later
        record = first + second
        polls = record[2] | record[3] << 8
        tail = set(record[260:270])
        assert tail in ({0}, {0xff}), (later, record)
        results.append({'cycles_later': later, 'prg_sha256': sha(prg),
                        'env3_after_note_on': record[1],
                        'ms_before_change': round(polls * 15 / PAL_HZ * 1000, 2),
                        'silent': tail == {0}})
    survived = [r['cycles_later'] for r in results if not r['silent']]
    assert 0 < len(survived) < SWEEP_CYCLES, results
    # A silent note holds $FF, then drops to 0 when the rate counter wraps. A
    # note survives because the release took a step, to $FE, first.
    for result in results:
        assert result['env3_after_note_on'] == (0xff if result['silent'] else 0xfe), result
    waits = [r['ms_before_change'] for r in results if r['silent']]
    print(f"PASS re-gated in place, sustain 15: of {SWEEP_CYCLES} neighbouring cycles, "
          f"{len(waits)} silenced the note {min(waits)}-{max(waits)} ms after the gate "
          f"and {len(survived)} let it survive", flush=True)
    return results


def levels(path):
    with wave.open(str(path)) as stream:
        assert stream.getsampwidth() == 2 and stream.getnchannels() == 1
        rate = stream.getframerate()
        samples = array('h', stream.readframes(stream.getnframes()))
    if sys.byteorder != 'little':
        samples.byteswap()
    window = rate // 200
    result = []
    for start in range(0, len(samples) - window, window):
        chunk = samples[start:start + window]
        centre = sum(chunk) / window
        result.append((sum((s - centre) ** 2 for s in chunk) / window) ** 0.5)
    return result


def check_program(emulator, output, name, source):
    """Run one maintained program; return its ENV3 log and audio measurements."""
    prg, symbols, listing = assemble(ROOT / source, output, name)
    audio = output / (name + '.wav')
    log, done = run(emulator, prg, output, name, 200,
                    [(symbols['env_log'], NOTES * NOTE_FRAMES), (symbols['done'], 1)], audio)
    assert done == [1], name
    level = levels(audio)
    loud = max(level)
    # The tune runs from the first run of 10 or more 5 ms windows above a
    # quarter of the loudest level (writing $D418 earlier makes a brief
    # click) to the last window above a quarter. Count runs of windows below
    # 2% of the loudest.
    first = next(i for i in range(len(level) - 10)
                 if all(v > loud / 4 for v in level[i:i + 10]))
    last = max(i for i, v in enumerate(level) if v > loud / 4)
    quiet, runs, inside = [v < loud * 0.02 for v in level[first:last + 1]], 0, False
    for q in quiet:
        runs += q and not inside
        inside = q
    lowest = min(level[first:last + 1]) / loud
    return {'prg_sha256': sha(prg), 'wav_sha256': sha(audio), 'env3_per_frame': log,
            'tune_ms': (last - first + 1) * 5, 'silent_gaps_in_tune': runs,
            'lowest_level_in_tune': round(lowest, 3)}


def check_programs(emulator, output):
    output.mkdir(parents=True, exist_ok=True)
    result = {name: check_program(emulator, output / name, name, source)
              for name, source in MAINTAINED}
    notes = [list(range(n * NOTE_FRAMES, (n + 1) * NOTE_FRAMES)) for n in range(NOTES)]
    demo = result['demo']['env3_per_frame']
    # Each note holds at peak, then reads 0 for the HR_LEAD frames before
    # the next one.
    for frames in notes:
        held = [demo[i] for i in frames[:NOTE_FRAMES - HR_LEAD]]
        gap = [demo[i] for i in frames[NOTE_FRAMES - HR_LEAD:]]
        assert held == [0xff] * len(held) and gap == [0] * HR_LEAD, (frames, demo)
    assert result['demo']['silent_gaps_in_tune'] == NOTES - 1, result['demo']
    # env_log counts the player's frames, not the machine's. If wait_frame
    # misses one, only the length of the tune shows it.
    frames_heard = NOTES * NOTE_FRAMES - HR_LEAD
    expected_ms = frames_heard * FRAME_CYCLES / PAL_HZ * 1000
    assert abs(result['demo']['tune_ms'] - expected_ms) < 15, (result['demo'], expected_ms)
    print(f"PASS demo: ENV3 read 0 on the last {HR_LEAD} frames of all {NOTES} notes; "
          f"the audio has {NOTES - 1} silent gaps between them and lasts "
          f"{result['demo']['tune_ms']} ms ({frames_heard} frames)", flush=True)
    # Re-gated in place, some notes go silent: which ones depends on the cycle
    # the gate clears. The first frame of a note can still read the level
    # before it, so judge each note by the rest. A silent note frees the
    # envelope, so the note after it always sounds.
    regate = result['regate-in-place']
    log = regate['env3_per_frame']
    rest = [{log[i] for i in frames[1:]} for frames in notes]
    silent = [number for number, values in enumerate(rest, 1) if values == {0}]
    full = [number for number, values in enumerate(rest, 1) if values == {0xff}]
    regate['silent_notes'] = silent
    assert silent and sorted(silent + full) == list(range(1, NOTES + 1)), log
    assert all(number + 1 not in silent for number in silent), log
    # A silent last note comes after the last loud one, outside the tune.
    assert regate['silent_gaps_in_tune'] == len(silent) - (NOTES in silent), regate
    print(f"PASS re-gate in place: ENV3 read 0 from the second frame of notes {silent}; "
          f"the other {len(full)} held $FF", flush=True)
    gate = result['gate-off-only']
    log = gate['env3_per_frame']
    starts = [log[frames[0]] for frames in notes[1:]]
    late = sum(level < 0xff for level in starts)
    before = sorted({log[frames[-1]] for frames in notes})
    gate['later_notes_below_peak_one_frame_in'] = late
    gate['env3_last_frame_before_each_note'] = before
    assert gate['silent_gaps_in_tune'] == 0, gate
    assert all(0x40 <= level < 0xff for level in before), before
    assert late >= NOTES // 2, starts
    print(f"PASS gate off only: no silent gap; ENV3 fell only to {before} before each note; "
          f"{late} of {NOTES - 1} later notes were still below peak a frame after the "
          f"gate set", flush=True)
    for name in VARIANTS:
        result[name] = check_program(emulator, output / name, name,
                                     write_variant(output / name, name))
    # Decay 9, sustain 4: with a two-frame lead every note still starts from
    # zero, but the fall starts late: the first lead frame still reads the
    # level of the frame before.
    pluck = result['pluck']
    log = pluck['env3_per_frame']
    assert all(log[frames[-1]] == 0 for frames in notes), log
    held = sum(log[frames[-2]] == log[frames[-3]] for frames in notes)
    pluck['notes_not_yet_falling_one_frame_after_gate_off'] = held
    assert held >= NOTES // 2, log
    # The envelope reaches zero only briefly here, so the audio check is
    # recorded, not asserted.
    print(f"PASS pluck: ENV3 read 0 on the last frame of all {NOTES} notes; on {held} notes "
          f"it had not yet fallen one frame after hr_gate_off", flush=True)
    # The same instrument with a one-frame lead: the next note starts before
    # the envelope reaches zero.
    short = result['pluck-lead1']
    log = short['env3_per_frame']
    before = [log[frames[-1]] for frames in notes]
    short['env3_last_frame_before_each_note'] = before
    assert sum(level > 0x40 for level in before) >= NOTES - 1, before
    print(f"PASS pluck, one-frame lead: ENV3 on the last frame before each note "
          f"ranged ${min(before):02X}-${max(before):02X}; "
          f"{short['silent_gaps_in_tune']} silent gaps", flush=True)
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--emulator', type=Path, required=True,
                        help='emu198x-c64 binary with C64 ROMs configured')
    parser.add_argument('--assembler', default='asm198x')
    parser.add_argument('--output', type=Path, required=True)
    args = parser.parse_args()
    global ASSEMBLER
    ASSEMBLER = args.assembler
    out = args.output.resolve()
    out.mkdir(parents=True, exist_ok=True)
    _, _, listing = assemble(ROOT / 'demo.asm', out / 'costs', 'demo')
    report = {
        'target': 'C64 PAL (breadbin, 6581 SID), booted from its ROMs; '
                  'PRG imported, started with RUN',
        'emulator_sha256': sha(args.emulator),
        'sources': {str(p.relative_to(ROOT)): sha(p)
                    for p in sorted(ROOT.glob('**/*.asm')) if 'verification' not in p.parts},
        'includes': {p.name: sha(p) for p in sorted(ROOT.glob('*.inc'))},
        'costs': check_costs(listing),
        'ownership': check_ownership(args.emulator, out / 'ownership'),
        'probe': check_probe(args.emulator, out / 'probe'),
        'sweep': check_sweep(args.emulator, out / 'sweep'),
        'limits': 'Emulator observations; no original-hardware measurement or listening '
                  'claim. The sustain-15 silence follows the $FF-to-$00 envelope flip that '
                  'reSID documents, as this emulator models it.',
        'status': 'passed',
    }
    report['runs'] = check_programs(args.emulator, out)
    evidence = evidence_bytes()
    report['assembler_sha256'] = sha(shutil.which(args.assembler) or args.assembler)
    # Each program the machine loads, so the checker can rebuild it.
    report['programs'] = {name: sha(out / name) for name in PROGRAMS}
    report['tools'] = {'assembler': evidence.tool_identity(args.assembler),
                       'emulator': evidence.tool_identity(args.emulator)}
    (out / 'results.json').write_text(json.dumps(report, indent=2) + '\n')


if __name__ == '__main__':
    main()
