# Nix packages for CI and cross-compilation that cache.nixos.org doesn't have.
# The cachix workflow builds and pins them on toktok.cachix.org.
#
# Usage:
#   nix-build --no-out-link tools/workspace/cachix.nix -A host
#   nix-build --no-out-link tools/workspace/cachix.nix -A android-libs
#   nix-build --no-out-link tools/workspace/cachix.nix -A android-ghc-aarch64
#   nix-build --no-out-link tools/workspace/cachix.nix -A android-ghc-armv7a
#   nix-build --no-out-link tools/workspace/cachix.nix -A filc-qt-arm64
{
  system ? builtins.currentSystem,
}:
let
  # The nixpkgs MODULE.bazel pins.
  nixpkgsRev = builtins.head (
    builtins.match ''.*nix_repo\.github\([^)]*name = "nixpkgs"[^)]*commit = "([0-9a-f]+)".*'' (
      builtins.readFile ../../MODULE.bazel
    )
  );
  nixpkgsSrc = builtins.fetchTarball "https://github.com/NixOS/nixpkgs/archive/${nixpkgsRev}.tar.gz";
  pkgs = import nixpkgsSrc { inherit system; };
  ghcSet = import ../../ghc.nix { inherit pkgs; };
  hatter =
    if builtins.pathExists ../../third_party/hatter/nix/lib.nix then
      ../../third_party/hatter
    else
      builtins.fetchTarball "https://github.com/iphydf/hatter/archive/refs/heads/dev.tar.gz";
  android = import ./android_lib.nix { nixpkgs = nixpkgsSrc; };
  androidGhc = import ./android_ghc.nix {
    nixpkgs = nixpkgsSrc;
    inherit hatter;
  };
in
{
  host = pkgs.linkFarm "toktok-host" (
    {
      inherit (ghcSet) ghc c2hs hspec-discover;
    }
    // pkgs.lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
      lean4-runtime = import ./lean4_runtime.nix { inherit pkgs; };
      libpurple = import ./libpurple.nix { inherit pkgs; };
      mesa = import ./mesa.nix { inherit pkgs; };
      python3-kivy = import ./python3_kivy.nix { inherit pkgs; };
      rust-std-aarch64-linux-android = import ./rust_std.nix {
        inherit pkgs;
        target = "aarch64-linux-android";
      };
      rust-std-x86_64-pc-windows-gnu = import ./rust_std.nix {
        inherit pkgs;
        target = "x86_64-pc-windows-gnu";
      };
      msan-clang = import ./msan_clang.nix { inherit pkgs; };
      msan-python = import ./msan_python.nix { inherit pkgs; };
    }
  );
}
// pkgs.lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
  # Cross-compiled Android C libraries only (not `android.*.libs`, which
  # symlinks `libc++_shared.so`/`libaaudio.so` from the unredistributable NDK).
  android-libs = pkgs.linkFarm "toktok-android-libs" {
    "arm64/openssl-lib" = pkgs.lib.getLib android.arm64.openssl;
    "arm64/openssl-dev" = pkgs.lib.getDev android.arm64.openssl;
    "arm64/ghc-runtime-libs" = android.arm64.ghc_runtime_libs;
    "armv7/openssl-lib" = pkgs.lib.getLib android.armv7.openssl;
    "armv7/openssl-dev" = pkgs.lib.getDev android.armv7.openssl;
    "armv7/ghc-runtime-libs" = android.armv7.ghc_runtime_libs;
  };
  android-ghc-aarch64 = androidGhc.arm64;
  android-ghc-armv7a = androidGhc.armv7;
  filc-qt-arm64 = import ./filc_qt.nix { inherit pkgs; };
  filc-qt-x86_64 = import ./filc_qt_x86_64.nix { inherit pkgs; };
}
