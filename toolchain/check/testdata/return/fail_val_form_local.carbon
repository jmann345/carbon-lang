// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/return/fail_val_form_local.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/return/fail_val_form_local.carbon

// A `-> val` result of a class is a pointer to the object, so it can't refer to
// an object that ends when the function returns (proposal #5434, "`bound`
// parameters").

// --- todo_fail_var_param.carbon
library "[[@TEST_NAME]]";

class C { var a: i32; }

// TODO: Reject this too. A `var` parameter's storage ends when the function
// returns, but by now it looks the same as a `ref` parameter's.

fn F(var c: C) -> val C {
  return c;
}

// --- fail_member_of_local.carbon
library "[[@TEST_NAME]]";

class C { var a: i32; }
class D { var c: C; }

fn F() -> val C {
  var d: D = {.c = {.a = 1}};
  // CHECK:STDERR:        ╭─┤ fail_member_of_local.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   return d.c;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: returned value refers to a local object that ends when the
  // CHECK:STDERR:        ·      ┃        function returns
  // CHECK:STDERR:        ·      ┃        [ReturnValueOfLocal]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return d.c;
}

// --- fail_member_of_temporary.carbon
library "[[@TEST_NAME]]";

class C { var a: i32; }
class D { var c: C; }

fn MakeD() -> D { return {.c = {.a = 1}}; }

fn F() -> val C {
  // CHECK:STDERR:        ╭─┤ fail_member_of_temporary.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   return MakeD().c;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: returned value refers to a local object that ends when the
  // CHECK:STDERR:        ·      ┃        function returns
  // CHECK:STDERR:        ·      ┃        [ReturnValueOfLocal]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return MakeD().c;
}

// --- fail_let_alias.carbon
library "[[@TEST_NAME]]";

class C { var a: i32; }

// The value binding `v` refers to the local `c`.
fn F() -> val C {
  var c: C = {.a = 1};
  let v: C = c;
  // CHECK:STDERR:        ╭─┤ fail_let_alias.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   return v;
  // CHECK:STDERR:        ·   ┳━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: returned value refers to a local object that ends when the
  // CHECK:STDERR:        ·      ┃        function returns
  // CHECK:STDERR:        ·      ┃        [ReturnValueOfLocal]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return v;
}

fn LetOfLet() -> val C {
  var c: C = {.a = 1};
  let v: C = c;
  let w: C = v;
  // CHECK:STDERR:        ╭─┤ fail_let_alias.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   return w;
  // CHECK:STDERR:        ·   ┳━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: returned value refers to a local object that ends when the
  // CHECK:STDERR:        ·      ┃        function returns
  // CHECK:STDERR:        ·      ┃        [ReturnValueOfLocal]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return w;
}

fn LetOfIf(b: bool, d: C) -> val C {
  var c: C = {.a = 1};
  let v: C = if b then d else c;
  // CHECK:STDERR:        ╭─┤ fail_let_alias.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   return v;
  // CHECK:STDERR:        ·   ┳━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: returned value refers to a local object that ends when the
  // CHECK:STDERR:        ·      ┃        function returns
  // CHECK:STDERR:        ·      ┃        [ReturnValueOfLocal]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return v;
}

// --- fail_if_local.carbon
library "[[@TEST_NAME]]";

class C { var a: i32; }

// An arm refers to the local `c`.
fn F(b: bool, d: C) -> val C {
  var c: C = {.a = 1};
  // CHECK:STDERR:        ╭─┤ fail_if_local.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   return if b then d else c;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: returned value refers to a local object that ends when the
  // CHECK:STDERR:        ·      ┃        function returns
  // CHECK:STDERR:        ·      ┃        [ReturnValueOfLocal]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return if b then d else c;
}

// A `let` binding of a temporary, and nested `if` expressions.
fn MakeC() -> C { return {.a = 2}; }
fn G(b: bool, e: bool, d: C) -> val C {
  let t: C = MakeC();
  // CHECK:STDERR:        ╭─┤ fail_if_local.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   return if b then d else if e then d else t;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: returned value refers to a local object that ends when the
  // CHECK:STDERR:        ·      ┃        function returns
  // CHECK:STDERR:        ·      ┃        [ReturnValueOfLocal]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return if b then d else if e then d else t;
}

// Deeply nested `if` expressions.
fn H(b: bool, d: C) -> val C {
  var c: C = {.a = 1};
  // CHECK:STDERR:        ╭─┤ fail_if_local.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   return if b then d
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: returned value refers to a local object that ends when the
  // CHECK:STDERR:        ·      ┃        function returns
  // CHECK:STDERR:        ·      ┃        [ReturnValueOfLocal]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return if b then d
    else if b then d
    else if b then d
    else if b then d
    else if b then d
    else if b then d
    else if b then d
    else if b then d
    else if b then d
    else if b then d
    else if b then d
    else if b then d
    else if b then d
    else if b then d
    else if b then d
    else if b then d
    else if b then d
    else c;
}

// --- fail_let_in_pack_expansion.carbon
library "[[@TEST_NAME]]";

class C { var a: i32; }

// The `if` is in the function's region, and the `return` in the region of a
// pack expansion's body.
fn F(e: bool, d: C, ... each b: bool) -> val C {
  var c: C = {.a = 1};
  let v: C = if e then c else d;
  // CHECK:STDERR:        ╭─┤ fail_let_in_pack_expansion.carbon:[[@LINE+8]]:21
  // CHECK:STDERR: ->     │   ... if (each b) { return v; }
  // CHECK:STDERR:        ·                     ┳━━━━━━━━
  // CHECK:STDERR:        ·                     ┗━━┫ error: returned value refers to a local object that
  // CHECK:STDERR:        ·                        ┃        ends when the function returns
  // CHECK:STDERR:        ·                        ┃        [ReturnValueOfLocal]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  ... if (each b) { return v; }
  return d;
}

// --- fail_aggregate.carbon
library "[[@TEST_NAME]]";

class C { var a: i32; }

fn Make() -> C { return {.a = 1}; }

// The tuple or struct value is stored in the function, even when its elements
// are not.
// CHECK:STDERR:        ╭─┤ fail_aggregate.carbon:[[@LINE+9]]:41
// CHECK:STDERR: ->     │ fn TupleOfParam(c: C) -> val (C, i32) { return (c, 1); }
// CHECK:STDERR:        ·                                         ┳━━━━━━━━━━━━━
// CHECK:STDERR:        ·                                         ┗━━┫ error: returned value refers to a
// CHECK:STDERR:        ·                                            ┃        local object that ends when
// CHECK:STDERR:        ·                                            ┃        the function returns
// CHECK:STDERR:        ·                                            ┃        [ReturnValueOfLocal]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn TupleOfParam(c: C) -> val (C, i32) { return (c, 1); }
// CHECK:STDERR:        ╭─┤ fail_aggregate.carbon:[[@LINE+11]]:50
// CHECK:STDERR: ->     │ fn StructOfParam(c: C) -> val {.c: C, .n: i32} { return {.c = c, .n = 1}; }
// CHECK:STDERR:        ·                                                  ┳━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                                                  ┗━━┫ error: returned value
// CHECK:STDERR:        ·                                                     ┃        refers to a local
// CHECK:STDERR:        ·                                                     ┃        object that ends
// CHECK:STDERR:        ·                                                     ┃        when the function
// CHECK:STDERR:        ·                                                     ┃        returns
// CHECK:STDERR:        ·                                                     ┃        [ReturnValueOfLocal]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn StructOfParam(c: C) -> val {.c: C, .n: i32} { return {.c = c, .n = 1}; }
fn TupleOfLocal() -> val (C, i32) {
  var c: C = {.a = 1};
  // CHECK:STDERR:        ╭─┤ fail_aggregate.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   return (c, 1);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: returned value refers to a local object that ends when the
  // CHECK:STDERR:        ·      ┃        function returns
  // CHECK:STDERR:        ·      ┃        [ReturnValueOfLocal]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return (c, 1);
}
// CHECK:STDERR:        ╭─┤ fail_aggregate.carbon:[[@LINE+9]]:41
// CHECK:STDERR: ->     │ fn TupleOfTemporary() -> val (C, i32) { return (Make(), 1); }
// CHECK:STDERR:        ·                                         ┳━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                                         ┗━━┫ error: returned value refers to a
// CHECK:STDERR:        ·                                            ┃        local object that ends when
// CHECK:STDERR:        ·                                            ┃        the function returns
// CHECK:STDERR:        ·                                            ┃        [ReturnValueOfLocal]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn TupleOfTemporary() -> val (C, i32) { return (Make(), 1); }
fn LetOfTuple(c: C) -> val (C, i32) {
  let t: (C, i32) = (c, 1);
  // CHECK:STDERR:        ╭─┤ fail_aggregate.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   return t;
  // CHECK:STDERR:        ·   ┳━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: returned value refers to a local object that ends when the
  // CHECK:STDERR:        ·      ┃        function returns
  // CHECK:STDERR:        ·      ┃        [ReturnValueOfLocal]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return t;
}

// --- todo_fail_symbolic_type.carbon
library "[[@TEST_NAME]]";

class Box(T: type) { var n: i32; }

// TODO: Reject this. Whether the value of `Box(T)` is a pointer isn't known
// until the specific, so it isn't checked.
fn G[T: type](unused p: T*) -> val Box(T) {
  var b: Box(T) = {.n = 7};
  return b;
}

// --- outlives_call.carbon
library "[[@TEST_NAME]]";

class C { var a: i32; }
class D { var c: C; }

var g: C = {.a = 1};

fn Global() -> val C { return g; }
fn Deref(p: C*) -> val C { return *p; }
fn Param(c: C) -> val C { return c; }
fn RefParam(ref d: D) -> val C { return d.c; }
fn LetOfParam(c: C) -> val C { let v: C = c; return v; }
fn IfOfParams(b: bool, c: C, d: C) -> val C { return if b then c else d; }
fn IfOfGlobal(b: bool, d: C) -> val C { return if b then g else d; }
fn NestedIfOfParams(b: bool, e: bool, c: C, d: C) -> val C {
  return if b then (if e then c else d) else c;
}
fn TupleParam(t: (C, i32)) -> val (C, i32) { return t; }
fn IfOfTupleParams(b: bool, t: (C, i32), u: (C, i32)) -> val (C, i32) {
  return if b then t else u;
}
// A constant tuple is stored in a global.
fn ConstantTuple() -> val (i32, i32, i32, i32, i32, i32, i32, i32) {
  return (1, 2, 3, 4, 5, 6, 7, 8);
}

// --- copied_value.carbon
library "[[@TEST_NAME]]";

// The value representation of `i32` is a copy, which doesn't refer to the
// local.
fn F() -> val i32 {
  var n: i32 = 1;
  return n;
}
