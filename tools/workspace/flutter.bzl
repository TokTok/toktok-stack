"""Generic Bazel module extension for Flutter Android apps (Nix Flutter SDK + per-app pub/Gradle caches)."""

load("@rules_nixpkgs_core//:nixpkgs.bzl", "nixpkgs_package")

_STANDARD_GRADLE_FILES = [
    "android/app/build.gradle",
    "android/app/build.gradle.kts",
    "android/build.gradle",
    "android/build.gradle.kts",
    "android/gradle.properties",
    "android/gradle/wrapper/gradle-wrapper.jar",
    "android/gradle/wrapper/gradle-wrapper.properties",
    "android/gradlew",
    "android/settings.gradle",
    "android/settings.gradle.kts",
]

def _discover_path_deps(pubspec_text):
    """Extracts relative `path: ...` dependency directories from pubspec.yaml."""
    paths = []
    for raw in pubspec_text.splitlines():
        line = raw.strip()
        if line.startswith("path:"):
            rel = line[len("path:"):].strip().strip("'\"")
            if rel and not rel.startswith("/") and rel not in paths:
                paths.append(rel)
    return paths

def _flutter_app_deps_impl(rctx):
    pubspec_path = rctx.path(rctx.attr.pubspec)
    app_dir = pubspec_path.dirname

    staged = [
        ("pubspec.yaml", pubspec_path),
    ]
    lock_path = app_dir.get_child("pubspec.lock")
    if lock_path.exists:
        rctx.watch(lock_path)
        staged.append(("pubspec.lock", lock_path))

    # Auto-discover standard Android Gradle wrapper & build scripts next to pubspec.yaml.
    if rctx.attr.platform == "android":
        for rel in _STANDARD_GRADLE_FILES:
            p = app_dir.get_child(rel)
            if p.exists:
                rctx.watch(p)
                staged.append((rel, p))

    # Auto-discover local path dependencies declared in pubspec.yaml (and their Android gradle files).
    extra_pubspecs = []
    for pkg_rel in _discover_path_deps(rctx.read(pubspec_path)):
        sub_pubspec = app_dir.get_child(pkg_rel + "/pubspec.yaml")
        if sub_pubspec.exists:
            rctx.watch(sub_pubspec)
            sub_rel = pkg_rel + "/pubspec.yaml"
            staged.append((sub_rel, sub_pubspec))
            extra_pubspecs.append(sub_rel)
        if rctx.attr.platform == "android":
            for gradle_name in ("android/build.gradle", "android/build.gradle.kts"):
                sub_gradle = app_dir.get_child(pkg_rel + "/" + gradle_name)
                if sub_gradle.exists:
                    rctx.watch(sub_gradle)
                    staged.append((pkg_rel + "/" + gradle_name, sub_gradle))

    fetch_deps = rctx.path(rctx.attr._fetch_deps)
    tools_env = rctx.path(rctx.attr.tools_env)
    gen_stubs = rctx.path(rctx.attr._gen_stubs)
    rctx.watch(fetch_deps)
    rctx.watch(tools_env)
    rctx.watch(gen_stubs)

    cmd = [
        "python3",
        str(fetch_deps),
        "--tools-env",
        str(tools_env),
        "--gen-stubs",
        str(gen_stubs),
        "--platform",
        rctx.attr.platform,
        "--target-platforms",
        ",".join(rctx.attr.target_platforms),
    ]
    for rel, path in staged:
        cmd.extend(["--stage", rel, str(path)])
    for rel in extra_pubspecs:
        cmd.extend(["--extra-pubspec", rel])

    res = rctx.execute(cmd, timeout = 1200)
    if res.return_code != 0:
        fail("Flutter dependency cache build failed:\n{}\n{}".format(res.stdout, res.stderr))

    rctx.file("REPO.bazel", "")
    rctx.file("BUILD.bazel", rctx.read(rctx.attr._build_file))
    return None

_flutter_app_deps = repository_rule(
    implementation = _flutter_app_deps_impl,
    attrs = {
        "platform": attr.string(default = "android", values = ["android", "linux"]),
        "pubspec": attr.label(mandatory = True, allow_single_file = True),
        "target_platforms": attr.string_list(default = ["android-arm64", "android-arm"]),
        "tools_env": attr.label(default = Label("@flutter_tools//:env.json"), allow_single_file = True),
        "_build_file": attr.label(default = Label("//third_party/flutter:deps.BUILD"), allow_single_file = True),
        "_fetch_deps": attr.label(default = Label("//third_party/flutter:fetch_deps.py"), allow_single_file = True),
        "_gen_stubs": attr.label(default = Label("//third_party/flutter:gen_stubs.py"), allow_single_file = True),
    },
)

_app_tag = tag_class(
    attrs = {
        "name": attr.string(mandatory = True),
        "pubspec": attr.label(mandatory = True),
        "target_platforms": attr.string_list(default = ["android-arm64", "android-arm"]),
    },
)

def _flutter_ext_impl(mctx):
    nixpkgs_package(
        name = "flutter_tools",
        build_file = "//third_party/android:env_json.BUILD",
        nix_file = Label("//tools/workspace:flutter_tools.nix"),
        nix_file_deps = [
            str(Label("//tools/workspace:android.nix")),
            str(Label("//tools/workspace:android_lib.nix")),
        ],
        repository = "@nixpkgs",
    )
    nixpkgs_package(
        name = "flutter_linux_tools",
        build_file = "//third_party/android:env_json.BUILD",
        nix_file = Label("//tools/workspace:flutter_linux_tools.nix"),
        repository = "@nixpkgs",
    )
    for mod in mctx.modules:
        for app in mod.tags.app:
            _flutter_app_deps(
                name = app.name,
                platform = "android",
                pubspec = app.pubspec,
                target_platforms = app.target_platforms,
                tools_env = Label("@flutter_tools//:env.json"),
            )
            _flutter_app_deps(
                name = app.name + "_linux",
                platform = "linux",
                pubspec = app.pubspec,
                target_platforms = [],
                tools_env = Label("@flutter_linux_tools//:env.json"),
            )
    return mctx.extension_metadata(reproducible = False)

flutter = module_extension(
    implementation = _flutter_ext_impl,
    tag_classes = {
        "app": _app_tag,
    },
)
