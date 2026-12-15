"""Run the sound-effects-over-music driver in Emu198x and check what the page claims.

Four programs are built from the maintained source: the demo, the custom
variant (effect on pulse 1) and the two deliberate mistakes. Each runs from
reset on an NTSC NES in `emu198x-nes --mcp`. The script steps the CPU to
every store the driver's flush makes to the APU and reads the value stored
from the accumulator, so the trace is what the CPU wrote, not what the
driver's shadow says. After each frame's sound_frame it also reads the
driver's stream state. Controller 1's A is pressed after frames 60 and 200.

A reference run of the demo with no press gives the music on its own. Every
claim compares a run with that reference, frame by frame:

- demo: identical before the press; during the effect, pulse 2 holds the
  effect's values and the other channels and the harmony stream's own
  position match the reference; from the first frame after the effect,
  pulse 2's registers match the reference again;
- custom: the same with the effect on pulse 1, and pulse 2 untouched;
- wrong-paused: the harmony stream stalls under the effect and returns
  21 frames behind the reference, then 42 after the second effect;
- wrong-order: the effect stream runs in RAM but pulse 2's registers match
  the reference throughout, so the effect never reaches the APU.

Separate runs that use whole frames capture audio for listening. Their WAV
headers are checked against emulated time. Results are emulator
observations, not original-hardware measurements or listening.
"""
import argparse
import hashlib
import importlib.util
import json
import queue
import re
import shutil
import subprocess
import sys
import threading
import wave
from array import array
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ASSEMBLER = 'asm198x'
# Each program the machine loads, relative to the output folder.
NAMES = ('demo', 'custom', 'wrong-paused', 'wrong-order')
PROGRAMS = tuple(f'{name}/program.nes' for name in NAMES)
SOURCES = ('caller.inc', 'sfx-driver.inc', 'sound-frame.inc', 'song.inc',
           'mistakes/paused-music.inc', 'mistakes/effect-first.inc',
           'demo.asm', 'custom.asm', 'wrong-paused.asm', 'wrong-order.asm')
FRAMES = 360
PRESSES = (60, 200)          # A goes down after these frames' sound_frame
HOLD = 4                     # and comes up this many frames later
CPU_HZ = 1789773             # NTSC CPU clock
FRAME_CYCLES = 341 * 262 / 3     # rendering off: no odd-frame dot skip

# The effect, worked out here from note names rather than read from the
# source: a semitone a frame from C6 down to F4, 50% duty, these volumes.
ZAP_NOTES = ['C6', 'B5', 'A#5', 'A5', 'G#5', 'G5', 'F#5', 'F5', 'E5', 'D#5',
             'D5', 'C#5', 'C5', 'B4', 'A#4', 'A4', 'G#4', 'G4', 'F#4', 'F4']
ZAP_VOLUMES = [15, 15, 14, 14, 13, 12, 11, 10, 9, 8, 7, 6, 5, 4, 4, 3, 3, 2, 2, 1]
PITCHES = ['C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B']

# The data each stream starts from, in stream order.
STREAM_DATA = ('lead', 'harmony', 'bass', 'zap')
# The registers of each channel that the driver owns.
CHANNEL_REGS = {'pulse1': (0x4000, 0x4002, 0x4003),
                'pulse2': (0x4004, 0x4006, 0x4007),
                'triangle': (0x4008, 0x400A, 0x400B)}


def sha(file):
    return hashlib.sha256(Path(file).read_bytes()).hexdigest()


def period(note):
    """NTSC pulse period for a note name, A4 = 440 Hz."""
    midi = 12 * (int(note[-1]) + 1) + PITCHES.index(note[:-1])
    hz = 440 * 2 ** ((midi - 69) / 12)
    return round(CPU_HZ / (16 * hz)) - 1


ZAP = [(0xB0 | v, period(n) & 0xFF, period(n) >> 8) for n, v in zip(ZAP_NOTES, ZAP_VOLUMES)]


def assemble(name, directory):
    """Build ROOT/<name>.asm into directory/program.nes with its symbols."""
    directory.mkdir(parents=True, exist_ok=True)
    result = subprocess.run(
        [ASSEMBLER, '--dialect', 'ca65', f'--sym={directory / "program.sym"}',
         f'{name}.asm', '-o', str(directory / 'program.nes')],
        capture_output=True, text=True, cwd=ROOT)
    if result.returncode:
        raise AssertionError(result.stderr + result.stdout)


def build_programs(assembler, output):
    """Assemble every program the record lists into output, without the emulator."""
    global ASSEMBLER
    ASSEMBLER = assembler
    out = Path(output).resolve()
    for name in NAMES:
        assemble(name, out / name)


def symbols(path):
    table = {}
    for line in Path(path).read_text().splitlines():
        found = re.fullmatch(r'(\S+) = \$([0-9A-Fa-f]+)', line.strip())
        if found:
            table[found.group(1)] = int(found.group(2), 16)
    return table


class Nes:
    """A minimal MCP client for emu198x-nes --mcp."""

    def __init__(self, executable):
        self.process = subprocess.Popen([executable, '--mcp'], stdin=subprocess.PIPE,
                                        stdout=subprocess.PIPE, text=True)
        self.responses = queue.Queue()
        threading.Thread(target=self.read, daemon=True).start()
        self.sequence = 0
        self.rpc('initialize', {'protocolVersion': '2025-06-18', 'capabilities': {},
                                'clientInfo': {'name': 'sfx-over-music', 'version': '1'}})

    def read(self):
        for line in self.process.stdout:
            self.responses.put(json.loads(line))
        self.responses.put(None)

    def rpc(self, method, params):
        self.sequence += 1
        self.process.stdin.write(json.dumps({'jsonrpc': '2.0', 'id': self.sequence,
                                             'method': method, 'params': params}) + '\n')
        self.process.stdin.flush()
        while True:
            result = self.responses.get(timeout=60)
            if result is None:
                raise RuntimeError('Emu198x exited before replying')
            if result.get('id') == self.sequence:
                if 'error' in result:
                    raise RuntimeError(result['error'])
                return result['result']

    def call(self, name, **arguments):
        result = self.rpc('tools/call', {'name': name, 'arguments': arguments})
        text = result['content'][0]['text']
        if result.get('isError'):
            raise RuntimeError(text)
        try:
            return json.loads(text)
        except json.JSONDecodeError:
            return text

    def close(self):
        self.process.stdin.close()
        self.process.wait(timeout=10)


def button(machine, pressed):
    machine.call('input', events=[{'Button': {'port': 1, 'name': 'a', 'pressed': pressed}}])


def flush_stores(machine, syms):
    """Every STA to an APU register in apu_flush, found by the emulator's decoder."""
    stores, address = {}, syms['apu_flush']
    while True:
        line = machine.call('disasm', addr=address, instructions=1)['instructions'][0]
        found = re.fullmatch(r'STA \$(40[0-1][0-9A-F])', line['mnemonic'])
        if found:
            stores[address] = int(found.group(1), 16)
        if line['mnemonic'] == 'RTS':
            break
        address += line['bytes']
    return stores


def trace(emulator, rom, syms, presses):
    """Step the CPU through FRAMES calls of sound_frame and record each one."""
    machine = Nes(emulator)
    frames = []
    try:
        machine.call('load_media', slot='cartridge-1', kind='cartridge', path=str(rom))
        machine.call('reset')
        stores = flush_stores(machine, syms)
        entry, done = syms['sound_frame'], syms['sound_done']
        targets = [entry, done, *stores]
        bss = syms['st_active']
        span = syms['last_hi'] + 3 - bss
        current = None
        while len(frames) < FRAMES:
            stop = machine.call('run_until_any_pc', targets=targets, max_steps=100000)
            if not stop.get('reached'):
                raise AssertionError(f'{rom}: no driver activity within 100000 steps')
            pc = stop['pc']
            if pc == entry:
                start = machine.call('query', path='cpu.total_cycles')['result']['value']
                current = {'writes': []}
            elif pc in stores:
                a = int(machine.call('query_cpu')['registers']['a'][1:], 16)
                current['writes'].append([stores[pc], a])
            else:
                end = machine.call('query', path='cpu.total_cycles')['result']['value']
                current['cycles'] = end - start
                ram = machine.call('memory_read', addr=bss, len=span)['bytes']
                field = lambda name: ram[syms[name] - bss:syms[name] - bss + 4]
                # Positions count bytes from each stream's own data, so builds
                # whose code differs in length still compare.
                # An idle stream has no position.
                current['state'] = {
                    'active': field('st_active'),
                    'position': [hi * 256 + lo - syms[label] if on else None
                                 for on, hi, lo, label in zip(field('st_active'), field('st_ptr_hi'),
                                                              field('st_ptr_lo'), STREAM_DATA)],
                    'wait': [w if on else None for on, w in zip(field('st_active'), field('st_wait'))]}
                frames.append(current)
                number = len(frames)
                if number in presses or number - HOLD in presses:
                    button(machine, number in presses)
                    machine.call('run_ticks', ticks=1)   # input is taken on a run step
            machine.call('step', instructions=1)
    finally:
        machine.close()
    return frames, stores


def registers(frames):
    """The value each APU register holds after each frame's flush."""
    held, states = {}, []
    for frame in frames:
        for register, value in frame['writes']:
            held[register] = value
        states.append(dict(held))
    return states


def channel(states, name, number):
    return tuple(states[number - 1].get(r) for r in CHANNEL_REGS[name])


def effect_frames(frames):
    return [i + 1 for i, f in enumerate(frames) if f['state']['active'][3]]


def windows(frames):
    """Effect frames grouped into runs of consecutive frame numbers."""
    runs = []
    for number in effect_frames(frames):
        if runs and runs[-1][-1] == number - 1:
            runs[-1].append(number)
        else:
            runs.append([number])
    return runs


def note_position(frame, stream):
    """Bytes into the stream's data and frames left on its note."""
    state = frame['state']
    return (state['position'][stream], state['wait'][stream])


def lag(run, reference, stream, start, stop):
    """Frames by which run's stream position trails the reference's from start to stop."""
    positions = [note_position(f, stream) for f in reference]
    for shift in range(0, 64):
        if all(note_position(run[n - 1], stream) == positions[n - 1 - shift]
               for n in range(start, stop) if n - 1 - shift >= 0):
            return shift
    raise AssertionError('No constant lag found')


def working(frames, reference, target):
    """Raise unless frames show the working behaviour with the effect on target."""
    states, ref_states = registers(frames), registers(reference)
    runs = windows(frames)
    assert [len(r) for r in runs] == [20, 20], ('effect lengths', [len(r) for r in runs])
    assert [r[0] for r in runs] == [p + 1 for p in PRESSES], 'effect starts'
    first = runs[0][0]
    assert [(f['writes'], f['state']) for f in frames[:first - 1]] == \
        [(f['writes'], f['state']) for f in reference[:first - 1]], 'differs before the press'
    for run in runs:
        got = [channel(states, target, n) for n in run]
        assert got == ZAP, f'{target} does not hold the effect values in frames {run[0]}-{run[-1]}'
        for n in run:
            for other in CHANNEL_REGS:
                if other != target:
                    assert channel(states, other, n) == channel(ref_states, other, n), \
                        f'{other} disturbed in frame {n}'
    for n in range(1, FRAMES + 1):
        assert note_position(frames[n - 1], 1) == note_position(reference[n - 1], 1), \
            f'harmony stream position differs from the reference in frame {n}'
        if not any(n in r for r in runs):
            assert channel(states, target, n) == channel(ref_states, target, n), \
                f'{target} differs from the reference in frame {n}, outside the effect'


def check(results):
    reference = results['reference']['frames']
    ref_states = registers(reference)
    observations = {}
    for name in ('demo', 'custom', 'wrong-paused', 'wrong-order'):
        frames = results[name]['frames']
        states = registers(frames)
        runs = windows(frames)
        target = 'pulse1' if name == 'custom' else 'pulse2'
        notes = {}
        for run in runs:
            got = [channel(states, target, n) for n in run]
            ref = [channel(ref_states, target, n) for n in run]
            after = run[-1] + 1
            notes[run[0]] = {
                'effect_frames': [run[0], run[-1]],
                'effect_registers': [[f'${b:02X}' for b in g] for g in got],
                'reference_registers_same_frames': [[f'${b:02X}' for b in g] for g in ref],
                'harmony_position_during': [note_position(frames[n - 1], 1) for n in run],
                'reference_harmony_position_during': [note_position(reference[n - 1], 1) for n in run],
                'first_frame_after': after,
                'registers_after': [f'${b:02X}' for b in channel(states, target, after)],
                'reference_registers_after': [f'${b:02X}' for b in channel(ref_states, target, after)],
                'rewrites_period_high_on_return': any(
                    r == CHANNEL_REGS[target][2] for r, _ in frames[after - 1]['writes']),
            }
        entry = {'effect_windows': notes,
                 'cycles': {'min': min(f['cycles'] for f in frames),
                            'max': max(f['cycles'] for f in frames),
                            'effect_frames_max': max(frames[n - 1]['cycles'] for r in runs for n in r)}}
        if name in ('demo', 'custom'):
            working(frames, reference, target)
            if name == 'custom':
                assert all(channel(states, 'pulse2', n) == channel(ref_states, 'pulse2', n)
                           for n in range(1, FRAMES + 1)), (name, 'pulse 2 disturbed')
            entry['checks'] = [
                'APU writes and stream state identical to the reference before the first press',
                f'{target} holds the 20 effect values, worked out from note names, in each effect frame',
                'The other two channels match the reference in every effect frame',
                'The harmony stream position matches the reference in every frame',
                f'{target} registers match the reference in every frame outside the effects']
            if name == 'custom':
                entry['checks'].append('Pulse 2 matches the reference in every frame')
        else:
            # The working check is the failing control: it must reject this run.
            try:
                working(frames, reference, 'pulse2')
            except AssertionError as error:
                entry['working_check_rejects'] = str(error)
            else:
                raise AssertionError(f'{name}: the working check accepted a deliberate mistake')
            assert [len(r) for r in runs] == [20, 20], (name, 'effect lengths')
            if name == 'wrong-paused':
                for run in runs:
                    assert [channel(states, 'pulse2', n) for n in run] == ZAP, (name, 'effect values')
                ends = [r[0] for r in runs[1:]] + [FRAMES + 1]
                lags = [lag(frames, reference, 1, r[-1] + 1, end) for r, end in zip(runs, ends)]
                # The 20 effect frames, plus the frame in which the effect reads
                # its end: the paused stream is skipped before the effect runs.
                assert lags == [21, 42], (name, 'lags', lags)
                entry['harmony_lag_frames_after_each_effect'] = lags
                entry['checks'] = [
                    'Pulse 2 holds the effect values in each effect frame',
                    'The working check rejects the run',
                    'The harmony stream trails the reference by 21 frames after one effect, 42 after two']
            else:
                assert all(channel(states, 'pulse2', n) == channel(ref_states, 'pulse2', n)
                           for n in range(1, FRAMES + 1)), (name, 'pulse 2 changed')
                entry['checks'] = [
                    'The effect stream is active in RAM for 20 frames after each press',
                    'The working check rejects the run',
                    'Pulse 2 registers match the reference in every frame: the effect never reaches the APU']
        observations[name] = entry
        print('PASS', name, entry['checks'][-1], flush=True)
    observations['reference'] = {
        'cycles': {'min': min(f['cycles'] for f in reference),
                   'max': max(f['cycles'] for f in reference)}}
    return observations


def record_audio(emulator, rom, syms, wav):
    """Run whole frames, pressing A as the trace does, and save the audio."""
    machine = Nes(emulator)
    active = []
    try:
        machine.call('load_media', slot='cartridge-1', kind='cartridge', path=str(rom))
        machine.call('reset')
        machine.call('clear_audio_capture')
        first = machine.call('query', path='cpu.total_cycles')['result']['value']
        for number in range(1, FRAMES + 1):
            if number - 1 in PRESSES or number - 1 - HOLD in PRESSES:
                button(machine, number - 1 in PRESSES)
            machine.call('run_frames', frames=1)
            active.append(machine.call('memory_read', addr=syms['st_active'] + 3, len=1)['bytes'][0])
        cycles = machine.call('query', path='cpu.total_cycles')['result']['value'] - first
        machine.call('save_audio_capture', path=str(wav))
    finally:
        machine.close()
    with wave.open(str(wav)) as stream:
        assert stream.getsampwidth() == 2 and stream.getnchannels() == 1
        rate = stream.getframerate()
        samples = array('h', stream.readframes(stream.getnframes()))
    if sys.byteorder != 'little':
        samples.byteswap()
    windows = [[n + 1 for n, on in enumerate(active) if on and lo <= n + 1 <= lo + 25]
               for lo in PRESSES]
    emulated = cycles / CPU_HZ        # the CPU time the capture covers
    playback = len(samples) / rate
    assert abs(playback - emulated) < 0.002, ('WAV duration', playback, emulated)
    assert max(abs(v) for v in samples) > 1000, 'silent capture'
    assert sum(active) == sum(len(w) for w in windows), 'effect active outside the presses'
    return {'wav_sha256': sha(wav), 'header_rate': rate, 'sample_count': len(samples),
            'playback_seconds': round(playback, 6), 'emulated_seconds': round(emulated, 6),
            # Sampled once per whole frame, so a window reads 20 or 21
            # depending on where the frame boundary falls.
            'effect_windows': windows,
            'emulated_frames': round(cycles / FRAME_CYCLES, 3),
            'checks': ['WAV playback duration within 2 ms of the CPU time it covers', 'Not silent']}


def evidence_bytes():
    """The shared evidence module, loaded only when recording."""
    found = importlib.util.spec_from_file_location(
        'evidence_bytes', ROOT.parents[4] / 'scripts/evidence_bytes.py')
    value = importlib.util.module_from_spec(found)
    found.loader.exec_module(value)
    return value


def main():
    global ASSEMBLER
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--emulator', required=True, help='path to emu198x-nes')
    parser.add_argument('--output', type=Path, required=True)
    parser.add_argument('--assembler', default='asm198x')
    parser.add_argument('--record', type=Path,
                        help='write results.json and the listening WAVs here')
    parser.add_argument('--compare', type=Path,
                        help='require this run to reproduce a retained results.json')
    args = parser.parse_args()
    ASSEMBLER = args.assembler
    out = args.output.resolve()
    build_programs(args.assembler, out)
    syms = {name: symbols(out / name / 'program.sym') for name in NAMES}
    results = {}
    for name, rom, presses in [('reference', 'demo', ()),
                               *[(n, n, PRESSES) for n in NAMES]]:
        frames, stores = trace(args.emulator, out / rom / 'program.nes', syms[rom], presses)
        results[name] = {'frames': frames, 'stores': stores}
        print('traced', name, len(frames), 'frames', flush=True)
    observations = check(results)
    audio = {}
    destination = args.record.resolve() if args.record else out
    destination.mkdir(parents=True, exist_ok=True)
    for name in ('demo', 'wrong-paused'):
        audio[name] = record_audio(args.emulator, out / name / 'program.nes', syms[name],
                                   destination / f'{name}.wav')
        found = audio[name]['effect_windows']
        assert all(20 <= len(w) <= 21 for w in found), (name, found)
        audio[name]['effect_windows'] = [[w[0], w[-1]] for w in found]
        print('PASS audio', name, audio[name]['playback_seconds'], 's', flush=True)
    # Every frame of every run, as written: the APU stores in order, then the
    # stream state after sound_frame. Positions count bytes into each
    # stream's data; an idle stream shows a dash.
    rows = ['run,frame,cycles,effect_active,harmony_position,harmony_wait,apu_writes']
    for name, result in results.items():
        for number, frame in enumerate(result['frames'], 1):
            state = frame['state']
            rows.append(','.join([
                name, str(number), str(frame['cycles']), str(state['active'][3]),
                str(state['position'][1]), str(state['wait'][1]),
                ' '.join(f'{r:04X}={v:02X}' for r, v in frame['writes'])]))
    (destination / 'trace.csv').write_text('\n'.join(rows) + '\n')
    E = evidence_bytes()
    report = {
        'status': 'passed',
        'target': 'NTSC NES, NROM, rendering off; pulse 1, pulse 2 and triangle',
        'method': ('Complete ROMs in emu198x-nes --mcp from a hard reset. The CPU is stepped to '
                   'each STA to an APU register in apu_flush and the stored value is read from A. '
                   'Stream state is read after each sound_frame. A on controller 1 goes down after '
                   f'frames {list(PRESSES)} and up {HOLD} frames later; the reference run presses '
                   'nothing. Audio comes from separate whole-frame runs with the same presses.'),
        'frames_per_run': FRAMES,
        'presses_after_frames': list(PRESSES),
        'expected_effect': {'notes': ZAP_NOTES, 'volumes': ZAP_VOLUMES,
                            'registers': [[f'${b:02X}' for b in z] for z in ZAP]},
        'sources': {path: sha(ROOT / path) for path in SOURCES},
        'observer_sha256': sha(Path(__file__)),
        'cycles_note': ('CPU cycles from sound_frame to the return to sound_done, '
                        'including the final RTS and excluding the JSR (6 cycles).'),
        'observations': observations,
        'audio': audio,
        'limits': ('Emulator observations on one NTSC configuration with the driver owning '
                   'pulse 1, pulse 2 and triangle. Not original hardware, PAL or Dendy timing, '
                   'other mappers, or listening.'),
        'assembler_sha256': sha(shutil.which(args.assembler) or args.assembler),
        'emulator_sha256': sha(args.emulator),
        'tools': {name: E.tool_identity(path) for name, path in
                  [('assembler', args.assembler), ('emulator', args.emulator)]},
        'programs': {program: sha(out / program) for program in PROGRAMS},
    }
    (destination / 'results.json').write_text(json.dumps(report, indent=2) + '\n')
    print('PASS all; wrote', destination / 'results.json')
    if args.compare:
        compare(json.loads(args.compare.read_text()), json.loads(json.dumps(report)))
        print('PASS run reproduces', args.compare)


def compare(retained, fresh):
    """Require a fresh run to reproduce a retained record's observations.

    Tool digests and the WAV bytes may differ from host to host; programs,
    sources, every observation and the audio's length and effect windows
    may not.
    """
    def audio(record):
        return {name: {k: v for k, v in entry.items() if k != 'wav_sha256'}
                for name, entry in record['audio'].items()}
    for key in ('sources', 'programs', 'expected_effect', 'observations'):
        if retained[key] != fresh[key]:
            raise AssertionError(f'Fresh run differs from the record in {key}')
    if audio(retained) != audio(fresh):
        raise AssertionError('Fresh run differs from the record in audio')


if __name__ == '__main__':
    main()
