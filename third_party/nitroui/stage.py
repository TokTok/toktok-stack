#!/usr/bin/env python3
"""Shared node_modules and workspace-link staging helpers for NitroUI Bazel actions."""
from __future__ import annotations

import json
import os
import shutil
from pathlib import Path


def stage_client_node_modules(
    client_dir: Path,
    nm_root: Path,
    client_rel: str,
    copy_writable: set[str] | None = None,
) -> None:
    """Stages node_modules and resolves workspace:/link:/file: links from package.json."""
    copy_set = copy_writable or set()
    nm_src = nm_root / client_rel / "node_modules"
    nm_dst = client_dir / "node_modules"
    nm_dst.mkdir(parents=True, exist_ok=True)
    for entry in sorted(nm_src.iterdir()):
        target = nm_dst / entry.name
        if entry.name in copy_set:
            shutil.copytree(entry, target, symlinks=False)
            for walk_root, _dirs, files in os.walk(target):
                os.chmod(walk_root, 0o755)
                for f in files:
                    p = os.path.join(walk_root, f)
                    os.chmod(p, os.stat(p).st_mode | 0o200)
        else:
            target.symlink_to(entry.resolve())

    pkg = json.loads((client_dir / "package.json").read_text(encoding="utf-8"))
    workspaces: dict[str, Path] = {}
    for pattern in pkg.get("workspaces", []):
        for ws_dir in sorted(client_dir.glob(pattern)):
            ws_pkg = ws_dir / "package.json"
            if not ws_pkg.is_file():
                continue
            ws_name = json.loads(
                ws_pkg.read_text(encoding="utf-8")).get("name")
            if ws_name:
                workspaces[ws_name] = ws_dir
            rel_ws = ws_dir.relative_to(client_dir)
            ws_nm = nm_root / client_rel / rel_ws / "node_modules"
            if ws_nm.is_dir():
                (ws_dir / "node_modules").symlink_to(ws_nm.resolve())

    for section in ("dependencies", "devDependencies"):
        for dep_name, spec in sorted(pkg.get(section, {}).items()):
            if not isinstance(spec, str):
                continue
            if spec.startswith("workspace:") and dep_name in workspaces:
                target = workspaces[dep_name].resolve()
            elif spec.startswith(("link:", "file:")):
                rel = spec.split(":", 1)[1]
                target = (client_dir / rel).resolve()
            else:
                continue
            link = nm_dst / dep_name
            link.parent.mkdir(parents=True, exist_ok=True)
            if link.exists() or link.is_symlink():
                link.unlink()
            link.symlink_to(target)
