// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/class/export/generic_choice_payload.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/class/export/generic_choice_payload.carbon

// --- token.carbon
library "token";

var last_drop: i32 = 0;

class Token {
  adapt i32;
  impl as Core.Copy {
    fn Op(self) -> Self { return ((self as i32) + 1) as Self; }
  }
  impl as Core.DestroyImpl {
    fn Op(ref self) { last_drop = self as i32; }
  }
}

// --- fail_todo_unbounded.carbon
library "[[@TEST_NAME]]";

import library "token";
import Cpp;

// C++ can duplicate W without invoking a Carbon alternative constructor.
// CHECK:STDERR:        ╭─┤ fail_todo_unbounded.carbon:[[@LINE+9]]:1
// CHECK:STDERR: ->     │ choice Opt(T: type) { Some(value: T), None }
// CHECK:STDERR:        · ━━━━━━━━━━┳━━━━━━━━━━
// CHECK:STDERR:        · ┏━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use in C++ of a choice whose payload is not trivially copyable and destructible`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
choice Opt(T: type) { Some(value: T), None }
class W { var o: Opt(Token); }

inline Cpp '''c++
inline int Trivial() {
  return __is_trivially_constructible(Carbon::W, const Carbon::W&);
}
inline int TrivialD() { return __is_trivially_destructible(Carbon::W); }
inline int Dup(const Carbon::W& w) { Carbon::W b = w; return sizeof(b); }
''';

// --- fail_todo_checked.carbon
library "[[@TEST_NAME]]";

import library "token";
import Cpp;

// CHECK:STDERR:        ╭─┤ fail_todo_checked.carbon:[[@LINE+9]]:1
// CHECK:STDERR: ->     │ choice Opt(T: Core.Copy & Core.Destroy) { Some(value: T), None }
// CHECK:STDERR:        · ━━━━━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use in C++ of a choice whose payload is not trivially copyable and destructible`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
choice Opt(T: Core.Copy & Core.Destroy) { Some(value: T), None }
class W { var o: Opt(Token); }

inline Cpp '''c++
inline int Dup(const Carbon::W& w) { Carbon::W b = w; return sizeof(b); }
''';

// --- fail_todo_fixed.carbon
library "[[@TEST_NAME]]";

import library "token";
import Cpp;

// CHECK:STDERR:        ╭─┤ fail_todo_fixed.carbon:[[@LINE+9]]:1
// CHECK:STDERR: ->     │ choice Opt(T: type) { Some(value: Token), None }
// CHECK:STDERR:        · ━━━━━━━━━━┳━━━━━━━━━━
// CHECK:STDERR:        · ┏━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use in C++ of a choice whose payload is not trivially copyable and destructible`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
choice Opt(T: type) { Some(value: Token), None }
class W { var o: Opt(i32); }

inline Cpp '''c++
inline int Dup(const Carbon::W& w) { Carbon::W b = w; return sizeof(b); }
''';

// --- fail_todo_within_generic.carbon
library "[[@TEST_NAME]]";

import library "token";
import Cpp;

class Box(T: type) {
  choice State { Full(value: Token), Empty }
}

// Keep the nested name in Carbon. Exporting Envelope checks its payload
// recursively without needing a C++ declaration for Box(i32).State.
// CHECK:STDERR:        ╭─┤ fail_todo_within_generic.carbon:[[@LINE+9]]:1
// CHECK:STDERR: ->     │ choice Envelope { Held(value: Box(i32).State), None }
// CHECK:STDERR:        · ━━━━━━━━┳━━━━━━━━
// CHECK:STDERR:        · ┏━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use in C++ of a choice whose payload is not trivially copyable and destructible`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
choice Envelope { Held(value: Box(i32).State), None }
class W { var o: Envelope; }

inline Cpp '''c++
inline int Dup(const Carbon::W& w) { Carbon::W b = w; return sizeof(b); }
''';

// --- fail_todo_mixed.carbon
library "[[@TEST_NAME]]";

import library "token";
import Cpp;

// An unconstrained scalar in the same arm cannot hide Token's operations.
// CHECK:STDERR:        ╭─┤ fail_todo_mixed.carbon:[[@LINE+9]]:1
// CHECK:STDERR: ->     │ choice Pair(T: Core.Copy & Core.Destroy, U: type) { Both(t: T, n: U), None }
// CHECK:STDERR:        · ━━━━━━━━━━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use in C++ of a choice whose payload is not trivially copyable and destructible`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
choice Pair(T: Core.Copy & Core.Destroy, U: type) { Both(t: T, n: U), None }
class W { var o: Pair(Token, i32); }

inline Cpp '''c++
inline int Dup(const Carbon::W& w) { Carbon::W b = w; return sizeof(b); }
''';

// --- scalar.carbon
library "[[@TEST_NAME]]";

import Cpp;

choice Pair(T: Core.Copy & Core.Destroy, U: type) { Both(t: T, n: U), None }
class W { var o: Pair(i32, i32); }

inline Cpp '''c++
static_assert(sizeof(Carbon::W) > 1);
inline int Dup(const Carbon::W& w) { Carbon::W b = w; return sizeof(b); }
''';
