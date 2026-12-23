#!/usr/bin/env python3
"""Generates minimal Kotlin/Dart stubs for local Flutter plugins when warming pub/Gradle caches."""
from __future__ import annotations

import re
import sys
from pathlib import Path


def main() -> None:
    skel = Path(sys.argv[1])
    for rel in sys.argv[2:]:
        pubspec = skel / rel
        pkg_dir = pubspec.parent
        text = pubspec.read_text(encoding="utf-8")
        name_m = re.search(r"^name:\s*(\S+)", text, re.M)
        if not name_m:
            continue
        pkg_name = name_m.group(1).strip("'\"")
        m_android = re.search(r"(?ms)^\s+android:\s*\n((?:^\s{8,}.*\n)*)",
                              text)
        if not m_android:
            continue
        block = m_android.group(1)
        m_pkg = re.search(r"^\s+package:\s*(\S+)", block, re.M)
        m_cls = re.search(r"^\s+pluginClass:\s*(\S+)", block, re.M)
        m_dart = re.search(r"^\s+dartPluginClass:\s*(\S+)", block, re.M)
        if m_pkg and m_cls:
            android_pkg = m_pkg.group(1).strip("'\"")
            plugin_cls = m_cls.group(1).strip("'\"")
            kt_dir = pkg_dir / "android/src/main/kotlin" / Path(
                *android_pkg.split("."))
            kt_dir.mkdir(parents=True, exist_ok=True)
            (kt_dir / f"{plugin_cls}.kt").write_text(
                f"package {android_pkg}\n\n"
                "import io.flutter.embedding.engine.plugins.FlutterPlugin\n\n"
                f"class {plugin_cls} : FlutterPlugin {{\n"
                "    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {}\n"
                "    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {}\n"
                "}\n",
                encoding="utf-8",
            )
        if m_dart:
            dart_cls = m_dart.group(1).strip("'\"")
            lib_dir = pkg_dir / "lib"
            lib_dir.mkdir(parents=True, exist_ok=True)
            (lib_dir / f"{pkg_name}.dart").write_text(
                f"class {dart_cls} {{\n"
                "  static void registerWith() {}\n"
                "}\n",
                encoding="utf-8",
            )


if __name__ == "__main__":
    main()
