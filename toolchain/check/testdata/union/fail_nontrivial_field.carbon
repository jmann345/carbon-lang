// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/union/fail_nontrivial_field.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/union/fail_nontrivial_field.carbon

// The 0.1 field rules (docs/design/unions.md, "Union fields"): every field
// must be trivially destructible and trivially copyable. All offending fields
// are reported.

// --- fail_destroy_impl_field.carbon
library "[[@TEST_NAME]]";

class Boxy {
  var n: i32;
  impl as Core.DestroyImpl {
    fn Op(unused ref self) {}
  }
}

union U {
  // CHECK:STDERR:        ╭─┤ fail_destroy_impl_field.carbon:[[@LINE+8]]:7
  // CHECK:STDERR: ->     │   var b: Boxy;
  // CHECK:STDERR:        ·       ┳━━━━━━
  // CHECK:STDERR:        ·       ┗━━┫ error: union field `b` has type `Boxy`, which is not trivially
  // CHECK:STDERR:        ·          ┃        copyable and destructible
  // CHECK:STDERR:        ·          ┃        [UnionFieldNotTriviallyCopyable]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var b: Boxy;
  var w: i32;
}

// --- fail_array_destroy_impl_field.carbon
library "[[@TEST_NAME]]";

// A destructor that the program declares for an array type counts, unlike the
// one that the prelude declares for every array.
class C { var n: i32; }

impl array(C, 2) as Core.DestroyImpl {
  fn Op(unused ref self) {}
}

union U {
  // CHECK:STDERR:        ╭─┤ fail_array_destroy_impl_field.carbon:[[@LINE+8]]:7
  // CHECK:STDERR: ->     │   var a: array(C, 2);
  // CHECK:STDERR:        ·       ┳━━━━━━━━━━━━━
  // CHECK:STDERR:        ·       ┗━━┫ error: union field `a` has type `array(C, 2)`, which is not trivially
  // CHECK:STDERR:        ·          ┃        copyable and destructible
  // CHECK:STDERR:        ·          ┃        [UnionFieldNotTriviallyCopyable]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var a: array(C, 2);
  var w: i32;
}

// --- fail_array_adapter_destroy_impl_field.carbon
library "[[@TEST_NAME]]";

class Pair {
  adapt array(i32, 2);
  impl as Core.DestroyImpl {
    fn Op(unused ref self) {}
  }
}

union U {
  // CHECK:STDERR:        ╭─┤ fail_array_adapter_destroy_impl_field.carbon:[[@LINE+8]]:7
  // CHECK:STDERR: ->     │   var p: Pair;
  // CHECK:STDERR:        ·       ┳━━━━━━
  // CHECK:STDERR:        ·       ┗━━┫ error: union field `p` has type `Pair`, which is not trivially
  // CHECK:STDERR:        ·          ┃        copyable and destructible
  // CHECK:STDERR:        ·          ┃        [UnionFieldNotTriviallyCopyable]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var p: Pair;
  var w: i32;
}

// --- fail_tuple_destroy_impl_field.carbon
library "[[@TEST_NAME]]";

class C { var n: i32; }

impl (C, C) as Core.DestroyImpl {
  fn Op(unused ref self) {}
}

union U {
  // CHECK:STDERR:        ╭─┤ fail_tuple_destroy_impl_field.carbon:[[@LINE+8]]:7
  // CHECK:STDERR: ->     │   var t: (C, C);
  // CHECK:STDERR:        ·       ┳━━━━━━━━
  // CHECK:STDERR:        ·       ┗━━┫ error: union field `t` has type `(C, C)`, which is not trivially
  // CHECK:STDERR:        ·          ┃        copyable and destructible
  // CHECK:STDERR:        ·          ┃        [UnionFieldNotTriviallyCopyable]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var t: (C, C);
  var w: i32;
}

// --- fail_choice_field.carbon
library "[[@TEST_NAME]]";

// A choice-typed field is conservatively rejected in 0.1 although the design
// permits choices whose payloads are trivial (residue "union fields of
// choice type").
choice Signal {
  Go(speed: i32),
  Stop
}

union U {
  // CHECK:STDERR:        ╭─┤ fail_choice_field.carbon:[[@LINE+8]]:7
  // CHECK:STDERR: ->     │   var s: Signal;
  // CHECK:STDERR:        ·       ┳━━━━━━━━
  // CHECK:STDERR:        ·       ┗━━┫ error: union field `s` has type `Signal`, which is not trivially
  // CHECK:STDERR:        ·          ┃        copyable and destructible
  // CHECK:STDERR:        ·          ┃        [UnionFieldNotTriviallyCopyable]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var s: Signal;
  var w: i32;
}

// --- fail_user_copy_field.carbon
library "[[@TEST_NAME]]";

// A `Core.Copy` impl declared outside package `Core` is a user-provided copy
// operation; the package is the boundary, whatever the body.
class Counted {
  var n: i32;
  impl as Core.Copy {
    fn Op(self) -> Self { return {.n = self.n + 1}; }
  }
}

union U {
  // CHECK:STDERR:        ╭─┤ fail_user_copy_field.carbon:[[@LINE+8]]:7
  // CHECK:STDERR: ->     │   var c: Counted;
  // CHECK:STDERR:        ·       ┳━━━━━━━━━
  // CHECK:STDERR:        ·       ┗━━┫ error: union field `c` has type `Counted`, which is not trivially
  // CHECK:STDERR:        ·          ┃        copyable and destructible
  // CHECK:STDERR:        ·          ┃        [UnionFieldNotTriviallyCopyable]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var c: Counted;
  var w: i32;
}

// --- fail_copy_impl_after_union.carbon
library "[[@TEST_NAME]]";

class C { var n: i32; }

// CHECK:STDERR:        ╭─┤ fail_copy_impl_after_union.carbon:[[@LINE+13]]:18
// CHECK:STDERR: ->     │ union HasC { var c: C; }
// CHECK:STDERR:        ·                  ┳━━━
// CHECK:STDERR:        ·                  ┗━━┫ error: found `impl` that would change the result of an
// CHECK:STDERR:        ·                     ┃        earlier use of `C as Copy`, which found no `impl`
// CHECK:STDERR:        ·                     ┃        [PoisonedImplLookupEmptyResult]
// CHECK:STDERR:        │
// CHECK:STDERR:        │ impl C as Core.Copy { fn Op(self) -> Self { return {.n = self.n + 1}; } }
// CHECK:STDERR:        · ──────────┬──────────
// CHECK:STDERR:        ·           ╰──┤ the use would select the `impl` here but it was not found yet
// CHECK:STDERR:        ·              │ [PoisonedImplLookupEmptyResultNoteBadImpl]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
union HasC { var c: C; }

impl C as Core.Copy { fn Op(self) -> Self { return {.n = self.n + 1}; } }

// --- fail_copy_of_specific_after_union.carbon
library "[[@TEST_NAME]]";

class Box(T: type) { var n: T; }

impl Box(i64) as Core.Copy {
  fn Op(self) -> Self { return {.n = self.n + 1}; }
}

// CHECK:STDERR:        ╭─┤ fail_copy_of_specific_after_union.carbon:[[@LINE+14]]:20
// CHECK:STDERR: ->     │ union HasBox { var c: Box(i32); }
// CHECK:STDERR:        ·                    ┳━━━━━━━━━━
// CHECK:STDERR:        ·                    ┗━━┫ error: found `impl` that would change the result of an
// CHECK:STDERR:        ·                       ┃        earlier use of `Box(i32) as Copy`, which found no
// CHECK:STDERR:        ·                       ┃        `impl`
// CHECK:STDERR:        ·                       ┃        [PoisonedImplLookupEmptyResult]
// CHECK:STDERR:        │
// CHECK:STDERR:        │ impl Box(i32) as Core.Copy {
// CHECK:STDERR:        · ──────────────┬─────────────
// CHECK:STDERR:        ·               ╰──┤ the use would select the `impl` here but it was not found yet
// CHECK:STDERR:        ·                  │ [PoisonedImplLookupEmptyResultNoteBadImpl]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
union HasBox { var c: Box(i32); }

impl Box(i32) as Core.Copy {
  fn Op(self) -> Self { return {.n = self.n + 1}; }
}

// --- fail_copy_after_union_tuple.carbon
library "[[@TEST_NAME]]";

class Absent { var n: i32; }
class Live { var n: i32; }

// Only Live has an object in the tuple.
// CHECK:STDERR:        ╭─┤ fail_copy_after_union_tuple.carbon:[[@LINE+13]]:15
// CHECK:STDERR: ->     │ union U { var pair: (array(Absent, 0), Live); }
// CHECK:STDERR:        ·               ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·               ┗━━┫ error: found `impl` that would change the result of an
// CHECK:STDERR:        ·                  ┃        earlier use of `Live as Copy`, which found no `impl`
// CHECK:STDERR:        ·                  ┃        [PoisonedImplLookupEmptyResult]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ impl Live as Core.Copy {
// CHECK:STDERR:        · ────────────┬───────────
// CHECK:STDERR:        ·             ╰──┤ the use would select the `impl` here but it was not found yet
// CHECK:STDERR:        ·                │ [PoisonedImplLookupEmptyResultNoteBadImpl]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
union U { var pair: (array(Absent, 0), Live); }

impl Absent as Core.Copy {
  fn Op(self) -> Self { return {.n = self.n + 1}; }
}
impl Live as Core.Copy {
  fn Op(self) -> Self { return {.n = self.n + 1}; }
}

// --- fail_copy_of_empty_array_after_union.carbon
library "[[@TEST_NAME]]";

class Cell { var n: i32; }
alias Row = array(Cell, 0);

union Before {
  var first: Row;
  var second: Row;
}

impl Row as Core.Copy {
  fn Op(unused self) -> Self { return (); }
}

union After {
  // CHECK:STDERR:        ╭─┤ fail_copy_of_empty_array_after_union.carbon:[[@LINE+8]]:7
  // CHECK:STDERR: ->     │   var first: Row;
  // CHECK:STDERR:        ·       ┳━━━━━━━━━
  // CHECK:STDERR:        ·       ┗━━┫ error: union field `first` has type `array(Cell, 0)`, which is not
  // CHECK:STDERR:        ·          ┃        trivially copyable and destructible
  // CHECK:STDERR:        ·          ┃        [UnionFieldNotTriviallyCopyable]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var first: Row;
  // CHECK:STDERR:        ╭─┤ fail_copy_of_empty_array_after_union.carbon:[[@LINE+21]]:7
  // CHECK:STDERR: ->     │   var second: Row;
  // CHECK:STDERR:        ·       ┳━━━━━━━━━━
  // CHECK:STDERR:        ·       ┗━━┫ error: union field `second` has type `array(Cell, 0)`, which is not
  // CHECK:STDERR:        ·          ┃        trivially copyable and destructible
  // CHECK:STDERR:        ·          ┃        [UnionFieldNotTriviallyCopyable]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_copy_of_empty_array_after_union.carbon:[[@LINE-26]]:7
  // CHECK:STDERR: ->     │   var first: Row;
  // CHECK:STDERR:        ·       ┳━━━━━━━━━
  // CHECK:STDERR:        ·       ┗━━┫ error: found `impl` that would change the result of an earlier use of
  // CHECK:STDERR:        ·          ┃        `array(Cell, 0) as Copy`, which found no `impl`
  // CHECK:STDERR:        ·          ┃        [PoisonedImplLookupEmptyResult]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ impl Row as Core.Copy {
  // CHECK:STDERR:        · ───────────┬───────────
  // CHECK:STDERR:        ·            ╰──┤ the use would select the `impl` here but it was not found yet
  // CHECK:STDERR:        ·               │ [PoisonedImplLookupEmptyResultNoteBadImpl]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var second: Row;
}

// --- fail_two_bad_fields.carbon
library "[[@TEST_NAME]]";

class Boxy {
  var n: i32;
  impl as Core.DestroyImpl {
    fn Op(unused ref self) {}
  }
}

union U {
  // CHECK:STDERR:        ╭─┤ fail_two_bad_fields.carbon:[[@LINE+8]]:7
  // CHECK:STDERR: ->     │   var b1: Boxy;
  // CHECK:STDERR:        ·       ┳━━━━━━━
  // CHECK:STDERR:        ·       ┗━━┫ error: union field `b1` has type `Boxy`, which is not trivially
  // CHECK:STDERR:        ·          ┃        copyable and destructible
  // CHECK:STDERR:        ·          ┃        [UnionFieldNotTriviallyCopyable]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var b1: Boxy;
  // CHECK:STDERR:        ╭─┤ fail_two_bad_fields.carbon:[[@LINE+8]]:7
  // CHECK:STDERR: ->     │   var b2: Boxy;
  // CHECK:STDERR:        ·       ┳━━━━━━━
  // CHECK:STDERR:        ·       ┗━━┫ error: union field `b2` has type `Boxy`, which is not trivially
  // CHECK:STDERR:        ·          ┃        copyable and destructible
  // CHECK:STDERR:        ·          ┃        [UnionFieldNotTriviallyCopyable]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var b2: Boxy;
}

// --- point.h

struct Point {
  int x;
  int y;
};

union CppU {
  int a;
  float f;
};

// --- fail_cpp_class_field.carbon
library "[[@TEST_NAME]]";

import Cpp library "point.h";

// An imported C++ class or union is conservatively rejected in 0.1: the
// predicate never assumes triviality for a C++-owned class (residue "union
// fields of imported C++ type").
union U {
  // CHECK:STDERR:        ╭─┤ fail_cpp_class_field.carbon:[[@LINE+8]]:7
  // CHECK:STDERR: ->     │   var p: Cpp.Point;
  // CHECK:STDERR:        ·       ┳━━━━━━━━━━━
  // CHECK:STDERR:        ·       ┗━━┫ error: union field `p` has type `Cpp.Point`, which is not trivially
  // CHECK:STDERR:        ·          ┃        copyable and destructible
  // CHECK:STDERR:        ·          ┃        [UnionFieldNotTriviallyCopyable]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var p: Cpp.Point;
  // CHECK:STDERR:        ╭─┤ fail_cpp_class_field.carbon:[[@LINE+8]]:7
  // CHECK:STDERR: ->     │   var u: Cpp.CppU;
  // CHECK:STDERR:        ·       ┳━━━━━━━━━━
  // CHECK:STDERR:        ·       ┗━━┫ error: union field `u` has type `Cpp.CppU`, which is not trivially
  // CHECK:STDERR:        ·          ┃        copyable and destructible
  // CHECK:STDERR:        ·          ┃        [UnionFieldNotTriviallyCopyable]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var u: Cpp.CppU;
  var w: i32;
}

// --- todo_fail_tuple_copy_impl_field.carbon
library "[[@TEST_NAME]]";

class C { var n: i32; }
impl (C, C) as Core.Copy {
  fn Op(self) -> Self {
    return ({.n = self.0.n + 1}, {.n = self.1.n + 1});
  }
}

// TODO: Reject t. Copying U as bytes skips the tuple's Copy.
union U {
  var t: (C, C);
  var n: i32;
}

// --- todo_fail_struct_copy_impl_field.carbon
library "[[@TEST_NAME]]";

class C { var n: i32; }
alias Record = {.a: C};
impl Record as Core.Copy {
  fn Op(self) -> Self { return {.a = {.n = self.a.n + 1}}; }
}

// TODO: Reject s. Copying U as bytes skips the struct's Copy.
union U {
  var s: {.a: C};
  var n: i32;
}
