// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// ARGS: --include-diagnostic-kind compile --target=x86_64-unknown-linux-gnu --clang-arg=--target=aarch64-linux-gnu foo.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/driver/testdata/compile/fail_clang_target.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/driver/testdata/compile/fail_clang_target.carbon
// CHECK:STDERR: error: Clang arguments select the target `aarch64-unknown-linux-gnu`, but the target is `x86_64-unknown-linux-gnu`; use `--target` to change it [CompileClangTargetMismatch]
// CHECK:STDERR:

// --- foo.carbon
