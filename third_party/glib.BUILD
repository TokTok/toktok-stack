load("@rules_cc//cc:defs.bzl", "cc_library")

cc_library(
    name = "glib",
    srcs = glob(
        [
            "lib/libglib-2.0.so*",
            "lib/libgobject-2.0.so*",
            "lib/libgmodule-2.0.so*",
        ],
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
)
