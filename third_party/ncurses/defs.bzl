"""Macro for compiling custom terminfo entries into an ncurses fallback library."""

load("@rules_cc//cc:defs.bzl", "cc_library")

def ncurses_fallback(name, terminfo, entries, target_compatible_with = None, visibility = None):
    """Build a cc_library providing ncurses with compiled-in terminfo fallbacks.

    Depend on this instead of @ncurses when the target system has no terminfo
    database (such as Android).

    Args:
        name: Target name for the cc_library.
        terminfo: Label of the terminfo source file.
        entries: List of terminal names defined in terminfo to embed.
        target_compatible_with: Optional platform compatibility constraints.
        visibility: Optional visibility list.
    """
    src_name = name + "_fallback_c"
    native.genrule(
        name = src_name,
        srcs = [terminfo],
        outs = [name + "_fallback.c"],
        cmd = "sh $(execpath @ncurses//:ncurses/tinfo/MKfallback.sh) /dev/null $< $(execpath @ncurses//:tic) $(execpath @ncurses//:infocmp) " +
              " ".join(entries) + " > $@",
        target_compatible_with = target_compatible_with,
        tools = [
            "@ncurses//:infocmp",
            "@ncurses//:ncurses/tinfo/MKfallback.sh",
            "@ncurses//:tic",
        ],
    )

    cc_library(
        name = name,
        srcs = [":" + src_name],
        copts = [
            "-D_XOPEN_SOURCE=600",
            "-DBUILDING_NCURSES",
            "-DNCURSES_STATIC",
            "-Wno-macro-redefined",
            "-Wno-unused",
        ],
        target_compatible_with = target_compatible_with,
        visibility = visibility,
        alwayslink = True,
        deps = [
            "@ncurses//:fallback_hdrs",
            "@ncurses//:ncurses_core",
        ],
    )
