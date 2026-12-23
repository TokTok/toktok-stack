#!/usr/bin/env python3
"""Compiler wrapper for Fil-C toolchains configured by tools/workspace/filc.nix."""
from __future__ import annotations

import json
import os
import shutil
import sys
from pathlib import Path

_COMPILE_ONLY_FLAGS = frozenset({"-c", "-S", "-E", "-M", "-MM"})


def main() -> None:
    invoked = shutil.which(sys.argv[0]) or sys.argv[0]
    bin_dir = Path(os.path.abspath(invoked)).parent
    cfg: dict[str, str | None] = json.loads(
        (bin_dir / "filc_cc.json").read_text(encoding="utf-8"))

    filc_root_val = cfg["filc_root"]
    assert filc_root_val is not None
    filc_root = Path(filc_root_val)

    driver_name = "clang++" if Path(
        sys.argv[0]).name.endswith("++") else "clang"
    driver = str(filc_root / "build" / "bin" / driver_name)

    target = cfg.get("target")
    lld_bin = cfg["lld_bin"]
    assert lld_bin is not None

    clang_lib_dir = filc_root / "build" / "lib" / "clang"
    resource_dir = str(sorted(clang_lib_dir.iterdir())[0])

    linking = True
    rewritten: list[str] = []
    for arg in sys.argv[1:]:
        if arg in _COMPILE_ONLY_FLAGS:
            linking = False
        elif arg == "-lstdc++":
            arg = "-lc++"
        elif target is not None and arg.startswith("-march=generic"):
            arg = "-march=armv8-a" + arg.removeprefix("-march=generic")
        rewritten.append(arg)

    extra: list[str] = []
    if target is not None:
        extra.append(f"--target={target}")
    extra.append(f"-resource-dir={resource_dir}")
    extra.append("-Wno-unknown-warning-option")
    if linking:
        extra.append(f"-fuse-ld={lld_bin}")

    os.execv(driver, [driver, *extra, *rewritten])


if __name__ == "__main__":
    main()
