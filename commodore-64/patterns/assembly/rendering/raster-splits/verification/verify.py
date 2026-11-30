"""Observe delayed raster splits, foreground survival and complete pictures."""

from __future__ import annotations

import argparse
import importlib.util
import json
import shutil
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parents[1]
REPO = ROOT.parents[4]
HELPER = ROOT.parents[1] / "physics/sprite-movement-bounds/verification/verify.py"
SPEC = importlib.util.spec_from_file_location("c64_execution", HELPER)
assert SPEC is not None and SPEC.loader is not None
RUN = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(RUN)
require, sha = RUN.require, RUN.sha


def picture(path: Path, line: int, engine: str, model: str) -> dict[str, Any]:
    width, height, pixels = RUN.PNG.pixels(path)
    # Native raster origins, not sprite Y coordinates (sprites start a line later).
    # Emu198x stores all lines; VICE's normal crop begins at PAL 16 / NTSC 28.
    ox, oy = (24, 0) if engine == "emu" else (8, -16 if model == "pal" else -28)
    actual = {(x - ox, y - oy): colour for (x, y), colour in pixels.items()}
    require(bool(actual), "missing blue region")
    require(
        all(24 <= x <= 343 and line <= y <= 250 for x, y in actual),
        "colour outside the lower display region",
    )
    colours = set(actual.values())
    require(len(colours) == 1, "lower region has more than one colour")
    red, green, blue = next(iter(colours))
    require(blue > red and blue > green, "lower region is not blue")
    starts = []
    for x in range(24, 344):
        rows = sorted(y for px, y in actual if px == x)
        require(bool(rows), f"missing blue column {x}")
        start = rows[0]
        # A bounded demo check, not a universal interrupt latency guarantee.
        require(line <= start <= line + 3, f"late transition at {x}: {start}")
        require(rows == list(range(start, 251)), f"holes in column {x}")
        starts.append(start)
    # Observed in the separately executed VICE 3.10 fixture, with this caller.
    # These are regression expectations for the example, not hardware guarantees.
    expected_range = [line + 1, line + (2 if line == 131 else 1)]
    require(
        [min(starts), max(starts)] == expected_range,
        "transition differs from reference capture",
    )
    runs = []
    for x, start in enumerate(starts, 24):
        if runs and runs[-1][2] == start:
            runs[-1][1] = x
        else:
            runs.append([x, x, start])
    return {
        "dimensions": [width, height],
        "compare_line": line,
        "first_blue_line_range": [min(starts), max(starts)],
        "first_blue_line_runs": runs,
        "blue_rgb": [red, green, blue],
        "blue_pixels": len(actual),
        "sha256": sha(path),
    }


# The split lines the maintained routine is run at, and each program's folder.
LINES = (64, 130, 131, 200)
PROGRAMS = (
    "baseline",
    *(f"line-{line}" for line in LINES),
    "negative",
    "capture-refresh",
)


def raster_program(
    args: argparse.Namespace,
    dest: Path,
    line: int,
    *,
    baseline: bool = False,
    broken: bool = False,
) -> tuple[Path, dict[str, int]]:
    dest.mkdir(parents=True, exist_ok=True)
    caller = (ROOT / "demo.asm").read_text()
    include = ROOT / ("verification/baseline.inc" if baseline else "split.inc")
    routine = include.read_text().replace("SPLIT_LINE  = 130", f"SPLIT_LINE  = {line}")
    if baseline:
        caller = caller.replace("jsr split_init", "jsr setup")
    if broken:
        original = "    lda #$06               ; blue below the split"
        require(original in routine, "negative control did not find the colour write")
        routine = routine.replace(original, "    lda #$00")
    (dest / "split.inc").write_text(routine)
    return RUN.build(args, dest, caller)


def refresh_program(
    args: argparse.Namespace, dest: Path
) -> tuple[Path, dict[str, int]]:
    dest.mkdir(parents=True, exist_ok=True)
    (dest / "split.inc").write_text((ROOT / "split.inc").read_text())
    return RUN.build(args, dest, (ROOT / "demo.asm").read_text())


def build_programs(assembler: str, output: str) -> None:
    """Assemble every program the record lists into output/<folder>/demo.prg,
    without the emulators or ACME."""
    args = argparse.Namespace(assembler=assembler, acme=None)
    out = Path(output).resolve()
    raster_program(args, out / "baseline", 130, baseline=True)
    for line in LINES:
        raster_program(args, out / f"line-{line}", line)
    raster_program(args, out / "negative", 130, broken=True)
    refresh_program(args, out / "capture-refresh")


# The run this record replaces, kept for comparison.
EARLIER = {
    "recorded": "2026-10-10",
    "emulator": "Emu198x 292cb742…, an unreleased build",
    "values": "PAL line-131 first blue runs split at x=232/192/216 (VICE "
    "192/208/216); PAL capture frames 29/35/41, NTSC 30/36/42",
}


def vice_differences(rows: list[dict[str, Any]], line: int) -> list[dict[str, Any]]:
    """Each model where Emu198x's first blue line differs from VICE's.

    The mid-line case compares the blue runs at matched capture phases.
    """
    differences = []
    for model in ("pal", "ntsc"):
        runs = {
            engine: [
                row["picture"]["first_blue_line_runs"]
                for row in rows
                if row["engine"] == engine and row["model"] == model
            ]
            for engine in ("emu", "vice")
        }
        if runs["emu"] != runs["vice"]:
            differences.append(
                {
                    "line": line,
                    "model": model,
                    "emu_first_blue_line_runs": runs["emu"],
                    "vice_first_blue_line_runs": runs["vice"],
                }
            )
    return differences


def execute(
    args: argparse.Namespace,
    dest: Path,
    line: int,
    *,
    baseline: bool = False,
    broken: bool = False,
) -> tuple[list[dict[str, Any]], dict[str, int]]:
    prg, sym = raster_program(args, dest, line, baseline=baseline, broken=broken)
    results = []
    for model in ("pal", "ntsc"):
        align_capture = line == 131 and not baseline and not broken
        for engine in ("emu", "vice"):
            if engine == "emu":
                script = [
                    {"action": "run_frames", "frames": 20},
                ]
                for index in range(3):
                    script += [
                        # Leave a possible mid-instruction PC match from normal
                        # running before measuring completed guest frame updates.
                        {"action": "run_until_pc", "addr": sym["wait_top"]},
                        {"action": "run_until_pc", "addr": sym["picture_ready"]},
                        {"action": "memory_read", "addr": sym["frames"], "len": 2},
                    ]
                    for _ in range(3):
                        script += [
                            {"action": "run_until_pc", "addr": sym["wait_top"]},
                            {"action": "run_until_pc", "addr": sym["picture_ready"]},
                        ]
                    script += [
                        {"action": "memory_read", "addr": sym["frames"], "len": 2},
                        # Debug stepping resyncs the machine but does not emit
                        # a session frame. Refresh the capture through normal running.
                        {"action": "run_frames", "frames": 2},
                        {"action": "memory_read", "addr": sym["frames"], "len": 2},
                        {
                            "action": "save_screenshot",
                            "path": str(dest / f"{engine}-{model}-{index}.png"),
                        },
                    ]
                obs = RUN.emu(args, dest, prg, model, script)
                reads = [r["bytes"] for r in obs if r["kind"] == "memory_read"]
                require(len(reads) == 9, "missing foreground or capture observations")
                for before, after, capture in zip(
                    reads[::3], reads[1::3], reads[2::3], strict=True
                ):
                    require(
                        before[1] == capture[1] == 0
                        and after[0] - before[0] == 3
                        and capture[0] > after[0],
                        "foreground frame progress differs",
                    )
                states = reads[1::3]
                capture_counters = [state[0] for state in reads[2::3]]
            else:
                commands = [f'load "{prg}" 0']
                # VICE samples at line 256. Its draw buffer shows the equivalent
                # mid-line split phase one count before Emu198x's refreshed capture.
                targets = (
                    [counter - 1 for counter in capture_counters]
                    if align_capture
                    else [20, 23, 26]
                )
                for index, target in enumerate(targets):
                    commands += [
                        f"break exec ${sym['picture_ready']:04x} if @ram:${sym['frames']:04x} == ${target:02x}",
                        "g $0810" if index == 0 else "x",
                        "delete 1",
                        f'bsave "{dest / f"{engine}-{model}-{index}.bin"}" 0 ${sym["frames"]:04x} ${sym["errors"]:04x}',
                        f'screenshot "{dest / f"{engine}-{model}-{index}.png"}" 2',
                    ]
                RUN.vice(args, dest, model, commands)
                states = [
                    list((dest / f"{engine}-{model}-{i}.bin").read_bytes())
                    for i in range(3)
                ]
                capture_counters = [state[0] for state in states]
                require(capture_counters == targets, "incorrect VICE capture counters")
            require(len(states) == 3, "missing foreground observations")
            for index, state in enumerate(states):
                require(
                    len(state) == 2 and state[0] >= 20 and state[1] == 0,
                    f"foreground failed: {state}",
                )
                shot = dest / f"{engine}-{model}-{index}.png"
                row = {
                    "engine": engine,
                    "model": model,
                    "frame": state[0],
                    "counter_at_capture": capture_counters[index],
                    "errors": state[1],
                    "prg_sha256": sha(prg),
                    "normal_run_frames_before_capture": 2 if engine == "emu" else 0,
                }
                if broken:
                    try:
                        picture(shot, line, engine, model)
                    except AssertionError as error:
                        require(
                            str(error) == "missing blue region",
                            f"unexpected failure: {error}",
                        )
                        row["rejected"] = str(error)
                    else:
                        raise AssertionError("missing colour write was accepted")
                else:
                    row["picture"] = picture(shot, line, engine, model)
                results.append(row)
                print(
                    "PASS",
                    dest.name,
                    engine,
                    model,
                    index,
                    row.get("picture", {}).get(
                        "first_blue_line_range", row.get("rejected")
                    ),
                    flush=True,
                )
    sizes = {} if baseline else {"routine_bytes": sym["split_end"] - sym["split_init"]}
    return results, sizes


def refresh_control(args: argparse.Namespace) -> list[dict[str, Any]]:
    """Prove debug-only screenshots are stale and normal running refreshes them."""
    dest = args.output / "capture-refresh"
    prg, sym = refresh_program(args, dest)
    rows = []
    for model in ("pal", "ntsc"):

        def shot(name: str, model: str = model) -> dict[str, Any]:
            return {
                "action": "save_screenshot",
                "path": str(dest / f"{model}-{name}.png"),
            }

        script = [
            {"action": "run_frames", "frames": 20},
            shot("before"),
            {"action": "poke_byte", "addr": sym["at_split"] + 1, "value": 0},
            {"action": "run_until_pc", "addr": sym["picture_ready"]},
        ]
        for _ in range(3):
            script += [
                {"action": "run_until_pc", "addr": sym["wait_top"]},
                {"action": "run_until_pc", "addr": sym["picture_ready"]},
            ]
        script += [
            shot("stale"),
            {"action": "run_frames", "frames": 2},
            shot("fresh"),
            {"action": "poke_byte", "addr": sym["at_split"] + 1, "value": 6},
            {"action": "run_frames", "frames": 2},
            shot("restored"),
        ]
        RUN.emu(args, dest, prg, model, script)
        paths = {
            name: dest / f"{model}-{name}.png"
            for name in ("before", "stale", "fresh", "restored")
        }
        picture(paths["before"], 130, "emu", model)
        require(
            paths["before"].read_bytes() == paths["stale"].read_bytes(),
            "debug-only capture did not reproduce stale frame",
        )
        require(
            not RUN.PNG.pixels(paths["fresh"])[2],
            "normal running did not refresh the changed picture",
        )
        picture(paths["restored"], 130, "emu", model)
        rows.append(
            {
                "model": model,
                "stale_capture_reproduced": True,
                "fresh_capture_is_black": True,
                "restored_capture_is_blue": True,
                "sha256": {name: sha(path) for name, path in paths.items()},
            }
        )
    return rows


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    for name, default in (
        ("assembler", "asm198x"),
        ("acme", "acme"),
        ("emulator", "emu198x-c64"),
        ("vice", "x64sc"),
    ):
        parser.add_argument(f"--{name}", default=default)
    parser.add_argument("--output", type=Path, default=ROOT / "build/verification")
    args = parser.parse_args()
    args.output = args.output.resolve()
    for name in ("assembler", "acme", "emulator", "vice"):
        value = shutil.which(getattr(args, name))
        require(value is not None, f"missing {name}")
        setattr(args, name, value)
    baseline, _ = execute(args, args.output / "baseline", 130, baseline=True)
    rows = []
    differences = []
    for line in LINES:
        observed, sizes = execute(args, args.output / f"line-{line}", line)
        rows += observed
        differences += vice_differences(observed, line)
    negative, _ = execute(args, args.output / "negative", 130, broken=True)
    refresh = refresh_control(args)
    require(not differences, f"Emu198x differs from VICE: {differences}")
    evidence = RUN.evidence_bytes()
    record = {
        "sources": {
            name: sha(ROOT / name)
            for name in (
                "demo.asm",
                "split.inc",
                "verification/verify.py",
                "verification/baseline.inc",
            )
        },
        "shared_sources": {
            str(path.relative_to(REPO)): sha(path) for path in (HELPER, RUN.HELPER)
        },
        # By release identity; ACME and VICE are independent oracles.
        "tools": {
            name: evidence.tool_identity(getattr(args, name))
            for name in ("assembler", "acme", "emulator", "vice")
        },
        "assembler_sha256": sha(Path(args.assembler)),
        # Each program the machine loads, so the checker can rebuild it.
        "programs": {
            f"{name}/demo.prg": sha(args.output / name / "demo.prg")
            for name in PROGRAMS
        },
        "baseline": baseline,
        "cases": rows,
        "negative_control": negative,
        "sizes": sizes,
        "capture_refresh": refresh,
        "vice_differences": differences,
        "earlier_record": EARLIER,
        "status": "passed",
    }
    (args.output / "results.json").write_text(json.dumps(record, indent=2) + "\n")
    print(
        "PASS: 12 baseline captures, 48 maintained captures, 12 rejected colour mutations",
        flush=True,
    )


if __name__ == "__main__":
    main()
