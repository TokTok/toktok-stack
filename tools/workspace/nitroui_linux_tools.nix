# Host toolchain for NitroUI Linux desktop builds: Qt6 (Core, Gui, Quick) + transitive CMake deps, CMake, Ninja, clang.
let
  pkgs = import <nixpkgs> { };
  qt = pkgs.buildEnv {
    name = "qt";
    paths = with pkgs.qt6; [
      qtbase
      qtdeclarative
      qtmultimedia
      qtremoteobjects
      qtsvg
      qttools
      qtwayland
    ];
    pathsToLink = [
      "/bin"
      "/include"
      "/lib"
      "/libexec"
      "/metatypes"
      "/mkspecs"
      "/modules"
    ];
    extraOutputsToInstall = [
      "out"
      "dev"
    ];
    postBuild = ''
      ln -s lib/qt-6/plugins $out/plugins
      ln -s lib/qt-6/qml $out/qml
    '';
  };
  tools = with pkgs; [
    clang
    cmake
    ninja
    pkg-config
    python3
    binutils
    bash
    coreutils
    diffutils
    file
    findutils
    gawk
    gnugrep
    gnused
    gnutar
    gzip
    which
  ];
  cmakeDeps = [
    qt
    pkgs.libGL.out
    pkgs.libGL.dev
    pkgs.libxkbcommon.out
    pkgs.libxkbcommon.dev
    pkgs.vulkan-headers
  ];
  env = {
    CC = "${pkgs.clang}/bin/clang";
    CXX = "${pkgs.clang}/bin/clang++";
    CMAKE_PREFIX_PATH = pkgs.lib.concatStringsSep ":" cmakeDeps;
    PKG_CONFIG_PATH = pkgs.lib.makeSearchPathOutput "dev" "lib/pkgconfig" [
      qt
      pkgs.libGL
      pkgs.libxkbcommon
    ];
    QT_PLUGIN_PATH = "${qt}/plugins";
    QML_IMPORT_PATH = "${qt}/qml";
    PATH_PREFIX = pkgs.lib.makeBinPath tools;
  };
in
pkgs.writeTextDir "env.json" (builtins.toJSON env)
