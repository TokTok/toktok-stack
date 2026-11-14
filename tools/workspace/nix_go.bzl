load("@rules_nixpkgs_go//:go.bzl", "nixpkgs_go_configure")

def _nix_go_impl(ctx):
    nixpkgs_go_configure(
        sdk_name = "nixpkgs_go",
        repository = "@nixpkgs",
        register = False,
        rules_go_repo_name = "io_bazel_rules_go",
    )

nix_go = module_extension(
    implementation = _nix_go_impl,
)
