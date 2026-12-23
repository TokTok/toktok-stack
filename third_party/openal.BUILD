load("@rules_cc//cc:defs.bzl", "cc_binary", "cc_library", "objc_library")
load("@toktok//tools/configure:defs.bzl", "cmake_headers")

REPO_ROOT = package_relative_label(":BUILD.bazel").workspace_root

COPTS = [
    "-std=c++20",
    "-DAL_BUILD_LIBRARY",
    "-DAL_ALEXT_PROTOTYPES",
    "-DRESTRICT=__restrict",
    "-I" + REPO_ROOT,
    "-I" + REPO_ROOT + "/common",
    "-I" + REPO_ROOT + "/gsl/include",
    "-I" + REPO_ROOT + "/fmt-11.2.0/include",
    "-fexceptions",
    "-Wno-c++11-narrowing",
    "-Wno-deprecated-declarations",
] + select({
    "@toktok//tools/config:linux-x86_64-filc": [],
    "@toktok//tools/config:x86_64": ["-msse4.1"],
    "//conditions:default": [],
})

cmake_headers(
    name = "config",
    srcs = glob(["**/*"]),
    outs = {
        "config.h": "config.h",
        "config_backends.h": "config_backends.h",
        "config_simd.h": "config_simd.h",
        "version.h": "version.h",
    },
    args = [
        "-DALSOFT_EAX=OFF",
        "-DALSOFT_EMBED_HRTF_DATA=OFF",
        "-DALSOFT_EXAMPLES=OFF",
        "-DALSOFT_RTKIT=OFF",
        "-DALSOFT_TESTS=OFF",
        "-DALSOFT_UTILS=OFF",
        "-DALSOFT_BACKEND_DSOUND=OFF",
        "-DALSOFT_BACKEND_JACK=OFF",
        "-DALSOFT_BACKEND_OBOE=OFF",
        "-DALSOFT_BACKEND_PIPEWIRE=OFF",
        "-DALSOFT_BACKEND_PORTAUDIO=OFF",
        "-DALSOFT_BACKEND_PULSEAUDIO=OFF",
        "-DALSOFT_BACKEND_QSA=OFF",
        "-DALSOFT_BACKEND_SDL2=OFF",
        "-DALSOFT_BACKEND_SDL3=OFF",
        "-DALSOFT_BACKEND_SNDIO=OFF",
        "-DALSOFT_BACKEND_SOLARIS=OFF",
        "-DALSOFT_BACKEND_WAVE=ON",
        "-DALSOFT_CPUEXT_NEON=OFF",
    ] + select({
        "@toktok//tools/config:android": [
            "-DALSOFT_BACKEND_ALSA=OFF",
            "-DALSOFT_BACKEND_OPENSL=ON",
            "-DALSOFT_REQUIRE_OPENSL=ON",
            "-DALSOFT_BACKEND_OSS=OFF",
        ],
        "@toktok//tools/config:freebsd": [
            "-DALSOFT_BACKEND_ALSA=OFF",
            "-DALSOFT_BACKEND_OSS=ON",
            "-DALSOFT_REQUIRE_OSS=ON",
        ],
        "@toktok//tools/config:linux": [
            "-DALSOFT_BACKEND_ALSA=ON",
            "-DALSOFT_REQUIRE_ALSA=ON",
            "-DALSOFT_BACKEND_OSS=ON",
            "-DALSOFT_REQUIRE_OSS=ON",
            "-DALSA_INCLUDE_DIR={pkg_include:alsa}",
            "-DALSA_LIBRARY={pkg_lib:alsa}",
        ],
        "@toktok//tools/config:linux-x86_64-filc": [
            "-DALSOFT_BACKEND_ALSA=ON",
            "-DALSOFT_REQUIRE_ALSA=ON",
            "-DALSOFT_BACKEND_OSS=ON",
            "-DALSOFT_REQUIRE_OSS=ON",
            "-DALSOFT_DLOPEN=OFF",
            "-DALSOFT_CPUEXT_SSE=OFF",
            "-DALSOFT_CPUEXT_SSE2=OFF",
            "-DALSOFT_CPUEXT_SSE3=OFF",
            "-DALSOFT_CPUEXT_SSE4_1=OFF",
            "-DALSA_INCLUDE_DIR={pkg_include:alsa}",
            "-DALSA_LIBRARY={pkg_lib:alsa}",
        ],
        "@toktok//tools/config:osx": [
            "-DALSOFT_BACKEND_ALSA=OFF",
            "-DALSOFT_BACKEND_COREAUDIO=ON",
            "-DALSOFT_REQUIRE_COREAUDIO=ON",
            "-DALSOFT_BACKEND_OSS=OFF",
        ],
        "@toktok//tools/config:windows": [
            "-DALSOFT_BACKEND_ALSA=OFF",
            "-DALSOFT_BACKEND_OSS=OFF",
            "-DALSOFT_BACKEND_WASAPI=ON",
            "-DALSOFT_REQUIRE_WASAPI=ON",
            "-DALSOFT_BACKEND_WINMM=ON",
            "-DALSOFT_REQUIRE_WINMM=ON",
            "-DWINMM_LIBRARY=winmm",
        ],
    }),
    output_prefix = "config",
    pkg_deps = select({
        "@toktok//tools/config:linux": {
            "alsa": "@asound",
        },
        "@toktok//tools/config:linux-x86_64-filc": {
            "alsa": "@qt_filc_x86_64//:asound",
        },
        "//conditions:default": {},
    }),
)

cc_library(
    name = "alsoft_fmt",
    srcs = [
        "fmt-11.2.0/src/format.cc",
        "fmt-11.2.0/src/os.cc",
    ],
    hdrs = glob(["fmt-11.2.0/include/fmt/*.h"]),
    copts = [
        "-std=c++20",
        "-fexceptions",
    ],
    includes = ["fmt-11.2.0/include"],
)

cc_library(
    name = "alsoft_gsl",
    hdrs = glob(["gsl/include/gsl/*"]),
    includes = ["gsl/include"],
)

cc_library(
    name = "openal_generic",
    srcs = glob(
        [
            "al/*.cpp",
            "al/*.h",
            "al/effects/*.cpp",
            "al/effects/*.h",
            "alc/*.cpp",
            "alc/*.h",
            "alc/*.hpp",
            "alc/backends/*.h",
            "alc/backends/*.hpp",
            "alc/effects/*.cpp",
            "alc/effects/*.h",
            "common/*.cpp",
            "common/*.h",
            "common/*.hpp",
            "core/*.cpp",
            "core/*.h",
            "core/*.hpp",
            "core/effects/*.h",
            "core/filters/*.cpp",
            "core/filters/*.h",
            "core/mixer/*.cpp",
            "core/mixer/*.h",
        ],
        exclude = [
            "al/eax.cpp",
            "core/rtkit.cpp",
            "**/*_neon.*",
            "**/*_sse*.*",
        ],
    ) + select({
        "@toktok//tools/config:linux-x86_64-filc": [],
        "@toktok//tools/config:x86_64": glob(["core/mixer/*_sse*.cpp"]),
        "//conditions:default": [],
    }) + [
        "alc/backends/base.cpp",
        "alc/backends/loopback.cpp",
        "alc/backends/null.cpp",
        "alc/backends/wave.cpp",
    ] + select({
        "@toktok//tools/config:android": [
            "alc/backends/opensl.cpp",
        ],
        "@toktok//tools/config:freebsd": [
            "alc/backends/oss.cpp",
        ],
        "@toktok//tools/config:linux": [
            "alc/backends/alsa.cpp",
            "alc/backends/oss.cpp",
        ],
        "@toktok//tools/config:osx": [],
        "@toktok//tools/config:windows": [
            "alc/backends/wasapi.cpp",
            "alc/backends/winmm.cpp",
        ],
    }),
    hdrs = glob(["include/AL/*.h"]),
    copts = COPTS,
    defines = ["AL_LIBTYPE_STATIC"],
    linkopts = select({
        "@toktok//tools/config:android": [
            "-ldl",
            "-lOpenSLES",
        ],
        "@toktok//tools/config:windows": [
            "-lavrt",
            "-lole32",
            "-luuid",
            "-lwinmm",
        ],
        "//conditions:default": ["-ldl"],
    }),
    strip_include_prefix = "include",
    deps = [
        ":alsoft_fmt",
        ":alsoft_gsl",
        ":config",
    ] + select({
        "@toktok//tools/config:linux": ["@asound"],
        "@toktok//tools/config:linux-x86_64-filc": ["@qt_filc_x86_64//:asound"],
        "//conditions:default": [],
    }),
)

objc_library(
    name = "openal_osx",
    srcs = [
        "alc/backends/coreaudio.cpp",
        "alc/backends/coreaudio.h",
    ],
    copts = COPTS,
    sdk_frameworks = [
        "AudioToolbox",
        "CoreAudio",
    ],
    deps = [
        ":alsoft_fmt",
        ":config",
        ":openal_generic",
    ],
)

alias(
    name = "openal",
    actual = select({
        "@toktok//tools/config:android": ":openal_generic",
        "@toktok//tools/config:freebsd": ":openal_generic",
        "@toktok//tools/config:linux": ":openal_generic",
        "@toktok//tools/config:osx": ":openal_osx",
        "@toktok//tools/config:windows": ":openal_generic",
    }),
    visibility = ["//visibility:public"],
)

cc_binary(
    name = "alrecord",
    srcs = [
        "examples/alrecord.c",
        "examples/common/alhelpers.c",
        "examples/common/alhelpers.h",
    ],
    copts = ["-D_POSIX_C_SOURCE=199309L"],
    deps = [":openal"],
)
