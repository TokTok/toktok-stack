package(default_visibility = ["//visibility:public"])

filegroup(
    name = "pub_cache",
    srcs = glob(
        ["out/pub-cache/**/*"],
        exclude_directories = 1,
    ),
)

filegroup(
    name = "gradle_home",
    srcs = glob(
        ["out/gradle-home/**/*"],
        allow_empty = True,
        exclude_directories = 1,
    ),
)

filegroup(
    name = "xdg_cache",
    srcs = glob(
        ["out/xdg-cache/**/*"],
        allow_empty = True,
        exclude_directories = 1,
    ),
)

filegroup(
    name = "hook_downloads",
    srcs = glob(
        ["out/hook-downloads/**/*"],
        allow_empty = True,
        exclude_directories = 1,
    ),
)
