// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// ARGS: --include-diagnostic-kind compile --target=x86_64-unknown-linux-gnu --verify-llvm-ir --share-cpp-ast --output=%t --output-last-input-only dependency.carbon fail_main.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/driver/testdata/compile/cpp_codegen_errors.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/driver/testdata/compile/cpp_codegen_errors.carbon

// --- dependency.carbon
library "dependency";

import Cpp inline '''c++
inline int Identity(int n) { return n; }
''';

// --- fail_main.carbon
import library "dependency";

// Both errors arise during code generation. --output-last-input-only
// skips lowering the dependency. The shared-input test lowers both.
import Cpp inline '''c++
// CHECK:STDERR:        ╭─┤ fail_main.carbon:[[@LINE+12]]:39
// CHECK:STDERR: ->     │ extern "C" int First() __attribute__((alias("Missing")));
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
extern "C" int First() __attribute__((alias("Missing")));
// CHECK:STDERR:        ╭─┤ fail_main.carbon:[[@LINE+11]]:40
// CHECK:STDERR: ->     │ extern "C" int Second() __attribute__((ifunc("MissingResolver")));
// CHECK:STDERR:        ·                                        ┳
// CHECK:STDERR:        ·                                        ┗━━┫ error: ifunc must point to a defined
// CHECK:STDERR:        ·                                        │  ┃        function
// CHECK:STDERR:        ·                                        │  ┃        [CppInteropParseError]
// CHECK:STDERR:        ·                                        ╰────┤ the function specified in an ifunc
// CHECK:STDERR:        ·                                             │ must refer to its mangled name
// CHECK:STDERR:        ·                                             │ [CppInteropParseNote]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
extern "C" int Second() __attribute__((ifunc("MissingResolver")));
''';
