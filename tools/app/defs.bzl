"""Cross-platform application targets and standardized distributable packaging."""

# Platform -> target_compatible_with constraint (None if cross-built from host).
_PLATFORM_CONSTRAINTS = {
    "android": ["@platforms//os:android"],
    "ios": ["@platforms//os:ios"],
    "linux": ["@platforms//os:linux"],
    "macos": ["@platforms//os:osx"],
    "terminal": None,
    "web": None,
    "windows": ["@platforms//os:windows"],
}

# Platforms that participate in the default select() on --platforms.
_SELECT_PLATFORMS = (
    ("android", "//tools/config:android"),
    ("ios", "//tools/config:ios"),
    ("linux", "//tools/config:linux"),
    ("macos", "//tools/config:macos"),
    ("windows", "//tools/config:windows"),
)

def _app_dist_impl(ctx):
    args = ctx.actions.args()
    args.add("--platform", ctx.attr.platform)
    args.add("--app-name", ctx.attr.app_name)
    args.add("--out", ctx.outputs.out.path)
    if ctx.attr.skip_dll_check:
        args.add("--skip-dll-check")

    inputs = list(ctx.files.src)
    for f in ctx.files.src:
        args.add("--src", f.path)

    # On Windows, automatically bundle transitive shared-library .dll files from
    # default_runfiles (e.g. cc_import shared_library outputs like Qt6*.dll),
    # skipping Qt plugin/QML trees which are staged selectively into subdirectories.
    if ctx.attr.platform == "windows":
        runfiles = ctx.attr.src[DefaultInfo].default_runfiles
        if runfiles:
            seen = {f.path: True for f in inputs}
            for f in runfiles.files.to_list():
                if (
                    f.basename.lower().endswith(".dll") and
                    "/plugins/" not in f.short_path and
                    "/qml/" not in f.short_path and
                    f.path not in seen
                ):
                    seen[f.path] = True
                    inputs.append(f)
                    args.add("--extra", ".=%s" % f.path)

    for target, dest in ctx.attr.extra_files.items():
        for f in target.files.to_list():
            inputs.append(f)
            args.add("--extra", "%s=%s" % (dest, f.path))

    ctx.actions.run(
        executable = ctx.executable._tool,
        outputs = [ctx.outputs.out],
        inputs = inputs,
        arguments = [args],
        mnemonic = "AppDist",
        progress_message = "Packaging %s distributable %s" % (ctx.attr.platform, ctx.outputs.out.short_path),
    )
    return [DefaultInfo(files = depset([ctx.outputs.out]))]

_app_dist = rule(
    doc = "Packages a single deterministic, verified distributable archive for an app.",
    implementation = _app_dist_impl,
    attrs = {
        "app_name": attr.string(mandatory = True),
        "extra_files": attr.label_keyed_string_dict(allow_files = True),
        "out": attr.output(mandatory = True),
        "platform": attr.string(mandatory = True, values = ["linux", "windows", "macos"]),
        "skip_dll_check": attr.bool(default = False),
        "src": attr.label(allow_files = True, mandatory = True),
        "_tool": attr.label(default = "//tools/app:package_dist", executable = True, cfg = "exec"),
    },
)

def _default_app_name():
    pkg = native.package_name()
    return pkg.rsplit("/", 1)[-1] if pkg else "app"

def app(
        name,
        app_name = None,
        linux = None,
        macos = None,
        windows = None,
        android = None,
        ios = None,
        web = None,
        terminal = None,
        linux_extra_files = {},
        macos_extra_files = {},
        windows_extra_files = {},
        tags = [],
        visibility = None):
    """Define uniform per-platform runnable and distributable targets for an app.

    Creates:
      - `<name>_<platform>` runnable aliases and `<name>` selecting by `--platforms`.
      - `<name>_dist_<platform>` standardized distributable archives
        (`.apk` on Android, `.zip` with DLL verification on Windows, `.tar.gz` on Linux/macOS)
        and `<name>_dist` selecting by `--platforms`.

    Args:
        name: Base target name (e.g. "app").
        app_name: Archive/folder name for distributables (defaults to package basename).
        linux: Linux desktop/CLI target.
        macos: macOS target.
        windows: Windows target.
        android: Android APK target (e.g. from //tools/android:defs.bzl).
        ios: iOS target.
        web: Web bundle target.
        terminal: Optional terminal UI target.
        linux_extra_files: Extra files (label -> dest rel path) bundled into the Linux .tar.gz.
        macos_extra_files: Extra files (label -> dest rel path) bundled into the macOS .tar.gz.
        windows_extra_files: Extra files (label -> dest rel path) bundled into the Windows .zip.
        tags: Additional tags applied to the generated targets.
        visibility: Visibility for the generated targets.
    """
    dist_name = app_name or _default_app_name()
    platforms = {
        "android": android,
        "ios": ios,
        "linux": linux,
        "macos": macos,
        "terminal": terminal,
        "web": web,
        "windows": windows,
    }
    alias_tags = list(tags)
    if "manual" not in alias_tags:
        alias_tags.append("manual")

    for platform, target in platforms.items():
        if not target:
            continue
        kwargs = {
            "actual": target,
            "name": "%s_%s" % (name, platform),
            "tags": alias_tags,
            "visibility": visibility,
        }
        compat = _PLATFORM_CONSTRAINTS[platform]
        if compat:
            kwargs["target_compatible_with"] = compat
        native.alias(**kwargs)

    select_map = {
        config: platforms[platform]
        for platform, config in _SELECT_PLATFORMS
        if platforms[platform]
    }
    if select_map:
        supported = ", ".join(sorted([p for p, _ in _SELECT_PLATFORMS if platforms[p]]))
        native.alias(
            name = name,
            actual = select(
                select_map,
                no_match_error = "%s only supports: %s" % (name, supported),
            ),
            tags = alias_tags,
            visibility = visibility,
        )

    dist_targets = {}
    if android:
        dist_android = "%s_dist_android" % name
        native.alias(
            name = dist_android,
            actual = android,
            tags = alias_tags,
            target_compatible_with = _PLATFORM_CONSTRAINTS["android"],
            visibility = visibility,
        )
        dist_targets["android"] = ":" + dist_android

    for platform, target, ext, extra in (
        ("linux", linux, "linux-x86_64.tar.gz", linux_extra_files),
        ("macos", macos, "macos.tar.gz", macos_extra_files),
        ("windows", windows, "windows-x86_64.zip", windows_extra_files),
    ):
        if not target:
            continue
        dist_target = "%s_dist_%s" % (name, platform)
        _app_dist(
            name = dist_target,
            app_name = dist_name,
            extra_files = extra,
            out = "%s-%s" % (dist_name, ext),
            platform = platform,
            src = target,
            tags = alias_tags,
            target_compatible_with = _PLATFORM_CONSTRAINTS[platform],
            visibility = visibility,
        )
        dist_targets[platform] = ":" + dist_target

    dist_select_map = {
        config: dist_targets[platform]
        for platform, config in _SELECT_PLATFORMS
        if platform in dist_targets
    }
    if dist_select_map:
        supported = ", ".join(sorted(dist_targets.keys()))
        native.alias(
            name = "%s_dist" % name,
            actual = select(
                dist_select_map,
                no_match_error = "%s_dist only supports: %s" % (name, supported),
            ),
            tags = alias_tags,
            visibility = visibility,
        )
