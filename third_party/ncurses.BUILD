load("@bazel_skylib//rules:write_file.bzl", "write_file")
load("@rules_cc//cc:defs.bzl", "cc_binary", "cc_library")
load("@toktok//tools/configure:defs.bzl", "autotools_host_args", "configure_headers")

exports_files(["ncurses/tinfo/MKfallback.sh"])

REPO_ROOT = package_relative_label(":BUILD.bazel").workspace_root

GENFILES = [
    "include/MKterm.h.awk",
    "include/curses.h",
    "include/ncurses_cfg.h",
    "include/ncurses_dll.h",
    "include/termcap.h",
    "include/unctrl.h",
    "ncurses/Makefile",
    "ncurses/expanded.c",
    "ncurses/fallback.c",
    "ncurses/init_keytry.h",
    "ncurses/lib_gen.c",
    "ncurses/lib_keyname.c",
]

configure_headers(
    name = "genfiles",
    srcs = glob([
        "*.awk",
        "c++/**/*",
        "include/**/*",
        "man/**/*",
        "misc/**/*",
        "ncurses/**/*",
        "progs/**/*",
        "test/**/*",
    ]) + [
        "Makefile.in",
        "VERSION",
        "config.guess",
        "config.sub",
        "dist.mk",
        "install-sh",
    ],
    outs = {f: f for f in GENFILES},
    args = [
        "--datadir=/lib",
        "--enable-widec",
        "--with-build-cc=build-cc",
        "--without-ada",
        "--without-cxx-binding",
        "--without-manpages",
        "--without-progs",
        "--without-tack",
        "--without-tests",
    ] + autotools_host_args(),
    configure = "configure",
    export_outs = GENFILES,
    make_targets = [
        "-C include sources",
        "-C ncurses sources",
    ],
    tool_names = {
        "cmp": "@diffutils//:cmp",
    },
)

filegroup(
    name = "caplist",
    srcs = [
        "include/Caps",
        "include/Caps-ncurses",
    ],
)

genrule(
    name = "term_h",
    srcs = [
        ":caplist",
        "include/MKterm.h.awk",
        "include/edit_cfg.sh",
        "include/ncurses_cfg.h",
    ],
    outs = ["include/term.h"],
    cmd = """
        PATH=$$PATH:`pwd`/`dirname $(execpath @diffutils//:cmp)`
        awk -f $(execpath include/MKterm.h.awk) $(execpaths :caplist) > $@
        $(execpath include/edit_cfg.sh) $(execpath include/ncurses_cfg.h) $@
    """,
    tools = ["@diffutils//:cmp"],
)

genrule(
    name = "hashsize_h",
    srcs = [
        ":caplist",
        "include/MKhashsize.sh",
    ],
    outs = ["include/hashsize.h"],
    cmd = """
        $(execpath include/MKhashsize.sh) $(execpaths :caplist) > $@
    """,
)

genrule(
    name = "ncurses_def_h",
    srcs = [
        "include/MKncurses_def.sh",
        "include/ncurses_defs",
    ],
    outs = ["include/ncurses_def.h"],
    cmd = """
        $(execpath include/MKncurses_def.sh) $(execpaths include/ncurses_defs) > $@
    """,
)

genrule(
    name = "parametrized_h",
    srcs = [
        ":caplist",
        "include/MKparametrized.sh",
    ],
    outs = ["include/parametrized.h"],
    cmd = """
        $(execpath include/MKparametrized.sh) $(execpaths :caplist) > $@
    """,
)

write_file(
    name = "ncurses_h",
    out = "include/ncurses.h",
    content = ["#include <curses.h>"],
)

genrule(
    name = "codes_c",
    srcs = [
        ":caplist",
        "ncurses/tinfo/MKcodes.awk",
    ],
    outs = ["ncurses/codes.c"],
    cmd = "awk -f $(execpath ncurses/tinfo/MKcodes.awk) $(execpaths :caplist) > $@",
)

genrule(
    name = "names_c",
    srcs = [
        ":caplist",
        "ncurses/tinfo/MKnames.awk",
    ],
    outs = ["ncurses/names.c"],
    cmd = "awk -f $(execpath ncurses/tinfo/MKnames.awk) $(execpaths :caplist) > $@",
)

genrule(
    name = "unctrl_c",
    srcs = ["ncurses/base/MKunctrl.awk"],
    outs = ["ncurses/unctrl.c"],
    cmd = "awk -f $< > $@",
)

cc_library(
    name = "ncurses_internal",
    hdrs = [
        "include/capdefaults.c",
        "ncurses/tinfo/doalloc.c",
    ],
)

cc_binary(
    name = "make_hash",
    srcs = [
        "include/curses.h",
        "include/hashsize.h",
        "include/nc_alloc.h",
        "include/nc_string.h",
        "include/ncurses_cfg.h",
        "include/ncurses_def.h",
        "include/ncurses_dll.h",
        "include/tic.h",
        "include/unctrl.h",
        "ncurses/build.priv.h",
        "ncurses/curses.priv.h",
        "ncurses/tinfo/make_hash.c",
    ],
    copts = [
        "-I" + REPO_ROOT + "/include",
        "-I$(GENDIR)/" + REPO_ROOT + "/include",
        "-I" + REPO_ROOT + "/ncurses",
        "-D_XOPEN_SOURCE=600",
        "-Wno-macro-redefined",
    ],
    deps = [":ncurses_internal"],
)

genrule(
    name = "comp_captab_c",
    srcs = [
        ":caplist",
        "include/hashsize.h",
        "ncurses/tinfo/MKcaptab.awk",
        "ncurses/tinfo/MKcaptab.sh",
    ],
    outs = ["ncurses/comp_captab.c"],
    cmd = """
        cp $(execpath :make_hash) .
        $$BASH $(execpath ncurses/tinfo/MKcaptab.sh) awk 1 $(execpath ncurses/tinfo/MKcaptab.awk) $(execpaths :caplist) > $@
    """,
    tools = [":make_hash"],
)

genrule(
    name = "comp_userdefs_c",
    srcs = [
        ":caplist",
        "include/hashsize.h",
        "ncurses/tinfo/MKuserdefs.sh",
    ],
    outs = ["ncurses/comp_userdefs.c"],
    cmd = """
        cp $(execpath :make_hash) .
        $$BASH $(execpath ncurses/tinfo/MKuserdefs.sh) awk 1 $(execpaths :caplist) > $@
    """,
    tools = [":make_hash"],
)

NCURSES_PUBLIC_HDRS = [
    "include/curses.h",
    "include/ncurses.h",
    "include/ncurses_dll.h",
    "include/termcap.h",
    "include/unctrl.h",
]

NCURSES_INTERNAL_HDRS = [
    "include/hashed_db.h",
    "include/hashsize.h",
    "include/nc_access.h",
    "include/nc_alloc.h",
    "include/nc_panel.h",
    "include/nc_string.h",
    "include/nc_termios.h",
    "include/nc_tparm.h",
    "include/ncurses_cfg.h",
    "include/ncurses_def.h",
    "include/parametrized.h",
    "include/term.h",
    "include/term_entry.h",
    "include/tic.h",
    "ncurses/SigAction.h",
    "ncurses/build.priv.h",
    "ncurses/curses.priv.h",
    "ncurses/fifo_defs.h",
    "ncurses/init_keytry.h",
    "ncurses/new_pair.h",
    "ncurses/term.priv.h",
]

NCURSES_COPTS = [
    "-I" + REPO_ROOT + "/include",
    "-I$(GENDIR)/" + REPO_ROOT + "/include",
    "-I" + REPO_ROOT + "/ncurses",
    "-I$(GENDIR)/" + REPO_ROOT + "/ncurses",
    "-D_XOPEN_SOURCE=600",
    "-DBUILDING_NCURSES",
    "-DNCURSES_STATIC",
    "-Wno-deprecated-declarations",
    "-Wno-macro-redefined",
    "-Wno-unused",
]

cc_library(
    name = "fallback_hdrs",
    hdrs = NCURSES_PUBLIC_HDRS + NCURSES_INTERNAL_HDRS,
    includes = [
        "include",
        "ncurses",
    ],
    visibility = ["//visibility:public"],
)

cc_library(
    name = "ncurses_core",
    srcs = NCURSES_INTERNAL_HDRS + [
        "ncurses/base/define_key.c",
        "ncurses/base/key_defined.c",
        "ncurses/base/keybound.c",
        "ncurses/base/keyok.c",
        "ncurses/base/legacy_coding.c",
        "ncurses/base/lib_addch.c",
        "ncurses/base/lib_addstr.c",
        "ncurses/base/lib_beep.c",
        "ncurses/base/lib_bkgd.c",
        "ncurses/base/lib_box.c",
        "ncurses/base/lib_chgat.c",
        "ncurses/base/lib_clear.c",
        "ncurses/base/lib_clearok.c",
        "ncurses/base/lib_clrbot.c",
        "ncurses/base/lib_clreol.c",
        "ncurses/base/lib_color.c",
        "ncurses/base/lib_colorset.c",
        "ncurses/base/lib_delch.c",
        "ncurses/base/lib_delwin.c",
        "ncurses/base/lib_dft_fgbg.c",
        "ncurses/base/lib_echo.c",
        "ncurses/base/lib_endwin.c",
        "ncurses/base/lib_erase.c",
        "ncurses/base/lib_flash.c",
        "ncurses/base/lib_freeall.c",
        "ncurses/base/lib_getch.c",
        "ncurses/base/lib_getstr.c",
        "ncurses/base/lib_hline.c",
        "ncurses/base/lib_immedok.c",
        "ncurses/base/lib_inchstr.c",
        "ncurses/base/lib_initscr.c",
        "ncurses/base/lib_insch.c",
        "ncurses/base/lib_insdel.c",
        "ncurses/base/lib_insnstr.c",
        "ncurses/base/lib_instr.c",
        "ncurses/base/lib_isendwin.c",
        "ncurses/base/lib_leaveok.c",
        "ncurses/base/lib_mouse.c",
        "ncurses/base/lib_move.c",
        "ncurses/base/lib_mvwin.c",
        "ncurses/base/lib_newterm.c",
        "ncurses/base/lib_newwin.c",
        "ncurses/base/lib_nl.c",
        "ncurses/base/lib_overlay.c",
        "ncurses/base/lib_pad.c",
        "ncurses/base/lib_printw.c",
        "ncurses/base/lib_redrawln.c",
        "ncurses/base/lib_refresh.c",
        "ncurses/base/lib_restart.c",
        "ncurses/base/lib_scanw.c",
        "ncurses/base/lib_screen.c",
        "ncurses/base/lib_scroll.c",
        "ncurses/base/lib_scrollok.c",
        "ncurses/base/lib_scrreg.c",
        "ncurses/base/lib_set_term.c",
        "ncurses/base/lib_slk.c",
        "ncurses/base/lib_slkatr_set.c",
        "ncurses/base/lib_slkatrof.c",
        "ncurses/base/lib_slkatron.c",
        "ncurses/base/lib_slkatrset.c",
        "ncurses/base/lib_slkattr.c",
        "ncurses/base/lib_slkclear.c",
        "ncurses/base/lib_slkcolor.c",
        "ncurses/base/lib_slkinit.c",
        "ncurses/base/lib_slklab.c",
        "ncurses/base/lib_slkrefr.c",
        "ncurses/base/lib_slkset.c",
        "ncurses/base/lib_slktouch.c",
        "ncurses/base/lib_touch.c",
        "ncurses/base/lib_ungetch.c",
        "ncurses/base/lib_vline.c",
        "ncurses/base/lib_wattroff.c",
        "ncurses/base/lib_wattron.c",
        "ncurses/base/lib_winch.c",
        "ncurses/base/lib_window.c",
        "ncurses/base/nc_panel.c",
        "ncurses/base/new_pair.c",
        "ncurses/base/resizeterm.c",
        "ncurses/base/safe_sprintf.c",
        "ncurses/base/tries.c",
        "ncurses/base/use_window.c",
        "ncurses/base/version.c",
        "ncurses/base/vsscanf.c",
        "ncurses/base/wresize.c",
        "ncurses/codes.c",
        "ncurses/comp_captab.c",
        "ncurses/comp_userdefs.c",
        "ncurses/expanded.c",
        "ncurses/lib_gen.c",
        "ncurses/lib_keyname.c",
        "ncurses/names.c",
        "ncurses/tinfo/access.c",
        "ncurses/tinfo/add_tries.c",
        "ncurses/tinfo/alloc_ttype.c",
        "ncurses/tinfo/comp_error.c",
        "ncurses/tinfo/comp_hash.c",
        "ncurses/tinfo/db_iterator.c",
        "ncurses/tinfo/doalloc.c",
        "ncurses/tinfo/entries.c",
        "ncurses/tinfo/free_ttype.c",
        "ncurses/tinfo/getenv_num.c",
        "ncurses/tinfo/hashed_db.c",
        "ncurses/tinfo/home_terminfo.c",
        "ncurses/tinfo/init_keytry.c",
        "ncurses/tinfo/lib_acs.c",
        "ncurses/tinfo/lib_baudrate.c",
        "ncurses/tinfo/lib_cur_term.c",
        "ncurses/tinfo/lib_data.c",
        "ncurses/tinfo/lib_has_cap.c",
        "ncurses/tinfo/lib_kernel.c",
        "ncurses/tinfo/lib_longname.c",
        "ncurses/tinfo/lib_napms.c",
        "ncurses/tinfo/lib_options.c",
        "ncurses/tinfo/lib_print.c",
        "ncurses/tinfo/lib_raw.c",
        "ncurses/tinfo/lib_setup.c",
        "ncurses/tinfo/lib_termcap.c",
        "ncurses/tinfo/lib_termname.c",
        "ncurses/tinfo/lib_tgoto.c",
        "ncurses/tinfo/lib_ti.c",
        "ncurses/tinfo/lib_tparm.c",
        "ncurses/tinfo/lib_tputs.c",
        "ncurses/tinfo/lib_ttyflags.c",
        "ncurses/tinfo/name_match.c",
        "ncurses/tinfo/obsolete.c",
        "ncurses/tinfo/read_entry.c",
        "ncurses/tinfo/read_termcap.c",
        "ncurses/tinfo/strings.c",
        "ncurses/tinfo/trim_sgr0.c",
        "ncurses/tinfo/use_screen.c",
        "ncurses/trace/lib_trace.c",
        "ncurses/trace/varargs.c",
        "ncurses/trace/visbuf.c",
        "ncurses/tty/hardscroll.c",
        "ncurses/tty/hashmap.c",
        "ncurses/tty/lib_mvcur.c",
        "ncurses/tty/lib_tstp.c",
        "ncurses/tty/lib_twait.c",
        "ncurses/tty/lib_vidattr.c",
        "ncurses/tty/tty_update.c",
        "ncurses/unctrl.c",
        "ncurses/widechar/charable.c",
        "ncurses/widechar/lib_add_wch.c",
        "ncurses/widechar/lib_box_set.c",
        "ncurses/widechar/lib_cchar.c",
        "ncurses/widechar/lib_erasewchar.c",
        "ncurses/widechar/lib_get_wch.c",
        "ncurses/widechar/lib_get_wstr.c",
        "ncurses/widechar/lib_hline_set.c",
        "ncurses/widechar/lib_in_wch.c",
        "ncurses/widechar/lib_in_wchnstr.c",
        "ncurses/widechar/lib_ins_wch.c",
        "ncurses/widechar/lib_inwstr.c",
        "ncurses/widechar/lib_key_name.c",
        "ncurses/widechar/lib_pecho_wchar.c",
        "ncurses/widechar/lib_slk_wset.c",
        "ncurses/widechar/lib_unget_wch.c",
        "ncurses/widechar/lib_vid_attr.c",
        "ncurses/widechar/lib_vline_set.c",
        "ncurses/widechar/lib_wacs.c",
        "ncurses/widechar/lib_wunctrl.c",
    ],
    hdrs = NCURSES_PUBLIC_HDRS,
    copts = NCURSES_COPTS,
    strip_include_prefix = "include",
    visibility = ["//visibility:public"],
    deps = [":ncurses_internal"],
)

cc_library(
    name = "fallback_empty",
    srcs = NCURSES_INTERNAL_HDRS + ["ncurses/fallback.c"],
    copts = NCURSES_COPTS,
    deps = [":ncurses_core"],
    alwayslink = True,
)

cc_library(
    name = "ncurses",
    hdrs = NCURSES_PUBLIC_HDRS,
    strip_include_prefix = "include",
    visibility = ["//visibility:public"],
    deps = [
        ":fallback_empty",
        ":ncurses_core",
    ],
)

genrule(
    name = "termsort_h",
    srcs = [
        "include/Caps",
        "progs/MKtermsort.sh",
    ],
    outs = ["progs/termsort.h"],
    cmd = "$$BASH $(execpath progs/MKtermsort.sh) awk $(execpath include/Caps) > $@",
)

write_file(
    name = "transform_h",
    out = "progs/transform.h",
    content = [
        "#ifndef __TRANSFORM_H",
        "#define __TRANSFORM_H 1",
        "#include <progs.priv.h>",
        "extern bool same_program(const char *, const char *);",
        '#define PROG_CAPTOINFO "captoinfo"',
        '#define PROG_INFOTOCAP "infotocap"',
        '#define PROG_CLEAR     "clear"',
        '#define PROG_RESET     "reset"',
        '#define PROG_INIT      "init"',
        "#endif /* __TRANSFORM_H */",
    ],
)

PROGS_COPTS = NCURSES_COPTS + [
    "-I" + REPO_ROOT + "/progs",
    "-I$(GENDIR)/" + REPO_ROOT + "/progs",
]

cc_library(
    name = "ticlib",
    srcs = NCURSES_INTERNAL_HDRS + [
        "ncurses/tinfo/alloc_entry.c",
        "ncurses/tinfo/captoinfo.c",
        "ncurses/tinfo/comp_expand.c",
        "ncurses/tinfo/comp_parse.c",
        "ncurses/tinfo/comp_scan.c",
        "ncurses/tinfo/parse_entry.c",
        "ncurses/tinfo/write_entry.c",
    ],
    copts = NCURSES_COPTS,
    deps = [
        ":ncurses",
        ":ncurses_internal",
    ],
)

cc_library(
    name = "dump_entry",
    srcs = NCURSES_INTERNAL_HDRS + [
        "progs/dump_entry.c",
        "progs/dump_entry.h",
        "progs/progs.priv.h",
        "progs/termsort.h",
    ],
    hdrs = [
        "progs/dump_entry.h",
        "progs/progs.priv.h",
    ],
    copts = PROGS_COPTS,
    deps = [
        ":ncurses",
        ":ncurses_internal",
        ":ticlib",
    ],
)

cc_binary(
    name = "tic",
    srcs = NCURSES_INTERNAL_HDRS + [
        "progs/tic.c",
        "progs/tparm_type.c",
        "progs/tparm_type.h",
        "progs/transform.c",
        "progs/transform.h",
    ],
    copts = PROGS_COPTS,
    visibility = ["//visibility:public"],
    deps = [
        ":dump_entry",
        ":ncurses",
        ":ticlib",
    ],
)

cc_binary(
    name = "infocmp",
    srcs = NCURSES_INTERNAL_HDRS + ["progs/infocmp.c"],
    copts = PROGS_COPTS,
    visibility = ["//visibility:public"],
    deps = [
        ":dump_entry",
        ":ncurses",
        ":ticlib",
    ],
)
