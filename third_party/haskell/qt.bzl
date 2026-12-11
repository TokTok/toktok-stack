"""Bazel macro for Haskell binaries that embed Qt (setting Qt plugin and QML paths)."""

load("@bazel_skylib//lib:paths.bzl", "paths")
load("@rules_haskell//haskell:defs.bzl", "haskell_binary")
load("@rules_qt//:qt.bzl", "qt_plugin_data")
load("@rules_shell//shell:sh_binary.bzl", "sh_binary")

def qt_haskell_binary(
        name,
        srcs,
        deps = [],
        data = [],
        data_dir = None,
        ghcopts = [],
        env = {},
        linkstatic = True,
        tags = [],
        visibility = None,
        **kwargs):
    """Build a Haskell binary and wrap it with a launcher that sets Qt's plugin/QML paths."""
    bin_name = name + "_bin"
    launcher_name = name + "_launcher"
    pkg = native.package_name()

    # data_dir is relative to the package, as Cabal's data-dir. The package's
    # Paths_<pkg> module gets getDataDir, which reads <pkg>_datadir as Cabal's
    # does, and the launcher sets that to data_dir in the runfiles.
    if data_dir:
        cabals = native.glob(["*.cabal"], allow_empty = True)
        if len(cabals) != 1:
            fail("data_dir needs one .cabal file in {}, not {}".format(pkg, cabals))
        cabal_pkg = cabals[0][:-len(".cabal")].replace("-", "_")
        env = dict(env)
        env.setdefault(cabal_pkg + "_datadir", paths.normalize(paths.join(pkg, data_dir)))
        native.genrule(
            name = name + "_paths",
            outs = ["Paths_" + cabal_pkg + ".hs"],
            cmd = """cat > $@ <<'EOF'
module Paths_{pkg} (getDataDir) where

import System.Environment (getEnv)

getDataDir :: IO FilePath
getDataDir = getEnv "{pkg}_datadir"
EOF
""".format(pkg = cabal_pkg),
            tags = tags,
        )
        srcs = srcs + [":" + name + "_paths"]

    haskell_binary(
        name = bin_name,
        srcs = srcs,
        ghcopts = ghcopts,
        linkstatic = linkstatic,
        tags = tags,
        deps = deps,
        **kwargs
    )

    env_lines = "\n".join([
        'export {k}="$${{{k}:-$$RUNFILES/_main/{v}}}"'.format(k = k, v = v)
        for k, v in env.items()
    ])
    env_block = (env_lines + "\n") if env_lines else ""

    native.genrule(
        name = launcher_name,
        outs = [launcher_name + ".sh"],
        cmd = """cat > $@ <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
SELF="$$0"
if [[ "$$SELF" != /* ]]; then
  SELF="$$PWD/$$SELF"
fi
RUNFILES="$${{RUNFILES_DIR:-$${{SELF}}.runfiles}}"
QT_ROOT="$$RUNFILES/+non_module_deps+qt_nix"
if [[ ! -d "$$QT_ROOT/plugins" ]]; then
  QT_ROOT="$$(cd "$$RUNFILES" && dirname "$$(echo */plugins | awk '{{print $$1}}')")"
  QT_ROOT="$$RUNFILES/$$QT_ROOT"
fi
export QT_PLUGIN_PATH="$$QT_ROOT/plugins$${{QT_PLUGIN_PATH:+:$$QT_PLUGIN_PATH}}"
export QML_IMPORT_PATH="$$QT_ROOT/qml$${{QML_IMPORT_PATH:+:$$QML_IMPORT_PATH}}"
export QML2_IMPORT_PATH="$$QT_ROOT/qml$${{QML2_IMPORT_PATH:+:$$QML2_IMPORT_PATH}}"
{env_block}exec "$$RUNFILES/_main/{pkg}/{bin_name}" "$$@"
EOF
chmod +x $@
""".format(env_block = env_block, pkg = pkg, bin_name = bin_name),
        tags = tags,
    )

    sh_binary(
        name = name,
        srcs = [":" + launcher_name],
        data = [":" + bin_name] + data + qt_plugin_data,
        tags = tags,
        visibility = visibility,
    )
