// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// ARGS: --include-diagnostic-kind compile --target=x86_64-unknown-linux-gnu --verify-llvm-ir --phase=lower --share-cpp-ast dependency.carbon fail_main.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/driver/testdata/compile/cpp_codegen_shared_error.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/driver/testdata/compile/cpp_codegen_shared_error.carbon

// --- dependency.carbon
library "dependency";

import Cpp inline '''c++
inline int Identity(int n) { return n; }
''';

// --- fail_main.carbon
import library "dependency";

// The first generator encounters this error in the second input.
import Cpp inline '''c++
// CHECK:STDERR:        ╭─┤ fail_main.carbon:[[@LINE+12]]:40
// CHECK:STDERR: ->     │ extern "C" int Second() __attribute__((alias("MissingSecond")));
// CHECK:STDERR:        ·                                        ┳
// CHECK:STDERR:        ·                                        ┗━━┫ error: alias must point to a defined
// CHECK:STDERR:        ·                                        │  ┃        variable or function
// CHECK:STDERR:        ·                                        │  ┃        [CppInteropParseError]
// CHECK:STDERR:        ·                                        ╰────┤ the function or variable specified
// CHECK:STDERR:        ·                                             │ in an alias must refer to its
// CHECK:STDERR:        ·                                             │ mangled name
// CHECK:STDERR:        ·                                             │ [CppInteropParseNote]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
extern "C" int Second() __attribute__((alias("MissingSecond")));
''';
