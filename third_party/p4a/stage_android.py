#!/usr/bin/env python3
"""Stages python-for-android (p4a) SDL2 Android APK tarballs: private.tar and libpybundle.so."""
from __future__ import annotations

import argparse
import gzip
import tarfile
from pathlib import Path


def add_dir_entries(tf: tarfile.TarFile, rel: Path,
                    seen_dirs: set[str]) -> None:
    for parent in reversed(rel.parents):
        if parent == Path("."):
            continue
        key = parent.as_posix() + "/"
        if key not in seen_dirs:
            seen_dirs.add(key)
            info = tarfile.TarInfo(name=key)
            info.type = tarfile.DIRTYPE
            info.mode = 0o755
            tf.addfile(info)


def normalize_tarinfo(info: tarfile.TarInfo) -> tarfile.TarInfo:
    info.uid = 0
    info.gid = 0
    info.uname = ""
    info.gname = ""
    info.mtime = 0
    return info


def build_private_tar(out: Path, entries: list[tuple[str, Path]]) -> None:
    seen_dirs: set[str] = set()
    with out.open("wb") as raw, gzip.GzipFile(filename="",
                                              mode="wb",
                                              fileobj=raw,
                                              mtime=0) as gz:
        with tarfile.open(fileobj=gz, mode="w", dereference=True) as tf:
            for arcname, src in sorted(entries):
                rel = Path(arcname)
                add_dir_entries(tf, rel, seen_dirs)
                tf.add(src,
                       arcname=arcname,
                       recursive=False,
                       filter=normalize_tarinfo)


def build_pybundle(out: Path, bundle_root: Path) -> None:
    seen_dirs: set[str] = set()
    with out.open("wb") as raw, gzip.GzipFile(filename="",
                                              mode="wb",
                                              fileobj=raw,
                                              mtime=0) as gz:
        with tarfile.open(fileobj=gz, mode="w", dereference=True) as tf:
            for path in sorted(bundle_root.rglob("*")):
                if not path.is_file():
                    continue
                rel = Path("_python_bundle") / path.relative_to(bundle_root)
                add_dir_entries(tf, rel, seen_dirs)
                tf.add(
                    path,
                    arcname=rel.as_posix(),
                    recursive=False,
                    filter=normalize_tarinfo,
                )


def main() -> None:
    parser = argparse.ArgumentParser()
    sub = parser.add_subparsers(dest="cmd", required=True)

    p_tar = sub.add_parser("private-tar")
    p_tar.add_argument("--out", type=Path, required=True)
    p_tar.add_argument("--entry", action="append", default=[])

    p_bundle = sub.add_parser("pybundle")
    p_bundle.add_argument("--bundle-root", type=Path, required=True)
    p_bundle.add_argument("--out", type=Path, required=True)

    args = parser.parse_args()
    if args.cmd == "private-tar":
        entries = []
        for spec in args.entry:
            arcname, src = spec.split("=", 1)
            entries.append((arcname, Path(src)))
        build_private_tar(args.out, entries)
    elif args.cmd == "pybundle":
        build_pybundle(args.out, args.bundle_root)


if __name__ == "__main__":
    main()
