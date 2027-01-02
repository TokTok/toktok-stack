# Additional runtime and plugin filegroups appended to @qt_windows_mingw's BUILD.bazel.

filegroup(
    name = "llvm_mingw_runtime",
    srcs = [
        "bin/libc++.dll",
        "bin/libunwind.dll",
    ],
    visibility = ["//visibility:public"],
)

filegroup(
    name = "plugins_platforms",
    srcs = ["plugins/platforms/qwindows.dll"],
    visibility = ["//visibility:public"],
)

filegroup(
    name = "plugins_styles",
    srcs = glob(["plugins/styles/*.dll"]),
    visibility = ["//visibility:public"],
)

filegroup(
    name = "plugins_iconengines",
    srcs = glob(["plugins/iconengines/*.dll"]),
    visibility = ["//visibility:public"],
)

filegroup(
    name = "plugins_imageformats",
    srcs = glob(["plugins/imageformats/*.dll"]),
    visibility = ["//visibility:public"],
)

filegroup(
    name = "plugins_tls",
    srcs = ["plugins/tls/qschannelbackend.dll"],
    visibility = ["//visibility:public"],
)
