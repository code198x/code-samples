"""Recompute sprite evidence from the oracle, not recorded pass flags.

The sprite verifier works live: it holds the machine's VRAM in the oracle
and never retains per-case dumps, so unlike check-tms-glyphs.py this
checker cannot re-read recorded VRAM. What it can do is replay the oracle
over the retained captures -- rebuilding each fixture, re-running the
model's case list to the capture point and re-judging every PNG -- and
require the record's claims to fall out of that replay.
"""

from __future__ import annotations

import argparse
import importlib.util
import json
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location(
    "tms_sprites_verify", ROOT / "scripts/verify-tms-sprites.py"
)
if spec is None or spec.loader is None:
    raise ValueError("Cannot load maintained verifier")
V = importlib.util.module_from_spec(spec)
spec.loader.exec_module(V)
M = V.M
require = V.require
spec = importlib.util.spec_from_file_location(
    "evidence_bytes", ROOT / "scripts/evidence_bytes.py"
)
if spec is None or spec.loader is None:
    raise ValueError("Cannot load evidence_bytes")
E = importlib.util.module_from_spec(spec)
spec.loader.exec_module(E)

# The fault controls swap equal-length instructions, so every variant
# assembles to the same kernel size; a change here means the kernel itself
# moved and the record must be re-recorded deliberately.
KERNEL_BYTES = 365


def fixture(c: dict[str, Any], variant: str, root: Path = ROOT) -> Any:
    """The shared build.py's build(), called as the recorder calls it."""
    return E.function(
        root / V.S.relative_to(ROOT) / "build.py",
        "build",
        (c["machine_id"], E.ASSEMBLER, variant),
        root / c["folder"] / "patterns/assembly/rendering/hardware-sprites",
        ("build/fixture.bin",),
    )


def oracle_pixels(c: dict[str, Any], index: int) -> tuple[tuple[int, int], bytes]:
    """The oracle's expected frame after cases 0..index, R1 image tracked."""
    memory = M.initial()
    r1 = 0xC0
    for call in M.cases()[: index + 1]:
        M.apply(memory, call)
        r1 = M.r1_image(call, r1)
    return M.pixels(c, memory, r1)


def check(c: dict[str, Any], root: Path = ROOT) -> None:
    out = (
        root / c["folder"] / "patterns/assembly/rendering/hardware-sprites/verification"
    )
    record = json.loads((out / "results.json").read_text())
    require(
        set(record) == {"machine_id", "variants", "sources", "artifacts"},
        "Incomplete evidence record",
    )
    require(record["machine_id"] == c["machine_id"], "Wrong machine")
    tools = {
        t["tool"]: t
        for t in json.loads((root / V.S.relative_to(ROOT) / "toolchain.json").read_text())
    }
    require(
        set(record["variants"]) == set(M.VARIANTS), "Missing completed build variant"
    )
    sizes = {result["kernel_bytes"] for result in record["variants"].values()}
    require(sizes == {KERNEL_BYTES}, "Unexpected kernel storage size")
    required_artifacts = set()
    for variant in M.VARIANTS:
        result = record["variants"][variant]
        # The record is stale when its program's bytes change, not its sources' text.
        E.require_program(
            fixture(c, variant, root),
            "build/fixture.bin",
            result["assembler_sha256"],
            recorded_sha256=result["fixture_sha256"],
        )
        require(
            result["emulator_sha256"] == tools[c["binary"]]["binary_sha256"],
            "Wrong emulator",
        )
        require(
            result["assembler_sha256"] == tools["asm198x"]["binary_sha256"],
            "Wrong assembler",
        )
        require(result["source_address"] == c["ram"] + 640, "Wrong source allocation")
        require(
            {entry["index"] for entry in result["captures"]} == set(V.CAPTURES),
            "Capture set differs",
        )
        # Replay the oracle to each capture point and re-judge the retained
        # PNG: the recorded pixel_faults must fall out of the replay exactly.
        pixel_faults = 0
        for entry in result["captures"]:
            capture = f"{variant}-{entry['index']}.png"
            require(entry["capture"] == capture, "Capture naming differs")
            required_artifacts.add(capture)
            mismatch = V.PNG.raster(out / capture) != oracle_pixels(c, entry["index"])
            require(
                variant != "positive" or not mismatch,
                "Independent native pixels differ",
            )
            pixel_faults += int(mismatch)
        require(
            result["pixel_faults"] == pixel_faults,
            "Recorded pixel faults differ from the replay",
        )
        require(
            variant != "positive" or result["memory_faults"] == 0,
            "Correct code recorded memory faults",
        )
        require(
            variant == "positive" or (result["memory_faults"] > 0 and pixel_faults > 0),
            "Faulty code escaped independent checks",
        )
    require(set(record["artifacts"]) == required_artifacts, "Observation set differs")
    for name, digest in record["artifacts"].items():
        require(Path(name).name == name, "Unsafe observation name")
        require(V.T.sha(out / name) == digest, "Observation hash differs: " + name)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--system")
    args = parser.parse_args()
    selected = [
        c
        for c in json.loads((V.S / "systems.json").read_text())
        if args.system is None or c["machine_id"] == args.system
    ]
    require(bool(selected), "No matching system; nothing checked")
    for cfg in selected:
        check(cfg)
        print(cfg["machine_id"], "retained evidence PASS")
