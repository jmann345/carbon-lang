// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --dump-sem-ir-ranges=only --share-cpp-ast
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/function/export/candidates_shared_ast_holdout.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/function/export/candidates_shared_ast_holdout.carbon

// With one shared C++ AST, a header's buffers can be created while checking
// another library, so a candidate's include chain runs through another Carbon
// file's buffer than the call's.

// --- shared_candidates.h

inline void S(int*) {}

// --- header_importer.carbon

library "[[@TEST_NAME]]";

import Cpp library "shared_candidates.h";

// --- fail_header_built_by_other_library.carbon

library "[[@TEST_NAME]]";

import library "header_importer";
import Cpp library "shared_candidates.h";

fn S(unused x: i32) {}

inline Cpp '''
using Carbon::S;
// CHECK:STDERR:        ╭─┤ fail_header_built_by_other_library.carbon:[[@LINE+21]]:23
// CHECK:STDERR:        │ fn S(unused x: i32) {}
// CHECK:STDERR:        ·                     ┬
// CHECK:STDERR:        ·                     ╰──┤ candidate function not viable: no known conversion from
// CHECK:STDERR:        ·                        │ 'const char[2]' to 'int' for 1st argument
// CHECK:STDERR:        ·                        │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ inline void CallS() { S("x"); }
// CHECK:STDERR:        ·                       ┳
// CHECK:STDERR:        ·                       ┗━━┫ error: no matching function for call to 'S'
// CHECK:STDERR:        ·                          ┃        [CppInteropParseError]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ ./shared_candidates.h
// CHECK:STDERR:        │ inline void S(int*) {}
// CHECK:STDERR:        ·             ┬ ┬───
// CHECK:STDERR:        ·             ╰────┤ candidate function not viable [CppInteropParseNote]
// CHECK:STDERR:        ·               ╰────┤ no known conversion from 'const char[2]' to 'int *' for 1st
// CHECK:STDERR:        ·                    │ argument
// CHECK:STDERR:        ·                    │ [CppInteropParseNoteReason]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
inline void CallS() { S("x"); }
''';

// --- u.h

inline void U(int*) {}

// --- u_lib.carbon

library "[[@TEST_NAME]]";

import Cpp library "u.h";

fn U(unused x: i32) {}

// --- fail_both_candidates_from_other_library.carbon

library "[[@TEST_NAME]]";

import library "u_lib";
import Cpp library "u.h";

inline Cpp '''
using Carbon::U;
// CHECK:STDERR:        ╭─┤ fail_both_candidates_from_other_library.carbon:[[@LINE+22]]:23
// CHECK:STDERR: ->     │ inline void CallU() { U("x"); }
// CHECK:STDERR:        ·                       ┳
// CHECK:STDERR:        ·                       ┗━━┫ error: no matching function for call to 'U'
// CHECK:STDERR:        ·                          ┃        [CppInteropParseError]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ ./u.h
// CHECK:STDERR:        │ inline void U(int*) {}
// CHECK:STDERR:        ·             ┬ ┬───
// CHECK:STDERR:        ·             ╰────┤ candidate function not viable [CppInteropParseNote]
// CHECK:STDERR:        ·               ╰────┤ no known conversion from 'const char[2]' to 'int *' for 1st
// CHECK:STDERR:        ·                    │ argument
// CHECK:STDERR:        ·                    │ [CppInteropParseNoteReason]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ u_lib.carbon
// CHECK:STDERR:        │ fn U(unused x: i32) {}
// CHECK:STDERR:        ·                     ┬
// CHECK:STDERR:        ·                     ╰──┤ candidate function not viable: no known conversion from
// CHECK:STDERR:        ·                        │ 'const char[2]' to 'int' for 1st argument
// CHECK:STDERR:        ·                        │ [CppInteropParseNote]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
inline void CallU() { U("x"); }
''';

// --- inner.h

inline void T(int*) {}
// CHECK:STDERR:        ╷ ╭── included from: fail_include_in_inline_cpp.carbon [InCppInclude]
// CHECK:STDERR:        │ ├── included from: ./outer.h [InCppInclude]
// CHECK:STDERR:        ├─┤ ./inner.h:[[@LINE+21]]:23
// CHECK:STDERR:        │ inline void T(int*) {}
// CHECK:STDERR:        ·             ┬ ┬───
// CHECK:STDERR:        ·             ╰────┤ candidate function not viable [CppInteropParseNote]
// CHECK:STDERR:        ·               ╰────┤ no known conversion from 'const char[2]' to 'int *' for 1st
// CHECK:STDERR:        ·                    │ argument
// CHECK:STDERR:        ·                    │ [CppInteropParseNoteReason]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ inline void CallT() { T("x"); }
// CHECK:STDERR:        ·                       ┳
// CHECK:STDERR:        ·                       ┗━━┫ error: no matching function for call to 'T'
// CHECK:STDERR:        ·                          ┃        [CppInteropParseError]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ fail_include_in_inline_cpp.carbon
// CHECK:STDERR:        │ fn T(unused x: i32) {}
// CHECK:STDERR:        ·                     ┬
// CHECK:STDERR:        ·                     ╰──┤ candidate function not viable: no known conversion from
// CHECK:STDERR:        ·                        │ 'const char[2]' to 'int' for 1st argument
// CHECK:STDERR:        ·                        │ [CppInteropParseNote]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
inline void CallT() { T("x"); }

// --- outer.h

#include "inner.h"

// --- fail_include_in_inline_cpp.carbon

library "[[@TEST_NAME]]";

import Cpp;

fn T(unused x: i32) {}

inline Cpp '''
using Carbon::T;
#include "outer.h"
''';
