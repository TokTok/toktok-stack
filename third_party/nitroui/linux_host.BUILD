package(default_visibility = ["//visibility:public"])

filegroup(
    name = "all",
    srcs = ["package.json"] + glob(
        [
            "packages/desktop-tooling/**/*",
            "packages/nitro-ui-linux/**/*",
            "node_modules/**/*",
        ],
        allow_empty = True,
        exclude_directories = 1,
    ),
)
