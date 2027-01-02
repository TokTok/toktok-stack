"""Generic Bazel macro for packaging Gio (gioui.org) Android APKs."""

load("@io_bazel_rules_go//go:def.bzl", "go_binary")
load("//tools/android:defs.bzl", "android_apk")

def gio_android_apk(
        name,
        out,
        embed,
        manifest,
        use_explorer = False,
        x_defs = {},
        extra_resources = [],
        java_srcs = [],
        native_libs = [],
        **kwargs):
    """Packages a Gio Go application as an Android APK via //tools/android:android_apk.

    Args:
        name: Name of the APK target.
        out: Output APK filename.
        embed: List of go_library targets containing package main.
        manifest: Path to AndroidManifest.xml.
        use_explorer: Whether to include gioui.org/x/explorer Android Java sources.
        x_defs: Linker -X string definitions forwarded to go_binary.
        extra_resources: Additional Android resources besides Gio's Theme.GioApp.
        java_srcs: App Java source files (Gio's Java bindings are added automatically).
        native_libs: Additional native .so libraries besides libgio.so.
        **kwargs: Additional arguments forwarded to android_apk.
    """
    shared_name = name + "_libgio"
    go_binary(
        name = shared_name,
        out = "libgio.so",
        embed = embed,
        linkmode = "c-shared",
        target_compatible_with = ["@platforms//os:android"],
        x_defs = x_defs,
    )

    gio_java = [
        "@org_gioui//app:Gio.java",
        "@org_gioui//app:GioActivity.java",
        "@org_gioui//app:GioView.java",
    ]
    if use_explorer:
        gio_java.extend([
            "@org_gioui_x//explorer:explorer_android.java",
            "@org_gioui_x//explorer:file_android.java",
        ])

    android_apk(
        name = name,
        out = out,
        extra_resources = list(extra_resources) + ["//third_party/gio:res/values/gio_themes.xml"],
        java_srcs = list(java_srcs) + gio_java,
        jvm_target = kwargs.pop("jvm_target", 17),
        manifest = manifest,
        native_libs = [":" + shared_name] + list(native_libs),
        **kwargs,
    )
