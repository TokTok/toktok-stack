# The sources of Lean's runtime, with its standard library compiled to C. They
# are the same for all platforms. Bazel compiles them for the target platform
# (third_party/lean/runtime.BUILD).
{
  pkgs ? import <nixpkgs> { },
}:
pkgs.stdenvNoCC.mkDerivation {
  pname = "lean4-runtime-src";
  inherit (pkgs.lean4) version src;
  patches = [ ../../third_party/patches/lean4_filc.patch ];
  nativeBuildInputs = [ pkgs.lean4 ];
  dontConfigure = true;
  buildPhase = ''
    runHook preBuild

    # Compile the modules $1.lean and $1/**/*.lean to C files.
    compile_library() {
      find "src/$1.lean" "src/$1" -name '*.lean' -printf '%P\n' | sed "s|^$|$1.lean|; t; s|^|$1/|" |
        while read -r source; do
          module="''${source%.lean}"
          printf '%s\0' "src/$source" -c "library/''${module//\//.}.c"
        done | xargs -0 -n 3 -P "$NIX_BUILD_CORES" lean -R src
    }
    mkdir library
    compile_library Init
    compile_library Std

    # CMake makes these headers. We use neither GMP nor mimalloc.
    cp "$(lean --print-prefix)/include/lean/version.h" src/include/lean/
    cat >src/include/lean/config.h <<'END'
    #pragma once
    #include <lean/version.h>
    #define LEAN_IS_STAGE0 0
    /* The NDK declares C23's free_sized, but only for API 37 and later. Lean's
     * own definition clashes with that, so we rename it. */
    #if defined(__ANDROID__) && __ANDROID_API__ < 37
    #include <stdlib.h>
    #define free_sized lean_free_sized
    #endif
    END
    echo '#define LEAN_GITHASH ""' >src/include/githash.h

    runHook postBuild
  '';
  installPhase = ''
    runHook preInstall
    mkdir "$out"
    cp -r library src/include src/runtime src/util "$out/"
    runHook postInstall
  '';
}
