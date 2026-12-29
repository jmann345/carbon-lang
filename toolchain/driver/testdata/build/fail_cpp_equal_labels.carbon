// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// Two files give one `asm` label to different entities. One symbol cannot be both
// in the single module that `carbon build --share-cpp-ast` makes.
//
// ARGS: --include-diagnostic-kind build --share-cpp-ast --output=file:/output %s
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/driver/testdata/build/fail_cpp_equal_labels.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/driver/testdata/build/fail_cpp_equal_labels.carbon

// --- first.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
static int HelpA() asm("label");
static int HelpA() { return 1; }
inline int GetA() { return HelpA(); }
''';

fn A() -> i32 { return Cpp.GetA(); }

// --- fail_second.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
// CHECK:STDERR:        ╭─┤ fail_second.carbon:[[@LINE+13]]:16
// CHECK:STDERR: ->     │ extern "C" int label() { return 5; }
// CHECK:STDERR:        ·                ┳
// CHECK:STDERR:        ·                ┗━━┫ error: definition with same mangled name 'label' as another
// CHECK:STDERR:        ·                   ┃        definition
// CHECK:STDERR:        ·                   ┃        [CppInteropParseError]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ first.carbon
// CHECK:STDERR:        │ static int HelpA() { return 1; }
// CHECK:STDERR:        ·            ┬
// CHECK:STDERR:        ·            ╰──┤ previous definition is here [CppInteropParseNote]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
extern "C" int label() { return 5; }
inline int GetB() { return label(); }
''';

fn B() -> i32 { return Cpp.GetB(); }

// --- main.carbon

import library "first";
import library "second";

fn Run() -> i32 { return A() + B(); }
