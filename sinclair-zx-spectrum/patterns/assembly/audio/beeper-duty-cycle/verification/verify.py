"""Run the duty-cycle programs, time every speaker write and measure the audio.

For each program the recorder:

- takes static T-state counts for one pass and one tick step from the
  assembler's own cycle listing;
- loads the snapshot, stops at every speaker OUT and reads the machine's
  clock and the value written, so each pulse is timed to the T-state;
- compares those writes with a model of the routine built from the
  assembled note list and width tables;
- runs the program again at normal speed, captures its audio and measures
  each note's duty cycle (time high divided by period) from the WAV;
- for the demo, also loads the tape through the ROM and checks it finishes.

The emulator needs a configured 48K ROM. Nothing here is listened to.
"""
import argparse
import hashlib
import importlib.util
import json
import re
import shutil
import subprocess
import sys
import wave
from array import array
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SPECTRUM = ROOT.parents[3]
SAMPLES = SPECTRUM.parent
spec = importlib.util.spec_from_file_location(
    'transport', SPECTRUM / 'basic/meet-basic/opening/verification/verify.py')
transport = importlib.util.module_from_spec(spec)
spec.loader.exec_module(transport)

ASSEMBLER = 'asm198x'
PROGRAMS = ('demo', 'custom', 'wrong-contended', 'wrong-tick')
# The one line each variant changes, after its two-line header comment.
VARIANTS = {
    'custom': ('PITCH   equ     512             ; about 427 Hz: 128 passes per cycle',
               'PITCH   equ     1024            ; about 854 Hz: 64 passes per cycle'),
    'wrong-contended': ('    org     32768',
                        '    org     24576           ; WRONG: $6000 is contended memory'),
    'wrong-tick': ('    include "duty-tone.inc"',
                   '    include "wrong-tick.inc"   ; WRONG: unbalanced tick step'),
}
CLOCK_HZ = 3_500_000           # 48K Spectrum CPU clock
TICKS_PER_T = 4                # Emu198x counts 14 MHz master ticks


def sha(file):
    return hashlib.sha256(Path(file).read_bytes()).hexdigest()


def assemble(source, output):
    """Assemble one program as program.{bin,sna,tap,sym} in output."""
    output.mkdir(parents=True, exist_ok=True)
    for flag, suffix in [('', 'bin'), ('--sna', 'sna'), ('--tapbas', 'tap')]:
        subprocess.run([ASSEMBLER, '--dialect', 'pasmonext', '--cpu', 'z80',
                        *([flag] if flag else []), '--sym=program.sym',
                        str(source.resolve()), '-o', 'program.' + suffix],
                       check=True, capture_output=True, cwd=output)
    return {name: int(value, 16) for name, value in
            re.findall(r'^(\w+) = \$(\w+)', (output / 'program.sym').read_text(), re.M)}


def build_programs(assembler, output):
    """Assemble every program the record lists, without the emulator."""
    global ASSEMBLER
    ASSEMBLER = assembler
    out = Path(output).resolve()
    for name in PROGRAMS:
        assemble(ROOT / f'{name}.asm', out / name)
    assemble(ROOT / 'demo.asm', out / 'tape')     # the tape the ROM loads


def check_variants():
    """Each variant is the demo with exactly one line changed."""
    demo = (ROOT / 'demo.asm').read_text().splitlines()[2:]
    for name, (before, after) in VARIANTS.items():
        lines = (ROOT / f'{name}.asm').read_text().splitlines()[2:]
        changed = [(a, b) for a, b in zip(demo, lines) if a != b]
        assert len(lines) == len(demo) and changed == [(before, after)], (name, changed)


def static_counts(routine, output):
    """Per-line cycles from Asm198x's listing of the routine on its own."""
    output.mkdir(parents=True, exist_ok=True)
    listing = output / (routine.stem + '.lst.json')
    subprocess.run([ASSEMBLER, '--dialect', 'pasmonext', '--cpu', 'z80',
                    f'--listing-json={listing.name}', str(routine.resolve()),
                    '-o', routine.stem + '.bin'],
                   check=True, capture_output=True, cwd=output)
    source = routine.read_text().splitlines()
    rows = []
    for line in json.loads(listing.read_text())['lines']:
        if 'cycles' in line:
            text = source[line['line'] - 1].split(';')[0].split()
            rows.append((' '.join(text), line['cycles']['min'], line['cycles']['max']))
    start = next(i for i, row in enumerate(rows) if row[0] == 'add hl,de')
    out = next(i for i, row in enumerate(rows) if row[0] == 'out ($fe),a')
    loop = next(i for i, row in enumerate(rows) if row[0] == 'jr nz,dt_pass')
    back = next(i for i, row in enumerate(rows) if row[0] == 'jp dt_pass')
    to_out = sum(row[2] for row in rows[start:out])
    pass_t = sum(row[2] for row in rows[start:loop + 1])
    # From the start of one OUT, through the not-taken branch and the step,
    # to the start of the next OUT. Conditional exits in the step are not taken.
    step_t = (sum(row[2] for row in rows[out:loop]) + rows[loop][1]
              + sum(row[1] for row in rows[loop + 1:back + 1]) + to_out)
    return {'pass_t_states': pass_t, 'out_to_out_across_tick_step': step_t,
            'add_to_out': to_out}


def notes_from_binary(binary, symbols):
    """The note list and width tables exactly as assembled."""
    data = binary.read_bytes()
    base = symbols['start']            # each program starts at its org
    def byte(addr):
        return data[addr - base]
    notes, addr = [], symbols['notes']
    while True:
        pitch = byte(addr) | byte(addr + 1) << 8
        if pitch == 0:
            return notes
        table = byte(addr + 2) | byte(addr + 3) << 8
        widths, cursor = [], table
        while byte(cursor):
            widths.append(byte(cursor))
            cursor += 1
        notes.append({'pitch': pitch, 'table': table, 'widths': widths, 'end': cursor + 1})
        addr += 4


def model(pitch, widths, step_t):
    """Every OUT the routine makes for one note: (time, high), time from the first.

    step_t is the OUT-to-OUT time across a tick step. The balanced step
    advances the phase twice in 128 T-states; the wrong one once in 113.
    """
    phase, time, writes = 0, 0, []
    for tick, width in enumerate(widths):
        for passed in range(256):
            phase = (phase + pitch) & 0xFFFF
            writes.append((time, (phase >> 8) < width))
            time += 64
        time += step_t - 64
        if step_t == 128:
            phase = (phase + pitch) & 0xFFFF
    return writes


def port_cycles(times, highs, end_time):
    """Each whole cycle as (falling-edge OUT index, high time / period).

    A note's first write lands one pass into a cycle, so it is not a cycle
    start; cycles run from one low-to-high change to the next. The falling
    edge is the write that ends the pulse, made under the width then in force.
    """
    times = times + [end_time]
    rises = [i for i in range(1, len(highs)) if highs[i] and not highs[i - 1]]
    cycles = []
    for start, stop in zip(rises, rises[1:]):
        high = sum(times[i + 1] - times[i] for i in range(start, stop) if highs[i])
        fall = next(i for i in range(start, stop) if not highs[i])
        cycles.append((fall, high / (times[stop] - times[start])))
    period = (times[rises[-1]] - times[rises[0]]) / (len(rises) - 1)
    return cycles, CLOCK_HZ / period


def by_tick(cycles, duties):
    """Mean cycle duty for each tick, by the tick whose width ended the pulse."""
    ticks = {}
    for (start, _), duty in zip(cycles, duties):
        ticks.setdefault(start // 256, []).append(duty)
    return [sum(v) / len(v) for _, v in sorted(ticks.items())]


def trace(emulator, output, symbols, notes):
    """Stop at every speaker OUT; return each note's writes and contract checks."""
    out_addr = symbols['dt_border'] + 2
    end_addr = symbols['dt_end'] + 3
    targets = [out_addr, end_addr, symbols['pause'], symbols['finished']]
    machine = transport.Spectrum(emulator, output)
    try:
        machine.call('load_snapshot', path=str(output / 'program.sna'))
        profile = {key: machine.call('query', path=f'session.profile.{key}')['result']['value']
                   for key in ('display_name', 'machine_id')}
        played, current, contracts, pauses, origin = [], None, [], 0, None
        while True:
            stop = machine.call('run_until_any_pc', targets=targets, max_steps=2_000_000)
            assert stop['reached'], stop
            pc = stop['pc']
            if pc == symbols['finished']:
                break
            if pc == symbols['pause']:
                cpu = machine.call('query_cpu')['registers']
                if pauses:
                    note = notes[pauses - 1]
                    contracts.append({
                        'de_preserved': int(cpu['de'][1:], 16) == note['pitch'],
                        'ix_past_table': int(cpu['ix'][1:], 16) == note['end'],
                        'iy_preserved': cpu['iy'] == iy,
                        'interrupts_off': not cpu['iff1']})
                iy = cpu['iy']
                pauses += 1
            else:
                now = machine.call('query', path='session.time')['result']['value']
                if origin is None:
                    origin = now
                # Master ticks have an arbitrary phase; differences are whole T-states.
                assert (now - origin) % TICKS_PER_T == 0, (now, origin)
                now -= origin
                value = int(machine.call('query', path='cpu.af')['result']['value']) >> 8
                if current is None:
                    current = {'times': [], 'values': []}
                if pc == out_addr:
                    current['times'].append(now // TICKS_PER_T)
                    current['values'].append(value)
                else:
                    current['end'] = (now // TICKS_PER_T, value)
                    played.append(current)
                    current = None
            machine.call('step', instructions=1)
        return played, contracts, profile
    finally:
        machine.close()


def record_audio(emulator, output, symbols):
    """Run at normal speed from the snapshot and save everything it plays."""
    machine = transport.Spectrum(emulator, output)
    try:
        machine.call('load_snapshot', path=str(output / 'program.sna'))
        machine.call('clear_audio_capture')
        frames = 0
        while machine.call('memory_read', addr=symbols['done'], len=1)['bytes'] != [1]:
            machine.call('run_frames', frames=25)
            frames += 25
            assert frames < 1500, 'program did not finish'
        machine.call('run_frames', frames=10)
        audio = output / 'audio.wav'
        machine.call('save_audio_capture', path=str(audio))
        return audio
    finally:
        machine.close()


# Emu198x's beeper output: each 44.1 kHz sample is the speaker level averaged
# over the T-states it covers, then a first-order DC-blocking high-pass,
# y[n] = a*(y[n-1] + x[n] - x[n-1]) with a = 0.9952 as a 32-bit float
# (audio.rs in the Spectrum family crate). Undoing it recovers x.
ALPHA = 0.995199978351593


def speaker_level(audio):
    with wave.open(str(audio)) as stream:
        assert stream.getsampwidth() == 2 and stream.getnchannels() == 1
        rate = stream.getframerate()
        samples = array('h', stream.readframes(stream.getnframes()))
    if sys.byteorder != 'little':
        samples.byteswap()
    level, previous_x, previous_y = [], 0.0, 0.0
    for y in samples:
        x = previous_x + y / ALPHA - previous_y
        level.append(x)
        previous_x, previous_y = x, y
    top = max(level)
    plateau = sorted(x for x in level if x > 0.9 * top)
    full = plateau[len(plateau) // 2]
    return rate, [x / full for x in level]


def audio_notes(rate, level, count):
    """Split the recording at silences and measure every whole cycle.

    A pulse starts in the first sample whose level rises above zero. That
    sample holds the pulse's share of its bin, which places the edge inside
    it. A cycle's duty is the area under the level from one rising edge to
    the next, divided by the time between them.
    """
    starts = [i for i in range(1, len(level)) if level[i] > 0.01 >= level[i - 1]]
    groups, current = [], [starts[0]]
    for i in starts[1:]:
        if i - current[-1] > rate // 20:
            groups.append(current)
            current = []
        current.append(i)
    groups.append(current)
    assert len(groups) == count, ('audio notes', len(groups), count)
    results = []
    for rises in groups:
        edges = [i + 1 - min(1.0, level[i]) for i in rises]
        duties = [sum(min(1.0, max(0.0, x)) for x in level[a:b]) / (eb - ea)
                  for a, b, ea, eb in zip(rises, rises[1:], edges, edges[1:])]
        results.append({'duties': duties, 'edges': edges, 'start_seconds': rises[0] / rate})
    return rate, results


def analyse(name, played, notes, step_t, audio):
    rate, heard = audio_notes(*speaker_level(audio), len(notes))
    results = []
    for index, (note, writes, sound) in enumerate(zip(notes, played, heard)):
        times, values = writes['times'], writes['values']
        highs = [bool(v & 0x10) for v in values]
        expected = model(note['pitch'], note['widths'], step_t)
        assert len(expected) == len(times), (name, index, len(expected), len(times))
        assert highs == [h for _, h in expected], (name, index, 'speaker states differ')
        border = {v & 0x0F for v in values} | {writes['end'][1] & 0x0F}
        assert border == {1} and writes['end'][1] & 0x10 == 0, (name, index, border)
        intervals = [b - a for a, b in zip(times, times[1:])]
        nominal = [b[0] - a[0] for a, b in zip(expected, expected[1:])]
        extra = [m - n for m, n in zip(intervals, nominal) if m != n]
        end = writes['end'][0]
        cycles, frequency = port_cycles(times, highs, end)
        model_times = [times[0] + t for t, _ in expected]
        model_cycles, model_frequency = port_cycles(model_times, highs, end - times[-1] + model_times[-1])
        port = [d for _, d in cycles]
        # A note whose first write is high starts mid-cycle: its first pulse
        # in the audio is not a cycle start either.
        skip = 1 if highs[0] else 0
        sound['duties'], edges = sound['duties'][skip:], sound['edges'][skip:]
        sound['frequency_hz'] = rate * (len(edges) - 1) / (edges[-1] - edges[0])
        assert len(sound['duties']) == len(port), (name, index, len(sound['duties']), len(port))
        gap = max(abs(a - b) for a, b in zip(sound['duties'], port))
        widths = sorted(set(note['widths']))
        entry = {
            'pitch': note['pitch'],
            'width' if len(widths) == 1 else 'widths': widths[0] if len(widths) == 1 else note['widths'],
            'outs': len(times), 'cycles': len(port),
            'port_duty': sum(port) / len(port),
            'model_duty': sum(d for _, d in model_cycles) / len(model_cycles),
            'audio_duty': sum(sound['duties']) / len(port),
            'port_cycle_duty_range': [min(port), max(port)],
            'audio_cycle_duty_range': [min(sound['duties']), max(sound['duties'])],
            'largest_cycle_audio_port_difference': gap,
            'port_frequency_hz': frequency, 'model_frequency_hz': model_frequency,
            'audio_frequency_hz': sound['frequency_hz'],
            'intervals': {str(k): intervals.count(k) for k in sorted(set(intervals))},
            'intervals_off_model': len(extra),
            'largest_extra_t_states': max(extra, default=0),
            'audio_start_seconds': sound['start_seconds'],
        }
        one_pass = note['pitch'] / 65536    # one 64 T-state pass, as a share of a cycle
        if len(widths) == 1:
            off = [d - widths[0] / 256 for d in port]
            entry['cycles_off_width'] = sum(abs(d) > 0.0005 for d in off)
            entry['largest_cycle_difference_in_passes'] = round(max(off, key=abs) / one_pass, 3)
        if len(widths) > 1:
            entry['port_tick_duty'] = by_tick(cycles, port)
            entry['model_tick_duty'] = by_tick(model_cycles, [d for _, d in model_cycles])
            entry['audio_tick_duty'] = by_tick(cycles, sound['duties'])
        results.append(entry)
    return results


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--emulator', required=True)
    parser.add_argument('--pasmo', help='PasmoNext, for a byte comparison')
    parser.add_argument('--assembler', default='asm198x')
    parser.add_argument('--rom', type=Path, help='the 48K ROM the emulator loads, to hash')
    parser.add_argument('--output', type=Path, required=True)
    args = parser.parse_args()
    global ASSEMBLER
    ASSEMBLER = args.assembler
    out = args.output.resolve()
    out.mkdir(parents=True, exist_ok=True)
    check_variants()
    print('PASS each variant changes one line of demo.asm', flush=True)
    static = {'duty-tone.inc': static_counts(ROOT / 'duty-tone.inc', out / 'listing'),
              'wrong-tick.inc': static_counts(ROOT / 'wrong-tick.inc', out / 'listing')}
    assert static['duty-tone.inc']['pass_t_states'] == 64
    assert static['duty-tone.inc']['out_to_out_across_tick_step'] == 128
    assert static['wrong-tick.inc']['out_to_out_across_tick_step'] == 113
    print('PASS listing: 64 T-states a pass, 128 across a step (113 when wrong)', flush=True)
    report = {
        'target': 'Stock 48K PAL (Emu198x profile spectrum_issue3_48k); '
                  'snapshot at $8000, stack $FF00, interrupts off during notes',
        'method': 'Asm198x cycle listing; a stop at every speaker OUT reading '
                  'session.time and A; a model of the routine from the assembled '
                  'tables; WAV duty after undoing the emulator DC-blocking filter; '
                  'a fresh ROM tape load of the demo',
        'sources': {p.name: sha(p) for p in sorted(ROOT.glob('*.asm'))},
        'includes': {p.name: sha(p) for p in sorted(ROOT.glob('*.inc'))},
        'static_t_states': static,
        'programs_run': {},
        'audio_time_base': 'Emu198x writes ceil(44100*69888/3500000) = 881 samples per '
                           '69,888 T-state frame into a WAV labelled 44,100 Hz, so '
                           'frequencies read from the WAV are 880.589/881 of the port '
                           'figures. Duty is a ratio and is unaffected.',
        'limits': 'Emulator observations of one 48K profile. No original hardware, '
                  'no other models, no listening claim.',
    }
    pins = {}
    for name in PROGRAMS:
        target = out / name
        symbols = assemble(ROOT / f'{name}.asm', target)
        if args.pasmo:
            reference = target / 'reference.bin'
            subprocess.run([args.pasmo, '--bin', str(ROOT / f'{name}.asm'), str(reference)],
                           check=True, capture_output=True, cwd=ROOT)
            assert reference.read_bytes() == (target / 'program.bin').read_bytes(), name
        notes = notes_from_binary(target / 'program.bin', symbols)
        step_t = static['wrong-tick.inc' if name == 'wrong-tick' else 'duty-tone.inc'][
            'out_to_out_across_tick_step']
        played, contracts, profile = trace(args.emulator, target, symbols, notes)
        assert len(played) == len(notes), (name, len(played), len(notes))
        assert all(all(c.values()) for c in contracts) and len(contracts) == len(notes), contracts
        audio = record_audio(args.emulator, target, symbols)
        results = analyse(name, played, notes, step_t, audio)
        report['programs_run'][name] = {
            'profile': profile, 'origin': symbols['start'], 'notes': results,
            'register_contract': 'DE, IY kept; IX past each table; interrupts off',
            'wav_sha256': sha(audio)}
        pins[f'{name}/program.sna'] = sha(target / 'program.sna')
        for i, r in enumerate(results):
            print(f"{name} note {i}: port {r['port_duty']:.5f} audio {r['audio_duty']:.5f} "
                  f"cycles {r['port_cycle_duty_range'][0]:.5f}-{r['port_cycle_duty_range'][1]:.5f} "
                  f"freq {r['port_frequency_hz']:.3f}/{r['audio_frequency_hz']:.3f} "
                  f"off-model {r['intervals_off_model']} {r['intervals']}", flush=True)
    check(report['programs_run'])
    demo = out / 'tape'
    symbols = assemble(ROOT / 'demo.asm', demo)
    machine = transport.Spectrum(args.emulator, demo)
    try:
        machine.call('load_media', slot='tape-1', kind='tape', path=str(demo / 'program.tap'))
        machine.statement('LOAD ""')
        machine.call('media_transport', slot='tape-1', transport='start')
        machine.frames(3000)
        assert machine.call('memory_read', addr=symbols['done'], len=1)['bytes'] == [1]
        report['fresh_tape_demo_completed'] = True
        print('PASS fresh ROM tape load plays every note to the end', flush=True)
    finally:
        machine.close()
    pins['tape/program.tap'] = sha(demo / 'program.tap')
    spec = importlib.util.spec_from_file_location('evidence_bytes', SAMPLES / 'scripts/evidence_bytes.py')
    evidence = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(evidence)
    report['assembler_sha256'] = sha(shutil.which(args.assembler) or args.assembler)
    report['emulator_sha256'] = sha(args.emulator)
    report['programs'] = pins
    report['tools'] = {'assembler': evidence.tool_identity(args.assembler),
                       'emulator': evidence.tool_identity(args.emulator),
                       **({'pasmo': evidence.tool_identity(args.pasmo)} if args.pasmo else {})}
    if args.rom:
        report['firmware_sha256'] = sha(args.rom)
    report['status'] = 'passed'
    (out / 'results.json').write_text(json.dumps(report, indent=2) + '\n')


def check(runs):
    """The claims the pattern page makes, as assertions on the measurements."""
    demo, custom = runs['demo']['notes'], runs['custom']['notes']
    contended, tick = runs['wrong-contended']['notes'], runs['wrong-tick']['notes']
    for note in demo + custom:
        # Port timing matches the model; I/O contention may delay one write
        # per note by a T-state or so before the loop settles.
        assert note['intervals_off_model'] <= 1 and note['largest_extra_t_states'] <= 6, note
        assert abs(note['port_duty'] - note['model_duty']) < 0.0005, note
        assert note['largest_cycle_audio_port_difference'] < 0.005, note
        for measured, modelled in zip(note.get('port_tick_duty', []), note.get('model_tick_duty', [])):
            assert abs(measured - modelled) < 0.001, (measured, modelled)
    nominal = CLOCK_HZ * 512 / (64 * 65536)
    for note in demo[:8] + custom[:8]:
        # Each tick's step holds the speaker for one extra pass. Where that
        # pass falls on a falling edge, one cycle's pulse is one pass wider.
        assert abs(note['port_duty'] - note['width'] / 256) < 0.0005, note
        assert abs(note['audio_duty'] - note['width'] / 256) < 0.0005, note
        assert note['cycles_off_width'] <= 1, note
        assert abs(note['largest_cycle_difference_in_passes']) <= 1.01, note
    for note in demo[:8]:
        assert abs(note['port_frequency_hz'] - nominal) < 0.01, note
    print('PASS demo and custom: fixed widths measure W/256; at most one cycle a pass wider', flush=True)
    assert max(demo[9]['widths']) <= 16
    for source in ('port_tick_duty', 'audio_tick_duty'):
        for measured, width in zip(demo[9][source], demo[9]['widths']):
            assert abs(measured - width / 256) <= 512 / 65536 + 0.0005, (source, measured, width)
    print('PASS demo: the fade follows its table, tick by tick, at the port and in the audio', flush=True)
    # Twice the pitch: a pass is 1/64 of the cycle, so a width that is not a
    # multiple of 4 rounds up to the next 1/64.
    for measured, width in zip(custom[9]['port_tick_duty'], custom[9]['widths']):
        assert abs(measured - -(-width // 4) * 4 / 256) <= 1024 / 65536 / 4 + 0.0005, (measured, width)
    print('PASS custom: at twice the pitch, widths step in 1/64 of a cycle', flush=True)
    for note in contended:
        assert note['intervals_off_model'] > 100, note
        assert note['port_frequency_hz'] < nominal * 0.9, note
    print('PASS wrong-contended: passes stretched away from 64 T-states; pitch falls', flush=True)
    for note in tick:
        assert note['intervals'].get('113', 0) > 0, note
        assert note['port_frequency_hz'] < nominal - 0.5, note
    print('PASS wrong-tick: 113 T-state tick steps and a lower pitch', flush=True)


if __name__ == '__main__':
    main()
