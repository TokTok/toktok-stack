# Headless static Qt 6.12 (Core, Gui/QImage, Network, RemoteObjects) cross-compiled
# with Fil-C 0.687 for Linux aarch64, for bundling the Fil-C Tox service
# (libtoxservice.so) in Android APKs.
{
  pkgs ? import <nixpkgs> { },
}:
let
  filc = (import ./filc.nix { inherit pkgs; }).arm64;
  triple = "aarch64-unknown-linux-gnu";

  filnix = pkgs.fetchFromGitHub {
    owner = "mbrock";
    repo = "filnix";
    rev = "63de00f4736c2d44e0dee9535d057b2d92bd555f";
    sha256 = "0v59ch1rzr5iarvh677bpspgkgv7igrd6rbhqxjw5cw8kdzq2086";
  };

  filcEnv = {
    CC = "${filc}/bin/${triple}-clang";
    CXX = "${filc}/bin/${triple}-clang++";
    LD = "${filc}/bin/${triple}-ld";
    AR = "${filc}/bin/${triple}-ar";
    RANLIB = "${filc}/bin/${triple}-ranlib";
    NM = "${filc}/bin/${triple}-nm";
    STRIP = "${filc}/bin/${triple}-strip";
  };

  mkFilcPkg =
    args:
    pkgs.stdenvNoCC.mkDerivation (
      {
        dontStrip = true;
        dontPatchELF = true;
        dontDisableStatic = true;
        enableParallelBuilding = true;
        nativeBuildInputs = [ filc ] ++ (args.nativeBuildInputs or [ ]);
        env = filcEnv // (args.env or { });
      }
      // builtins.removeAttrs args [
        "env"
        "nativeBuildInputs"
      ]
    );

  zlib = mkFilcPkg {
    pname = "filc-arm64-zlib";
    version = "1.3.2";
    src = pkgs.fetchurl {
      url = "https://github.com/madler/zlib/releases/download/v1.3.2/zlib-1.3.2.tar.xz";
      sha256 = "1wwjlx10wpgr6npbqrvnyw50461kkjnvg4xp3ffm5nm4hd3nb86p";
    };
    patches = [ "${filnix}/ports/patch/zlib-1.3.2.patch" ];
    nativeBuildInputs = [ pkgs.gnumake ];
    env.CFLAGS = "-O2 -fPIC";
    configureFlags = [ "--static" ];
    dontAddDisableDepTrack = true;
  };

  pcre2 = mkFilcPkg {
    pname = "filc-arm64-pcre2";
    version = "10.48";
    src = pkgs.fetchurl {
      url = "https://github.com/PCRE2Project/pcre2/releases/download/pcre2-10.48/pcre2-10.48.tar.bz2";
      sha256 = "1vf8y81j1lcichabbrqngjc0rh29zkq9za0ann417hrsdzgqzimn";
    };
    patches = [ "${filnix}/patches/pcre2-10.48-filc-match.patch" ];
    nativeBuildInputs = [ pkgs.gnumake ];
    env.CFLAGS = "-O2 -fPIC";
    configureFlags = [
      "--host=${triple}"
      "--disable-shared"
      "--enable-static"
      "--enable-pcre2-16"
      "--disable-jit"
      "--disable-pcre2grep-callout"
    ];
  };

  openssl = mkFilcPkg {
    pname = "filc-arm64-openssl";
    version = "3.5.9";
    src = pkgs.fetchurl {
      url = "https://github.com/openssl/openssl/releases/download/openssl-3.5.9/openssl-3.5.9.tar.gz";
      sha256 = "16l5xgqp1ii4vffbr8ap2wqbn8jqrm6x6aflzdvhvw7fw815cgv0";
    };
    patches = [ "${filnix}/ports/patch/openssl-3.5.9.patch" ];
    nativeBuildInputs = [
      pkgs.gnumake
      pkgs.perl
    ];
    configurePhase = ''
      perl ./Configure linux-aarch64 \
        no-asm no-shared no-tests \
        --prefix="$out" --libdir=lib --openssldir=/etc/ssl \
        -fPIC
    '';
    installTargets = [ "install_sw" ];
  };

  sysroot = pkgs.symlinkJoin {
    name = "filc-arm64-qt-sysroot";
    paths = [
      zlib
      pcre2
      openssl
    ];
  };

  hostQt = pkgs.symlinkJoin {
    name = "qt6-host-tools";
    paths = [
      pkgs.qt6.qtbase
      pkgs.qt6.qtbase.dev
      pkgs.qt6.qtremoteobjects
      pkgs.qt6.qtremoteobjects.dev
    ];
  };

  toolchainFile = pkgs.writeText "filc-aarch64-toolchain.cmake" ''
    set(CMAKE_SYSTEM_NAME Linux)
    set(CMAKE_SYSTEM_PROCESSOR aarch64)

    set(CMAKE_C_COMPILER ${filc}/bin/${triple}-clang)
    set(CMAKE_CXX_COMPILER ${filc}/bin/${triple}-clang++)
    set(CMAKE_AR ${filc}/bin/${triple}-ar)
    set(CMAKE_RANLIB ${filc}/bin/${triple}-ranlib)
    set(CMAKE_NM ${filc}/bin/${triple}-nm)
    set(CMAKE_STRIP ${filc}/bin/${triple}-strip)
    set(CMAKE_MAKE_PROGRAM ${pkgs.ninja}/bin/ninja CACHE FILEPATH "")

    set(CMAKE_FIND_ROOT_PATH ${sysroot} ${hostQt})
    set(CMAKE_PREFIX_PATH ${sysroot})

    set(CMAKE_FIND_ROOT_PATH_MODE_PROGRAM NEVER)
    set(CMAKE_FIND_ROOT_PATH_MODE_LIBRARY ONLY)
    set(CMAKE_FIND_ROOT_PATH_MODE_INCLUDE ONLY)
    set(CMAKE_FIND_ROOT_PATH_MODE_PACKAGE ONLY)

    set(CMAKE_C_FLAGS_INIT "-fPIC -I${sysroot}/include")
    set(CMAKE_CXX_FLAGS_INIT "-fPIC -I${sysroot}/include")
    set(CMAKE_EXE_LINKER_FLAGS_INIT "-static -Wl,-z,max-page-size=16384 -L${sysroot}/lib")
  '';

  qtbase = mkFilcPkg {
    pname = "filc-arm64-qtbase";
    version = pkgs.qt6.qtbase.version;
    src = pkgs.qt6.qtbase.src;
    patches = [
      "${filnix}/patches/qt6-base-filc.patch"
      ../../third_party/patches/qtbase_filc.patch
      "${filnix}/patches/qt6-container-rotate-filc.patch"
      "${filnix}/patches/qt5-forkfd-fork.patch"
    ];
    nativeBuildInputs = [
      pkgs.cmake
      pkgs.ninja
      pkgs.perl
      pkgs.pkg-config
      pkgs.python3
    ];
    env = {
      CXXFLAGS = "-DQT_MESSAGELOGCONTEXT";
      PKG_CONFIG_PATH = "${sysroot}/lib/pkgconfig";
      PKG_CONFIG_LIBDIR = "${sysroot}/lib/pkgconfig";
    };
    cmakeFlags = [
      "-DCMAKE_TOOLCHAIN_FILE=${toolchainFile}"
      "-DCMAKE_MAKE_PROGRAM=${pkgs.ninja}/bin/ninja"
      "-DCMAKE_BUILD_TYPE=Release"
      "-DQT_HOST_PATH=${hostQt}"
      "-DBUILD_SHARED_LIBS=OFF"
      "-DQT_BUILD_EXAMPLES=OFF"
      "-DQT_BUILD_TESTS=OFF"
      "-DFEATURE_appstore_compliant=ON"
      "-DFEATURE_force_asserts=ON"
      "-DINPUT_doubleconversion=qt"
      "-DINPUT_libjpeg=qt"
      "-DINPUT_libpng=qt"
      "-DINPUT_pcre=system"
      "-DFEATURE_system_zlib=ON"
      "-DFEATURE_zstd=OFF"
      "-DFEATURE_widgets=OFF"
      "-DINPUT_opengl=no"
      "-DFEATURE_xcb=OFF"
      "-DFEATURE_wayland=OFF"
      "-DFEATURE_dbus=OFF"
      "-DFEATURE_fontconfig=OFF"
      "-DINPUT_freetype=no"
      "-DFEATURE_glib=OFF"
      "-DFEATURE_icu=OFF"
      "-DFEATURE_androiddeployqt=OFF"
      "-DFEATURE_brotli=OFF"
      "-DFEATURE_macdeployqt=OFF"
      "-DFEATURE_printsupport=OFF"
      "-DFEATURE_qmake=OFF"
      "-DFEATURE_sql=OFF"
      "-DINPUT_openssl=linked"
      "-DFEATURE_version_tagging=OFF"
      "-DHAVE_LD_VERSION_SCRIPT=OFF"
      "-DFEATURE_forkfd_pidfd=OFF"
      "-DFEATURE_arm_crypto=OFF"
      "-DOPENSSL_ROOT_DIR=${sysroot}"
      "-DOPENSSL_USE_STATIC_LIBS=TRUE"
    ];
    dontAddPrefix = false;
  };

  qtremoteobjects = mkFilcPkg {
    pname = "filc-arm64-qtremoteobjects";
    version = pkgs.qt6.qtremoteobjects.version;
    src = pkgs.qt6.qtremoteobjects.src;
    nativeBuildInputs = [
      pkgs.cmake
      pkgs.ninja
      pkgs.perl
      pkgs.pkg-config
      pkgs.python3
    ];
    cmakeFlags = [
      "-DCMAKE_TOOLCHAIN_FILE=${qtbase}/lib/cmake/Qt6/qt.toolchain.cmake"
      "-DCMAKE_MAKE_PROGRAM=${pkgs.ninja}/bin/ninja"
      "-DCMAKE_BUILD_TYPE=Release"
      "-DQT_BUILD_EXAMPLES=OFF"
      "-DQT_BUILD_TESTS=OFF"
    ];
  };
in
pkgs.symlinkJoin {
  name = "qt-filc-arm64-${pkgs.qt6.qtbase.version}";
  paths = [
    qtbase
    qtremoteobjects
    sysroot
  ];
}
