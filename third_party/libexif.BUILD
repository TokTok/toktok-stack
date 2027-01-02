load("@bazel_skylib//rules:write_file.bzl", "write_file")
load("@rules_cc//cc:defs.bzl", "cc_library")
load("@toktok//tools/configure:defs.bzl", "autotools_host_args", "configure_headers")

configure_headers(
    name = "config",
    srcs = glob([
        "**/*.am",
        "**/*.in",
        "**/*.m4",
        "libexif/*/Makefile-files",
    ]) + [
        "AUTHORS",
        "COPYING",
        "ChangeLog",
        "NEWS",
        "README",
        "libexif/exif-data.h",
    ],
    outs = {"config.h": "config.h"},
    aclocal_m4 = ["@libtool//:libtool.m4"],
    args = [
        "--disable-docs",
        "--disable-nls",
    ] + autotools_host_args(),
    autoreconf = True,
    configure = "configure.ac",
    output_prefix = "config",
    tools = [
        "@autoconf",
        "@autoconf//:autoreconf",
        "@automake",
        "@automake//:aclocal",
        "@diffutils//:cmp",
        "@gettext//:bin/autopoint",
        "@libtool//:libtoolize",
        "@m4",
        "@xz//:bin/xz",
    ],
)

write_file(
    name = "_stdint_h",
    out = "libexif/_stdint.h",
    content = ["#include <stdint.h>"],
)

cc_library(
    name = "libexif",
    srcs = glob([
        "libexif/**/*.c",
        "libexif/**/*.h",
    ]),
    hdrs = [
        "libexif/_stdint.h",
        "libexif/exif.h",
        "libexif/exif-loader.h",
    ],
    copts = [
        "-w",  # disable all warnings.
        "-D_POSIX_C_SOURCE",  # localtime_r
        "-DLOCALEDIR='\"lib\"'",
        "-DGETTEXT_PACKAGE='\"libexif\"'",
    ],
    includes = ["."],
    visibility = ["//visibility:public"],
    deps = [":config"],
)
