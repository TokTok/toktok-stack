# Python for --config=asan and --config=ubsan. Extensions built with a sanitizer
# (pytox in py_toxcore_c) need the sanitizer runtime, and asan wants it loaded
# before anything else in the process. Python isn't built with a sanitizer, so
# this one preloads it.
{
  # Name of the runtime in compiler-rt, e.g. "asan".
  runtime,
}:
let
  pkgs = import <nixpkgs> { };
  # The same LLVM as the C toolchain (tools/workspace/nix_cc.bzl).
  llvm = pkgs.rustc.llvmPackages;
  # Python never frees some of the types, dicts and strings it makes when it
  # starts or imports a module. They live until the process exits.
  suppressions = pkgs.writeText "python-lsan.supp" ''
    leak:import_find_and_load
    leak:pycore_interp_init
  '';
in
pkgs.python3.buildEnv.override {
  makeWrapperArgs = [
    "--prefix"
    "LD_PRELOAD"
    ":"
    "${llvm.compiler-rt}/lib/linux/libclang_rt.${runtime}-x86_64.so"
    # Tests can still turn them off in LSAN_OPTIONS.
    "--prefix"
    "LSAN_OPTIONS"
    ":"
    "suppressions=${suppressions}"
  ];
}
