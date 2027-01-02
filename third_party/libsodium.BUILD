load("@bazel_skylib//rules:copy_file.bzl", "copy_file")
load("@rules_cc//cc:defs.bzl", "cc_library")
load("@toktok//tools/configure:defs.bzl", "autotools_host_args", "configure_headers", "makefile_defs_header")

configure_headers(
    name = "sodium_configure",
    srcs = glob([
        "**/*.in",
        "build-aux/*",
        "m4/*",
    ]) + [
        "src/libsodium/sodium/version.c",
    ],
    outs = {
        "Makefile": "Makefile",
        "include/sodium/version.h": "src/libsodium/include/sodium/version.h",
    },
    args = autotools_host_args() + select({
        "@toktok//tools/config:android-armv7": ["--disable-asm"],
        "@toktok//tools/config:linux-x86_64-filc": ["--disable-asm"],
        "@toktok//tools/config:linux-x86_64-msan": ["--disable-asm"],
        "//conditions:default": [],
    }),
    c_headers = ["include/sodium/version.h"],
    configure = "configure",
    output_groups = {
        "makefile": ["Makefile"],
        "version_h": ["include/sodium/version.h"],
    },
    output_prefix = "config",
)

makefile_defs_header(
    name = "config",
    out = "sodium_config.h",
    # Under --config=msan, strip HAVE_*INTRIN_H so SIMD dispatchers pick the
    # pure-C fallbacks (MSan can't track shadow memory across SIMD asm/intrinsics).
    exclude_regex = select({
        "@toktok//tools/config:linux-x86_64-filc": ["^HAVE_[A-Z0-9]*INTRIN_H$"],
        "@toktok//tools/config:linux-x86_64-msan": ["^HAVE_[A-Z0-9]*INTRIN_H$"],
        # Zig's bundled CRT exposes memset_explicit, which mingw-w64 14.0.0's
        # libmingwex.a (used by the Rust Windows GNU linker) does not define;
        # libsodium falls back to Windows SecureZeroMemory when unset.
        "@toktok//tools/config:windows-x86_64": ["^HAVE_MEMSET_EXPLICIT$"],
        "//conditions:default": [],
    }),
    makefile = ":sodium_configure_makefile",
)

HEADERS = glob(
    ["src/libsodium/include/**/*.h"],
    exclude = ["src/libsodium/include/sodium/version.h"],
)

copy_file(
    name = "version_h",
    src = ":sodium_configure_version_h",
    out = "src/libsodium/include/sodium/version.h",
    allow_symlink = True,
)

filegroup(
    name = "headers",
    srcs = HEADERS + [":version_h"],
    visibility = ["//visibility:public"],
)

SRCS_X86_64 = [
    "src/libsodium/**/*-avx2.c",
    "src/libsodium/**/*-avx512.c",
    "src/libsodium/**/*-avx512f.c",
    "src/libsodium/**/sse/*.c",
    "src/libsodium/**/*-sse41.c",
    "src/libsodium/**/*-ssse3.c",
]

# Only libsodium's own sources include their headers by bare name ("core.h").
_ROOT = package_relative_label(":BUILD.bazel").workspace_root

cc_library(
    name = "libsodium",
    srcs = [":config"] + glob(
        [
            "src/libsodium/**/*.h",
            "src/libsodium/**/*.c",
        ],
        exclude = SRCS_X86_64,
    ) + select({
        "@toktok//tools/config:arm64": [],
        "@toktok//tools/config:armv7": [],
        "@toktok//tools/config:linux-x86_64": glob(SRCS_X86_64 + ["src/libsodium/**/*.S"]),
        "@toktok//tools/config:linux-x86_64-filc": [],
        "@toktok//tools/config:linux-x86_64-msan": [],
        "@toktok//tools/config:windows-x86_64": glob(SRCS_X86_64),
    }),
    hdrs = [":headers"],
    copts = [
        "-std=gnu23",
        "-DSODIUM_DLL_EXPORT",
        "-I%s/src/libsodium/include/sodium" % _ROOT,
        "-I$(BINDIR)/%s/src/libsodium/include/sodium" % _ROOT,
        "-include $(execpath :config)",
        "-Wno-strict-aliasing",
        "-Wno-unknown-pragmas",
        "-Wno-unused",
    ] + select({
        "@toktok//tools/config:arm64": [],
        "@toktok//tools/config:armv7": [],
        "@toktok//tools/config:linux-x86_64-filc": [],
        "@toktok//tools/config:linux-x86_64-msan": [],
        "@toktok//tools/config:x86_64": [
            "-maes",
            "-mpclmul",
            "-mrdrnd",
            "-mssse3",
        ],
    }) + select({
        # Zig's mingw headers fortify memcpy into __memcpy_chk (requiring libssp
        # which conflicts with mingw-w64 14.0's built-in stack protector).
        "@toktok//tools/config:windows-x86_64": ["-U_FORTIFY_SOURCE"],
        "//conditions:default": [],
    }),
    defines = ["SODIUM_STATIC"],
    linkopts = select({
        "@toktok//tools/config:windows": ["-ladvapi32"],
        "//conditions:default": [],
    }),
    strip_include_prefix = "src/libsodium/include",
    textual_hdrs = glob(["src/libsodium/**/*.S"]),
    visibility = ["//visibility:public"],
)
