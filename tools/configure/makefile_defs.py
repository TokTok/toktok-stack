#!/usr/bin/env python3
"""Extracts autotools `DEFS = ...` flags from a generated Makefile into a C header."""
from __future__ import annotations

import argparse
import re
import shlex
from pathlib import Path


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--makefile", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--exclude-regex", action="append", default=[])
    args = parser.parse_args()

    excludes = [re.compile(p) for p in args.exclude_regex]
    defs_line = None
    for line in args.makefile.read_text(encoding="utf-8",
                                        errors="replace").splitlines():
        if line.startswith("DEFS = "):
            defs_line = line[len("DEFS = "):]
            break

    if defs_line is None:
        raise SystemExit(f"No `DEFS = ` line found in {args.makefile}")

    out_lines: list[str] = []
    for token in shlex.split(defs_line):
        if not token.startswith("-D"):
            continue
        body = token[2:]
        if "=" in body:
            name, value = body.split("=", 1)
        else:
            name, value = body, "1"
        if any(rx.search(name) for rx in excludes):
            continue
        out_lines.append(f"#define {name} {value}")

    args.out.parent.mkdir(parents=True, exist_ok=True)
    args.out.write_text("\n".join(out_lines) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
