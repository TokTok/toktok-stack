load("@rules_cc//cc:defs.bzl", "cc_library")

cc_library(
    name = "gstreamer",
    srcs = glob(
        [
            "lib/libgstapp-1.0.so*",
            "lib/libgstaudio-1.0.so*",
            "lib/libgstbase-1.0.so*",
            "lib/libgstreamer-1.0.so*",
            "lib/libgstvideo-1.0.so*",
        ],
        exclude = [
            "**/*.la",
            "**/*.py",
        ],
    ),
    hdrs = glob(["include/gstreamer-1.0/**/*.h"]),
    includes = ["include/gstreamer-1.0"],
    visibility = ["//visibility:public"],
    deps = ["@glib"],
)

exports_files(["lib/gstreamer-1.0/libgstcoreelements.so"])

filegroup(
    name = "test_plugins",
    srcs = [
        "lib/gstreamer-1.0/libgstapp.so",
        "lib/gstreamer-1.0/libgstaudioconvert.so",
        "lib/gstreamer-1.0/libgstaudiomixer.so",
        "lib/gstreamer-1.0/libgstaudioresample.so",
        "lib/gstreamer-1.0/libgstaudiotestsrc.so",
        "lib/gstreamer-1.0/libgstcoreelements.so",
        "lib/gstreamer-1.0/libgstlevel.so",
        "lib/gstreamer-1.0/libgsttypefindfunctions.so",
        "lib/gstreamer-1.0/libgstvideoconvertscale.so",
        "lib/gstreamer-1.0/libgstvideorate.so",
        "lib/gstreamer-1.0/libgstvideotestsrc.so",
        "lib/gstreamer-1.0/libgstvolume.so",
    ],
    visibility = ["//visibility:public"],
)
