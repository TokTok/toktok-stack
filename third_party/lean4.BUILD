package(default_visibility = ["//visibility:public"])

# The compiler, which runs on the build machine.
exports_files(["bin/lean"])

# What compiled Lean programs link, built for the target platform.
alias(
    name = "lean4",
    actual = "@lean4_runtime//:lean4",
)
