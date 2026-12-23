"""Downloads Qt 6.12.1 prebuilt SDKs for Android (arm64-v8a and armeabi-v7a)."""

load(":qt_common.bzl", "QT_VERSION", "QT_VERSION_COMPACT", "extract_qt_archives")

_BASE_URL = "https://download.qt.io/online/qtsdkrepository/all_os/android/qt6_{}/".format(QT_VERSION_COMPACT)

_ANDROID_BUILD = "{}-0-202611180426".format(QT_VERSION)

_ARCHIVES = {
    "arm64_v8a": {
        "qtbase": (
            "qt6_{v}_arm64_v8a/qt.qt6.{v}.android_arm64_v8a/{b}qtbase-MacOS-MacOS_15-Clang-Android-Android_ANY-ARM64.7z".format(v = QT_VERSION_COMPACT, b = _ANDROID_BUILD),
            "143bc567c75539ac2e0bbe1030eb30ae124ee49ca5f4e61708d21f8fce47c0c6",
        ),
        "qtdeclarative": (
            "qt6_{v}_arm64_v8a/qt.qt6.{v}.android_arm64_v8a/{b}qtdeclarative-MacOS-MacOS_15-Clang-Android-Android_ANY-ARM64.7z".format(v = QT_VERSION_COMPACT, b = _ANDROID_BUILD),
            "eb02abcb7819a99c14eb2126b64a9ae13ecef8950dd43f659841f81cae41e94b",
        ),
        "qtimageformats": (
            "qt6_{v}_arm64_v8a/qt.qt6.{v}.addons.qtimageformats.android_arm64_v8a/{b}qtimageformats-MacOS-MacOS_15-Clang-Android-Android_ANY-ARM64.7z".format(v = QT_VERSION_COMPACT, b = _ANDROID_BUILD),
            "f165fc70e2027cc01a091640669b502c67f421a8bf6ba871765812bde487c804",
        ),
        "qtremoteobjects": (
            "qt6_{v}_arm64_v8a/qt.qt6.{v}.addons.qtremoteobjects.android_arm64_v8a/{b}qtremoteobjects-MacOS-MacOS_15-Clang-Android-Android_ANY-ARM64.7z".format(v = QT_VERSION_COMPACT, b = _ANDROID_BUILD),
            "fb4e1347fafe58581d524aeb56463366f621011f116126fa74e7a2209112e81c",
        ),
        "qtsvg": (
            "qt6_{v}_arm64_v8a/qt.qt6.{v}.android_arm64_v8a/{b}qtsvg-MacOS-MacOS_15-Clang-Android-Android_ANY-ARM64.7z".format(v = QT_VERSION_COMPACT, b = _ANDROID_BUILD),
            "a1848f2e4205a8edbf1d40622c8d207c647a335105d30ba176ec1e0c5f3eb203",
        ),
    },
    "armv7": {
        "qtbase": (
            "qt6_{v}_armv7/qt.qt6.{v}.android_armv7/{b}qtbase-Windows-Windows_11_24H2-Clang-Android-Android_ANY-ARMv7.7z".format(v = QT_VERSION_COMPACT, b = _ANDROID_BUILD),
            "526d746c63f15def8d691d6e508f2aff0a2f4bb727509ec3814041977c3cc2ff",
        ),
        "qtdeclarative": (
            "qt6_{v}_armv7/qt.qt6.{v}.android_armv7/{b}qtdeclarative-Windows-Windows_11_24H2-Clang-Android-Android_ANY-ARMv7.7z".format(v = QT_VERSION_COMPACT, b = _ANDROID_BUILD),
            "869ae387414092e5335c7ac5cba1144ee4b44f86e34ff6f63ee55f4bc6b67360",
        ),
        "qtimageformats": (
            "qt6_{v}_armv7/qt.qt6.{v}.addons.qtimageformats.android_armv7/{b}qtimageformats-Windows-Windows_11_24H2-Clang-Android-Android_ANY-ARMv7.7z".format(v = QT_VERSION_COMPACT, b = _ANDROID_BUILD),
            "3f05ba85dedca4657e85f4196e523336c5c351d524b442f651b3156e033d1643",
        ),
        "qtremoteobjects": (
            "qt6_{v}_armv7/qt.qt6.{v}.addons.qtremoteobjects.android_armv7/{b}qtremoteobjects-Windows-Windows_11_24H2-Clang-Android-Android_ANY-ARMv7.7z".format(v = QT_VERSION_COMPACT, b = _ANDROID_BUILD),
            "ada8b19d086afeee466410048d3165a7b10b77c8590085212c898b5291622082",
        ),
        "qtsvg": (
            "qt6_{v}_armv7/qt.qt6.{v}.android_armv7/{b}qtsvg-Windows-Windows_11_24H2-Clang-Android-Android_ANY-ARMv7.7z".format(v = QT_VERSION_COMPACT, b = _ANDROID_BUILD),
            "5b01c5e7e4612f1a4acdc8d8e84e3750ded3a7dd6705a984036ec0b039755479",
        ),
    },
}

def _qt_android_impl(rctx):
    extract_qt_archives(rctx, _BASE_URL, _ARCHIVES[rctx.attr.abi])

    # Official Qt Android 7z archives extract under 6.12.1/android_<abi>/.
    prefix = rctx.path("{}/android_{}".format(QT_VERSION, rctx.attr.abi))
    if prefix.exists:
        for entry in prefix.readdir():
            rctx.symlink(entry, entry.basename)

    rctx.file("REPO.bazel", "")
    rctx.file("qt_version.bzl", 'QT_VERSION = "{}"\n'.format(QT_VERSION))
    rctx.file("BUILD.bazel", rctx.read(rctx.attr.build_file))

    if hasattr(rctx, "repo_metadata"):
        return rctx.repo_metadata(reproducible = True)
    return None

_qt_android = repository_rule(
    implementation = _qt_android_impl,
    attrs = {
        "abi": attr.string(mandatory = True),
        "build_file": attr.label(
            default = Label("//third_party/qt:android.BUILD"),
        ),
    },
)

def _qt_android_ext_impl(mctx):
    _qt_android(name = "qt_android_arm64", abi = "arm64_v8a")
    _qt_android(name = "qt_android_armv7", abi = "armv7")
    return mctx.extension_metadata(reproducible = True)

qt_android = module_extension(
    implementation = _qt_android_ext_impl,
)
