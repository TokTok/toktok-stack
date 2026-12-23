load("@rules_cc//cc:defs.bzl", "cc_library")

COMMON_SRCS = glob([
    "src/*.c",
    "src/*.h",
])

WINDOWS_SRCS = glob([
    "src/win/*.c",
    "src/win/*.h",
])

UNIX_SRCS = glob(["src/unix/*.h"]) + [
    "src/unix/async.c",
    "src/unix/core.c",
    "src/unix/dl.c",
    "src/unix/fs.c",
    "src/unix/getaddrinfo.c",
    "src/unix/getnameinfo.c",
    "src/unix/loop.c",
    "src/unix/loop-watcher.c",
    "src/unix/pipe.c",
    "src/unix/poll.c",
    "src/unix/process.c",
    "src/unix/proctitle.c",
    "src/unix/random-devurandom.c",
    "src/unix/signal.c",
    "src/unix/stream.c",
    "src/unix/tcp.c",
    "src/unix/thread.c",
    "src/unix/tty.c",
    "src/unix/udp.c",
]

LINUX_SRCS = UNIX_SRCS + [
    "src/unix/linux.c",
    "src/unix/procfs-exepath.c",
    "src/unix/random-getrandom.c",
    "src/unix/random-sysctl-linux.c",
]

cc_library(
    name = "libuv",
    srcs = COMMON_SRCS + select({
        "@toktok//tools/config:android": LINUX_SRCS + ["src/unix/random-getentropy.c"],
        "@toktok//tools/config:linux": LINUX_SRCS,
        "@toktok//tools/config:macos": UNIX_SRCS + [
            "src/unix/bsd-ifaddrs.c",
            "src/unix/darwin.c",
            "src/unix/darwin-proctitle.c",
            "src/unix/fsevents.c",
            "src/unix/kqueue.c",
            "src/unix/random-getentropy.c",
        ],
        "@toktok//tools/config:windows": WINDOWS_SRCS,
    }),
    hdrs = glob(["include/**/*.h"]),
    copts = [
        "-I" + package_relative_label(":BUILD.bazel").workspace_root + "/src",
        "-fno-strict-aliasing",
        # src/win/tty.c compares chars with -1.
        "-fsigned-char",
    ] + select({
        "@toktok//tools/config:android": ["-Wno-unguarded-availability"],
        "//conditions:default": [],
    }),
    includes = ["include"],
    linkopts = select({
        "@toktok//tools/config:android": ["-ldl"],
        "@toktok//tools/config:linux": [
            "-ldl",
            "-lrt",
            "-pthread",
        ],
        "@toktok//tools/config:macos": [],
        "@toktok//tools/config:windows": [
            "-ladvapi32",
            # Zig doesn't have upstream's -lsynchronization.
            "-lapi-ms-win-core-synch-l1-2-0",
            "-ldbghelp",
            "-liphlpapi",
            "-lole32",
            "-lpsapi",
            "-lshell32",
            "-luser32",
            "-luserenv",
            "-lws2_32",
        ],
    }),
    local_defines = select({
        "@toktok//tools/config:windows": [
            "WIN32_LEAN_AND_MEAN",
            "_CRT_DECLARE_NONSTDC_NAMES=0",
        ],
        "//conditions:default": [
            "_FILE_OFFSET_BITS=64",
            "_LARGEFILE_SOURCE",
        ],
    }) + select({
        "@toktok//tools/config:android": [
            "_GNU_SOURCE",
            # libuv refers to posix_spawn, which needs API 28, but never calls it.
            "__ANDROID_UNAVAILABLE_SYMBOLS_ARE_WEAK__",
        ],
        "@toktok//tools/config:linux": [
            "_GNU_SOURCE",
            "_POSIX_C_SOURCE=200112",
        ],
        "@toktok//tools/config:macos": [
            "_DARWIN_UNLIMITED_SELECT=1",
            "_DARWIN_USE_64_BIT_INODE=1",
        ],
        "//conditions:default": [],
    }) + select({
        # Fil-C has no vfork, but fork works as well.
        "@toktok//tools/config:filc": ["vfork=fork"],
        "//conditions:default": [],
    }),
    visibility = ["//visibility:public"],
)
