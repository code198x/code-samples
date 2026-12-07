"""Execute the original sprite caller and qualify its VRAM, status and frames."""

from __future__ import annotations

import argparse
import importlib.util
import json
from pathlib import Path
from types import ModuleType
from typing import Any

ROOT = Path(__file__).resolve().parents[1]
S = ROOT / "cross-platform/patterns/rendering/tms-sprites"

# Expected status-register reads, by case index. F (frame) is set at every
# read because commands poll through whole frames. C (coincidence, bit 5)
# latches from entries 0/1 overlapping on lines 51-55 and re-fires after each
# clear. The fifth-sprite report (bit 6 + number) can only record while F and
# 5S are clear, so it first appears on the read after case 16 cleared them,
# reporting entry 11 (0x0B) - TI data manual sections 2.3.2 and 2.3.3.
STATUS_EXPECTATIONS = {5: 0xA0, 16: 0xA0, 17: 0xEB}


def load(name: str, path: Path) -> ModuleType:
    spec = importlib.util.spec_from_file_location(name, path)
    if spec is None or spec.loader is None:
        raise ValueError(path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


T = load("sprites_transport", ROOT / "scripts/verify-game-loops.py")
PNG = load("sprites_png", ROOT / "scripts/verify-tilemaps.py")
B = load("sprites_builder", S / "build.py")
M = load("sprites_oracle", S / "model.py")
require = T.require

# Full-frame captures after these case indices.
CAPTURES = [3, 7, 15, 19, 21]


def paths() -> list[Path]:
    return [S / n for n in ["systems.json", "build.py", "model.py", "sprites.inc", "toolchain.json"]] + [
        ROOT / "coleco-colecovision/patterns/assembly/rendering/hardware-sprites/demo.asm",
    ] + [
        ROOT / "scripts" / n
        for n in [
            "verify-tms-sprites.py",
            "verify-game-loops.py",
            "verify-tilemaps.py",
        ]
    ]


def read(machine: Any, address: int, size: int) -> bytes:
    return bytes(
        v
        for offset in range(0, size, 128)
        for v in machine.call(
            "memory_read", addr=address + offset, len=min(128, size - offset)
        )["bytes"]
    )


def write(machine: Any, address: int, data: bytes) -> None:
    for i, value in enumerate(data):
        machine.call("poke_byte", addr=address + i, value=value)


def command(machine: Any, c: dict[str, Any], value: int) -> None:
    machine.call("poke_byte", addr=c["command"], value=value)
    for _ in range(12):
        machine.call("run_frames", frames=1)
        if read(machine, c["command"], 1) == b"\0":
            return
    raise AssertionError(f"{c['machine_id']}: command {value} did not finish")


def snapshot(machine: Any, c: dict[str, Any]) -> bytes:
    data = bytearray()
    for address in range(0, 16384, 256):
        write(machine, c["dump_address"], address.to_bytes(2, "little"))
        command(machine, c, 8)
        data.extend(read(machine, c["buffer"], 256))
    require(len(data) == 16384, "Incomplete VRAM snapshot")
    return bytes(data)


def execute(
    c: dict[str, Any], native: Path, assembler: str, variant: str
) -> dict[str, Any]:
    _, image = B.build(c["machine_id"], assembler, variant)
    symbols = T.symbols(image.parent / "selected.sym")
    source = c["ram"] + 640
    out = image.parent / "verification"
    out.mkdir(exist_ok=True)
    machine = T.Machine(
        [str(native / c["binary"]), "--mcp", "--" + c["kind"], str(image)]
    )
    try:
        machine.call("run_frames", frames=120)
        require(
            read(machine, c["command"], 2) == bytes([0, 239]),
            f"{c['machine_id']}: caller not ready",
        )
        write(machine, source, M.SOURCE8 + M.SOURCE32)
        guards = [
            (c["context"] - 8, bytes([165]) * 8),
            (c["context"] + 24, bytes([90]) * 8),
        ]
        for addr, data in guards:
            write(machine, addr, data)
        memory = M.initial()
        r1 = 0xC0
        initial = snapshot(machine, c)
        if variant == "positive":
            require(initial == bytes(memory), "Initial sprite setup differs")
        records = []
        mismatches = 0
        pixel_faults = 0
        for index, call in enumerate(M.cases()):
            # pattern16 reads 32 bytes; its source starts past the 8-byte block.
            args = M.args_bytes(
                call, source + (8 if call["kind"] == "pattern16" else 0)
            )
            write(machine, c["context"], args)
            write(machine, c["context"] + 14, bytes([call["selector"]]))
            # A status read reports what rendering latched since the last
            # read, so let frames pass first; the commands themselves change
            # no visible state and the emulator advances only on request.
            if call["kind"] == "status":
                machine.call("run_frames", frames=2)
            command(
                machine,
                c,
                {
                    "blank": 1,
                    "pattern": 2,
                    "pattern16": 3,
                    "place": 4,
                    "hide": 5,
                    "size": 6,
                    "status": 7,
                }[call["kind"]],
            )
            context = read(machine, c["context"], 24)
            accepted, writes = M.apply(memory, call)
            r1 = M.r1_image(call, r1)
            require(context[:7] == args, f"{index}: changed public input")
            require(context[7] == int(accepted), f"{index}: acceptance differs")
            require(
                int.from_bytes(context[8:10], "little") == writes,
                f"{index}: write count differs",
            )
            require(
                context[10:12] == bytes([c["data_port"], c["control_port"]]),
                f"{index}: changed port contract",
            )
            require(context[13] == r1, f"{index}: R1 register image differs")
            observed_guards = [read(machine, addr, len(data)) for addr, data in guards]
            require(
                observed_guards == [data for _, data in guards],
                f"{index}: CPU guard changed",
            )
            source_ram = read(machine, source, 40)
            require(
                source_ram == M.SOURCE8 + M.SOURCE32, f"{index}: source RAM changed"
            )
            # Status expectations describe the correct kernel; a deliberately
            # faulty kernel may latch different flags (e.g. wrong-quadrant
            # moves the pattern block, which can erase the sprites' overlap).
            if variant == "positive" and index in STATUS_EXPECTATIONS:
                require(
                    context[12] == STATUS_EXPECTATIONS[index],
                    f"{index}: status register {context[12]:#04x} differs",
                )
            observed = snapshot(machine, c)
            mismatch = observed != bytes(memory)
            if variant == "positive" and mismatch:
                bad = next(
                    i for i, (a, b) in enumerate(zip(observed, memory)) if a != b
                )
                raise AssertionError(
                    f"{c['machine_id']} {index}: VRAM ${bad:04x} differs"
                )
            mismatches += int(mismatch)
            if index in CAPTURES:
                machine.call("run_frames", frames=2)
                png = out / f"{variant}-{index}.png"
                machine.call("save_screenshot", path=str(png))
                pixels_differ = PNG.raster(png) != M.pixels(c, memory, r1)
                pixel_faults += int(pixels_differ)
                records.append({"index": index, "capture": png.name})
        require(
            variant == "positive" or (mismatches > 0 and pixel_faults > 0),
            f"Completed faulty code escaped memory/pixel oracle",
        )
        return {
            "fixture_sha256": T.sha(image),
            "emulator_sha256": T.sha(native / c["binary"]),
            "assembler_sha256": T.sha(Path(assembler)),
            "source_address": source,
            "kernel_bytes": symbols["kernel_end"] - symbols["kernel_start"],
            "captures": records,
            "memory_faults": mismatches,
            "pixel_faults": pixel_faults,
        }
    finally:
        machine.close()


def verify(c: dict[str, Any], native: Path, assembler: str) -> None:
    tools = {t["tool"]: t for t in json.loads((S / "toolchain.json").read_text())}
    for tool, path in [
        (c["binary"], native / c["binary"]),
        ("asm198x", Path(assembler)),
    ]:
        require(
            T.sha(path) == tools[tool]["binary_sha256"], "Unqualified tool: " + tool
        )
    bindings = {str(p.relative_to(ROOT)): T.sha(p) for p in paths()}
    results = {v: execute(c, native, assembler, v) for v in M.VARIANTS}
    out = (
        ROOT
        / c["folder"]
        / "patterns/assembly/rendering/hardware-sprites/build/verification"
    )
    require(
        all(T.sha(ROOT / name) == digest for name, digest in bindings.items()),
        "Source changed during execution",
    )
    result = {
        "machine_id": c["machine_id"],
        "variants": results,
        "sources": bindings,
        "artifacts": {
            p.name: T.sha(p) for p in out.iterdir() if p.suffix in [".png"]
        },
    }
    (out / "results.json").write_text(json.dumps(result, indent=2) + "\n")
    print(
        c["machine_id"],
        "PASS",
        len(M.cases()),
        "calls, full 16 KiB snapshots; two completed faults caught",
        flush=True,
    )


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--native", type=Path, required=True)
    parser.add_argument("--assembler", required=True)
    parser.add_argument("--system")
    args = parser.parse_args()
    selected = [
        c
        for c in json.loads((S / "systems.json").read_text())
        if args.system is None or c["machine_id"] == args.system
    ]
    require(bool(selected), "No matching system; nothing executed")
    for cfg in selected:
        verify(cfg, args.native.resolve(), str(Path(args.assembler).resolve()))
