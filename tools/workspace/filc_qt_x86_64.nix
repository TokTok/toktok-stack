# Desktop shared Qt 6.12 (Core, Gui, Widgets, Network, DBus, Svg, Xml,
# Concurrent, Test, RemoteObjects, Wayland, ImageFormats) + X11/XCB/Wayland/
# Fontconfig/FreeType/D-Bus/ALSA built with Fil-C 0.687 for Linux x86_64
# (--config=filc).
{
  pkgs ? import <nixpkgs> { },
}:
let
  filc = (import ./filc.nix { inherit pkgs; }).x86_64;

  filnix = pkgs.fetchFromGitHub {
    owner = "mbrock";
    repo = "filnix";
    rev = "63de00f4736c2d44e0dee9535d057b2d92bd555f";
    sha256 = "0v59ch1rzr5iarvh677bpspgkgv7igrd6rbhqxjw5cw8kdzq2086";
  };

  filcEnv = {
    CC = "${filc}/bin/clang";
    CXX = "${filc}/bin/clang++";
    LD = "${filc}/bin/ld";
    AR = "${filc}/bin/ar";
    RANLIB = "${filc}/bin/ranlib";
    NM = "${filc}/bin/nm";
    STRIP = "${filc}/bin/strip";
  };

  mkEnv =
    deps:
    let
      incFlags = pkgs.lib.concatMapStringsSep " " (d: "-I${d}/include") deps;
      libFlags = pkgs.lib.concatMapStringsSep " " (d: "-L${d}/lib -Wl,-rpath,${d}/lib") deps;
      pcPaths = pkgs.lib.concatMapStringsSep ":" (d: "${d}/lib/pkgconfig:${d}/share/pkgconfig") deps;
    in
    {
      CPPFLAGS = incFlags;
      LDFLAGS = "${libFlags} -Wl,--undefined-version";
      PKG_CONFIG_PATH = pcPaths;
      PKG_CONFIG_LIBDIR = pcPaths;
    };

  mkFilcPkg =
    {
      deps ? [ ],
      env ? { },
      nativeBuildInputs ? [ ],
      ...
    }@args:
    let
      depEnv = mkEnv deps;
      mergedEnv =
        filcEnv
        // depEnv
        // env
        // {
          CPPFLAGS = "${depEnv.CPPFLAGS} ${env.CPPFLAGS or ""}";
          LDFLAGS = "${depEnv.LDFLAGS} ${env.LDFLAGS or ""}";
        };
    in
    pkgs.stdenvNoCC.mkDerivation (
      {
        dontStrip = true;
        dontPatchELF = true;
        enableParallelBuilding = true;
        nativeBuildInputs = [
          filc
          pkgs.gnumake
          pkgs.pkg-config
        ] ++ nativeBuildInputs;
        env = mergedEnv;
      }
      // builtins.removeAttrs args [
        "deps"
        "env"
        "nativeBuildInputs"
      ]
    );

  # ---------------------------------------------------------------------------
  # Base C libraries
  # ---------------------------------------------------------------------------
  zlib = mkFilcPkg {
    pname = "filc-x86_64-zlib";
    version = pkgs.zlib.version;
    src = pkgs.zlib.src;
    patches = [ "${filnix}/ports/patch/zlib-1.4.patch" ];
    env.CFLAGS = "-O2 -fPIC";
    dontAddDisableDepTrack = true;
  };

  bzip2 = mkFilcPkg {
    pname = "filc-x86_64-bzip2";
    version = pkgs.bzip2.version;
    src = pkgs.bzip2.src;
    dontConfigure = true;
    buildPhase = ''
      runHook preBuild
      make -j"$NIX_BUILD_CORES" -f Makefile-libbz2_so CC="$CC" CFLAGS="-O2 -fPIC -D_FILE_OFFSET_BITS=64"
      runHook postBuild
    '';
    installPhase = ''
      runHook preInstall
      mkdir -p "$out/lib" "$out/include" "$out/lib/pkgconfig"
      cp -a libbz2.so* "$out/lib/"
      ln -sf libbz2.so.1.0 "$out/lib/libbz2.so"
      cp bzlib.h "$out/include/"
      cat > "$out/lib/pkgconfig/bzip2.pc" <<EOF
      prefix=$out
      exec_prefix=\''${prefix}
      libdir=\''${exec_prefix}/lib
      includedir=\''${prefix}/include

      Name: bzip2
      Description: Lossless, block-sorting data compression
      Version: ${pkgs.bzip2.version}
      Libs: -L\''${libdir} -lbz2
      Cflags: -I\''${includedir}
      EOF
      runHook postInstall
    '';
  };

  zstd = mkFilcPkg {
    pname = "filc-x86_64-zstd";
    version = pkgs.zstd.version;
    src = pkgs.zstd.src;
    patches = [ "${filnix}/ports/patch/zstd-1.5.7.patch" ];
    nativeBuildInputs = [
      pkgs.cmake
      pkgs.ninja
    ];
    postPatch = ''
      sed -i '/huf_decompress_amd64\.S/d' build/cmake/lib/CMakeLists.txt
    '';
    env.CFLAGS = "-O2 -fPIC -DZSTD_DISABLE_ASM";
    cmakeDir = "../build/cmake";
    cmakeFlags = [
      "-GNinja"
      "-DCMAKE_BUILD_TYPE=Release"
      "-DZSTD_BUILD_PROGRAMS=OFF"
      "-DZSTD_BUILD_TESTS=OFF"
      "-DZSTD_BUILD_STATIC=OFF"
      "-DZSTD_BUILD_SHARED=ON"
    ];
  };

  expat = mkFilcPkg {
    pname = "filc-x86_64-expat";
    version = pkgs.expat.version;
    src = pkgs.expat.src;
    env.CFLAGS = "-O2 -fPIC";
    configureFlags = [
      "--disable-static"
      "--enable-shared"
      "--without-examples"
      "--without-tests"
      "--without-docbook"
      "--without-xmlwf"
    ];
  };

  libffi = mkFilcPkg {
    pname = "filc-x86_64-libffi";
    version = pkgs.libffi.version;
    src = pkgs.libffi.src;
    patches = [ "${filnix}/ports/patch/libffi-3.8.0.patch" ];
    env.CFLAGS = "-O2 -fPIC";
    configureFlags = [
      "--disable-static"
      "--enable-shared"
      "--disable-docs"
      "--disable-symvers"
      "--disable-exec-static-tramp"
    ];
  };

  pcre2 = mkFilcPkg {
    pname = "filc-x86_64-pcre2";
    version = pkgs.pcre2.version;
    src = pkgs.pcre2.src;
    patches = [ "${filnix}/ports/patch/pcre2-10.49.patch" ];
    env.CFLAGS = "-O2 -fPIC";
    configureFlags = [
      "--disable-static"
      "--enable-shared"
      "--enable-pcre2-16"
      "--disable-jit"
      "--disable-pcre2grep-callout"
    ];
  };

  openssl = mkFilcPkg {
    pname = "filc-x86_64-openssl";
    version = pkgs.openssl.version;
    src = pkgs.openssl.src;
    patches = [ "${filnix}/ports/patch/openssl-3.5.9.patch" ];
    nativeBuildInputs = [ pkgs.perl ];
    configurePhase = ''
      perl ./Configure linux-x86_64 \
        no-asm no-tests no-engine shared \
        --prefix="$out" --libdir=lib --openssldir=/etc/ssl \
        -fPIC -Wl,--undefined-version
    '';
    installTargets = [ "install_sw" ];
  };

  # ---------------------------------------------------------------------------
  # X11 / XCB
  # ---------------------------------------------------------------------------
  mkAutotools =
    name: pkg: extra:
    mkFilcPkg (
      {
        pname = "filc-x86_64-${name}";
        version = pkg.version;
        src = pkg.src;
        env.CFLAGS = "-O2 -fPIC";
        configureFlags = [
          "--disable-static"
          "--enable-shared"
        ];
      }
      // extra
    );

  fixSymPrfx = ''
    sed -i 's/for ac_symprfx in "" "_"; do/for ac_symprfx in "pizlonated_"; do/g' configure
  '';

  xorgproto = pkgs.xorgproto;
  xcbproto = pkgs.xcb-proto;
  utilmacros = pkgs.util-macros;
  libpthreadstubs = mkAutotools "libpthread-stubs" pkgs.libpthread-stubs { configureFlags = [ ]; };

  libxau = mkAutotools "libxau" pkgs.libxau {
    deps = [
      xorgproto
      utilmacros
    ];
  };

  libxcb = mkAutotools "libxcb" pkgs.libxcb {
    nativeBuildInputs = [ pkgs.python3 ];
    deps = [
      xorgproto
      xcbproto
      libpthreadstubs
      libxau
    ];
    configureFlags = [
      "--enable-xkb"
      "--disable-static"
      "--enable-shared"
    ];
  };

  xtrans = pkgs.xtrans;

  libx11 = mkAutotools "libx11" pkgs.libx11 {
    deps = [
      xorgproto
      xtrans
      libxcb
      libxau
      utilmacros
    ];
    env.RAWCPP = "${pkgs.stdenv.cc}/bin/cpp -undef -traditional";
  };

  libxrender = mkAutotools "libxrender" pkgs.libxrender {
    deps = [
      xorgproto
      libx11
      libxcb
      libxau
    ];
  };

  libxext = mkAutotools "libxext" pkgs.libxext {
    deps = [
      xorgproto
      libx11
      libxcb
      libxau
    ];
  };

  libxrandr = mkAutotools "libxrandr" pkgs.libxrandr {
    deps = [
      xorgproto
      libx11
      libxext
      libxrender
      libxcb
      libxau
    ];
  };

  libxfixes = mkAutotools "libxfixes" pkgs.libxfixes {
    deps = [
      xorgproto
      libx11
      libxcb
      libxau
    ];
  };

  libxcursor = mkAutotools "libxcursor" pkgs.libxcursor {
    deps = [
      xorgproto
      libx11
      libxrender
      libxfixes
      libxcb
      libxau
    ];
  };

  libxi = mkAutotools "libxi" pkgs.libxi {
    deps = [
      xorgproto
      libx11
      libxext
      libxfixes
      libxcb
      libxau
    ];
  };

  libxscrnsaver = mkAutotools "libxscrnsaver" pkgs.libxscrnsaver {
    deps = [
      xorgproto
      libx11
      libxext
      libxcb
      libxau
    ];
  };

  xcbutil = mkAutotools "xcb-util" pkgs.libxcb-util {
    deps = [
      xorgproto
      libxcb
      libxau
    ];
  };

  xcbutilrenderutil = mkAutotools "xcb-util-renderutil" pkgs.libxcb-render-util {
    deps = [
      xorgproto
      libxcb
      libxau
    ];
  };

  xcbutilimage = mkAutotools "xcb-util-image" pkgs.libxcb-image {
    deps = [
      xorgproto
      libxcb
      libxau
      xcbutil
    ];
  };

  xcbutilcursor = mkAutotools "xcb-util-cursor" pkgs.libxcb-cursor {
    nativeBuildInputs = [ pkgs.gnum4 ];
    deps = [
      xorgproto
      libxcb
      libxau
      xcbutil
      xcbutilrenderutil
      xcbutilimage
    ];
    preConfigure = ''
      sed -i 's/-export-symbols-regex [^ ]*//' cursor/Makefile.in
      ${fixSymPrfx}
    '';
  };

  xcbutilkeysyms = mkAutotools "xcb-util-keysyms" pkgs.libxcb-keysyms {
    deps = [
      xorgproto
      libxcb
      libxau
    ];
    preConfigure = fixSymPrfx;
  };

  xcbutilwm = mkAutotools "xcb-util-wm" pkgs.libxcb-wm {
    nativeBuildInputs = [ pkgs.gnum4 ];
    deps = [
      xorgproto
      libxcb
      libxau
    ];
    preConfigure = fixSymPrfx;
  };

  # ---------------------------------------------------------------------------
  # Wayland, xkbcommon, FreeType, Fontconfig, D-Bus, ALSA
  # ---------------------------------------------------------------------------
  wayland = mkFilcPkg {
    pname = "filc-x86_64-wayland";
    version = pkgs.wayland.version;
    src = pkgs.wayland.src;
    patches = [ "${filnix}/ports/patch/wayland-1.24.0.patch" ];
    nativeBuildInputs = [
      pkgs.meson
      pkgs.ninja
      pkgs.wayland-scanner
    ];
    deps = [
      expat
      libffi
    ];
    mesonFlags = [
      "-Ddocumentation=false"
      "-Dtests=false"
      "-Dscanner=false"
    ];
  };

  wayland-protocols = pkgs.wayland-protocols;

  libxkbcommon = mkFilcPkg {
    pname = "filc-x86_64-libxkbcommon";
    version = pkgs.libxkbcommon.version;
    src = pkgs.libxkbcommon.src;
    patches = [ "${filnix}/patches/libxkbcommon-version-scripts.patch" ];
    nativeBuildInputs = [
      pkgs.meson
      pkgs.ninja
      pkgs.bison
      pkgs.wayland-scanner
    ];
    deps = [
      xorgproto
      libxcb
      libxau
      wayland
      wayland-protocols
    ];
    mesonFlags = [
      "-Denable-docs=false"
      "-Denable-tools=false"
      "-Denable-x11=true"
      "-Denable-wayland=true"
      "-Denable-xkbregistry=false"
      "-Dxkb-config-root=/usr/share/X11/xkb"
      "-Dx-locale-root=/usr/share/X11/locale"
      "-Dsysconfdir=/etc"
    ];
    buildPhase = ''
      runHook preBuild
      meson compile -j"$NIX_BUILD_CORES" xkbcommon xkbcommon-x11
      runHook postBuild
    '';
    installPhase = ''
      runHook preInstall
      meson install --no-rebuild
      runHook postInstall
    '';
  };

  freetype = mkFilcPkg {
    pname = "filc-x86_64-freetype";
    version = pkgs.freetype.version;
    src = pkgs.freetype.src;
    nativeBuildInputs = [
      pkgs.meson
      pkgs.ninja
    ];
    deps = [
      zlib
      bzip2
    ];
    mesonFlags = [
      "-Dpng=disabled"
      "-Dharfbuzz=disabled"
      "-Dbrotli=disabled"
      "-Dzlib=enabled"
      "-Dbzip2=enabled"
    ];
  };

  fontconfig = mkFilcPkg {
    pname = "filc-x86_64-fontconfig";
    version = pkgs.fontconfig.version;
    src = pkgs.fontconfig.src;
    patches = [ "${filnix}/patches/fontconfig-2.18-filc.patch" ];
    nativeBuildInputs = [
      pkgs.gperf
      pkgs.python3
    ];
    deps = [
      expat
      freetype
      zlib
      bzip2
    ];
    env.CFLAGS = "-O2 -fPIC";
    preConfigure = ''
      sed -i 's/ftglue\.lo/ftglue.lo fcfilc.lo/' src/Makefile.in
      ${fixSymPrfx}
    '';
    configureFlags = [
      "--sysconfdir=/etc"
      "--localstatedir=/var"
      "--disable-docs"
      "--disable-nls"
      "--disable-cache-build"
      "--disable-static"
      "--enable-shared"
    ];
    installFlags = [
      "sysconfdir=\${out}/etc"
      "localstatedir=\${out}/var"
    ];
  };

  dbus = mkFilcPkg {
    pname = "filc-x86_64-dbus";
    version = pkgs.dbus.version;
    src = pkgs.dbus.src;
    patches = [ "${filnix}/ports/patch/dbus-1.16.2.patch" ];
    nativeBuildInputs = [
      pkgs.meson
      pkgs.ninja
      pkgs.python3
    ];
    postPatch = ''
      patchShebangs .
    '';
    deps = [ expat ];
    mesonAutoFeatures = "auto";
    mesonFlags = [
      "-Dtools=false"
      "-Dapparmor=disabled"
      "-Dselinux=disabled"
      "-Dsystemd=disabled"
      "-Dmodular_tests=disabled"
      "-Dxml_docs=disabled"
      "-Ddoxygen_docs=disabled"
      "-Dducktype_docs=disabled"
      "-Dqt_help=disabled"
    ];
  };

  alsa-lib = mkFilcPkg {
    pname = "filc-x86_64-alsa-lib";
    version = pkgs.alsa-lib.version;
    src = pkgs.alsa-lib.src;
    patches = [
      "${filnix}/patches/alsa-link-warning.patch"
      "${filnix}/patches/alsa-seq-unpacked-pointers.patch"
      ../../third_party/patches/alsa_filc.patch
    ];
    nativeBuildInputs = [
      pkgs.autoconf
      pkgs.automake
      pkgs.libtool
    ];
    env.CFLAGS = "-O2 -fPIC";
    preConfigure = ''
      sed -i 's/#if defined(HAVE_LIBDL) && defined(__GLIBC__) && !defined(__UCLIBC__)/& \&\& !defined(__FILC__)/' src/dlmisc.c
      autoreconf -fi
      ${fixSymPrfx}
    '';
    configureFlags = [
      "--disable-static"
      "--enable-shared"
      "--disable-python"
      "--without-versioned"
    ];
  };

  sysroot = pkgs.symlinkJoin {
    name = "filc-x86_64-qt-sysroot";
    paths = [
      zlib
      bzip2
      zstd
      expat
      libffi
      pcre2
      openssl
      xorgproto
      xcbproto
      utilmacros
      libpthreadstubs
      libxau
      libxcb
      xtrans
      libx11
      libxrender
      libxext
      libxrandr
      libxfixes
      libxcursor
      libxi
      libxscrnsaver
      xcbutil
      xcbutilrenderutil
      xcbutilimage
      xcbutilcursor
      xcbutilkeysyms
      xcbutilwm
      wayland
      wayland-protocols
      libxkbcommon
      freetype
      fontconfig
      dbus
      alsa-lib
    ];
  };

  hostQt = pkgs.symlinkJoin {
    name = "qt6-host-tools";
    paths = [
      pkgs.qt6.qtbase
      pkgs.qt6.qtbase.dev
      pkgs.qt6.qtsvg
      pkgs.qt6.qtsvg.dev
      pkgs.qt6.qtwayland
      pkgs.qt6.qtwayland.dev
      pkgs.qt6.qtremoteobjects
      pkgs.qt6.qtremoteobjects.dev
    ];
  };

  # ---------------------------------------------------------------------------
  # Qt 6.12 (shared)
  # ---------------------------------------------------------------------------
  qtbase = mkFilcPkg {
    pname = "filc-x86_64-qtbase";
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
      pkgs.python3
    ];
    deps = [ sysroot ];
    env = {
      CXXFLAGS = "-DQT_MESSAGELOGCONTEXT -I${sysroot}/include";
      CFLAGS = "-I${sysroot}/include";
    };
    cmakeFlags = [
      "-GNinja"
      "-DCMAKE_BUILD_TYPE=Release"
      "-DCMAKE_PREFIX_PATH=${sysroot};${filc}/filc/pizfix"
      "-DCMAKE_IGNORE_PREFIX_PATH=${pkgs.glibc};${pkgs.glibc.dev}"
      "-DCMAKE_IGNORE_PATH=${pkgs.glibc}/lib;${pkgs.glibc.dev}/include"
      "-DCMAKE_INSTALL_RPATH=${placeholder "out"}/lib;${sysroot}/lib"
      "-DQT_HOST_PATH=${hostQt}"
      "-DBUILD_SHARED_LIBS=ON"
      "-DQT_BUILD_EXAMPLES=OFF"
      "-DQT_BUILD_TESTS=OFF"
      "-DFEATURE_appstore_compliant=ON"
      "-DFEATURE_force_asserts=ON"
      "-DFEATURE_relocatable=OFF"
      "-DINPUT_doubleconversion=qt"
      "-DINPUT_harfbuzz=qt"
      "-DINPUT_libjpeg=qt"
      "-DINPUT_libpng=qt"
      "-DINPUT_pcre=system"
      "-DFEATURE_system_zlib=ON"
      "-DFEATURE_zstd=ON"
      "-DFEATURE_wayland=ON"
      "-DFEATURE_xcb=ON"
      "-DTEST_xcb_syslibs=TRUE"
      "-DFEATURE_fontconfig=ON"
      "-DINPUT_dbus=linked"
      "-DINPUT_openssl=linked"
      "-DINPUT_opengl=no"
      "-DFEATURE_glib=OFF"
      "-DFEATURE_icu=OFF"
      "-DFEATURE_androiddeployqt=OFF"
      "-DFEATURE_brotli=OFF"
      "-DFEATURE_macdeployqt=OFF"
      "-DFEATURE_printsupport=OFF"
      "-DFEATURE_qmake=OFF"
      "-DFEATURE_sql=OFF"
      "-DFEATURE_version_tagging=OFF"
      "-DHAVE_LD_VERSION_SCRIPT=OFF"
      "-DFEATURE_forkfd_pidfd=OFF"
      "-DOPENSSL_ROOT_DIR=${sysroot}"
    ];
  };

  mkQtModule =
    name: pkg: extra:
    mkFilcPkg (
      {
        pname = "filc-x86_64-${name}";
        version = pkg.version;
        src = pkg.src;
        nativeBuildInputs = [
          pkgs.cmake
          pkgs.ninja
          pkgs.perl
          pkgs.python3
          pkgs.wayland-scanner
        ];
        deps = [
          sysroot
          qtbase
        ];
        env = {
          CXXFLAGS = "-DQT_MESSAGELOGCONTEXT -I${sysroot}/include";
        };
        cmakeFlags = [
          "-GNinja"
          "-DCMAKE_BUILD_TYPE=Release"
          "-DCMAKE_PREFIX_PATH=${qtbase};${sysroot}"
          "-DCMAKE_INSTALL_RPATH=${placeholder "out"}/lib;${qtbase}/lib;${sysroot}/lib"
          "-DQT_HOST_PATH=${hostQt}"
          "-DQT_BUILD_EXAMPLES=OFF"
          "-DQT_BUILD_TESTS=OFF"
        ];
      }
      // extra
    );

  qtsvg = mkQtModule "qtsvg" pkgs.qt6.qtsvg { };

  qtimageformats = mkQtModule "qtimageformats" pkgs.qt6.qtimageformats {
    patches = [ ../../third_party/patches/qtimageformats_filc.patch ];
  };

  qtwayland = mkQtModule "qtwayland" pkgs.qt6.qtwayland { };

  qtremoteobjects = mkQtModule "qtremoteobjects" pkgs.qt6.qtremoteobjects { };
in
pkgs.symlinkJoin {
  name = "qt-filc-x86_64-${pkgs.qt6.qtbase.version}";
  paths = [
    qtbase
    qtsvg
    qtimageformats
    qtwayland
    qtremoteobjects
    sysroot
  ];
  postBuild = ''
    mkdir -p "$out/qml" "$out/metatypes" "$out/modules"
  '';
}
