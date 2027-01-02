"""Shared Qt 6 version pin and 7-Zip archive extraction helper for prebuilt Qt SDK repos."""

QT_VERSION = "6.12.1"
QT_VERSION_COMPACT = QT_VERSION.replace(".", "")

_7ZIP = {
    "linux_aarch64": (
        "https://github.com/ip7z/7zip/releases/download/26.06/7z2606-linux-arm64.tar.xz",
        "edcc408aacce77da5223728f2eceb5e9f6dc713b8a9df934ad21e2a7f7560627",
    ),
    "linux_x86_64": (
        "https://github.com/ip7z/7zip/releases/download/26.06/7z2606-linux-x64.tar.xz",
        "2b539cf067b2ad48e1baa5093dbaa8818b73542d1222a0ffde9dc5f2922ea62e",
    ),
    "macos": (
        "https://github.com/ip7z/7zip/releases/download/26.05/7z2605-mac.tar.xz",
        "12ef6830317743cfd3f0ab1724bde43fcc270d8b6d8564f8c12c2a2b7f993570",
    ),
    "windows": (
        "https://github.com/ip7z/7zip/releases/download/26.06/7zr.exe",
        "e80db2dad715a6c5adabe292d31ed54e11f4e9b99ca349827b50573b175891bc",
    ),
}

def _7zip(rctx):
    host = rctx.os.name.lower()
    if host.startswith("windows"):
        key = "windows"
    elif host.startswith("mac"):
        key = "macos"
    elif rctx.os.arch in ("aarch64", "arm64"):
        key = "linux_aarch64"
    else:
        key = "linux_x86_64"

    url, sha256 = _7ZIP[key]
    if url.endswith(".exe"):
        rctx.download(url = url, sha256 = sha256, output = "_7zip/7zr.exe", executable = True)
        return rctx.path("_7zip/7zr.exe")
    rctx.download_and_extract(url = url, sha256 = sha256, output = "_7zip")

    # Use the static binary on Linux because 7zz does not run on NixOS.
    return rctx.path("_7zip/7zz" if key == "macos" else "_7zip/7zzs")

def extract_qt_archives(rctx, base_url, archives):
    """Downloads and extracts Qt .7z archives in parallel using a hermetic 7-Zip binary.

    Args:
        rctx: Bazel repository_ctx.
        base_url: Base URL prepended to each relative archive path.
        archives: Dict mapping module name to (path, sha256) or (path, sha256, members).
            If path starts with "https://", it is used as-is; otherwise base_url is prepended.
            If members is provided, only those archive paths are extracted.
    """
    downloads = []
    for module, spec in sorted(archives.items()):
        path = spec[0]
        sha256 = spec[1]
        members = spec[2] if len(spec) > 2 else []
        url = path if path.startswith("https://") else base_url + path
        output = "_archives/{}.7z".format(module)
        downloads.append((output, members, rctx.download(
            url = url,
            sha256 = sha256,
            output = output,
            block = False,
        )))

    seven_zip = _7zip(rctx)
    for output, members, download in downloads:
        download.wait()
        result = rctx.execute([seven_zip, "x", "-y", "-bd", "-snld20", output] + list(members))
        if result.return_code != 0:
            fail("Failed to extract {}:\n{}\n{}".format(output, result.stdout, result.stderr))
        rctx.delete(output)
    rctx.delete("_archives")
    rctx.delete("_7zip")
