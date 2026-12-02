load("@rules_nixpkgs_python//:python.bzl", "nixpkgs_python_configure")

def _nix_python_impl(ctx):
    nixpkgs_python_configure(
        name = "nixpkgs_python_toolchain",
        repository = "@nixpkgs",
        python3_attribute_path = "python3",
        register = False,
    )

    # Only target code built for the msan platform uses this one.
    nixpkgs_python_configure(
        name = "nixpkgs_python_msan_toolchain",
        repositories = {
            "msan_python": str(Label("//tools/workspace:msan_python.nix")),
            "nixpkgs": "@nixpkgs",
        },
        python3_attribute_path = "(import <msan_python> { })",
        # Bazel only refetches when these change if they're listed here too.
        nix_file_deps = [
            str(Label("//tools/workspace:msan_clang.nix")),
            str(Label("//tools/workspace:msan_python.nix")),
        ],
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

    # Only target code built for the asan or ubsan platform uses these.
    for sanitizer, runtime in [("asan", "asan"), ("ubsan", "ubsan_standalone")]:
        nixpkgs_python_configure(
            name = "nixpkgs_python_%s_toolchain" % sanitizer,
            repositories = {
                "nixpkgs": "@nixpkgs",
                "sanitizer_python": str(Label("//tools/workspace:sanitizer_python.nix")),
            },
            python3_attribute_path = '(import <sanitizer_python> { runtime = "%s"; })' % runtime,
            nix_file_deps = [str(Label("//tools/workspace:sanitizer_python.nix"))],
            register = False,
            exec_constraints = [
                "@platforms//cpu:x86_64",
                "@platforms//os:linux",
            ],
            target_constraints = [
                "@platforms//cpu:x86_64",
                "@platforms//os:linux",
                str(Label("//tools/config:%s-toolchain" % sanitizer)),
            ],
        )

nix_python = module_extension(
    implementation = _nix_python_impl,
)
