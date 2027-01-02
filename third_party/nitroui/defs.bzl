"""Generic Bazel rules and macros for NitroUI Android and Linux desktop apps."""

load("@rules_cc//cc:defs.bzl", "CcInfo", "cc_common")
load("@rules_cc//cc:find_cc_toolchain.bzl", "find_cc_toolchain")
load("//tools/android:defs.bzl", "android_apk")

_DEFAULT_CLIENT_INCLUDE = [
    "Modules/**",
    "android/nitro-ui.json",
    "android/node-addons.cmake",
    "app.json",
    "bun.lock",
    "package.json",
    "patches/**",
    "src/**",
    "tsconfig.json",
]

_DEFAULT_CLIENT_EXCLUDE = [
    "**/.gradle/**",
    "**/build/**",
    "**/nitrogen/generated/**",
    "**/node_modules/**",
]

_DEFAULT_KOTLIN_INCLUDE = [
    "Modules/*/android/src/main/java/**/*.kt",
    "android/app/src/main/java/**/*.kt",
]

_NITROUI_LIBRARIES = [
    "@nitroui_android_maven//:androidx_activity_activity",
    "@nitroui_android_maven//:androidx_annotation_annotation",
    "@nitroui_android_maven//:androidx_appcompat_appcompat",
    "@nitroui_android_maven//:androidx_core_core_splashscreen",
    "@nitroui_android_maven//:androidx_dynamicanimation_dynamicanimation",
    "@nitroui_android_maven//:androidx_exifinterface_exifinterface",
    "@nitroui_android_maven//:androidx_fragment_fragment_ktx",
    "@nitroui_android_maven//:androidx_lifecycle_lifecycle_process",
    "@nitroui_android_maven//:androidx_recyclerview_recyclerview",
    "@nitroui_android_maven//:androidx_swiperefreshlayout_swiperefreshlayout",
    "@nitroui_android_maven//:androidx_transition_transition",
    "@nitroui_android_maven//:com_facebook_fbjni_fbjni",
    "@nitroui_android_maven//:com_facebook_soloader_nativeloader",
    "@nitroui_android_maven//:com_facebook_yoga_proguard_annotations",
    "@nitroui_android_maven//:com_google_android_material_material",
    "@nitroui_android_maven//:com_tencent_mmkv_shared",
    "@nitroui_android_maven//:org_chromium_net_cronet_embedded",
    "@nitroui_android_maven//:org_jetbrains_kotlinx_kotlinx_coroutines_android",
    "@nitroui_android_maven//:org_jetbrains_kotlinx_kotlinx_serialization_json",
]

def _nitroui_bundle_impl(ctx):
    main_js = ctx.actions.declare_file("assets/main.js")
    kotlin = ctx.actions.declare_directory(ctx.label.name + "_kotlin")
    res = ctx.actions.declare_directory(ctx.label.name + "_res")
    if not ctx.files.root_node_modules:
        fail("root_node_modules filegroup is empty for %s" % ctx.label)
    nm_root = ctx.files.root_node_modules[0].path.split("/node_modules/", 1)[0]

    args = ctx.actions.args()
    args.add("--bun", ctx.file._bun.path)
    args.add("--nm-root", nm_root)
    args.add("--root-pkg", ctx.attr.root_pkg)
    args.add("--client-pkg", ctx.label.package)
    args.add("--client-rel", ctx.attr.client_rel)
    args.add("--main-js-out", main_js.path)
    args.add("--kotlin-out", kotlin.path)
    args.add("--res-out", res.path)
    args.add("--sdk", ctx.file._sdk.path)
    args.add("--tools", ctx.file._bin.path)
    args.add("--svg-to-vector", ctx.file._svg_to_vector.path)

    ctx.actions.run(
        executable = ctx.executable._tool,
        outputs = [main_js, kotlin, res],
        inputs = (
            ctx.files.root_srcs +
            ctx.files.client_srcs +
            ctx.files.root_node_modules +
            ctx.files.client_node_modules +
            [ctx.file._bun, ctx.file._sdk, ctx.file._bin, ctx.file._svg_to_vector]
        ),
        arguments = [args],
        mnemonic = "NitroUiBundle",
        progress_message = "Bundling NitroUI JS and running nitro-ui prepare",
    )
    return [
        DefaultInfo(files = depset([main_js])),
        OutputGroupInfo(
            kotlin = depset([kotlin]),
            main_js = depset([main_js]),
            res = depset([res]),
        ),
    ]

_nitroui_bundle = rule(
    implementation = _nitroui_bundle_impl,
    attrs = {
        "client_node_modules": attr.label(allow_files = True, mandatory = True),
        "client_rel": attr.string(mandatory = True),
        "client_srcs": attr.label_list(allow_files = True, mandatory = True),
        "root_node_modules": attr.label(allow_files = True, mandatory = True),
        "root_pkg": attr.string(mandatory = True),
        "root_srcs": attr.label_list(allow_files = True, mandatory = True),
        "_bin": attr.label(default = "@android_sdk//:bin", allow_single_file = True),
        "_bun": attr.label(default = "@bun//:bin/bun", allow_single_file = True, cfg = "exec"),
        "_sdk": attr.label(default = "@android_sdk//:sdk", allow_single_file = True),
        "_svg_to_vector": attr.label(default = "//third_party/nitroui:SvgToVector.java", allow_single_file = True),
        "_tool": attr.label(default = "//third_party/nitroui:build_bundle", executable = True, cfg = "exec"),
    },
)

def _nitroui_native_libs_impl(ctx):
    out_dir = ctx.actions.declare_directory(ctx.label.name)
    cc_toolchain = find_cc_toolchain(ctx)
    feature_configuration = cc_common.configure_features(
        ctx = ctx,
        cc_toolchain = cc_toolchain,
        requested_features = ctx.features,
        unsupported_features = ctx.disabled_features,
    )
    cc_bin = cc_common.get_tool_for_action(feature_configuration = feature_configuration, action_name = "c-compile")
    cxx_bin = cc_common.get_tool_for_action(feature_configuration = feature_configuration, action_name = "c++-compile")
    ar_bin = cc_common.get_tool_for_action(feature_configuration = feature_configuration, action_name = "c++-link-static-library")

    c_libs = []
    c_hdrs = []
    c_includes = []
    seen_libs = {}
    seen_incs = {}
    for dep in ctx.attr.deps:
        cc_info = dep[CcInfo]
        for li in cc_info.linking_context.linker_inputs.to_list():
            for lib in li.libraries:
                f = lib.pic_static_library or lib.static_library
                if f and f.path not in seen_libs:
                    seen_libs[f.path] = True
                    c_libs.append(f)
        c_hdrs.extend(cc_info.compilation_context.headers.to_list())
        for inc in (
            cc_info.compilation_context.includes.to_list() +
            cc_info.compilation_context.system_includes.to_list()
        ):
            if inc not in seen_incs:
                seen_incs[inc] = True
                c_includes.append(inc)

    if not ctx.files.client_node_modules:
        fail("client_node_modules filegroup is empty for %s" % ctx.label)
    nm_marker = "/node_modules/" if ctx.attr.client_rel == "." else "/" + ctx.attr.client_rel + "/node_modules/"
    nm_root = ctx.files.client_node_modules[0].path.split(nm_marker, 1)[0]

    args = ctx.actions.args()
    args.add("--bun", ctx.file._bun.path)
    args.add("--cmake", ctx.file._cmake.path)
    args.add("--ninja", ctx.file._ninja.path)
    args.add("--cc", cc_bin)
    args.add("--cxx", cxx_bin)
    args.add("--ar", ar_bin)
    args.add("--abi", ctx.attr.abi)
    args.add("--nm-root", nm_root)
    args.add("--root-pkg", ctx.attr.root_pkg)
    args.add("--client-pkg", ctx.label.package)
    args.add("--client-rel", ctx.attr.client_rel)
    args.add("--fbjni-aar", ctx.file.fbjni_aar.path)
    args.add("--mmkv-aar", ctx.file.mmkv_aar.path)
    args.add("--libcxx-shared", ctx.file.libcxx_shared.path)
    for lib in c_libs:
        args.add("--c-lib", lib.path)
    for inc in c_includes:
        args.add("--c-include", inc)
    for t in ctx.attr.ninja_targets:
        args.add("--ninja-target", t)
    for so in ctx.attr.output_sos:
        args.add("--output-so", so)
    args.add("--out-dir", out_dir.path)

    ctx.actions.run(
        executable = ctx.executable._tool,
        outputs = [out_dir],
        inputs = depset(
            direct = (
                ctx.files.native_srcs +
                ctx.files.client_srcs +
                ctx.files.client_node_modules +
                c_libs +
                c_hdrs +
                [
                    ctx.file._bun,
                    ctx.file._cmake,
                    ctx.file._ninja,
                    ctx.file.fbjni_aar,
                    ctx.file.mmkv_aar,
                    ctx.file.libcxx_shared,
                ]
            ),
            transitive = [cc_toolchain.all_files],
        ),
        arguments = [args],
        mnemonic = "NitroUiNative",
        progress_message = "Building NitroUI Android native libraries",
    )
    return [DefaultInfo(files = depset([out_dir]))]

_nitroui_native_libs = rule(
    implementation = _nitroui_native_libs_impl,
    attrs = {
        "abi": attr.string(mandatory = True),
        "client_node_modules": attr.label(allow_files = True, mandatory = True),
        "client_rel": attr.string(mandatory = True),
        "client_srcs": attr.label_list(allow_files = True, mandatory = True),
        "deps": attr.label_list(providers = [CcInfo]),
        "fbjni_aar": attr.label(allow_single_file = [".aar"], mandatory = True),
        "libcxx_shared": attr.label(allow_single_file = [".so"], mandatory = True),
        "mmkv_aar": attr.label(allow_single_file = [".aar"], mandatory = True),
        "native_srcs": attr.label_list(allow_files = True),
        "ninja_targets": attr.string_list(mandatory = True),
        "output_sos": attr.string_list(mandatory = True),
        "root_pkg": attr.string(mandatory = True),
        "_bun": attr.label(default = "@bun//:bin/bun", allow_single_file = True, cfg = "exec"),
        "_cmake": attr.label(default = "@cmake//:cmake", allow_single_file = True, cfg = "exec"),
        "_ninja": attr.label(default = "@ninja//:bin/ninja", allow_single_file = True, cfg = "exec"),
        "_tool": attr.label(default = "//third_party/nitroui:build_native", executable = True, cfg = "exec"),
    },
    toolchains = ["@rules_cc//cc:toolchain_type"],
    fragments = ["cpp"],
)

def _infer_client_rel(root_pkg):
    pkg = native.package_name()
    if pkg == root_pkg:
        return "."
    if not root_pkg:
        return pkg
    if pkg.startswith(root_pkg + "/"):
        return pkg[len(root_pkg) + 1:]
    fail("package %r must be inside root_pkg %r" % (pkg, root_pkg))

_DEFAULT_LINUX_CLIENT_INCLUDE = [
    "Modules/**",
    "app.json",
    "bun.lock",
    "linux/**",
    "package.json",
    "patches/**",
    "src/**",
    "tsconfig.json",
]

def _nitroui_linux_app_impl(ctx):
    out_bundle = ctx.actions.declare_directory(ctx.label.name + "_bundle")
    launcher = ctx.actions.declare_file(ctx.label.name)

    if not ctx.files.client_node_modules:
        fail("client_node_modules filegroup is empty for %s" % ctx.label)
    if not ctx.files._linux_host:
        fail("_linux_host filegroup is empty for %s" % ctx.label)
    nm_marker = "/node_modules/" if ctx.attr.client_rel == "." else "/" + ctx.attr.client_rel + "/node_modules/"
    nm_root = ctx.files.client_node_modules[0].path.split(nm_marker, 1)[0]
    host_root = ctx.files._linux_host[0].path.split("/packages/", 1)[0]
    if host_root == ctx.files._linux_host[0].path:
        host_root = ctx.files._linux_host[0].path.split("/node_modules/", 1)[0]
    if host_root == ctx.files._linux_host[0].path:
        host_root = ctx.files._linux_host[0].dirname

    args = ctx.actions.args()
    args.add("--bun", ctx.file._bun.path)
    args.add("--tools-env", ctx.file._tools_env.path)
    args.add("--host-root", host_root)
    args.add("--nm-root", nm_root)
    args.add("--root-pkg", ctx.attr.root_pkg)
    args.add("--client-pkg", ctx.label.package)
    args.add("--client-rel", ctx.attr.client_rel)
    args.add("--out-bundle", out_bundle.path)

    addon_files = []
    for target, rel_dst in ctx.attr.node_addons.items():
        fs = target.files.to_list()
        if len(fs) != 1:
            fail("node_addons entry %r must resolve to a single file, got %s" % (rel_dst, fs))
        addon_files.append(fs[0])
        args.add("--node-addon", "%s=%s" % (rel_dst, fs[0].path))

    ctx.actions.run(
        executable = ctx.executable._tool,
        outputs = [out_bundle],
        inputs = (
            ctx.files.root_srcs +
            ctx.files.client_srcs +
            ctx.files.root_node_modules +
            ctx.files.client_node_modules +
            ctx.files._linux_host +
            addon_files +
            [
                ctx.file._bun,
                ctx.file._tools_env,
            ]
        ),
        arguments = [args],
        mnemonic = "NitroUiLinux",
        progress_message = "Building NitroUI Linux desktop app %s" % ctx.attr.binary_name,
    )

    bundle_dir_runfile = "%s/%s" % (ctx.workspace_name, out_bundle.short_path)
    ctx.actions.write(
        output = launcher,
        content = (
            "#!/bin/sh\n" +
            "BUNDLE_DIR=\"${0}.runfiles/%s\"\n" +
            "if [ -z \"${NITRO_BUNDLE:-}\" ] && [ -f \"${BUNDLE_DIR}/main.hbc\" ] && [ ! -f \"${BUNDLE_DIR}/main.js\" ]; then\n" +
            "    export NITRO_BUNDLE=\"${BUNDLE_DIR}/main.hbc\"\n" +
            "fi\n" +
            "exec \"${BUNDLE_DIR}/%s\" \"$@\"\n"
        ) % (bundle_dir_runfile, ctx.attr.binary_name),
        is_executable = True,
    )

    return [
        DefaultInfo(
            executable = launcher,
            files = depset([launcher, out_bundle]),
            runfiles = ctx.runfiles(files = [out_bundle]),
        ),
    ]

_nitroui_linux_app = rule(
    implementation = _nitroui_linux_app_impl,
    executable = True,
    attrs = {
        "binary_name": attr.string(mandatory = True),
        "client_node_modules": attr.label(allow_files = True, mandatory = True),
        "client_rel": attr.string(mandatory = True),
        "client_srcs": attr.label_list(allow_files = True, mandatory = True),
        "node_addons": attr.label_keyed_string_dict(allow_files = True),
        "root_node_modules": attr.label(allow_files = True, mandatory = True),
        "root_pkg": attr.string(mandatory = True),
        "root_srcs": attr.label_list(allow_files = True, mandatory = True),
        "_bun": attr.label(default = "@bun//:bin/bun", allow_single_file = True, cfg = "exec"),
        "_linux_host": attr.label(default = "@nitro_ui_linux//:all", allow_files = True),
        "_tool": attr.label(default = "//third_party/nitroui:build_linux", executable = True, cfg = "exec"),
        "_tools_env": attr.label(default = "@nitroui_linux_tools//:env.json", allow_single_file = True),
    },
)

def nitroui_linux_app(
        name,
        binary_name,
        node_modules_repo,
        root_pkg,
        root_srcs,
        client_rel = None,
        client_srcs = None,
        exclude_client_srcs = [],
        extra_client_srcs = [],
        node_addons = {},
        target_compatible_with = None,
        **kwargs):
    """Builds a NitroUI Linux desktop bundle (Qt Quick + Hermes + Node-API addons).

    Args:
        name: Name of the executable target.
        binary_name: Name of the compiled Linux executable (matches `name` in linux/config.json).
        node_modules_repo: External repo created by `nitroui.app(name = ...)` in MODULE.bazel.
        root_pkg: Bazel package path of the JS workspace root.
        root_srcs: Root TypeScript source files compiled by tsc.
        client_rel: Relative path of the client inside root_pkg (inferred by default).
        client_srcs: Explicit client sources (inferred from standard NitroUI Linux layout when omitted).
        exclude_client_srcs: Additional glob patterns excluded from inferred client_srcs.
        extra_client_srcs: Additional files appended to inferred client_srcs.
        node_addons: Map of Bazel target producing a `.node` shared library to its relative destination inside root_pkg.
        target_compatible_with: Additional platform constraints (Linux on x86_64 is always included).
        **kwargs: Additional arguments forwarded to the underlying rule.
    """
    rel = client_rel if client_rel != None else _infer_client_rel(root_pkg)
    if client_srcs == None:
        client_srcs = native.glob(
            _DEFAULT_LINUX_CLIENT_INCLUDE,
            allow_empty = True,
            exclude = _DEFAULT_CLIENT_EXCLUDE + list(exclude_client_srcs),
        ) + list(extra_client_srcs)
    compat = list(target_compatible_with) if target_compatible_with != None else []

    # Everything else in the bundle comes from the build machine.
    for constraint in ("@platforms//cpu:x86_64", "@platforms//os:linux"):
        if constraint not in compat:
            compat.append(constraint)
    _nitroui_linux_app(
        name = name,
        binary_name = binary_name,
        client_node_modules = node_modules_repo + "//:client_node_modules",
        client_rel = rel,
        client_srcs = client_srcs,
        node_addons = node_addons,
        root_node_modules = node_modules_repo + "//:root_node_modules",
        root_pkg = root_pkg,
        root_srcs = root_srcs,
        target_compatible_with = compat,
        **kwargs,
    )

def nitroui_android_apk(
        name,
        out,
        node_modules_repo,
        root_pkg,
        root_srcs,
        addons = [],
        client_rel = None,
        client_srcs = None,
        deps = [],
        exclude_client_srcs = [],
        extra_client_srcs = [],
        extra_packages = [],
        extra_resources = [],
        fbjni_aar = "@nitroui_android_maven//:com_facebook_fbjni_fbjni",
        java_srcs = [],
        kotlin_srcs = None,
        libraries = [],
        manifest = "android/app/src/main/AndroidManifest.xml",
        mmkv_aar = "@nitroui_android_maven//:com_tencent_mmkv_shared",
        native_srcs = [],
        resources = None,
        **kwargs):
    """Packages a NitroUI Android APK (JS bundle + Hermes/NitroUI native libs + APK).

    Standard NitroUI sources, Kotlin sources, resources, manifest, Maven runtime AARs,
    and workspace/link dependencies are inferred from NitroUI project conventions.

    Args:
        name: Name of the APK target.
        out: Output APK filename.
        node_modules_repo: External repo created by `nitroui.app(name = ...)` in MODULE.bazel.
        root_pkg: Bazel package path of the JS workspace root.
        root_srcs: Root TypeScript source files compiled by tsc.
        addons: Optional Node-API addon CMake targets (each builds `target` and stages `lib<target>.so`).
        client_rel: Relative path of the client inside root_pkg (inferred by default).
        client_srcs: Explicit client sources (inferred from standard NitroUI layout when omitted).
        deps: Optional C/C++ cc_library targets linked into native addons (via BAZEL_ADDON_LIBS/INCLUDES).
        exclude_client_srcs: Additional glob patterns excluded from inferred client_srcs.
        extra_client_srcs: Additional files appended to inferred client_srcs.
        extra_packages: Additional R.java package names.
        extra_resources: Additional Android resource files.
        fbjni_aar: Prefab AAR for fbjni.
        java_srcs: Additional Java source files.
        kotlin_srcs: Explicit Kotlin sources (inferred from Android + Modules when omitted).
        libraries: Additional AAR/JAR libraries appended to NitroUI's runtime Maven libraries.
        manifest: Path to AndroidManifest.xml.
        mmkv_aar: Prefab AAR for MMKV.
        native_srcs: Native C/C++ addon source files.
        resources: Explicit Android resources (inferred from android/app/src/main/res/** when omitted).
        **kwargs: Additional arguments forwarded to android_apk.
    """
    compat = ["@platforms//os:android"]
    rel = client_rel if client_rel != None else _infer_client_rel(root_pkg)
    if client_srcs == None:
        client_srcs = native.glob(
            _DEFAULT_CLIENT_INCLUDE,
            allow_empty = True,
            exclude = _DEFAULT_CLIENT_EXCLUDE + list(exclude_client_srcs),
        ) + list(extra_client_srcs)
    if kotlin_srcs == None:
        kotlin_srcs = native.glob(_DEFAULT_KOTLIN_INCLUDE, allow_empty = True)
    if resources == None:
        resources = native.glob(["android/app/src/main/res/**"], allow_empty = True)

    ninja_targets = ["NitroUIRuntime"] + list(addons)
    output_sos = ["libNitroUIRuntime.so", "libhermesvm.so", "libjsi.so"] + [
        "lib%s.so" % addon
        for addon in addons
    ]

    bundle_name = name + "_bundle"
    bundle_res_name = name + "_bundle_res"
    bundle_kotlin_name = name + "_bundle_kotlin"
    native_name = name + "_native_libs"

    _nitroui_bundle(
        name = bundle_name,
        client_node_modules = node_modules_repo + "//:client_node_modules",
        client_rel = rel,
        client_srcs = client_srcs,
        root_node_modules = node_modules_repo + "//:root_node_modules",
        root_pkg = root_pkg,
        root_srcs = root_srcs,
        target_compatible_with = compat,
    )

    native.filegroup(
        name = bundle_res_name,
        srcs = [":" + bundle_name],
        output_group = "res",
        target_compatible_with = compat,
    )

    native.filegroup(
        name = bundle_kotlin_name,
        srcs = [":" + bundle_name],
        output_group = "kotlin",
        target_compatible_with = compat,
    )

    _nitroui_native_libs(
        name = native_name,
        abi = select({
            "//tools/config:android-arm64": "arm64-v8a",
            "//tools/config:android-armv7": "armeabi-v7a",
        }),
        client_node_modules = node_modules_repo + "//:client_node_modules",
        client_rel = rel,
        client_srcs = client_srcs,
        deps = deps,
        fbjni_aar = fbjni_aar,
        libcxx_shared = "//third_party/android:libcxx_shared",
        mmkv_aar = mmkv_aar,
        native_srcs = native_srcs,
        ninja_targets = ninja_targets,
        output_sos = output_sos,
        root_pkg = root_pkg,
        target_compatible_with = compat,
    )

    all_libs = list(_NITROUI_LIBRARIES)
    for lib in libraries:
        if lib not in all_libs:
            all_libs.append(lib)

    android_apk(
        name = name,
        out = out,
        assets = [":" + bundle_name],
        extra_packages = list(extra_packages) + ["com.margelo.nitroui.runtime"],
        extra_resources = list(extra_resources) + [
            ":" + bundle_res_name,
            node_modules_repo + "//:runtime_res",
        ],
        java_srcs = list(java_srcs) + [
            "//third_party/nitroui:BuildConfig.java",
            node_modules_repo + "//:nitro_java_srcs",
        ],
        jvm_target = kwargs.pop("jvm_target", 17),
        kotlin_srcs = list(kotlin_srcs) + [
            ":" + bundle_kotlin_name,
            node_modules_repo + "//:nitro_kt_srcs",
        ],
        libraries = all_libs,
        manifest = manifest,
        native_lib_dirs = [":" + native_name],
        proguard_configs = list(kwargs.pop("proguard_configs", [])) + [
            "//third_party/nitroui:proguard.pro",
        ],
        resources = resources,
        **kwargs,
    )
