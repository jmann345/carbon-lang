// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// ARGS: --include-diagnostic-kind compile --target=x86_64-unknown-linux-gnu --verify-llvm-ir --phase=lower --share-cpp-ast --clang-arg=-Wattribute-alias dependency.carbon main.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/driver/testdata/compile/cpp_codegen_shared_warning.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/driver/testdata/compile/cpp_codegen_shared_warning.carbon

// --- dependency.carbon
library "dependency";

import Cpp inline '''c++
inline int Identity(int n) { return n; }
''';

// --- main.carbon
import library "dependency";

// Both generators see the same alias. One source warning has one note.
import Cpp inline '''c++
extern "C" int Impl(int n) { return n; }
// CHECK:STDERR:        ╭─┤ main.carbon:[[@LINE+13]]:39
// CHECK:STDERR:        │ extern "C" int Impl(int n) { return n; }
// CHECK:STDERR:        ·                ┬
// CHECK:STDERR:        ·                ╰──┤ aliasee is declared here [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ extern "C" int Alias() __attribute__((alias("Impl")));
// CHECK:STDERR:        ·                                       ┳
// CHECK:STDERR:        ·                                       ┗━━┫ warning: alias and aliasee have
// CHECK:STDERR:        ·                                          ┃          different types 'int ()' and
// CHECK:STDERR:        ·                                          ┃          'int (int)'
// CHECK:STDERR:        ·                                          ┃          [CppInteropParseWarning]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
extern "C" int Alias() __attribute__((alias("Impl")));
''';
