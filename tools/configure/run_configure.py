#!/usr/bin/env python3
"""Hermetic runner for upstream ./configure and CMake using Bazel's active C/C++ toolchain."""
from __future__ import annotations

import argparse
import json
import os
import re
import shlex
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

# Flags from Bazel's cc_toolchain that define target ABI, sysroot, or search
# paths and should be forwarded to ./configure / CMake probes (dropping strict
# warning, sanitizer, coverage, and module flags that break upstream checks).
_VALUE_FLAGS = frozenset({
    "-target",
    "--target",
    "--sysroot",
    "-isysroot",
    "-isystem",
    "-iquote",
    "-idirafter",
    "-I",
    "-L",
    "-B",
    "-resource-dir",
    "--gcc-toolchain",
    "-arch",
    "-march",
    "-mcpu",
    "-mfpu",
    "-mfloat-abi",
    "-stdlib",
    "-fuse-ld",
    "--rtlib",
    "--unwindlib",
    "-mmacosx-version-min",
    "-mios-version-min",
})

_PATH_FLAGS = frozenset({
    "--sysroot",
    "-isysroot",
    "-isystem",
    "-iquote",
    "-idirafter",
    "-I",
    "-L",
    "-B",
    "-resource-dir",
    "--gcc-toolchain",
})

_STANDALONE_FLAGS = frozenset({
    "-m32",
    "-m64",
    "-mthumb",
    "-marm",
    "-no-canonical-prefixes",
    "-nostdinc",
    "-nostdlib",
    "-nostdlib++",
    "-static-libgcc",
    "-pthread",
})

_EQ_PREFIXES = tuple(f + "=" for f in _VALUE_FLAGS)
_PATH_EQ_PREFIXES = tuple(f + "=" for f in _PATH_FLAGS)
_ATTACHED_PATH_PREFIXES = ("-I", "-L", "-B")
_PKG_PLACEHOLDER_RE = re.compile(r"\{pkg_(include|lib):([^}]+)\}")


def _abs(execroot: Path, p: str) -> str:
    # Apple's compiler wrapper replaces __BAZEL_XCODE_SDKROOT__ and the like.
    if not p or os.path.isabs(p) or p.startswith("__BAZEL_"):
        return p
    return str(execroot / p)


def _filter_flags(flags: list[str], execroot: Path, *,
                  for_link: bool) -> list[str]:
    out: list[str] = []
    i = 0
    while i < len(flags):
        flag = flags[i]
        i += 1

        if flag in _STANDALONE_FLAGS:
            out.append(flag)
            continue

        if flag in _VALUE_FLAGS:
            if i < len(flags):
                val = flags[i]
                i += 1
                if flag in _PATH_FLAGS:
                    val = _abs(execroot, val)
                out.extend([flag, val])
            continue

        if flag.startswith(_EQ_PREFIXES):
            key, val = flag.split("=", 1)
            if flag.startswith(_PATH_EQ_PREFIXES):
                val = _abs(execroot, val)
            out.append(f"{key}={val}")
            continue

        if any(
                flag.startswith(p) and len(flag) > len(p)
                for p in _ATTACHED_PATH_PREFIXES):
            prefix = flag[:2]
            out.append(prefix + _abs(execroot, flag[2:]))
            continue

        if for_link and (flag.startswith("-Wl,--sysroot=")
                         or flag.startswith("-fsanitize")):
            if flag.startswith("-Wl,--sysroot="):
                _, val = flag.split("=", 1)
                out.append("-Wl,--sysroot=" + _abs(execroot, val))
            else:
                out.append(flag)
            continue

    return out


def _write_executable(path: Path, content: str) -> None:
    path.write_text(content, encoding="utf-8")
    os.chmod(path, 0o755)


def _write_cc_wrapper(
    path: Path,
    tool: str,
    compile_flags: list[str],
    link_flags: list[str],
    extra_env: dict[str, str],
) -> None:
    env_lines = []
    if "HOME" not in extra_env:
        # Match Bazel's CppCompile/CppLink sandbox where HOME is unset; notably
        # lets toolchains_zig_cc reuse its shared /tmp/zig-cache instead of
        # rebuilding libc++/mingw CRT in our ephemeral work/home directory.
        env_lines.append("unset HOME")
    env_lines.extend(f"export {k}={shlex.quote(v)}"
                     for k, v in sorted(extra_env.items()))
    env_exports = "\n".join(env_lines)
    c_str = " ".join(shlex.quote(f) for f in compile_flags)
    l_str = " ".join(shlex.quote(f) for f in link_flags)
    script = f"""#!/bin/sh
{env_exports}
compile_only=0
for arg in "$@"; do
  case "$arg" in
    -c|-E|-S|-M|-MM|--version|-v|-dumpversion|-dumpmachine|-print-*)
      compile_only=1
      break
      ;;
  esac
done
if [ "$compile_only" = 1 ]; then
  exec {shlex.quote(tool)} {c_str} "$@"
else
  exec {shlex.quote(tool)} {c_str} "$@" {l_str}
fi
"""
    _write_executable(path, script)


def _probe_cc_search_dirs(cc_wrapper: Path,
                          env: dict[str, str]) -> tuple[list[str], list[str]]:
    """Discover the compiler's system include and library search directories.

    Passed to CMake via CMAKE_SYSTEM_{INCLUDE,LIBRARY}_PATH so find_path() and
    find_library() locate target sysroot headers/libraries (e.g. Android NDK
    OpenSLES) without hardcoding toolchain paths. Paths are resolved with
    realpath, not normpath: clang reports "<symlinked bin>/../sysroot", which
    only exists if the symlink is followed before applying "..".
    """
    inc_dirs: list[str] = []
    lib_dirs: list[str] = []

    inc_res = subprocess.run(
        [str(cc_wrapper), "-E", "-v", "-x", "c", os.devnull],
        env=env,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.PIPE,
        text=True,
        errors="replace",
    )
    in_block = False
    for line in inc_res.stderr.splitlines():
        if "#include <...> search starts here:" in line:
            in_block = True
            continue
        if in_block:
            if line.startswith("End of search list."):
                break
            d = line.strip()
            if d.endswith(" (framework directory)"):
                continue
            p = os.path.realpath(d)
            if os.path.isdir(p) and p not in inc_dirs:
                inc_dirs.append(p)

    lib_res = subprocess.run(
        [str(cc_wrapper), "-print-search-dirs"],
        env=env,
        stdout=subprocess.PIPE,
        stderr=subprocess.DEVNULL,
        text=True,
        errors="replace",
    )
    for line in lib_res.stdout.splitlines():
        if line.startswith("libraries:"):
            raw = line.split("=", 1)[-1]
            for d in raw.split(":"):
                d = d.strip()
                if not d:
                    continue
                p = os.path.realpath(d)
                if os.path.isdir(p) and p not in lib_dirs:
                    lib_dirs.append(p)

    return inc_dirs, lib_dirs


def _write_tool_wrapper(path: Path, tool: str, extra_env: dict[str,
                                                               str]) -> None:
    env_exports = "\n".join(f"export {k}={shlex.quote(v)}"
                            for k, v in sorted(extra_env.items()))
    script = f"""#!/bin/sh
{env_exports}
exec {shlex.quote(tool)} "$@"
"""
    _write_executable(path, script)


def _write_pkg_config_shim(
    path: Path,
    pkg_spec_path: Path,
    python_exe: str,
) -> None:
    shim_py = Path(__file__).resolve().with_name("pkg_config_shim.py")
    script = ("#!/bin/sh\n"
              f"exec {shlex.quote(python_exe)} {shlex.quote(str(shim_py))} "
              f'{shlex.quote(str(pkg_spec_path))} "$@"\n')
    _write_executable(path, script)


def _resolve_tool(execroot: Path, candidate: str, fallbacks: list[str],
                  base_path: str) -> str | None:
    if candidate:
        resolved = _abs(execroot, candidate)
        if os.path.exists(resolved) and os.path.basename(resolved) != "false":
            return resolved
    for name in fallbacks:
        found = shutil.which(name, path=base_path)
        if found:
            return found
    return None


def _expand_pkg_placeholders(
        arg: str, abs_pkg_deps: dict[str, dict[str, list[str]]]) -> str:

    def _repl(m: re.Match[str]) -> str:
        kind, name = m.group(1), m.group(2)
        if name not in abs_pkg_deps:
            raise SystemExit(f"Unknown pkg_dep {name!r} in argument {arg!r}")
        info = abs_pkg_deps[name]
        if kind == "include":
            dirs = info["includes"] or info["system_includes"] or info[
                "quote_includes"]
            if not dirs:
                raise SystemExit(
                    f"pkg_dep {name!r} has no include directories")
            return dirs[0]
        libs = info["libs"]
        if not libs:
            raise SystemExit(f"pkg_dep {name!r} has no libraries")
        return libs[0]

    return _PKG_PLACEHOLDER_RE.sub(_repl, arg)


def _write_empty_nix_cc(path: Path) -> None:
    """Create a NIX_CC directory whose libc is empty.

    nixpkgs' CMake adds $NIX_CC's libc to its search paths, and falls back to
    the host glibc if NIX_CC is unset, so cross builds would find host headers.
    The target's own directories come from _probe_cc_search_dirs instead.
    """
    support = path / "nix-support"
    libc = path / "empty-libc"
    support.mkdir(parents=True)
    libc.mkdir()
    for name in ("orig-libc", "orig-libc-dev"):
        (support / name).write_text(f"{libc}\n", encoding="utf-8")


def _dump_logs(build_dir: Path) -> None:
    for log_rel in (
            "ffbuild/config.log",
            "config.log",
            "CMakeFiles/CMakeError.log",
            "CMakeFiles/CMakeOutput.log",
    ):
        log_path = build_dir / log_rel
        if log_path.is_file():
            text = log_path.read_text(encoding="utf-8", errors="replace")
            # Autoconf ends its log with a long dump of all its variables.
            lines = text.split("## Cache variables. ##")[0].splitlines()
            sys.stderr.write(f"\n=== tail of {log_rel} ===\n")
            sys.stderr.write("\n".join(lines[-120:]) + "\n")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--spec", type=Path, required=True)
    args = parser.parse_args()

    execroot = Path.cwd()
    spec = json.loads(args.spec.read_text(encoding="utf-8"))

    with tempfile.TemporaryDirectory(prefix="bazel_configure_") as tmp:
        work = Path(tmp)
        bin_dir = work / "bin"
        build_dir = work / "build"
        tmp_dir = work / "tmp"
        home_dir = work / "home"
        for d in (bin_dir, build_dir, tmp_dir, home_dir):
            d.mkdir(parents=True, exist_ok=True)

        base_path = os.environ.get("PATH") or "/bin:/usr/bin"
        cc_env = dict(spec.get("cc_env", {}))
        cc_env.setdefault("TMPDIR", str(tmp_dir))

        cc_abs = _abs(execroot, spec["cc"])
        cxx_abs = _abs(execroot, spec["cxx"])
        ar_abs = _abs(execroot, spec["ar"])
        if Path(ar_abs).name == "libtool":
            # Apple toolchains archive with libtool, which isn't a drop-in ar.
            ar_abs = shutil.which("ar", path=base_path) or ar_abs

        c_flags = _filter_flags(spec["c_flags"], execroot, for_link=False)
        cxx_flags = _filter_flags(spec["cxx_flags"], execroot, for_link=False)
        link_flags = _filter_flags(spec["link_flags"], execroot, for_link=True)

        c_flags.extend(spec.get("extra_cflags", []))
        cxx_flags.extend(spec.get("extra_cflags", []))
        link_flags.extend(spec.get("extra_ldflags", []))

        _write_cc_wrapper(bin_dir / "cc", cc_abs, c_flags, link_flags, cc_env)
        _write_cc_wrapper(bin_dir / "cxx", cxx_abs, cxx_flags, link_flags,
                          cc_env)
        _write_tool_wrapper(bin_dir / "ar", ar_abs, cc_env)

        # Host/exec compiler wrapper for cross-builds needing BUILD_CC (e.g. ncurses).
        build_cc_env = dict(spec.get("build_cc_env", {}))
        build_cc_env.setdefault("TMPDIR", str(tmp_dir))
        _write_cc_wrapper(
            bin_dir / "build-cc",
            _abs(execroot, spec["build_cc"]),
            _filter_flags(spec["build_c_flags"], execroot, for_link=False),
            _filter_flags(spec["build_link_flags"], execroot, for_link=True),
            build_cc_env,
        )

        nm_tool = _resolve_tool(execroot, spec.get("nm", ""),
                                ["llvm-nm", "nm"], base_path)
        _write_tool_wrapper(bin_dir / "nm", nm_tool or "true", cc_env)

        strip_tool = _resolve_tool(execroot, spec.get("strip", ""),
                                   ["llvm-strip", "strip"], base_path)
        _write_tool_wrapper(bin_dir / "strip", strip_tool or "true", cc_env)

        cc_dir = str(Path(cc_abs).parent)
        ranlib_tool = _resolve_tool(execroot, "", ["llvm-ranlib", "ranlib"],
                                    cc_dir + ":" + base_path)
        _write_tool_wrapper(bin_dir / "ranlib", ranlib_tool or "true", cc_env)

        # Expose explicit Bazel tools (nasm, make, cmake, perl, autotools, etc.).
        extra_tool_dirs: list[str] = []
        for bin_name, rel_tool in sorted(spec.get("tool_bins", {}).items()):
            target = Path(_abs(execroot, rel_tool))
            dst = bin_dir / bin_name
            if dst.exists() or dst.is_symlink():
                dst.unlink()
            dst.symlink_to(target)
            parent = str(target.parent)
            if parent not in extra_tool_dirs:
                extra_tool_dirs.append(parent)

        # Synthesize hermetic pkg-config strictly from declared Bazel CcInfo deps.
        abs_pkg_deps: dict[str, dict[str, list[str]]] = {}
        for pkg_name, info in spec.get("pkg_deps", {}).items():
            abs_pkg_deps[pkg_name] = {
                "defines":
                info["defines"],
                "includes": [_abs(execroot, p) for p in info["includes"]],
                "libs": [_abs(execroot, p) for p in info["libs"]],
                "link_flags":
                info["link_flags"],
                "quote_includes":
                [_abs(execroot, p) for p in info["quote_includes"]],
                "system_includes":
                [_abs(execroot, p) for p in info["system_includes"]],
            }
        pkg_spec_path = work / "pkg_deps.json"
        pkg_spec_path.write_text(json.dumps(abs_pkg_deps, indent=2),
                                 encoding="utf-8")
        _write_pkg_config_shim(bin_dir / "pkg-config", pkg_spec_path,
                               sys.executable)

        env = os.environ.copy()
        for var in (
                "CFLAGS",
                "CXXFLAGS",
                "CPPFLAGS",
                "LDFLAGS",
                "PKG_CONFIG_PATH",
                "PKG_CONFIG_LIBDIR",
        ):
            env.pop(var, None)
        env.update(cc_env)
        path_parts = [str(bin_dir)] + extra_tool_dirs + [base_path]
        env["PATH"] = ":".join(path_parts)
        env["HOME"] = str(home_dir)
        env["TMPDIR"] = str(tmp_dir)
        env["CC"] = "cc"
        env["CXX"] = "cxx"
        env["AR"] = "ar"
        env["LD"] = "cc"
        env["NM"] = "nm"
        env["RANLIB"] = "ranlib"
        env["STRIP"] = "strip"
        env["BUILD_CC"] = "build-cc"
        env["PKG_CONFIG"] = "pkg-config"
        env.update(spec.get("env", {}))

        configure_abs = Path(_abs(execroot, spec["configure"]))
        expanded_args = [
            _expand_pkg_placeholders(a, abs_pkg_deps)
            for a in spec.get("args", [])
        ]

        mode = spec.get("mode", "configure")
        if mode == "cmake":
            src_root = configure_abs.parent
            cmd = [
                str(bin_dir / "cmake"),
                "-S",
                str(src_root),
                "-B",
                str(build_dir),
                "-G",
                "Unix Makefiles",
                f"-DCMAKE_C_COMPILER={bin_dir / 'cc'}",
                f"-DCMAKE_CXX_COMPILER={bin_dir / 'cxx'}",
                f"-DCMAKE_AR={bin_dir / 'ar'}",
                f"-DCMAKE_RANLIB={bin_dir / 'ranlib'}",
                f"-DCMAKE_NM={bin_dir / 'nm'}",
                f"-DCMAKE_STRIP={bin_dir / 'strip'}",
                f"-DCMAKE_MAKE_PROGRAM={bin_dir / 'make'}",
                f"-DPKG_CONFIG_EXECUTABLE={bin_dir / 'pkg-config'}",
                "-DCMAKE_POLICY_VERSION_MINIMUM=3.5",
            ]
            if spec.get("cmake_system_name"):
                cmd.append(f"-DCMAKE_SYSTEM_NAME={spec['cmake_system_name']}")
            if spec.get("cmake_system_processor"):
                cmd.append(
                    f"-DCMAKE_SYSTEM_PROCESSOR={spec['cmake_system_processor']}"
                )
            nix_cc = work / "nix-cc"
            _write_empty_nix_cc(nix_cc)
            env["NIX_CC"] = str(nix_cc)
            # Don't derive <prefix>/include and <prefix>/lib from PATH.
            cmd.append("-DCMAKE_FIND_USE_SYSTEM_ENVIRONMENT_PATH=OFF")
            sys_inc, sys_lib = _probe_cc_search_dirs(bin_dir / "cc", env)
            if sys_inc:
                cmd.append("-DCMAKE_SYSTEM_INCLUDE_PATH=" + ";".join(sys_inc))
            if sys_lib:
                cmd.append("-DCMAKE_SYSTEM_LIBRARY_PATH=" + ";".join(sys_lib))
            cmd.extend(expanded_args)
        else:
            if spec.get("autoreconf"):
                src_copy = work / "src"
                shutil.copytree(configure_abs.parent,
                                src_copy,
                                dirs_exist_ok=True,
                                symlinks=False)
                autoreconf_cmd = ["autoreconf", "-fi"]
                for inc_dir in spec.get("aclocal_dirs", []):
                    autoreconf_cmd.extend(["-I", _abs(execroot, inc_dir)])
                autoreconf_cmd.append(str(src_copy))
                ar_res = subprocess.run(
                    autoreconf_cmd,
                    cwd=src_copy,
                    env=env,
                    stdout=subprocess.PIPE,
                    stderr=subprocess.STDOUT,
                    text=True,
                    errors="replace",
                )
                if ar_res.returncode != 0:
                    sys.stderr.write(
                        f"autoreconf failed ({ar_res.returncode}): "
                        f"{' '.join(autoreconf_cmd)}\n{ar_res.stdout}")
                    sys.exit(ar_res.returncode)
                if spec.get("in_source"):
                    build_dir = src_copy
                cmd = [str(src_copy / "configure")]
            elif spec.get("in_source"):
                shutil.copytree(configure_abs.parent,
                                build_dir,
                                dirs_exist_ok=True,
                                symlinks=False)
                cmd = [str(build_dir / configure_abs.name)]
            else:
                cmd = [str(configure_abs)]
            cmd.extend(expanded_args)

        res = subprocess.run(
            cmd,
            cwd=build_dir,
            env=env,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            text=True,
            errors="replace",
        )
        if res.returncode != 0:
            sys.stderr.write(
                f"Command failed ({res.returncode}): {' '.join(cmd)}\n")
            sys.stderr.write(res.stdout)
            _dump_logs(build_dir)
            sys.exit(res.returncode)

        for make_target in spec.get("make_targets", []):
            make_cmd = ["make"] + shlex.split(make_target)
            make_res = subprocess.run(
                make_cmd,
                cwd=build_dir,
                env=env,
                stdout=subprocess.PIPE,
                stderr=subprocess.STDOUT,
                text=True,
                errors="replace",
            )
            if make_res.returncode != 0:
                sys.stderr.write(
                    f"{' '.join(make_cmd)} failed ({make_res.returncode})\n")
                sys.stderr.write(make_res.stdout)
                sys.exit(make_res.returncode)

        for build_rel, out_rel in sorted(spec["outs"].items()):
            src = build_dir / build_rel
            dst = Path(_abs(execroot, out_rel))
            if not src.is_file():
                raise SystemExit(
                    f"Expected configure output not found: {build_rel}\n"
                    f"Configure stdout:\n{res.stdout}")
            dst.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(src, dst)

        for build_rel, out_rel in sorted(
                spec.get("optional_outs", {}).items()):
            src = build_dir / build_rel
            dst = Path(_abs(execroot, out_rel))
            dst.parent.mkdir(parents=True, exist_ok=True)
            if src.is_file():
                shutil.copyfile(src, dst)
            else:
                dst.write_text("", encoding="utf-8")


if __name__ == "__main__":
    main()
