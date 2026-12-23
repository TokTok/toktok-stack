load("@rules_cc//cc:defs.bzl", "cc_library")

cc_library(
    name = "libpulseaudio",
    srcs = glob([
        "lib/libpulse.so*",
        "lib/libpulse-simple.so*",
    ]),
    hdrs = glob(["include/pulse/**/*.h"]),
    includes = ["include"],
    target_compatible_with = [
        "@platforms//os:linux",
        "@platforms//cpu:x86_64",
        "@zig_sdk//libc:unconstrained",
    ],
    visibility = ["//visibility:public"],
)
