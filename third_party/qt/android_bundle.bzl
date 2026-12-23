"""Android APK macro and auto-discovery rules for Qt 6 apps."""

load("//tools/android:defs.bzl", "android_apk")

def _scale_frame_limit_flag(flag):
    # Fil-C invisicaps and stack metadata roughly double stack frame sizes.
    prefix = "-Wframe-larger-than="
    if flag.startswith(prefix):
        val = flag[len(prefix):]
        if val.isdigit():
            return prefix + str(int(val) * 2)
    return flag

def _scale_per_file_frame_limit(entry):
    pattern, sep, opts = entry.rpartition("@")
    if not sep:
        return entry
    return pattern + sep + ",".join([_scale_frame_limit_flag(o) for o in opts.split(",")])

def _filc_arm64_transition_impl(settings, _attr):
    copt = [_scale_frame_limit_flag(f) for f in settings["//command_line_option:copt"]]
    for flag in ("-O2", "-fno-sanitize=undefined"):
        if flag not in copt:
            copt.append(flag)
    per_file_copt = [
        _scale_per_file_frame_limit(e)
        for e in settings["//command_line_option:per_file_copt"]
    ]
    for flag in (
        "external/boringssl[+~][:/]@-DOPENSSL_NO_ASM",
        "external/ftxui[+~][:/]@-Wno-#warnings",
    ):
        if flag not in per_file_copt:
            per_file_copt.append(flag)
    linkopt = list(settings["//command_line_option:linkopt"])
    for flag in ("-Wl,-z,max-page-size=16384", "-Wl,--strip-all"):
        if flag not in linkopt:
            linkopt.append(flag)
    features = list(settings["//command_line_option:features"])
    if "fully_static_link" not in features:
        features.append("fully_static_link")
    extra_toolchains = list(settings["//command_line_option:extra_toolchains"])
    filc_tc = "@nixpkgs_cc_filc_arm64_toolchain_toolchains//:all"
    if filc_tc not in extra_toolchains:
        extra_toolchains.append(filc_tc)
    return {
        "//command_line_option:copt": copt,
        "//command_line_option:dynamic_mode": "off",
        "//command_line_option:extra_toolchains": extra_toolchains,
        "//command_line_option:features": features,
        "//command_line_option:linkopt": linkopt,
        "//command_line_option:per_file_copt": per_file_copt,
        "//command_line_option:platforms": ["//tools/config:nix-filc-arm64"],
    }

_filc_arm64_transition = transition(
    implementation = _filc_arm64_transition_impl,
    inputs = [
        "//command_line_option:copt",
        "//command_line_option:extra_toolchains",
        "//command_line_option:features",
        "//command_line_option:linkopt",
        "//command_line_option:per_file_copt",
    ],
    outputs = [
        "//command_line_option:copt",
        "//command_line_option:dynamic_mode",
        "//command_line_option:extra_toolchains",
        "//command_line_option:features",
        "//command_line_option:linkopt",
        "//command_line_option:per_file_copt",
        "//command_line_option:platforms",
    ],
)

def _qt_root_from_files(files):
    for f in files:
        idx = f.path.find("/lib/")
        if idx >= 0:
            return f.path[:idx]
        idx = f.path.find("/qml/")
        if idx >= 0:
            return f.path[:idx]
    fail("Could not determine Qt SDK root from input files")

def _qt_android_libs_impl(ctx):
    out_dir = ctx.actions.declare_directory(ctx.label.name)
    qt_root = _qt_root_from_files(ctx.files.qt_lib_files)

    args = ctx.actions.args()
    args.add("--mode", "libs")
    args.add("--bin-dir", ctx.file._bin.path)
    args.add("--qt-root", qt_root)
    args.add("--abi", ctx.attr.abi)
    args.add("--app-lib", ctx.file.app_lib.path)
    args.add("--lib-name", ctx.attr.lib_name)
    args.add("--libcxx-shared", ctx.file.libcxx_shared.path)
    args.add("--out", out_dir.path)
    service_inputs = []
    if ctx.files.service_bin:
        service_file = ctx.files.service_bin[0]
        args.add("--service-bin", service_file.path)
        args.add("--service-name", ctx.attr.service_name)
        service_inputs.append(service_file)
    for src in ctx.files.qml_srcs:
        args.add("--qml-src", src.path)
    for imp in ctx.attr.qml_imports:
        args.add("--qml-import", imp)

    ctx.actions.run(
        executable = ctx.executable._deploy,
        outputs = [out_dir],
        inputs = (
            [ctx.file.app_lib, ctx.file.libcxx_shared, ctx.file._bin] +
            service_inputs +
            ctx.files.qt_lib_files +
            ctx.files.qt_plugin_files +
            ctx.files.qt_qml_files +
            ctx.files.qt_dep_xmls +
            ctx.files.qml_srcs
        ),
        arguments = [args],
        mnemonic = "QtAndroidDeployLibs",
    )
    return [DefaultInfo(files = depset([out_dir]))]

_qt_android_libs = rule(
    implementation = _qt_android_libs_impl,
    attrs = {
        "abi": attr.string(mandatory = True),
        "app_lib": attr.label(allow_single_file = [".so"], mandatory = True),
        "lib_name": attr.string(mandatory = True),
        "libcxx_shared": attr.label(allow_single_file = [".so"], mandatory = True),
        "qml_imports": attr.string_list(),
        "qml_srcs": attr.label_list(allow_files = True),
        "qt_dep_xmls": attr.label(allow_files = True, mandatory = True),
        "qt_lib_files": attr.label(allow_files = True, mandatory = True),
        "qt_plugin_files": attr.label(allow_files = True, mandatory = True),
        "qt_qml_files": attr.label(allow_files = True, mandatory = True),
        "service_bin": attr.label(allow_single_file = True, cfg = _filc_arm64_transition),
        "service_name": attr.string(default = "libtoxservice.so"),
        "_allowlist_function_transition": attr.label(
            default = "@bazel_tools//tools/allowlists/function_transition_allowlist",
        ),
        "_bin": attr.label(default = "@android_sdk//:bin", allow_single_file = True),
        "_deploy": attr.label(default = "//third_party/qt:deploy_android", executable = True, cfg = "exec"),
    },
)

def _qt_android_qml_assets_impl(ctx):
    out_file = ctx.actions.declare_file("android_rcc_bundle.rcc")
    qt_root = _qt_root_from_files(ctx.files.qt_qml_files)

    args = ctx.actions.args()
    args.add("--mode", "qml-assets")
    args.add("--rcc", ctx.executable._rcc.path)
    args.add("--qt-root", qt_root)
    args.add("--abi", "arm64-v8a")
    args.add("--out", out_file.path)
    for src in ctx.files.qml_srcs:
        args.add("--qml-src", src.path)
    for imp in ctx.attr.qml_imports:
        args.add("--qml-import", imp)

    ctx.actions.run(
        executable = ctx.executable._deploy,
        outputs = [out_file],
        inputs = ctx.files.qt_qml_files + ctx.files.qml_srcs,
        tools = [ctx.executable._rcc],
        arguments = [args],
        mnemonic = "QtAndroidDeployQmlAssets",
    )
    return [DefaultInfo(files = depset([out_file]))]

_qt_android_qml_assets = rule(
    implementation = _qt_android_qml_assets_impl,
    attrs = {
        "qml_imports": attr.string_list(),
        "qml_srcs": attr.label_list(allow_files = True),
        "qt_qml_files": attr.label(allow_files = True, mandatory = True),
        "_deploy": attr.label(default = "//third_party/qt:deploy_android", executable = True, cfg = "exec"),
        "_rcc": attr.label(default = "@qt_nix//:rcc", allow_single_file = True, executable = True, cfg = "exec"),
    },
)

def _qt_android_libs_xml_impl(ctx):
    out = ctx.actions.declare_file("values/qt_libs.xml")
    qt_root = _qt_root_from_files(ctx.files.qt_lib_files)

    args = ctx.actions.args()
    args.add("--mode", "libs-xml")
    args.add("--bin-dir", ctx.file._bin.path)
    args.add("--qt-root", qt_root)
    args.add("--abi", ctx.attr.abi)
    args.add("--abis")
    args.add_all(ctx.attr.abis)
    args.add("--app-lib", ctx.file.app_lib.path)
    args.add("--out", out.path)
    for src in ctx.files.qml_srcs:
        args.add("--qml-src", src.path)
    for imp in ctx.attr.qml_imports:
        args.add("--qml-import", imp)

    ctx.actions.run(
        executable = ctx.executable._deploy,
        outputs = [out],
        inputs = (
            [ctx.file.app_lib, ctx.file._bin] +
            ctx.files.qt_lib_files +
            ctx.files.qt_plugin_files +
            ctx.files.qt_qml_files +
            ctx.files.qt_dep_xmls +
            ctx.files.qml_srcs
        ),
        arguments = [args],
        mnemonic = "QtAndroidDeployLibsXml",
    )
    return [DefaultInfo(files = depset([out]))]

_qt_android_libs_xml = rule(
    implementation = _qt_android_libs_xml_impl,
    attrs = {
        "abi": attr.string(mandatory = True),
        "abis": attr.string_list(mandatory = True),
        "app_lib": attr.label(allow_single_file = [".so"], mandatory = True),
        "qml_imports": attr.string_list(),
        "qml_srcs": attr.label_list(allow_files = True),
        "qt_dep_xmls": attr.label(allow_files = True, mandatory = True),
        "qt_lib_files": attr.label(allow_files = True, mandatory = True),
        "qt_plugin_files": attr.label(allow_files = True, mandatory = True),
        "qt_qml_files": attr.label(allow_files = True, mandatory = True),
        "_bin": attr.label(default = "@android_sdk//:bin", allow_single_file = True),
        "_deploy": attr.label(default = "//third_party/qt:deploy_android", executable = True, cfg = "exec"),
    },
)

def qt_android_apk(
        name,
        out,
        app_lib,
        lib_name,
        manifest,
        abis = ["arm64-v8a", "armeabi-v7a"],
        assets = [],
        extra_resources = [],
        java_srcs = [],
        libraries = [],
        no_compress = [],
        proguard_configs = [],
        qml_imports = [],
        qml_srcs = [],
        service_bin = None,
        service_name = "libtoxservice.so",
        tags = [],
        **kwargs):
    """Packages a Qt 6 Android APK, auto-discovering Qt libs, plugins, QML assets, and qt_libs.xml.

    Args:
        name: Name of the android_apk target.
        out: Output APK filename.
        app_lib: The app's shared library (.so) linked against Qt.
        lib_name: Logical Qt app library name (staged as lib<lib_name>_<abi>.so).
        manifest: Path to AndroidManifest.xml.
        abis: Android ABIs to package.
        assets: Additional APK assets besides auto-discovered QML assets.
        extra_resources: Additional resources besides Qt's android_res and qt_libs.xml.
        java_srcs: App Java sources (Qt's Android bindings are added automatically).
        libraries: App AAR/JAR dependencies (Qt's Android JARs are added automatically).
        no_compress: Additional asset extensions stored uncompressed in the APK (rcc is added automatically).
        proguard_configs: Additional ProGuard/R8 keep configs (Qt's Android keep rules are added automatically).
        qml_imports: Optional extra QML module imports not directly in qml_srcs.
        qml_srcs: App QML source files scanned to auto-discover required QML modules/plugins.
        service_bin: Optional Fil-C aarch64 helper binary staged into arm64-v8a as service_name.
        service_name: Filename under lib/arm64-v8a/ for service_bin (default: libtoxservice.so).
        tags: Bazel tags applied to generated targets.
        **kwargs: Additional arguments forwarded to android_apk.
    """
    libs_name = name + "_qt_libs"
    _qt_android_libs(
        name = libs_name,
        abi = select({
            "//tools/config:android-arm64": "arm64-v8a",
            "//tools/config:android-armv7": "armeabi-v7a",
        }),
        app_lib = app_lib,
        lib_name = lib_name,
        libcxx_shared = "//third_party/android:libcxx_shared",
        qml_imports = qml_imports,
        qml_srcs = qml_srcs,
        qt_dep_xmls = select({
            "//tools/config:android-arm64": "@qt_android_arm64//:dep_xmls",
            "//tools/config:android-armv7": "@qt_android_armv7//:dep_xmls",
        }),
        qt_lib_files = select({
            "//tools/config:android-arm64": "@qt_android_arm64//:lib_files",
            "//tools/config:android-armv7": "@qt_android_armv7//:lib_files",
        }),
        qt_plugin_files = select({
            "//tools/config:android-arm64": "@qt_android_arm64//:plugin_files",
            "//tools/config:android-armv7": "@qt_android_armv7//:plugin_files",
        }),
        qt_qml_files = select({
            "//tools/config:android-arm64": "@qt_android_arm64//:qml_files",
            "//tools/config:android-armv7": "@qt_android_armv7//:qml_files",
        }),
        service_bin = select({
            "//tools/config:android-arm64": service_bin,
            "//conditions:default": None,
        }) if service_bin else None,
        service_name = service_name,
        tags = tags,
        target_compatible_with = ["@platforms//os:android"],
    )

    libs_xml_name = name + "_qt_libs_xml"
    _qt_android_libs_xml(
        name = libs_xml_name,
        abi = select({
            "//tools/config:android-arm64": "arm64-v8a",
            "//tools/config:android-armv7": "armeabi-v7a",
        }),
        abis = abis,
        app_lib = app_lib,
        qml_imports = qml_imports,
        qml_srcs = qml_srcs,
        qt_dep_xmls = select({
            "//tools/config:android-arm64": "@qt_android_arm64//:dep_xmls",
            "//tools/config:android-armv7": "@qt_android_armv7//:dep_xmls",
        }),
        qt_lib_files = select({
            "//tools/config:android-arm64": "@qt_android_arm64//:lib_files",
            "//tools/config:android-armv7": "@qt_android_armv7//:lib_files",
        }),
        qt_plugin_files = select({
            "//tools/config:android-arm64": "@qt_android_arm64//:plugin_files",
            "//tools/config:android-armv7": "@qt_android_armv7//:plugin_files",
        }),
        qt_qml_files = select({
            "//tools/config:android-arm64": "@qt_android_arm64//:qml_files",
            "//tools/config:android-armv7": "@qt_android_armv7//:qml_files",
        }),
        tags = tags,
        target_compatible_with = ["@platforms//os:android"],
    )

    all_assets = list(assets)
    if qml_srcs or qml_imports:
        qml_assets_name = name + "_qt_qml_assets"
        _qt_android_qml_assets(
            name = qml_assets_name,
            qml_imports = qml_imports,
            qml_srcs = qml_srcs,
            qt_qml_files = "@qt_android_arm64//:qml_files",
            tags = tags,
            target_compatible_with = ["@platforms//os:android"],
        )
        all_assets.append(":" + qml_assets_name)

    android_apk(
        name = name,
        out = out,
        abis = abis,
        assets = all_assets,
        extra_resources = list(extra_resources) + [
            ":" + libs_xml_name,
            "@qt_android_arm64//:android_res",
        ],
        java_srcs = list(java_srcs) + ["@qt_android_arm64//:android_java_srcs"],
        jvm_target = kwargs.pop("jvm_target", 17),
        libraries = list(libraries) + ["@qt_android_arm64//:android_jars"],
        manifest = manifest,
        native_lib_dirs = [":" + libs_name],
        no_compress = list(no_compress) + ["rcc"],
        proguard_configs = list(proguard_configs) + ["//third_party/qt:android.pro"],
        tags = tags,
        **kwargs,
    )
