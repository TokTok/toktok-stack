#!/usr/bin/env python3
"""Generates the Dart code of a Flutter project offline inside Bazel's sandbox."""
from __future__ import annotations

import argparse
import subprocess
import sys
import tempfile
from pathlib import Path

import project


def dart_files(proj: Path) -> set[Path]:
    return {
        p
        for lib in (proj / "lib", *proj.glob("packages/*/lib"))
        for p in lib.rglob("*.dart")
    }


def main() -> None:
    parser = argparse.ArgumentParser(fromfile_prefix_chars="@")
    project.add_arguments(parser)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--script", type=Path, required=True)
    parser.add_argument("--headers-dest", default="include")
    parser.add_argument("--hdr", action="append", type=Path, default=[])
    args = parser.parse_args()

    with tempfile.TemporaryDirectory() as tmp:
        proj, env = project.stage(args, Path(tmp))
        for hdr in args.hdr:
            project.stage_file(hdr, proj / args.headers_dest / hdr.name)
        sources = dart_files(proj)
        subprocess.check_call(["flutter", "pub", "get", "--offline"],
                              cwd=proj,
                              env=env)
        subprocess.check_call(
            [sys.executable, str(args.script.resolve())], cwd=proj, env=env)
        for generated in dart_files(proj) - sources:
            project.stage_file(generated,
                               args.out / generated.relative_to(proj))


if __name__ == "__main__":
    main()
