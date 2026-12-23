load("@rules_cc//cc:cc_library.bzl", "cc_library")
load("@rules_qt//extension/qt:qt_libraries.bzl", "QT_LIBRARIES", "qt_lib_define")

_FILC_ARM64 = [
    "@platforms//os:linux",
    "@platforms//cpu:aarch64",
    "@rules_qt//:filc",
]

cc_library(
    name = "crypto",
    srcs = ["lib/libcrypto.a"],
    hdrs = glob(["include/openssl/**"]),
    includes = ["include"],
    target_compatible_with = _FILC_ARM64,
    visibility = ["//visibility:public"],
)

cc_library(
    name = "ssl",
    srcs = ["lib/libssl.a"],
    target_compatible_with = _FILC_ARM64,
    visibility = ["//visibility:public"],
    deps = [":crypto"],
)

cc_library(
    name = "pcre2_16",
    srcs = ["lib/libpcre2-16.a"],
    target_compatible_with = _FILC_ARM64,
)

cc_library(
    name = "gui_resources",
    srcs = glob(
        ["lib/objects-Release/**/*.o"],
        allow_empty = True,
    ),
    target_compatible_with = _FILC_ARM64,
    alwayslink = True,
)

cc_library(
    name = "bundled_gui",
    srcs = [
        "lib/libQt6BundledFreetype.a",
        "lib/libQt6BundledHarfbuzz.a",
        "lib/libQt6BundledLibpng.a",
    ],
    target_compatible_with = _FILC_ARM64,
)

cc_library(
    name = "bundled_jpeg",
    srcs = glob(
        ["lib/libQt6BundledLibjpeg*.a"],
        allow_empty = True,
    ),
    target_compatible_with = _FILC_ARM64,
)

cc_library(
    name = "imageformats_plugins_init",
    srcs = [
        "plugins/imageformats/objects-Release/QGifPlugin_init/QGifPlugin_init.cpp.o",
        "plugins/imageformats/objects-Release/QJpegPlugin_init/QJpegPlugin_init.cpp.o",
    ],
    target_compatible_with = _FILC_ARM64,
    alwayslink = True,
)

cc_library(
    name = "imageformats_plugins",
    srcs = [
        "plugins/imageformats/libqgif.a",
        "plugins/imageformats/libqjpeg.a",
    ],
    target_compatible_with = _FILC_ARM64,
    deps = [
        ":bundled_jpeg",
        ":imageformats_plugins_init",
    ],
)

cc_library(
    name = "tls_plugins_init",
    srcs = [
        "plugins/tls/objects-Release/QTlsBackendOpenSSLPlugin_init/QTlsBackendOpenSSLPlugin_init.cpp.o",
    ],
    target_compatible_with = _FILC_ARM64,
    alwayslink = True,
)

cc_library(
    name = "tls_plugins",
    srcs = [
        "plugins/tls/libqopensslbackend.a",
    ],
    target_compatible_with = _FILC_ARM64,
    deps = [
        ":crypto",
        ":ssl",
        ":tls_plugins_init",
    ],
)

_EXTRA_DEPS = {
    "core": [
        ":crypto",
        ":pcre2_16",
        ":ssl",
        "@zlib",
    ],
    "gui": [
        ":bundled_gui",
        ":gui_resources",
        ":imageformats_plugins",
    ],
    "network": [
        ":crypto",
        ":ssl",
        ":tls_plugins",
    ],
}

[
    cc_library(
        name = "qt_%s_filc_arm64" % name,
        srcs = glob(
            ["lib/lib%s.a" % library_name],
            allow_empty = True,
        ),
        hdrs = glob(
            ["include/%s/**" % include_folder],
            allow_empty = True,
        ),
        defines = [qt_lib_define(include_folder)],
        includes = [
            "include",
            "include/%s" % include_folder,
        ],
        linkopts = [
            "-lm",
            "-ldl",
        ] if name == "core" else [],
        target_compatible_with = _FILC_ARM64,
        visibility = ["//visibility:public"],
        deps = [":%s_filc_arm64" % dependency.lstrip(":") for dependency in dependencies] + _EXTRA_DEPS.get(name, []),
    )
    for name, include_folder, library_name, dependencies in QT_LIBRARIES
]

cc_library(
    name = "qt_hdrs",
    hdrs = glob(["include/**"]),
    includes = ["include"],
    visibility = ["//visibility:public"],
)
