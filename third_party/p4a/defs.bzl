"""Generic Bazel rules and APK macro for python-for-android (SDL2/Kivy) Android apps."""

load("//tools/android:defs.bzl", "android_apk")

def _p4a_java_srcs_impl(ctx):
    kept = [
        f
        for f in ctx.files.p4a_java_srcs
        if f.basename not in ("ProjectAdapter.java", "ProjectChooser.java")
    ]

    generated = []
    pkg_dir = ctx.attr.package.replace(".", "/")
    for idx, spec in enumerate(ctx.attr.services, start = 1):
        # Format: "Name:entrypoint[:sticky[:foreground]]"
        parts = spec.split(":")
        svc_name = parts[0]
        entrypoint = parts[1]
        sticky = "sticky" in parts[2:]
        foreground = "foreground" in parts[2:]
        svc_file = ctx.actions.declare_file("%s/%s/Service%s.java" % (ctx.label.name, pkg_dir, svc_name))
        ctx.actions.expand_template(
            output = svc_file,
            substitutions = {
                "%{entrypoint}": entrypoint,
                "%{foreground}": "true" if foreground else "false",
                "%{name}": svc_name,
                "%{package}": ctx.attr.package,
                "%{service_id}": str(idx),
                "%{start_type}": "START_STICKY" if sticky else "START_NOT_STICKY",
                "%{title}": ctx.attr.app_name,
            },
            template = ctx.file._service_tpl,
        )
        generated.append(svc_file)

    return [DefaultInfo(files = depset(kept + generated))]

_p4a_java_srcs = rule(
    implementation = _p4a_java_srcs_impl,
    attrs = {
        "app_name": attr.string(mandatory = True),
        "p4a_java_srcs": attr.label(allow_files = True, mandatory = True),
        "package": attr.string(mandatory = True),
        "services": attr.string_list(),
        "_service_tpl": attr.label(default = "//third_party/p4a:Service.java.tpl", allow_single_file = True),
    },
)

def _p4a_resources_impl(ctx):
    strings_xml = ctx.actions.declare_file(ctx.label.name + "/values/strings.xml")
    ic_launcher_xml = ctx.actions.declare_file(ctx.label.name + "/mipmap-anydpi-v26/ic_launcher.xml")
    icon_drawable = ctx.actions.declare_file(ctx.label.name + "/drawable/ic_launcher_foreground.png")
    presplash_drawable = ctx.actions.declare_file(ctx.label.name + "/drawable/presplash.png")

    ctx.actions.expand_template(
        output = strings_xml,
        substitutions = {
            "%{app_name}": ctx.attr.app_name,
            "%{presplash_color}": ctx.attr.presplash_color,
            "%{version_name}": ctx.attr.version_name,
        },
        template = ctx.file._strings_tpl,
    )
    linked_outputs = [ic_launcher_xml, icon_drawable, presplash_drawable]
    ctx.actions.symlink(output = ic_launcher_xml, target_file = ctx.file._ic_launcher)
    ctx.actions.symlink(output = icon_drawable, target_file = ctx.file.icon)
    ctx.actions.symlink(output = presplash_drawable, target_file = ctx.file.icon)
    for dst_rel, src_target in sorted(ctx.attr.extra_res_map.items()):
        src_files = src_target.files.to_list()
        if len(src_files) != 1:
            fail("Expected single file for extra_res_map[%r], got %s" % (dst_rel, src_files))
        dst_file = ctx.actions.declare_file("%s/%s" % (ctx.label.name, dst_rel))
        ctx.actions.symlink(output = dst_file, target_file = src_files[0])
        linked_outputs.append(dst_file)

    return [DefaultInfo(files = depset([strings_xml] + linked_outputs))]

_p4a_resources = rule(
    implementation = _p4a_resources_impl,
    attrs = {
        "app_name": attr.string(mandatory = True),
        "extra_res_map": attr.string_keyed_label_dict(allow_files = True),
        "icon": attr.label(allow_single_file = True, mandatory = True),
        "presplash_color": attr.string(default = "#000000"),
        "version_name": attr.string(mandatory = True),
        "_ic_launcher": attr.label(default = "//third_party/p4a:ic_launcher.xml", allow_single_file = True),
        "_strings_tpl": attr.label(default = "//third_party/p4a:strings.xml.tpl", allow_single_file = True),
    },
)

def _p4a_private_tar_impl(ctx):
    out = ctx.actions.declare_file("private.tar")
    pkg_prefix = ctx.label.package + "/" if ctx.label.package else ""
    args = ctx.actions.args()
    args.add("private-tar")
    args.add("--out", out.path)

    inputs = []
    for f in ctx.files.app_srcs:
        rel = f.short_path[len(pkg_prefix):] if pkg_prefix and f.short_path.startswith(pkg_prefix) else f.short_path
        args.add("--entry", "%s=%s" % (rel, f.path))
        inputs.append(f)
    for dst_dir, target in sorted(ctx.attr.mapped_dirs.items()):
        target_pkg_prefix = target.label.package + "/" if target.label.package else ""
        for f in target.files.to_list():
            sp = f.short_path
            if sp.startswith("../"):
                parts = sp.split("/", 2)
                sp = parts[2] if len(parts) == 3 else f.basename
            rel = sp[len(target_pkg_prefix):] if target_pkg_prefix and sp.startswith(target_pkg_prefix) else sp
            args.add("--entry", "%s/%s=%s" % (dst_dir.rstrip("/"), rel, f.path))
            inputs.append(f)
    for dst_path, target in sorted(ctx.attr.mapped_files.items()):
        fs = target.files.to_list()
        if len(fs) != 1:
            fail("Expected single file for mapped_files[%r], got %s" % (dst_path, fs))
        args.add("--entry", "%s=%s" % (dst_path, fs[0].path))
        inputs.append(fs[0])
    for strip_prefix, target in sorted(ctx.attr.stripped_srcs.items()):
        needle = strip_prefix.rstrip("/") + "/"
        for f in target.files.to_list():
            idx = f.path.find(needle)
            rel = f.path[idx + len(needle):] if idx >= 0 else f.basename
            args.add("--entry", "%s=%s" % (rel, f.path))
            inputs.append(f)

    ctx.actions.run(
        executable = ctx.executable._tool,
        inputs = inputs,
        outputs = [out],
        arguments = [args],
        mnemonic = "P4aPrivateTar",
    )
    return [DefaultInfo(files = depset([out]))]

_p4a_private_tar = rule(
    implementation = _p4a_private_tar_impl,
    attrs = {
        "app_srcs": attr.label_list(allow_files = True, mandatory = True),
        "mapped_dirs": attr.string_keyed_label_dict(allow_files = True),
        "mapped_files": attr.string_keyed_label_dict(allow_files = True),
        "stripped_srcs": attr.string_keyed_label_dict(allow_files = True),
        "_tool": attr.label(default = "//third_party/p4a:stage_android", executable = True, cfg = "exec"),
    },
)

def _p4a_pybundle_impl(ctx):
    out = ctx.actions.declare_file("libpybundle.so")
    files = ctx.files.python_bundle
    if not files:
        fail("python_bundle is empty")
    marker = "/out/python_bundle/"
    idx = files[0].path.find(marker)
    if idx < 0:
        fail("unexpected python_bundle path: %s" % files[0].path)
    root = files[0].path[:idx + len(marker) - 1]

    args = ctx.actions.args()
    args.add("pybundle")
    args.add("--bundle-root", root)
    args.add("--out", out.path)
    ctx.actions.run(
        executable = ctx.executable._tool,
        inputs = files,
        outputs = [out],
        arguments = [args],
        mnemonic = "P4aPyBundle",
    )
    return [DefaultInfo(files = depset([out]))]

_p4a_pybundle = rule(
    implementation = _p4a_pybundle_impl,
    attrs = {
        "python_bundle": attr.label(allow_files = True, mandatory = True),
        "_tool": attr.label(default = "//third_party/p4a:stage_android", executable = True, cfg = "exec"),
    },
)

def p4a_android_apk(
        name,
        out,
        app_name,
        package,
        manifest,
        icon,
        runtime_repo,
        app_srcs,
        version_name = "0.1.0",
        presplash_color = "#000000",
        services = [],
        mapped_dirs = {},
        mapped_files = {},
        stripped_srcs = {},
        extra_res_map = {},
        java_srcs = [],
        extra_resources = [],
        native_libs = [],
        **kwargs):
    """Packages a python-for-android (SDL2/Kivy) Android APK via //tools/android:android_apk.

    Args:
        name: Name of the APK target.
        out: Output APK filename.
        app_name: Display name written to strings.xml.
        package: Android application package name.
        manifest: Path to AndroidManifest.xml.
        icon: App launcher icon PNG.
        runtime_repo: External repository containing the p4a runtime (e.g. "@pytox_p4a_runtime").
        app_srcs: App Python and asset files staged into private.tar.
        version_name: App version string written to strings.xml and APK manifest.
        presplash_color: Background hex color for p4a's loading screen.
        services: Service specs ("Name:entrypoint[:sticky[:foreground]]") to generate PythonService subclasses.
        mapped_dirs: Dict mapping private.tar destination dirs to filegroup targets.
        mapped_files: Dict mapping private.tar destination paths to single-file targets.
        stripped_srcs: Dict mapping path prefixes to strip to source targets staged into private.tar.
        extra_res_map: Dict mapping Android res/ relative paths to single-file targets.
        java_srcs: Additional app Java source files.
        extra_resources: Additional Android resource files.
        native_libs: Additional native .so targets besides the p4a runtime and libpybundle.so.
        **kwargs: Additional arguments forwarded to android_apk.
    """
    compat = ["@platforms//os:android"]
    java_name = name + "_p4a_java"
    res_name = name + "_p4a_res"
    private_tar_name = name + "_private_tar"
    pybundle_name = name + "_pybundle"

    _p4a_java_srcs(
        name = java_name,
        app_name = app_name,
        p4a_java_srcs = runtime_repo + "//:java_srcs",
        package = package,
        services = services,
        target_compatible_with = compat,
    )

    _p4a_resources(
        name = res_name,
        app_name = app_name,
        extra_res_map = extra_res_map,
        icon = icon,
        presplash_color = presplash_color,
        target_compatible_with = compat,
        version_name = version_name,
    )

    _p4a_private_tar(
        name = private_tar_name,
        app_srcs = app_srcs,
        mapped_dirs = mapped_dirs,
        mapped_files = mapped_files,
        stripped_srcs = stripped_srcs,
        target_compatible_with = compat,
    )

    _p4a_pybundle(
        name = pybundle_name,
        python_bundle = runtime_repo + "//:python_bundle",
        target_compatible_with = compat,
    )

    all_libs = ["@android_maven//:androidx_core_core"]
    for lib in kwargs.pop("libraries", []):
        if lib not in all_libs:
            all_libs.append(lib)

    android_apk(
        name = name,
        out = out,
        assets = [":" + private_tar_name],
        extra_resources = list(extra_resources) + [":" + res_name],
        java_srcs = [":" + java_name] + list(java_srcs),
        libraries = all_libs,
        manifest = manifest,
        native_libs = [
            ":" + pybundle_name,
            runtime_repo + "//:native_libs",
        ] + list(native_libs),
        package = package,
        version_name = version_name,
        **kwargs,
    )
