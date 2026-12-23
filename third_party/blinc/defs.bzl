"""Generic Bazel macro for packaging Blinc Rust Android APKs."""

load("@rules_rust//rust:defs.bzl", "rust_shared_library")
load("//tools/android:defs.bzl", "android_apk")

def blinc_android_apk(
        name,
        out,
        crate_name,
        srcs,
        deps = [],
        abis = ["arm64-v8a"],
        edition = "2024",
        kotlin_srcs = None,
        libraries = [],
        manifest = "android/app/src/main/AndroidManifest.xml",
        native_libs = [],
        resources = None,
        rustc_flags = [],
        **kwargs):
    """Packages a Blinc Rust application as an Android APK via //tools/android:android_apk.

    Standard Android/Blinc manifest, Kotlin sources, resources, Blinc's Kotlin templates,
    androidx.core:core-ktx, and 16 KB page alignment are wired automatically.

    Args:
        name: Name of the APK target.
        out: Output APK filename.
        crate_name: Rust crate name (produces lib<crate_name>.so).
        srcs: Rust source files for the shared library.
        deps: Rust dependencies for the shared library.
        abis: Android ABIs to package (defaults to ["arm64-v8a"]).
        edition: Rust edition (defaults to "2024").
        kotlin_srcs: Explicit app Kotlin sources (inferred from android/app/src/main/java/**/*.kt when omitted).
        libraries: Additional AAR/JAR libraries appended to androidx.core:core-ktx.
        manifest: Path to AndroidManifest.xml.
        native_libs: Additional native .so libraries besides lib<crate_name>.so.
        resources: Explicit Android resources (inferred from android/app/src/main/res/** when omitted).
        rustc_flags: Additional rustc flags appended to 16 KB page alignment.
        **kwargs: Additional arguments forwarded to android_apk.
    """
    if kotlin_srcs == None:
        kotlin_srcs = native.glob(["android/app/src/main/java/**/*.kt"], allow_empty = True)
    if resources == None:
        resources = native.glob(["android/app/src/main/res/**"], allow_empty = True)

    cdylib_name = name + "_cdylib"
    rust_shared_library(
        name = cdylib_name,
        srcs = srcs,
        crate_name = crate_name,
        edition = edition,
        rustc_flags = ["-Clink-arg=-Wl,-z,max-page-size=16384"] + list(rustc_flags),
        target_compatible_with = ["@platforms//os:android"],
        deps = deps,
    )

    all_libs = ["@android_maven//:androidx_core_core_ktx"]
    for lib in libraries:
        if lib not in all_libs:
            all_libs.append(lib)

    android_apk(
        name = name,
        out = out,
        abis = abis,
        jvm_target = kwargs.pop("jvm_target", 17),
        kotlin_srcs = list(kotlin_srcs) + ["@crates//:blinc_platform_android_kotlin"],
        libraries = all_libs,
        manifest = manifest,
        native_libs = [":" + cdylib_name] + list(native_libs),
        resources = resources,
        **kwargs,
    )
