#!/usr/bin/env python3
"""Packages cross-platform app distributables (.zip for Windows, .tar.gz for Linux/macOS)."""
from __future__ import annotations

import argparse
import gzip
import re
import shutil
import stat
import subprocess
import tarfile
import tempfile
import zipfile
from pathlib import Path

# Built-in Windows OS DLLs (lowercase). Any other DLL imported by a .exe/.dll
# must be bundled inside the distributable zip.
WINDOWS_OS_DLLS = frozenset({
    "advapi32.dll",
    "authz.dll",
    "avrt.dll",
    "bcrypt.dll",
    "bcryptprimitives.dll",
    "cabinet.dll",
    "cfgmgr32.dll",
    "combase.dll",
    "comctl32.dll",
    "comdlg32.dll",
    "crypt32.dll",
    "d2d1.dll",
    "d3d11.dll",
    "d3d12.dll",
    "d3d9.dll",
    "d3dcompiler_47.dll",
    "dbghelp.dll",
    "dcomp.dll",
    "dnsapi.dll",
    "dsound.dll",
    "dwmapi.dll",
    "dwrite.dll",
    "dxgi.dll",
    "gdi32.dll",
    "hid.dll",
    "imm32.dll",
    "iphlpapi.dll",
    "kernel32.dll",
    "kernelbase.dll",
    "ksuser.dll",
    "mf.dll",
    "mfplat.dll",
    "mfreadwrite.dll",
    "mmdevapi.dll",
    "mpr.dll",
    "mscms.dll",
    "msimg32.dll",
    "msvcrt.dll",
    "ncrypt.dll",
    "netapi32.dll",
    "ntdll.dll",
    "ole32.dll",
    "oleaut32.dll",
    "opengl32.dll",
    "powrprof.dll",
    "propsys.dll",
    "psapi.dll",
    "rpcrt4.dll",
    "runtimeobject.dll",
    "secur32.dll",
    "setupapi.dll",
    "shcore.dll",
    "shell32.dll",
    "shlwapi.dll",
    "ucrtbase.dll",
    "uiautomationcore.dll",
    "user32.dll",
    "userenv.dll",
    "uxtheme.dll",
    "version.dll",
    "winhttp.dll",
    "wininet.dll",
    "winmm.dll",
    "winspool.drv",
    "wintrust.dll",
    "wtsapi32.dll",
    "ws2_32.dll",
    "wsock32.dll",
    "xinput1_4.dll",
})


def is_windows_os_dll(dll: str) -> bool:
    low = dll.lower()
    return low in WINDOWS_OS_DLLS or low.startswith((
        "api-ms-win-core-",
        "api-ms-win-crt-",
        "ext-ms-win-",
    ))


DLL_NAME_RE = re.compile(r"^\s*DLL Name:\s*(\S+)\s*$", re.MULTILINE)


def stage_entry(src: Path, dst_dir: Path, rel_name: str | None = None) -> None:
    resolved = src.resolve()
    if resolved.is_dir():
        target = dst_dir / rel_name if rel_name else dst_dir
        shutil.copytree(resolved, target, symlinks=False, dirs_exist_ok=True)
    else:
        target = dst_dir / (rel_name or src.name)
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(resolved, target)


def verify_windows_dlls(stage_root: Path) -> None:
    """Fails if any PE binary imports a non-OS DLL missing from stage_root."""
    objdump = shutil.which("objdump") or shutil.which("llvm-objdump")
    if not objdump:
        raise SystemExit("Neither objdump nor llvm-objdump found on PATH")

    bundled = {
        p.name.lower()
        for p in stage_root.rglob("*")
        if p.is_file() and p.suffix.lower() == ".dll"
    }
    missing: list[str] = []
    for pe in sorted(stage_root.rglob("*")):
        if not pe.is_file() or pe.suffix.lower() not in (".exe", ".dll"):
            continue
        out = subprocess.check_output([objdump, "-p", str(pe)], text=True)
        for match in DLL_NAME_RE.finditer(out):
            dll = match.group(1)
            if not is_windows_os_dll(dll) and dll.lower() not in bundled:
                missing.append(f"{pe.relative_to(stage_root)} -> {dll}")
    if missing:
        details = "\n  ".join(sorted(set(missing)))
        raise SystemExit(
            f"Windows distributable has missing non-OS DLL imports:\n  {details}"
        )


def write_deterministic_zip(stage_root: Path, prefix: str, out: Path) -> None:
    out.parent.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(out, "w", compression=zipfile.ZIP_DEFLATED) as zf:
        for path in sorted(stage_root.rglob("*")):
            if not path.is_file():
                continue
            rel = path.relative_to(stage_root).as_posix()
            arcname = f"{prefix}/{rel}" if prefix else rel
            info = zipfile.ZipInfo(arcname, date_time=(1980, 1, 1, 0, 0, 0))
            info.compress_type = zipfile.ZIP_DEFLATED
            mode = stat.S_IMODE(path.stat().st_mode)
            info.external_attr = (mode & 0o777) << 16
            zf.writestr(info, path.read_bytes())


def write_deterministic_targz(stage_root: Path, prefix: str,
                              out: Path) -> None:
    out.parent.mkdir(parents=True, exist_ok=True)
    with out.open("wb") as raw:
        with gzip.GzipFile(filename="", mode="wb", fileobj=raw, mtime=0) as gz:
            with tarfile.open(fileobj=gz, mode="w") as tf:
                for path in sorted(stage_root.rglob("*")):
                    if not path.is_file():
                        continue
                    rel = path.relative_to(stage_root).as_posix()
                    arcname = f"{prefix}/{rel}" if prefix else rel
                    ti = tarfile.TarInfo(name=arcname)
                    st = path.stat()
                    ti.size = st.st_size
                    ti.mode = stat.S_IMODE(st.st_mode)
                    ti.mtime = 0
                    ti.uid = 0
                    ti.gid = 0
                    ti.uname = ""
                    ti.gname = ""
                    with path.open("rb") as f:
                        tf.addfile(ti, f)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--platform",
                        choices=("linux", "windows", "macos"),
                        required=True)
    parser.add_argument("--app-name", required=True)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--src", action="append", default=[], type=Path)
    parser.add_argument("--extra",
                        action="append",
                        default=[],
                        metavar="DEST=SRC")
    parser.add_argument("--skip-dll-check", action="store_true")
    args = parser.parse_args()

    out = args.out.resolve()
    srcs = [p.resolve() for p in args.src]
    extras: list[tuple[str, Path]] = []
    for spec in args.extra:
        dest, src_str = spec.split("=", 1)
        extras.append((dest, Path(src_str).resolve()))

    with tempfile.TemporaryDirectory() as tmp:
        stage = Path(tmp) / "stage"
        stage.mkdir()

        # If a bundle directory is among srcs (e.g. Flutter/NitroUI linux_bundle),
        # stage its contents directly and skip the Bazel runfiles wrapper script.
        bundle_dirs = [p for p in srcs if p.is_dir()]
        if bundle_dirs:
            for d in bundle_dirs:
                stage_entry(d, stage)
        else:
            for s in srcs:
                stage_entry(s, stage)

        for dest, src in extras:
            if src.is_dir():
                stage_entry(src, stage, dest)
            elif dest.endswith("/") or dest == ".":
                sub = stage if dest == "." else stage / dest.rstrip("/")
                stage_entry(src, sub)
            else:
                stage_entry(src, stage, dest)

        if args.platform == "windows":
            if not args.skip_dll_check:
                verify_windows_dlls(stage)
            write_deterministic_zip(stage, args.app_name, out)
        else:
            write_deterministic_targz(stage, args.app_name, out)


if __name__ == "__main__":
    main()
