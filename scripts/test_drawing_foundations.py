"""Prove retained evidence rejects drift, missing observations and rehashed bad data."""

from __future__ import annotations

import contextlib
import hashlib
import importlib.util
import io
import json
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location(
    "drawing_check", ROOT / "scripts/check-drawing-foundations.py"
)
assert spec and spec.loader
C = importlib.util.module_from_spec(spec)
spec.loader.exec_module(C)


class DrawingReadiness(unittest.TestCase):
    class Machine:
        def __init__(self, replies):
            self.replies = iter(replies)
            self.budgets = []

        def call(self, name, **args):
            if name == "run_frames":
                self.budgets.append(args["frames"])
                stop, self.mailbox = next(self.replies)
                return stop
            assert name == "memory_read" and args == {"addr": 0xc100, "len": 2}
            return {"bytes": self.mailbox}

    def test_game_boy_retries_no_frame_until_caller_is_ready(self):
        m = self.Machine([
            ({"stop_reason": "NoFrame"}, [0, 0]),
            ({"stop_reason": "NoFrame"}, [0, 0]),
            ({"stop_reason": "ReachedTarget"}, [0, 239]),
        ])
        C.V.wait_for_caller(m, {"machine_id": "game-boy", "command": 0xc100})
        self.assertEqual(m.budgets, [120, 40, 40])

    def test_game_boy_bounds_retries_and_requires_mailbox(self):
        m = self.Machine([({"stop_reason": "NoFrame"}, [0, 0])] * 4)
        with self.assertRaisesRegex(AssertionError, "mailbox=0000.*NoFrame"):
            C.V.wait_for_caller(m, {"machine_id": "game-boy", "command": 0xc100})
        self.assertEqual(m.budgets, [120, 40, 40, 40])

    def test_other_machines_keep_the_single_startup_request(self):
        m = self.Machine([({"stop_reason": "NoFrame"}, [0, 0])])
        with self.assertRaisesRegex(AssertionError, "never reached ready"):
            C.V.wait_for_caller(m, {"machine_id": "spectrum", "command": 0xc100})
        self.assertEqual(m.budgets, [120])


class DrawingEvidence(unittest.TestCase):
    def fixture(self, system: str = "spectrum"):
        cfg = next(
            c
            for c in json.loads((C.S / "systems.json").read_text())
            if c["machine_id"] == system
        )
        td = tempfile.TemporaryDirectory()
        self.addCleanup(td.cleanup)
        root = Path(td.name)
        sub = (
            Path(cfg["folder"])
            / "patterns/assembly/rendering"
            / cfg["family"]
            / "verification"
        )
        shutil.copytree(ROOT / sub, root / sub)
        record = json.loads((root / sub / "results.json").read_text())
        for name in record["sources"]:
            (root / name).parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(ROOT / name, root / name)
        return cfg, root, root / sub, record

    def reject(self, cfg, root):
        with (
            contextlib.redirect_stdout(io.StringIO()),
            self.assertRaises((AssertionError, FileNotFoundError, KeyError)),
        ):
            C.check(cfg, root)

    def test_unknown_system_cannot_pass_without_execution(self):
        result = subprocess.run(
            [
                sys.executable,
                str(ROOT / "scripts/verify-drawing-foundations.py"),
                "--native",
                "/not-used",
                "--assembler",
                "/not-used",
                "--system",
                "does-not-exist",
            ],
            check=False,
            capture_output=True,
            text=True,
            timeout=10,
        )
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("No matching system", result.stderr)

    def test_forged_program_is_rebuilt(self):
        """A consistent claim of other bytes is caught only by the rebuild."""
        cfg, root, out, record = self.fixture()
        record["fault"]["fixture_sha256"] = "0" * 64
        (out / "results.json").write_text(json.dumps(record))
        with self.assertRaisesRegex(AssertionError, "^Program bytes differ"):
            C.check(cfg, root)

    def test_source_digests_are_provenance(self):
        """Changed, added or removed source text alone does not make a record stale."""
        cfg, root, out, record = self.fixture()
        record["sources"] = dict.fromkeys(list(record["sources"])[1:], "0" * 64)
        (out / "results.json").write_text(json.dumps(record))
        C.check(cfg, root)

    def test_no_empty_records(self):
        cfg, root, out, _ = self.fixture()
        (out / "results.json").write_text("{}")
        self.reject(cfg, root)

    def test_missing_snapshot(self):
        cfg, root, out, _ = self.fixture()
        (out / "positive-0.dat").unlink()
        self.reject(cfg, root)

    def test_missing_completed_fault(self):
        cfg, root, out, r = self.fixture()
        r["fault"]["fault_mismatches"] = 0
        (out / "results.json").write_text(json.dumps(r))
        self.reject(cfg, root)

    def test_changed_capture(self):
        cfg, root, out, _ = self.fixture()
        (out / "positive-6.png").write_bytes(b"broken")
        self.reject(cfg, root)

    def test_rehashed_bitmap_still_fails_oracle(self):
        cfg, root, out, r = self.fixture()
        name = "positive-0.dat"
        data = bytearray((out / name).read_bytes())
        data[20] ^= 1
        (out / name).write_bytes(data)
        digest = hashlib.sha256(data).hexdigest()
        r["artifacts"][name] = digest
        r["positive"]["cases"][0]["memory_sha256"] = digest
        (out / "results.json").write_text(json.dumps(r))
        self.reject(cfg, root)

    def test_rehashed_glyph_still_fails_oracle(self):
        cfg, root, out, r = self.fixture("game-boy")
        name = "positive-0.dat"
        data = bytearray((out / name).read_bytes())
        data[16:18] = data[16:18][::-1]
        (out / name).write_bytes(data)
        digest = hashlib.sha256(data).hexdigest()
        r["artifacts"][name] = digest
        r["positive"]["cases"][0]["memory_sha256"] = digest
        (out / "results.json").write_text(json.dumps(r))
        self.reject(cfg, root)

    def test_missing_call(self):
        cfg, root, out, r = self.fixture()
        r["positive"]["cases"].pop()
        (out / "results.json").write_text(json.dumps(r))
        self.reject(cfg, root)


if __name__ == "__main__":
    unittest.main()
