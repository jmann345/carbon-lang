// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/generic/template/deduce_class_args_holdout.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/generic/template/deduce_class_args_holdout.carbon

// --- checked_caller.carbon
library "[[@TEST_NAME]]";

class Holder(T: type) {
  var item: T;
}

fn Get[template T: type](h: Holder(T)) -> T {
  return h.item;
}

fn Checked[U: Core.Copy](h: Holder(U)) -> U {
  return Get(h);
}

fn Use(h: Holder(i32)) -> i32 {
  return Checked(h);
}

// --- template_caller.carbon
library "[[@TEST_NAME]]";

class Holder(T: type) {
  var item: T;
}

fn Get[template T: type](h: Holder(T)) -> T {
  return h.item;
}

fn Outer[template U: type](h: Holder(Holder(U))) -> U {
  return Get(h.item);
}

fn Use(h: Holder(Holder(i32))) -> i32 {
  return Outer(h);
}

// --- fail_error_in_param_call.carbon
library "[[@TEST_NAME]]";

class Pair(A: type, B: type) {
  var a: A;
  var b: B;
}

// CHECK:STDERR:        ╭─┤ fail_error_in_param_call.carbon:[[@LINE+7]]:39
// CHECK:STDERR: ->     │ fn First[template A: type](p: Pair(A, Undeclared)) -> A {
// CHECK:STDERR:        ·                                       ━━━┳━━━━━━
// CHECK:STDERR:        ·                                          ┗━━┫ error: name `Undeclared` not found
// CHECK:STDERR:        ·                                             ┃        [NameNotFound]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn First[template A: type](p: Pair(A, Undeclared)) -> A {
  return p.a;
}

fn Use(p: Pair(i32, bool)) -> i32 {
  return First(p);
}

// --- fail_impl_forall_facet_type_self.carbon
library "[[@TEST_NAME]]";

interface J(T: type) {}

interface K {
  fn Val() -> i32;
}

// CHECK:STDERR:        ╭─┤ fail_impl_forall_facet_type_self.carbon:[[@LINE+7]]:13
// CHECK:STDERR: ->     │ impl forall [template T: type] J(T) as K {
// CHECK:STDERR:        ·             ━━━━━━━━━┳━━━━━━━━
// CHECK:STDERR:        ·                      ┗━━┫ error: `impl` with unused generic binding
// CHECK:STDERR:        ·                         ┃        [ImplUnusedBinding]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
impl forall [template T: type] J(T) as K {
  fn Val() -> i32 { return 7; }
}

fn Use() -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_impl_forall_facet_type_self.carbon:[[@LINE+7]]:10
  // CHECK:STDERR: ->     │   return J(i32).(K.Val)();
  // CHECK:STDERR:        ·          ━━━━┳━━━━━━━━━
  // CHECK:STDERR:        ·              ┗━━┫ error: cannot convert type `J(i32)` into type implementing `K`
  // CHECK:STDERR:        ·                 ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return J(i32).(K.Val)();
}

// --- fail_impl_forall_facet_type_self_checked.carbon
library "[[@TEST_NAME]]";

interface J(T: type) {}

interface K {
  fn Val() -> i32;
}

// CHECK:STDERR:        ╭─┤ fail_impl_forall_facet_type_self_checked.carbon:[[@LINE+7]]:13
// CHECK:STDERR: ->     │ impl forall [T: type] J(T) as K {
// CHECK:STDERR:        ·             ━━━━┳━━━━
// CHECK:STDERR:        ·                 ┗━━┫ error: `impl` with unused generic binding
// CHECK:STDERR:        ·                    ┃        [ImplUnusedBinding]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
impl forall [T: type] J(T) as K {
  fn Val() -> i32 { return 7; }
}

fn Use() -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_impl_forall_facet_type_self_checked.carbon:[[@LINE+7]]:10
  // CHECK:STDERR: ->     │   return J(i32).(K.Val)();
  // CHECK:STDERR:        ·          ━━━━┳━━━━━━━━━
  // CHECK:STDERR:        ·              ┗━━┫ error: cannot convert type `J(i32)` into type implementing `K`
  // CHECK:STDERR:        ·                 ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return J(i32).(K.Val)();
}
