"""Centralized Bazel rules checking that per-repo conformance copies match hs-toxsync."""

load("@rules_shell//shell:sh_test.bzl", "sh_test")

SYNC_CONFORMANCE_FILES = [
    "README.md",
    "codec.json",
    "device.json",
    "home.json",
    "preview.json",
    "session.json",
    "state.json",
    "store.json",
    "view.json",
    "view_random.json",
    "wake.json",
]

SHARE_CONFORMANCE_FILES = [
    "README.md",
    "codec.json",
    "swarm.json",
    "transfers.json",
]

def _conformance_tests(name, local_dir, upstream_prefix, files):
    tests = []
    for filename in files:
        local = "%s/%s" % (local_dir, filename)
        upstream = "%s/%s" % (upstream_prefix, filename)
        test_name = "%s_%s_test" % (name, filename.replace(".", "_").lower())
        present = native.glob([local], allow_empty = True)
        if present:
            args = [
                "-u",
                "$(location %s)" % local,
                "$(location %s)" % upstream,
            ]
            data = [local, upstream]
        else:
            args = [
                "-u",
                "/dev/null",
                "$(location %s)" % upstream,
            ]
            data = [upstream]
        sh_test(
            name = test_name,
            size = "small",
            srcs = ["@diffutils//:diff"],
            args = args,
            data = data,
        )
        tests.append(test_name)

    native.test_suite(
        name = name,
        tests = tests,
    )

def sync_conformance_test(
        local_dir,
        name = "sync_conformance_sync_test",
        files = SYNC_CONFORMANCE_FILES):
    """Checks that local Tox.Sync conformance files match //hs-toxsync."""
    _conformance_tests(
        name = name,
        local_dir = local_dir,
        upstream_prefix = "//hs-toxsync:test/conformance",
        files = files,
    )

def share_conformance_test(
        local_dir,
        name = "share_conformance_sync_test",
        files = SHARE_CONFORMANCE_FILES):
    """Checks that local Tox.Share conformance files match //hs-toxsync."""
    _conformance_tests(
        name = name,
        local_dir = local_dir,
        upstream_prefix = "//hs-toxsync:test/share/conformance",
        files = files,
    )
