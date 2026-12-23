#!/usr/bin/env python3
"""Packs compiled Android code and per-ABI native libraries into an unsigned APK."""
from __future__ import annotations

import argparse
import os
import re
import shutil
import subprocess
import tempfile
import zipfile
from pathlib import Path

ZIP_EPOCH = (1980, 1, 1, 0, 0, 0)

# Public system libraries in Android NDK API 26.
ANDROID_SYSTEM_LIBS = frozenset({
    "libaaudio.so",
    "libandroid.so",
    "libcamera2ndk.so",
    "libc.so",
    "libdl.so",
    "libEGL.so",
    "libGLESv1_CM.so",
    "libGLESv2.so",
    "libGLESv3.so",
    "libjnigraphics.so",
    "liblog.so",
    "libm.so",
    "libmediandk.so",
    "libnativewindow.so",
    "libOpenMAXAL.so",
    "libOpenSLES.so",
    "libstdc++.so",
    "libsync.so",
    "libvulkan.so",
    "libz.so",
})

NEEDED_RE = re.compile(r"\(NEEDED\).*\[([^\]]+)\]")


def make_writable(path: Path) -> None:
    for walk_root, _dirs, files in os.walk(path):
        os.chmod(walk_root, 0o755)
        for name in files:
            os.chmod(os.path.join(walk_root, name), 0o644)


def verify_native_libs(lib_root: Path, env: dict[str, str]) -> None:
    """Checks 16 KB LOAD alignment (64-bit ABIs) and NEEDED deps on every ELF .so."""
    for so in sorted(lib_root.glob("*/*.so")):
        if not so.is_file():
            continue
        # Skip non-ELF archives packaged as .so (e.g. python-for-android's libpybundle.so).
        hdr = subprocess.run(
            ["readelf", "-h", str(so)],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            env=env,
            check=False,
        )
        if hdr.returncode != 0:
            continue

        abi = so.parent.name
        if abi in ("arm64-v8a", "x86_64"):
            phdrs = subprocess.check_output(
                ["readelf", "-lW", str(so)],
                text=True,
                env=env,
            )
            for line in phdrs.splitlines():
                parts = line.split()
                if parts and parts[0] == "LOAD":
                    align = int(parts[-1], 0)
                    if align < 16384:
                        raise SystemExit(
                            f"{so.relative_to(lib_root.parent)}: LOAD aligned to {parts[-1]}"
                        )

        dyn = subprocess.check_output(
            ["readelf", "-dW", str(so)],
            text=True,
            env=env,
        )
        for match in NEEDED_RE.finditer(dyn):
            needed = match.group(1)
            if needed not in ANDROID_SYSTEM_LIBS and not (so.parent /
                                                          needed).is_file():
                raise SystemExit(
                    f"{so.relative_to(lib_root.parent)} needs {needed}")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--sdk", type=Path, required=True)
    parser.add_argument("--tools", type=Path, required=True)
    parser.add_argument("--code", type=Path, required=True)
    parser.add_argument("--abi", action="append", default=[])
    parser.add_argument("--lib-file",
                        action="append",
                        default=[],
                        metavar="ABI=PATH")
    parser.add_argument("--lib-dir",
                        action="append",
                        default=[],
                        metavar="ABI=DIR")
    parser.add_argument(
        "--store-libs",
        action="store_true",
        help="for apps whose manifest sets extractNativeLibs to false",
    )
    args = parser.parse_args()

    out = args.out.resolve()
    sdk = args.sdk.resolve()
    tools = args.tools.resolve()
    code = args.code.resolve()

    env = os.environ.copy()
    env["PATH"] = (
        f"{tools}:{env.get('PATH', '')}:/bin:/usr/bin:/run/current-system/sw/bin"
    )

    build_tools_dirs = sorted((sdk / "build-tools").iterdir())
    if not build_tools_dirs:
        raise SystemExit(f"No build-tools directory found under {sdk}")
    zipalign = build_tools_dirs[0] / "zipalign"

    with tempfile.TemporaryDirectory() as tmp:
        work = Path(tmp)
        work_lib = work / "lib"
        work_lib.mkdir()
        for abi in args.abi:
            (work_lib / abi).mkdir(exist_ok=True)
        for spec in args.lib_file:
            abi, path = spec.split("=", 1)
            abi_dir = work_lib / abi
            abi_dir.mkdir(exist_ok=True)
            src = Path(path)
            name = src.name.removesuffix(".stripped")
            shutil.copyfile(src.resolve(), abi_dir / name)
        for spec in args.lib_dir:
            abi, path = spec.split("=", 1)
            abi_dir = work_lib / abi
            abi_dir.mkdir(exist_ok=True)
            for so in sorted(Path(path).glob("*.so")):
                if so.is_file():
                    shutil.copyfile(so.resolve(), abi_dir / so.name)
        make_writable(work_lib)

        app_apk = work / "app.apk"
        with zipfile.ZipFile(code / "base.apk") as base, zipfile.ZipFile(
                app_apk, "w") as zf:
            for info in base.infolist():
                # Plugins can have libraries for other ABIs. Phones with one of
                # them wouldn't find the rest there.
                parts = info.filename.split("/")
                if parts[0] != "lib" or parts[1] in args.abi:
                    zf.writestr(info, base.read(info))

        dex_files: list[str] = []
        for dex in sorted(code.glob("*.dex")):
            if dex.is_file():
                shutil.copyfile(dex.resolve(), work / dex.name)
                dex_files.append(dex.name)

        code_jni = code / "jni"
        if code_jni.is_dir():
            for abi_dir in sorted(work_lib.iterdir()):
                if not abi_dir.is_dir():
                    continue
                src_abi = code_jni / abi_dir.name
                if src_abi.is_dir():
                    for so in sorted(src_abi.glob("*.so")):
                        dst = abi_dir / so.name
                        if so.is_file() and not dst.exists():
                            shutil.copyfile(so.resolve(), dst)

        verify_native_libs(work_lib, env)

        lib_compression = (zipfile.ZIP_STORED
                           if args.store_libs else zipfile.ZIP_DEFLATED)
        with zipfile.ZipFile(app_apk, "a",
                             compression=zipfile.ZIP_DEFLATED) as zf:
            for dex_name in dex_files:
                zi = zipfile.ZipInfo(dex_name, date_time=ZIP_EPOCH)
                zi.compress_type = zipfile.ZIP_DEFLATED
                zi.external_attr = 0o644 << 16
                zf.writestr(zi, (work / dex_name).read_bytes())

            for abi_dir in sorted(work_lib.iterdir()):
                if not abi_dir.is_dir():
                    continue
                for so in sorted(abi_dir.iterdir()):
                    if so.is_file():
                        arcname = f"lib/{abi_dir.name}/{so.name}"
                        zi = zipfile.ZipInfo(arcname, date_time=ZIP_EPOCH)
                        zi.compress_type = lib_compression
                        zi.external_attr = 0o644 << 16
                        zf.writestr(zi, so.read_bytes())

        out.parent.mkdir(parents=True, exist_ok=True)
        align = [str(zipalign), "-f"]
        if args.store_libs:
            # Stored libraries have to start at a 16 KB page.
            align += ["-P", "16"]
        subprocess.check_call(
            [*align, "4", str(app_apk), str(out)],
            cwd=work,
            env=env,
        )


if __name__ == "__main__":
    main()
