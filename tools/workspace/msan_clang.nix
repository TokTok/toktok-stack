# Clang for --config=msan. MemorySanitizer needs every library to be
# instrumented, including the C++ standard library, so this clang uses a libc++
# built with msan. It also has the sanitizer headers (sanitizer/msan_interface.h)
# on its include path, which the plain clang wrapper doesn't.
{
  pkgs ? import <nixpkgs> { },
}:
let
  llvm = pkgs.rustc.llvmPackages;
  libcxx =
    (llvm.libcxx.override { devExtraCmakeFlags = [ "-DLLVM_USE_SANITIZER=MemoryWithOrigins" ]; })
    .overrideAttrs
      (old: {
        # Building with msan needs the sanitizer headers too.
        buildInputs = (old.buildInputs or [ ]) ++ [ llvm.compiler-rt.dev ];
      });
in
llvm.libcxxClang.override (old: {
  inherit libcxx;
  # On Linux the wrapper only finds libc++ through the setup hooks of a Nix
  # build, so outside one (e.g. in Bazel) it needs the path itself.
  extraBuildCommands =
    old.extraBuildCommands
    + ''
      echo "-isystem ${llvm.compiler-rt.dev}/include" >> $out/nix-support/cc-cflags
      echo "-L${libcxx}/lib -rpath ${libcxx}/lib" >> $out/nix-support/cc-ldflags
    '';
})
