"""Generic Bazel module extension for python-for-android (p4a) third-party runtimes."""

load("@rules_nixpkgs_core//:nixpkgs.bzl", "nixpkgs_package")

_P4A_VERSION = "v2026.05.09"
_P4A_URL = "https://github.com/kivy/python-for-android/archive/refs/tags/%s.tar.gz" % _P4A_VERSION

def _p4a_runtime_impl(rctx):
    rctx.download_and_extract(
        url = _P4A_URL,
        stripPrefix = "python-for-android-%s" % _P4A_VERSION.lstrip("v"),
        output = "p4a_src",
    )
    rctx.patch(rctx.attr._p4a_patch, strip = 1, directory = "p4a_src")

    builder = rctx.path(rctx.attr._builder)
    tools_env = rctx.path(rctx.attr.tools_env)
    rctx.watch(builder)
    rctx.watch(tools_env)

    res = rctx.execute(
        [
            "python3",
            str(builder),
            "--tools-env",
            str(tools_env),
            "--p4a-src",
            str(rctx.path("p4a_src")),
            "--dist-name",
            rctx.attr.name,
            "--bootstrap",
            rctx.attr.bootstrap,
            "--requirements",
            ",".join(rctx.attr.requirements),
            "--arch",
            rctx.attr.arch,
            "--android-api",
            str(rctx.attr.android_api),
            "--ndk-api",
            str(rctx.attr.ndk_api),
        ],
        timeout = 1800,
    )
    if res.return_code != 0:
        fail("p4a runtime build failed:\n{}\n{}".format(res.stdout, res.stderr))

    rctx.patch(rctx.attr._sdl_patch, strip = 1)
    rctx.file("REPO.bazel", "")
    rctx.file("BUILD.bazel", rctx.read(rctx.attr._build_file))
    return None

_p4a_runtime = repository_rule(
    implementation = _p4a_runtime_impl,
    attrs = {
        "android_api": attr.int(default = 36),
        "arch": attr.string(default = "arm64-v8a"),
        "bootstrap": attr.string(default = "sdl2"),
        "ndk_api": attr.int(default = 29),
        "requirements": attr.string_list(mandatory = True),
        "tools_env": attr.label(default = Label("@p4a_tools//:env.json"), allow_single_file = True),
        "_build_file": attr.label(default = Label("//third_party/p4a:runtime.BUILD"), allow_single_file = True),
        "_builder": attr.label(default = Label("//third_party/p4a:build_runtime.py"), allow_single_file = True),
        "_p4a_patch": attr.label(default = Label("//third_party/patches:p4a_android_wheel_pip.patch"), allow_single_file = True),
        "_sdl_patch": attr.label(default = Label("//third_party/patches:p4a_sdl_activity.patch"), allow_single_file = True),
    },
)

_runtime_tag = tag_class(
    attrs = {
        "android_api": attr.int(default = 36),
        "arch": attr.string(default = "arm64-v8a"),
        "bootstrap": attr.string(default = "sdl2"),
        "name": attr.string(mandatory = True),
        "ndk_api": attr.int(default = 29),
        "requirements": attr.string_list(mandatory = True),
    },
)

def _p4a_ext_impl(mctx):
    nixpkgs_package(
        name = "p4a_tools",
        build_file = "//third_party/android:env_json.BUILD",
        nix_file = Label("//tools/workspace:p4a_tools.nix"),
        nix_file_deps = [
            str(Label("//tools/workspace:android.nix")),
            str(Label("//tools/workspace:android_lib.nix")),
        ],
        repository = "@nixpkgs",
    )
    for mod in mctx.modules:
        for rt in mod.tags.runtime:
            _p4a_runtime(
                name = rt.name,
                android_api = rt.android_api,
                arch = rt.arch,
                bootstrap = rt.bootstrap,
                ndk_api = rt.ndk_api,
                requirements = rt.requirements,
            )
    return mctx.extension_metadata(reproducible = False)

p4a = module_extension(
    implementation = _p4a_ext_impl,
    tag_classes = {
        "runtime": _runtime_tag,
    },
)
