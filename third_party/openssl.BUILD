load("@rules_cc//cc:defs.bzl", "cc_library")

cc_library(
    name = "crypto",
    srcs = select({
        "@toktok//tools/config:macos": ["@openssl.out//:lib/libcrypto.3.dylib"],
        "//conditions:default": ["@openssl.out//:lib/libcrypto.so.3"],
    }),
    hdrs = glob(["include/openssl/*.h"]),
    strip_include_prefix = "include",
    visibility = ["//visibility:public"],
)

cc_library(
    name = "ssl",
    srcs = select({
        "@toktok//tools/config:macos": ["@openssl.out//:lib/libssl.3.dylib"],
        "//conditions:default": ["@openssl.out//:lib/libssl.so.3"],
    }),
    visibility = ["//visibility:public"],
    deps = [":crypto"],
)

alias(
    name = "openssl",
    actual = ":ssl",
    visibility = ["//visibility:public"],
)
