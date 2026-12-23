load("@rules_cc//cc:defs.bzl", "cc_library")

cc_library(
    name = "pthread",
    linkopts = select({
        # Threads are part of the C library there.
        "@toktok//tools/config:android": [],
        "//conditions:default": ["-lpthread"],
    }),
    visibility = ["//visibility:public"],
)
