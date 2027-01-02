"""Generic Bazel rules for generating C/C++ config headers via upstream ./configure or CMake."""

load(
    "@rules_cc//cc:action_names.bzl",
    "CPP_COMPILE_ACTION_NAME",
    "CPP_LINK_EXECUTABLE_ACTION_NAME",
    "CPP_LINK_STATIC_LIBRARY_ACTION_NAME",
    "C_COMPILE_ACTION_NAME",
)
load("@rules_cc//cc:defs.bzl", "CcInfo", "cc_common", "cc_library")
load("@rules_cc//cc:toolchain_utils.bzl", "find_cpp_toolchain")

_ExecCcInfo = provider(
    doc = "Host/exec C compiler metadata for cross-compilation BUILD_CC helpers.",
    fields = ["all_files", "c_flags", "cc", "cc_env", "link_flags"],
)

def _extract_cc_toolchain(ctx):
    cc_toolchain = find_cpp_toolchain(ctx)
    fc = cc_common.configure_features(
        ctx = ctx,
        cc_toolchain = cc_toolchain,
        requested_features = ctx.features,
        unsupported_features = ctx.disabled_features + ["layering_check"],
    )
    c_vars = cc_common.create_compile_variables(
        feature_configuration = fc,
        cc_toolchain = cc_toolchain,
    )
    cxx_vars = cc_common.create_compile_variables(
        feature_configuration = fc,
        cc_toolchain = cc_toolchain,
        add_legacy_cxx_options = True,
    )
    link_vars = cc_common.create_link_variables(
        feature_configuration = fc,
        cc_toolchain = cc_toolchain,
        is_using_linker = True,
        user_link_flags = ctx.fragments.cpp.linkopts,
    )
    return struct(
        all_files = cc_toolchain.all_files,
        ar = cc_common.get_tool_for_action(
            feature_configuration = fc,
            action_name = CPP_LINK_STATIC_LIBRARY_ACTION_NAME,
        ),
        c_flags = cc_common.get_memory_inefficient_command_line(
            feature_configuration = fc,
            action_name = C_COMPILE_ACTION_NAME,
            variables = c_vars,
        ),
        cc = cc_common.get_tool_for_action(
            feature_configuration = fc,
            action_name = C_COMPILE_ACTION_NAME,
        ),
        cc_env = cc_common.get_environment_variables(
            feature_configuration = fc,
            action_name = C_COMPILE_ACTION_NAME,
            variables = c_vars,
        ),
        cxx = cc_common.get_tool_for_action(
            feature_configuration = fc,
            action_name = CPP_COMPILE_ACTION_NAME,
        ),
        cxx_flags = cc_common.get_memory_inefficient_command_line(
            feature_configuration = fc,
            action_name = CPP_COMPILE_ACTION_NAME,
            variables = cxx_vars,
        ),
        link_flags = cc_common.get_memory_inefficient_command_line(
            feature_configuration = fc,
            action_name = CPP_LINK_EXECUTABLE_ACTION_NAME,
            variables = link_vars,
        ),
        nm = cc_toolchain.nm_executable or "",
        strip = cc_toolchain.strip_executable or "",
    )

def _exec_cc_toolchain_impl(ctx):
    tc = _extract_cc_toolchain(ctx)
    return [_ExecCcInfo(
        all_files = tc.all_files,
        c_flags = tc.c_flags,
        cc = tc.cc,
        cc_env = tc.cc_env,
        link_flags = tc.link_flags,
    )]

exec_cc_toolchain = rule(
    implementation = _exec_cc_toolchain_impl,
    doc = "Exposes the exec platform's C compiler for configure rules needing BUILD_CC.",
    attrs = {
        "_cc_toolchain": attr.label(default = Label("@rules_cc//cc:current_cc_toolchain")),
    },
    fragments = ["cpp"],
    toolchains = ["@rules_cc//cc:toolchain_type"],
)

def _collect_pkg_spec(target, extra_inputs):
    """Extract include paths, defines, and libraries from a CcInfo dependency."""
    cc_info = target[CcInfo]
    comp = cc_info.compilation_context
    link = cc_info.linking_context

    extra_inputs.append(comp.headers)

    libs = []
    link_flags = []
    seen_libs = {}
    for linker_input in link.linker_inputs.to_list():
        for flag in linker_input.user_link_flags:
            if flag not in link_flags:
                link_flags.append(flag)
        for lib in linker_input.libraries:
            f = (
                lib.pic_static_library or
                lib.static_library or
                lib.interface_library or
                lib.dynamic_library
            )
            if f and f.path not in seen_libs:
                seen_libs[f.path] = True
                libs.append(f.path)
                extra_inputs.append(depset([f]))

    return {
        "defines": comp.defines.to_list(),
        "includes": comp.includes.to_list(),
        "libs": libs,
        "link_flags": link_flags,
        "quote_includes": comp.quote_includes.to_list(),
        "system_includes": comp.system_includes.to_list(),
    }

def _configure_headers_impl(ctx):
    tc = _extract_cc_toolchain(ctx)
    exec_cc = ctx.attr._exec_cc[_ExecCcInfo]

    prefix = ctx.attr.output_prefix.strip("/")
    prefix_slash = prefix + "/" if prefix else ""

    declared_by_key = {}
    outs_map = {}
    optional_outs_map = {}
    all_outputs = []
    for out_rel, build_rel in sorted(ctx.attr.outs.items()):
        f = ctx.actions.declare_file(prefix_slash + out_rel)
        declared_by_key[out_rel] = f
        outs_map[build_rel] = f.path
        all_outputs.append(f)

    for out_rel, build_rel in sorted(ctx.attr.optional_outs.items()):
        f = ctx.actions.declare_file(prefix_slash + out_rel)
        declared_by_key[out_rel] = f
        optional_outs_map[build_rel] = f.path
        all_outputs.append(f)

    if not all_outputs:
        fail("configure_headers requires at least one entry in outs or optional_outs")

    transitive_inputs = [tc.all_files, exec_cc.all_files]
    pkg_specs = {}
    for pkg_name, target in sorted(ctx.attr.pkg_deps.items()):
        pkg_specs[pkg_name] = _collect_pkg_spec(target, transitive_inputs)

    tool_bins = {}
    tool_files = []
    for f in ctx.files.tools:
        tool_bins[f.basename] = f.path
        tool_files.append(f)
    for bin_name, target in sorted(ctx.attr.tool_names.items()):
        fs = target.files.to_list()
        if len(fs) != 1:
            fail("tool_names[%r] must resolve to a single file, got %s" % (bin_name, fs))
        tool_bins[bin_name] = fs[0].path
        tool_files.append(fs[0])

    aclocal_dirs = []
    for f in ctx.files.aclocal_m4:
        tool_files.append(f)
        if f.dirname not in aclocal_dirs:
            aclocal_dirs.append(f.dirname)

    spec_file = ctx.actions.declare_file(ctx.label.name + ".configure_spec.json")
    spec = {
        "aclocal_dirs": aclocal_dirs,
        "ar": tc.ar,
        "args": ctx.attr.args,
        "autoreconf": ctx.attr.autoreconf,
        "build_c_flags": exec_cc.c_flags,
        "build_cc": exec_cc.cc,
        "build_cc_env": exec_cc.cc_env,
        "build_link_flags": exec_cc.link_flags,
        "c_flags": tc.c_flags,
        "cc": tc.cc,
        "cc_env": tc.cc_env,
        "cmake_system_name": ctx.attr.cmake_system_name,
        "cmake_system_processor": ctx.attr.cmake_system_processor,
        "configure": ctx.file.configure.path,
        "cxx": tc.cxx,
        "cxx_flags": tc.cxx_flags,
        "env": ctx.attr.env,
        "extra_cflags": ctx.attr.extra_cflags,
        "extra_ldflags": ctx.attr.extra_ldflags,
        "in_source": ctx.attr.in_source,
        "link_flags": tc.link_flags,
        "make_targets": ctx.attr.make_targets,
        "mode": ctx.attr.mode,
        "nm": tc.nm,
        "optional_outs": optional_outs_map,
        "outs": outs_map,
        "pkg_deps": pkg_specs,
        "strip": tc.strip,
        "tool_bins": tool_bins,
    }
    ctx.actions.write(output = spec_file, content = json.encode_indent(spec))

    args = ctx.actions.args()
    args.add("--spec", spec_file)
    ctx.actions.run(
        executable = ctx.executable._runner,
        arguments = [args],
        inputs = depset(
            direct = [spec_file, ctx.file.configure] + ctx.files.srcs + tool_files,
            transitive = transitive_inputs,
        ),
        outputs = all_outputs,
        env = tc.cc_env,
        mnemonic = "ConfigureHeaders",
        progress_message = "Configuring %s" % ctx.label,
        use_default_shell_env = True,
    )

    if ctx.attr.c_headers:
        c_keys = ctx.attr.c_headers
    else:
        c_keys = [k for k in declared_by_key if not k.endswith(".asm")]

    hdr_files = [declared_by_key[k] for k in c_keys if k.endswith((".h", ".hh", ".hpp", ".hxx"))]
    textual_files = [declared_by_key[k] for k in c_keys if not k.endswith((".h", ".hh", ".hpp", ".hxx"))]

    og = {
        "headers": depset(hdr_files),
        "textual_headers": depset(textual_files),
    }
    for group_name, keys in ctx.attr.output_groups.items():
        og[group_name] = depset([declared_by_key[k] for k in keys])

    return [
        DefaultInfo(files = depset(all_outputs)),
        OutputGroupInfo(**og),
    ]

_configure_headers = rule(
    implementation = _configure_headers_impl,
    doc = "Internal rule running an upstream ./configure or CMake step with Bazel's active C/C++ toolchain.",
    attrs = {
        "aclocal_m4": attr.label_list(allow_files = True, cfg = "exec", doc = "Extra .m4 files whose parent directories are passed via -I to autoreconf."),
        "args": attr.string_list(doc = "Arguments passed to ./configure or cmake."),
        "autoreconf": attr.bool(default = False, doc = "Run `autoreconf -fi` on a clean copy of the source dir before ./configure."),
        "c_headers": attr.string_list(doc = "Subset of outs keys exposed via CcInfo headers (defaults to all non-.asm outs)."),
        "cmake_system_name": attr.string(default = "", doc = "Optional CMAKE_SYSTEM_NAME for CMake cross-compilation."),
        "cmake_system_processor": attr.string(default = "", doc = "Optional CMAKE_SYSTEM_PROCESSOR for CMake cross-compilation."),
        "configure": attr.label(allow_single_file = True, mandatory = True, doc = "The configure script, configure.ac (with autoreconf=True), or CMakeLists.txt."),
        "env": attr.string_dict(doc = "Additional environment variables."),
        "extra_cflags": attr.string_list(doc = "Extra C/C++ flags appended to the compiler wrapper."),
        "extra_ldflags": attr.string_list(doc = "Extra linker flags appended when linking configure probes."),
        "in_source": attr.bool(default = False, doc = "Copy configure's source tree into the temp build dir before running ./configure."),
        "make_targets": attr.string_list(doc = "Optional `make` invocations (shlex-split) to run after configuring."),
        "mode": attr.string(default = "configure", values = ["configure", "cmake"], doc = "Configure driver mode."),
        "optional_outs": attr.string_dict(doc = "Outputs (dest -> build_dir path) written as empty files if not produced."),
        "output_groups": attr.string_list_dict(doc = "Named OutputGroupInfo groups referencing keys in outs/optional_outs."),
        "output_prefix": attr.string(default = "", doc = "Subdirectory prefix under the package bin dir (becomes the CcInfo include root)."),
        "outs": attr.string_dict(mandatory = True, doc = "Map of output path (under output_prefix) to path generated inside the build dir."),
        "pkg_deps": attr.string_keyed_label_dict(providers = [CcInfo], doc = "Map of pkg-config package name to Bazel CcInfo target."),
        "srcs": attr.label_list(allow_files = True, doc = "Additional source files read by ./configure or CMake."),
        "tool_names": attr.string_keyed_label_dict(allow_files = True, cfg = "exec", doc = "Map of bin name on PATH to single-file host tool."),
        "tools": attr.label_list(allow_files = True, cfg = "exec", doc = "Extra host tools exposed on PATH by basename."),
        "_cc_toolchain": attr.label(default = Label("@rules_cc//cc:current_cc_toolchain")),
        "_exec_cc": attr.label(
            default = Label("//tools/configure:exec_cc_toolchain"),
            cfg = "exec",
            providers = [_ExecCcInfo],
        ),
        "_runner": attr.label(
            default = Label("//tools/configure:run_configure"),
            executable = True,
            cfg = "exec",
        ),
    },
    fragments = ["cpp"],
    toolchains = ["@rules_cc//cc:toolchain_type"],
)

def autotools_host_args():
    """Return a select() yielding the autotools --host flag for the active target platform."""
    return select({
        Label("//tools/config:android-arm64"): ["--host=aarch64-linux-android"],
        Label("//tools/config:android-armv7"): ["--host=armv7a-linux-androideabi"],
        Label("//tools/config:freebsd"): ["--host=x86_64-unknown-freebsd"],
        Label("//tools/config:ios-arm64"): ["--host=aarch64-apple-darwin"],
        Label("//tools/config:linux-arm64"): ["--host=aarch64-linux-gnu"],
        Label("//tools/config:linux-x86_32"): ["--host=i686-linux-gnu"],
        Label("//tools/config:linux-x86_64"): [],
        Label("//tools/config:macos-arm64"): ["--host=aarch64-apple-darwin"],
        Label("//tools/config:windows-x86_64"): ["--host=x86_64-w64-mingw32"],
        "//conditions:default": [],
    })

def configure_headers(
        name,
        output_prefix = "",
        output_groups = {},
        export_outs = [],
        tool_names = {},
        visibility = None,
        **kwargs):
    """Run an upstream ./configure script and expose generated headers as a cc_library.

    Creates `<name>` as a `cc_library` (with proper Bazel modulemaps for Clang
    layering checks) exporting `.h`/`.hpp` outputs in `hdrs`, non-header textual
    includes (such as `.c` component lists) in `textual_hdrs`, and
    `includes = [output_prefix]`. For each entry in `output_groups`, also
    defines a `<name>_<group>` filegroup (e.g. `:<name>_asm`). Each key listed
    in `export_outs` is also exposed as a single-file filegroup named `<key>`.

    Args:
        name: Name of the cc_library exporting the generated headers.
        output_prefix: Directory for the outputs, also used as the include root.
        output_groups: Map of group name to the output keys in that group.
        export_outs: Output keys to expose as individually named targets.
        tool_names: Extra host tools, as a map of name on PATH to label. `make`
            is always there, because automake's configure scripts run it.
        visibility: Visibility of all the public targets.
        **kwargs: Passed to the underlying _configure_headers rule.
    """
    gen_name = name + "_gen"
    hdrs_name = name + "_hdrs"
    textual_name = name + "_textual_hdrs"

    merged_groups = dict(output_groups)
    for key in export_outs:
        merged_groups["_out_" + key] = [key]

    _configure_headers(
        name = gen_name,
        output_groups = merged_groups,
        output_prefix = output_prefix,
        tool_names = {"make": Label("@gnumake")} | tool_names,
        **kwargs,
    )

    native.filegroup(
        name = hdrs_name,
        srcs = [":" + gen_name],
        output_group = "headers",
    )
    native.filegroup(
        name = textual_name,
        srcs = [":" + gen_name],
        output_group = "textual_headers",
    )

    for group_name in output_groups:
        native.filegroup(
            name = "%s_%s" % (name, group_name),
            srcs = [":" + gen_name],
            output_group = group_name,
            visibility = visibility,
        )

    for key in export_outs:
        native.filegroup(
            name = key,
            srcs = [":" + gen_name],
            output_group = "_out_" + key,
            visibility = visibility,
        )

    prefix = output_prefix.strip("/")
    cc_library(
        name = name,
        hdrs = [":" + hdrs_name],
        includes = [prefix] if prefix else ["."],
        textual_hdrs = [":" + textual_name],
        visibility = visibility,
    )

def cmake_headers(
        name,
        cmakelists = "CMakeLists.txt",
        tool_names = {},
        **kwargs):
    """Run upstream CMake configure and expose generated headers as a cc_library.

    Args:
        name: Name of the cc_library exporting the generated headers.
        cmakelists: The top-level CMakeLists.txt.
        tool_names: Extra host tools, as a map of name on PATH to label.
        **kwargs: Passed to configure_headers.
    """
    configure_headers(
        name = name,
        configure = cmakelists,
        mode = "cmake",
        tool_names = {"cmake": Label("@cmake")} | tool_names,
        cmake_system_name = kwargs.pop("cmake_system_name", select({
            Label("//tools/config:android"): "Linux",
            Label("//tools/config:freebsd"): "FreeBSD",
            Label("//tools/config:ios"): "iOS",
            Label("//tools/config:linux"): "Linux",
            Label("//tools/config:osx"): "Darwin",
            Label("//tools/config:windows"): "Windows",
        })),
        cmake_system_processor = kwargs.pop("cmake_system_processor", select({
            Label("//tools/config:arm64"): "aarch64",
            Label("//tools/config:armv7"): "armv7-a",
            Label("//tools/config:linux-x86_32"): "i686",
            Label("//tools/config:x86_64"): "x86_64",
            "//conditions:default": "x86_64",
        })),
        **kwargs,
    )

def _makefile_defs_header_impl(ctx):
    out = ctx.actions.declare_file(ctx.attr.out)
    args = ctx.actions.args()
    args.add("--makefile", ctx.file.makefile.path)
    args.add("--out", out.path)
    for rx in ctx.attr.exclude_regex:
        args.add("--exclude-regex", rx)
    ctx.actions.run(
        executable = ctx.executable._tool,
        arguments = [args],
        inputs = [ctx.file.makefile],
        outputs = [out],
        mnemonic = "MakefileDefsHeader",
    )
    return [DefaultInfo(files = depset([out]))]

makefile_defs_header = rule(
    implementation = _makefile_defs_header_impl,
    doc = "Extracts autotools `DEFS = ...` from a generated Makefile into a C header file.",
    attrs = {
        "exclude_regex": attr.string_list(doc = "Regexes matching macro names to drop from the generated header."),
        "makefile": attr.label(allow_single_file = True, mandatory = True, doc = "Generated Makefile containing a `DEFS = ...` line."),
        "out": attr.string(mandatory = True, doc = "Output header filename."),
        "_tool": attr.label(
            default = Label("//tools/configure:makefile_defs"),
            executable = True,
            cfg = "exec",
        ),
    },
)
