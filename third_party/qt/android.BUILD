load("@rules_cc//cc:cc_library.bzl", "cc_library")
load("@rules_qt//extension/qt:qt_libraries.bzl", "QT_LIBRARIES", "qt_lib_define")
load(":qt_version.bzl", "QT_VERSION")

[
    cc_library(
        name = "qt_%s_android" % name,
        srcs = glob(
            ["lib/lib%s_*.so" % library_name],
            allow_empty = True,
        ),
        hdrs = glob(
            ["include/%s/**" % include_folder],
            allow_empty = True,
        ),
        data = glob(
            ["lib/lib%s_*.so" % library_name],
            allow_empty = True,
        ),
        defines = [
            "ANDROID",
            qt_lib_define(include_folder),
        ],
        includes = [
            "include",
            "include/%s" % include_folder,
            "include/%s/%s" % (include_folder, QT_VERSION),
            "include/%s/%s/%s" % (include_folder, QT_VERSION, include_folder),
        ],
        target_compatible_with = ["@platforms//os:android"],
        visibility = ["//visibility:public"],
        deps = [":%s_android" % dependency.lstrip(":") for dependency in dependencies],
    )
    for name, include_folder, library_name, dependencies in QT_LIBRARIES
]

cc_library(
    name = "qt_hdrs",
    hdrs = glob(["include/**"]),
    includes = ["include"],
    visibility = ["//visibility:public"],
)

filegroup(
    name = "android_jars",
    srcs = glob(
        ["jar/*.jar"],
        allow_empty = True,
    ),
    visibility = ["//visibility:public"],
)

filegroup(
    name = "android_java_srcs",
    srcs = [
        "src/android/java/src/org/qtproject/qt/android/bindings/QtActivity.java",
        "src/android/java/src/org/qtproject/qt/android/bindings/QtApplication.java",
        "src/android/java/src/org/qtproject/qt/android/bindings/QtService.java",
    ],
    visibility = ["//visibility:public"],
)

filegroup(
    name = "android_res",
    srcs = [
        "src/android/java/res/xml-v30/qtprovider_paths.xml",
        "src/android/java/res/xml/qtprovider_paths.xml",
    ],
    visibility = ["//visibility:public"],
)

filegroup(
    name = "dep_xmls",
    srcs = glob(
        ["lib/*-android-dependencies.xml"],
        allow_empty = True,
    ),
    visibility = ["//visibility:public"],
)

filegroup(
    name = "lib_files",
    srcs = glob(
        ["lib/*.so"],
        allow_empty = True,
    ),
    visibility = ["//visibility:public"],
)

filegroup(
    name = "plugin_files",
    srcs = glob(
        ["plugins/**/*.so"],
        allow_empty = True,
    ),
    visibility = ["//visibility:public"],
)

filegroup(
    name = "qml_files",
    srcs = glob(
        ["qml/**/*"],
        allow_empty = True,
    ),
    visibility = ["//visibility:public"],
)
