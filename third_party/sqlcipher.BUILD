load("@rules_cc//cc:defs.bzl", "cc_binary", "cc_library")
load("@toktok//third_party/tcl:build_defs.bzl", "TCLSH")

REPO_ROOT = package_relative_label(":BUILD.bazel").workspace_root

cc_binary(
    name = "lemon",
    srcs = ["tool/lemon.c"],
)

genrule(
    name = "parser",
    srcs = [
        "src/parse.y",
        "tool/lempar.c",
    ],
    outs = [
        "parse.c",
        "parse.h",
    ],
    cmd = " ".join([
        "$(execpath :lemon)",
        "-T$(execpath tool/lempar.c)",
        "-d`dirname $(execpath parse.c)`",
        "$(execpath src/parse.y)",
    ]),
    tools = [":lemon"],
)

genrule(
    name = "opcodes_c",
    srcs = [
        "opcodes.h",
        "tool/mkopcodec.tcl",
        "@tcl//:library",
    ],
    outs = ["opcodes.c"],
    cmd = TCLSH + " $(execpath tool/mkopcodec.tcl) $(execpath opcodes.h) > $@",
    tools = ["@tcl//:tclsh"],
)

genrule(
    name = "opcodes_h",
    srcs = [
        "parse.h",
        "src/vdbe.c",
        "tool/mkopcodeh.tcl",
        "@tcl//:library",
    ],
    outs = ["opcodes.h"],
    cmd = " ".join([
        "cat $(execpath parse.h) $(execpath src/vdbe.c) |",
        TCLSH + " $(execpath tool/mkopcodeh.tcl) > $@",
    ]),
    tools = ["@tcl//:tclsh"],
)

genrule(
    name = "pragma_h",
    srcs = [
        "tool/mkpragmatab.tcl",
        "@tcl//:library",
    ],
    outs = ["pragma.h"],
    cmd = TCLSH + " $(execpath tool/mkpragmatab.tcl) $@",
    tools = ["@tcl//:tclsh"],
)

genrule(
    name = "ctime_c",
    srcs = [
        "tool/mkctimec.tcl",
        "@tcl//:library",
    ],
    outs = ["ctime.c"],
    cmd = TCLSH + " $(execpath tool/mkctimec.tcl) $@",
    tools = ["@tcl//:tclsh"],
)

cc_binary(
    name = "mksourceid",
    srcs = ["tool/mksourceid.c"],
)

genrule(
    name = "sqlite3_header",
    srcs = [
        "VERSION",
        "ext/fts5/fts5.h",
        "ext/rtree/sqlite3rtree.h",
        "ext/session/sqlite3session.h",
        "manifest",
        "manifest.tags",
        "src/sqlite.h.in",
        "tool/mksqlite3h.tcl",
        "@tcl//:library",
    ],
    outs = ["include/sqlite3.h"],
    cmd = " ".join([
        "cp $(execpath :mksourceid) mksourceid;",
        TCLSH + " $(execpath tool/mksqlite3h.tcl) " + REPO_ROOT + " > $@",
    ]),
    tools = [
        ":mksourceid",
        "@tcl//:tclsh",
    ],
)

cc_binary(
    name = "mkkeywordhash",
    srcs = ["tool/mkkeywordhash.c"],
)

genrule(
    name = "keywordhash",
    outs = ["keywordhash.h"],
    cmd = "$(execpath :mkkeywordhash) > $@",
    tools = [":mkkeywordhash"],
)

cc_library(
    name = "sqlcipher",
    srcs = [
        "ctime.c",
        "keywordhash.h",
        "opcodes.c",
        "opcodes.h",
        "parse.c",
        "parse.h",
        "pragma.h",
    ] + glob(
        [
            "src/*.c",
            "src/*.h",
        ],
        exclude = [
            "src/*_unix.c",
            "src/mutex_w32.c",
            "src/os_win.*",
            "src/test*",
            "src/tcl*",
        ],
    ) + select({
        "@toktok//tools/config:windows": [
            "src/mutex_w32.c",
            "src/os_win.c",
            "src/os_win.h",
        ],
        "//conditions:default": [
            "src/mutex_unix.c",
            "src/os_unix.c",
        ],
    }),
    hdrs = ["include/sqlite3.h"],
    copts = [
        "-I" + REPO_ROOT + "/src",
        "-DBUILD_sqlite",
        "-DSQLITE_THREADSAFE=1",
        "-DSQLITE_HAVE_ZLIB=1",
        "-DSQLITE_HAS_CODEC=1",
        "-DSQLITE_TEMP_STORE=2",
        "-DSQLITE_EXTRA_INIT=sqlcipher_extra_init",
        "-DSQLITE_EXTRA_INIT_MUTEXED=sqlcipher_extra_init",
        "-DSQLITE_EXTRA_SHUTDOWN=sqlcipher_extra_shutdown",
        "-DSQLCIPHER_CRYPTO_OPENSSL",
    ] + select({
        "@toktok//tools/config:windows": [
            "-DSQLITE_OS_WIN=1",
        ],
        "//conditions:default": [
            "-DSQLITE_OS_UNIX=1",
            "-Wno-unused",
        ],
    }),
    linkopts = select({
        "@toktok//tools/config:android": [
            "-ldl",
        ],
        "@toktok//tools/config:linux": [
            "-lpthread",
            "-ldl",
        ],
        "@toktok//tools/config:osx": [
            "-lpthread",
        ],
        "@toktok//tools/config:windows": [],
        "//conditions:default": [
            "-lpthread",
        ],
    }),
    strip_include_prefix = "include",
    visibility = ["//visibility:public"],
    deps = select({
        "@toktok//tools/config:android": ["@toktok//third_party/android:crypto"],
        "@toktok//tools/config:linux-arm64-filc": ["@qt_filc_arm64//:crypto"],
        "@toktok//tools/config:linux-x86_64-filc": ["@qt_filc_x86_64//:crypto"],
        "@toktok//tools/config:windows": ["@openssl_windows//:crypto"],
        "//conditions:default": ["@openssl//:crypto"],
    }) + ["@zlib"],
)

cc_binary(
    name = "sqldiff",
    srcs = [
        "ext/misc/sqlite3_stdio.h",
        "tool/sqldiff.c",
    ],
    copts = ["-I%s/ext/misc" % REPO_ROOT],
    deps = [":sqlcipher"],
)
