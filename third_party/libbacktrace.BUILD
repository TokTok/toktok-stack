load("@rules_cc//cc:defs.bzl", "cc_library")
load("@toktok//tools/configure:defs.bzl", "autotools_host_args", "configure_headers")

configure_headers(
    name = "config",
    srcs = [
        "Makefile.in",
        "backtrace.h",
        "backtrace-supported.h.in",
        "config.guess",
        "config.h.in",
        "config.sub",
        "filetype.awk",
        "install-debuginfo-for-buildid.sh.in",
        "install-sh",
        "missing",
    ],
    outs = {
        "backtrace-supported.h": "backtrace-supported.h",
        "config.h": "config.h",
    },
    args = autotools_host_args(),
    configure = "configure",
    output_prefix = "config",
)

cc_library(
    name = "libbacktrace",
    srcs = [
        "alloc.c",
        "atomic.c",
        "backtrace.c",
        "backtrace.h",
        "dwarf.c",
        "fileline.c",
        "filenames.h",
        "internal.h",
        "posix.c",
        "print.c",
        "read.c",
        "sort.c",
        "state.c",
    ] + select({
        "@platforms//os:osx": ["macho.c"],
        "@platforms//os:windows": ["pecoff.c"],
        "//conditions:default": ["elf.c"],
    }),
    hdrs = ["backtrace.h"],
    visibility = ["//visibility:public"],
    deps = [":config"],
)
