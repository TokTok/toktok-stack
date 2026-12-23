#!/usr/bin/env python3
"""Hermetic pkg-config shim backed strictly by declared Bazel CcInfo deps."""
from __future__ import annotations

import json
import os
import sys


def _lib_flags(lib_paths: list[str]) -> tuple[list[str], list[str]]:
    dirs: list[str] = []
    libs: list[str] = []
    for p in lib_paths:
        d = os.path.dirname(p)
        if d and d not in dirs:
            dirs.append(d)
        name = os.path.basename(p)
        if name.startswith("lib"):
            for ext in (".a", ".so", ".dylib"):
                if name.endswith(ext) and "." not in name[3:-len(ext)]:
                    libs.append("-l" + name[3:-len(ext)])
                    break
            else:
                libs.append("-l:" + name)
        else:
            libs.append("-l:" + name)
    return [f"-L{d}" for d in dirs], libs


def main() -> None:
    if len(sys.argv) < 2:
        sys.exit(1)

    spec_path = sys.argv[1]
    args = sys.argv[2:]

    if "--version" in args:
        print("0.29.2")
        sys.exit(0)

    with open(spec_path, encoding="utf-8") as f:
        spec = json.load(f)

    want_cflags_I = False
    want_cflags_other = False
    want_libs_L = False
    want_libs_l = False
    want_libs_other = False
    want_modversion = False
    pkgs: list[str] = []
    i = 0
    while i < len(args):
        a = args[i]
        i += 1
        if a in (
                "--exists",
                "--short-errors",
                "--print-errors",
                "--errors-to-stdout",
                "--silence-errors",
                "--static",
                "--uninstalled",
        ):
            continue
        if a.startswith(
            ("--atleast-version=", "--exact-version=", "--max-version=")):
            continue
        if a in ("--atleast-version", "--exact-version", "--max-version"):
            if i < len(args):
                i += 1
            continue
        if a == "--cflags":
            want_cflags_I = True
            want_cflags_other = True
        elif a == "--cflags-only-I":
            want_cflags_I = True
        elif a == "--cflags-only-other":
            want_cflags_other = True
        elif a == "--libs":
            want_libs_L = True
            want_libs_l = True
            want_libs_other = True
        elif a == "--libs-only-L":
            want_libs_L = True
        elif a == "--libs-only-l":
            want_libs_l = True
        elif a == "--libs-only-other":
            want_libs_other = True
        elif a == "--modversion":
            want_modversion = True
        elif a.startswith("--variable="):
            sys.exit(1)
        elif a.startswith("-"):
            continue
        elif a in (">=", "<=", "=", ">", "<"):
            if i < len(args):
                i += 1
        else:
            # Handle quoted specs like "vpx >= 1.4.0".
            name = a.split()[0]
            if name:
                pkgs.append(name)

    if not pkgs or any(p not in spec for p in pkgs):
        sys.exit(1)

    if want_modversion:
        for _ in pkgs:
            print("99.0.0")
        sys.exit(0)

    want_cflags = want_cflags_I or want_cflags_other
    want_libs = want_libs_L or want_libs_l or want_libs_other
    tokens: list[str] = []
    if want_cflags:
        for p in pkgs:
            info = spec[p]
            if want_cflags_I:
                for inc in info["includes"]:
                    tokens.append("-I" + inc)
                for inc in info["quote_includes"]:
                    tokens.extend(["-iquote", inc])
                for inc in info["system_includes"]:
                    tokens.extend(["-isystem", inc])
            if want_cflags_other:
                for d in info["defines"]:
                    tokens.append("-D" + d)

    if want_libs:
        for p in pkgs:
            info = spec[p]
            lib_L, lib_l = _lib_flags(info["libs"])
            extra_L: list[str] = []
            extra_l: list[str] = []
            extra_other: list[str] = []
            for flag in info["link_flags"]:
                if flag.startswith("-L"):
                    extra_L.append(flag)
                elif flag.startswith("-l"):
                    extra_l.append(flag)
                else:
                    extra_other.append(flag)
            if want_libs_L:
                tokens.extend(lib_L)
                tokens.extend(extra_L)
            if want_libs_l:
                tokens.extend(lib_l)
                tokens.extend(extra_l)
            if want_libs_other:
                tokens.extend(extra_other)

    if want_cflags or want_libs:
        print(" ".join(tokens))
    sys.exit(0)


if __name__ == "__main__":
    main()
