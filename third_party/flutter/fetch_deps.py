#!/usr/bin/env python3
"""Warms Flutter pub-cache, engine artifacts, and Gradle/Maven cache for a Bazel repository rule."""
from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

_STUB_MANIFEST = """\
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <application android:label="FlutterApp" android:name="${applicationName}">
        <activity
            android:name="io.flutter.embedding.android.FlutterActivity"
            android:exported="true">
            <intent-filter>
                <action android:name="android.intent.action.MAIN"/>
                <category android:name="android.intent.category.LAUNCHER"/>
            </intent-filter>
        </activity>
        <meta-data android:name="flutterEmbedding" android:value="2" />
    </application>
</manifest>
"""


def copy_writable_tree(src: Path, dst: Path) -> None:
    shutil.copytree(src, dst, symlinks=False)
    for root, _dirs, files in os.walk(dst):
        os.chmod(root, 0o755)
        for f in files:
            p = os.path.join(root, f)
            mode = os.stat(p).st_mode
            os.chmod(p, mode | 0o200)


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
            copy_writable_tree(entry, dst_pkgs / entry.name)
        else:
            (dst_pkgs / entry.name).symlink_to(entry)
    return dst_root


def load_env_json(env_json: Path) -> dict[str, str]:
    env = os.environ.copy()
    data = json.loads(env_json.read_text(encoding="utf-8"))
    path_prefix = data.pop("PATH_PREFIX", "")
    env.update(data)
    if path_prefix:
        env["PATH"] = f"{path_prefix}:{env.get('PATH', '')}"
    return env


def strip_flutter_asset_entries(pubspec: Path) -> None:
    """Removes assets/shaders/fonts entries from the skeleton pubspec so cache warm-up needs no app assets."""
    lines = pubspec.read_text(encoding="utf-8").splitlines(keepends=True)
    out: list[str] = []
    skip_indent: int | None = None
    for line in lines:
        stripped = line.lstrip()
        indent = len(line) - len(stripped)
        if skip_indent is not None:
            if not stripped or stripped.startswith(
                    "#") or indent > skip_indent:
                continue
            skip_indent = None
        if indent == 2 and re.match(r"^(assets|shaders|fonts):", stripped):
            skip_indent = indent
            continue
        out.append(line)
    pubspec.write_text("".join(out), encoding="utf-8")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--tools-env", type=Path, required=True)
    parser.add_argument("--gen-stubs", type=Path, required=True)
    parser.add_argument("--platform",
                        choices=("android", "linux"),
                        default="android")
    parser.add_argument("--target-platforms", default="")
    parser.add_argument("--stage",
                        action="append",
                        nargs=2,
                        metavar=("REL", "SRC"),
                        default=[])
    parser.add_argument("--extra-pubspec", action="append", default=[])
    args = parser.parse_args()

    work = Path.cwd()
    skel = work / "skel"
    out_dir = work / "out"
    pub_cache = out_dir / "pub-cache"
    gradle_home = out_dir / "gradle-home"
    xdg_cache = out_dir / "xdg-cache"
    for d in (
            work / "home",
            work / "xdg-config",
            skel,
            pub_cache,
            gradle_home,
            xdg_cache,
    ):
        d.mkdir(parents=True, exist_ok=True)

    env = load_env_json(args.tools_env)
    flutter_sdk = stage_writable_flutter_sdk(Path(env["FLUTTER_ROOT"]),
                                             work / "flutter-sdk")
    env.update({
        "FLUTTER_ROOT": str(flutter_sdk),
        "HOME": str(work / "home"),
        "XDG_CONFIG_HOME": str(work / "xdg-config"),
        "PUB_CACHE": str(pub_cache),
        "GRADLE_USER_HOME": str(gradle_home),
        "XDG_CACHE_HOME": str(xdg_cache),
    })

    for rel, src in args.stage:
        dst = skel / rel
        dst.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(src, dst)
    gradlew = skel / "android/gradlew"
    if gradlew.is_file():
        os.chmod(gradlew, 0o755)

    (skel / "lib").mkdir(parents=True, exist_ok=True)
    (skel / "lib/main.dart").write_text("void main() {}\n", encoding="utf-8")
    if args.platform == "android":
        manifest = skel / "android/app/src/main/AndroidManifest.xml"
        manifest.parent.mkdir(parents=True, exist_ok=True)
        manifest.write_text(_STUB_MANIFEST, encoding="utf-8")

    # Strip app-specific asset/shader/font paths before pub get & build.
    strip_flutter_asset_entries(skel / "pubspec.yaml")

    subprocess.check_call(
        [sys.executable,
         str(args.gen_stubs),
         str(skel), *args.extra_pubspec],
        env=env,
    )

    subprocess.run(
        ["flutter", "config", "--no-analytics", "--no-cli-animations"],
        env=env,
        check=False,
    )
    precache_flags = (["--android", "--no-linux"] if args.platform == "android"
                      else ["--linux", "--no-android"])
    subprocess.check_call(
        [
            "flutter",
            "precache",
            *precache_flags,
            "--no-ios",
            "--no-web",
            "--no-macos",
            "--no-windows",
        ],
        env=env,
    )

    subprocess.check_call(["flutter", "pub", "get"], cwd=skel, env=env)
    for rel in args.extra_pubspec:
        pkg_dir = (skel / rel).parent
        subprocess.check_call(["dart", "pub", "get"], cwd=pkg_dir, env=env)

    # Runs the build hooks for the host, where code generators need them, too.
    subprocess.check_call(["dart", "run", "lib/main.dart"], cwd=skel, env=env)

    if args.platform == "android":
        if (xdg_cache / "flutter/packages/flutter_tools/gradle").is_dir():
            flutter_sdk = xdg_cache / "flutter"
        (skel / "android/local.properties").write_text(
            f"sdk.dir={env['ANDROID_HOME']}\nflutter.sdk={flutter_sdk}\n",
            encoding="utf-8",
        )
        gradle_props = skel / "android/gradle.properties"
        existing = (gradle_props.read_text(
            encoding="utf-8") if gradle_props.is_file() else "")
        gradle_props.write_text(
            existing +
            "\norg.gradle.daemon=false\nkotlin.compiler.execution.strategy=in-process\n",
            encoding="utf-8",
        )

        # Omit --no-pub so Flutter regenerates GeneratedPluginRegistrant.java
        # in releaseMode (excluding dev_dependency plugins like integration_test).
        subprocess.check_call(
            [
                "flutter",
                "build",
                "apk",
                "--release",
                "--target-platform",
                args.target_platforms,
            ],
            cwd=skel,
            env=env,
        )

    hook_downloads = skel / ".dart_tool/hooks_runner/shared"
    if hook_downloads.is_dir():
        shutil.copytree(hook_downloads, out_dir / "hook-downloads")

    for transient in (
            skel,
            work / "flutter-sdk",
            work / "home",
            work / "xdg-config",
            gradle_home / "daemon",
            gradle_home / ".tmp",
    ):
        shutil.rmtree(transient, ignore_errors=True)


if __name__ == "__main__":
    main()
