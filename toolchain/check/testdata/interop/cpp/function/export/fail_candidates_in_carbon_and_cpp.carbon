// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --dump-sem-ir-ranges=only
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/function/export/fail_candidates_in_carbon_and_cpp.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/function/export/fail_candidates_in_carbon_and_cpp.carbon

// A C++ call whose candidates include an exported Carbon function and a C++
// function. Clang orders the candidate notes by source location when nothing
// else tells them apart.

// --- fail_using_arity.carbon

library "[[@TEST_NAME]]";

import Cpp;

fn F(unused a: i32, unused b: i32) {}

inline Cpp '''
using Carbon::F;
inline void F(int, int, int) {}
// CHECK:STDERR:        ╭─┤ fail_using_arity.carbon:[[@LINE+19]]:23
// CHECK:STDERR:        │ fn F(unused a: i32, unused b: i32) {}
// CHECK:STDERR:        ·                                    ┬
// CHECK:STDERR:        ·                                    ╰──┤ candidate function not viable: requires
// CHECK:STDERR:        ·                                       │ 2 arguments, but 1 was provided
// CHECK:STDERR:        ·                                       │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ inline void F(int, int, int) {}
// CHECK:STDERR:        ·             ┬ ──────┬──────
// CHECK:STDERR:        ·             ╰──────────┤ candidate function not viable [CppInteropParseNote]
// CHECK:STDERR:        ·                     ╰────┤ requires 3 arguments, but 1 was provided
// CHECK:STDERR:        ·                          │ [CppInteropParseNoteReason]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ inline void CallF() { F(1); }
// CHECK:STDERR:        ·                       ┳
// CHECK:STDERR:        ·                       ┗━━┫ error: no matching function for call to 'F'
// CHECK:STDERR:        ·                          ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
inline void CallF() { F(1); }
''';

// --- fail_using_bad_conversion.carbon

library "[[@TEST_NAME]]";

import Cpp;

fn H(unused x: i32) {}

inline Cpp '''
using Carbon::H;
inline void H(int*) {}
// CHECK:STDERR:        ╭─┤ fail_using_bad_conversion.carbon:[[@LINE+20]]:23
// CHECK:STDERR:        │ fn H(unused x: i32) {}
// CHECK:STDERR:        ·                     ┬
// CHECK:STDERR:        ·                     ╰──┤ candidate function not viable: no known conversion from
// CHECK:STDERR:        ·                        │ 'const char[2]' to 'int' for 1st argument
// CHECK:STDERR:        ·                        │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ inline void H(int*) {}
// CHECK:STDERR:        ·             ┬ ┬───
// CHECK:STDERR:        ·             ╰────┤ candidate function not viable [CppInteropParseNote]
// CHECK:STDERR:        ·               ╰────┤ no known conversion from 'const char[2]' to 'int *' for 1st
// CHECK:STDERR:        ·                    │ argument
// CHECK:STDERR:        ·                    │ [CppInteropParseNoteReason]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ inline void CallH() { H("x"); }
// CHECK:STDERR:        ·                       ┳
// CHECK:STDERR:        ·                       ┗━━┫ error: no matching function for call to 'H'
// CHECK:STDERR:        ·                          ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
inline void CallH() { H("x"); }
''';

// --- fail_using_ambiguous.carbon

library "[[@TEST_NAME]]";

import Cpp;

fn G(unused x: i64) {}

inline Cpp '''
using Carbon::G;
inline void G(int) {}
// CHECK:STDERR:        ╭─┤ fail_using_ambiguous.carbon:[[@LINE+15]]:23
// CHECK:STDERR:        │ fn G(unused x: i64) {}
// CHECK:STDERR:        ·                     ┬
// CHECK:STDERR:        ·                     ╰──┤ candidate function [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ inline void G(int) {}
// CHECK:STDERR:        ·             ┬
// CHECK:STDERR:        ·             ╰──┤ candidate function [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ inline void CallG() { G(1.0); }
// CHECK:STDERR:        ·                       ┳
// CHECK:STDERR:        ·                       ┗━━┫ error: call to 'G' is ambiguous
// CHECK:STDERR:        ·                          ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
inline void CallG() { G(1.0); }
''';

// --- fail_namespace_arity.carbon

library "[[@TEST_NAME]]";

import Cpp;

fn K(unused a: i32, unused b: i32) {}

inline Cpp '''
namespace Carbon {
inline void K(int, int, int) {}
}
// CHECK:STDERR:        ╭─┤ fail_namespace_arity.carbon:[[@LINE+19]]:23
// CHECK:STDERR:        │ fn K(unused a: i32, unused b: i32) {}
// CHECK:STDERR:        ·                                    ┬
// CHECK:STDERR:        ·                                    ╰──┤ candidate function not viable: requires
// CHECK:STDERR:        ·                                       │ 2 arguments, but 1 was provided
// CHECK:STDERR:        ·                                       │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ inline void K(int, int, int) {}
// CHECK:STDERR:        ·             ┬ ──────┬──────
// CHECK:STDERR:        ·             ╰──────────┤ candidate function not viable [CppInteropParseNote]
// CHECK:STDERR:        ·                     ╰────┤ requires 3 arguments, but 1 was provided
// CHECK:STDERR:        ·                          │ [CppInteropParseNoteReason]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ inline void CallK() { Carbon::K(1); }
// CHECK:STDERR:        ·                       ━━━━┳━━━━
// CHECK:STDERR:        ·                           ┗━━┫ error: no matching function for call to 'K'
// CHECK:STDERR:        ·                              ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
inline void CallK() { Carbon::K(1); }
''';

// --- candidates.h

inline void P(int*) {}

// --- fail_header_bad_conversion.carbon

library "[[@TEST_NAME]]";

import Cpp library "candidates.h";

fn P(unused x: i32) {}

inline Cpp '''
using Carbon::P;
// CHECK:STDERR:        ╭─┤ fail_header_bad_conversion.carbon:[[@LINE+21]]:23
// CHECK:STDERR:        │ fn P(unused x: i32) {}
// CHECK:STDERR:        ·                     ┬
// CHECK:STDERR:        ·                     ╰──┤ candidate function not viable: no known conversion from
// CHECK:STDERR:        ·                        │ 'const char[2]' to 'int' for 1st argument
// CHECK:STDERR:        ·                        │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ inline void CallP() { P("x"); }
// CHECK:STDERR:        ·                       ┳
// CHECK:STDERR:        ·                       ┗━━┫ error: no matching function for call to 'P'
// CHECK:STDERR:        ·                          ┃        [CppInteropParseError]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ ./candidates.h
// CHECK:STDERR:        │ inline void P(int*) {}
// CHECK:STDERR:        ·             ┬ ┬───
// CHECK:STDERR:        ·             ╰────┤ candidate function not viable [CppInteropParseNote]
// CHECK:STDERR:        ·               ╰────┤ no known conversion from 'const char[2]' to 'int *' for 1st
// CHECK:STDERR:        ·                    │ argument
// CHECK:STDERR:        ·                    │ [CppInteropParseNoteReason]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
inline void CallP() { P("x"); }
''';

// --- library_with_function.carbon

library "[[@TEST_NAME]]";

fn Q(unused x: i32) {}

// --- fail_imported_library_bad_conversion.carbon

library "[[@TEST_NAME]]";

import library "library_with_function";
import Cpp;

inline Cpp '''
using Carbon::Q;
inline void Q(int*) {}
// CHECK:STDERR:        ╭─┤ fail_imported_library_bad_conversion.carbon:[[@LINE+21]]:23
// CHECK:STDERR:        │ inline void Q(int*) {}
// CHECK:STDERR:        ·             ┬ ┬───
// CHECK:STDERR:        ·             ╰────┤ candidate function not viable [CppInteropParseNote]
// CHECK:STDERR:        ·               ╰────┤ no known conversion from 'const char[2]' to 'int *' for 1st
// CHECK:STDERR:        ·                    │ argument
// CHECK:STDERR:        ·                    │ [CppInteropParseNoteReason]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ inline void CallQ() { Q("x"); }
// CHECK:STDERR:        ·                       ┳
// CHECK:STDERR:        ·                       ┗━━┫ error: no matching function for call to 'Q'
// CHECK:STDERR:        ·                          ┃        [CppInteropParseError]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ library_with_function.carbon
// CHECK:STDERR:        │ fn Q(unused x: i32) {}
// CHECK:STDERR:        ·                     ┬
// CHECK:STDERR:        ·                     ╰──┤ candidate function not viable: no known conversion from
// CHECK:STDERR:        ·                        │ 'const char[2]' to 'int' for 1st argument
// CHECK:STDERR:        ·                        │ [CppInteropParseNote]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
inline void CallQ() { Q("x"); }
''';
