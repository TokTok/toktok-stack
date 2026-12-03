load("@rules_nixpkgs_cc//:cc.bzl", "nixpkgs_cc_configure")

MSAN_CLANG = str(Label("//tools/workspace:msan_clang.nix"))

def _nix_cc_impl(ctx):
    nixpkgs_cc_configure(
        name = "nixpkgs_cc_toolchain",
        # Match rustc/rust-bindgen's LLVM version so nixpkgs doesn't pull
        # multiple Clangs/LLVMs into the Nix store.
        attribute_path = "rustc.llvmPackages.clang",
        nix_file_content = "(import <nixpkgs> {})",
        repository = "@nixpkgs",
        register = False,
    )

    # Only target code built for the msan platform uses this one, so tools
    # built for the host keep the toolchain above.
    nixpkgs_cc_configure(
        name = "nixpkgs_cc_msan_toolchain",
        nix_file_content = "import $(location %s) { }" % MSAN_CLANG,
        nix_file_deps = [MSAN_CLANG],
        repository = "@nixpkgs",
        register = False,
        exec_constraints = [
            "@platforms//cpu:x86_64",
            "@platforms//os:linux",
        ],
        target_constraints = [
            "@platforms//cpu:x86_64",
            "@platforms//os:linux",
            str(Label("//tools/config:msan-toolchain")),
        ],
    )

    # Target code built for 32-bit x86 (//tools/config:nix-x86_32) uses this
    # one. It's the same Clang, built for i686.
    nixpkgs_cc_configure(
        name = "nixpkgs_cc_x86_32_toolchain",
        attribute_path = "pkgsi686Linux.rustc.llvmPackages.clang",
        nix_file_content = "(import <nixpkgs> {})",
        repository = "@nixpkgs",
        register = False,
        exec_constraints = [
            "@platforms//cpu:x86_64",
            "@platforms//os:linux",
        ],
        target_constraints = [
            "@platforms//cpu:x86_32",
            "@platforms//os:linux",
        ],
    )

nix_cc = module_extension(
    implementation = _nix_cc_impl,
)
