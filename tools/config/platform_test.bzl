"""Builds a test for another platform.

`bazel test` then covers that platform too, without `--platforms` on the
command line, which would rebuild everything else in a configuration of its own.
"""

def _platform_transition_impl(_settings, attr):
    return {"//command_line_option:platforms": str(attr.platform)}

# Builds for the platform in the rule's `platform` attribute.
platform_transition = transition(
    implementation = _platform_transition_impl,
    inputs = [],
    outputs = ["//command_line_option:platforms"],
)

def _platform_test_impl(ctx):
    test = ctx.attr.test[0][DefaultInfo]
    exe = ctx.actions.declare_file(ctx.label.name)
    ctx.actions.symlink(
        output = exe,
        target_file = test.files_to_run.executable,
        is_executable = True,
    )
    runfiles = ctx.runfiles(files = [exe]).merge(test.default_runfiles)
    return [DefaultInfo(executable = exe, runfiles = runfiles)]

platform_test = rule(
    implementation = _platform_test_impl,
    attrs = {
        "platform": attr.label(mandatory = True, doc = "The platform to build the test for."),
        "test": attr.label(
            mandatory = True,
            executable = True,
            cfg = platform_transition,
            doc = "The test to build for that platform.",
        ),
    },
    test = True,
    doc = "Runs `test` built for `platform`.",
)
