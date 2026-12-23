load("@rules_cc//cc:defs.bzl", "cc_library")
load("@toktok//tools/configure:defs.bzl", "autotools_host_args", "configure_headers")

REPO_ROOT = package_relative_label(":BUILD.bazel").workspace_root

PRIVATE_INCLUDES = [
    "celt",
    "silk",
    "silk/float",
]

configure_headers(
    name = "config",
    srcs = glob([
        "*.mk",
        "**/*.am",
        "**/*.in",
    ]) + [
        "AUTHORS",
        "COPYING",
        "ChangeLog",
        "NEWS",
        "README",
        "m4/as-gcc-inline-assembly.m4",
        "m4/opus-intrinsics.m4",
        "src/opus_encoder.c",
    ],
    outs = {"config.h": "config.h"},
    aclocal_m4 = ["@libtool//:libtool.m4"],
    args = [
        "--disable-doc",
        "--disable-extra-programs",
    ] + autotools_host_args() + select({
        "@toktok//tools/config:arm64": ["--disable-intrinsics"],
        "@toktok//tools/config:armv7": [
            "--disable-asm",
            "--disable-intrinsics",
            "--disable-rtcd",
        ],
        "@toktok//tools/config:linux-arm64-filc": [
            "--disable-asm",
            "--disable-intrinsics",
            "--disable-rtcd",
        ],
        "@toktok//tools/config:linux-x86_64-filc": [
            "--disable-asm",
            "--disable-intrinsics",
            "--disable-rtcd",
        ],
        "//conditions:default": [],
    }),
    autoreconf = True,
    configure = "configure.ac",
    output_prefix = "config",
    tools = [
        "@autoconf",
        "@autoconf//:autoreconf",
        "@automake",
        "@automake//:aclocal",
        "@diffutils//:cmp",
        "@libtool//:libtoolize",
        "@m4",
    ],
)

HDRS = glob(["include/*.h"])

filegroup(
    name = "headers",
    srcs = HDRS,
    visibility = ["//visibility:public"],
)

cc_library(
    name = "opus",
    srcs = glob(
        [
            "celt/*.c",
            "silk/*.c",
            "silk/float/*.c",
            "**/*.h",
        ],
        exclude = [
            "celt/opus_custom_demo.c",
        ],
    ) + [
        "src/analysis.c",
        "src/extensions.c",
        "src/mlp.c",
        "src/mlp_data.c",
        "src/opus.c",
        "src/opus_decoder.c",
        "src/opus_encoder.c",
        "src/opus_multistream.c",
        "src/opus_multistream_decoder.c",
        "src/opus_multistream_encoder.c",
        "src/repacketizer.c",
    ] + select({
        "@toktok//tools/config:arm64": [
            "celt/arm/armcpu.c",
        ],
        "@toktok//tools/config:armv7": [],
        "@toktok//tools/config:linux-arm64-filc": [],
        "@toktok//tools/config:linux-x86_64-filc": [],
        "@toktok//tools/config:x86_64": [
            "celt/x86/pitch_sse.c",
            "celt/x86/pitch_sse2.c",
            "celt/x86/pitch_sse4_1.c",
            "celt/x86/vq_sse2.c",
            "celt/x86/x86_celt_map.c",
            "celt/x86/x86cpu.c",
            "silk/x86/NSQ_del_dec_sse4_1.c",
            "silk/x86/NSQ_sse4_1.c",
            "silk/x86/VAD_sse4_1.c",
            "silk/x86/VQ_WMat_EC_sse4_1.c",
            "silk/x86/x86_silk_map.c",
        ],
    }),
    hdrs = HDRS,
    copts = [
        "-DHAVE_CONFIG_H",
    ] + ["-I%s/%s" % (REPO_ROOT, d) for d in PRIVATE_INCLUDES],
    includes = ["include"],
    linkopts = select({
        "@toktok//tools/config:android": ["-lm"],
        "@toktok//tools/config:freebsd": [],
        "@toktok//tools/config:ios": [],
        "@toktok//tools/config:linux": ["-lm"],
        "@toktok//tools/config:osx": [],
        "@toktok//tools/config:windows": [],
    }),
    visibility = ["//visibility:public"],
    deps = [":config"],
)
