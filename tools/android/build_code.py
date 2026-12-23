#!/usr/bin/env python3
"""Compiles an Android app's resources, Java/Kotlin sources, and AAR/JARs into base.apk + classes*.dex."""
from __future__ import annotations

import argparse
import html
import os
import re
import shutil
import subprocess
import tempfile
import zipfile
from pathlib import Path

PACKAGE_RE = re.compile(r'package="([^"]*)"')


def _xml_attr(val: object) -> str:
    return html.escape(str(val), quote=True)


def make_writable(path: Path) -> None:
    if path.is_file():
        os.chmod(path, 0o644)
        return
    for walk_root, _dirs, files in os.walk(path):
        os.chmod(walk_root, 0o755)
        for name in files:
            os.chmod(os.path.join(walk_root, name), 0o644)


def copy_entry(src: Path, dst: Path) -> None:
    resolved = src.resolve()
    if resolved.is_dir():
        shutil.copytree(resolved, dst, symlinks=False, dirs_exist_ok=True)
    else:
        dst.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(resolved, dst)


def first_child(parent: Path, pattern: str = "*") -> Path:
    matches = sorted(parent.glob(pattern))
    if not matches:
        raise SystemExit(f"Expected at least one match for {parent / pattern}")
    return matches[0]


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--sdk", type=Path, required=True)
    parser.add_argument("--tools", type=Path, required=True)
    parser.add_argument("--manifest", type=Path, required=True)
    parser.add_argument("--min-sdk", default="26")
    parser.add_argument("--jvm-target", default="11")
    parser.add_argument("--package", dest="manifest_package", default="")
    parser.add_argument("--target-sdk", default="")
    parser.add_argument("--version-code", default="")
    parser.add_argument("--version-name", default="")
    parser.add_argument("--asset", action="append", default=[], type=Path)
    parser.add_argument("--lib", action="append", default=[], type=Path)
    parser.add_argument("--extra-res", action="append", default=[], type=Path)
    parser.add_argument("--java-src", action="append", default=[], type=Path)
    parser.add_argument("--kotlinc", type=Path, default=None)
    parser.add_argument("--kotlin-plugin",
                        action="append",
                        default=[],
                        type=Path)
    parser.add_argument("--kotlin-plugin-opt", action="append", default=[])
    parser.add_argument("--kotlin-src", action="append", default=[], type=Path)
    parser.add_argument("--proguard-config",
                        action="append",
                        default=[],
                        type=Path)
    parser.add_argument("--extra-package", action="append", default=[])
    parser.add_argument("--no-compress", action="append", default=[])
    args = parser.parse_args()

    args.out.mkdir(parents=True, exist_ok=True)
    out = args.out.resolve()
    sdk = args.sdk.resolve()
    tools_bin = args.tools.resolve()
    manifest = args.manifest.resolve()
    app_dir = manifest.parent

    assets = [p.resolve() for p in args.asset]
    libs = [p.resolve() for p in args.lib]
    # Keep symlink paths intact so aapt2 sees the resource type directory
    # (e.g. mipmap-anydpi-v26/ic_launcher.xml).
    extra_res = [Path(os.path.abspath(p)) for p in args.extra_res]
    java_srcs = [p.resolve() for p in args.java_src]
    kotlinc_jar = args.kotlinc.resolve() if args.kotlinc else None
    kotlin_plugins = [p.resolve() for p in args.kotlin_plugin]
    kotlin_srcs = [p.resolve() for p in args.kotlin_src]
    proguard_configs = [p.resolve() for p in args.proguard_config]
    packages = list(args.extra_package)

    build_tools = first_child(sdk / "build-tools")
    platform = first_child(sdk / "platforms")
    cmdline_tools = first_child(sdk / "cmdline-tools")
    aapt2 = build_tools / "aapt2"
    android_jar = platform / "android.jar"
    compile_sdk = platform.name.removeprefix("android-").split(".", 1)[0]

    env = os.environ.copy()
    env["PATH"] = (
        f"{tools_bin}:{env.get('PATH', '')}:/bin:/usr/bin:/run/current-system/sw/bin"
    )

    with tempfile.TemporaryDirectory() as tmp:
        work = Path(tmp)
        env["HOME"] = str(work)
        app = work / "app"
        app.mkdir()

        manifest_dst = app / "AndroidManifest.xml"
        shutil.copyfile(manifest, manifest_dst)
        make_writable(manifest_dst)

        res_src = app_dir / "res"
        if res_src.is_dir():
            shutil.copytree(res_src, app / "res", symlinks=False)
            make_writable(app / "res")

        if assets:
            assets_dir = app / "assets"
            assets_dir.mkdir(exist_ok=True)
            for asset in assets:
                copy_entry(asset, assets_dir / asset.name)

        print("=== Step 1: Unpack libraries ===", flush=True)
        libs_dir = app / "libs"
        jars_dir = app / "jars"
        libs_dir.mkdir()
        jars_dir.mkdir()
        counter = 0

        def unpack_lib(f: Path) -> None:
            nonlocal counter
            counter += 1
            lib_id = f"{counter:04d}"
            if f.suffix == ".jar":
                dst_jar = jars_dir / f"{lib_id}.jar"
                shutil.copyfile(f, dst_jar)
                # Jars with R8-specific rules also ship ProGuard-only copies that
                # R8 ignores as rules and warns on when two jars share a name.
                with zipfile.ZipFile(dst_jar) as zf:
                    has_r8 = any(
                        n.startswith("META-INF/com.android.tools/r8")
                        for n in zf.namelist())
                if has_r8:
                    tmp_jar = jars_dir / f"{lib_id}.tmp.jar"
                    with zipfile.ZipFile(dst_jar, "r") as zin, zipfile.ZipFile(
                            tmp_jar, "w") as zout:
                        for info in zin.infolist():
                            if info.filename.startswith((
                                    "META-INF/com.android.tools/proguard/",
                                    "META-INF/proguard/",
                            )):
                                continue
                            zout.writestr(info, zin.read(info.filename))
                    tmp_jar.replace(dst_jar)
            elif f.suffix == ".aar":
                dest = libs_dir / lib_id
                with zipfile.ZipFile(f) as zf:
                    zf.extractall(dest)
                classes_jar = dest / "classes.jar"
                if classes_jar.is_file():
                    shutil.copyfile(classes_jar, jars_dir / f"{lib_id}.jar")
                for sub_jar in sorted((dest / "libs").glob("*.jar")):
                    if sub_jar.is_file():
                        shutil.copyfile(sub_jar,
                                        jars_dir / f"{lib_id}-{sub_jar.name}")
                aar_res = dest / "res"
                if aar_res.is_dir() and any(aar_res.iterdir()):
                    subprocess.check_call(
                        [
                            str(aapt2),
                            "compile",
                            "--dir",
                            str(aar_res),
                            "-o",
                            str(dest / "res.zip"),
                        ],
                        cwd=app,
                        env=env,
                    )
                    aar_manifest = dest / "AndroidManifest.xml"
                    if aar_manifest.is_file():
                        match = PACKAGE_RE.search(
                            aar_manifest.read_text(encoding="utf-8"))
                        if match and match.group(1):
                            packages.append(match.group(1))
                aar_jni = dest / "jni"
                if aar_jni.is_dir() and any(aar_jni.iterdir()):
                    shutil.copytree(aar_jni,
                                    app / "aar_jni",
                                    symlinks=False,
                                    dirs_exist_ok=True)
                aar_assets = dest / "assets"
                if aar_assets.is_dir() and any(aar_assets.iterdir()):
                    shutil.copytree(aar_assets,
                                    app / "assets",
                                    symlinks=False,
                                    dirs_exist_ok=True)

        for entry in libs:
            if entry.is_dir():
                for child in sorted(entry.iterdir()):
                    if child.exists():
                        unpack_lib(child)
            else:
                unpack_lib(entry)

        jar_files = sorted(p for p in jars_dir.glob("*.jar") if p.is_file())
        classpath = ":".join([str(android_jar)] + [str(j) for j in jar_files])

        lib_manifests = sorted(p
                               for p in libs_dir.glob("*/AndroidManifest.xml")
                               if p.is_file())
        merger_args = [
            "--main",
            "AndroidManifest.xml",
            "--lenientUsesSdkInManifestHandling",
            "--remove-tools-declarations",
            "--log",
            "WARNING",
            "--property",
            f"MIN_SDK_VERSION={args.min_sdk}",
        ]
        if args.manifest_package:
            merger_args += ["--property", f"PACKAGE={args.manifest_package}"]
        if args.target_sdk:
            merger_args += [
                "--property", f"TARGET_SDK_VERSION={args.target_sdk}"
            ]
        if args.version_code:
            merger_args += ["--property", f"VERSION_CODE={args.version_code}"]
        if args.version_name:
            merger_args += ["--property", f"VERSION_NAME={args.version_name}"]

        merger_cp = cmdline_tools / "lib/lint-classpath.jar"
        subprocess.check_call(
            [
                "java",
                "-cp",
                str(merger_cp),
                "com.android.manifmerger.Merger",
                *merger_args,
                "--out",
                "AndroidManifest.lint.xml",
            ],
            cwd=app,
            env=env,
        )
        if lib_manifests:
            subprocess.check_call(
                [
                    "java",
                    "-cp",
                    str(merger_cp),
                    "com.android.manifmerger.Merger",
                    *merger_args,
                    "--libs",
                    ":".join(str(m) for m in lib_manifests),
                    "--out",
                    "AndroidManifest.merged.xml",
                ],
                cwd=app,
                env=env,
            )
            (app / "AndroidManifest.merged.xml").replace(manifest_dst)
        else:
            shutil.copyfile(app / "AndroidManifest.lint.xml", manifest_dst)

        print("=== Step 2: Compile resources with aapt2 ===", flush=True)
        compiled_res = app / "compiled_res"
        compiled_res.mkdir()
        if (app / "res").is_dir():
            subprocess.check_call(
                [
                    str(aapt2), "compile", "--dir", "res", "-o",
                    str(compiled_res)
                ],
                cwd=app,
                env=env,
            )
        for res_file in extra_res:
            source = ["--dir"] if res_file.is_dir() else []
            subprocess.check_call(
                [
                    str(aapt2),
                    "compile",
                    *source,
                    str(res_file),
                    "-o",
                    str(compiled_res),
                ],
                cwd=app,
                env=env,
            )

        print("=== Step 3: Link resources with aapt2 ===", flush=True)
        gen_dir = app / "gen"
        gen_dir.mkdir()
        link_args = [
            # Allow `adb shell run-as` to read the data of the app.
            "--debug-mode",
            "-I",
            str(android_jar),
            "--manifest",
            "AndroidManifest.xml",
            "--java",
            "gen",
            "--proguard",
            "resource-keep.pro",
        ]
        if args.manifest_package:
            link_args += ["--rename-manifest-package", args.manifest_package]
        link_args += ["--min-sdk-version", args.min_sdk]
        if args.target_sdk:
            link_args += ["--target-sdk-version", args.target_sdk]
        if args.version_code:
            link_args += ["--version-code", args.version_code]
        if args.version_name:
            link_args += ["--version-name", args.version_name]
        if (app / "assets").is_dir():
            link_args += ["-A", "assets"]
        for ext in args.no_compress:
            link_args += ["-0", ext]
        if packages:
            link_args += ["--extra-packages", ":".join(packages)]
        link_args += ["--auto-add-overlay", "-o", "base.apk"]

        overlays = sorted(libs_dir.glob("*/res.zip")) + sorted(
            compiled_res.glob("*.flat"))
        for idx, res_item in enumerate(p for p in overlays if p.is_file()):
            if idx == 0:
                link_args.append(str(res_item))
            else:
                link_args += ["-R", str(res_item)]
        subprocess.check_call([str(aapt2), "link", *link_args],
                              cwd=app,
                              env=env)

        print("=== Step 4: Compile Kotlin and Java sources ===", flush=True)
        classes_dir = app / "classes"
        classes_dir.mkdir()
        all_java = sorted(gen_dir.rglob("*.java")) + java_srcs

        if kotlin_srcs:
            if kotlinc_jar is None:
                raise SystemExit(
                    "--kotlinc is required when --kotlin-src is given")
            kt_args_file = work / "kt_args"
            kt_args_file.write_text(
                "\n".join(str(p) for p in kotlin_srcs + all_java) + "\n",
                encoding="utf-8",
            )
            kt_cmd = [
                "java",
                "-Xmx1g",
                "-cp",
                str(kotlinc_jar),
                "org.jetbrains.kotlin.cli.jvm.K2JVMCompiler",
                "-no-stdlib",
                "-jvm-target",
                args.jvm_target,
                "-classpath",
                classpath,
                "-d",
                "classes",
            ]
            for plugin in kotlin_plugins:
                kt_cmd.append(f"-Xplugin={plugin}")
            for opt in args.kotlin_plugin_opt:
                kt_cmd += ["-P", opt]
            kt_cmd.append(f"@{kt_args_file}")
            subprocess.check_call(kt_cmd, cwd=app, env=env)

        if all_java:
            java_args_file = work / "java_args"
            java_args_file.write_text(
                "\n".join(str(p) for p in all_java) + "\n",
                encoding="utf-8",
            )
            subprocess.check_call(
                [
                    "javac",
                    "--release",
                    args.jvm_target,
                    "-encoding",
                    "UTF-8",
                    "-classpath",
                    f"{classpath}:classes",
                    "-d",
                    "classes",
                    f"@{java_args_file}",
                ],
                cwd=app,
                env=env,
            )

        if all_java or kotlin_srcs:
            print("=== Step 5: Check the APIs the code calls ===", flush=True)
            lint_lines = [
                "<project>",
                f'  <sdk dir="{_xml_attr(sdk)}" />',
                f'  <root dir="{_xml_attr(app)}" />',
                ('  <module name="app" android="true" library="false"'
                 f' compile-sdk-version="{_xml_attr(compile_sdk)}">'),
                '    <manifest file="AndroidManifest.lint.xml" />',
                *[
                    f'    <src file="{_xml_attr(src)}" />'
                    for src in all_java + kotlin_srcs
                ],
                f'    <classpath jar="{_xml_attr(android_jar)}" />',
                *[
                    f'    <classpath jar="{_xml_attr(jar)}" />'
                    for jar in jar_files
                ],
                "  </module>",
                "</project>\n",
            ]
            (app / "lint-project.xml").write_text("\n".join(lint_lines),
                                                  encoding="utf-8")

            lint_env = env.copy()
            lint_env["ANDROID_HOME"] = str(sdk)
            lint_env["JAVA_TOOL_OPTIONS"] = (
                f"-Duser.home={work} -Didea.max.intellisense.filesize=8192")
            subprocess.check_call(
                [
                    str(cmdline_tools / "bin/lint"),
                    "--project",
                    "lint-project.xml",
                    "--sdk-home",
                    str(sdk),
                    "--check",
                    "NewApi",
                    "--exitcode",
                    "--text",
                    "stdout",
                ],
                cwd=app,
                env=lint_env,
            )

        print("=== Step 6: Convert to DEX ===", flush=True)
        dex_out = app / "dex_out"
        dex_out.mkdir()
        class_files = sorted(classes_dir.rglob("*.class"))
        r8_inputs = [str(c) for c in class_files] + [str(j) for j in jar_files]

        if r8_inputs:
            # R8 drops library code the app doesn't use. Native code calls our
            # classes, which R8 can't see.
            class_pkgs = sorted({
                ".".join(c.relative_to(classes_dir).parent.parts)
                for c in class_files if c.relative_to(classes_dir).parent.parts
            })
            keep_lines = [
                f"-keep class {pkg}.* {{ *; }}" for pkg in class_pkgs
            ]
            keep_lines += [
                "-dontobfuscate",
                "-keepclassmembers class * implements android.os.Parcelable { public static final ** CREATOR; }",
            ]
            res_keep = app / "resource-keep.pro"
            if res_keep.is_file():
                keep_lines.append(res_keep.read_text(encoding="utf-8"))
            keep_lines += [
                "-dontwarn org.jetbrains.annotations.**",
                "-dontwarn com.google.common.util.concurrent.ListenableFuture",
                "-dontwarn androidx.window.extensions.**",
                "-dontwarn androidx.window.sidecar.**",
            ]
            for pg in sorted(libs_dir.glob("*/proguard.txt")):
                if pg.is_file():
                    keep_lines.append(pg.read_text(encoding="utf-8"))
            for pg_conf in proguard_configs:
                keep_lines.append(pg_conf.read_text(encoding="utf-8"))
            (app / "keep.pro").write_text("\n".join(keep_lines) + "\n",
                                          encoding="utf-8")

            r8_env = env.copy()
            r8_env["R8_OPTS"] = "-Xmx1g"
            subprocess.check_call(
                [
                    str(cmdline_tools / "bin/r8"),
                    "--release",
                    "--min-api",
                    args.min_sdk,
                    "--lib",
                    str(android_jar),
                    "--pg-conf",
                    "keep.pro",
                    "--output",
                    "dex_out",
                    *r8_inputs,
                ],
                cwd=app,
                env=r8_env,
            )

        shutil.copyfile(app / "base.apk", out / "base.apk")
        for dex in sorted(dex_out.glob("*.dex")):
            if dex.is_file():
                shutil.copyfile(dex, out / dex.name)
        if (app / "aar_jni").is_dir():
            shutil.copytree(app / "aar_jni",
                            out / "jni",
                            symlinks=False,
                            dirs_exist_ok=True)


if __name__ == "__main__":
    main()
