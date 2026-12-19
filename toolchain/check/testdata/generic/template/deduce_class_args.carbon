// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/generic/template/deduce_class_args.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/generic/template/deduce_class_args.carbon

// --- holder.carbon
library "[[@TEST_NAME]]";

class Holder(T: type) {
  var item: T;
}

//@dump-sem-ir-begin
fn GetTemplate[template T: type](h: Holder(T)) -> T {
  return h.item;
}
//@dump-sem-ir-end

fn Use(h: Holder(i32)) -> i32 {
  return GetTemplate(h);
}

// --- holder_copy_constraint.carbon
library "[[@TEST_NAME]]";

class Holder(T: Core.Copy) {
  var item: T;
}

fn Get[template T: type](h: Holder(T)) -> T {
  return h.item;
}

fn Use(h: Holder(i32)) -> i32 {
  return Get(h);
}

// --- holder_pointer.carbon
library "[[@TEST_NAME]]";

class Holder(T: type) {
  var item: T;
}

fn Get[template T: type](h: Holder(T)*) -> T {
  return h->item;
}

fn Use(h: Holder(i32)*) -> i32 {
  return Get(h);
}

// --- vec_value_param.carbon
library "[[@TEST_NAME]]";

class Vec(template N: i32) {
  var a: i32;
}

fn Size[template N: i32](unused v: Vec(N)) -> i32 {
  return N;
}

fn Use(v: Vec(3)) -> i32 {
  return Size(v);
}

// --- template_class_type.carbon
library "[[@TEST_NAME]]";

class Holder(template T: type) {
  var item: T;
}

fn Get[template T: type](h: Holder(T)) -> T {
  return h.item;
}

fn Use(h: Holder(i32)) -> i32 {
  return Get(h);
}

// --- class_argument_expression.carbon
library "[[@TEST_NAME]]";

class Vec(N: i32) {
  var tag: i32;
}

fn Size(template N: i32, v: Vec(N + 1)) -> i32 {
  return N + v.tag;
}

fn Use(v: Vec(4)) -> i32 {
  return Size(3, v);
}

// --- class_argument_return_type.carbon
library "[[@TEST_NAME]]";

class Vec(N: i32) {
  var tag: i32;
}

fn Make(template M: Core.IntLiteral) -> Vec(M) {
  return {.tag = 1};
}

fn Use() -> Vec(3) {
  return Make(3);
}

// --- class_template_literal_with_dependent_array_bound.carbon
library "[[@TEST_NAME]]";

class Arr(template N: i32) {
  var a: array(i32, N);
  var n: i32;
}

fn Make(template N: i32, x: i32) -> i32 {
  var c: Arr(N) = {.a = (x, 2, 3), .n = N};
  return c.n;
}

fn Use() -> i32 {
  return Make(3, 1);
}

// --- class_template_return_with_dependent_array_bound.carbon
library "[[@TEST_NAME]]";

class Arr(template N: i32) {
  var a: array(i32, N);
  var n: i32;
}

fn Make(template N: i32) -> Arr(N) {
  return {.a = (4, 5, 6), .n = N};
}

fn Use() -> Arr(3) {
  return Make(3);
}

// --- fail_class_template_literal_with_dependent_array_bound_count_on_instantiation.carbon
library "[[@TEST_NAME]]";

class Arr(template N: i32) {
  var a: array(i32, N);
  var n: i32;
}

fn Make(template N: i32) -> i32 {
  var c: Arr(N) = {.a = (1, 2), .n = N};
  return c.n;
}

fn Use() -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_class_template_literal_with_dependent_array_bound_count_on_instantiation.carbon:[[@LINE+13]]:10
  // CHECK:STDERR:        │   var c: Arr(N) = {.a = (1, 2), .n = N};
  // CHECK:STDERR:        ·                         ┬─────
  // CHECK:STDERR:        ·                         ╰──┤ cannot initialize array of 3 elements from 2
  // CHECK:STDERR:        ·                            │ initializers
  // CHECK:STDERR:        ·                            │ [ArrayInitFromLiteralArgCountMismatch]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return Make(3);
  // CHECK:STDERR:        ·          ━━┳━
  // CHECK:STDERR:        ·            ┗━━┫ error: unable to monomorphize specific `Make(3)`
  // CHECK:STDERR:        ·               ┃        [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Make(3);
}

// --- todo_fail_class_template_literal_with_dependent_array_bound_unknown_field.carbon
library "[[@TEST_NAME]]";
// TODO: since TP-2 (W-374) `Arr(N)` is a deferred `call_action`, so the
// literal's unknown field is diagnosed only on instantiation, which this
// split never makes (fork work item W-398).

class Arr(template N: i32) {
  var a: array(i32, N);
  var n: i32;
}

fn Make(template N: i32) -> i32 {
  var c: Arr(N) = {.a = (1, 2, 3), .m = N};
  return c.n;
}

// --- class_template_literal_with_associated_field_default_on_instantiation.carbon
library "[[@TEST_NAME]]";

interface HasItem {
  let Item: type;
}

class Holder {
  impl as HasItem where .Item = i32 {}
}

class Box(template T: HasItem) {
  var item: T.Item;
  var n: i32 = 5;
}

fn Make[template T: HasItem](unused x: T) -> i32 {
  var b: Box(T) = {.item = 4};
  return b.n;
}

fn Use(h: Holder) -> i32 {
  return Make(h);
}

// --- class_template_value_with_associated_field_default_on_instantiation.carbon
library "[[@TEST_NAME]]";

interface HasItem {
  let Item: type;
}

class Holder {
  impl as HasItem where .Item = i32 {}
}

class Box(template T: HasItem) {
  var item: T.Item;
  var n: i32 = 5;
}

fn Make[template T: HasItem](unused x: T) -> i32 {
  let b: Box(T) = {.item = 4};
  return b.n;
}

fn Use(h: Holder) -> i32 {
  return Make(h);
}

// --- class_template_literal_with_produced_field_default_on_instantiation.carbon
library "[[@TEST_NAME]]";

class D(template N: i32) {
  var a: i32;
  var k: i32 = N + 1;
}

fn Make(template N: i32) -> i32 {
  var d: D(N) = {.a = 4};
  return d.a + d.k;
}

fn Use() -> i32 {
  return Make(3);
}

// --- class_template_value_with_produced_field_default_on_instantiation.carbon
library "[[@TEST_NAME]]";

class D(template N: i32) {
  var a: i32;
  var k: i32 = N + 1;
}

fn Make(template N: i32) -> i32 {
  let d: D(N) = {.a = 4};
  return d.a + d.k;
}

fn Use() -> i32 {
  return Make(3);
}

// --- class_template_concrete_value_with_produced_field_default.carbon
library "[[@TEST_NAME]]";

class D(template N: i32) {
  var a: i32;
  var k: i32 = N + 1;
}

fn Make(template N: i32) -> i32 {
  let d: D(3) = {.a = N};
  return d.a + d.k;
}

fn Use() -> i32 {
  return Make(5);
}

// --- class_template_value_with_parameter_field_default.carbon
library "[[@TEST_NAME]]";

class D(template N: i32) {
  var a: i32;
  var k: i32 = N;
}

fn Make(template N: i32) -> i32 {
  let d: D(N) = {.a = 4};
  return d.a + d.k;
}

fn Use() -> i32 {
  return Make(3);
}

// --- class_template_literal_with_type_parameter_field_default_on_instantiation.carbon
library "[[@TEST_NAME]]";

class D(template T: type) {
  var a: i32;
  var k: T = 7;
}

fn Make(template T: type) -> i32 {
  var d: D(T) = {.a = 4};
  return d.a + d.k;
}

fn Use() -> i32 {
  return Make(i32);
}

// --- class_template_value_with_type_parameter_field_default_on_instantiation.carbon
library "[[@TEST_NAME]]";

class D(template T: type) {
  var a: i32;
  var k: T = 7;
}

fn Make(template T: type) -> i32 {
  let d: D(T) = {.a = 4};
  return d.a + d.k;
}

fn Use() -> i32 {
  return Make(i32);
}

// --- class_template_method_literal_with_produced_field_default.carbon
library "[[@TEST_NAME]]";

class D(template N: i32) {
  var a: i32;
  var k: i32 = N + 1;

  fn Make() -> Self {
    return {.a = 4};
  }
}

fn Use() -> i32 {
  var d: D(3) = D(3).Make();
  return d.a + d.k;
}

// --- fail_checked_generic_calls_template_with_class_template_literal.carbon
library "[[@TEST_NAME]]";

class D(template N: i32) {
  var a: i32;
  var k: i32 = N + 1;
}

fn Make(template N: i32) -> i32 {
  var d: D(N) = {.a = 4};
  return d.a + d.k;
}

fn H(generic M: i32) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_checked_generic_calls_template_with_class_template_literal.carbon:[[@LINE+12]]:10
  // CHECK:STDERR:        │   var k: i32 = N + 1;
  // CHECK:STDERR:        ·                ──┬──
  // CHECK:STDERR:        ·                  ╰──┤ value of type `<bound method>` is not callable
  // CHECK:STDERR:        ·                     │ [CallToNonCallable]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return Make(M);
  // CHECK:STDERR:        ·          ━━┳━
  // CHECK:STDERR:        ·            ┗━━┫ error: unable to monomorphize specific `Make(M)`
  // CHECK:STDERR:        ·               ┃        [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Make(M);
}

// --- fail_checked_generic_calls_template_with_class_template_value.carbon
library "[[@TEST_NAME]]";

class D(template N: i32) {
  var a: i32;
  var k: i32 = N + 1;
}

fn Make(template N: i32) -> i32 {
  let d: D(N) = {.a = 4};
  return d.a + d.k;
}

fn H(generic M: i32) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_checked_generic_calls_template_with_class_template_value.carbon:[[@LINE+12]]:10
  // CHECK:STDERR:        │   var k: i32 = N + 1;
  // CHECK:STDERR:        ·                ──┬──
  // CHECK:STDERR:        ·                  ╰──┤ value of type `<bound method>` is not callable
  // CHECK:STDERR:        ·                     │ [CallToNonCallable]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return Make(M);
  // CHECK:STDERR:        ·          ━━┳━
  // CHECK:STDERR:        ·            ┗━━┫ error: unable to monomorphize specific `Make(M)`
  // CHECK:STDERR:        ·               ┃        [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Make(M);
}

// --- fail_checked_generic_calls_template_with_class_template_runtime_literal.carbon
library "[[@TEST_NAME]]";

class D(template N: i32) {
  var a: i32;
  var k: i32 = N + 1;
}

fn Make(template N: i32, x: i32) -> i32 {
  var d: D(N) = {.a = x};
  return d.a + d.k;
}

fn H(generic M: i32, x: i32) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_checked_generic_calls_template_with_class_template_runtime_literal.carbon:[[@LINE+12]]:10
  // CHECK:STDERR:        │   var k: i32 = N + 1;
  // CHECK:STDERR:        ·                ──┬──
  // CHECK:STDERR:        ·                  ╰──┤ value of type `<bound method>` is not callable
  // CHECK:STDERR:        ·                     │ [CallToNonCallable]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return Make(M, x);
  // CHECK:STDERR:        ·          ━━┳━
  // CHECK:STDERR:        ·            ┗━━┫ error: unable to monomorphize specific `Make(M)`
  // CHECK:STDERR:        ·               ┃        [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Make(M, x);
}

// --- class_template_field_of_where_alias.carbon
library "[[@TEST_NAME]]";

interface HasItem {
  let Item: type;
}

class Holder {
  impl as HasItem where .Item = i32 {}
}

class Tag(U: type) {
  var x: i32;
}

class D(template T: HasItem) {
  alias FT = HasItem where .Item = T.Item;
  var c: Tag({.a: FT});
  var k: i32;
}

fn G() -> i32 {
  var d: D(Holder) = {.c = {.x = 1}, .k = 2};
  return d.c.x + d.k;
}

// --- impl_forall_formed_self.carbon
library "[[@TEST_NAME]]";

class Box(T: type) {
  var item: T;
}

interface I {
  fn Val(self) -> i32;
}

impl forall [template T: type] Box(T) as I {
  // CHECK:STDERR:        ╭─┤ impl_forall_formed_self.carbon:[[@LINE+6]]:10
  // CHECK:STDERR: ->     │   fn Val(self) -> i32 { return 11; }
  // CHECK:STDERR:        ·          ━━┳━
  // CHECK:STDERR:        ·            ┗━━┫ warning: binding `self` unused [UnusedBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn Val(self) -> i32 { return 11; }
}

fn Use(h: Box(i32)) -> i32 {
  return h.(I.Val)();
}

// --- two_params.carbon
library "[[@TEST_NAME]]";

class Pair(A: type, B: type) {
  var a: A;
  var b: B;
}

fn Second[template A: type, template B: type](p: Pair(A, B)) -> B {
  return p.b;
}

fn Use(p: Pair(bool, i32)) -> i32 {
  return Second(p);
}

// --- nested.carbon
library "[[@TEST_NAME]]";

class Holder(T: type) {
  var item: T;
}

fn Inner[template T: type](h: Holder(Holder(T))) -> T {
  return h.item.item;
}

fn Use(h: Holder(Holder(i32))) -> i32 {
  return Inner(h);
}

// --- mixed_checked_template.carbon
library "[[@TEST_NAME]]";

class Pair(A: type, B: type) {
  var a: A;
  var b: B;
}

fn First[A: Core.Copy, template B: type](p: Pair(A, B)) -> A {
  return p.a;
}

fn Use(p: Pair(i32, bool)) -> i32 {
  return First(p);
}

// --- fail_other_class.carbon
library "[[@TEST_NAME]]";

class Holder(T: type) {
  var item: T;
}

class Other(T: type) {
  var item: T;
}

fn Get[template T: type](h: Holder(T)) -> T {
  return h.item;
}

fn Use(o: Other(i32)) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_other_class.carbon:[[@LINE+12]]:10
  // CHECK:STDERR:        │ fn Get[template T: type](h: Holder(T)) -> T {
  // CHECK:STDERR:        · ──────────────────────┬──────────────────────
  // CHECK:STDERR:        ·                       ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·                          │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return Get(o);
  // CHECK:STDERR:        ·          ━━━┳━━
  // CHECK:STDERR:        ·             ┗━━┫ error: cannot deduce value for generic parameter `T`
  // CHECK:STDERR:        ·                ┃        [DeductionIncomplete]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Get(o);
}

// --- fail_conflict.carbon
library "[[@TEST_NAME]]";

class Holder(T: type) {
  var item: T;
}

fn Both[template T: type](a: Holder(T), unused b: Holder(T)) -> T {
  return a.item;
}

fn Use(a: Holder(i32), b: Holder(bool)) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_conflict.carbon:[[@LINE+12]]:10
  // CHECK:STDERR:        │ fn Both[template T: type](a: Holder(T), unused b: Holder(T)) -> T {
  // CHECK:STDERR:        · ─────────────────────────┬─────────────────────────────────────────
  // CHECK:STDERR:        ·                          ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·                             │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return Both(a, b);
  // CHECK:STDERR:        ·          ━┳━━━━━━━━
  // CHECK:STDERR:        ·           ┗━━┫ error: inconsistent deductions for value of generic parameter `T`
  // CHECK:STDERR:        ·              ┃        [DeductionInconsistent]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Both(a, b);
}

// --- fail_non_class_arg.carbon
library "[[@TEST_NAME]]";

class Holder(T: type) {
  var item: T;
}

fn Get[template T: type](h: Holder(T)) -> T {
  return h.item;
}

fn Use() -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_non_class_arg.carbon:[[@LINE+12]]:10
  // CHECK:STDERR:        │ fn Get[template T: type](h: Holder(T)) -> T {
  // CHECK:STDERR:        · ──────────────────────┬──────────────────────
  // CHECK:STDERR:        ·                       ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·                          │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return Get(1);
  // CHECK:STDERR:        ·          ━━━┳━━
  // CHECK:STDERR:        ·             ┗━━┫ error: cannot deduce value for generic parameter `T`
  // CHECK:STDERR:        ·                ┃        [DeductionIncomplete]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Get(1);
}

// --- nested_in_generic_class.carbon
library "[[@TEST_NAME]]";

class Outer(U: type) {
  class Inner(T: type) {
    var item: T;
  }
}

fn Get[template T: type](h: Outer(bool).Inner(T)) -> T {
  return h.item;
}

fn Use(h: Outer(bool).Inner(i32)) -> i32 {
  return Get(h);
}

// --- fail_nested_in_generic_class_wrong_outer.carbon
library "[[@TEST_NAME]]";

class Outer(U: type) {
  class Inner(T: type) {
    var item: T;
  }
}

fn Get[template T: type](h: Outer(bool).Inner(T)) -> T {
  return h.item;
}

fn Use(h: Outer(i32).Inner(i32)) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_nested_in_generic_class_wrong_outer.carbon:[[@LINE+16]]:14
  // CHECK:STDERR:        │ fn Get[template T: type](h: Outer(bool).Inner(T)) -> T {
  // CHECK:STDERR:        ·                          ───────────┬───────────
  // CHECK:STDERR:        ·                                     ╰──┤ initializing function parameter
  // CHECK:STDERR:        ·                                        │ [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return Get(h);
  // CHECK:STDERR:        ·              ┳
  // CHECK:STDERR:        ·              ┗━━┫ error: cannot implicitly convert expression of type
  // CHECK:STDERR:        ·              │  ┃        `Inner(i32)` to `Inner(i32)`
  // CHECK:STDERR:        ·              │  ┃        [ConversionFailure]
  // CHECK:STDERR:        ·              ╰────┤ type `Inner(i32)` does not implement interface
  // CHECK:STDERR:        ·                   │ `Core.ImplicitAs(Inner(i32))`
  // CHECK:STDERR:        ·                   │ [MissingImplInMemberAccessInContext]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Get(h);
}

// --- template_class_pointer.carbon
library "[[@TEST_NAME]]";

class TBox(template T: type) {
  var item: T;
}

fn Get[template T: type](h: TBox(T)*) -> T {
  return h->item;
}

fn Use(h: TBox(i32)*) -> i32 {
  return Get(h);
}

// --- core_int.carbon
library "[[@TEST_NAME]]";

fn Bits[template N: Core.IntLiteral](unused x: Core.Int(N)) -> i32 {
  return 1;
}

fn Use(x: i32) -> i32 {
  return Bits(x);
}

// --- fail_nested_in_generic_class_wrong_outer_checked.carbon
library "[[@TEST_NAME]]";

class Outer(U: type) {
  class Inner(T: type) {
    var item: T;
  }
}

fn Get[T: Core.Copy](h: Outer(bool).Inner(T)) -> T {
  return h.item;
}

fn Use(h: Outer(i32).Inner(i32)) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_nested_in_generic_class_wrong_outer_checked.carbon:[[@LINE+16]]:14
  // CHECK:STDERR:        │ fn Get[T: Core.Copy](h: Outer(bool).Inner(T)) -> T {
  // CHECK:STDERR:        ·                      ───────────┬───────────
  // CHECK:STDERR:        ·                                 ╰──┤ initializing function parameter
  // CHECK:STDERR:        ·                                    │ [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return Get(h);
  // CHECK:STDERR:        ·              ┳
  // CHECK:STDERR:        ·              ┗━━┫ error: cannot implicitly convert expression of type
  // CHECK:STDERR:        ·              │  ┃        `Inner(i32)` to `Inner(i32)`
  // CHECK:STDERR:        ·              │  ┃        [ConversionFailure]
  // CHECK:STDERR:        ·              ╰────┤ type `Inner(i32)` does not implement interface
  // CHECK:STDERR:        ·                   │ `Core.ImplicitAs(Inner(i32))`
  // CHECK:STDERR:        ·                   │ [MissingImplInMemberAccessInContext]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Get(h);
}

// --- fail_class_param_type_differs.carbon
library "[[@TEST_NAME]]";

class V(N: i64) {}

fn Template[template M: i32](unused v: V(M)) -> i32 {
  return M;
}

fn Use(v: V(5)) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_class_param_type_differs.carbon:[[@LINE+14]]:10
  // CHECK:STDERR:        │ fn Template[template M: i32](unused v: V(M)) -> i32 {
  // CHECK:STDERR:        · ─────────────────────────┬───────────────────────────
  // CHECK:STDERR:        ·                          ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·                             │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return Template(v);
  // CHECK:STDERR:        ·          ┳━━━━━━━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: cannot implicitly convert expression of type `i64` to `i32`
  // CHECK:STDERR:        ·          │  ┃        [ConversionFailure]
  // CHECK:STDERR:        ·          ╰────┤ type `i64` does not implement interface `Core.ImplicitAs(i32)`
  // CHECK:STDERR:        ·               │ [MissingImplInMemberAccessInContext]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Template(v);
}

// --- fail_class_param_type_differs_checked.carbon
library "[[@TEST_NAME]]";

class V(N: i64) {}

// CHECK:STDERR:        ╭─┤ fail_class_param_type_differs_checked.carbon:[[@LINE+13]]:30
// CHECK:STDERR:        │ class V(N: i64) {}
// CHECK:STDERR:        ·         ───┬──
// CHECK:STDERR:        ·            ╰──┤ initializing generic parameter `N` declared here
// CHECK:STDERR:        ·               │ [InitializingGenericParam]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn Checked[M: i32](unused v: V(M)) -> i32 {
// CHECK:STDERR:        ·                              ┳━━━
// CHECK:STDERR:        ·                              ┗━━┫ error: argument for generic parameter is not a
// CHECK:STDERR:        ·                                 ┃        compile-time constant
// CHECK:STDERR:        ·                                 ┃        [CompTimeArgumentNotConstant]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Checked[M: i32](unused v: V(M)) -> i32 {
  return M;
}

fn Use(v: V(5)) -> i32 {
  return Checked(v);
}

// --- imported_holder_lib.carbon
library "[[@TEST_NAME]]";

class Holder(T: type) {
  var item: T;
}

// --- imported_holder.carbon
library "[[@TEST_NAME]]";

import library "imported_holder_lib";

fn Get[template T: type](h: Holder(T)) -> T {
  return h.item;
}

fn Use(h: Holder(i32)) -> i32 {
  return Get(h);
}

// --- fail_error_class_arg.carbon
library "[[@TEST_NAME]]";

class Holder(T: type) {
  var item: T;
}

fn Get[template T: type](h: Holder(T)) -> T {
  return h.item;
}

// CHECK:STDERR:        ╭─┤ fail_error_class_arg.carbon:[[@LINE+6]]:18
// CHECK:STDERR: ->     │ fn Use(h: Holder(Undeclared)) {
// CHECK:STDERR:        ·                  ━━━━━┳━━━━
// CHECK:STDERR:        ·                       ┗━━┫ error: name `Undeclared` not found [NameNotFound]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Use(h: Holder(Undeclared)) {
  Get(h);
}

// CHECK:STDOUT: --- holder.carbon = $holder
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.9a5: type = pattern_type type [concrete]
// CHECK:STDOUT:   %Holder.type: type = parameterized_class_name_type @Holder [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Holder.generic: %Holder.type = struct_value () [concrete]
// CHECK:STDOUT:   %T.patt.3a0592.2: %pattern_type.9a5 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.67db0b.2: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %.ae7: type = type_of_inst @GetTemplate.%.loc8_45.1 [template]
// CHECK:STDOUT:   %.eb8: %.ae7 = splice_inst @GetTemplate.%.loc8_45.1 [template]
// CHECK:STDOUT:   %.5372ba.1: type = splice_inst @GetTemplate.%.loc8_45.4 [template]
// CHECK:STDOUT:   %pattern_type.fcb8f3.1: type = pattern_type %.5372ba.1 [template]
// CHECK:STDOUT:   %h.param_patt.e4c369.1: %pattern_type.fcb8f3.1 = value_param_pattern [template]
// CHECK:STDOUT:   %h.patt.d66407.1: %pattern_type.fcb8f3.1 = wrapper_binding_pattern h, %h.param_patt.e4c369.1 [template]
// CHECK:STDOUT:   %.184: Core.Form = init_form %T.67db0b.2 [template]
// CHECK:STDOUT:   %pattern_type.51d1c4.2: type = pattern_type %T.67db0b.2 [template]
// CHECK:STDOUT:   %return.param_patt.41d: %pattern_type.51d1c4.2 = out_param_pattern [template]
// CHECK:STDOUT:   %return.patt.b39: %pattern_type.51d1c4.2 = return_slot_pattern %return.param_patt.41d, %T.67db0b.2 [template]
// CHECK:STDOUT:   %.eb7: <instruction> = call_action (%Holder.generic, %T.67db0b.2), false [template]
// CHECK:STDOUT:   %.d20: type = type_of_inst %.eb7 [template]
// CHECK:STDOUT:   %.646: %.d20 = splice_inst %.eb7 [template]
// CHECK:STDOUT:   %.c8c: <instruction> = convert_to_value_action %.646, type [template]
// CHECK:STDOUT:   %.5372ba.2: type = splice_inst %.c8c [template]
// CHECK:STDOUT:   %pattern_type.fcb8f3.2: type = pattern_type %.5372ba.2 [template]
// CHECK:STDOUT:   %h.param_patt.e4c369.2: %pattern_type.fcb8f3.2 = value_param_pattern [template]
// CHECK:STDOUT:   %h.patt.d66407.2: %pattern_type.fcb8f3.2 = wrapper_binding_pattern h, %h.param_patt.e4c369.2 [template]
// CHECK:STDOUT:   %GetTemplate.type: type = fn_type @GetTemplate [concrete]
// CHECK:STDOUT:   %GetTemplate: %GetTemplate.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.cb0: <witness> = require_complete_type %.5372ba.1 [template]
// CHECK:STDOUT:   %require_complete.9443dd.2: <witness> = require_complete_type %T.67db0b.2 [template]
// CHECK:STDOUT:   %.1d9: type = type_of_inst @GetTemplate.%.loc9_11.3 [template]
// CHECK:STDOUT:   %.1f3: %.1d9 = splice_inst @GetTemplate.%.loc9_11.3 [template]
// CHECK:STDOUT:   %tuple.type.f7a: type = tuple_type (<instruction>) [concrete]
// CHECK:STDOUT:   %.38e: %T.67db0b.2 = splice_inst @GetTemplate.%tuple.elem0 [template]
// CHECK:STDOUT:   %.e84: %empty_tuple.type = splice_inst @GetTemplate.%.loc9_16.5 [template]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Holder.514f8a.1: type = class_type @Holder, @Holder(%i32) [concrete]
// CHECK:STDOUT:   %pattern_type.e46: type = pattern_type %Holder.514f8a.1 [concrete]
// CHECK:STDOUT:   %h.param_patt.2b4: %pattern_type.e46 = value_param_pattern [concrete]
// CHECK:STDOUT:   %h.patt.88d: %pattern_type.e46 = wrapper_binding_pattern h, %h.param_patt.2b4 [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %Holder.elem.f8e: type = unbound_element_type %Holder.514f8a.1, %i32 [concrete]
// CHECK:STDOUT:   %struct_type.item.5ba: type = struct_type {.item: %i32} [concrete]
// CHECK:STDOUT:   %complete_type.9f8: <witness> = complete_type_witness %struct_type.item.5ba [concrete]
// CHECK:STDOUT:   %inst.class_type: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %Holder.514f8a.2: type = class_type @Holder, @Holder(%i32) [concrete = %Holder.514f8a.1]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.b82: type = splice_block %Holder.514f8a.1 [concrete = %Holder.514f8a.1] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.10e: %i32 = splice_block %.368 {
// CHECK:STDOUT:       %.16b: %Holder.514f8a.1 = specific_inst @GetTemplate.%h.ref, @GetTemplate(%i32)
// CHECK:STDOUT:       %item.ref: %Holder.elem.f8e = name_ref item, @Holder.%field_decl [concrete = @Holder.%field_decl]
// CHECK:STDOUT:       %.cba: ref %i32 = class_element_access %.16b, element0
// CHECK:STDOUT:       %.368: %i32 = acquire_value %.cba
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.a1d: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.3c1: %Int.as.Copy.impl.Op.type.a1d = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.8af: <witness> = impl_witness imports.%Copy.impl_witness_table.f44, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %i32, (%Copy.impl_witness.8af) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.f76: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [concrete]
// CHECK:STDOUT:   %.2b9: type = fn_type_with_self_type %Copy.WithSelf.Op.type.f76, %Copy.facet [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.648: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.cae: %Int.as.Copy.impl.Op.type.648 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.cae, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.0fb: init %i32 = splice_block %Int.as.Copy.impl.Op.call {
// CHECK:STDOUT:       %impl.elem0.5a8: %.2b9 = impl_witness_access %Copy.impl_witness.8af, element0 [concrete = %Int.as.Copy.impl.Op.cae]
// CHECK:STDOUT:       %bound_method.99a: <bound method> = bound_method %.10e, %impl.elem0.5a8
// CHECK:STDOUT:       %specific_fn: <specific function> = specific_function %impl.elem0.5a8, @Int.as.Copy.impl.Op(%int_32) [concrete = %Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:       %bound_method.e03: <bound method> = bound_method %.10e, %specific_fn
// CHECK:STDOUT:       %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.e03(%.10e)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %tuple.242: %tuple.type.f7a = tuple_value (%inst.splice_block.426619.3) [concrete]
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.72f: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.a1d) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.3c1)]
// CHECK:STDOUT:   %Copy.impl_witness_table.f44 = impl_witness_table (%Core.import_ref.72f), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %GetTemplate.decl: %GetTemplate.type = fn_decl @GetTemplate [concrete = constants.%GetTemplate] {
// CHECK:STDOUT:     %T.patt.loc8_26.1: %pattern_type.9a5 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc8_26.2 (constants.%T.patt.3a0592.2)]
// CHECK:STDOUT:     %h.param_patt.loc8_35.1: @GetTemplate.%pattern_type.loc8_35 (%pattern_type.fcb8f3.1) = value_param_pattern [template = %h.param_patt.loc8_35.2 (constants.%h.param_patt.e4c369.1)]
// CHECK:STDOUT:     %h.patt.loc8_35.1: @GetTemplate.%pattern_type.loc8_35 (%pattern_type.fcb8f3.1) = wrapper_binding_pattern h, %h.param_patt.loc8_35.1 [template = %h.patt.loc8_35.2 (constants.%h.patt.d66407.1)]
// CHECK:STDOUT:     %return.param_patt.loc8_51.1: @GetTemplate.%pattern_type.loc8_51 (%pattern_type.51d1c4.2) = out_param_pattern [template = %return.param_patt.loc8_51.2 (constants.%return.param_patt.41d)]
// CHECK:STDOUT:     %return.patt.loc8_48.1: @GetTemplate.%pattern_type.loc8_51 (%pattern_type.51d1c4.2) = return_slot_pattern %return.param_patt.loc8_51.1, %T.ref.loc8_51 [template = %return.patt.loc8_48.2 (constants.%return.patt.b39)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %T.ref.loc8_51: type = name_ref T, %T.loc8_26.2 [template = %T.loc8_26.1 (constants.%T.67db0b.2)]
// CHECK:STDOUT:     %.loc8_51.2: Core.Form = init_form %T.ref.loc8_51 [template = %.loc8_51.1 (constants.%.184)]
// CHECK:STDOUT:     %.loc8_28.1: type = splice_block %.loc8_28.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc8_28.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc8_26.2: type = symbolic_binding T, 0, template [template = %T.loc8_26.1 (constants.%T.67db0b.2)]
// CHECK:STDOUT:     %h.param: @GetTemplate.%.loc8_45.5 (%.5372ba.1) = value_param call_param0
// CHECK:STDOUT:     %.loc8_45.6: type = splice_block %.loc8_45.9 [template = %.loc8_45.5 (constants.%.5372ba.1)] {
// CHECK:STDOUT:       %Holder.ref: %Holder.type = name_ref Holder, file.%Holder.decl [concrete = constants.%Holder.generic]
// CHECK:STDOUT:       %T.ref.loc8_44: type = name_ref T, %T.loc8_26.2 [template = %T.loc8_26.1 (constants.%T.67db0b.2)]
// CHECK:STDOUT:       %.loc8_45.7: type = type_of_inst %.loc8_45.1 [template = %.loc8_45.2 (constants.%.ae7)]
// CHECK:STDOUT:       %.loc8_45.8: @GetTemplate.%.loc8_45.2 (%.ae7) = splice_inst %.loc8_45.1 [template = %.loc8_45.3 (constants.%.eb8)]
// CHECK:STDOUT:       %.loc8_45.9: type = splice_inst %.loc8_45.4 [template = %.loc8_45.5 (constants.%.5372ba.1)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %h: @GetTemplate.%.loc8_45.5 (%.5372ba.1) = wrapper_binding h, %h.param
// CHECK:STDOUT:     %return.param: ref @GetTemplate.%T.loc8_26.1 (%T.67db0b.2) = out_param call_param1
// CHECK:STDOUT:     %return: ref @GetTemplate.%T.loc8_26.1 (%T.67db0b.2) = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @GetTemplate(%T.loc8_26.2: type) {
// CHECK:STDOUT:   %T.patt.loc8_26.2: %pattern_type.9a5 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc8_26.2 (constants.%T.patt.3a0592.2)]
// CHECK:STDOUT:   %T.loc8_26.1: type = symbolic_binding T, 0, template [template = %T.loc8_26.1 (constants.%T.67db0b.2)]
// CHECK:STDOUT:   %.loc8_45.1: <instruction> = call_action (%Holder.ref, %T.ref.loc8_44), false [template]
// CHECK:STDOUT:   %.loc8_45.2: type = type_of_inst %.loc8_45.1 [template = %.loc8_45.2 (constants.%.ae7)]
// CHECK:STDOUT:   %.loc8_45.3: @GetTemplate.%.loc8_45.2 (%.ae7) = splice_inst %.loc8_45.1 [template = %.loc8_45.3 (constants.%.eb8)]
// CHECK:STDOUT:   %.loc8_45.4: <instruction> = convert_to_value_action %.loc8_45.8, type [template]
// CHECK:STDOUT:   %.loc8_45.5: type = splice_inst %.loc8_45.4 [template = %.loc8_45.5 (constants.%.5372ba.1)]
// CHECK:STDOUT:   %pattern_type.loc8_35: type = pattern_type %.loc8_45.5 [template = %pattern_type.loc8_35 (constants.%pattern_type.fcb8f3.1)]
// CHECK:STDOUT:   %h.param_patt.loc8_35.2: @GetTemplate.%pattern_type.loc8_35 (%pattern_type.fcb8f3.1) = value_param_pattern [template = %h.param_patt.loc8_35.2 (constants.%h.param_patt.e4c369.1)]
// CHECK:STDOUT:   %h.patt.loc8_35.2: @GetTemplate.%pattern_type.loc8_35 (%pattern_type.fcb8f3.1) = wrapper_binding_pattern h, %h.param_patt.loc8_35.2 [template = %h.patt.loc8_35.2 (constants.%h.patt.d66407.1)]
// CHECK:STDOUT:   %.loc8_51.1: Core.Form = init_form %T.loc8_26.1 [template = %.loc8_51.1 (constants.%.184)]
// CHECK:STDOUT:   %pattern_type.loc8_51: type = pattern_type %T.loc8_26.1 [template = %pattern_type.loc8_51 (constants.%pattern_type.51d1c4.2)]
// CHECK:STDOUT:   %return.param_patt.loc8_51.2: @GetTemplate.%pattern_type.loc8_51 (%pattern_type.51d1c4.2) = out_param_pattern [template = %return.param_patt.loc8_51.2 (constants.%return.param_patt.41d)]
// CHECK:STDOUT:   %return.patt.loc8_48.2: @GetTemplate.%pattern_type.loc8_51 (%pattern_type.51d1c4.2) = return_slot_pattern %return.param_patt.loc8_51.2, %T.loc8_26.1 [template = %return.patt.loc8_48.2 (constants.%return.patt.b39)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc8_35: <witness> = require_complete_type %.loc8_45.5 [template = %require_complete.loc8_35 (constants.%require_complete.cb0)]
// CHECK:STDOUT:   %require_complete.loc8_48: <witness> = require_complete_type %T.loc8_26.1 [template = %require_complete.loc8_48 (constants.%require_complete.9443dd.2)]
// CHECK:STDOUT:   %.loc9_11.3: <instruction> = access_member_action %h.ref, item [template]
// CHECK:STDOUT:   %.loc9_11.4: type = type_of_inst %.loc9_11.3 [template = %.loc9_11.4 (constants.%.1d9)]
// CHECK:STDOUT:   %.loc9_11.5: @GetTemplate.%.loc9_11.4 (%.1d9) = splice_inst %.loc9_11.3 [template = %.loc9_11.5 (constants.%.1f3)]
// CHECK:STDOUT:   %.loc9_16.3: %tuple.type.f7a = initialize_action %.loc9_11.2, %T.loc8_26.1, %return.param, none, false [template]
// CHECK:STDOUT:   %tuple.elem0: <instruction> = tuple_access %.loc9_16.3, element0 [template]
// CHECK:STDOUT:   %.loc9_16.4: @GetTemplate.%T.loc8_26.1 (%T.67db0b.2) = splice_inst %tuple.elem0 [template = %.loc9_16.4 (constants.%.38e)]
// CHECK:STDOUT:   %.loc9_16.5: <instruction> = destroy_temporaries_action (%.loc9_16.3, %.loc9_11.3), invalid [template]
// CHECK:STDOUT:   %.loc9_16.6: %empty_tuple.type = splice_inst %.loc9_16.5 [template = %.loc9_16.6 (constants.%.e84)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%h.param: @GetTemplate.%.loc8_45.5 (%.5372ba.1)) -> out %return.param: @GetTemplate.%T.loc8_26.1 (%T.67db0b.2) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %h.ref: @GetTemplate.%.loc8_45.5 (%.5372ba.1) = name_ref h, %h
// CHECK:STDOUT:     %.loc9_11.1: type = type_of_inst %.loc9_11.3 [template = %.loc9_11.4 (constants.%.1d9)]
// CHECK:STDOUT:     %.loc9_11.2: @GetTemplate.%.loc9_11.4 (%.1d9) = splice_inst %.loc9_11.3 [template = %.loc9_11.5 (constants.%.1f3)]
// CHECK:STDOUT:     %.loc9_16.1: @GetTemplate.%T.loc8_26.1 (%T.67db0b.2) = splice_inst %tuple.elem0 [template = %.loc9_16.4 (constants.%.38e)]
// CHECK:STDOUT:     %.loc9_16.2: %empty_tuple.type = splice_inst %.loc9_16.5 [template = %.loc9_16.6 (constants.%.e84)]
// CHECK:STDOUT:     return %.loc9_16.1 to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @GetTemplate(constants.%T.67db0b.2) {
// CHECK:STDOUT:   %T.patt.loc8_26.2 => constants.%T.patt.3a0592.2
// CHECK:STDOUT:   %T.loc8_26.1 => constants.%T.67db0b.2
// CHECK:STDOUT:   %.loc8_45.1 => constants.%.eb7
// CHECK:STDOUT:   %.loc8_45.2 => constants.%.d20
// CHECK:STDOUT:   %.loc8_45.3 => constants.%.646
// CHECK:STDOUT:   %.loc8_45.4 => constants.%.c8c
// CHECK:STDOUT:   %.loc8_45.5 => constants.%.5372ba.2
// CHECK:STDOUT:   %pattern_type.loc8_35 => constants.%pattern_type.fcb8f3.2
// CHECK:STDOUT:   %h.param_patt.loc8_35.2 => constants.%h.param_patt.e4c369.2
// CHECK:STDOUT:   %h.patt.loc8_35.2 => constants.%h.patt.d66407.2
// CHECK:STDOUT:   %.loc8_51.1 => constants.%.184
// CHECK:STDOUT:   %pattern_type.loc8_51 => constants.%pattern_type.51d1c4.2
// CHECK:STDOUT:   %return.param_patt.loc8_51.2 => constants.%return.param_patt.41d
// CHECK:STDOUT:   %return.patt.loc8_48.2 => constants.%return.patt.b39
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @GetTemplate(constants.%i32) {
// CHECK:STDOUT:   %T.patt.loc8_26.2 => constants.%T.patt.3a0592.2
// CHECK:STDOUT:   %T.loc8_26.1 => constants.%i32
// CHECK:STDOUT:   %.loc8_45.1 => constants.%inst.class_type
// CHECK:STDOUT:   %.loc8_45.2 => type
// CHECK:STDOUT:   %.loc8_45.3 => constants.%Holder.514f8a.1
// CHECK:STDOUT:   %.loc8_45.4 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc8_45.5 => constants.%Holder.514f8a.1
// CHECK:STDOUT:   %pattern_type.loc8_35 => constants.%pattern_type.e46
// CHECK:STDOUT:   %h.param_patt.loc8_35.2 => constants.%h.param_patt.2b4
// CHECK:STDOUT:   %h.patt.loc8_35.2 => constants.%h.patt.88d
// CHECK:STDOUT:   %.loc8_51.1 => constants.%.0b3
// CHECK:STDOUT:   %pattern_type.loc8_51 => constants.%pattern_type.d94
// CHECK:STDOUT:   %return.param_patt.loc8_51.2 => constants.%return.param_patt.299
// CHECK:STDOUT:   %return.patt.loc8_48.2 => constants.%return.patt.6fa
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc8_35 => constants.%complete_type.9f8
// CHECK:STDOUT:   %require_complete.loc8_48 => constants.%complete_type.f8a
// CHECK:STDOUT:   %.loc9_11.3 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc9_11.4 => constants.%i32
// CHECK:STDOUT:   %.loc9_11.5 => <not constant>
// CHECK:STDOUT:   %.loc9_16.3 => constants.%tuple.242
// CHECK:STDOUT:   %tuple.elem0 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc9_16.4 => <not constant>
// CHECK:STDOUT:   %.loc9_16.5 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc9_16.6 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
