"""Downloads Qt 6.12.1 prebuilt for win64_llvm_mingw (Clang + libc++ + MinGW-w64 UCRT).

Matches @zig_sdk//toolchain:windows_amd64's ABI (whereas rules_qt's built-in
Windows Qt uses MSVC) and reuses @rules_qt//extension/qt:windows.BUILD by
symlinking lib/Qt6*.lib -> lib/libQt6*.a.
"""

load(":qt_common.bzl", "QT_VERSION", "QT_VERSION_COMPACT", "extract_qt_archives")

_BASE_URL = "https://download.qt.io/online/qtsdkrepository/windows_x86/desktop/qt6_{v}/qt6_{v}_llvm_mingw/".format(v = QT_VERSION_COMPACT)

_WIN_BUILD = "{}-0-202611180427".format(QT_VERSION)

_ARCHIVES = {
    "qtbase": (
        "qt.qt6.{v}.win64_llvm_mingw/{b}qtbase-Windows-Windows_11_24H2-Clang-Windows-Windows_11_24H2-X86_64.7z".format(v = QT_VERSION_COMPACT, b = _WIN_BUILD),
        "8739227d324c4df3d8c3dcbe9c12fd22123ff16979e0e375050c7c2a4402482a",
    ),
    "qtdeclarative": (
        "qt.qt6.{v}.win64_llvm_mingw/{b}qtdeclarative-Windows-Windows_11_24H2-Clang-Windows-Windows_11_24H2-X86_64.7z".format(v = QT_VERSION_COMPACT, b = _WIN_BUILD),
        "6a735059bf418e9ec155037dae268fbb2d22a8716e2f17f85bdd367730c1f728",
    ),
    "qtimageformats": (
        "qt.qt6.{v}.addons.qtimageformats.win64_llvm_mingw/{b}qtimageformats-Windows-Windows_11_24H2-Clang-Windows-Windows_11_24H2-X86_64.7z".format(v = QT_VERSION_COMPACT, b = _WIN_BUILD),
        "1a8f204d4fed090b88eb15d9fcd4790f00f89097a58a763867d380d2bd8d8e2c",
    ),
    "qtremoteobjects": (
        "qt.qt6.{v}.addons.qtremoteobjects.win64_llvm_mingw/{b}qtremoteobjects-Windows-Windows_11_24H2-Clang-Windows-Windows_11_24H2-X86_64.7z".format(v = QT_VERSION_COMPACT, b = _WIN_BUILD),
        "12596025fa881d1e3aa36eb99a2c824df9f3048a59b415647423b1ca78dcb74b",
    ),
    "qtsvg": (
        "qt.qt6.{v}.win64_llvm_mingw/{b}qtsvg-Windows-Windows_11_24H2-Clang-Windows-Windows_11_24H2-X86_64.7z".format(v = QT_VERSION_COMPACT, b = _WIN_BUILD),
        "9b3981ef38956bdf462e6dd6e351315b9870f993dbb71aafbe97b355fedaf27c",
    ),
    "llvm_mingw_runtime": (
        "https://download.qt.io/online/qtsdkrepository/windows_x86/desktop/tools_llvm_mingw2217/qt.tools.win64_llvm_mingw2217/22.1.7-202608200704llvm_mingw2217.7z",
        "4a38f6ec4c491f6763bc058d41a0a72bcbb3c1f86c88d78e5a46b43f6fa880a0",
        ["bin/libc++.dll", "bin/libunwind.dll"],
    ),
}

def _qt_windows_mingw_impl(rctx):
    extract_qt_archives(rctx, _BASE_URL, _ARCHIVES)

    # Symlink lib/libQt6*.a -> lib/Qt6*.lib so @rules_qt//extension/qt:windows.BUILD
    # can expose them via cc_import(interface_library = "lib/Qt6*.lib").
    lib_dir = rctx.path("lib")
    bin_dir = rctx.path("bin")
    if lib_dir.exists and bin_dir.exists:
        for entry in lib_dir.readdir():
            name = entry.basename
            if name.startswith("libQt6") and name.endswith(".a"):
                stem = name[len("lib"):-len(".a")]
                if bin_dir.get_child(stem + ".dll").exists:
                    rctx.symlink(entry, "lib/" + stem + ".lib")

    rctx.file("REPO.bazel", "")
    rctx.file("qt_version.bzl", 'QT_VERSION = "{}"\n'.format(QT_VERSION))
    rctx.file(
        "BUILD.bazel",
        rctx.read(rctx.attr.build_file) + "\n" + rctx.read(rctx.attr.extra_build_file),
    )

    if hasattr(rctx, "repo_metadata"):
        return rctx.repo_metadata(reproducible = True)
    return None

_qt_windows_mingw = repository_rule(
    implementation = _qt_windows_mingw_impl,
    attrs = {
        "build_file": attr.label(
            default = Label("@rules_qt//extension/qt:windows.BUILD"),
        ),
        "extra_build_file": attr.label(
            default = Label("//third_party/qt:windows_extra.BUILD"),
        ),
    },
)

def _qt_windows_ext_impl(mctx):
    _qt_windows_mingw(name = "qt_windows_mingw")
    return mctx.extension_metadata(reproducible = True)

qt_windows = module_extension(
    implementation = _qt_windows_ext_impl,
)
