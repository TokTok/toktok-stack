load("@rules_cc//cc:defs.bzl", "cc_library")

cc_library(
    name = "gio_linux",
    srcs = glob([
        "lib/libEGL.so*",
        "lib/libGL.so*",
        "lib/libX11.so*",
        "lib/libX11-xcb.so*",
        "lib/libXcursor.so*",
        "lib/libXfixes.so*",
        "lib/libwayland-client.so*",
        "lib/libwayland-cursor.so*",
        "lib/libwayland-egl.so*",
        "lib/libxcb.so*",
        "lib/libxkbcommon.so*",
        "lib/libxkbcommon-x11.so*",
    ]),
    hdrs = glob(["include/**/*.h"]),
    includes = ["include"],
    target_compatible_with = [
        "@platforms//os:linux",
        "@platforms//cpu:x86_64",
        "@zig_sdk//libc:unconstrained",
    ],
    visibility = ["//visibility:public"],
    deps = ["@xproto"],
)
