"""Stages a Flutter project with its offline package caches in a work directory."""
from __future__ import annotations

import argparse
import json
import os
import shutil
from pathlib import Path


def load_env_json(env_json: Path) -> dict[str, str]:
    env = os.environ.copy()
    data = json.loads(env_json.read_text(encoding="utf-8"))
    path_prefix = data.pop("PATH_PREFIX", "")
    env.update(data)
    if path_prefix:
        env["PATH"] = f"{path_prefix}:{env.get('PATH', '')}"
    return env


def copy_writable_tree(src: Path, dst: Path) -> None:
    shutil.copytree(src, dst, symlinks=False, dirs_exist_ok=True)
    for root, _, files in os.walk(dst):
        os.chmod(root, 0o755)
        for f in files:
            p = os.path.join(root, f)
            os.chmod(p, os.stat(p).st_mode | 0o200)


def stage_file(src: Path, dst: Path) -> None:
    dst.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(src.resolve(), dst)


def add_arguments(parser: argparse.ArgumentParser) -> None:
    parser.add_argument("--tools-env", type=Path, required=True)
    parser.add_argument("--pub-root", type=Path, required=True)
    parser.add_argument("--xdg-root", type=Path)
    parser.add_argument("--hook-downloads-root", type=Path)
    parser.add_argument("--pkg", required=True)
    parser.add_argument("--src", action="append", type=Path, default=[])
    parser.add_argument("--generated", type=Path)


def stage(args: argparse.Namespace, work: Path) -> tuple[Path, dict[str, str]]:
    """Copies the sources and caches into work, and returns the project with the environment for Flutter."""
    env = load_env_json(args.tools_env.resolve())
    proj = work / "app"
    for d in ("app", "home", "xdg-config", "xdg-cache"):
        (work / d).mkdir()
    copy_writable_tree(args.pub_root.resolve(), work / "pub-cache")
    if args.xdg_root and args.xdg_root.is_dir():
        copy_writable_tree(args.xdg_root.resolve(), work / "xdg-cache")
    env.update({
        "HOME": str(work / "home"),
        "XDG_CONFIG_HOME": str(work / "xdg-config"),
        "XDG_CACHE_HOME": str(work / "xdg-cache"),
        "PUB_CACHE": str(work / "pub-cache"),
    })

    for src in args.src:
        rel = src.relative_to(args.pkg) if src.is_relative_to(
            args.pkg) else src
        stage_file(src, proj / rel)
    if args.generated:
        copy_writable_tree(args.generated.resolve(), proj)
    if args.hook_downloads_root:
        copy_writable_tree(args.hook_downloads_root.resolve(),
                           proj / ".dart_tool/hooks_runner/shared")
    return proj, env
