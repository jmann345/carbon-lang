// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// ARGS: --include-diagnostic-kind compile --target=x86_64-unknown-linux-gnu --verify-llvm-ir --clang-arg=-Wattribute-alias --output=%t warning.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/driver/testdata/compile/cpp_codegen_warning.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/driver/testdata/compile/cpp_codegen_warning.carbon

// --- warning.carbon
// Clang emits the warning and its note when it finishes the module.
// The unused alias has a different arity from its target.
import Cpp inline '''c++
extern "C" int Implementation(int n) { return n; }
// CHECK:STDERR:        ╭─┤ warning.carbon:[[@LINE+13]]:39
// CHECK:STDERR:        │ extern "C" int Implementation(int n) { return n; }
// CHECK:STDERR:        ·                ┬
// CHECK:STDERR:        ·                ╰──┤ aliasee is declared here [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ extern "C" int Other() __attribute__((alias("Implementation")));
// CHECK:STDERR:        ·                                       ┳
// CHECK:STDERR:        ·                                       ┗━━┫ warning: alias and aliasee have
// CHECK:STDERR:        ·                                          ┃          different types 'int ()' and
// CHECK:STDERR:        ·                                          ┃          'int (int)'
// CHECK:STDERR:        ·                                          ┃          [CppInteropParseWarning]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
extern "C" int Other() __attribute__((alias("Implementation")));
''';
