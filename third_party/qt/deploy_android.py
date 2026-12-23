#!/usr/bin/env python3
"""Discovers and stages Qt 6 Android runtime libraries, plugins, QML assets, and qt_libs.xml.

Reads DT_NEEDED entries from ELF binaries and Qt's own *-android-dependencies.xml
and qmldir files so apps don't have to hardcode Qt-internal library/plugin lists.
"""
from __future__ import annotations

import argparse
import os
import re
import shutil
import subprocess
import tempfile
import xml.etree.ElementTree as ET
from collections import deque
from pathlib import Path
from xml.sax.saxutils import escape

_QML_IMPORT_RE = re.compile(
    r"^\s*import\s+([A-Za-z_][A-Za-z0-9_]*(?:\.[A-Za-z0-9_]+)*)\b")
_SKIP_PLUGIN_DIRS = frozenset({"plugins/qmltooling", "plugins/qmllint"})
_JAR_STATIC_INIT_CLASSES = {
    "jar/Qt6AndroidNetwork.jar":
    "org.qtproject.qt.android.network.QtNetwork",
    "jar/Qt6AndroidNetworkInformationBackend.jar":
    ("org.qtproject.qt.android.networkinformation.QtAndroidNetworkInformation"
     ),
}


def readelf_needed(path: Path, readelf: str = "readelf") -> list[str]:
    out = subprocess.check_output([readelf, "-dW", str(path)], text=True)
    needed: list[str] = []
    for line in out.splitlines():
        if "(NEEDED)" in line and "[" in line and "]" in line:
            needed.append(line.split("[", 1)[1].split("]", 1)[0])
    return needed


def scan_qml_imports(qml_file: Path) -> list[str]:
    imports: list[str] = []
    for line in qml_file.read_text(encoding="utf-8",
                                   errors="ignore").splitlines():
        m = _QML_IMPORT_RE.match(line)
        if m:
            imports.append(m.group(1))
    return imports


def discover_qml(
    qml_root: Path,
    qml_srcs: list[Path],
    explicit_imports: list[str],
    abi: str,
) -> tuple[list[Path], list[Path]]:
    """Returns (qml_asset_relpaths, qml_plugin_so_paths) discovered via BFS."""
    queue: deque[str] = deque(explicit_imports)
    for src in qml_srcs:
        queue.extend(scan_qml_imports(src))

    visited: set[str] = set()
    plugin_paths: list[Path] = []
    seen_plugins: set[Path] = set()
    asset_files: list[Path] = []

    explicit_set = set(explicit_imports)
    for src in qml_srcs:
        explicit_set.update(scan_qml_imports(src))

    while queue:
        mod = queue.popleft()
        if mod in visited:
            continue
        mod_dir = qml_root / Path(*mod.split("."))
        qmldir = mod_dir / "qmldir"
        if not qmldir.is_file():
            continue
        visited.add(mod)

        for entry in sorted(mod_dir.rglob("*")):
            if not entry.is_file():
                continue
            rel_to_mod = entry.relative_to(mod_dir)
            # Don't descend into sibling child modules (those have their own qmldir).
            if (len(rel_to_mod.parts) > 1
                    and (mod_dir / rel_to_mod.parts[0] / "qmldir").is_file()):
                continue
            # Skip Qt Quick Controls +Style file-selector overrides (e.g. +Fusion, +Imagine,
            # +Universal) unless the app actually imports that style.
            style_parts = [
                p[1:] for p in rel_to_mod.parts[:-1] if p.startswith("+")
            ]
            if any(f"QtQuick.Controls.{s}" not in explicit_set
                   for s in style_parts):
                continue
            if entry.name == "qmldir" or entry.suffix in (".qml", ".js"):
                asset_files.append(entry)
                if entry.suffix == ".qml":
                    for imp in scan_qml_imports(entry):
                        if imp not in visited:
                            queue.append(imp)

        for raw in qmldir.read_text(encoding="utf-8",
                                    errors="ignore").splitlines():
            parts = raw.strip().split()
            if not parts:
                continue
            if parts[0] == "depends" and len(parts) >= 2:
                queue.append(parts[1])
            elif parts[0] == "import" and len(
                    parts) >= 2 and parts[1] != "QML":
                queue.append(parts[1])
            elif parts[:2] == ["default", "import"] and len(parts) >= 3:
                queue.append(parts[2])
            elif parts[0] == "plugin" and len(parts) >= 2:
                so = mod_dir / f"lib{parts[1]}_{abi}.so"
                if so.is_file() and so not in seen_plugins:
                    seen_plugins.add(so)
                    plugin_paths.append(so)
            elif parts[:2] == ["optional", "plugin"] and len(parts) >= 3:
                so = mod_dir / f"lib{parts[2]}_{abi}.so"
                if so.is_file() and so not in seen_plugins:
                    seen_plugins.add(so)
                    plugin_paths.append(so)

    return asset_files, plugin_paths


def discover_qt_closure(
    qt_root: Path,
    app_lib: Path,
    qml_plugins: list[Path],
    abi: str,
    readelf: str = "readelf",
) -> tuple[list[str], list[Path], list[str], list[str]]:
    """Returns (topo_qt_lib_stems, all_so_paths, load_local_stems, static_init_classes)."""
    lib_dir = qt_root / "lib"
    available_libs = {p.name: p for p in lib_dir.glob(f"lib*_{abi}.so")}

    queue: deque[Path] = deque([app_lib, *qml_plugins])
    visited_so: set[Path] = set()
    needed_map: dict[str, list[str]] = {}
    discovered_qt_libs: dict[str, Path] = {}
    discovered_plugins: dict[str, Path] = {}
    load_local_stems: list[str] = []
    static_init_classes: list[str] = []
    seen_xmls: set[str] = set()

    for p in qml_plugins:
        discovered_plugins[p.name] = p

    def process_xml(stem: str) -> None:
        if stem in seen_xmls:
            return
        seen_xmls.add(stem)
        xml_path = lib_dir / f"{stem}_{abi}-android-dependencies.xml"
        if not xml_path.is_file():
            return
        root = ET.parse(xml_path).getroot()
        for elem in root.iter():
            if elem.tag == "lib":
                rel = elem.attrib.get("file", "")
                if rel:
                    p = qt_root / rel
                    if p.is_file():
                        discovered_plugins[p.name] = p
                        if p not in visited_so:
                            queue.append(p)
                        pstem = p.name.removeprefix("lib").removesuffix(
                            f"_{abi}.so")
                        if pstem not in load_local_stems:
                            load_local_stems.append(pstem)
            elif elem.tag == "bundled" and elem.attrib.get(
                    "type") == "plugin_dir":
                rel = elem.attrib.get("file", "")
                if not rel or rel in _SKIP_PLUGIN_DIRS:
                    continue
                pdir = qt_root / rel
                if pdir.is_dir():
                    for p in sorted(pdir.glob(f"lib*_{abi}.so")):
                        discovered_plugins[p.name] = p
                        if p not in visited_so:
                            queue.append(p)
            elif elem.tag == "jar":
                jar_rel = elem.attrib.get("file", "")
                cls = _JAR_STATIC_INIT_CLASSES.get(jar_rel)
                if cls and cls not in static_init_classes:
                    static_init_classes.append(cls)

    while queue:
        so = queue.popleft()
        if so in visited_so:
            continue
        visited_so.add(so)
        needed = readelf_needed(so, readelf)
        if so.name in available_libs:
            stem = so.name.removeprefix("lib").removesuffix(f"_{abi}.so")
            discovered_qt_libs[stem] = so
            needed_map[stem] = [
                n.removeprefix("lib").removesuffix(f"_{abi}.so")
                for n in needed if n in available_libs
            ]
            process_xml(stem)
        for dep_name in needed:
            dep_path = available_libs.get(dep_name)
            if dep_path and dep_path not in visited_so:
                queue.append(dep_path)

    # Topological sort: dependencies before dependents for QtLoader.
    ordered_stems: list[str] = []
    state: dict[str, int] = {}

    def visit(stem: str) -> None:
        if state.get(stem, 0) != 0:
            return
        state[stem] = 1
        for dep in sorted(needed_map.get(stem, [])):
            if dep in discovered_qt_libs:
                visit(dep)
        state[stem] = 2
        ordered_stems.append(stem)

    for stem in sorted(discovered_qt_libs):
        visit(stem)

    all_so = [discovered_qt_libs[s] for s in ordered_stems
              ] + [discovered_plugins[k] for k in sorted(discovered_plugins)]
    return ordered_stems, all_so, load_local_stems, static_init_classes


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--mode",
                        choices=["libs", "qml-assets", "libs-xml"],
                        required=True)
    parser.add_argument("--bin-dir", type=Path)
    parser.add_argument("--rcc", type=Path)
    parser.add_argument("--qt-root", type=Path, required=True)
    parser.add_argument("--abi", required=True)
    parser.add_argument("--abis", nargs="*", default=[])
    parser.add_argument("--app-lib", type=Path)
    parser.add_argument("--lib-name", default="")
    parser.add_argument("--libcxx-shared", type=Path)
    parser.add_argument("--service-bin", type=Path)
    parser.add_argument("--service-name", default="libtoxservice.so")
    parser.add_argument("--qml-src", action="append", type=Path, default=[])
    parser.add_argument("--qml-import", action="append", default=[])
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args()

    qml_root = args.qt_root / "qml"
    qml_assets: list[Path] = []
    qml_plugins: list[Path] = []
    if args.qml_src or args.qml_import:
        qml_assets, qml_plugins = discover_qml(qml_root, args.qml_src,
                                               args.qml_import, args.abi)

    if args.mode == "qml-assets":
        if args.rcc is None:
            parser.error("--rcc is required for --mode qml-assets")
        args.out.parent.mkdir(parents=True, exist_ok=True)
        with tempfile.TemporaryDirectory() as tmp:
            stage = Path(tmp)
            rel_paths: list[str] = []
            for src in sorted(qml_assets):
                rel = src.relative_to(args.qt_root)
                dst = stage / rel
                dst.parent.mkdir(parents=True, exist_ok=True)
                shutil.copyfile(src, dst)
                rel_paths.append(rel.as_posix())
            file_elems = "\n".join(f"        <file>{escape(p)}</file>"
                                   for p in rel_paths)
            qrc = stage / "android_rcc_bundle.qrc"
            qrc.write_text(
                f'<RCC>\n    <qresource prefix="/android_rcc_bundle">\n'
                f"{file_elems}\n    </qresource>\n</RCC>\n",
                encoding="utf-8",
            )
            subprocess.check_call(
                [
                    str(args.rcc.resolve()),
                    "--no-zstd",
                    "--binary",
                    "-o",
                    str(args.out.resolve()),
                    str(qrc),
                ],
                cwd=stage,
            )
        return

    if args.app_lib is None:
        parser.error(f"--app-lib is required for --mode {args.mode}")
    readelf = str(
        (args.bin_dir / "readelf").resolve()) if args.bin_dir else "readelf"
    ordered_stems, all_so, load_local_stems, static_init_classes = discover_qt_closure(
        args.qt_root, args.app_lib, qml_plugins, args.abi, readelf=readelf)

    if args.mode == "libs":
        if args.libcxx_shared is None:
            parser.error("--libcxx-shared is required for --mode libs")
        args.out.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(args.app_lib,
                        args.out / f"lib{args.lib_name}_{args.abi}.so")
        shutil.copyfile(args.libcxx_shared, args.out / "libc++_shared.so")
        for so in all_so:
            shutil.copyfile(so, args.out / so.name)
        if args.service_bin is not None:
            shutil.copyfile(args.service_bin, args.out / args.service_name)
        return

    # mode == "libs-xml"
    qt_lib_items = []
    local_lib_items = []
    for abi in args.abis:
        qt_lib_items.append(f"        <item>{abi};c++_shared</item>")
        for stem in ordered_stems:
            qt_lib_items.append(f"        <item>{abi};{stem}_{abi}</item>")
        for local in load_local_stems:
            local_lib_items.append(
                f"        <item>{abi};lib{local}_{abi}.so</item>")

    content = f"""<?xml version='1.0' encoding='utf-8'?>
<resources>
    <array name="bundled_libs">
    </array>
    <array name="qt_libs">
{os.linesep.join(qt_lib_items)}
    </array>
    <array name="load_local_libs">
{os.linesep.join(local_lib_items)}
    </array>
    <string translatable="false" name="use_local_qt_libs">1</string>
    <string translatable="false" name="bundle_local_qt_libs">1</string>
    <string translatable="false" name="system_libs_prefix"></string>
    <string translatable="false" name="static_init_classes">{":".join(static_init_classes)}</string>
    <string name="fatal_error_msg">Your application encountered a fatal error and cannot continue.</string>
</resources>
"""
    args.out.parent.mkdir(parents=True, exist_ok=True)
    args.out.write_text(content, encoding="utf-8")


if __name__ == "__main__":
    main()
