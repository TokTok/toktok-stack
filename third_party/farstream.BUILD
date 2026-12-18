load("@rules_cc//cc:defs.bzl", "cc_library")

cc_library(
    name = "farstream",
    srcs = glob(
        ["lib/libfarstream-0.2.so*"],
        exclude = [
            "**/*.la",
            "**/*.py",
        ],
    ),
    hdrs = glob(["include/farstream-0.2/**/*.h"]),
    includes = ["include/farstream-0.2"],
    visibility = ["//visibility:public"],
    deps = [
        "@glib",
        "@gstreamer",
    ],
)
