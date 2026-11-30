"""Independent cycle-count controls for the one-shot observer."""
import math
import unittest

from verify import count_cycles, one_shot_onset

CYCLE = 92


def burst(cycles, tail=False):
    samples = [round(20000 * math.sin(2 * math.pi * i / CYCLE))
               for i in range(cycles * CYCLE)]
    samples.extend(round(3500 * math.exp(-i / (10 * CYCLE))) if tail else 0
                   for i in range((42 - cycles) * CYCLE))
    return samples


class CycleCountTests(unittest.TestCase):
    def test_eight_cycles_with_or_without_filter_decay(self):
        for tail in (False, True):
            with self.subTest(tail=tail):
                self.assertEqual(count_cycles(burst(8, tail), 0, CYCLE), 8)

    def test_missing_extra_and_continuing_cycles_are_distinguished(self):
        for cycles in (7, 9, 40):
            with self.subTest(cycles=cycles):
                measured = count_cycles(burst(cycles, True), 0, CYCLE)
                self.assertEqual(measured, cycles)
                self.assertNotEqual(measured, 8)

    def test_finds_burst_on_both_sides_of_old_half_second_gate(self):
        rate = 48000
        tone = burst(6)
        for shot in (rate // 2 - 73, rate // 2 + 409):
            with self.subTest(shot=shot):
                samples = tone + [0] * (shot - len(tone)) + burst(8)
                start = one_shot_onset(samples, rate)
                self.assertEqual(start, shot + 1)
                self.assertEqual(count_cycles(samples, start, CYCLE), 8)

    def test_missing_second_burst_is_rejected(self):
        with self.assertRaisesRegex(AssertionError, 'Missing one-shot'):
            one_shot_onset(burst(6, tail=True), 48000)

    def test_dc_or_decay_alone_is_not_a_cycle(self):
        self.assertEqual(count_cycles([20000] * (42 * CYCLE), 0, CYCLE), 0)
        decay = [round(20000 * math.exp(-i / CYCLE)) for i in range(42 * CYCLE)]
        self.assertEqual(count_cycles(decay, 0, CYCLE), 0)


if __name__ == '__main__':
    unittest.main()
