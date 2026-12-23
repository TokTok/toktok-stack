load("@rules_cc//cc:defs.bzl", "cc_library")

# The Lean runtime and standard library, compiled for the target platform from
# the sources that //tools/workspace:lean4_runtime.nix prepares.
#
# They need each other, so a linker that reads archives in order can't take them
# one after the other. This is why they are in one library.
cc_library(
    name = "lean4",
    srcs = glob(
        [
            "library/*.c",
            "runtime/**/*.cpp",
            "runtime/**/*.h",
            "util/*.h",
        ],
        exclude = [
            # We use the system's allocator and don't need TLS.
            "runtime/mimalloc.cpp",
            "runtime/openssl.cpp",
        ],
    ) + ["include/githash.h"],
    hdrs = glob(["include/lean/*.h"]),
    copts = [
        "-I" + package_relative_label(":BUILD.bazel").workspace_root,
        "-fexceptions",
        # Lean promises exact floating-point results.
        "-ffp-contract=off",
        # Upstream's warnings aren't ours to fix.
        "-w",
    ],
    includes = ["include"],
    # GHC links our Haskell programs as C, so we name the C++ library here.
    linkopts = select({
        "@toktok//tools/config:android": [
            "-lc++_static",
            "-lc++abi",
        ],
        "@toktok//tools/config:linux": ["-lstdc++"],
        "@toktok//tools/config:windows": [
            "-lbcrypt",
            # Lean programs recurse deeply. This is upstream's stack size.
            "-Wl,--stack,104857600",
        ],
        "//conditions:default": [],
    }),
    linkstatic = True,
    local_defines = [
        "LEAN_MULTI_THREAD",
        "NDEBUG",
    ] + select({
        "@toktok//tools/config:windows": [
            "LEAN_WINDOWS",
            "LEAN_WIN_STACK_SIZE=104857600",
            "WIN32_LEAN_AND_MEAN",
        ],
        "//conditions:default": [],
    }),
    visibility = ["//visibility:public"],
    deps = ["@libuv"] + select({
        "@toktok//tools/config:windows": ["@toktok//third_party/lean:icu"],
        "//conditions:default": [],
    }),
)
