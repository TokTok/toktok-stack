load("@rules_cc//cc:defs.bzl", "cc_library")

cc_library(
    name = "libpurple",
    srcs = glob(
        ["lib/libpurple.so*"],
        exclude = [
            "**/*.la",
            "**/*.py",
        ],
    ),
    hdrs = glob(["include/libpurple/**/*.h"]),
    includes = [
        "include",
        "include/libpurple",
    ],
    visibility = ["//visibility:public"],
    deps = [
        "@glib",
        "@gstreamer",
    ],
)
