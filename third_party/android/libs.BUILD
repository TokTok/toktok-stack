load("@rules_cc//cc:defs.bzl", "cc_import", "cc_library")

package(default_visibility = ["//visibility:public"])

cc_import(
    name = "aaudio_api28",
    interface_library = "lib/api28/libaaudio.so",
    system_provided = True,
)

cc_library(
    name = "crypto",
    srcs = ["lib/libcrypto.a"],
    hdrs = glob(["include/openssl/*.h"]),
    includes = ["include"],
)

filegroup(
    name = "libcxx_shared",
    srcs = ["lib/libc++_shared.so"],
)
