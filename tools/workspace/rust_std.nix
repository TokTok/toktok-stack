# Builds Rust's standard library (rust-std) for a cross-compilation target
# using nixpkgs' exact rustc + rustPlatform.rustLibSrc so target crates always
# match host proc-macros without version drift.
{
  pkgs ? import <nixpkgs> { },
  target ? "aarch64-linux-android",
}:
let
  mingw = pkgs.pkgsCross.mingw-msvcrt-x86_64;
  rlibs = pkgs.stdenvNoCC.mkDerivation {
    pname = "rust-std-${target}";
    version = pkgs.rustc.version;
    dontUnpack = true;
    nativeBuildInputs = [
      pkgs.cargo
      pkgs.rustc
      pkgs.stdenv.cc
    ] ++ pkgs.lib.optional (target == "x86_64-pc-windows-gnu") mingw.buildPackages.binutils-unwrapped;
    buildPhase = ''
      runHook preBuild
      cp -r ${pkgs.rustPlatform.rustLibSrc} src
      chmod -R u+w src
      # Build rlibs only (no libstd.so dylib linking, avoiding target linker/NDK deps).
      substituteInPlace src/std/Cargo.toml --replace-fail 'crate-type = ["dylib", "rlib"]' 'crate-type = ["rlib"]'
      export HOME=$TMPDIR/home
      export CARGO_HOME=$TMPDIR/cargo
      export RUSTC_BOOTSTRAP=1
      export RUSTFLAGS="-Z force-unstable-if-unmarked -C force-unwind-tables=yes -C embed-bitcode=yes --cfg=backtrace_in_libstd"
      mkdir -p "$HOME" "$CARGO_HOME"
      (
        cd src
        cargo build --release --offline \
          -p sysroot -p panic_abort \
          --target ${target} \
          --target-dir ../build
      )
      runHook postBuild
    '';
    installPhase = ''
      runHook preInstall
      rm -f build/${target}/release/deps/libsysroot-*.rlib
      install -Dm644 -t $out/lib/rustlib/${target}/lib build/${target}/release/deps/lib*.rlib
      runHook postInstall
    '';
  };

  windowsExtras = [
    (pkgs.linkFarm "rust-std-${target}-windows-links" {
      "bin/linker" = "${mingw.stdenv.cc}/bin/x86_64-w64-mingw32-gcc";
      "lib/rustlib/${target}/lib/libpthread.a" = "${mingw.windows.pthreads}/lib/libpthread.a";
    })
    (pkgs.symlinkJoin {
      name = "rust-std-${target}-rustc";
      paths = [ ];
      nativeBuildInputs = [ pkgs.makeWrapper ];
      postBuild = ''
        mkdir -p $out/bin
        makeWrapper ${pkgs.rustc}/bin/rustc $out/bin/rustc \
          --prefix PATH : ${mingw.buildPackages.binutils-unwrapped}/bin
      '';
    })
  ];
in
if target == "x86_64-pc-windows-gnu" then
  pkgs.symlinkJoin {
    name = "rust-std-${target}-${pkgs.rustc.version}";
    paths = [ rlibs ] ++ windowsExtras;
  }
else
  rlibs
