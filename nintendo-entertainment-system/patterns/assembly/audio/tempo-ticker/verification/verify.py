"""Run the tempo-ticker programs in Emu198x and check what the page claims.

Each case is a complete NROM image built from player.inc with one tempo. The
observer steps the emulator one video frame at a time and reads the program's
own state after each frame: its NMI counter, both running totals, the tune's
row and the effect's step. A separate model, written here from the arithmetic
alone, predicts that state for every NMI; every sampled frame must match it.

The audio is checked without the memory record. Rows are found where the
captured pulse-1 pitch changes; the gaps between them, in frames, must repeat
the tick intervals read from memory, and each row's pitch must be the tune's
next note. Durations use emulated time and the WAV header, as in the
square-wave check, and a deliberately mislabelled WAV must fail.
"""
import argparse
from array import array
import hashlib
import importlib.util
import json
from pathlib import Path
import queue
import re
import shutil
import subprocess
import sys
import threading
import wave

ROOT = Path(__file__).resolve().parents[1]
_EVIDENCE = importlib.util.spec_from_file_location(
    'evidence_bytes', ROOT.parents[4] / 'scripts/evidence_bytes.py')
EVIDENCE = importlib.util.module_from_spec(_EVIDENCE)
_EVIDENCE.loader.exec_module(EVIDENCE)

CPU_HZ = 1789773                 # NTSC CPU clock
FRAME_CYCLES = 341 * 262 / 3     # rendering off: no odd-frame dot skip
FRAME_HZ = CPU_HZ / FRAME_CYCLES
FRAMES = 360                     # six seconds of NTSC frames per case
EFFECT_FRAME = 240               # player.inc starts the effect on this NMI
EFFECT_TEMPO = 0x80
EFFECT_STEPS = 8
IDLE = 0xFF
ROWS = 16

# name: (source, tune tempo, one ticker for both streams)
CASES = {
    'demo': ('demo.asm', 0x39, False),
    'whole-frame': ('whole-frame.asm', 0x40, False),
    'custom': ('custom.asm', 0x33, False),
    'wrong': ('wrong.asm', 0x39, True),
}
SOURCES = ['tempo-ticker.inc', 'player.inc', 'mistakes/one-ticker.inc',
           'demo.asm', 'whole-frame.asm', 'custom.asm', 'wrong.asm']


def sha(file):
    return hashlib.sha256(Path(file).read_bytes()).hexdigest()


def note_table():
    """The tune, the effect and the timers, read from the maintained source."""
    text = (ROOT / 'player.inc').read_text()
    names = {m[0]: int(m[1]) for m in re.findall(r'^(N_\w+) = (\d+)$', text, re.M)}

    def row(label):
        body = re.search(rf'^{label}:(.*?)(?=^\w|\Z)', text, re.M | re.S).group(1)
        return [int(v[1:], 16) if v.startswith('$') else names[v]
                for v in re.findall(r'\$[0-9A-F]{2}|N_\w+', body)]

    lo, hi = row('note_lo'), row('note_hi')
    timers = [h * 256 + l for l, h in zip(lo, hi)]
    return row('tune'), row('effect'), timers


def model(tempo, one_ticker, frames):
    """Predict the program's state after each NMI from the arithmetic alone."""
    total = [0, 0]
    row, step = 0, IDLE
    states = {}
    for n in range(1, frames + 1):
        total[0] += tempo
        music_tick = total[0] > 255
        total[0] &= 0xFF
        if music_tick:
            row = (row + 1) % ROWS
        if one_ticker:
            effect_tick = music_tick and step != IDLE
        elif step != IDLE:
            total[1] += EFFECT_TEMPO
            effect_tick = total[1] > 255
            total[1] &= 0xFF
        else:
            effect_tick = False
        if effect_tick:
            step = step + 1 if step + 1 < EFFECT_STEPS else IDLE
        if n == EFFECT_FRAME:        # the trigger runs after sound_frame
            total[1], step = 0, 0
        tempo1 = EFFECT_TEMPO if n >= EFFECT_FRAME else 0
        states[n] = {'total': list(total), 'tempo': [tempo, tempo1],
                     'row': row, 'effect_step': step}
    return states


class Nes:
    """A minimal MCP client for emu198x-nes --mcp."""

    def __init__(self, executable):
        self.process = subprocess.Popen([executable, '--mcp'], stdin=subprocess.PIPE,
                                        stdout=subprocess.PIPE, text=True)
        self.responses = queue.Queue()
        threading.Thread(target=self.read, daemon=True).start()
        self.sequence = 0
        reply = self.rpc('initialize', {'protocolVersion': '2025-06-18', 'capabilities': {},
                                        'clientInfo': {'name': 'tempo-ticker', 'version': '1'}})
        self.server = reply.get('serverInfo', {})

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
        if result.get('isError'):
            raise RuntimeError(result)
        text = result['content'][0]['text']
        try:
            return json.loads(text)
        except json.JSONDecodeError:
            return text

    def close(self):
        self.process.stdin.close()
        self.process.wait(timeout=10)


def assemble(source, rom, assembler='asm198x'):
    sym = Path(rom).with_suffix('.sym')
    listing = Path(rom).with_suffix('.lst.json')
    result = subprocess.run([assembler, '--dialect', 'ca65', f'--sym={sym}',
                             f'--listing-json={listing}', str(source), '-o', str(rom)],
                            capture_output=True, text=True, cwd=ROOT)
    assert result.returncode == 0, result.stderr + result.stdout
    symbols = {}
    for line in sym.read_text().splitlines():
        name, _, value = line.partition(' = $')
        symbols[name] = int(value, 16)
    return symbols, json.loads(listing.read_text())


def costs(listing):
    """The assembler's byte and cycle counts for the reusable routine."""
    labels = {item['name']: item for item in listing['labels']}
    step = labels['ticker_step']
    return {'ticker_step': {'bytes': step['bytes'],
                            'cycles_through_rts': step['cycles']['max'],
                            'cycles_including_jsr': step['cycles']['max'] + 6}}


def build_programs(assembler, output):
    """Assemble every case into output/<case>/program.nes, without the emulator."""
    out = Path(output).resolve()
    for name, (source, _tempo, _one) in CASES.items():
        (out / name).mkdir(parents=True, exist_ok=True)
        assemble(ROOT / source, out / name / 'program.nes', assembler)


def run_case(emulator, rom, symbols, wav):
    """Step one frame at a time; return each frame's state and the server identity."""
    base = symbols['ticker_total']
    layout = {name: symbols[name] - base for name in
              ['ticker_total', 'ticker_tempo', 'frame_count', 'music_row', 'effect_step']}
    span = max(layout.values()) + 1
    machine = Nes(emulator)
    samples = []
    reached = 0
    try:
        machine.call('load_media', slot='cartridge-1', kind='cartridge', path=str(rom))
        machine.call('reset')
        machine.call('clear_audio_capture')
        for _ in range(FRAMES + 4):
            ran = machine.call('run_frames', frames=1)
            assert ran['stop_reason'] == 'ReachedTarget', ran
            reached = ran['reached']     # PPU dots since reset
            data = machine.call('memory_read', addr=base, len=span)['bytes']
            at = lambda key, i=0: data[layout[key] + i]
            samples.append({'nmi': at('frame_count') + 256 * at('frame_count', 1),
                            'total': [at('ticker_total'), at('ticker_total', 1)],
                            'tempo': [at('ticker_tempo'), at('ticker_tempo', 1)],
                            'row': at('music_row'), 'effect_step': at('effect_step')})
        machine.call('save_audio_capture', path=str(wav))
    finally:
        machine.close()
    # Reset stops just short of a frame boundary, so the first "frame" is a
    # few dots long. Time the capture by the dots actually run.
    return samples, machine.server, reached / (3 * CPU_HZ)


def ticks(states, key, first, last):
    """NMIs on which `key` changed, from `first` to `last`."""
    return [n for n in range(first + 1, last + 1) if states[n][key] != states[n - 1][key]]


def gaps(frames):
    return [b - a for a, b in zip(frames, frames[1:])]


def read_wav(path):
    with wave.open(str(path)) as stream:
        assert stream.getsampwidth() == 2 and stream.getnchannels() == 1
        rate = stream.getframerate()
        samples = array('h', stream.readframes(stream.getnframes()))
    if sys.byteorder != 'little':
        samples.byteswap()
    return rate, samples


def check_timebase(rate, count, emulated):
    playback = count / rate
    if abs(playback - emulated) > 0.002:
        raise AssertionError(f'WAV duration {playback:.6f}s differs from emulated '
                             f'{emulated:.6f}s by more than 2 ms')
    return playback


def audio_rows(samples, per_frame, limit):
    """Split pulse 1 into rows where its period changes; return (start, Hz) pairs.

    Times are in samples. A row is a run of at least four rising zero
    crossings with periods within 3% of each other; the odd crossing where
    a retriggered note restarts its waveform joins no run.
    """
    rising = [i for i in range(1, min(limit, len(samples)))
              if samples[i - 1] < 0 <= samples[i]]
    runs, current = [], [rising[0]]
    for edge in rising[1:]:
        period = edge - current[-1]
        if len(current) == 1 or abs(period / (current[-1] - current[-2]) - 1) < 0.03:
            current.append(edge)
        else:
            runs.append(current)
            current = [current[-1], edge]
    runs.append(current)
    rows = []
    for run in runs:
        if len(run) < 5:
            continue
        hz = per_frame * FRAME_HZ * (len(run) - 1) / (run[-1] - run[0])
        rows.append((run[0], hz))
    return rows


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--emulator', required=True, help='path to emu198x-nes')
    parser.add_argument('--output', type=Path, required=True)
    parser.add_argument('--assembler', default='asm198x')
    args = parser.parse_args()
    out = args.output.resolve()
    out.mkdir(parents=True, exist_ok=True)
    tune, effect, timers = note_table()
    report = {
        'target': 'NTSC NES (Emu198x model nintendo-nes-ntsc), NROM, rendering off; '
                  'pulse 1 tune, pulse 2 effect; NMI once per frame',
        'method': 'Complete ROMs in emu198x-nes --mcp, stepped one frame at a time; the '
                  "program's own NMI counter, totals, row and effect step read after "
                  'every frame and compared with an arithmetic model; rows found '
                  'independently in the captured PCM by pitch',
        'sources': {name: sha(ROOT / name) for name in SOURCES},
        'observer_sha256': sha(Path(__file__)),
        'emulator_sha256': sha(shutil.which(args.emulator) or args.emulator),
        'assembler_sha256': sha(shutil.which(args.assembler) or args.assembler),
        'frames_per_case': FRAMES,
        'cases': [],
        'limits': 'Emulator observations on one NTSC configuration; no PAL/Dendy, '
                  'original-hardware or listening claim.',
    }
    results = {}
    for name, (source, tempo, one_ticker) in CASES.items():
        directory = out / name
        directory.mkdir(exist_ok=True)
        rom = directory / 'program.nes'
        symbols, listing = assemble(ROOT / source, rom, args.assembler)
        if name == 'demo':
            report['costs'] = costs(listing)
            assert report['costs']['ticker_step']['bytes'] == 8, report['costs']
        wav = directory / 'capture.wav'
        samples, server, emulated = run_case(args.emulator, rom, symbols, wav)
        report['emulator_reported'] = server

        # Each sampled frame must contain exactly one NMI.
        counts = [s['nmi'] for s in samples]
        first = next(i for i, c in enumerate(counts) if c >= 1)
        steps = gaps(counts[first:])
        assert set(steps) == {1}, (name, 'NMIs per frame', sorted(set(steps)))
        observed = {s['nmi']: s for s in samples if s['nmi'] >= 1}
        last = max(n for n in observed if n <= FRAMES)
        predicted = model(tempo, one_ticker, last)
        mismatches = [n for n in range(1, last + 1)
                      if {k: observed[n][k] for k in ('total', 'tempo', 'row', 'effect_step')}
                      != predicted[n]]
        assert not mismatches, (name, 'model differs at NMIs', mismatches[:5],
                                observed[mismatches[0]], predicted[mismatches[0]])
        predicted[0] = {'row': 0, 'effect_step': IDLE}
        observed[0] = predicted[0]
        row_ticks = ticks(observed, 'row', 0, last)
        effect_ticks = ticks(observed, 'effect_step', EFFECT_FRAME, last)
        row_gaps = gaps([0] + row_ticks)
        before_effect = [g for t, g in zip(row_ticks, row_gaps) if t < EFFECT_FRAME]
        effect_gaps = gaps([EFFECT_FRAME] + effect_ticks)
        effect_frames = effect_ticks[-1] - EFFECT_FRAME if effect_ticks else None
        entry = {
            'name': name, 'source': source, 'tune_tempo': f'${tempo:02X}',
            'one_ticker': one_ticker,
            'rom_sha256': sha(rom), 'nmis_compared_with_model': last,
            'first_sampled_frame_with_nmi': first + 1,
            'row_tick_nmis': row_ticks,
            'row_frames': row_gaps,
            'row_frames_histogram': {str(k): row_gaps.count(k) for k in sorted(set(row_gaps))},
            # The total returns to its starting value after 256 frames, so
            # the pattern of row lengths repeats from there.
            'rows_in_first_256_frames': sum(1 for t in row_ticks if t <= 256),
            'total_after_256_frames': observed[256]['total'][0],
            'model_frames_per_row': round(256 / tempo, 4),
            'rows_per_second_ntsc': round(FRAME_HZ * len(row_ticks) / row_ticks[-1], 3),
            'effect_step_nmis': effect_ticks,
            'effect_step_frames': effect_gaps,
            'effect_frames_until_silent': effect_frames,
        }

        # Audio: rows by pitch, before the effect joins on pulse 2.
        rate, pcm = read_wav(wav)
        playback = check_timebase(rate, len(pcm), emulated)
        per_frame = len(pcm) / emulated / FRAME_HZ    # samples per emulated frame
        heard = audio_rows(pcm, per_frame, int(per_frame * (EFFECT_FRAME - 2)))
        # Row 0 starts in the reset code, part-way through a frame, so its
        # length is not a whole number of frames; compare from row 1 on.
        starts = [round((b - a) / per_frame, 2) for (a, _), (b, _) in zip(heard, heard[1:])]
        heard_gaps = [round(g) for g in starts[1:]]
        expected_gaps = before_effect[1:len(heard_gaps) + 1]
        assert len(heard_gaps) >= 40, (name, 'too few rows heard', len(heard_gaps))
        assert heard_gaps == expected_gaps, (name, 'audio rows', heard_gaps, expected_gaps)
        assert all(abs(g - round(g)) < 0.25 for g in starts[1:]), (name, 'row starts', starts)
        notes = []
        for index, (_start, hz) in enumerate(heard):
            timer = timers[tune[index % ROWS]]
            nominal = CPU_HZ / (16 * (timer + 1))
            assert abs(hz / nominal - 1) < 0.01, (name, 'row', index, hz, nominal)
            notes.append(round(hz, 1))
        entry['audio'] = {
            'wav_sha256': sha(wav), 'header_rate': rate, 'sample_count': len(pcm),
            'playback_seconds': round(playback, 6),
            'emulated_seconds': round(emulated, 6),
            'rows_found_by_pitch': len(heard),
            'row_frames_compared': heard_gaps,
            'row_frames_from_audio': starts,
            'row_hz_from_audio': notes,
        }
        entry['checks'] = [
            'Every sampled frame holds exactly one NMI',
            f'Totals, tempos, row and effect step match the model after all {last} NMIs',
            'Rows found by pitch in the PCM repeat the memory row intervals in order',
            "Each audible row is within 1% of the tune's next note",
            'WAV playback duration within 2 ms of emulated time',
        ]
        results[name] = entry
        report['cases'].append(entry)
        print('PASS', name, f'${tempo:02X}', 'rows', row_gaps[:12], 'effect', effect_gaps,
              flush=True)

    # The claims the page makes, from the records above.
    whole, demo, custom, wrong = (results[k] for k in ('whole-frame', 'demo', 'custom', 'wrong'))
    assert set(whole['row_frames']) == {4}
    assert set(demo['row_frames']) == {4, 5}
    assert demo['row_frames'][:8] == [5, 4, 5, 4, 5, 4, 5, 4]
    for case in (whole, demo, custom):      # tempo rows in exactly 256 frames
        assert case['rows_in_first_256_frames'] == int(case['tune_tempo'][1:], 16)
        assert case['total_after_256_frames'] == 0 and 256 in case['row_tick_nmis']
    assert set(custom['row_frames']) == {5, 6} and custom['row_frames'][0] == 6
    assert demo['effect_step_frames'] == [2] * EFFECT_STEPS
    assert whole['effect_step_frames'] == custom['effect_step_frames'] == [2] * EFFECT_STEPS
    assert wrong['row_tick_nmis'] == demo['row_tick_nmis'], 'the tune itself is unchanged'
    # The first wrong step waits for whatever is left of the current row.
    assert set(wrong['effect_step_frames'][1:]) == {4, 5}
    assert set(wrong['effect_step_nmis']) <= set(wrong['row_tick_nmis'])
    # Control: each capture's rows must not also fit another tempo's record.
    for a, b in [('demo', 'whole-frame'), ('custom', 'demo'), ('whole-frame', 'custom')]:
        heard = results[a]['audio']['row_frames_compared']
        assert heard != results[b]['row_frames'][1:len(heard) + 1], (a, b)
    report['comparison'] = {
        'effect_frames_until_silent': {k: results[k]['effect_frames_until_silent']
                                       for k in results},
        'wrong_effect_steps_on_tune_ticks': True,
        'audio_rows_rejected_against_another_tempo': [
            'demo vs whole-frame', 'custom vs demo', 'whole-frame vs custom'],
    }
    print('PASS effect lasts', report['comparison']['effect_frames_until_silent'])

    # Change only the header of real captured audio: the duration check must fail.
    source_wav = out / 'demo' / 'capture.wav'
    bad_wav = out / 'negative-wrong-rate.wav'
    with wave.open(str(source_wav)) as good, wave.open(str(bad_wav), 'wb') as bad:
        bad.setparams(good.getparams())
        bad.setframerate(round(good.getframerate() * 48000 / 47100))
        bad.writeframes(good.readframes(good.getnframes()))
    rate, pcm = read_wav(bad_wav)
    try:
        check_timebase(rate, len(pcm), results['demo']['audio']['emulated_seconds'])
    except AssertionError as error:
        report['negative_control'] = {'wav_sha256': sha(bad_wav), 'rejection': str(error)}
        print('PASS negative control rejected', error)
    else:
        raise AssertionError('Duration check accepted a deliberately mislabelled WAV')

    report['status'] = 'passed'
    report['tools'] = {name: EVIDENCE.tool_identity(path) for name, path in
                       [('assembler', args.assembler), ('emulator', args.emulator)]}
    report['programs'] = {f"{c['name']}/program.nes": c['rom_sha256'] for c in report['cases']}
    (out / 'results.json').write_text(json.dumps(report, indent=2) + '\n')


if __name__ == '__main__':
    main()
