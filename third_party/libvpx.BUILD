load("@bazel_skylib//rules:write_file.bzl", "write_file")
load("@rules_cc//cc:defs.bzl", "cc_library")
load("@toktok//third_party/yasm:build_defs.bzl", "asm_library")
load("@toktok//tools/configure:defs.bzl", "configure_headers")

REPO_ROOT = package_relative_label(":BUILD.bazel").workspace_root

_VPX_TARGETS = {
    "@toktok//tools/config:android-arm64": "arm64-linux-gcc",
    "@toktok//tools/config:android-armv7": "generic-gnu",
    # The iOS target of libvpx sets its own SDK and can't do simulators.
    "@toktok//tools/config:ios-arm64": "arm64-darwin23-gcc",
    "@toktok//tools/config:linux-arm64": "arm64-linux-gcc",
    "@toktok//tools/config:linux-arm64-filc": "generic-gnu",
    "@toktok//tools/config:linux-x86_64": "x86_64-linux-gcc",
    "@toktok//tools/config:linux-x86_64-filc": "generic-gnu",
    "@toktok//tools/config:linux-x86_64-msan": "generic-gnu",
    "@toktok//tools/config:macos-arm64": "arm64-darwin23-gcc",
    "@toktok//tools/config:windows-x86_64": "x86_64-win64-gcc",
}

configure_headers(
    name = "config",
    srcs = glob(["**/*"]),
    outs = select({
        cfg: {
            "libs.mk": "libs-%s.mk" % target,
            "vpx_config.h": "vpx_config.h",
            "vpx_version.h": "vpx_version.h",
        }
        for cfg, target in _VPX_TARGETS.items()
    }),
    args = [
        "--disable-avx512",
        "--disable-docs",
        "--disable-examples",
        "--disable-tools",
        "--disable-unit-tests",
        "--disable-webm-io",
        "--enable-error-concealment",
        "--enable-pic",
        "--enable-postproc",
        "--enable-vp9-highbitdepth",
        "--enable-vp9-postproc",
        "--enable-vp9-temporal-denoising",
    ] + select({
        "@toktok//tools/config:windows": [],
        "//conditions:default": ["--enable-shared"],
    }) + select({
        cfg: ["--target=" + target] + (["--as=yasm"] if target.startswith("x86_64-") else [])
        for cfg, target in _VPX_TARGETS.items()
    }),
    c_headers = [
        "vpx_config.h",
        "vpx_version.h",
    ],
    configure = "configure",
    make_targets = ["vpx_version.h"],
    optional_outs = {
        "vpx_config.asm": "vpx_config.asm",
    },
    output_groups = {
        "asm": ["vpx_config.asm"],
        "mk": ["libs.mk"],
    },
    output_prefix = "config",
    tool_names = {
        "diff": "@diffutils//:diff",
        "perl": "@perl",
        "yasm": "@yasm",
    },
)

asm_library(
    name = "assemblies",
    srcs = glob([
        "vp*/**/x86/*.asm",
    ]) + [
        "vpx_ports/float_control_word.asm",
    ] + select({
        "@toktok//tools/config:linux": [],
        "@toktok//tools/config:windows": ["vpx_ports/emms_mmx.asm"],
    }),
    hdrs = [
        "third_party/x86inc/x86inc.asm",
        "vpx_dsp/x86/bitdepth_conversion_sse2.asm",
        "vpx_ports/x86_abi_support.asm",
        ":config_asm",
    ],
    archive = False,
    asmopts = [
        "-I$(GENDIR)/" + REPO_ROOT,  # Generated headers.
        "-I$(BINDIR)/" + REPO_ROOT + "/config",
        "-I" + REPO_ROOT,
    ],
)

RTCDS = [
    ("vp8", "vp8/common/rtcd_defs.pl"),
    ("vp9", "vp9/common/vp9_rtcd_defs.pl"),
    ("vpx_dsp", "vpx_dsp/vpx_dsp_rtcd_defs.pl"),
    ("vpx_scale", "vpx_scale/vpx_scale_rtcd.pl"),
]

[genrule(
    name = "%s_rtcd" % mod,
    srcs = [
        "build/make/rtcd.pl",
        ":config_mk",
        defs,
    ],
    outs = ["%s_rtcd.h" % mod],
    cmd = " ".join([
        "$(execpath @perl)",
        "$(execpath build/make/rtcd.pl)",
        "--sym=%s_rtcd" % mod,
        "--disable-avx512",
        "--config=$(execpath :config_mk)",
    ]) + select({
        "@toktok//tools/config:arm64": " --arch=arm64",
        "@toktok//tools/config:armv7": " --arch=generic",
        "@toktok//tools/config:linux-arm64-filc": " --arch=generic",
        "@toktok//tools/config:linux-x86_64-filc": " --arch=generic",
        # msan can't see what assembly writes, so it gets the C functions.
        "@toktok//tools/config:linux-x86_64-msan": " --arch=generic",
        "@toktok//tools/config:x86_64": " --arch=x86_64",
    }) + " $(execpath %s) > $@" % defs,
    tools = ["@perl"],
) for mod, defs in RTCDS]

HDRS = glob(["**/*.h"]) + ["%s_rtcd.h" % mod for mod, _ in RTCDS]

cc_library(
    name = "headers_private",
    hdrs = HDRS,
    deps = [":config"],
)

filegroup(
    name = "headers",
    srcs = HDRS,
    visibility = ["//visibility:public"],
)

# Written by configure, called by ffmpeg.
write_file(
    name = "vpx_config_c",
    out = "vpx_config.c",
    content = [
        '#include "vpx/vpx_codec.h"',
        'const char *vpx_codec_build_config(void) { return ""; }',
    ],
)

cc_library(
    name = "libvpx",
    srcs = [":vpx_config_c"] + glob(
        ["vp*/**/*.c"],
        exclude = [
            "**/arm/**",
            "**/loongarch/**",
            "**/mips/**",
            "**/ppc/**",
            "**/x86/**",
            "vp8/encoder/mr_dissim.c",
            # Only for --enable-internal-stats, which writes files.
            "vp9/encoder/vp9_blockiness.c",
            "vpx_dsp/fastssim.c",
            "vpx_dsp/psnrhvs.c",
            "vpx_dsp/ssim.c",
            "vpx_ports/aarch32_cpudetect.c",
            "vpx_ports/aarch64_cpudetect.c",
            "vpx_ports/loongarch_cpudetect.c",
            "vpx_ports/mips_cpudetect.c",
            "vpx_ports/ppc_cpudetect.c",
            "vpx_ports/emms_mmx.c",
        ],
    ) + select({
        "@toktok//tools/config:arm64": glob(
            ["vp*/**/arm/**/*.c"],
            exclude = ["vpx_dsp/arm/vpx_convolve8_neon_asm.c"],
        ) + ["vpx_ports/aarch64_cpudetect.c"],
        "@toktok//tools/config:armv7": [],
        "@toktok//tools/config:linux-arm64-filc": [],
        "@toktok//tools/config:linux-x86_64-filc": [],
        "@toktok//tools/config:linux-x86_64-msan": [],
        "@toktok//tools/config:x86_64": glob(
            ["vp*/**/x86/**/*.c"],
            exclude = ["**/*_avx512.c"],
        ) + [
            "vpx_ports/emms_mmx.c",
            ":assemblies",
        ],
    }),
    hdrs = [
        "vpx/vp8cx.h",
        "vpx/vp8dx.h",
        "vpx/vpx_decoder.h",
        "vpx/vpx_encoder.h",
        "vpx/vpx_image.h",
    ],
    copts = select({
        # Without -O2, phones are too slow for video calls.
        "@toktok//tools/config:android": [
            "-O2",
            "-fvisibility=protected",
        ],
        "@toktok//tools/config:ios": [
            "-O2",
            "-fvisibility=protected",
        ],
        "@toktok//tools/config:windows": [],
        "//conditions:default": ["-fvisibility=protected"],
    }),
    includes = ["."],
    linkopts = select({
        "@toktok//tools/config:windows": [],
        "//conditions:default": ["-lm"],
    }),
    visibility = ["//visibility:public"],
    deps = [
        ":config",
        ":headers_private",
        "@pthread",
    ],
)
