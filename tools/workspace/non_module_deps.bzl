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
        nix_file_deps = ["//tools/workspace:haskell_overrides.nix"],
        register = False,
        repository = "@nixpkgs",
        version = "9.14.2",
    )

    nixpkgs_package(
        name = "bash",
        build_file = "//third_party:bash.BUILD",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "bun",
        attribute_path = "bun",
        build_file_content = """
package(default_visibility = ["//visibility:public"])
exports_files(["bin/bun"])
filegroup(name = "bun", srcs = ["bin/bun"])
""",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "ninja",
        attribute_path = "ninja",
        build_file_content = """
package(default_visibility = ["//visibility:public"])
exports_files(["bin/ninja"])
filegroup(name = "ninja", srcs = ["bin/ninja"])
""",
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
        attribute_path = "hspec-discover",
        build_file = "//third_party/haskell:hspec-discover.BUILD",
        nix_file = "//:ghc.nix",
        nix_file_deps = ["//tools/workspace:haskell_overrides.nix"],
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "haskellPackages.c2hs",
        attribute_path = "c2hs",
        build_file = "//third_party/haskell:c2hs.BUILD",
        nix_file = "//:ghc.nix",
        nix_file_deps = ["//tools/workspace:haskell_overrides.nix"],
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
        integrity = "sha256-2n2LNTReA251CgeiQqK1yYaL0THBIahyereTNQksjVk=",
        patch_args = ["-p1"],
        patches = ["//third_party/patches:libsodium_filc.patch"],
        repo = "jedisct1/libsodium",
        version = "b6616bbdbd47ab4f5051c9ce69bf1a731ea13512",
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
        urls = [
            "https://deb.debian.org/debian/pool/main/libe/libev/libev_4.33.orig.tar.gz",
            "http://dist.schmorp.de/libev/libev-4.33.tar.gz",
        ],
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
        patch_args = ["-p1"],
        patches = ["//third_party/patches:ffmpeg_filc.patch"],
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
        integrity = "sha256-fgwJ4A2XfxZi85edr8+Hi6k1T4fzzN8HkMNRM9A599E=",
        repo = "KDE/kimageformats",
        version = "v6.33.0",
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
        integrity = "sha256-aav5H/ks7rLba595y3uQCmf/jvDMxvIjwzwDcbCCP6k=",
        repo = "libexif/libexif",
        version = "a1d6b20005d3abc325982608d455141370a5db20",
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
        patch_args = ["-p1"],
        patches = ["//third_party/patches:libvpx_filc.patch"],
        repo = "webmproject/libvpx",
        sha256 = "7c23e98494b8896f128af9661c4c02ea9d4913ea6006898347030683d7686517",
        version = "v1.17.0",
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
        patch_args = ["-p1"],
        patches = ["//third_party/patches:openal_android.patch"],
        repo = "kcat/openal-soft",
        sha256 = "47e22c066dffa2f65a1747272978344db845dcef9c7ee118449ec560a44adc8f",
        version = "1.25.2",
    )

    # https://github.com/cisco/openh264
    new_github_archive(
        name = "openh264",
        repo = "cisco/openh264",
        sha256 = "fce7cfe9d453da015f1dcae8ab80de0b69ae7cdd1fdd48af3f02fedbaf02b574",
        version = "v2.7.0",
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
        sha256 = "7393bd41ebac79c9817547f27b599a55db5574978f5902453f5a9e6665fec789",
        strip_prefix = "xz-5.8.5",
        urls = ["https://github.com/tukaani-project/xz/releases/download/v5.8.5/xz-5.8.5.tar.gz"],
    )

    # https://github.com/mackron/miniaudio/releases
    http_archive(
        name = "miniaudio",
        build_file = "//third_party:all_files.BUILD",
        sha256 = "838ba55a21c9142adf7b76bdc4351e5cd8b7ae128f46b25ec25f94ae9969c600",
        strip_prefix = "miniaudio-0.11.26",
        urls = ["https://github.com/mackron/miniaudio/archive/refs/tags/0.11.26.tar.gz"],
    )

    # https://github.com/xiph/speexdsp/releases
    http_archive(
        name = "speexdsp",
        build_file = "//third_party:all_files.BUILD",
        sha256 = "d17ca363654556a4ff1d02cc13d9eb1fc5a8642c90b40bd54ce266c3807b91a7",
        strip_prefix = "speexdsp-SpeexDSP-1.2.1",
        urls = ["https://github.com/xiph/speexdsp/archive/refs/tags/SpeexDSP-1.2.1.tar.gz"],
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
        patch_args = ["-p1"],
        patches = ["//third_party/patches:sqlcipher_filc.patch"],
        repo = "sqlcipher/sqlcipher",
        sha256 = "bbeeb8559c25d143b135a0000244e0e70351c292c52ae5feb9a3bd41b25c19e0",
        version = "v4.22.0",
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
    nixpkgs_package(
        name = "mesa",
        build_file_content = """
package(default_visibility = ["//visibility:public"])
filegroup(name = "egl_vendor", srcs = ["share/glvnd/egl_vendor.d/50_mesa.json"])
""",
        nix_file = "//tools/workspace:mesa.nix",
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
        name = "lean4_runtime",
        build_file = "//third_party/lean:runtime.BUILD",
        nix_file = "//tools/workspace:lean4_runtime.nix",
        nix_file_deps = ["//third_party/patches:lean4_filc.patch"],
        repository = "@nixpkgs",
    )

    # https://github.com/libuv/libuv/releases
    http_archive(
        name = "libuv",
        build_file = "//third_party:libuv.BUILD",
        integrity = "sha256-J58/Z6JLuZIf6ZnKbNXjMvrejVFYc++boFS3DnCjHZ4=",
        patch_args = ["-p1"],
        patches = ["//third_party/patches:libuv_filc.patch"],
        strip_prefix = "libuv-1.53.0",
        urls = ["https://github.com/libuv/libuv/archive/refs/tags/v1.53.0.tar.gz"],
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
        name = "gio_linux",
        build_file = "//third_party/gio:linux.BUILD",
        nix_file_content = """
let pkgs = import <nixpkgs> {}; in
pkgs.buildEnv {
  name = "gio-linux";
  paths = with pkgs; [
    libglvnd.out
    libglvnd.dev
    libxkbcommon.out
    libxkbcommon.dev
    wayland.out
    wayland.dev
    vulkan-headers
    libx11.out
    libx11.dev
    libxcursor.out
    libxcursor.dev
    libxfixes.out
    libxfixes.dev
    libxcb.out
    libxcb.dev
  ];
  pathsToLink = [ "/include" "/lib" ];
}
""",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "libpulseaudio",
        build_file = "//third_party:libpulseaudio.BUILD",
        nix_file_content = """
let pkgs = import <nixpkgs> {}; in
pkgs.buildEnv {
  name = "libpulseaudio";
  paths = [ pkgs.libpulseaudio.out pkgs.libpulseaudio.dev ];
  pathsToLink = [ "/include" "/lib" ];
}
""",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "python3_fonttools",
        build_file_content = """
package(default_visibility = ["//visibility:public"])
exports_files(["bin/python3", "bin/pyftsubset"])
""",
        nix_file_content = """
let pkgs = import <nixpkgs> {}; in
pkgs.python3.withPackages (p: [ p.fonttools ])
""",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "noto_emoji_fonts",
        build_file_content = """
package(default_visibility = ["//visibility:public"])
exports_files([
    "LICENSE",
    "NotoColorEmoji.ttf",
    "NotoEmoji.ttf",
    "OFL.txt",
])
""",
        nix_file_content = """
let
  pkgs = import <nixpkgs> {};
  colorBase = "https://raw.githubusercontent.com/googlefonts/noto-emoji/v2.051/fonts/";
  monoBase = "https://github.com/google/fonts/raw/8b0a1d0f5983c89bc2b93f1b5fb55f9e252744b5/ofl/notoemoji/";
  colorTtf = pkgs.fetchurl {
    url = "${colorBase}NotoColorEmoji.ttf";
    sha256 = "72a635cb3d2f3524c51620cdde406b217204e8a6a06c6a096ff8ed4b5fd6e27b";
  };
  colorLicense = pkgs.fetchurl {
    url = "${colorBase}LICENSE";
    sha256 = "6a73f9541c2de74158c0e7cf6b0a58ef774f5a780bf191f2d7ec9cc53efe2bf2";
  };
  monoTtf = pkgs.fetchurl {
    url = "${monoBase}NotoEmoji%5Bwght%5D.ttf";
    sha256 = "de6c18832938afc99caf132b39d6a30a19bac7f2e812e28db2535b4608d27551";
  };
  monoOfl = pkgs.fetchurl {
    url = "${monoBase}OFL.txt";
    sha256 = "500bb1ccf43df7bbb522112f9133a52b16e1c35e809632f5d8609b179152de5b";
  };
in
pkgs.linkFarm "noto-emoji-fonts" {
  "NotoColorEmoji.ttf" = colorTtf;
  "LICENSE" = colorLicense;
  "NotoEmoji.ttf" = monoTtf;
  "OFL.txt" = monoOfl;
}
""",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "kivy_roboto_fonts",
        build_file_content = """
package(default_visibility = ["//visibility:public"])
exports_files([
    "Roboto-Bold.ttf",
    "Roboto-BoldItalic.ttf",
    "Roboto-Italic.ttf",
    "Roboto-Regular.ttf",
])
""",
        nix_file_content = """
let
  pkgs = import <nixpkgs> {};
  base = "https://raw.githubusercontent.com/kivy/kivy/2.3.1/kivy/data/fonts/";
  regular = pkgs.fetchurl {
    url = "${base}Roboto-Regular.ttf";
    sha256 = "f0e5a21bf5c95e4c1bce2be98a3656ebcc6d42a21f41c4e3ebf69dd815702e54";
  };
  italic = pkgs.fetchurl {
    url = "${base}Roboto-Italic.ttf";
    sha256 = "044d2e3e3a17da487da46fc38cbd0a729deb9af044e563f66f8cdbc57421277e";
  };
  bold = pkgs.fetchurl {
    url = "${base}Roboto-Bold.ttf";
    sha256 = "ef2ab0e402d5cb9de893e263a2c44e57f57fec3974b0d981bfe84dec3dae83a1";
  };
  boldItalic = pkgs.fetchurl {
    url = "${base}Roboto-BoldItalic.ttf";
    sha256 = "3157773ff81c4eb0883936e27054c05ed342beeef83a430a1d998213822d3da1";
  };
in
pkgs.linkFarm "kivy-roboto-fonts" {
  "Roboto-Regular.ttf" = regular;
  "Roboto-Italic.ttf" = italic;
  "Roboto-Bold.ttf" = bold;
  "Roboto-BoldItalic.ttf" = boldItalic;
}
""",
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "test_fonts",
        build_file_content = """
package(default_visibility = ["//visibility:public"])
filegroup(
    name = "fontconfig",
    srcs = ["etc"],
)
""",
        nix_file = "//tools/workspace:test_fonts.nix",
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
        nix_file = "//tools/workspace:libpurple.nix",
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
  paths = (with pkgs.qt6; [ qtbase qtdeclarative qtmultimedia qtremoteobjects qtsvg qttools qtwayland ]) ++ [ pkgs.libGL.dev ];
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
        name = "qt_filc_arm64",
        build_file = "//third_party/qt:filc_arm64.BUILD",
        nix_file = "//tools/workspace:filc_qt.nix",
        nix_file_deps = [
            "//third_party/patches:qtbase_filc.patch",
            "//tools/workspace:filc.nix",
            "//tools/workspace:filc_cc_wrapper.py",
            "//tools/workspace:filc_sarcasm.luau",
        ],
        repository = "@nixpkgs",
    )

    nixpkgs_package(
        name = "qt_filc_x86_64",
        build_file = "//third_party/qt:filc_x86_64.BUILD",
        nix_file = "//tools/workspace:filc_qt_x86_64.nix",
        nix_file_deps = [
            "//third_party/patches:alsa_filc.patch",
            "//third_party/patches:qtbase_filc.patch",
            "//third_party/patches:qtimageformats_filc.patch",
            "//tools/workspace:filc.nix",
            "//tools/workspace:filc_cc_wrapper.py",
            "//tools/workspace:filc_sarcasm.luau",
        ],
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

non_module_deps = module_extension(
    implementation = _non_module_deps_impl,
)
