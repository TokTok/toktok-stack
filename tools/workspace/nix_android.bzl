"""Workspace-owned Android Nix toolchains and libraries for Bazel."""

load("@rules_haskell//haskell:nixpkgs.bzl", "haskell_register_ghc_nixpkgs")
load("@rules_nixpkgs_cc//:cc.bzl", "nixpkgs_cc_configure")
load("@rules_nixpkgs_core//:nixpkgs.bzl", "nixpkgs_package")

# Workspace-owned Android toolchains and libraries for Bazel. Each repository
# is evaluated lazily with its own nix_file and nix_file_deps so C/C++ builds
# never depend on Haskell/Hatter.
ANDROID_NIX = str(Label("//tools/workspace:android.nix"))
ANDROID_NIX_FILE_DEPS = [str(Label("//tools/workspace:android_lib.nix"))]
ANDROID_GHC_NIX = str(Label("//tools/workspace:android_ghc.nix"))
HATTER_LIBS_NIX = str(Label("//tools/workspace:hatter_android_libs.nix"))

GHC_NIX_FILE_DEPS = [str(Label(file)) for file in [
    "//tools/workspace:haskell_overrides.nix",
    "//third_party/hatter:nix/collect-deps.nix",
    "//third_party/hatter:nix/cross-deps.nix",
    "//third_party/hatter:nix/ghc.nix",
    "//third_party/hatter:nix/hatter-library.nix",
    "//third_party/hatter:nix/lib.nix",
    "//third_party/hatter:nix/patch-compiler-rt.py",
    "//third_party/hatter:nix/patched-nixpkgs.nix",
    "//third_party/hatter:nix/resolve-deps.nix",
    "//third_party/hatter:nix/th-support/dl_impl.c",
    "//third_party/hatter:nix/th-support/mmap_wrapper.c",
]]

EXEC_CONSTRAINTS = [
    "@platforms//cpu:x86_64",
    "@platforms//os:linux",
]

# arch -> (rules_nixpkgs_cc cross_cpu, Bazel CPU constraint)
ANDROID_ARCHES = {
    "arm64": ("aarch64", "@platforms//cpu:arm64"),
    "armv7": ("armv7", "@platforms//cpu:armv7"),
}

ANDROID_GHCOPTS = [
    "-j24",
    "-XHaskell2010",
    "-fdiagnostics-color=always",
    "-optc=-Wno-unused-command-line-argument",
    "-optl=-Wno-unused-command-line-argument",
    # Then the linker can drop single functions.
    "-split-sections",
    # The rules then take the threaded runtime.
    "-threaded",
]

def _nix_android_impl(_ctx):
    for arch, (cross_cpu, cpu_constraint) in ANDROID_ARCHES.items():
        target_constraints = [
            cpu_constraint,
            "@platforms//os:android",
        ]

        nixpkgs_cc_configure(
            name = "nixpkgs_cc_android_%s_toolchain" % arch,
            attribute_path = "%s.cc" % arch,
            cross_cpu = cross_cpu,
            exec_constraints = EXEC_CONSTRAINTS,
            nix_file = ANDROID_NIX,
            nix_file_deps = ANDROID_NIX_FILE_DEPS,
            register = False,
            repository = "@nixpkgs",
            target_constraints = target_constraints,
        )

        nixpkgs_package(
            name = "android_%s_libs" % arch,
            attribute_path = "%s.libs" % arch,
            build_file = "//third_party/android:libs.BUILD",
            nix_file = ANDROID_NIX,
            nix_file_deps = ANDROID_NIX_FILE_DEPS,
            repository = "@nixpkgs",
        )

        haskell_register_ghc_nixpkgs(
            name = "android_%s" % arch,
            attribute_path = arch,
            exec_constraints = EXEC_CONSTRAINTS,
            ghcopts = ANDROID_GHCOPTS,
            nix_file = ANDROID_GHC_NIX,
            nix_file_deps = GHC_NIX_FILE_DEPS,
            register = False,
            repository = "@nixpkgs",
            static_runtime = True,
            target_constraints = target_constraints,
            version = "9.14.2",
        )

        nixpkgs_package(
            name = "android_%s_ghc_runtime_libs" % arch,
            attribute_path = "%s.ghc_runtime_libs" % arch,
            build_file_content = 'exports_files(["haskell-runtime-libs"], visibility = ["//visibility:public"])\n',
            nix_file = ANDROID_NIX,
            nix_file_deps = ANDROID_NIX_FILE_DEPS,
            repository = "@nixpkgs",
        )

    nixpkgs_package(
        name = "android_sdk",
        attribute_path = "sdk",
        build_file_content = 'exports_files(["bin", "sdk"], visibility = ["//visibility:public"])\n',
        nix_file = ANDROID_NIX,
        nix_file_deps = ANDROID_NIX_FILE_DEPS,
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "hatter_android_libs",
        build_file_content = 'exports_files(["libraries"], visibility = ["//visibility:public"])\n',
        nix_file = HATTER_LIBS_NIX,
        nix_file_deps = [str(Label("//third_party/hatter:nix/android-libs.nix"))],
        repository = "@nixpkgs",
    )

nix_android = module_extension(
    implementation = _nix_android_impl,
)
