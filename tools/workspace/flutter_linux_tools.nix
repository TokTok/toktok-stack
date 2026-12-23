# Host toolchain for Flutter Linux desktop builds: Flutter 3.47, clang/libclang, GTK3/libsecret (no Android SDK/NDK or JDK).
let
  pkgs = import <nixpkgs> { };
  tools = with pkgs; [
    flutter347
    clang
    cmake
    ninja
    pkg-config
    binutils
    bash
    coreutils
    diffutils
    file
    findutils
    gawk
    git
    gnugrep
    gnused
    gnutar
    gzip
    python3
    unzip
    which
    zip
  ];
  clangMajor = pkgs.lib.versions.major pkgs.llvmPackages.clang-unwrapped.version;
  pkgConfigDeps = pkgs.lib.closePropagation [
    pkgs.gtk3
    pkgs.libsecret
  ];
  env = {
    PKG_CONFIG_PATH = pkgs.lib.concatStringsSep ":" [
      (pkgs.lib.makeSearchPathOutput "dev" "lib/pkgconfig" pkgConfigDeps)
      (pkgs.lib.makeSearchPathOutput "dev" "share/pkgconfig" pkgConfigDeps)
    ];
    FLUTTER_ROOT = "${pkgs.flutter347}";
    LIBCLANG_PATH = "${pkgs.llvmPackages.libclang.lib}/lib";
    CLANG_BIN = "${pkgs.clang}/bin/clang";
    CC = "${pkgs.clang}/bin/clang";
    CXX = "${pkgs.clang}/bin/clang++";
    CPATH = "${pkgs.llvmPackages.clang-unwrapped.lib}/lib/clang/${clangMajor}/include:${pkgs.glibc.dev}/include";
    NIX_STORE = builtins.storeDir;
    PATH_PREFIX = pkgs.lib.makeBinPath tools;
  };
in
pkgs.writeTextDir "env.json" (builtins.toJSON env)
