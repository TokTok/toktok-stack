#!/usr/bin/env python3
"""Builds a NitroUI Android JS bundle (main.js) with its images and the Kotlin code from `nitro-ui prepare`."""
from __future__ import annotations

import argparse
import os
import shutil
import subprocess
import tempfile
from pathlib import Path

from stage import stage_client_node_modules


def write_resources(assets: Path, res: Path, sdk: Path, java: Path,
                    svg_to_vector: Path) -> None:
    """Write the images and fonts of the bundle in the layout of res/, like NitroUIImages in NitroUI's Gradle plugin."""
    for source in [*assets.glob("drawable-*"), *assets.glob("font")]:
        shutil.copytree(source, res / source.name)
    if (assets / "svg").is_dir():
        jars = sorted(sdk.glob("cmdline-tools/*/lib/**/*.jar"))
        subprocess.check_call([
            str(java),
            "-cp",
            ":".join(map(str, jars)),
            str(svg_to_vector),
            str(assets / "svg"),
            str(res / "drawable"),
        ])


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--bun", type=Path, required=True)
    parser.add_argument("--nm-root", type=Path, required=True)
    parser.add_argument("--root-pkg", required=True)
    parser.add_argument("--client-pkg", required=True)
    parser.add_argument("--client-rel", required=True)
    parser.add_argument("--main-js-out", type=Path, required=True)
    parser.add_argument("--kotlin-out", type=Path, required=True)
    parser.add_argument("--res-out", type=Path, required=True)
    parser.add_argument("--sdk", type=Path, required=True)
    parser.add_argument("--tools", type=Path, required=True)
    parser.add_argument("--svg-to-vector", type=Path, required=True)
    args = parser.parse_args()

    root = Path.cwd()
    bun = (root / args.bun).resolve()
    nm_root = (root / args.nm_root).resolve()

    with tempfile.TemporaryDirectory() as tmp:
        work = Path(tmp)
        env = os.environ.copy()
        env["HOME"] = str(work / "home")
        (work / "home").mkdir()

        repo = work / "repo"
        client_dir = repo / args.client_rel
        client_dir.mkdir(parents=True)

        # Stage root TypeScript package and compile with tsc (for monorepo layouts).
        if args.client_rel != ".":
            src_root = root / args.root_pkg
            shutil.copytree(src_root / "src",
                            repo / "src",
                            symlinks=False,
                            dirs_exist_ok=True)
            for name in ("package.json", "tsconfig.json"):
                shutil.copyfile(src_root / name, repo / name)
            (repo / "node_modules").symlink_to(nm_root / "node_modules")
            subprocess.check_call([str(bun), "x", "tsc"], cwd=repo, env=env)

        # Stage client sources and node_modules.
        src_client = root / args.client_pkg
        for item in (
                "src",
                "Modules",
                "patches",
                "package.json",
                "bun.lock",
                "app.json",
                "tsconfig.json",
                "android",
        ):
            p = src_client / item
            if p.is_dir():
                shutil.copytree(p,
                                client_dir / item,
                                symlinks=False,
                                dirs_exist_ok=True)
            elif p.is_file():
                shutil.copyfile(p, client_dir / item)

        stage_client_node_modules(
            client_dir,
            nm_root,
            args.client_rel,
            copy_writable={"nitro-mmkv"},
        )

        cli = "./node_modules/nitro-ui-cli/src/bin.js"
        subprocess.check_call([str(bun), cli, "prepare"],
                              cwd=client_dir,
                              env=env)
        subprocess.check_call(
            [
                str(bun),
                cli,
                "bundle",
                "--release",
                "--platform",
                "android",
                "--output",
                str((root / args.main_js_out).resolve()),
                "--android-assets-dir",
                str(work / "android-assets"),
            ],
            cwd=client_dir,
            env=env,
        )
        write_resources(
            work / "android-assets",
            root / args.res_out,
            (root / args.sdk).resolve(),
            (root / args.tools).resolve() / "java",
            (root / args.svg_to_vector).resolve(),
        )
        for source in [
                client_dir / ".nitro/android/kotlin",
                *client_dir.glob(
                    "Modules/*/nitrogen/generated/android/kotlin"),
        ]:
            shutil.copytree(source, root / args.kotlin_out, dirs_exist_ok=True)


if __name__ == "__main__":
    main()
