// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// ARGS: --include-diagnostic-kind compile --target=x86_64-unknown-linux-gnu --verify-llvm-ir --phase=lower fail_dependency.carbon fail_main.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/driver/testdata/compile/cpp_codegen_separate_errors.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/driver/testdata/compile/cpp_codegen_separate_errors.carbon

// --- fail_dependency.carbon
library "dependency";

import Cpp inline '''c++
// CHECK:STDERR:        ╭─┤ fail_dependency.carbon:[[@LINE+12]]:39
// CHECK:STDERR: ->     │ extern "C" int First() __attribute__((alias("MissingFirst")));
// CHECK:STDERR:        ·                                       ┳
// CHECK:STDERR:        ·                                       ┗━━┫ error: alias must point to a defined
// CHECK:STDERR:        ·                                       │  ┃        variable or function
// CHECK:STDERR:        ·                                       │  ┃        [CppInteropParseError]
// CHECK:STDERR:        ·                                       ╰────┤ the function or variable specified
// CHECK:STDERR:        ·                                            │ in an alias must refer to its
// CHECK:STDERR:        ·                                            │ mangled name
// CHECK:STDERR:        ·                                            │ [CppInteropParseNote]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
extern "C" int First() __attribute__((alias("MissingFirst")));
''';

// --- fail_main.carbon
import library "dependency";

// An error in one AST does not prevent lowering an independent one.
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
