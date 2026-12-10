load("@rules_cc//cc:defs.bzl", "cc_library")
load("@rules_qt//:qt.bzl", "gen_moc")

# The headers with classes for moc. Their sources include the output (moc_*.cpp).
MOC_HDRS = glob(
    ["src/imageformats/*_p.h"],
    exclude = [
        "src/imageformats/avif_p.h",
        "src/imageformats/exr_p.h",
        "src/imageformats/fastmath_p.h",
        "src/imageformats/gimp_p.h",
        "src/imageformats/jxl_p.h",
        "src/imageformats/ora_p.h",
        "src/imageformats/rle_p.h",
        "src/imageformats/scanlineconverter_p.h",
        "src/imageformats/util_p.h",
    ],
)

DEPS = [
    "@rules_qt//:qt_core",
    "@rules_qt//:qt_gui",
    "@rules_qt//:qt_print_support",
    "@rules_qt//:qt_widgets",
]

[gen_moc(
    name = "moc_" + src[src.rfind("/") + 1:src.rfind(".")],
    out = "src/imageformats/" + out,
    hdrs = glob([
        "src/imageformats/*.h",
        "src/imageformats/*.json",
    ]),
    include = include,
    hdr = src,
    tags = ["qt"],
    deps = DEPS,
) for src, include, out in [(
    hdr,
    hdr[hdr.rfind("/") + 1:],
    "moc_%s.cpp" % hdr[hdr.rfind("/") + 1:-2],
) for hdr in MOC_HDRS] + [
    ("src/imageformats/xcf.cpp", "", "xcf.moc"),
]]

cc_library(
    name = "kimageformats_moc",
    includes = ["src/imageformats"],
    tags = ["qt"],
    textual_hdrs = ["moc_" + hdr[hdr.rfind("/") + 1:-2] for hdr in MOC_HDRS] + ["moc_xcf"],
)

cc_library(
    name = "kimageformats",
    srcs = glob(
        [
            "src/imageformats/*.cpp",
            "src/imageformats/*.h",
        ],
        exclude = [
            "src/imageformats/avif.cpp",
            "src/imageformats/exr.cpp",
            "src/imageformats/kra.cpp",
            "src/imageformats/ora.cpp",
            "src/imageformats/jxl.cpp",
            "src/imageformats/jxr.cpp",
            "src/imageformats/heif.cpp",
            "src/imageformats/raw.cpp",
        ],
    ),
    copts = ["-DQT_STATICPLUGIN"],
    tags = ["qt"],
    visibility = ["//visibility:public"],
    deps = DEPS + [":kimageformats_moc"],
)
