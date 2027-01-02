"""Generic Bazel rules for building offline Flutter Android APKs and Linux desktop apps."""

load("//tools/android:defs.bzl", "PACKAGE_ATTRS", "android_split", "package_apk")

_FLUTTER_TARGET_PLATFORMS = {
    "arm64-v8a": "android-arm64",
    "armeabi-v7a": "android-arm",
}

def _dir_root(files, marker):
    for f in files:
        idx = f.path.find(marker)
        if idx >= 0:
            return f.path[:idx + len(marker) - 1]
    fail("Could not locate %r in input files" % marker)

def _rel_in_owner(f):
    ws = f.owner.workspace_root
    if ws and f.path.startswith(ws + "/"):
        return f.path[len(ws) + 1:]
    pkg = f.owner.package
    if pkg and f.short_path.startswith(pkg + "/"):
        return f.short_path[len(pkg) + 1:]
    return f.short_path

# Directories of the app and of its packages that only the build for a platform reads.
_PLATFORM_DIRS = ["android", "assets", "linux", "shaders"]

def _is_platform_file(f):
    parts = _rel_in_owner(f).split("/")
    if parts[0] == "packages":
        parts = parts[2:]
    return bool(parts) and parts[0] in _PLATFORM_DIRS

def _project_inputs(ctx, args, srcs, generated = None):
    """Adds the arguments for project.py to args, and returns the files that they name."""
    args.add("--tools-env", ctx.file._tools_env)
    args.add("--pub-root", _dir_root(ctx.files.pub_cache, "/out/pub-cache/"))
    if ctx.files.xdg_cache:
        args.add("--xdg-root", _dir_root(ctx.files.xdg_cache, "/out/xdg-cache/"))
    if ctx.files.hook_downloads:
        args.add("--hook-downloads-root", _dir_root(ctx.files.hook_downloads, "/out/hook-downloads/"))
    args.add("--pkg", ctx.label.package)
    args.add_all(srcs, before_each = "--src")
    inputs = srcs + [ctx.file._tools_env] + ctx.files.pub_cache + ctx.files.xdg_cache + ctx.files.hook_downloads
    if generated:
        args.add("--generated", generated.path)
        inputs.append(generated)
    return inputs

def _generate(ctx):
    """Runs the code generators of the app, if it has any. Only they need the headers of the native libraries."""
    if not ctx.file.prepare_script:
        return None
    out = ctx.actions.declare_directory(ctx.label.name + "_generated")
    args = ctx.actions.args()
    args.set_param_file_format("multiline")
    args.use_param_file("@%s")
    inputs = _project_inputs(ctx, args, [f for f in ctx.files.srcs if not _is_platform_file(f)])
    args.add("--out", out.path)
    args.add("--script", ctx.file.prepare_script)
    args.add("--headers-dest", ctx.attr.headers_dest)
    args.add_all(ctx.files.headers, before_each = "--hdr")
    ctx.actions.run(
        executable = ctx.executable._generate,
        inputs = inputs + [ctx.file.prepare_script] + ctx.files.headers,
        outputs = [out],
        arguments = [args],
        mnemonic = "FlutterGenerate",
        progress_message = "Generating Dart code for %{label}",
    )
    return out

def _flutter_android_apk_impl(ctx):
    code = ctx.actions.declare_directory(ctx.label.name + "_code")
    args = ctx.actions.args()
    args.set_param_file_format("multiline")
    args.use_param_file("@%s")
    inputs = _project_inputs(ctx, args, ctx.files.srcs, _generate(ctx))
    args.add("--out", code.path + "/base.apk")
    args.add("--gradle-root", _dir_root(ctx.files.gradle_home, "/out/gradle-home/"))
    args.add("--target-platforms", ",".join([_FLUTTER_TARGET_PLATFORMS[a] for a in ctx.attr.abis]))
    ctx.actions.run(
        executable = ctx.executable._tool,
        inputs = inputs + ctx.files.gradle_home,
        outputs = [code],
        arguments = [args],
        mnemonic = "FlutterAndroidApk",
        progress_message = "Building Flutter Android APK %{label}",
    )

    # Gradle needs minutes for the APK and would only copy the native libraries
    # into it. So we add them afterwards, and a change in them takes seconds.
    return package_apk(ctx, code, store_libs = True)

_flutter_android_apk = rule(
    implementation = _flutter_android_apk_impl,
    executable = True,
    attrs = {
        "abis": attr.string_list(default = ["arm64-v8a", "armeabi-v7a"]),
        "gradle_home": attr.label(mandatory = True, allow_files = True),
        "headers": attr.label_list(allow_files = True),
        "headers_dest": attr.string(default = "include"),
        "hook_downloads": attr.label(mandatory = True, allow_files = True),
        "native_libs": attr.label_list(
            allow_files = True,
            cfg = android_split,
        ),
        "out": attr.output(mandatory = True),
        "prepare_script": attr.label(allow_single_file = [".py"]),
        "pub_cache": attr.label(mandatory = True, allow_files = True),
        "srcs": attr.label_list(mandatory = True, allow_files = True),
        "xdg_cache": attr.label(mandatory = True, allow_files = True),
        "_allowlist_function_transition": attr.label(
            default = "@bazel_tools//tools/allowlists/function_transition_allowlist",
        ),
        "_generate": attr.label(default = "//third_party/flutter:generate", executable = True, cfg = "exec"),
        "_tool": attr.label(default = "//third_party/flutter:build_android", executable = True, cfg = "exec"),
        "_tools_env": attr.label(default = "@flutter_tools//:env.json", allow_single_file = True),
    } | PACKAGE_ATTRS,
)

_DEFAULT_FLUTTER_INCLUDE = [
    "analysis_options.yaml",
    "android/**",
    "assets/**",
    "build.yaml",
    "l10n.yaml",
    "lib/**",
    "packages/**",
    "pubspec.lock",
    "pubspec.yaml",
    "shaders/**",
]

_DEFAULT_FLUTTER_EXCLUDE = [
    "**/.dart_tool/**",
    "**/.gradle/**",
    "**/.idea/**",
    "**/build/**",
    "**/generated/**",
    "**/*.drift.dart",
    "**/*.freezed.dart",
    "**/*.g.dart",
    "**/*.iml",
    "**/*.mocks.dart",
    "**/*.steps.dart",
    "android/app/src/main/jniLibs/**",
    "android/local.properties",
    "packages/*/ios/**",
    "packages/*/linux/**",
    "packages/*/macos/**",
    "packages/*/web/**",
    "packages/*/windows/**",
]

_DEFAULT_FLUTTER_LINUX_INCLUDE = [
    "analysis_options.yaml",
    "assets/**",
    "build.yaml",
    "l10n.yaml",
    "lib/**",
    "linux/**",
    "packages/**",
    "pubspec.lock",
    "pubspec.yaml",
    "shaders/**",
]

_DEFAULT_FLUTTER_LINUX_EXCLUDE = [
    "**/.dart_tool/**",
    "**/.gradle/**",
    "**/.idea/**",
    "**/build/**",
    "**/generated/**",
    "**/*.drift.dart",
    "**/*.freezed.dart",
    "**/*.g.dart",
    "**/*.iml",
    "**/*.mocks.dart",
    "**/*.steps.dart",
    "linux/flutter/ephemeral/**",
    "linux/flutter/generated_plugin_registrant.*",
    "linux/flutter/generated_plugins.cmake",
    "linux/vendored/**",
    "packages/*/android/**",
    "packages/*/darwin/**",
    "packages/*/ios/**",
    "packages/*/macos/**",
    "packages/*/web/**",
    "packages/*/windows/**",
]

def _flutter_linux_app_impl(ctx):
    out_bundle = ctx.actions.declare_directory(ctx.label.name + "_bundle")
    launcher = ctx.actions.declare_file(ctx.label.name)

    args = ctx.actions.args()
    args.set_param_file_format("multiline")
    args.use_param_file("@%s")
    inputs = _project_inputs(ctx, args, ctx.files.srcs, _generate(ctx))
    args.add("--out-bundle", out_bundle.path)
    args.add("--native-libs-dest", ctx.attr.native_libs_dest)
    args.add_all(ctx.files.native_libs, before_each = "--lib")

    extra_dir_files = []
    for target, dest_rel in ctx.attr.extra_dirs.items():
        prefix = dest_rel.rstrip("/")
        for f in target.files.to_list():
            extra_dir_files.append(f)
            args.add("--extra-file", "%s/%s=%s" % (prefix, _rel_in_owner(f), f.path))

    ctx.actions.run(
        executable = ctx.executable._tool,
        inputs = inputs + ctx.files.native_libs + extra_dir_files,
        outputs = [out_bundle],
        arguments = [args],
        mnemonic = "FlutterLinuxApp",
        progress_message = "Building Flutter Linux app %s" % ctx.attr.binary_name,
    )

    bundle_runfile = "%s/%s/%s" % (ctx.workspace_name, out_bundle.short_path, ctx.attr.binary_name)
    ctx.actions.write(
        output = launcher,
        content = "#!/bin/sh\nexec \"${0}.runfiles/%s\" \"$@\"\n" % bundle_runfile,
        is_executable = True,
    )

    return [
        DefaultInfo(
            executable = launcher,
            files = depset([launcher, out_bundle]),
            runfiles = ctx.runfiles(files = [out_bundle]),
        ),
    ]

_flutter_linux_app = rule(
    implementation = _flutter_linux_app_impl,
    executable = True,
    attrs = {
        "binary_name": attr.string(mandatory = True),
        "extra_dirs": attr.label_keyed_string_dict(allow_files = True),
        "headers": attr.label_list(allow_files = True),
        "headers_dest": attr.string(default = "include"),
        "hook_downloads": attr.label(mandatory = True, allow_files = True),
        "native_libs": attr.label_list(allow_files = True),
        "native_libs_dest": attr.string(default = "linux/vendored"),
        "prepare_script": attr.label(allow_single_file = [".py"]),
        "pub_cache": attr.label(mandatory = True, allow_files = True),
        "srcs": attr.label_list(mandatory = True, allow_files = True),
        "xdg_cache": attr.label(mandatory = True, allow_files = True),
        "_generate": attr.label(default = "//third_party/flutter:generate", executable = True, cfg = "exec"),
        "_tool": attr.label(default = "//third_party/flutter:build_linux", executable = True, cfg = "exec"),
        "_tools_env": attr.label(default = "@flutter_linux_tools//:env.json", allow_single_file = True),
    },
)

def flutter_linux_app(
        name,
        deps_repo,
        binary_name,
        srcs = None,
        extra_srcs = [],
        exclude_srcs = [],
        target_compatible_with = None,
        **kwargs):
    """Builds a Linux desktop bundle for a Flutter app using an offline pub cache repo.

    Args:
        name: Name of the target.
        deps_repo: Repository name created by `flutter.app(name = ...)` in MODULE.bazel (e.g. "@btox_deps").
        binary_name: Name of the compiled Linux executable inside the bundle (matches BINARY_NAME in linux/CMakeLists.txt).
        srcs: Explicit source files. When omitted, inferred from standard Flutter Linux conventions.
        extra_srcs: Additional source files appended to the inferred Flutter sources.
        exclude_srcs: Additional glob patterns excluded from the inferred Flutter sources.
        target_compatible_with: Additional platform constraints (Linux on x86_64 is always included).
        **kwargs: Arguments forwarded to the underlying rule (native_libs, native_libs_dest, headers, headers_dest, prepare_script, extra_dirs).
    """
    if srcs == None:
        srcs = native.glob(
            _DEFAULT_FLUTTER_LINUX_INCLUDE,
            allow_empty = True,
            exclude = _DEFAULT_FLUTTER_LINUX_EXCLUDE + list(exclude_srcs),
        ) + list(extra_srcs)
    compat = list(target_compatible_with) if target_compatible_with != None else []

    # Flutter builds Linux apps only for the machine it runs on.
    for constraint in ("@platforms//cpu:x86_64", "@platforms//os:linux"):
        if constraint not in compat:
            compat.append(constraint)
    _flutter_linux_app(
        name = name,
        binary_name = binary_name,
        hook_downloads = deps_repo + "//:hook_downloads",
        pub_cache = deps_repo + "//:pub_cache",
        srcs = srcs,
        target_compatible_with = compat,
        xdg_cache = deps_repo + "//:xdg_cache",
        **kwargs,
    )

def flutter_android_apk(
        name,
        deps_repo,
        srcs = None,
        extra_srcs = [],
        exclude_srcs = [],
        tags = None,
        target_compatible_with = None,
        **kwargs):
    """Builds an Android APK for a Flutter app using an offline pub/Gradle cache repo.

    Args:
        name: Name of the target.
        deps_repo: Repository name created by `flutter.app(name = ...)` in MODULE.bazel (e.g. "@btox_deps").
        srcs: Explicit source files. When omitted, inferred from standard Flutter project conventions.
        extra_srcs: Additional source files appended to the inferred Flutter sources.
        exclude_srcs: Additional glob patterns excluded from the inferred Flutter sources.
        tags: Additional tags ("apk" is always included).
        target_compatible_with: Additional platform constraints (Android OS is always included).
        **kwargs: Arguments forwarded to the underlying rule (out, native_libs, headers, headers_dest, prepare_script, abis).
    """
    if srcs == None:
        srcs = native.glob(
            _DEFAULT_FLUTTER_INCLUDE,
            allow_empty = True,
            exclude = _DEFAULT_FLUTTER_EXCLUDE + list(exclude_srcs),
        ) + list(extra_srcs)
    compat = list(target_compatible_with) if target_compatible_with != None else []
    if "@platforms//os:android" not in compat:
        compat.append("@platforms//os:android")
    apk_tags = list(tags) if tags != None else []
    if "apk" not in apk_tags:
        apk_tags.append("apk")
    _flutter_android_apk(
        name = name,
        gradle_home = deps_repo + "//:gradle_home",
        hook_downloads = deps_repo + "//:hook_downloads",
        pub_cache = deps_repo + "//:pub_cache",
        srcs = srcs,
        tags = apk_tags,
        target_compatible_with = compat,
        xdg_cache = deps_repo + "//:xdg_cache",
        **kwargs,
    )
