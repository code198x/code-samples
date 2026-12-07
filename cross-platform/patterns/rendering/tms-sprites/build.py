"""Assemble original reset sprite fixtures using the TMS sprite include."""

from __future__ import annotations

import argparse
import json
import subprocess
from pathlib import Path
from typing import Any

SHARED = Path(__file__).resolve().parent
ROOT = SHARED.parents[3]
KERNEL = SHARED / "sprites.inc"


def build(
    system: str, assembler: str, variant: str = "positive"
) -> tuple[dict[str, Any], Path]:
    cfg = next(
        c
        for c in json.loads((SHARED / "systems.json").read_text())
        if c["machine_id"] == system
    )
    folder = ROOT / cfg["folder"] / "patterns/assembly/rendering/hardware-sprites"
    out = folder / "build"
    out.mkdir(exist_ok=True)
    kernel = KERNEL.read_text()
    if variant == "wrong-colour":
        needle = "    ld a,(S+6)          ; attribute byte 3\n    call spr_out\n"
        replacement = "    ld a,(S+3)          ; attribute byte 3\n    call spr_out\n"
    elif variant == "wrong-quadrant":
        needle = "    ld a,(S+3)\n    and $fc\n"
        replacement = "    ld a,(S+3)\n    and $f8\n"
    elif variant != "positive":
        raise ValueError(variant)
    if variant != "positive":
        if kernel.count(needle) != 1:
            raise ValueError("Failure control target changed")
        kernel = kernel.replace(needle, replacement)
    (out / "kernel.inc").write_text(kernel)
    source = (
        (folder / "demo.asm")
        .read_text()
        .replace(
            '"../../../../../cross-platform/patterns/rendering/tms-sprites/sprites.inc"',
            '"' + str(out / "kernel.inc") + '"',
        )
    )
    (out / "selected.asm").write_text(source)
    subprocess.run(
        [
            assembler,
            "--dialect",
            "pasmonext",
            "--cpu",
            "z80",
            "--sym",
            "build/selected.asm",
            "-o",
            "build/raw.bin",
        ],
        cwd=folder,
        check=True,
        timeout=45,
    )
    raw = (out / "raw.bin").read_bytes()
    if not raw or len(raw) > cfg["size"]:
        raise ValueError("Fixture does not fit its original reset ROM")
    image = out / "fixture.bin"
    image.write_bytes(raw.ljust(cfg["size"], b"\0"))
    return cfg, image


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--system", required=True)
    parser.add_argument("--assembler", default="asm198x")
    parser.add_argument(
        "--variant",
        default="positive",
        choices=["positive", "wrong-colour", "wrong-quadrant"],
    )
    args = parser.parse_args()
    print(build(args.system, args.assembler, args.variant)[1])
