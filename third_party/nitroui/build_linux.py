#!/usr/bin/env python3
"""Builds a NitroUI Linux desktop bundle offline inside Bazel's sandbox."""
from __future__ import annotations

import argparse
import json
import os
import shutil
import subprocess
import tempfile
from pathlib import Path

from stage import stage_client_node_modules


def load_env_json(env_json: Path) -> dict[str, str]:
    env = os.environ.copy()
    data = json.loads(env_json.read_text(encoding="utf-8"))
    path_prefix = data.pop("PATH_PREFIX", "")
    env.update(data)
    if path_prefix:
        env["PATH"] = f"{path_prefix}:{env.get('PATH', '')}"
    return env


def stage_host_node_modules(host_dir: Path, host_root: Path) -> None:
    """Stages host node_modules, pointing workspace packages at host_dir/packages."""
    ws_packages: dict[str, Path] = {}
    for pkg_dir in sorted((host_dir / "packages").iterdir()):
        pkg_json = pkg_dir / "package.json"
        if pkg_json.is_file():
            name = json.loads(pkg_json.read_text(encoding="utf-8")).get("name")
            if name:
                ws_packages[name] = pkg_dir

    nm_src = host_root / "node_modules"
    nm_dst = host_dir / "node_modules"
    nm_dst.mkdir(parents=True, exist_ok=True)
    for entry in sorted(nm_src.iterdir()):
        if entry.name.startswith("@") and entry.is_dir():
            scope_dst = nm_dst / entry.name
            scope_dst.mkdir(parents=True, exist_ok=True)
            for child in sorted(entry.iterdir()):
                pkg_name = f"{entry.name}/{child.name}"
                target = ws_packages.get(pkg_name) or child.resolve()
                (scope_dst / child.name).symlink_to(target)
        else:
            target = ws_packages.get(entry.name) or entry.resolve()
            (nm_dst / entry.name).symlink_to(target)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--bun", type=Path, required=True)
    parser.add_argument("--tools-env", type=Path, required=True)
    parser.add_argument("--host-root", type=Path, required=True)
    parser.add_argument("--nm-root", type=Path, required=True)
    parser.add_argument("--root-pkg", required=True)
    parser.add_argument("--client-pkg", required=True)
    parser.add_argument("--client-rel", required=True)
    parser.add_argument(
        "--node-addon",
        action="append",
        metavar="REPO_REL=SRC_PATH",
        default=[],
    )
    parser.add_argument("--out-bundle", type=Path, required=True)
    args = parser.parse_args()

    root = Path.cwd()
    bun = (root / args.bun).resolve()
    nm_root = (root / args.nm_root).resolve()
    host_root = (root / args.host_root).resolve()
    env = load_env_json((root / args.tools_env).resolve())

    with tempfile.TemporaryDirectory() as tmp:
        work = Path(tmp)
        env["HOME"] = str(work / "home")
        (work / "home").mkdir()
        env["PATH"] = f"{bun.parent}:{env.get('PATH', '')}"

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

        # Stage Bazel-built Node-API addons into the repo (e.g. build/Release/toxcore.node).
        for spec in args.node_addon:
            rel_dst, src_str = spec.split("=", 1)
            dst = repo / rel_dst
            dst.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile((root / src_str).resolve(), dst)

        # Stage client sources and node_modules.
        src_client = root / args.client_pkg
        for item in (
                "src",
                "Modules",
                "patches",
                "linux",
                "package.json",
                "bun.lock",
                "app.json",
                "tsconfig.json",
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

        # Generate the bindings for the modules. Outside Bazel, `bun install` does this.
        subprocess.check_call(
            [str(bun), "./node_modules/nitro-ui-cli/src/bin.js", "prepare"],
            cwd=client_dir,
            env=env,
        )

        # Stage nitro-ui-linux host package with writable workspace root.
        host_dir = work / "nitro-ui-desktop"
        shutil.copytree(host_root / "packages",
                        host_dir / "packages",
                        symlinks=False)
        shutil.copyfile(host_root / "package.json", host_dir / "package.json")
        stage_host_node_modules(host_dir, host_root)

        cli = host_dir / "packages/nitro-ui-linux/src/cli.ts"
        subprocess.check_call(
            [
                str(bun),
                str(cli),
                "build",
                "--release",
                "--root",
                str(client_dir),
                "--verbose",
            ],
            cwd=client_dir,
            env=env,
        )

        release_dir = client_dir / "linux/build/Release"
        if not release_dir.is_dir():
            raise SystemExit(
                f"Expected NitroUI Linux release bundle at {release_dir}")

        out_bundle = root / args.out_bundle
        if out_bundle.exists():
            shutil.rmtree(out_bundle)
        shutil.copytree(release_dir, out_bundle, symlinks=True)


if __name__ == "__main__":
    main()
