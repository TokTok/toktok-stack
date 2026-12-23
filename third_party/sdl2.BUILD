load("@bazel_skylib//rules:copy_file.bzl", "copy_file")
load("@rules_cc//cc:defs.bzl", "cc_library", "objc_library")
load("@toktok//tools/configure:defs.bzl", "autotools_host_args", "configure_headers")

REPO_ROOT = package_relative_label(":BUILD.bazel").workspace_root

COPTS = [
    "-DSDL_VIDEO_OPENGL_EGL=0",
    "-DSDL_VIDEO_RENDER_OGL_ES2=0",
    "-DUSING_GENERATED_CONFIG_H",
]

configure_headers(
    name = "config",
    srcs = glob(["**/*"]),
    outs = {
        "SDL_config.h": "include/SDL_config.h",
    },
    args = autotools_host_args(),
    configure = "configure",
    output_groups = {
        "sdl_config_h": ["SDL_config.h"],
    },
    output_prefix = "config",
)

HDRS = glob(
    ["include/*.h"],
    exclude = ["include/SDL_config.h"],
)

[copy_file(
    name = "sdl2_hdr_" + hdr[len("include/"):],
    src = hdr,
    out = "include/SDL2/" + hdr[len("include/"):],
    allow_symlink = True,
) for hdr in HDRS]

copy_file(
    name = "sdl2_hdr_SDL_config.h",
    src = ":config_sdl_config_h",
    out = "include/SDL2/SDL_config.h",
    allow_symlink = True,
)

filegroup(
    name = "copy_headers",
    srcs = [":sdl2_hdr_SDL_config.h"] + [
        ":sdl2_hdr_" + hdr[len("include/"):]
        for hdr in HDRS
    ],
)

cc_library(
    name = "headers",
    hdrs = [
        ":config_sdl_config_h",
        ":copy_headers",
    ] + HDRS,
    copts = COPTS,
    includes = ["include"],
    deps = [":config"],
)

objc_library(
    name = "sdl2_osx",
    srcs = glob([
        "src/**/*.h",
        "src/*/macosx/*.c",
        "src/*/pthread/*.c",
    ]),
    copts = COPTS + ["-Wno-deprecated-declarations"],
    non_arc_srcs = glob(
        [
            "src/**/*.m",
        ],
        exclude = [
            "**/ios/**",
            "**/iphoneos/**",
            "src/hidapi/testgui/**",
        ],
    ),
    sdk_frameworks = [
        "AppKit",
        "Carbon",
        "CoreAudio",
        "CoreVideo",
        "ForceFeedback",
        "IOKit",
        "Metal",
    ],
    textual_hdrs = ["src/thread/generic/SDL_syssem.c"],
    deps = [":headers"],
)

cc_library(
    name = "sdl2_linux",
    srcs = glob(
        [
            "src/*/steam/*.h",
            "src/*/steam/*.c",
            "src/*/linux/*.h",
            "src/*/linux/*.c",
            "src/*/linux/*.cpp",
            "src/*/pthread/*.c",
        ],
        exclude = ["src/hidapi/linux/hid.cpp"],
    ),
    hdrs = glob(["src/**/*.h"]),
    linkopts = [
        "-ldl",
        "-lpthread",
    ],
    textual_hdrs = ["src/hidapi/linux/hid.c"],
    deps = [
        ":headers",
        "@x11",
        "@xcb",
    ],
)

cc_library(
    name = "sdl2_windows",
    srcs = glob(
        [
            "src/*/steam/*.h",
            "src/*/steam/*.c",
            "src/*/windows/*.h",
            "src/*/windows/*.c",
        ],
    ),
    hdrs = glob(["src/**/*.h"]),
    deps = [
        ":headers",
    ],
)

alias(
    name = "sdl2_sysdep",
    actual = select({
        "@toktok//tools/config:linux": ":sdl2_linux",
        "@toktok//tools/config:osx": ":sdl2_osx",
        "@toktok//tools/config:windows": ":sdl2_windows",
    }),
)

cc_library(
    name = "sdl2",
    srcs = glob(
        [
            "src/**/*.c",
            "src/**/*.h",
        ],
        exclude = [
            "src/hidapi/libusb/*",
            "src/main/**/*",
            "src/*/linux/*",
            "src/*/macosx/*",
            "src/*/windows/*",
            "src/*/qnx/*",
            "src/*/generic/*.c",
            "src/*/pthread/*.c",
            "src/video/SDL_egl.c",
            "src/hidapi/SDL_hidapi.c",
        ],
    ),
    hdrs = [
        ":config_sdl_config_h",
        ":copy_headers",
    ] + HDRS,
    copts = COPTS + [
        "-I" + REPO_ROOT + "/src/hidapi/hidapi",
    ],
    includes = ["include"],
    visibility = ["//visibility:public"],
    deps = [
        ":config",
        ":sdl2_sysdep",
    ] + select({
        "@toktok//tools/config:linux": [
            "@asound",
            "@glvnd",
            "@xcb",
            "@xext",
            "@xproto",
            "@xss",
            "@xxf86vm",
        ],
        "//conditions:default": [],
    }),
)
