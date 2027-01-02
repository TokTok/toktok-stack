load("@rules_rust//rust:toolchain.bzl", "rust_stdlib_filegroup", "rust_toolchain")

rust_stdlib_filegroup(
    name = "rust_std",
    srcs = glob([
        "lib/rustlib/x86_64-pc-windows-gnu/lib/*.a",
        "lib/rustlib/x86_64-pc-windows-gnu/lib/*.rlib",
    ]),
    visibility = ["//visibility:public"],
)

filegroup(
    name = "rustc",
    srcs = ["bin/rustc"],
)

filegroup(
    name = "linker",
    srcs = ["bin/linker"],
)

rust_toolchain(
    name = "rust_impl",
    binary_ext = ".exe",
    cargo = "@nixpkgs_rust//:cargo",
    clippy_driver = "@nixpkgs_rust//:clippy_driver",
    default_edition = "2021",
    dylib_ext = ".dll",
    exec_triple = "x86_64-unknown-linux-gnu",
    extra_rustc_flags_for_crate_types = {
        "bin": [
            "-Clink-arg=-Wl,--start-group",
            "-Clink-arg=-l:libpthread.a",
            "-Clink-arg=-lmingwex",
            "-Clink-arg=-lmsvcrt",
            "-Clink-arg=-lgcc",
            "-Clink-arg=-Wl,--end-group",
            "-Clink-arg=-lkernel32",
            "-Clink-arg=-lws2_32",
        ],
    },
    linker = ":linker",
    linker_preference = "rust",
    linker_type = "indirect",
    rust_doc = "@nixpkgs_rust//:rust_doc",
    rust_std = ":rust_std",
    rustc = ":rustc",
    rustc_lib = "@nixpkgs_rust//:rustc_lib",
    rustfmt = "@nixpkgs_rust//:rustfmt",
    staticlib_ext = ".a",
    stdlib_linkflags = [
        "-ladvapi32",
        "-lbcrypt",
        "-ldbghelp",
        "-lkernel32",
        "-lmingwex",
        "-lmsvcrt",
        "-lntdll",
        "-l:libpthread.a",
        "-luserenv",
        "-lws2_32",
    ],
    target_triple = "x86_64-pc-windows-gnu",
    visibility = ["//visibility:public"],
)
