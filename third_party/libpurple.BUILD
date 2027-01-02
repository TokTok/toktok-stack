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
    target_compatible_with = [
        "@platforms//os:linux",
        "@platforms//cpu:x86_64",
    ],
    visibility = ["//visibility:public"],
    deps = [
        "@glib",
        "@gstreamer",
    ],
)
