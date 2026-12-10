"""Packaging qTox's Qt apps for macOS and Windows. The Qt rules are in rules_qt."""

load("@build_bazel_rules_apple//apple:macos.bzl", "macos_application")
load("@rules_shell//shell:sh_binary.bzl", "sh_binary")

# Building app bundles for macOS.
# =========================================================

def qt_mac_deploy(name, app_icons, bundle_id, deps):
    macos_application(
        name = name,
        app_icons = app_icons,
        bundle_id = bundle_id,
        infoplists = [":info.plist"],
        # 10.9 is the lowest we can go and still get libstdc++.
        minimum_os_version = "10.9",
        tags = ["manual"],
        deps = deps,
    )

    app = name + ".app"
    native.genrule(
        name = name + "_deploy",
        srcs = [":" + name],
        outs = [name + "_deploy.tar.gz"],
        cmd = "\n".join([
            "unzip -q $<",
            "$(location @qt_nix//:bin/macdeployqt) " + app,
            "$(location //third_party/qt:deduplicate) " + app,
            "$(location //third_party/qt:macfixrpath) " + app,
            "tar zcf $@ " + app,
        ]),
        tags = ["manual"],
        tools = [
            "//third_party/qt:deduplicate",
            "//third_party/qt:macfixrpath",
            "@qt_nix//:bin/macdeployqt",
        ],
    )

def qt_win_deploy(name, deps):
    native.genrule(
        name = name + "_deploy",
        srcs = deps,
        outs = [
            name + ".tar.gz",
            "windeployqt.log",
        ],
        cmd = " ".join([
            "mkdir -p $$$$/{name};".format(name = name),
            "cp $(location //{name}) $$$$/{name}/;".format(name = name),
            "cp `dirname $(location //{name})`/{name}.pdb $$$$/{name}/;".format(name = name),
            "$(location @qt_nix//:bin/windeployqt) $$$$/{name} > $(location windeployqt.log);".format(name = name),
            "tar zcf $(location {name}.tar.gz) --strip-components=1 $$$$/{name}".format(name = name),
        ]),
        tags = ["manual"],
        tools = ["@qt_nix//:bin/windeployqt"],
    )

    sh_binary(
        name = name,
        srcs = ["//third_party/qt:winlaunch.sh"],
        args = [name, "$(location %s.tar.gz)" % name],
        data = ["%s.tar.gz" % name],
        tags = ["manual"],
    )
