#!/usr/bin/env python3
"""Builds NitroUI Android native libraries (Hermes + NitroUIRuntime + Node-API addons) via CMake/Ninja."""
from __future__ import annotations

import argparse
import os
import shutil
import subprocess
import tempfile
import zipfile
from pathlib import Path

from stage import stage_client_node_modules


def extract_prefab_cmake(aar: Path, name: str, abi: str, prefab_dir: Path,
                         cmake_dir: Path) -> None:
    out = prefab_dir / name
    with zipfile.ZipFile(aar) as zf:
        for member in zf.namelist():
            if member.startswith("prefab/"):
                zf.extract(member, out)
    so_path = out / f"prefab/modules/{name}/libs/android.{abi}/lib{name}.so"
    inc_path = out / f"prefab/modules/{name}/include"
    cfg_dir = cmake_dir / "lib/cmake" / name
    cfg_dir.mkdir(parents=True, exist_ok=True)
    (cfg_dir / f"{name}Config.cmake").write_text(
        f"if(NOT TARGET {name}::{name})\n"
        f"  add_library({name}::{name} SHARED IMPORTED)\n"
        f"  set_target_properties({name}::{name} PROPERTIES\n"
        f'    IMPORTED_LOCATION "{so_path}"\n'
        f'    INTERFACE_INCLUDE_DIRECTORIES "{inc_path}"\n'
        "  )\n"
        "endif()\n",
        encoding="utf-8",
    )


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--bun", type=Path, required=True)
    parser.add_argument("--cmake", type=Path, required=True)
    parser.add_argument("--ninja", type=Path, required=True)
    parser.add_argument("--cc", required=True)
    parser.add_argument("--cxx", required=True)
    parser.add_argument("--ar", required=True)
    parser.add_argument("--abi", default="arm64-v8a")
    parser.add_argument("--nitro-version", default="0.8.0")
    parser.add_argument("--nm-root", type=Path, required=True)
    parser.add_argument("--root-pkg", required=True)
    parser.add_argument("--client-pkg", required=True)
    parser.add_argument("--client-rel", required=True)
    parser.add_argument("--fbjni-aar", type=Path, required=True)
    parser.add_argument("--mmkv-aar", type=Path, required=True)
    parser.add_argument("--libcxx-shared", type=Path, required=True)
    parser.add_argument("--c-lib", action="append", type=Path, default=[])
    parser.add_argument("--c-include", action="append", default=[])
    parser.add_argument("--ninja-target", action="append", required=True)
    parser.add_argument("--output-so", action="append", required=True)
    parser.add_argument("--out-dir", type=Path, required=True)
    args = parser.parse_args()

    root = Path.cwd()
    bun = (root / args.bun).resolve()
    cmake = (root / args.cmake).resolve()
    ninja = (root / args.ninja).resolve()
    nm_root = (root / args.nm_root).resolve()
    libcxx = (root / args.libcxx_shared).resolve()

    with tempfile.TemporaryDirectory() as tmp:
        work = Path(tmp)
        env = os.environ.copy()
        env["HOME"] = str(work / "home")
        (work / "home").mkdir()
        base_path = env.get("PATH") or "/bin:/usr/bin"
        env["PATH"] = f"{cmake.parent}:{ninja.parent}:{base_path}"

        # Unpack fbjni/mmkv Prefab AARs and synthesize CMake configs.
        prefab_dir = work / "prefab"
        cmake_prefix = work / "cmake_prefix"
        extract_prefab_cmake(root / args.fbjni_aar, "fbjni", args.abi,
                             prefab_dir, cmake_prefix)
        extract_prefab_cmake(root / args.mmkv_aar, "mmkv", args.abi,
                             prefab_dir, cmake_prefix)

        # Stage native addon + client + node_modules.
        repo = work / "repo"
        client_dir = repo / args.client_rel
        client_dir.mkdir(parents=True)
        if args.client_rel != ".":
            src_root = root / args.root_pkg
            if (src_root / "native").is_dir():
                shutil.copytree(
                    src_root / "native",
                    repo / "native",
                    symlinks=False,
                    dirs_exist_ok=True,
                )
            if (src_root / "package.json").is_file():
                shutil.copyfile(src_root / "package.json",
                                repo / "package.json")
        src_client = root / args.client_pkg
        for item in (
                "native",
                "Modules",
                "patches",
                "package.json",
                "bun.lock",
                "app.json",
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

        subprocess.check_call(
            [str(bun), "./node_modules/nitro-ui-cli/src/bin.js", "prepare"],
            cwd=client_dir,
            env=env,
        )

        printed_libcxx = subprocess.check_output(
            [args.cc, "-print-file-name=libc++_shared.so"], text=True).strip()
        libcxx_path = Path(printed_libcxx).resolve()
        if not libcxx_path.is_file() or len(libcxx_path.parents) < 5:
            raise SystemExit(
                f"Failed to locate libc++_shared.so via {args.cc}: got {printed_libcxx!r}"
            )
        ndk_standalone = libcxx_path.parents[4]
        build_dir = work / "build"

        cmake_cmd = [
            str(cmake),
            "-G",
            "Ninja",
            "-S",
            str(client_dir / "node_modules/nitro-ui-runtime/android"),
            "-B",
            str(build_dir),
            f"-DCMAKE_MAKE_PROGRAM={ninja}",
            "-DCMAKE_SYSTEM_NAME=Android",
            "-DCMAKE_SYSTEM_VERSION=26",
            f"-DCMAKE_ANDROID_ARCH_ABI={args.abi}",
            f"-DCMAKE_ANDROID_STANDALONE_TOOLCHAIN={ndk_standalone}",
            f"-DANDROID_ABI={args.abi}",
            "-DANDROID_STL=c++_shared",
            f"-DCMAKE_C_COMPILER={args.cc}",
            f"-DCMAKE_CXX_COMPILER={args.cxx}",
            f"-DCMAKE_ASM_COMPILER={args.cc}",
            f"-DCMAKE_AR={args.ar}",
            "-DCMAKE_BUILD_TYPE=Release",
            f"-DCMAKE_PREFIX_PATH={cmake_prefix}",
            f"-DCMAKE_FIND_ROOT_PATH={cmake_prefix}",
            "-DCMAKE_FIND_ROOT_PATH_MODE_PACKAGE=BOTH",
            f"-DNITRO_UI_CORE_VERSION={args.nitro_version}",
            f"-DNITRO_UI_CONFIG_DIRECTORY={client_dir / '.nitro/android'}",
            "-DCMAKE_CXX_FLAGS=-std=c++20 -fPIC",
            "-DCMAKE_C_FLAGS=-fPIC",
            f"-DCMAKE_SHARED_LINKER_FLAGS=-Wl,-z,max-page-size=16384 {libcxx}",
        ]
        if args.c_lib:
            addon_libs = ";".join(
                str((root / lib).resolve()) for lib in args.c_lib)
            cmake_cmd.append(f"-DBAZEL_ADDON_LIBS={addon_libs}")
        if args.c_include:
            addon_incs = ";".join(
                str((root / d).resolve()) for d in args.c_include)
            cmake_cmd.append(f"-DBAZEL_ADDON_INCLUDES={addon_incs}")

        subprocess.check_call(cmake_cmd, env=env)
        subprocess.check_call(
            [str(ninja), "-C",
             str(build_dir), *args.ninja_target], env=env)

        out_dir = root / args.out_dir
        out_dir.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(libcxx, out_dir / "libc++_shared.so")
        for so_name in args.output_so:
            matches = list(build_dir.rglob(so_name))
            if not matches:
                raise SystemExit(f"Missing built shared library: {so_name}")
            shutil.copyfile(matches[0], out_dir / so_name)


if __name__ == "__main__":
    main()
