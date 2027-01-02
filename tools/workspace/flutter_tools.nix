# Generic host toolchain for Flutter Android & Linux builds: Flutter 3.47, Android SDK/NDK, JDK 21, clang/libclang, GTK3/libsecret/OpenSSL.
let
  android = import ./android.nix;
  inherit (android) pkgs;
  sdk = android.composeSdk {
    platformVersions = [
      "34"
      "35"
      "36"
    ];
    buildToolsVersions = [
      "35.0.0"
      "36.0.0"
    ];
  };
  tools = with pkgs; [
    flutter347
    jdk21_headless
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
  opensslRoot = pkgs.linkFarm "flutter-openssl" {
    include = "${pkgs.openssl.dev}/include";
    lib = "${pkgs.openssl.out}/lib";
  };
  pkgConfigDeps = pkgs.lib.closePropagation [
    pkgs.gtk3
    pkgs.libsecret
    pkgs.openssl
  ];
  env = {
    ANDROID_HOME = sdk.sdkRoot;
    ANDROID_SDK_ROOT = sdk.sdkRoot;
    ANDROID_NDK_HOME = sdk.ndkRoot;
    OPENSSL_ROOT_DIR = "${opensslRoot}";
    PKG_CONFIG_PATH = pkgs.lib.concatStringsSep ":" [
      (pkgs.lib.makeSearchPathOutput "dev" "lib/pkgconfig" pkgConfigDeps)
      (pkgs.lib.makeSearchPathOutput "dev" "share/pkgconfig" pkgConfigDeps)
    ];
    JAVA_HOME = "${pkgs.jdk21_headless}";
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
