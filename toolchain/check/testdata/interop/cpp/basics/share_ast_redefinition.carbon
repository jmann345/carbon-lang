// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
// EXTRA-ARGS: --share-cpp-ast
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/basics/share_ast_redefinition.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/basics/share_ast_redefinition.carbon

// --- library.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''
struct Class { int n; };
inline int Function() { return 1; }
inline int OtherReturnType() { return 1; }
static int variable = 1;
''';

// --- fail_defined_again.carbon

library "[[@TEST_NAME]]";

import library "library";

// The C++ code of a file sees the C++ definitions of the files that it imports, so
// it can't define the same names again. This is an error in one C++ file, too.
import Cpp inline '''
// CHECK:STDERR:        ╭─┤ fail_defined_again.carbon:[[@LINE+11]]:8
// CHECK:STDERR: ->     │ struct Class { int n; };
// CHECK:STDERR:        ·        ┳
// CHECK:STDERR:        ·        ┗━━┫ error: redefinition of 'Class' [CppInteropParseError]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ library.carbon
// CHECK:STDERR:        │ struct Class { int n; };
// CHECK:STDERR:        ·        ┬
// CHECK:STDERR:        ·        ╰──┤ previous definition is here [CppInteropParseNote]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
struct Class { int n; };
// CHECK:STDERR:        ╭─┤ fail_defined_again.carbon:[[@LINE+11]]:12
// CHECK:STDERR: ->     │ inline int Function() { return 1; }
// CHECK:STDERR:        ·            ┳
// CHECK:STDERR:        ·            ┗━━┫ error: redefinition of 'Function' [CppInteropParseError]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ library.carbon
// CHECK:STDERR:        │ inline int Function() { return 1; }
// CHECK:STDERR:        ·            ┬
// CHECK:STDERR:        ·            ╰──┤ previous definition is here [CppInteropParseNote]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
inline int Function() { return 1; }
// CHECK:STDERR:        ╭─┤ fail_defined_again.carbon:[[@LINE+13]]:6
// CHECK:STDERR: ->     │ long OtherReturnType();
// CHECK:STDERR:        · ━━━━ ┳
// CHECK:STDERR:        ·      ┗━━┫ error: functions that differ only in their return type cannot be
// CHECK:STDERR:        ·         ┃        overloaded
// CHECK:STDERR:        ·         ┃        [CppInteropParseError]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ library.carbon
// CHECK:STDERR:        │ inline int OtherReturnType() { return 1; }
// CHECK:STDERR:        ·        ─── ┬
// CHECK:STDERR:        ·            ╰──┤ previous definition is here [CppInteropParseNote]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
long OtherReturnType();
// CHECK:STDERR:        ╭─┤ fail_defined_again.carbon:[[@LINE+11]]:12
// CHECK:STDERR: ->     │ static int variable = 2;
// CHECK:STDERR:        ·            ┳
// CHECK:STDERR:        ·            ┗━━┫ error: redefinition of 'variable' [CppInteropParseError]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ library.carbon
// CHECK:STDERR:        │ static int variable = 1;
// CHECK:STDERR:        ·            ┬
// CHECK:STDERR:        ·            ╰──┤ previous definition is here [CppInteropParseNote]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
static int variable = 2;
''';

// --- declared_again.carbon

library "[[@TEST_NAME]]";

import library "library";
import Cpp inline '''
struct Class;
int Function();
''';

fn Call() -> i32 { return Cpp.Function(); }

// --- guarded.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''
#ifndef GUARDED_H_
#define GUARDED_H_
struct Guarded { int n; };
inline int Get(Guarded guarded) { return guarded.n; }
#endif
''';

fn GetInLibrary(guarded: Cpp.Guarded) -> i32 { return Cpp.Get(guarded); }

// --- guarded_again.carbon

library "[[@TEST_NAME]]";

import library "guarded";

// Two files can have the text of one header, as with `#include`. It is there once.
import Cpp inline '''
#ifndef GUARDED_H_
#define GUARDED_H_
struct Guarded { int n; };
inline int Get(Guarded guarded) { return guarded.n; }
#endif
inline int GetTwice(Guarded guarded) { return Get(guarded) * 2; }
''';

fn GetHere(guarded: Cpp.Guarded) -> i32 { return Cpp.GetTwice(guarded); }

fn GetThere(guarded: Cpp.Guarded) -> i32 { return GetInLibrary(guarded); }
