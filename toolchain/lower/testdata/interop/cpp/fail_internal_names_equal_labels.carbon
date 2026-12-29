// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
// EXTRA-ARGS: --clang-arg=-Xclang --clang-arg=-fmodule-feature --clang-arg=-Xclang --clang-arg=internal_names_per_module
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/fail_internal_names_equal_labels.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/fail_internal_names_equal_labels.carbon

// An `asm` label must not give two internal entities one symbol. The error comes
// from `bazel/llvm_project/0013_*.patch`.

// --- fail_equal_labels.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
static int A() asm("label");
static int A() { return 1; }
static int B() asm("label");
// CHECK:STDERR:        ╭─┤ fail_equal_labels.carbon:[[@LINE+12]]:12
// CHECK:STDERR:        │ static int A() { return 1; }
// CHECK:STDERR:        ·            ┬
// CHECK:STDERR:        ·            ╰──┤ previous definition is here [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ static int B() { return 2; }
// CHECK:STDERR:        ·            ┳
// CHECK:STDERR:        ·            ┗━━┫ error: definition with same mangled name 'label' as another
// CHECK:STDERR:        ·               ┃        definition
// CHECK:STDERR:        ·               ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
static int B() { return 2; }
inline int Use() { return A() + B(); }
''';

fn Run() {
  Cpp.Use();
}
