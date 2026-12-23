#!/usr/bin/env python3
"""Builds a python-for-android (p4a) third-party runtime (CPython + SDL2 + recipes) for Bazel."""
from __future__ import annotations

import argparse
import json
import os
import shutil
import subprocess
from pathlib import Path


def load_env_json(env_json: Path) -> dict[str, str]:
    env = os.environ.copy()
    data = json.loads(env_json.read_text(encoding="utf-8"))
    path_prefix = data.pop("PATH_PREFIX", "")
    env.update(data)
    if path_prefix:
        env["PATH"] = f"{path_prefix}:{env.get('PATH', '')}"
    return env


def find_pyconfig_h(python3_build_dir: Path) -> Path:
    for p in sorted(python3_build_dir.rglob("pyconfig.h")):
        if "SIZEOF_VOID_P" in p.read_text(encoding="utf-8", errors="ignore"):
            return p
    raise SystemExit(
        f"Could not find configured pyconfig.h under {python3_build_dir}")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--tools-env", type=Path, required=True)
    parser.add_argument("--p4a-src", type=Path, required=True)
    parser.add_argument("--dist-name", required=True)
    parser.add_argument("--bootstrap", default="sdl2")
    parser.add_argument("--requirements", required=True)
    parser.add_argument("--arch", default="arm64-v8a")
    parser.add_argument("--android-api", default="36")
    parser.add_argument("--ndk-api", default="29")
    args = parser.parse_args()

    work = Path.cwd()
    env = load_env_json(args.tools_env)
    for d in ("home", "xdg_data", "xdg_cache", "py_overlay"):
        (work / d).mkdir(parents=True, exist_ok=True)
    env["HOME"] = str(work / "home")
    env["XDG_DATA_HOME"] = str(work / "xdg_data")
    env["XDG_CACHE_HOME"] = str(work / "xdg_cache")

    # p4a v2026.05.09 imports wheel.cli.tags, which wheel >= 0.46 removed.
    python_bin = env["PYTHON"]
    subprocess.check_call(
        [
            python_bin,
            "-m",
            "pip",
            "install",
            "--quiet",
            "--no-deps",
            "--target",
            str(work / "py_overlay"),
            "wheel==0.45.1",
        ],
        env=env,
    )
    env["PYTHONPATH"] = (
        f"{work / 'py_overlay'}:{args.p4a_src}:{env.get('PYTHONPATH', '')}")

    storage = work / "storage"
    subprocess.check_call(
        [
            python_bin,
            "-m",
            "pythonforandroid.toolchain",
            "create",
            "--debug",
            f"--dist_name={args.dist_name}",
            f"--bootstrap={args.bootstrap}",
            f"--requirements={args.requirements}",
            f"--arch={args.arch}",
            f"--android_api={args.android_api}",
            f"--ndk_api={args.ndk_api}",
            f"--sdk_dir={env['ANDROID_HOME']}",
            f"--ndk_dir={env['ANDROID_NDK_HOME']}",
            f"--storage-dir={storage}",
        ],
        env=env,
    )

    dist = storage / "dists" / args.dist_name
    out = work / "out"
    for sub in ("native_libs", "python_bundle", "python_include", "java",
                "res"):
        (out / sub).mkdir(parents=True, exist_ok=True)

    for libdir in (dist / "libs" / args.arch,
                   dist / "src/main/jniLibs" / args.arch):
        if libdir.is_dir():
            for so in sorted(libdir.glob("*.so")):
                shutil.copyfile(so, out / "native_libs" / so.name)

    found_bundle = False
    for bundledir in (
            dist / f"_python_bundle__{args.arch}/_python_bundle",
            dist / f"_python_bundle__{args.arch}",
            dist / "_python_bundle",
    ):
        if bundledir.is_dir():
            shutil.copytree(bundledir,
                            out / "python_bundle",
                            dirs_exist_ok=True,
                            symlinks=False)
            found_bundle = True
            break
    if not found_bundle:
        raise SystemExit(f"Could not find _python_bundle under {dist}")

    py3_dir = storage / "build/other_builds/python3"
    py_headers = sorted(py3_dir.rglob("Include/Python.h"))
    if not py_headers:
        raise SystemExit(f"Could not find Include/Python.h under {py3_dir}")
    py_inc = py_headers[0].parent
    py_cfg = find_pyconfig_h(py3_dir)
    shutil.copytree(py_inc,
                    out / "python_include",
                    dirs_exist_ok=True,
                    symlinks=False)
    shutil.copyfile(py_cfg, out / "python_include/pyconfig.h")

    if (dist / "src/main/java").is_dir():
        shutil.copytree(dist / "src/main/java",
                        out / "java",
                        dirs_exist_ok=True,
                        symlinks=False)
    javaclasses = storage / "build/javaclasses" / args.dist_name
    if javaclasses.is_dir():
        shutil.copytree(javaclasses,
                        out / "java",
                        dirs_exist_ok=True,
                        symlinks=False)
    # Remove p4a's placeholder org.test.<dist_name> package (apps generate their
    # own services/package) and the nested <dist_name>/ copy of javaclasses that
    # p4a's bootstrap drops under src/main/java/.
    shutil.rmtree(out / "java/org/test" / args.dist_name, ignore_errors=True)
    shutil.rmtree(out / "java" / args.dist_name, ignore_errors=True)
    if (dist / "src/main/res").is_dir():
        shutil.copytree(dist / "src/main/res",
                        out / "res",
                        dirs_exist_ok=True,
                        symlinks=False)

    for transient in (
            storage,
            args.p4a_src,
            work / "py_overlay",
            work / "home",
            work / "xdg_data",
            work / "xdg_cache",
    ):
        shutil.rmtree(transient, ignore_errors=True)


if __name__ == "__main__":
    main()
