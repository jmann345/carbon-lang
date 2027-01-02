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

// --- fail_element_of_local.carbon
library "[[@TEST_NAME]]";

class C { var a: i32; }
class D { var c: C; var n: i32; }

fn Make() -> C { return {.a = 1}; }

fn TupleOfLocal() -> val (C, i32) {
  var c: C = {.a = 1};
  // CHECK:STDERR:        ╭─┤ fail_element_of_local.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   return (c, 1);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: returned value refers to a local object that ends when the
  // CHECK:STDERR:        ·      ┃        function returns
  // CHECK:STDERR:        ·      ┃        [ReturnValueOfLocal]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return (c, 1);
}
fn StructOfTemporary() -> val {.c: C, .n: i32} {
  // CHECK:STDERR:        ╭─┤ fail_element_of_local.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   return {.c = Make(), .n = 1};
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: returned value refers to a local object that ends when the
  // CHECK:STDERR:        ·      ┃        function returns
  // CHECK:STDERR:        ·      ┃        [ReturnValueOfLocal]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return {.c = Make(), .n = 1};
}
fn ElementOfLetTuple(n: i32) -> val C {
  let t: (C, i32) = (Make(), n);
  // CHECK:STDERR:        ╭─┤ fail_element_of_local.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   return t.0;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: returned value refers to a local object that ends when the
  // CHECK:STDERR:        ·      ┃        function returns
  // CHECK:STDERR:        ·      ┃        [ReturnValueOfLocal]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return t.0;
}
fn ElementOfLetStruct(n: i32) -> val C {
  let s: {.c: C, .n: i32} = {.c = Make(), .n = n};
  // CHECK:STDERR:        ╭─┤ fail_element_of_local.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   return s.c;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: returned value refers to a local object that ends when the
  // CHECK:STDERR:        ·      ┃        function returns
  // CHECK:STDERR:        ·      ┃        [ReturnValueOfLocal]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return s.c;
}
fn FieldOfLetClass(n: i32) -> val C {
  let d: D = {.c = {.a = n}, .n = n};
  // CHECK:STDERR:        ╭─┤ fail_element_of_local.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   return d.c;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: returned value refers to a local object that ends when the
  // CHECK:STDERR:        ·      ┃        function returns
  // CHECK:STDERR:        ·      ┃        [ReturnValueOfLocal]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return d.c;
}
fn NestedElement(n: i32) -> val C {
  let t: ((C, i32), i32) = ((Make(), n), n);
  // CHECK:STDERR:        ╭─┤ fail_element_of_local.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   return t.0.0;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: returned value refers to a local object that ends when the
  // CHECK:STDERR:        ·      ┃        function returns
  // CHECK:STDERR:        ·      ┃        [ReturnValueOfLocal]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return t.0.0;
}
fn FieldOfElement(n: i32) -> val C {
  let t: (D, i32) = ({.c = {.a = n}, .n = n}, n);
  // CHECK:STDERR:        ╭─┤ fail_element_of_local.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   return t.0.c;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: returned value refers to a local object that ends when the
  // CHECK:STDERR:        ·      ┃        function returns
  // CHECK:STDERR:        ·      ┃        [ReturnValueOfLocal]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return t.0.c;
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

fn Make() -> C { return {.a = 1}; }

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
fn ElementOfLetOfParam(c: C, n: i32) -> val C {
  let t: (C, i32) = (c, n);
  return t.0;
}
fn OtherElementOfLet(c: C) -> val C {
  // Only the element that is returned counts.
  let t: (C, C) = (Make(), c);
  return t.1;
}
fn FieldOfParam(d: D) -> val C { return d.c; }
fn ElementOfTupleParam(t: (C, i32)) -> val C { return t.0; }
fn NestedOtherElement(c: C, n: i32) -> val C {
  let t: ((C, C), i32) = ((Make(), c), n);
  return t.0.1;
}
fn IfOtherElement(b: bool, c: C) -> val C {
  var v: C = {.a = 8};
  let t: (C, C) = if b then (v, c) else (v, c);
  return t.1;
}
fn StructNestedOther(c: C) -> val C {
  var v: C = {.a = 7};
  let s: {.x: {.l: C, .p: C}, .n: i32} = {.x = {.l = v, .p = c}, .n = 1};
  return s.x.p;
}

// --- copied_value.carbon
library "[[@TEST_NAME]]";

// The value representation of `i32` is a copy, which doesn't refer to the
// local.
fn F() -> val i32 {
  var n: i32 = 1;
  return n;
}
