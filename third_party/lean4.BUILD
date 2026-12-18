load("@rules_cc//cc:defs.bzl", "cc_import", "cc_library")

package(default_visibility = ["//visibility:public"])

exports_files(["bin/lean"])

# The runtime and `Init` need each other, so a linker that reads archives in
# order can't take them one after the other. We link both whole.
cc_import(
    name = "leanrt",
    static_library = "lib/lean/libleanrt.a",
    visibility = ["//visibility:private"],
    alwayslink = True,
)

cc_import(
    name = "init",
    static_library = "lib/lean/libInit.a",
    visibility = ["//visibility:private"],
    alwayslink = True,
)

cc_import(
    name = "std",
    static_library = "lib/lean/libStd.a",
    visibility = ["//visibility:private"],
    deps = [
        ":init",
        ":leanrt",
    ],
)

cc_library(
    name = "lean4",
    hdrs = glob(["include/lean/*.h"]),
    includes = ["include"],
    linkopts = [
        "-lstdc++",
        "-lm",
        "-ldl",
        "-pthread",
    ],
    deps = [
        ":init",
        ":leanrt",
        ":std",
        "@gmp",
        "@libuv",
    ],
)
