#!/usr/bin/env python3
"""Builds a Flutter Android APK offline inside Bazel's sandbox, without the Bazel-built native libraries."""
from __future__ import annotations

import argparse
import os
import re
import shutil
import subprocess
import tempfile
import zipfile
from pathlib import Path

import project


def stage_writable_flutter_sdk(src_root: Path, dst_root: Path) -> Path:
    """Creates a symlinked Flutter SDK with a writable packages/integration_test for Gradle 9+."""
    dst_root.mkdir(parents=True, exist_ok=True)
    for entry in src_root.iterdir():
        if entry.name == "packages":
            continue
        (dst_root / entry.name).symlink_to(entry)
    dst_pkgs = dst_root / "packages"
    dst_pkgs.mkdir()
    for entry in (src_root / "packages").iterdir():
        if entry.name == "integration_test":
            project.copy_writable_tree(entry, dst_pkgs / entry.name)
        else:
            (dst_pkgs / entry.name).symlink_to(entry)
    return dst_root


def check_16kb_alignment(apk: Path, work: Path, env: dict[str, str]) -> None:
    check_dir = work / "check_apk"
    check_dir.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(apk) as zf:
        so_names = [
            m for m in zf.namelist()
            if m.startswith("lib/arm64-v8a/") and m.endswith(".so")
        ]
        for m in so_names:
            zf.extract(m, check_dir)
    for m in sorted(so_names):
        so = check_dir / m
        out = subprocess.check_output(
            ["readelf", "-lW", str(so)], text=True, env=env)
        for line in out.splitlines():
            parts = line.split()
            if parts and parts[0] == "LOAD":
                align = int(parts[-1], 0)
                if align < 16384:
                    raise SystemExit(
                        f"{m}: LOAD aligned to {parts[-1]} (< 16384)")


def write_offline_gradle_init(gradle_home: Path) -> None:
    """Forces Gradle offline and pins dynamic '+' versions to artifacts already in gradle_home."""
    files_root = gradle_home / "caches/modules-2/files-2.1"
    cached: dict[str, str] = {}

    def ver_key(v: str) -> list[tuple[int, int | str]]:
        return [(0, int(p)) if p.isdigit() else (1, p)
                for p in re.split(r"(\d+)", v)]

    if files_root.is_dir():
        for group_dir in files_root.iterdir():
            if not group_dir.is_dir():
                continue
            for name_dir in group_dir.iterdir():
                if not name_dir.is_dir():
                    continue
                with_bin: list[str] = []
                all_vers: list[str] = []
                for ver_dir in name_dir.iterdir():
                    if not ver_dir.is_dir():
                        continue
                    all_vers.append(ver_dir.name)
                    if any(f.suffix in (".aar", ".jar")
                           for f in ver_dir.rglob("*") if f.is_file()):
                        with_bin.append(ver_dir.name)
                pool = with_bin or all_vers
                if pool:
                    cached[f"{group_dir.name}:{name_dir.name}"] = max(
                        pool, key=ver_key)

    entries = ",\n".join(f'    "{k}": "{v}"'
                         for k, v in sorted(cached.items()))
    init_d = gradle_home / "init.d"
    init_d.mkdir(parents=True, exist_ok=True)
    (init_d / "offline.gradle").write_text(
        "gradle.startParameter.offline = true\n"
        f"def cachedVersions = [\n{entries}\n]\n"
        "allprojects {\n"
        "    configurations.configureEach {\n"
        "        resolutionStrategy.eachDependency { details ->\n"
        "            def ver = details.requested.version\n"
        '            if (ver != null && (ver.endsWith("+") || ver == "latest.release")) {\n'
        '                def resolved = cachedVersions["${details.requested.group}:${details.requested.name}"]\n'
        "                if (resolved != null) {\n"
        "                    details.useVersion(resolved)\n"
        "                }\n"
        "            }\n"
        "        }\n"
        "    }\n"
        "}\n",
        encoding="utf-8",
    )


def main() -> None:
    parser = argparse.ArgumentParser(fromfile_prefix_chars="@")
    project.add_arguments(parser)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--gradle-root", type=Path, required=True)
    parser.add_argument("--target-platforms", required=True)
    args = parser.parse_args()

    with tempfile.TemporaryDirectory() as tmp:
        work = Path(tmp)
        proj, env = project.stage(args, work)
        gradle_home = work / "gradle-home"
        xdg_cache = work / "xdg-cache"
        project.copy_writable_tree(args.gradle_root.resolve(), gradle_home)
        # Bazel's glob drops empty directories inside Gradle 9+'s immutable
        # versioned caches (groovy-dsl, kotlin-dsl, transforms, ...), tripping
        # workspace integrity checks; drop caches/<version> so Gradle
        # regenerates them cleanly offline from modules-2 and wrapper/dists.
        for p in (gradle_home / "caches").glob("[0-9]*"):
            if p.is_dir():
                shutil.rmtree(p, ignore_errors=True)
        flutter_sdk = stage_writable_flutter_sdk(Path(env["FLUTTER_ROOT"]),
                                                 work / "flutter-sdk")
        env.update({
            "FLUTTER_ROOT": str(flutter_sdk),
            "GRADLE_USER_HOME": str(gradle_home),
            # Allow `adb shell run-as` to read the data of the app.
            "ORG_GRADLE_PROJECT_debuggable": "1",
        })

        # Force Gradle offline inside Bazel's sandbox and pin dynamic '+' versions to cached artifacts.
        write_offline_gradle_init(gradle_home)

        gradlew = proj / "android/gradlew"
        if gradlew.is_file():
            os.chmod(gradlew, 0o755)

        if (xdg_cache / "flutter/packages/flutter_tools/gradle").is_dir():
            flutter_sdk = xdg_cache / "flutter"
        (proj / "android/local.properties").write_text(
            f"sdk.dir={env['ANDROID_HOME']}\nflutter.sdk={flutter_sdk}\n",
            encoding="utf-8",
        )
        gradle_props = proj / "android/gradle.properties"
        existing = (gradle_props.read_text(
            encoding="utf-8") if gradle_props.is_file() else "")
        gradle_props.write_text(
            existing +
            "\norg.gradle.daemon=false\nkotlin.compiler.execution.strategy=in-process\n",
            encoding="utf-8",
        )

        subprocess.check_call(["flutter", "pub", "get", "--offline"],
                              cwd=proj,
                              env=env)

        # Omit --no-pub so Flutter regenerates GeneratedPluginRegistrant.java
        # in releaseMode (excluding dev_dependency plugins like integration_test);
        # pub get itself sees package_config.json is up-to-date and stays offline.
        subprocess.check_call(
            [
                "flutter",
                "build",
                "apk",
                "--release",
                "--target-platform",
                args.target_platforms,
            ],
            cwd=proj,
            env=env,
        )

        apk = proj / "build/app/outputs/flutter-apk/app-release.apk"
        check_16kb_alignment(apk, work, env)
        args.out.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(apk, args.out)


if __name__ == "__main__":
    main()
