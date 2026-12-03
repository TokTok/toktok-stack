"""The wine prefix that each Windows test starts from."""

def _wine_prefix_impl(ctx):
    prefix = ctx.actions.declare_directory(ctx.label.name)
    ctx.actions.run_shell(
        outputs = [prefix],
        tools = [ctx.file.wine, ctx.file.wineserver],
        command = """
set -eu
export WINEPREFIX="$PWD/{prefix}"
export HOME="$(mktemp -d)"
export WINEDEBUG=-all
export WINEDLLOVERRIDES="mscoree,mshtml="
"{wine}" wineboot --init
"{wineserver}" --wait
# Wine makes it again, and its `z:` is a link to `/`.
rm -r "$WINEPREFIX/dosdevices"
""".format(
            prefix = prefix.path,
            wine = ctx.file.wine.path,
            wineserver = ctx.file.wineserver.path,
        ),
        mnemonic = "WinePrefix",
        progress_message = "Making the wine prefix %{label}",
    )
    return [DefaultInfo(files = depset([prefix]), runfiles = ctx.runfiles(files = [prefix]))]

wine_prefix = rule(
    implementation = _wine_prefix_impl,
    attrs = {
        "wine": attr.label(allow_single_file = True, mandatory = True),
        "wineserver": attr.label(allow_single_file = True, mandatory = True),
    },
    doc = "Makes a wine prefix, without its `dosdevices`.",
)
