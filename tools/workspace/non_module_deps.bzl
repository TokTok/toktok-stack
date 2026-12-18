load("@bazel_tools//tools/build_defs/repo:http.bzl", "http_archive")
load("@bazel_tools//tools/build_defs/repo:local.bzl", "new_local_repository")
load("@rules_haskell//haskell:nixpkgs.bzl", "haskell_register_ghc_nixpkgs")
load("@rules_nixpkgs_core//:nixpkgs.bzl", "nixpkgs_package")
load("//tools/workspace:github.bzl", "github_archive", "new_github_archive")
load("//tools/workspace:python.bzl", "python_repository")

def _non_module_deps_impl(ctx):
    haskell_register_ghc_nixpkgs(
        name = "rules_haskell",
        attribute_path = "ghc",
        ghcopts = [
            "-j24",
            "-Wall",
            #"-Werror",
            "-XHaskell2010",
            "-fdiagnostics-color=always",
            "-Wno-redundant-constraints",
            "-Wno-unused-imports",
            "-optc=-Wno-unused-command-line-argument",
            "-optl=-Wno-unused-command-line-argument",
            "-optl=-Wl,--no-fatal-warnings",
        ],
        nix_file = "//:ghc.nix",
        register = False,
        repository = "@nixpkgs",
        version = "9.10.3",
    )

    nixpkgs_package(
        name = "bash",
        build_file = "//third_party:bash.BUILD",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "diffutils",
        build_file = "//third_party:diffutils.BUILD",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "autoconf",
        build_file = "//third_party:autoconf.BUILD",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "automake",
        build_file = "//third_party:automake.BUILD",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "libtool",
        build_file = "//third_party:libtool.BUILD",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "git",
        build_file = "//third_party:git.BUILD",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "m4",
        build_file = "//third_party:m4.BUILD",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "cmake",
        build_file = "//third_party:cmake.BUILD",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "gnumake",
        build_file = "//third_party:gnumake.BUILD",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "patchelf",
        build_file = "//third_party:patchelf.BUILD",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "perl",
        build_file = "//third_party:perl.BUILD",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "haskellPackages.happy",
        build_file = "//third_party/haskell:happy.BUILD",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "haskellPackages.alex",
        build_file = "//third_party/haskell:alex.BUILD",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "haskellPackages.hspec-discover",
        build_file = "//third_party/haskell:hspec-discover.BUILD",
        nix_file_content = """
            let pkgs = import <nixpkgs> {}; in
            pkgs.haskell.lib.compose.justStaticExecutables pkgs.haskellPackages.hspec-discover
        """,
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "haskellPackages.c2hs",
        build_file = "//third_party/haskell:c2hs.BUILD",
        nix_file = "//tools/workspace:c2hs.nix",
        repository = "@nixpkgs",
    )

    # Python
    # =========================================================

    # https://github.com/python/mypy
    new_github_archive(
        name = "mypy",
        integrity = "sha256-fufY7rOarKQ9K+ZNpnSmlP6LXi71q6Fs7wrzpfyqzKU=",
        repo = "python/mypy",
        version = "v1.14.0",
    )

    # https://github.com/python/mypy_extensions
    new_github_archive(
        name = "mypy_extensions",
        integrity = "sha256-c6N0BjqeVoXZ5CRGK/i6EBPHkWlzPu+9IAEO5dYVenM=",
        repo = "python/mypy_extensions",
        version = "1.0.0",
    )

    # https://github.com/python/typing_extensions
    new_github_archive(
        name = "typing_extensions",
        integrity = "sha256-2H2q0wR96X4PoOpfoj0rpXSND5O2TMDXdefR3w1AkO0=",
        repo = "python/typing_extensions",
        strip_prefix = "/src",
        version = "4.12.2",
    )

    # https://github.com/python/typeshed
    new_github_archive(
        name = "typeshed",
        integrity = "sha256-5xk4xOdabdwespPoOvc6ap1RrBkkTO8FpN3/HsW2f84=",
        repo = "python/typeshed",
        version = "ca6251ad64cf6747c61ed5a453d943264a106008",
    )

    # https://github.com/psf/requests
    new_github_archive(
        name = "requests",
        integrity = "sha256-znCcnHEQmvxtAwizl12rIxwD+0FKxXK8vVXkCQnworM=",
        repo = "psf/requests",
        version = "v2.32.3",
    )

    # https://github.com/urllib3/urllib3
    new_github_archive(
        name = "urllib3",
        integrity = "sha256-Gpe9Lvk9yoizguQQl9kg9dzU795IZsIwX/jq6oL38CE=",
        repo = "urllib3/urllib3",
        version = "2.3.0",
    )

    # https://github.com/kjd/idna
    new_github_archive(
        name = "idna",
        integrity = "sha256-X7o3TgVoDZvi/E+hMSRIHQMYVzuGEqC4yWWL/AJ1ZqU=",
        repo = "kjd/idna",
        version = "v3.10",
    )

    # https://github.com/certifi/python-certifi
    new_github_archive(
        name = "certifi",
        integrity = "sha256-OocLi+9du+EW33fdefMnwv1pLq+D8Ma71DF+iM9BERE=",
        repo = "certifi/python-certifi",
        version = "2024.12.14",
    )

    # https://github.com/chardet/chardet
    new_github_archive(
        name = "chardet",
        integrity = "sha256-hd+/gy8hbRSo710DHqvA7P8bMts6lvn64lKfZCGo/UA=",
        repo = "chardet/chardet",
        version = "5.2.0",
    )

    # C/C++ dependencies
    # =========================================================

    # https://github.com/jedisct1/libsodium/tree/stable
    new_github_archive(
        name = "libsodium",
        integrity = "sha256-6lBZFumnoIC2PIOswlwlAAr1va1C8wwvMMt++85VqXU=",
        repo = "jedisct1/libsodium",
        version = "0a5f2423db76c6fd323c5496b8635bf84b3cf040",
    )

    # https://ftp.gnu.org/pub/gnu/ncurses
    http_archive(
        name = "ncurses",
        build_file = "//third_party:ncurses.BUILD",
        integrity = "sha256-E22RvCaamleF5fnpgLx2q1dCj2BM4+WlqQzrx2eXHMY=",
        strip_prefix = "ncurses-6.5",
        urls = [
            "https://invisible-island.net/archives/ncurses/ncurses-6.5.tar.gz",
            "https://ftp.gnu.org/pub/gnu/ncurses/ncurses-6.5.tar.gz",
        ],
    )

    http_archive(
        name = "ev",
        build_file = "//third_party:ev.BUILD",
        sha256 = "507eb7b8d1015fbec5b935f34ebed15bf346bed04a11ab82b8eee848c4205aea",
        strip_prefix = "libev-4.33",
        urls = ["http://dist.schmorp.de/libev/libev-4.33.tar.gz"],
    )

    # https://github.com/FFmpeg/nv-codec-headers
    new_github_archive(
        name = "ffnvcodec",
        repo = "FFmpeg/nv-codec-headers",
        sha256 = "f9cdd2dd0eff4c86769d9c427fe743d0038c166f4831f008d37500deec65128e",
        version = "9934f17316b66ce6de12f3b82203a298bc9351d8",
    )

    # https://ffmpeg.org/releases
    http_archive(
        name = "ffmpeg",
        build_file = "//third_party:ffmpeg.BUILD",
        sha256 = "1a4d394ae63d190a526cd052eb4415c156b5c5e2df37efab41a7de0b8fde2433",
        strip_prefix = "ffmpeg-9.1",
        urls = ["https://ffmpeg.org/releases/ffmpeg-9.1.tar.xz"],
    )

    # https://github.com/simdjson/simdjson/releases
    new_github_archive(
        name = "simdjson",
        integrity = "sha256-hl/62dOtM7ARIHS6iJ7pNNtT1hPq/GOS7A0aDJ5bAFc=",
        repo = "simdjson/simdjson",
        version = "v3.11.6",
    )

    # https://github.com/ianlancetaylor/libbacktrace
    new_github_archive(
        name = "libbacktrace",
        integrity = "sha256-khG7h63XzNymJax129Tp9XJvHpnaVMTxWD0Poh44DJs=",
        repo = "ianlancetaylor/libbacktrace",
        version = "1db85642e3fca189cf4e076f840a45d6934b2456",
    )

    new_github_archive(
        name = "kimageformats",
        integrity = "sha256-MyH1YZz8zHSUL6L6wgqEY7W7GBCYZLckMkaEOcWUgzM=",
        repo = "KDE/kimageformats",
        version = "v6.10.0",
    )

    http_archive(
        name = "libcap",
        build_file = "//third_party:libcap.BUILD",
        sha256 = "db7de848064e656a0bb528dae6d53ff20c82e849d509cecd015a04d2fec8369d",
        strip_prefix = "libcap-2.33",
        urls = ["https://www.kernel.org/pub/linux/libs/security/linux-privs/libcap2/libcap-2.33.tar.gz"],
    )

    # https://github.com/libexif/libexif
    new_github_archive(
        name = "libexif",
        integrity = "sha256-tsLrkGxLL/VgM1k3AF9M5Ev02UCzGllAcUSI9usAOQU=",
        repo = "libexif/libexif",
        version = "8f013418c2ee71f7aaa81b1699e48d9d3c22dd9b",
    )

    # https://github.com/fukuchi/libqrencode
    new_github_archive(
        name = "libqrencode",
        repo = "fukuchi/libqrencode",
        sha256 = "0b9af8ce90939259465e2b0f100a60433eaa4242269738c71d46f311cf557401",
        version = "715e29fd4cd71b6e452ae0f4e36d917b43122ce8",
    )

    # https://github.com/webmproject/libvpx
    new_github_archive(
        name = "libvpx",
        repo = "webmproject/libvpx",
        sha256 = "9c4bd72226fe644f7283613cd624c80dbef1da413092a496393d16395206c291",
        version = "v1.15.0",
    )

    # https://github.com/zeromq/libzmq
    new_github_archive(
        name = "libzmq",
        repo = "zeromq/libzmq",
        sha256 = "49b9d6cd12275d94a27724fcda646554f13af27857e3fe778b72cb245c74976e",
        version = "v4.3.5",
    )

    # https://github.com/kcat/openal-soft
    new_github_archive(
        name = "openal",
        repo = "kcat/openal-soft",
        sha256 = "4acd4cdd3295658c8cfdf53b67782f6812ab9499913ed2dc9acc03c6cf7329c5",
        version = "openal-soft-1.20.1",
    )

    # https://github.com/cisco/openh264
    new_github_archive(
        name = "openh264",
        repo = "cisco/openh264",
        sha256 = "b1ca643eadbbf16f74c86a66ab487f38691d8dbdda435683b149b2ce2c8077ec",
        version = "v2.6.0",
    )

    # https://github.com/xiph/opus
    new_github_archive(
        name = "opus",
        repo = "xiph/opus",
        sha256 = "c26f6200778c844cf5211f0d2dbaafadce3f20e9e8efe7495e01aaa9987c5b13",
        version = "v1.5.2",
    )

    new_local_repository(
        name = "pthread",
        build_file = "//third_party:pthread.BUILD",
        path = "third_party/pthread",
    )

    new_local_repository(
        name = "psocket",
        build_file_content = """
load("@rules_cc//cc:defs.bzl", "cc_library")

# POSIX networking library.
#
# For Windows, we use the Winsock libraries, for everything else we assume it's
# already exposed by libc.
cc_library(
    name = "psocket",
    linkopts = select({
        "@toktok//tools/config:windows": [
            "-liphlpapi",
            "-lws2_32",
        ],
        "//conditions:default": [],
    }),
    visibility = ["//visibility:public"],
)
""",
        path = "third_party",
    )

    # https://github.com/libunwind/libunwind/releases
    http_archive(
        name = "libunwind",
        build_file = "//third_party:libunwind.BUILD",
        sha256 = "ddf0e32dd5fafe5283198d37e4bf9decf7ba1770b6e7e006c33e6df79e6a6157",
        strip_prefix = "libunwind-1.8.1",
        urls = ["https://github.com/libunwind/libunwind/releases/download/v1.8.1/libunwind-1.8.1.tar.gz"],
    )

    # https://github.com/tukaani-project/xz/releases
    http_archive(
        name = "libxz",
        build_file = "//third_party:libxz.BUILD",
        sha256 = "b1d45295d3f71f25a4c9101bd7c8d16cb56348bbef3bbc738da0351e17c73317",
        strip_prefix = "xz-5.6.3",
        urls = ["https://github.com/tukaani-project/xz/releases/download/v5.6.3/xz-5.6.3.tar.gz"],
    )

    http_archive(
        name = "sdl2",
        build_file = "//third_party:sdl2.BUILD",
        sha256 = "349268f695c02efbc9b9148a70b85e58cefbbf704abd3e91be654db7f1e2c863",
        strip_prefix = "SDL2-2.0.12",
        urls = ["https://github.com/libsdl-org/SDL/releases/download/release-2.0.12/SDL2-2.0.12.tar.gz"],
    )

    # https://github.com/sqlcipher/sqlcipher
    new_github_archive(
        name = "sqlcipher",
        repo = "sqlcipher/sqlcipher",
        sha256 = "93a7475183d47e2d33f85aefa7518e8730796f103612d36ae191ae56209104e0",
        version = "v4.6.1",
    )

    # https://github.com/tcltk/tcl
    new_github_archive(
        name = "tcl",
        repo = "tcltk/tcl",
        sha256 = "cb79bf805a7ee1227106167ab398017e5a4199eeb1eb3da24d5e70f8a3614614",
        version = "a18a9d248b4794c7a0c70698c2575bc78d3c1ae4",
    )

    # A JDK with AWT's X11 libraries, to run desktop apps: the build's is headless.
    nixpkgs_package(
        name = "jdk21",
        attribute_path = "jdk21",
        build_file_content = """
package(default_visibility = ["//visibility:public"])
filegroup(name = "java", srcs = ["bin/java"])
""",
        repository = "@nixpkgs",
    )

    # OpenGL for desktop apps on hosts without a system libGL.
    nixpkgs_package(
        name = "libgl",
        attribute_path = "libGL",
        build_file_content = """
package(default_visibility = ["//visibility:public"])
filegroup(name = "libGL", srcs = ["lib/libGL.so.1"])
""",
        repository = "@nixpkgs",
    )

    # llvm-symbolizer for the sanitizer options in .bazelrc. Nothing else keeps
    # it in the CI image.
    nixpkgs_package(
        name = "llvm_symbolizer",
        attribute_path = "rustc.llvmPackages.llvm",
        build_file_content = 'exports_files(["bin/llvm-symbolizer"])',
        repository = "@nixpkgs",
    )

    # Software OpenGL (llvmpipe) and Xvfb for headless UI tests.
    # Built minimal (llvmpipe-only, no Vulkan/OpenCL/GPU drivers) against
    # rustc.llvmPackages so /nix/store shares a single LLVM instead of pulling
    # a second libLLVM closure (~578 MB) plus unused GPU drivers (~262 MB).
    nixpkgs_package(
        name = "mesa",
        build_file_content = """
package(default_visibility = ["//visibility:public"])
filegroup(name = "egl_vendor", srcs = ["share/glvnd/egl_vendor.d/50_mesa.json"])
""",
        nix_file_content = """
let
  pkgs = import <nixpkgs> {};
in
((pkgs.mesa.override {
  llvmPackages = pkgs.rustc.llvmPackages;
  galliumDrivers = [ "llvmpipe" ];
  vulkanDrivers = [ ];
  vulkanLayers = [ ];
  eglPlatforms = [ "x11" ];
  enablePatentEncumberedCodecs = false;
  withValgrind = false;
}).overrideAttrs (old: {
  outputs = [ "out" ];
  separateDebugInfo = false;
  buildInputs = builtins.filter (
    p:
    let
      name = pkgs.lib.toLower (p.pname or p.name or "");
    in
    !(builtins.elem name [
      "libva"
      "libva-minimal"
      "mesa-libclc"
      "spirv-llvm-translator"
    ])
  ) old.buildInputs;
  mesonFlags =
    (builtins.filter (
      f:
      !(pkgs.lib.hasPrefix "-Dgallium-rusticl" f)
      && !(pkgs.lib.hasPrefix "-Dteflon" f)
      && !(pkgs.lib.hasPrefix "-Dtools=" f)
      && !(pkgs.lib.hasPrefix "-Dinstall-mesa-clc" f)
      && !(pkgs.lib.hasPrefix "-Dinstall-precomp-compiler" f)
      && !(pkgs.lib.hasPrefix "-Dintel-rt" f)
    ) old.mesonFlags)
    ++ [
      "-Dgallium-rusticl=false"
      "-Dgallium-va=disabled"
      "-Dteflon=false"
      "-Dintel-rt=disabled"
    ];
  postInstall = "";
  postFixup = ''
    for js in $out/share/glvnd/egl_vendor.d/*.json; do
      substituteInPlace "$js" --replace-fail '"libEGL_' '"'"$out/lib/libEGL_"
    done
    rm -f $out/lib/pkgconfig/dri.pc
    for header in ${toString pkgs.mesa-gl-headers.headers}; do
      rm -f $out/$header
    done
    find $out -type d -empty -delete
  '';
}))
""",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "wine",
        attribute_path = "wineWow64Packages.minimal",
        build_file_content = """
package(default_visibility = ["//visibility:public"])
exports_files(["bin/wine", "bin/wineserver"])
filegroup(name = "bin", srcs = ["bin/wine", "bin/wineserver"])
""",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "xvfb",
        attribute_path = "xvfb",
        build_file_content = """
package(default_visibility = ["//visibility:public"])
filegroup(name = "bin", srcs = ["bin/Xvfb"])
""",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "pandoc",
        attribute_path = "pandoc",
        build_file_content = """
package(default_visibility = ["//visibility:public"])
alias(name = "pandoc", actual = ":bin")
filegroup(name = "bin", srcs = ["bin/pandoc"])
""",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "nasm",
        build_file_content = """
package(default_visibility = ["//visibility:public"])
alias(name = "nasm", actual = ":bin")
filegroup(name = "bin", srcs = ["bin/nasm"])
""",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "yasm",
        build_file_content = """
package(default_visibility = ["//visibility:public"])
alias(name = "yasm", actual = ":bin")
filegroup(name = "bin", srcs = ["bin/yasm"])
""",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "alsa-lib",
        attribute_path = "alsa-lib",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "asound",
        attribute_path = "alsa-lib.dev",
        build_file = "//third_party:asound.BUILD",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "openssl.out",
        attribute_path = "openssl.out",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "openssl",
        attribute_path = "openssl.dev",
        build_file = "//third_party:openssl.BUILD",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "gettext",
        attribute_path = "gettext",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "xz",
        attribute_path = "xz",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "gl.out",
        attribute_path = "libGL.out",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "gl",
        attribute_path = "libGL.dev",
        build_file = "//third_party:gl.BUILD",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "glvnd.out",
        attribute_path = "libglvnd.out",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "glvnd",
        attribute_path = "libglvnd.dev",
        build_file = "//third_party:glvnd.BUILD",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "wayland",
        attribute_path = "wayland",
        build_file = "//third_party:wayland.BUILD",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "lean4",
        build_file = "//third_party:lean4.BUILD",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "gmp",
        build_file = "//third_party:gmp.BUILD",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "libuv",
        build_file = "//third_party:libuv.BUILD",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "x11.out",
        attribute_path = "libx11.out",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "x11",
        attribute_path = "libx11.dev",
        build_file = "//third_party:x11.BUILD",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "xcb.out",
        attribute_path = "libxcb.out",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "xcb",
        attribute_path = "libxcb.dev",
        build_file = "//third_party:xcb.BUILD",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "xext.out",
        attribute_path = "libxext.out",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "xext",
        attribute_path = "libxext.dev",
        build_file = "//third_party:xext.BUILD",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "xxf86vm.out",
        attribute_path = "libxxf86vm.out",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "xxf86vm",
        attribute_path = "libxxf86vm.dev",
        build_file = "//third_party:xxf86vm.BUILD",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "xproto",
        attribute_path = "xorgproto",
        build_file = "//third_party:xproto.BUILD",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "xss",
        attribute_path = "libxscrnsaver",
        build_file = "//third_party:xss.BUILD",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "glib",
        build_file = "//third_party:glib.BUILD",
        nix_file_content = """
let pkgs = import <nixpkgs> {}; in
pkgs.buildEnv {
  name = "glib";
  paths = [ pkgs.glib.out pkgs.glib.dev ];
  pathsToLink = [ "/include" "/lib" ];
}
""",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "gstreamer",
        build_file = "//third_party:gstreamer.BUILD",
        nix_file_content = """
let pkgs = import <nixpkgs> {}; in
pkgs.buildEnv {
  name = "gstreamer";
  paths = [
    pkgs.gst_all_1.gstreamer.out
    pkgs.gst_all_1.gstreamer.dev
    pkgs.gst_all_1.gst-plugins-base.out
    pkgs.gst_all_1.gst-plugins-base.dev
    pkgs.gst_all_1.gst-plugins-good.out
  ];
  pathsToLink = [ "/include" "/lib" ];
}
""",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "farstream",
        build_file = "//third_party:farstream.BUILD",
        nix_file_content = """
let pkgs = import <nixpkgs> {}; in
pkgs.buildEnv {
  name = "farstream";
  paths = [ pkgs.farstream.out pkgs.farstream.dev ];
  pathsToLink = [ "/include" "/lib" ];
}
""",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "libpurple",
        build_file = "//third_party:libpurple.BUILD",
        nix_file_content = """
let pkgs = import <nixpkgs> {}; in
pkgs.stdenv.mkDerivation rec {
  pname = "libpurple";
  version = "2.14.14";
  src = pkgs.fetchurl {
    url = "mirror://sourceforge/pidgin/pidgin-${version}.tar.bz2";
    sha256 = "0ffc9994def10260f98a55cd132deefa8dc4a9835451cc0e982747bd458e2356";
  };
  # Fix two missing gst_object_unref calls after gst_bin_get_by_name in 2.14.14.
  postPatch = ''
    substituteInPlace libpurple/media/backend-fs2.c \\
      --replace-fail 'g_object_set(volume, "mute", active, NULL);' \\
                     'g_object_set(volume, "mute", active, NULL); gst_object_unref(volume);' \\
      --replace-fail 'g_object_set(volume, "volume", level/10.0, NULL);' \\
                     'g_object_set(volume, "volume", level/10.0, NULL); gst_object_unref(volume);'
  '';
  nativeBuildInputs = [ pkgs.pkg-config ];
  buildInputs = [
    pkgs.farstream
    pkgs.glib
    pkgs.gst_all_1.gst-plugins-base
    pkgs.gst_all_1.gstreamer
    pkgs.libxml2
  ];
  configureFlags = [
    "--disable-gtkui"
    "--disable-consoleui"
    "--disable-screensaver"
    "--disable-sm"
    "--disable-gtkspell"
    "--disable-gevolution"
    "--enable-gstreamer"
    "--with-gstreamer=1.0"
    "--enable-vv"
    "--disable-idn"
    "--disable-meanwhile"
    "--disable-avahi"
    "--disable-dbus"
    "--disable-perl"
    "--disable-tcl"
    "--disable-nss"
    "--disable-gnutls"
    "--disable-nls"
    "--disable-cyrus-sasl"
    "--disable-schemas-install"
    "--with-dynamic-prpls="
    "--with-static-prpls="
  ];
  env.NIX_CFLAGS_COMPILE = "-Wno-error=incompatible-pointer-types -Wno-error=int-conversion";
  enableParallelBuilding = true;
}
""",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "irssi",
        attribute_path = "irssi",
        build_file = "//third_party:irssi.BUILD",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "weechat",
        attribute_path = "weechat-unwrapped",
        build_file = "//third_party:weechat.BUILD",
        repository = "@nixpkgs",
    )

    # All of Qt in one prefix, laid out as the Qt installer lays it out.
    nixpkgs_package(
        name = "qt_nix",
        build_file = Label("@rules_qt//extension/qt:linux.BUILD"),
        nix_file_content = """
let pkgs = import <nixpkgs> {}; in
pkgs.buildEnv {
  name = "qt";
  paths = with pkgs.qt6; [ qtbase qtdeclarative qtmultimedia qtremoteobjects qtsvg qttools qtwayland ];
  pathsToLink = [ "/bin" "/include" "/lib" "/libexec" "/metatypes" "/modules" ];
  extraOutputsToInstall = [ "out" "dev" ];
  postBuild = ''
    ln -s lib/qt-6/plugins $out/plugins
    ln -s lib/qt-6/qml $out/qml
  '';
}
""",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "python3_config",
        attribute_path = "python3",
        build_file_content = "exports_files(['bin/python3-config'])",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "python3_kivy",
        build_file = "//third_party:python3_kivy.BUILD",
        nix_file = "//tools/workspace:python3_kivy.nix",
        repository = "@nixpkgs",
    )

    python_repository(
        name = "python3",
        python_config = "@python3_config//:bin/python3-config",
    )

    # Under --config=local on Linux, binaries are compiled with the host's
    # C/C++ toolchain, whose system glibc may be older than @nixpkgs's prebuilt
    # .so libraries (Qt6, X11, ALSA). Point PT_INTERP and DT_RUNPATH at Nix's
    # glibc + libstdc++ so local builds work across Ubuntu 22.04/24.04/26.04+.
    nixpkgs_package(
        name = "nix_glibc_rt",
        nix_file_content = """
let pkgs = import <nixpkgs> {}; in
pkgs.runCommand "nix-glibc-rt" {} ''
  mkdir -p $out
  cat > $out/BUILD.bazel <<EOF
load("@rules_cc//cc:defs.bzl", "cc_library")

cc_library(
    name = "nix_glibc_rt",
    linkopts = select({
        "@platforms//os:linux": [
            "-Wl,--dynamic-linker=${pkgs.glibc.out}/lib/ld-linux-x86-64.so.2",
            "-Wl,-rpath,${pkgs.glibc.out}/lib:${pkgs.stdenv.cc.cc.lib}/lib",
        ],
        "//conditions:default": [],
    }),
    visibility = ["//visibility:public"],
)
EOF
''
""",
        repository = "@nixpkgs",
    )

non_module_deps = module_extension(
    implementation = _non_module_deps_impl,
)
