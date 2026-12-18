load("@rules_cc//cc:defs.bzl", "cc_library")

cc_library(
    name = "irssi",
    hdrs = glob(["include/irssi/**/*.h"]),
    includes = ["include"],
    visibility = ["//visibility:public"],
    deps = [
        "@glib//:glib-2.0",
        "@glib//:gmodule-2.0",
    ],
)

exports_files(
    ["bin/irssi"],
    visibility = ["//visibility:public"],
)
