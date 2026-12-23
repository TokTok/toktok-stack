"""Single-file executable wrapper for Qt's rcc with --no-zstd."""

def _rcc_no_zstd_impl(ctx):
    out = ctx.actions.declare_file(ctx.label.name + ".sh")
    ctx.actions.expand_template(
        template = ctx.file._tpl,
        output = out,
        substitutions = {"%{rcc}": ctx.file.rcc.path},
        is_executable = True,
    )
    return [DefaultInfo(
        executable = out,
        files = depset([out]),
        runfiles = ctx.runfiles(files = [ctx.file.rcc]),
    )]

rcc_no_zstd = rule(
    implementation = _rcc_no_zstd_impl,
    executable = True,
    attrs = {
        "rcc": attr.label(allow_single_file = True, mandatory = True),
        "_tpl": attr.label(default = "//third_party/qt:rcc_no_zstd.sh.tpl", allow_single_file = True),
    },
)
