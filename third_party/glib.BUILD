load("@rules_cc//cc:defs.bzl", "cc_library")

cc_library(
    name = "glib-2.0",
    srcs = glob(
        ["lib/libglib-2.0.so*"],
        exclude = ["**/*.py"],
    ),
    hdrs = [
        "include/glib-2.0/glib.h",
        "include/glib-2.0/glib-unix.h",
    ] + glob([
        "include/glib-2.0/glib/**/*.h",
        "lib/glib-2.0/include/**/*.h",
    ]),
    includes = [
        "include/glib-2.0",
        "lib/glib-2.0/include",
    ],
    visibility = ["//visibility:public"],
)

cc_library(
    name = "gmodule-2.0",
    srcs = glob(
        ["lib/libgmodule-2.0.so*"],
        exclude = ["**/*.py"],
    ),
    hdrs = [
        "include/glib-2.0/gmodule.h",
    ] + glob([
        "include/glib-2.0/gmodule/**/*.h",
    ]),
    includes = ["include/glib-2.0"],
    visibility = ["//visibility:public"],
    deps = [":glib-2.0"],
)

cc_library(
    name = "glib",
    srcs = glob(
        ["lib/libgobject-2.0.so*"],
        exclude = ["**/*.py"],
    ),
    hdrs = glob([
        "include/glib-2.0/**/*.h",
        "lib/glib-2.0/include/**/*.h",
    ]),
    includes = [
        "include/glib-2.0",
        "lib/glib-2.0/include",
    ],
    visibility = ["//visibility:public"],
    deps = [
        ":glib-2.0",
        ":gmodule-2.0",
    ],
)
