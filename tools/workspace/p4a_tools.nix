# Generic host toolchain + Android SDK/NDK for python-for-android (p4a) runtimes.
let
  android = import ./android.nix;
  inherit (android) pkgs;
  cmdLineToolsVersion = "13.0";
  sdk = android.composeSdk {
    inherit cmdLineToolsVersion;
    platformVersions = [ "36" ];
    buildToolsVersions = [ "36.0.0" ];
  };
  sdkWithLatest = pkgs.symlinkJoin {
    name = "p4a-android-sdk";
    paths = [
      sdk.sdkRoot
      (pkgs.linkFarm "p4a-cmdline-latest" {
        "cmdline-tools/latest" = "${sdk.sdkRoot}/cmdline-tools/${cmdLineToolsVersion}";
      })
    ];
  };
  py = pkgs.python3.withPackages (p: [
    p.appdirs
    p.build
    p.colorama
    p.cython
    p.jinja2
    p.packaging
    p.pip
    p.setuptools
    p.sh
    p.toml
    p.wheel
  ]);
  aclocalPath = pkgs.lib.makeSearchPath "share/aclocal" [
    pkgs.autoconf
    pkgs.automake
    pkgs.gettext
    pkgs.libtool
    pkgs.pkg-config
  ];
  # Wrap aclocal so it keeps Nix's ACLOCAL_PATH even inside p4a's scrubbed env.
  automakeWrapped = pkgs.symlinkJoin {
    name = "p4a-automake";
    paths = [ pkgs.automake ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram $out/bin/aclocal --set ACLOCAL_PATH "${aclocalPath}"
    '';
  };
  hostLibs = with pkgs; [
    bzip2
    libffi
    ncurses
    openssl
    readline
    sqlite
    xz
    zlib
  ];
  hostCflags = pkgs.lib.concatMapStringsSep " " (p: "-isystem${pkgs.lib.getDev p}/include") hostLibs;
  hostLdflags = pkgs.lib.concatMapStringsSep " " (
    p: "-L${pkgs.lib.getLib p}/lib -rpath=${pkgs.lib.getLib p}/lib"
  ) hostLibs;
  gccSuffix = pkgs.gcc.suffixSalt;
  # Wrap host gcc/g++ so hostpython3 finds Nix's host headers/libs even inside
  # p4a's scrubbed env, without leaking Linux flags into Android NDK clang.
  gccWrapped = pkgs.symlinkJoin {
    name = "p4a-gcc";
    paths = [ pkgs.gcc ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      for bin in cc gcc c++ g++; do
        if [ -e "$out/bin/$bin" ]; then
          wrapProgram "$out/bin/$bin" \
            --suffix "NIX_CFLAGS_COMPILE_${gccSuffix}" " " "${hostCflags}" \
            --suffix "NIX_LDFLAGS_${gccSuffix}" " " "${hostLdflags}"
        fi
      done
    '';
  };
  tools = with pkgs; [
    py
    autoconf
    automakeWrapped
    bzip2
    cmake
    coreutils
    diffutils
    file
    findutils
    gawk
    gccWrapped
    gettext
    git
    gnugrep
    gnumake
    gnused
    gnutar
    gzip
    jdk21_headless
    libtool
    m4
    ninja
    patch
    perl
    pkg-config
    unzip
    which
    xz
    zip
  ];
  env = {
    ANDROID_HOME = "${sdkWithLatest}";
    ANDROID_SDK_ROOT = "${sdkWithLatest}";
    ANDROID_NDK_HOME = sdk.ndkRoot;
    PYTHON = "${py}/bin/python3";
    PATH_PREFIX = pkgs.lib.makeBinPath tools;
  };
in
pkgs.writeTextDir "env.json" (builtins.toJSON env)
