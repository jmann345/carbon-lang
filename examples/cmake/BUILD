# Part of the Carbon Language project, under the Apache License v2.0 with LLVM
# Exceptions. See /LICENSE for license information.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

load("@rules_python//python:defs.bzl", "py_test")

py_test(
    name = "cmake_integration_test",
    size = "large",
    srcs = ["cmake_integration_test.py"],
    data = [
        "CMakeLists.txt",
        "Makefile",
        "hello/hello.carbon",
        "mixed/main.carbon",
        "mixed/twice.cpp",
        "mixed/twice.h",
        "test.sh",
        "widget/main.carbon",
        "widget/widget.carbon",
        "widget/widget.impl.carbon",
        "//toolchain/install:carbon_toolchain_tar",
    ],
    env = {
        "CARBON_TOOLCHAIN_TAR": "$(location //toolchain/install:carbon_toolchain_tar)",
    },
    deps = ["@bazel_tools//tools/python/runfiles"],
)
