load("@rules_cc//cc:defs.bzl", "cc_library")
load("@toktok//tools/configure:defs.bzl", "cmake_headers")

cmake_headers(
    name = "config",
    srcs = glob(["**/*"]),
    outs = {"platform.hpp": "platform.hpp"},
    args = [
        "-DBUILD_SHARED=OFF",
        "-DBUILD_STATIC=ON",
        "-DBUILD_TESTS=OFF",
        "-DENABLE_CURVE=OFF",
        "-DENABLE_DRAFTS=OFF",
        "-DWITH_DOCS=OFF",
        "-DWITH_PERF_TOOL=OFF",
    ] + select({
        # CMake can't run test programs when cross-compiling and would report
        # these as unsupported, so state the results.
        "@toktok//tools/config:linux": [
            "-DZMQ_HAVE_EVENTFD_CLOEXEC=1",
            "-DZMQ_HAVE_SOCK_CLOEXEC=1",
            "-DZMQ_HAVE_SO_KEEPALIVE=1",
            "-DZMQ_HAVE_TCP_KEEPCNT=1",
            "-DZMQ_HAVE_TCP_KEEPIDLE=1",
            "-DZMQ_HAVE_TCP_KEEPINTVL=1",
            "-DZMQ_HAVE_TIPC=1",
        ],
        "@toktok//tools/config:windows": [
            "-DPOLLER=select",
            # MinGW has afunix.h, but libzmq only uses it with MSVC.
            "-DZMQ_HAVE_IPC=0",
        ],
        "//conditions:default": [],
    }),
    output_prefix = "config",
)

cc_library(
    name = "libzmq",
    srcs = glob(
        [
            "src/*.cpp",
            "src/*.h",
            "src/*.hpp",
        ],
        exclude = [
            "test/*",
            "src/ws_*.cpp",
            "src/wss_*.cpp",
        ],
    ),
    hdrs = [
        "include/zmq.h",
        "include/zmq_utils.h",
    ],
    copts = [
        "-fexceptions",  # Needed to catch std::bad_alloc.
    ],
    defines = ["ZMQ_STATIC"],
    includes = ["include"],
    visibility = ["//visibility:public"],
    deps = [
        ":config",
        "@libsodium",
        "@pthread",
    ],
)
