load("@rules_cc//cc:cc_library.bzl", "cc_library")
load("@rules_qt//extension/qt:qt_libraries.bzl", "QT_LIBRARIES", "qt_lib_define")

_FILC_X86_64 = [
    "@platforms//os:linux",
    "@platforms//cpu:x86_64",
    "@rules_qt//:filc",
]

cc_library(
    name = "crypto",
    srcs = glob(["lib/libcrypto.so*"]),
    hdrs = glob(["include/openssl/**"]),
    data = glob(["lib/libcrypto.so*"]),
    includes = ["include"],
    target_compatible_with = _FILC_X86_64,
    visibility = ["//visibility:public"],
)

cc_library(
    name = "ssl",
    srcs = glob(["lib/libssl.so*"]),
    data = glob(["lib/libssl.so*"]),
    target_compatible_with = _FILC_X86_64,
    visibility = ["//visibility:public"],
    deps = [":crypto"],
)

cc_library(
    name = "x11",
    srcs = glob(["lib/libX11.so*"]),
    hdrs = glob(["include/X11/**"]),
    data = glob(["lib/libX11.so*"]),
    includes = ["include"],
    target_compatible_with = _FILC_X86_64,
    visibility = ["//visibility:public"],
)

cc_library(
    name = "xss",
    srcs = glob(["lib/libXss.so*"]),
    hdrs = ["include/X11/extensions/scrnsaver.h"],
    data = glob(["lib/libXss.so*"]),
    includes = ["include"],
    target_compatible_with = _FILC_X86_64,
    visibility = ["//visibility:public"],
    deps = [":x11"],
)

cc_library(
    name = "asound",
    srcs = glob(["lib/libasound.so*"]),
    hdrs = glob(["include/alsa/**"]),
    data = glob(["lib/libasound.so*"]),
    includes = ["include"],
    target_compatible_with = _FILC_X86_64,
    visibility = ["//visibility:public"],
)

[
    cc_library(
        name = "qt_%s_filc_x86_64" % name,
        srcs = glob(
            ["lib/lib%s.so*" % library_name],
            allow_empty = True,
        ),
        hdrs = glob(
            ["include/%s/**" % include_folder],
            allow_empty = True,
        ),
        data = glob(
            ["lib/lib%s.so*" % library_name],
            allow_empty = True,
        ),
        defines = [qt_lib_define(include_folder)],
        includes = [
            "include",
            "include/%s" % include_folder,
        ],
        target_compatible_with = _FILC_X86_64,
        visibility = ["//visibility:public"],
        deps = [":%s_filc_x86_64" % dependency.lstrip(":") for dependency in dependencies],
    )
    for name, include_folder, library_name, dependencies in QT_LIBRARIES
]

cc_library(
    name = "qt_hdrs",
    hdrs = glob(["include/**"]),
    includes = ["include"],
    visibility = ["//visibility:public"],
)

filegroup(
    name = "plugin_files",
    srcs = glob(
        ["plugins/**/*"],
        allow_empty = True,
    ),
    visibility = ["//visibility:public"],
)

filegroup(
    name = "lib_files",
    srcs = glob(
        ["lib/**/*.so*"],
        allow_empty = True,
    ),
    visibility = ["//visibility:public"],
)

filegroup(
    name = "qml_files",
    srcs = glob(
        ["qml/**/*"],
        allow_empty = True,
    ),
    visibility = ["//visibility:public"],
)

filegroup(
    name = "modules_files",
    srcs = glob(
        ["modules/**/*"],
        allow_empty = True,
    ),
    visibility = ["//visibility:public"],
)

filegroup(
    name = "metatypes_files",
    srcs = glob(
        ["metatypes/**/*"],
        allow_empty = True,
    ),
    visibility = ["//visibility:public"],
)

exports_files(
    [
        "qml",
        "plugins",
        "lib",
    ],
    visibility = ["//visibility:public"],
)
