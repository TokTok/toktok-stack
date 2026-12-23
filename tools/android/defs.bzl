"""Generic Android APK packaging rules."""

load("@rules_java//java:defs.bzl", "JavaInfo", "java_common")

AarInfo = provider(
    doc = "An imported Android Archive (.aar) file.",
    fields = {"aar": "The .aar File."},
)

AndroidLibraryInfo = provider(
    doc = "Transitive AAR and JAR library files for Android APK packaging.",
    fields = {"files": "depset of .aar, .jar, or library directory Files."},
)

def _aar_import_impl(ctx):
    return [
        DefaultInfo(files = depset([ctx.file.aar])),
        AarInfo(aar = ctx.file.aar),
        java_common.merge([
            dep[JavaInfo]
            for dep in ctx.attr.deps
            if JavaInfo in dep
        ]),
    ]

aar_import = rule(
    doc = "Imports an Android Archive (.aar) for use with android_apk and rules_jvm_external.",
    implementation = _aar_import_impl,
    attrs = {
        "aar": attr.label(
            doc = "The .aar archive file.",
            allow_single_file = [".aar"],
            mandatory = True,
        ),
        "deps": attr.label_list(
            doc = "Transitive library dependencies.",
        ),
        "neverlink": attr.bool(
            doc = "Whether this archive is compile-only and omitted from APKs.",
            default = False,
        ),
        "srcjar": attr.label(
            doc = "Optional sources jar.",
            allow_single_file = [".jar", ".srcjar"],
        ),
    },
    provides = [AarInfo, JavaInfo],
)

def _android_libs_aspect_impl(target, ctx):
    direct = []
    transitive = []
    if not getattr(ctx.rule.attr, "neverlink", False):
        if AarInfo in target:
            direct.append(target[AarInfo].aar)
        elif JavaInfo in target:
            transitive.append(target[JavaInfo].transitive_runtime_jars)
        else:
            direct.extend(target[DefaultInfo].files.to_list())
    for attr_name in ("deps", "runtime_deps", "exports"):
        for dep in getattr(ctx.rule.attr, attr_name, []):
            if AndroidLibraryInfo in dep:
                transitive.append(dep[AndroidLibraryInfo].files)
    return [AndroidLibraryInfo(files = depset(direct, transitive = transitive))]

_android_libs_aspect = aspect(
    implementation = _android_libs_aspect_impl,
    attr_aspects = ["deps", "runtime_deps", "exports"],
)

_ABI_PLATFORMS = {
    "arm64-v8a": "//tools/config:nix-android-arm64",
    "armeabi-v7a": "//tools/config:nix-android-armv7",
}

def _android_split_impl(_settings, attr):
    splits = {}
    for abi in attr.abis:
        if abi not in _ABI_PLATFORMS:
            fail("Unsupported Android ABI %r; expected one of %s" % (abi, sorted(_ABI_PLATFORMS.keys())))
        splits[abi] = {"//command_line_option:platforms": _ABI_PLATFORMS[abi]}
    return splits

android_split = transition(
    implementation = _android_split_impl,
    inputs = [],
    outputs = ["//command_line_option:platforms"],
)

SIGN_LAUNCHER_ATTRS = {
    "_bin": attr.label(default = "@android_sdk//:bin", allow_single_file = True),
    "_sdk": attr.label(default = "@android_sdk//:sdk", allow_single_file = True),
    "_sign_tpl": attr.label(default = "//tools/android:sign.sh.tpl", allow_single_file = True),
}

PACKAGE_ATTRS = {
    "_package": attr.label(default = "//tools/android:package", executable = True, cfg = "exec"),
} | SIGN_LAUNCHER_ATTRS

def write_sign_launcher(ctx, out_apk):
    """Writes an executable launcher script that signs out_apk on `bazel run`.

    Args:
        ctx: Bazel rule ctx including SIGN_LAUNCHER_ATTRS.
        out_apk: Unsigned APK File to sign.

    Returns:
        DefaultInfo providing the unsigned APK as default output and the signer as executable.
    """
    launcher = ctx.actions.declare_file(ctx.label.name + "_sign.sh")
    ctx.actions.expand_template(
        template = ctx.file._sign_tpl,
        output = launcher,
        substitutions = {
            "%{apk}": out_apk.short_path,
            "%{sdk}": ctx.file._sdk.short_path,
            "%{tools}": ctx.file._bin.short_path,
        },
        is_executable = True,
    )
    return DefaultInfo(
        executable = launcher,
        files = depset([out_apk]),
        runfiles = ctx.runfiles(files = [out_apk, ctx.file._sdk, ctx.file._bin]),
    )

def package_apk(ctx, code, store_libs = False):
    """Packs compiled code and the native libraries of each ABI into the unsigned APK ctx.outputs.out.

    Args:
        ctx: Bazel rule ctx including PACKAGE_ATTRS.
        code: Directory with base.apk, and the .dex files and jni libraries to add to it.
        store_libs: Whether the manifest sets extractNativeLibs to false.

    Returns:
        DefaultInfo from write_sign_launcher, and an output group with the code.
    """
    inputs = [ctx.file._bin, ctx.file._sdk, code]
    args = ctx.actions.args()
    args.add_all([
        "--out",
        ctx.outputs.out.path,
        "--sdk",
        ctx.file._sdk.path,
        "--tools",
        ctx.file._bin.path,
        "--code",
        code.path,
    ])
    if store_libs:
        args.add("--store-libs")
    for abi in ctx.attr.abis:
        args.add("--abi", abi)
        for attr_name, flag in (("native_libs", "--lib-file"), ("native_lib_dirs", "--lib-dir")):
            for target in getattr(ctx.split_attr, attr_name, {}).get(abi, []):
                for f in target.files.to_list():
                    inputs.append(f)
                    args.add(flag, "%s=%s" % (abi, f.path))

    ctx.actions.run(
        executable = ctx.executable._package,
        outputs = [ctx.outputs.out],
        inputs = inputs,
        arguments = [args],
        mnemonic = "AndroidPackage",
        progress_message = "Packing %{output}",
    )

    # With --output_groups=code, we can check the code without building the native libraries.
    return [
        write_sign_launcher(ctx, ctx.outputs.out),
        OutputGroupInfo(code = depset([code])),
    ]

def _android_apk_impl(ctx):
    tools = ctx.file._bin
    sdk = ctx.file._sdk

    # R8 needs minutes for this. It only depends on Java/Kotlin, resources, and AAR/JARs.
    code = ctx.actions.declare_directory(ctx.label.name + "/code")
    code_args = ctx.actions.args()
    code_args.add_all([
        "--out",
        code.path,
        "--sdk",
        sdk.path,
        "--tools",
        tools.path,
        "--manifest",
        ctx.file.manifest.path,
        "--min-sdk",
        str(ctx.attr.min_sdk),
        "--jvm-target",
        str(ctx.attr.jvm_target),
    ])
    if ctx.attr.package:
        code_args.add("--package", ctx.attr.package)
    if ctx.attr.target_sdk:
        code_args.add("--target-sdk", str(ctx.attr.target_sdk))
    if ctx.attr.version_code:
        code_args.add("--version-code", str(ctx.attr.version_code))
    if ctx.attr.version_name:
        code_args.add("--version-name", ctx.attr.version_name)

    lib_depsets = [
        lib[AndroidLibraryInfo].files if AndroidLibraryInfo in lib else lib[DefaultInfo].files
        for lib in ctx.attr.libraries
    ]
    kotlinc_inputs = []
    if ctx.files.kotlin_srcs:
        kotlinc_jars = ctx.attr._kotlinc[JavaInfo].compile_jars.to_list()
        kotlin_stdlib_jars = ctx.attr._kotlin_stdlib[JavaInfo].runtime_output_jars
        kotlinc_inputs = kotlinc_jars + ctx.files.kotlin_plugins
        lib_depsets.append(depset(kotlin_stdlib_jars))
        code_args.add("--kotlinc", kotlinc_jars[0].path)
        for plugin in ctx.files.kotlin_plugins:
            code_args.add("--kotlin-plugin", plugin.path)
        for opt in ctx.attr.kotlin_plugin_opts:
            code_args.add("--kotlin-plugin-opt", opt)
        code_args.add_all(ctx.files.kotlin_srcs, before_each = "--kotlin-src")

    all_libs = depset(transitive = lib_depsets).to_list()
    code_inputs = (
        [tools, sdk, ctx.file.manifest] +
        ctx.files.assets +
        all_libs +
        ctx.files.resources +
        ctx.files.extra_resources +
        ctx.files.java_srcs +
        ctx.files.kotlin_srcs +
        ctx.files.proguard_configs +
        kotlinc_inputs
    )

    for asset in ctx.files.assets:
        code_args.add("--asset", asset.path)
    for lib in all_libs:
        code_args.add("--lib", lib.path)
    for res in ctx.files.extra_resources:
        code_args.add("--extra-res", res.path)
    for src in ctx.files.java_srcs:
        code_args.add("--java-src", src.path)
    for pg in ctx.files.proguard_configs:
        code_args.add("--proguard-config", pg.path)
    for pkg in ctx.attr.extra_packages:
        code_args.add("--extra-package", pkg)
    for ext in ctx.attr.no_compress:
        code_args.add("--no-compress", ext)

    ctx.actions.run(
        executable = ctx.executable._build_code,
        outputs = [code],
        inputs = code_inputs,
        arguments = [code_args],
        mnemonic = "AndroidCode",
        progress_message = "Compiling Android code and resources of %{label}",
    )

    return package_apk(ctx, code)

_android_apk = rule(
    doc = "An unsigned Android APK. Running it writes a signed copy.",
    implementation = _android_apk_impl,
    executable = True,
    attrs = {
        "abis": attr.string_list(
            doc = "Android ABIs to package native libraries for.",
            default = ["arm64-v8a"],
        ),
        "assets": attr.label_list(
            doc = "Files packaged into the APK's assets/ directory.",
            allow_files = True,
        ),
        "extra_packages": attr.string_list(
            doc = "Additional Java package names passed to aapt2 --extra-packages.",
        ),
        "extra_resources": attr.label_list(
            doc = "Additional resource files outside the manifest's res/ directory, or directories with the same layout.",
            allow_files = True,
        ),
        "java_srcs": attr.label_list(
            doc = "Java source files compiled into the APK.",
            allow_files = [".java"],
        ),
        "jvm_target": attr.int(
            doc = "JVM bytecode target version for javac and kotlinc.",
            default = 11,
        ),
        "kotlin_plugin_opts": attr.string_list(
            doc = "Compiler plugin options passed as -P <opt> to kotlinc.",
        ),
        "kotlin_plugins": attr.label_list(
            doc = "Kotlin compiler plugin targets or jars passed via -Xplugin.",
            allow_files = [".jar"],
        ),
        "kotlin_srcs": attr.label_list(
            doc = "Kotlin source files compiled into the APK.",
            allow_files = [".kt"],
        ),
        "libraries": attr.label_list(
            doc = "AAR/JAR targets (aar_import, jvm_import, kt_jvm_library) or files/directories linked into the APK.",
            allow_files = True,
            aspects = [_android_libs_aspect],
        ),
        "manifest": attr.label(
            doc = "The app's AndroidManifest.xml, beside its res directory.",
            allow_single_file = [".xml"],
            mandatory = True,
        ),
        "min_sdk": attr.int(
            doc = "Minimum Android API level passed to aapt2 and R8.",
            default = 26,
        ),
        "native_lib_dirs": attr.label_list(
            doc = "Directories containing runtime .so libraries to bundle per ABI.",
            allow_files = True,
            cfg = android_split,
        ),
        "native_libs": attr.label_list(
            doc = "Native .so (or .so.stripped) libraries to bundle per ABI.",
            allow_files = True,
            cfg = android_split,
        ),
        "no_compress": attr.string_list(
            doc = "File extensions stored uncompressed in the APK (passed as aapt2 -0).",
        ),
        "out": attr.output(mandatory = True),
        "package": attr.string(
            doc = "Optional Android package name (injected if omitted from AndroidManifest.xml).",
        ),
        "proguard_configs": attr.label_list(
            doc = "Additional ProGuard/R8 configuration files passed to R8.",
            allow_files = True,
        ),
        "resources": attr.label_list(
            doc = "Files in the app's res/ directory beside AndroidManifest.xml.",
            allow_files = True,
        ),
        "target_sdk": attr.int(
            doc = "Optional targetSdkVersion passed to aapt2 (0 uses the manifest value).",
            default = 0,
        ),
        "version_code": attr.int(
            doc = "Optional versionCode passed to aapt2 (0 uses the manifest value).",
            default = 0,
        ),
        "version_name": attr.string(
            doc = "Optional versionName passed to aapt2.",
        ),
        "_allowlist_function_transition": attr.label(
            default = "@bazel_tools//tools/allowlists/function_transition_allowlist",
        ),
        "_build_code": attr.label(default = "//tools/android:build_code", executable = True, cfg = "exec"),
        "_kotlin_stdlib": attr.label(default = "@rules_kotlin//kotlin/compiler:kotlin-stdlib"),
        "_kotlinc": attr.label(default = "@rules_kotlin//kotlin/compiler:kotlin-compiler"),
    } | PACKAGE_ATTRS,
)

def android_apk(target_compatible_with = None, tags = None, **kwargs):
    """An unsigned Android APK. Only built when targeting Android (--config=android).

    Args:
        target_compatible_with: Additional platform constraints (Android OS is always included).
        tags: Additional tags ("apk" is always included).
        **kwargs: Arguments forwarded to the underlying android_apk rule.
    """
    compat = list(target_compatible_with) if target_compatible_with != None else []
    if "@platforms//os:android" not in compat:
        compat.append("@platforms//os:android")
    apk_tags = list(tags) if tags != None else []
    if "apk" not in apk_tags:
        apk_tags.append("apk")
    _android_apk(
        tags = apk_tags,
        target_compatible_with = compat,
        **kwargs,
    )
