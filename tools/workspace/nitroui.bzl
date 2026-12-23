"""Generic Bazel module extension for NitroUI Android & Linux apps using Bun lockfiles."""

load("@rules_nixpkgs_core//:nixpkgs.bzl", "nixpkgs_package")

def _relative_pkg(root_pkg, client_pkg):
    if client_pkg == root_pkg:
        return "."
    if not root_pkg:
        return client_pkg
    if client_pkg.startswith(root_pkg + "/"):
        return client_pkg[len(root_pkg) + 1:]
    fail("package_json package %r must be inside root_package_json package %r" % (client_pkg, root_pkg))

def _nitroui_node_modules_impl(rctx):
    bun = rctx.path(rctx.attr.bun)
    client_rel = _relative_pkg(
        rctx.attr.root_package_json.package,
        rctx.attr.package_json.package,
    )

    root_pkg_json = rctx.path(rctx.attr.root_package_json)
    root_dir = root_pkg_json.dirname
    client_pkg_json = rctx.path(rctx.attr.package_json)
    client_dir = client_pkg_json.dirname

    if client_rel != ".":
        rctx.watch(root_pkg_json)
        rctx.symlink(root_pkg_json, "package.json")
        root_lock = root_dir.get_child("package-lock.json")
        if root_lock.exists:
            rctx.watch(root_lock)
            rctx.symlink(root_lock, "package-lock.json")

    prefix = "" if client_rel == "." else client_rel + "/"
    rctx.symlink(client_pkg_json, prefix + "package.json")
    bun_lock = client_dir.get_child("bun.lock")
    if bun_lock.exists:
        rctx.watch(bun_lock)
        rctx.symlink(bun_lock, prefix + "bun.lock")

    # Auto-discover patchedDependencies, workspaces, and local link/file dependencies from package.json.
    pkg_data = json.decode(rctx.read(client_pkg_json))
    for _pkg, patch_rel in sorted(pkg_data.get("patchedDependencies", {}).items()):
        p = client_dir.get_child(patch_rel)
        if p.exists:
            rctx.watch(p)
            rctx.symlink(p, prefix + patch_rel)

    workspace_links = []
    for ws in pkg_data.get("workspaces", []):
        if ws.endswith("/*"):
            parent_rel = ws[:-2]
            parent_dir = client_dir.get_child(parent_rel)
            if parent_dir.exists:
                for entry in parent_dir.readdir():
                    mod_pkg = entry.get_child("package.json")
                    if mod_pkg.exists:
                        rctx.watch(mod_pkg)
                        rctx.file("%s%s/%s/package.json" % (prefix, parent_rel, entry.basename), rctx.read(mod_pkg))
        else:
            mod_pkg = client_dir.get_child(ws + "/package.json")
            if mod_pkg.exists:
                rctx.watch(mod_pkg)
                rctx.file("%s%s/package.json" % (prefix, ws), rctx.read(mod_pkg))

    for section in ("dependencies", "devDependencies"):
        for dep_name, spec in sorted(pkg_data.get(section, {}).items()):
            if type(spec) != "string":
                continue
            if spec.startswith("workspace:") or spec.startswith("file:") or spec.startswith("link:"):
                workspace_links.append(dep_name)
            if spec.startswith("file:") or spec.startswith("link:"):
                rel_dir = spec.split(":", 1)[1].removeprefix("./")
                if rel_dir and not rel_dir.startswith(".."):
                    mod_pkg = client_dir.get_child(rel_dir + "/package.json")
                    if mod_pkg.exists:
                        rctx.watch(mod_pkg)
                        rctx.file("%s%s/package.json" % (prefix, rel_dir), rctx.read(mod_pkg))

    env = {"HOME": str(rctx.path("_home"))}
    if client_rel != ".":
        res_root = rctx.execute(
            [bun, "install", "--linker=hoisted", "--ignore-scripts"],
            working_directory = str(rctx.path("")),
            environment = env,
        )
        if res_root.return_code != 0:
            fail("bun install in workspace root failed:\n{}\n{}".format(res_root.stdout, res_root.stderr))

    res_client = rctx.execute(
        [bun, "install", "--linker=hoisted", "--frozen-lockfile", "--ignore-scripts"],
        working_directory = str(rctx.path("" if client_rel == "." else client_rel)),
        environment = env,
    )
    if res_client.return_code != 0:
        fail("bun install in %s failed:\n%s\n%s" % (client_rel, res_client.stdout, res_client.stderr))

    # Remove workspace-local symlinks (real sources come from the Bazel workspace at build time).
    for link in workspace_links:
        rctx.delete("%snode_modules/%s" % (prefix, link))

    rctx.delete("_home")
    rctx.file("REPO.bazel", "")
    rctx.template(
        "BUILD.bazel",
        rctx.attr._build_file,
        substitutions = {"%{prefix}": prefix},
    )
    if hasattr(rctx, "repo_metadata"):
        return rctx.repo_metadata(reproducible = False)
    return None

_nitroui_node_modules = repository_rule(
    implementation = _nitroui_node_modules_impl,
    attrs = {
        "bun": attr.label(default = Label("@bun//:bin/bun"), allow_single_file = True),
        "package_json": attr.label(mandatory = True, allow_single_file = True),
        "root_package_json": attr.label(mandatory = True, allow_single_file = True),
        "_build_file": attr.label(default = Label("//third_party/nitroui:node_modules.BUILD"), allow_single_file = True),
    },
)

_app_tag = tag_class(
    attrs = {
        "name": attr.string(mandatory = True),
        "package_json": attr.label(mandatory = True),
        "root_package_json": attr.label(mandatory = True),
    },
)

_linux_host_tag = tag_class(
    attrs = {
        "name": attr.string(mandatory = True),
        "path": attr.string(mandatory = True),
    },
)

def _copy_tree(rctx, src_dir, dst_rel, exclude = ()):
    stack = [(src_dir, dst_rel)]
    for _ in range(100000):
        if not stack:
            break
        cur_dir, cur_rel = stack.pop()
        for entry in cur_dir.readdir():
            if entry.basename in exclude:
                continue
            child_rel = cur_rel + "/" + entry.basename if cur_rel else entry.basename
            if entry.is_dir:
                stack.append((entry, child_rel))
            else:
                rctx.watch(entry)
                rctx.symlink(entry, child_rel)

def _nitroui_linux_host_impl(rctx):
    bun = rctx.path(rctx.attr.bun)
    repo_root = rctx.path(rctx.attr._workspace_marker).dirname
    src_root = repo_root.get_child(rctx.attr.path)
    if not src_root.exists:
        fail("nitro-ui-desktop directory not found at %s" % src_root)

    pkg_json_src = src_root.get_child("package.json")
    rctx.watch(pkg_json_src)
    pkg = json.decode(rctx.read(pkg_json_src))
    pkg["workspaces"] = [ws for ws in pkg.get("workspaces", []) if not ws.startswith("apps")]
    rctx.file("package.json", json.encode_indent(pkg))

    bun_lock = src_root.get_child("bun.lock")
    if bun_lock.exists:
        rctx.watch(bun_lock)
        rctx.symlink(bun_lock, "bun.lock")

    pkgs_dir = src_root.get_child("packages")
    for entry in pkgs_dir.readdir():
        if not entry.is_dir:
            continue
        if entry.basename in ("desktop-tooling", "nitro-ui-linux"):
            _copy_tree(rctx, entry, "packages/" + entry.basename, exclude = ("node_modules", "test"))
        else:
            pkg_json = entry.get_child("package.json")
            if pkg_json.exists:
                rctx.watch(pkg_json)
                rctx.symlink(pkg_json, "packages/%s/package.json" % entry.basename)

    res = rctx.execute(
        [bun, "install", "--linker=hoisted", "--ignore-scripts"],
        working_directory = str(rctx.path("")),
        environment = {"HOME": str(rctx.path("_home"))},
    )
    if res.return_code != 0:
        fail("bun install in nitro-ui-desktop failed:\n%s\n%s" % (res.stdout, res.stderr))

    rctx.delete("_home")
    rctx.file("REPO.bazel", "")
    rctx.file("BUILD.bazel", rctx.read(rctx.attr._build_file))
    if hasattr(rctx, "repo_metadata"):
        return rctx.repo_metadata(reproducible = False)
    return None

_nitroui_linux_host = repository_rule(
    implementation = _nitroui_linux_host_impl,
    attrs = {
        "bun": attr.label(default = Label("@bun//:bin/bun"), allow_single_file = True),
        "path": attr.string(mandatory = True),
        "_build_file": attr.label(default = Label("//third_party/nitroui:linux_host.BUILD"), allow_single_file = True),
        "_workspace_marker": attr.label(default = Label("//:REPO.bazel"), allow_single_file = True),
    },
)

def _nitroui_ext_impl(mctx):
    nixpkgs_package(
        name = "nitroui_linux_tools",
        build_file = "//third_party/android:env_json.BUILD",
        nix_file = Label("//tools/workspace:nitroui_linux_tools.nix"),
        repository = "@nixpkgs",
    )
    for mod in mctx.modules:
        for app in mod.tags.app:
            _nitroui_node_modules(
                name = app.name,
                package_json = app.package_json,
                root_package_json = app.root_package_json,
            )
        for host in mod.tags.linux_host:
            _nitroui_linux_host(
                name = host.name,
                path = host.path,
            )
    return mctx.extension_metadata(reproducible = False)

nitroui = module_extension(
    implementation = _nitroui_ext_impl,
    tag_classes = {
        "app": _app_tag,
        "linux_host": _linux_host_tag,
    },
)
