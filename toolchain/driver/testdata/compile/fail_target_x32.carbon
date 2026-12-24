// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// ARGS: --include-diagnostic-kind compile --target=x86_64-linux-gnux32 foo.carbon
//
// The architecture has 64 bits, but the ABI has 32-bit pointers.
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/driver/testdata/compile/fail_target_x32.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/driver/testdata/compile/fail_target_x32.carbon
// CHECK:STDERR: error: target `x86_64-linux-gnux32` has 32-bit pointers, but only targets with 64-bit pointers are supported [CompileTargetPointerWidth]
// CHECK:STDERR:

// --- foo.carbon
