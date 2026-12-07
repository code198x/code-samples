"""Evidence must reject corrupted sprite observations, even rehashed ones."""

from __future__ import annotations

import importlib.util
import json
import shutil
import subprocess
import sys
import tempfile
import unittest
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location(
    "tms_sprites_checker", ROOT / "scripts/check-tms-sprites.py"
)
if spec is None or spec.loader is None:
    raise ValueError("Cannot load checker")
C = importlib.util.module_from_spec(spec)
spec.loader.exec_module(C)


class EvidenceControls(unittest.TestCase):
    def setUp(self) -> None:
        self.temporary = tempfile.TemporaryDirectory(prefix="tms-sprite-evidence-")
        self.addCleanup(self.temporary.cleanup)
        self.root = Path(self.temporary.name)
        self.cfg = json.loads((C.V.S / "systems.json").read_text())[0]
        for path in C.V.paths():
            dest = self.root / path.relative_to(ROOT)
            dest.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(path, dest)
        self.relative = (
            Path(self.cfg["folder"])
            / "patterns/assembly/rendering/hardware-sprites/verification"
        )
        shutil.copytree(ROOT / self.relative, self.root / self.relative)
        self.out = self.root / self.relative
        self.record = json.loads((self.out / "results.json").read_text())

    def save(self) -> None:
        (self.out / "results.json").write_text(json.dumps(self.record))

    def reject(self) -> None:
        self.save()
        with self.assertRaises(
            (AssertionError, FileNotFoundError, ValueError, KeyError, zlib.error)
        ):
            C.check(self.cfg, self.root)

    def test_the_real_record_passes(self) -> None:
        C.check(self.cfg, self.root)

    def test_swapped_capture_rehashed_still_fails(self) -> None:
        """A faulty frame rehashed into the positive set cannot pass the replay."""
        name = "positive-3.png"
        shutil.copy2(self.out / "wrong-colour-3.png", self.out / name)
        self.record["artifacts"][name] = C.V.T.sha(self.out / name)
        self.reject()

    def test_altered_faulty_capture_changes_the_replay_count(self) -> None:
        name = "wrong-colour-7.png"
        data = bytearray((self.out / name).read_bytes())
        data[-100] ^= 0xFF
        (self.out / name).write_bytes(bytes(data))
        self.record["artifacts"][name] = C.V.T.sha(self.out / name)
        self.reject()

    def test_missing_completed_variant_fails(self) -> None:
        del self.record["variants"]["wrong-quadrant"]
        self.reject()

    def test_claimed_nonfailing_control_fails(self) -> None:
        self.record["variants"]["wrong-colour"]["memory_faults"] = 0
        self.reject()

    def test_forged_positive_pixel_faults_fail(self) -> None:
        self.record["variants"]["positive"]["pixel_faults"] = 1
        self.reject()

    def test_moved_capture_index_fails(self) -> None:
        self.record["variants"]["positive"]["captures"][0]["index"] = 4
        self.reject()

    def test_wrong_tool_fails(self) -> None:
        self.record["variants"]["positive"]["emulator_sha256"] = "0" * 64
        self.reject()

    def test_forged_program_is_rebuilt(self) -> None:
        """A consistent claim of other bytes is caught only by the rebuild."""
        self.record["variants"]["wrong-colour"]["fixture_sha256"] = "0" * 64
        self.save()
        with self.assertRaisesRegex(AssertionError, "^Program bytes differ"):
            C.check(self.cfg, self.root)

    def test_comment_only_source_change_does_not_stale_the_record(self) -> None:
        """The record is stale when the program's bytes change, not its text."""
        demo = (
            self.root
            / self.cfg["folder"]
            / "patterns/assembly/rendering/hardware-sprites/demo.asm"
        )
        demo.write_text(demo.read_text() + "; provenance note\n")
        C.check(self.cfg, self.root)

    def test_program_changing_source_edit_fails(self) -> None:
        demo = (
            self.root
            / self.cfg["folder"]
            / "patterns/assembly/rendering/hardware-sprites/demo.asm"
        )
        demo.write_text(demo.read_text().replace("db 0,$80", "db 0,$82", 1))
        self.reject()

    def test_unsafe_observation_name_fails(self) -> None:
        self.record["artifacts"]["../positive-3.png"] = self.record["artifacts"][
            "positive-3.png"
        ]
        self.reject()

    def test_unknown_machine_cannot_check_nothing(self) -> None:
        result = subprocess.run(
            [
                sys.executable,
                str(ROOT / "scripts/check-tms-sprites.py"),
                "--system",
                "absent-machine",
            ],
            check=False,
            capture_output=True,
            text=True,
            timeout=15,
        )
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("No matching system", result.stderr)


if __name__ == "__main__":
    unittest.main()
