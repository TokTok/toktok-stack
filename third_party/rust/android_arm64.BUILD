load("@rules_rust//rust:toolchain.bzl", "rust_stdlib_filegroup", "rust_toolchain")

rust_stdlib_filegroup(
    name = "rust_std",
    srcs = glob(["lib/rustlib/aarch64-linux-android/lib/*.rlib"]),
    visibility = ["//visibility:public"],
)

rust_toolchain(
    name = "rust_impl",
    binary_ext = "",
    cargo = "@nixpkgs_rust//:cargo",
    clippy_driver = "@nixpkgs_rust//:clippy_driver",
    default_edition = "2021",
    dylib_ext = ".so",
    exec_triple = "x86_64-unknown-linux-gnu",
    rust_doc = "@nixpkgs_rust//:rust_doc",
    rust_std = ":rust_std",
    rustc = "@nixpkgs_rust//:rustc",
    rustc_lib = "@nixpkgs_rust//:rustc_lib",
    rustfmt = "@nixpkgs_rust//:rustfmt",
    staticlib_ext = ".a",
    stdlib_linkflags = [
        "-ldl",
        "-llog",
    ],
    target_triple = "aarch64-linux-android",
    visibility = ["//visibility:public"],
)
