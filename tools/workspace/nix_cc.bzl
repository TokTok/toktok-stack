load("@rules_nixpkgs_cc//:cc.bzl", "nixpkgs_cc_configure")

MSAN_CLANG = str(Label("//tools/workspace:msan_clang.nix"))
FILC_CLANG = str(Label("//tools/workspace:filc.nix"))
FILC_DEPS = [
    FILC_CLANG,
    str(Label("//tools/workspace:filc_cc_wrapper.py")),
    str(Label("//tools/workspace:filc_sarcasm.luau")),
]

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

    # Only target code built for the filc platform uses this one, so tools
    # built for the host keep the normal host toolchain.
    nixpkgs_cc_configure(
        name = "nixpkgs_cc_filc_toolchain",
        nix_file_content = "(import $(location %s) { }).x86_64" % FILC_CLANG,
        nix_file_deps = FILC_DEPS,
        repository = "@nixpkgs",
        register = False,
        exec_constraints = [
            "@platforms//cpu:x86_64",
            "@platforms//os:linux",
        ],
        target_constraints = [
            "@platforms//cpu:x86_64",
            "@platforms//os:linux",
            str(Label("//tools/config:filc-toolchain")),
        ],
    )

    # Cross-compiling Fil-C Linux aarch64 from x86_64 (for --config=filc-arm64
    # and the Android qTox Fil-C headless service).
    nixpkgs_cc_configure(
        name = "nixpkgs_cc_filc_arm64_toolchain",
        cross_cpu = "aarch64",
        nix_file_content = "(import $(location %s) { }).arm64" % FILC_CLANG,
        nix_file_deps = FILC_DEPS,
        repository = "@nixpkgs",
        register = False,
        exec_constraints = [
            "@platforms//cpu:x86_64",
            "@platforms//os:linux",
        ],
        target_constraints = [
            "@platforms//cpu:arm64",
            "@platforms//os:linux",
            str(Label("//tools/config:filc-toolchain")),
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
