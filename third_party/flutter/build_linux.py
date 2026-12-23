#!/usr/bin/env python3
"""Builds a Flutter Linux desktop bundle offline inside Bazel's sandbox."""
from __future__ import annotations

import argparse
import shutil
import subprocess
import tempfile
from pathlib import Path

import project


def main() -> None:
    parser = argparse.ArgumentParser(fromfile_prefix_chars="@")
    project.add_arguments(parser)
    parser.add_argument("--out-bundle", type=Path, required=True)
    parser.add_argument("--native-libs-dest", default="linux/vendored")
    parser.add_argument("--lib", action="append", type=Path, default=[])
    parser.add_argument(
        "--extra-file",
        action="append",
        metavar="DST_REL=SRC_PATH",
        default=[],
    )
    args = parser.parse_args()

    with tempfile.TemporaryDirectory() as tmp:
        work = Path(tmp)
        proj, env = project.stage(args, work)
        env.update({"NIX_ENFORCE_PURITY": "1", "NIX_BUILD_TOP": str(work)})

        libs = proj / args.native_libs_dest
        for lib in args.lib:
            project.stage_file(lib, libs / lib.name.removesuffix(".stripped"))
        for spec in args.extra_file:
            dst_rel, src = spec.split("=", 1)
            project.stage_file(Path(src), proj / dst_rel)

        subprocess.check_call(["flutter", "pub", "get", "--offline"],
                              cwd=proj,
                              env=env)

        try:
            subprocess.check_call(
                ["flutter", "build", "linux", "--release"],
                cwd=proj,
                env=env,
            )
        except subprocess.CalledProcessError:
            ninja_dir = proj / "build/linux/x64/release"
            if (ninja_dir / "build.ninja").is_file():
                subprocess.run(
                    ["ninja", "-C", str(ninja_dir), "-v"],
                    cwd=proj,
                    env=env,
                    check=False,
                )
            raise

        bundle = proj / "build/linux/x64/release/bundle"
        if not bundle.is_dir():
            raise SystemExit(f"Expected Flutter Linux bundle at {bundle}")

        if args.out_bundle.exists():
            shutil.rmtree(args.out_bundle)
        shutil.copytree(bundle, args.out_bundle, symlinks=True)


if __name__ == "__main__":
    main()
