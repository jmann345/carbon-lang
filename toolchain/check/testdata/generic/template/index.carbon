// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/generic/template/index.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/generic/template/index.carbon

// --- tuple_index_param.carbon
library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
fn Second[template T: type](p: T) -> i32 {
  return p.1;
}
//@dump-sem-ir-end

fn Use(t: (i32, i32)) -> i32 {
  return Second(t);
}

// --- array_index_param.carbon
library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
fn At1[template T: type](a: T) -> i32 {
  return a[1];
}
//@dump-sem-ir-end

fn Use(a: array(i32, 3)) -> i32 {
  return At1(a);
}

// --- class_member_array_index.carbon
library "[[@TEST_NAME]]";

class Holder(template T: type) {
  var item: T;
  fn First(self) -> i32 { return self.item[0]; }
}

fn Use(h: Holder(array(i32, 2))) -> i32 {
  return h.First();
}

// --- index_class_with_index_with.carbon
library "[[@TEST_NAME]]";
// TODO: since TP-2 (W-374) `Vec(T)` is a deferred `call_action`, and `T` is
// not deduced through it (fork work item W-396).

class Vec(T: type) {
  var tag: i32;
  impl as Core.IndexWith(i32) where .ElementType = i32 {
    fn At(self, unused i: i32) -> i32 { return self.tag; }
  }
}

//@dump-sem-ir-begin
fn Get[template T: type](v: Vec(T), i: i32) -> i32 {
  return v[i];
}
//@dump-sem-ir-end

fn Use(v: Vec(bool)) -> i32 {
  return Get(v, 0);
}

// --- fail_tuple_index_non_tuple_on_instantiation.carbon
library "[[@TEST_NAME]]";

fn Second[template T: type](p: T) -> i32 {
  return p.1;
}

fn Use(n: i32) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_tuple_index_non_tuple_on_instantiation.carbon:[[@LINE+13]]:10
  // CHECK:STDERR:        │   return p.1;
  // CHECK:STDERR:        ·          ┬──
  // CHECK:STDERR:        ·          ╰──┤ type `i32` does not support tuple indexing; only tuples can be
  // CHECK:STDERR:        ·             │ indexed that way
  // CHECK:STDERR:        ·             │ [TupleIndexOnANonTupleType]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return Second(n);
  // CHECK:STDERR:        ·          ━━━┳━━
  // CHECK:STDERR:        ·             ┗━━┫ error: unable to monomorphize specific `Second(i32)`
  // CHECK:STDERR:        ·                ┃        [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Second(n);
}

// --- fail_index_non_indexable_on_instantiation.carbon
library "[[@TEST_NAME]]";

class Empty {}

fn At1[template T: type](a: T) -> i32 {
  return a[1];
}

fn Use(e: Empty) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_index_non_indexable_on_instantiation.carbon:[[@LINE+14]]:10
  // CHECK:STDERR:        │   return a[1];
  // CHECK:STDERR:        ·          ┬───
  // CHECK:STDERR:        ·          ╰──┤ cannot access member of interface
  // CHECK:STDERR:        ·             │ `Core.IndexWith(Core.IntLiteral)` in type `Empty` that does not
  // CHECK:STDERR:        ·             │ implement that interface
  // CHECK:STDERR:        ·             │ [MissingImplInMemberAccess]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return At1(e);
  // CHECK:STDERR:        ·          ━┳━
  // CHECK:STDERR:        ·           ┗━━┫ error: unable to monomorphize specific `At1(Empty)`
  // CHECK:STDERR:        ·              ┃        [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return At1(e);
}

// --- fail_tuple_index_const_param_on_instantiation.carbon
library "[[@TEST_NAME]]";

fn Second[template T: type](p: const T) -> i32 {
  return p.1;
}

fn Use(t: (i32, i32)) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_tuple_index_const_param_on_instantiation.carbon:[[@LINE+13]]:10
  // CHECK:STDERR:        │   return p.1;
  // CHECK:STDERR:        ·          ┬──
  // CHECK:STDERR:        ·          ╰──┤ type `const (i32, i32)` does not support tuple indexing; only
  // CHECK:STDERR:        ·             │ tuples can be indexed that way
  // CHECK:STDERR:        ·             │ [TupleIndexOnANonTupleType]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return Second(t as const (i32, i32));
  // CHECK:STDERR:        ·          ━━━┳━━
  // CHECK:STDERR:        ·             ┗━━┫ error: unable to monomorphize specific `Second((i32, i32))`
  // CHECK:STDERR:        ·                ┃        [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Second(t as const (i32, i32));
}

// --- tuple_index_associated_type.carbon
library "[[@TEST_NAME]]";

interface Container {
  let Elem: type;
  fn Get(self) -> Elem;
}

class Pairs {
  var p: (i32, i32);
  impl as Container where .Elem = (i32, i32) {
    fn Get(self) -> (i32, i32) { return self.p; }
  }
}

//@dump-sem-ir-begin
fn First[template T: Container](x: T) -> i32 {
  let e: T.Elem = x.Get();
  return e.0;
}
//@dump-sem-ir-end

fn Use(c: Pairs) -> i32 {
  return First(c);
}

// --- fail_index_in_array_bound_on_instantiation.carbon
library "[[@TEST_NAME]]";

fn Make(template T: type, template a: T) -> i32 {
  var r: array(i32, a[0]);
  r[0] = 5;
  return r[0];
}

fn Use() -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_index_in_array_bound_on_instantiation.carbon:[[@LINE+36]]:10
  // CHECK:STDERR:        │   var r: array(i32, a[0]);
  // CHECK:STDERR:        ·                     ──┬─
  // CHECK:STDERR:        ·                       ╰──┤ non-constant call to compile-time-only function
  // CHECK:STDERR:        ·                          │ [NonConstantCallToCompTimeOnlyFunction]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return Make(array(i32, 1), (1,));
  // CHECK:STDERR:        ·          ┳━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: unable to monomorphize specific `Make(array(i32, 1), (1,))`
  // CHECK:STDERR:        ·             ┃        [ResolvingSpecificHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/types/int.carbon
  // CHECK:STDERR:        │   fn Convert(self) -> IntLiteral = "int.convert_checked";
  // CHECK:STDERR:        ·   ────────────────┬───────────────
  // CHECK:STDERR:        ·                   ╰──┤ compile-time-only function declared here
  // CHECK:STDERR:        ·                      │ [CompTimeOnlyFunctionHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_index_in_array_bound_on_instantiation.carbon:[[@LINE+18]]:10
  // CHECK:STDERR:        │   var r: array(i32, a[0]);
  // CHECK:STDERR:        ·          ─────┬──────────
  // CHECK:STDERR:        ·               ╰──┤ argument for generic parameter is not a compile-time constant
  // CHECK:STDERR:        ·                  │ [CompTimeArgumentNotConstant]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return Make(array(i32, 1), (1,));
  // CHECK:STDERR:        ·          ┳━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: unable to monomorphize specific `Make(array(i32, 1), (1,))`
  // CHECK:STDERR:        ·             ┃        [ResolvingSpecificHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/types/array.carbon
  // CHECK:STDERR:        │ class Array(T: type, N: IntLiteral) {
  // CHECK:STDERR:        ·                      ──────┬──────
  // CHECK:STDERR:        ·                            ╰──┤ initializing generic parameter `N` declared here
  // CHECK:STDERR:        ·                               │ [InitializingGenericParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Make(array(i32, 1), (1,));
}

// --- fail_redecl_differs_in_dependent_operation.carbon
library "[[@TEST_NAME]]";

class C(N: i32) {}

class D(Q: i32*) {}

interface Container {
  let Elem: type;
  let Other: type;
}

interface J {
  fn G(self) -> i32;
}

fn F(template T: type, template v: T) -> array(i32, v.0);
// CHECK:STDERR:        ╭─┤ fail_redecl_differs_in_dependent_operation.carbon:[[@LINE+12]]:1
// CHECK:STDERR:        │ fn F(template T: type, template v: T) -> array(i32, v.0);
// CHECK:STDERR:        · ────────────────────────┬────────────────────────────────
// CHECK:STDERR:        ·                         ╰──┤ previously declared with return type `{}(i32, v.0)`
// CHECK:STDERR:        ·                            │ [FunctionRedeclReturnTypePrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn F(template T: type, template v: T) -> array(i32, v.1);
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: function redeclaration differs because return type is `{}(i32, v.1)`
// CHECK:STDERR:        ·    ┃        [FunctionRedeclReturnTypeDiffers]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F(template T: type, template v: T) -> array(i32, v.1);

fn G(template P: type, template p: P) -> C(*p);
// CHECK:STDERR:        ╭─┤ fail_redecl_differs_in_dependent_operation.carbon:[[@LINE+12]]:1
// CHECK:STDERR:        │ fn G(template P: type, template p: P) -> C(*p);
// CHECK:STDERR:        · ───────────────────────┬───────────────────────
// CHECK:STDERR:        ·                        ╰──┤ previously declared with return type `C(*p)`
// CHECK:STDERR:        ·                           │ [FunctionRedeclReturnTypePrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn G(template P: type, template p: P) -> C(p[0]);
// CHECK:STDERR:        · ━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·      ┗━━┫ error: function redeclaration differs because return type is `C(p[0])`
// CHECK:STDERR:        ·         ┃        [FunctionRedeclReturnTypeDiffers]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn G(template P: type, template p: P) -> C(p[0]);

fn H(template P: type, template p: P) -> C(*p[0]);
// CHECK:STDERR:        ╭─┤ fail_redecl_differs_in_dependent_operation.carbon:[[@LINE+12]]:1
// CHECK:STDERR:        │ fn H(template P: type, template p: P) -> C(*p[0]);
// CHECK:STDERR:        · ─────────────────────────┬────────────────────────
// CHECK:STDERR:        ·                          ╰──┤ previously declared with return type `C(*p[0])`
// CHECK:STDERR:        ·                             │ [FunctionRedeclReturnTypePrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn H(template P: type, template p: P) -> C((*p)[0]);
// CHECK:STDERR:        · ━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·   ┗━━┫ error: function redeclaration differs because return type is `C((*p)[0])`
// CHECK:STDERR:        ·      ┃        [FunctionRedeclReturnTypeDiffers]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn H(template P: type, template p: P) -> C((*p)[0]);

fn K(template T: type, template v: T) -> C(-v.0);
// CHECK:STDERR:        ╭─┤ fail_redecl_differs_in_dependent_operation.carbon:[[@LINE+13]]:1
// CHECK:STDERR:        │ fn K(template T: type, template v: T) -> C(-v.0);
// CHECK:STDERR:        · ───────────┬─────────────────────────────────────
// CHECK:STDERR:        ·            ╰──┤ previously declared with return type `C(v.0.(Core.Negate.Op)())`
// CHECK:STDERR:        ·               │ [FunctionRedeclReturnTypePrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn K(template T: type, template v: T) -> C(-v.1);
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: function redeclaration differs because return type is
// CHECK:STDERR:        ·    ┃        `C(v.1.(Core.Negate.Op)())`
// CHECK:STDERR:        ·    ┃        [FunctionRedeclReturnTypeDiffers]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn K(template T: type, template v: T) -> C(-v.1);

fn L[template T: Container](x: T) -> T.(Container.Elem);
// CHECK:STDERR:        ╭─┤ fail_redecl_differs_in_dependent_operation.carbon:[[@LINE+13]]:1
// CHECK:STDERR:        │ fn L[template T: Container](x: T) -> T.(Container.Elem);
// CHECK:STDERR:        · ──────────────────┬─────────────────────────────────────
// CHECK:STDERR:        ·                   ╰──┤ previously declared with return type `T.(Container.Elem)`
// CHECK:STDERR:        ·                      │ [FunctionRedeclReturnTypePrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn L[template T: Container](x: T) -> T.(Container.Other);
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: function redeclaration differs because return type is
// CHECK:STDERR:        ·    ┃        `T.(Container.Other)`
// CHECK:STDERR:        ·    ┃        [FunctionRedeclReturnTypeDiffers]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn L[template T: Container](x: T) -> T.(Container.Other);

fn M(template P: type, template p: P) -> D(&p.n);
// CHECK:STDERR:        ╭─┤ fail_redecl_differs_in_dependent_operation.carbon:[[@LINE+12]]:1
// CHECK:STDERR:        │ fn M(template P: type, template p: P) -> D(&p.n);
// CHECK:STDERR:        · ────────────────────────┬────────────────────────
// CHECK:STDERR:        ·                         ╰──┤ previously declared with return type `D(&p.n)`
// CHECK:STDERR:        ·                            │ [FunctionRedeclReturnTypePrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn M(template P: type, template p: P) -> D(&p.m);
// CHECK:STDERR:        · ━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·      ┗━━┫ error: function redeclaration differs because return type is `D(&p.m)`
// CHECK:STDERR:        ·         ┃        [FunctionRedeclReturnTypeDiffers]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn M(template P: type, template p: P) -> D(&p.m);

fn N(template P: type, template p: P) -> C(p->n);
// CHECK:STDERR:        ╭─┤ fail_redecl_differs_in_dependent_operation.carbon:[[@LINE+12]]:1
// CHECK:STDERR:        │ fn N(template P: type, template p: P) -> C(p->n);
// CHECK:STDERR:        · ────────────────────────┬────────────────────────
// CHECK:STDERR:        ·                         ╰──┤ previously declared with return type `C(p->n)`
// CHECK:STDERR:        ·                            │ [FunctionRedeclReturnTypePrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn N(template P: type, template p: P) -> C(p->m);
// CHECK:STDERR:        · ━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·      ┗━━┫ error: function redeclaration differs because return type is `C(p->m)`
// CHECK:STDERR:        ·         ┃        [FunctionRedeclReturnTypeDiffers]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn N(template P: type, template p: P) -> C(p->m);

fn R(template P: type, template p: P) -> C(*p->q);
// CHECK:STDERR:        ╭─┤ fail_redecl_differs_in_dependent_operation.carbon:[[@LINE+12]]:1
// CHECK:STDERR:        │ fn R(template P: type, template p: P) -> C(*p->q);
// CHECK:STDERR:        · ─────────────────────────┬────────────────────────
// CHECK:STDERR:        ·                          ╰──┤ previously declared with return type `C(*p->q)`
// CHECK:STDERR:        ·                             │ [FunctionRedeclReturnTypePrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn R(template P: type, template p: P) -> C(*(*p).q);
// CHECK:STDERR:        · ━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·   ┗━━┫ error: function redeclaration differs because return type is `C(*(*p).q)`
// CHECK:STDERR:        ·      ┃        [FunctionRedeclReturnTypeDiffers]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn R(template P: type, template p: P) -> C(*(*p).q);

fn S(template P: type, template p: P) -> C((**p).n);
// CHECK:STDERR:        ╭─┤ fail_redecl_differs_in_dependent_operation.carbon:[[@LINE+12]]:1
// CHECK:STDERR:        │ fn S(template P: type, template p: P) -> C((**p).n);
// CHECK:STDERR:        · ──────────────────────────┬─────────────────────────
// CHECK:STDERR:        ·                           ╰──┤ previously declared with return type `C((**p).n)`
// CHECK:STDERR:        ·                              │ [FunctionRedeclReturnTypePrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn S(template P: type, template p: P) -> C((*p)->n);
// CHECK:STDERR:        · ━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·   ┗━━┫ error: function redeclaration differs because return type is `C((*p)->n)`
// CHECK:STDERR:        ·      ┃        [FunctionRedeclReturnTypeDiffers]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn S(template P: type, template p: P) -> C((*p)->n);

fn U(template P: type, template p: P) -> C(p->(J.G)());
// CHECK:STDERR:        ╭─┤ fail_redecl_differs_in_dependent_operation.carbon:[[@LINE+13]]:1
// CHECK:STDERR:        │ fn U(template P: type, template p: P) -> C(p->(J.G)());
// CHECK:STDERR:        · ───────────────────────┬───────────────────────────────
// CHECK:STDERR:        ·                        ╰──┤ previously declared with return type `C(p->(J.G)())`
// CHECK:STDERR:        ·                           │ [FunctionRedeclReturnTypePrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn U(template P: type, template p: P) -> C((*p).(J.G)());
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: function redeclaration differs because return type is
// CHECK:STDERR:        ·    ┃        `C((*p).(J.G)())`
// CHECK:STDERR:        ·    ┃        [FunctionRedeclReturnTypeDiffers]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn U(template P: type, template p: P) -> C((*p).(J.G)());

// --- fail_tuple_index_as_type_on_instantiation.carbon
library "[[@TEST_NAME]]";

fn F[template T: type](x: T) -> i32 {
  let unused a: x.0 = 1;
  return 0;
}

fn Use(t: (type, type)) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_tuple_index_as_type_on_instantiation.carbon:[[@LINE+12]]:10
  // CHECK:STDERR:        │   let unused a: x.0 = 1;
  // CHECK:STDERR:        ·                 ─┬─
  // CHECK:STDERR:        ·                  ╰──┤ expression is runtime; expected constant
  // CHECK:STDERR:        ·                     │ [EvalRequiresConstantValue]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return F(t);
  // CHECK:STDERR:        ·          ┳
  // CHECK:STDERR:        ·          ┗━━┫ error: unable to monomorphize specific `F((type, type))`
  // CHECK:STDERR:        ·             ┃        [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return F(t);
}

// --- fail_index_as_type_on_instantiation.carbon
library "[[@TEST_NAME]]";

fn F[template T: type](x: T) -> i32 {
  let unused a: x[0] = 1;
  return 0;
}

fn Use(a: array(type, 1)) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_index_as_type_on_instantiation.carbon:[[@LINE+12]]:10
  // CHECK:STDERR:        │   let unused a: x[0] = 1;
  // CHECK:STDERR:        ·                 ──┬─
  // CHECK:STDERR:        ·                   ╰──┤ expression is runtime; expected constant
  // CHECK:STDERR:        ·                      │ [EvalRequiresConstantValue]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return F(a);
  // CHECK:STDERR:        ·          ┳
  // CHECK:STDERR:        ·          ┗━━┫ error: unable to monomorphize specific `F(array(type, 1))`
  // CHECK:STDERR:        ·             ┃        [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return F(a);
}

// --- fail_tuple_type_element_on_instantiation.carbon
library "[[@TEST_NAME]]";

fn F[template T: type](x: T) -> i32 {
  let unused a: (x.0, i32) = (1, 2);
  return 0;
}

fn Use(t: (type, type)) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_tuple_type_element_on_instantiation.carbon:[[@LINE+12]]:10
  // CHECK:STDERR:        │   let unused a: (x.0, i32) = (1, 2);
  // CHECK:STDERR:        ·                 ─────┬────
  // CHECK:STDERR:        ·                      ╰──┤ expression is runtime; expected constant
  // CHECK:STDERR:        ·                         │ [EvalRequiresConstantValue]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return F(t);
  // CHECK:STDERR:        ·          ┳
  // CHECK:STDERR:        ·          ┗━━┫ error: unable to monomorphize specific `F((type, type))`
  // CHECK:STDERR:        ·             ┃        [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return F(t);
}

// --- fail_struct_type_field_on_instantiation.carbon
library "[[@TEST_NAME]]";

fn F[template T: type](x: T) -> i32 {
  let unused a: {.p: x.0, .q: i32} = {.p = 5, .q = 7};
  return 0;
}

fn Use(t: (type, type)) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_struct_type_field_on_instantiation.carbon:[[@LINE+12]]:10
  // CHECK:STDERR:        │   let unused a: {.p: x.0, .q: i32} = {.p = 5, .q = 7};
  // CHECK:STDERR:        ·                      ─┬─
  // CHECK:STDERR:        ·                       ╰──┤ expression is runtime; expected constant
  // CHECK:STDERR:        ·                          │ [EvalRequiresConstantValue]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return F(t);
  // CHECK:STDERR:        ·          ┳
  // CHECK:STDERR:        ·          ┗━━┫ error: unable to monomorphize specific `F((type, type))`
  // CHECK:STDERR:        ·             ┃        [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return F(t);
}

// --- fail_array_element_type_on_instantiation.carbon
library "[[@TEST_NAME]]";

fn MakeT(unused n: i32) -> type { return i32; }

fn F[template T: type](x: T) -> i32 {
  let unused a: array(MakeT(x), 1) = (1,);
  return 0;
}

fn Use(n: i32) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_array_element_type_on_instantiation.carbon:[[@LINE+19]]:10
  // CHECK:STDERR:        │   let unused a: array(MakeT(x), 1) = (1,);
  // CHECK:STDERR:        ·                 ┬─────────────────
  // CHECK:STDERR:        ·                 ╰──┤ argument for generic parameter is not a compile-time
  // CHECK:STDERR:        ·                    │ constant
  // CHECK:STDERR:        ·                    │ [CompTimeArgumentNotConstant]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return F(n);
  // CHECK:STDERR:        ·          ┳
  // CHECK:STDERR:        ·          ┗━━┫ error: unable to monomorphize specific `F(i32)`
  // CHECK:STDERR:        ·             ┃        [ResolvingSpecificHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/types/array.carbon
  // CHECK:STDERR:        │ class Array(T: type, N: IntLiteral) {
  // CHECK:STDERR:        ·             ───┬───
  // CHECK:STDERR:        ·                ╰──┤ initializing generic parameter `T` declared here
  // CHECK:STDERR:        ·                   │ [InitializingGenericParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return F(n);
}

// --- fail_tuple_index_as_type_of_used_binding_on_instantiation.carbon
library "[[@TEST_NAME]]";

fn F[template T: type](x: T) -> i32 {
  let a: x.0 = 1;
  return a;
}

fn Use(t: (type, type)) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_tuple_index_as_type_of_used_binding_on_instantiation.carbon:[[@LINE+12]]:10
  // CHECK:STDERR:        │   let a: x.0 = 1;
  // CHECK:STDERR:        ·          ─┬─
  // CHECK:STDERR:        ·           ╰──┤ expression is runtime; expected constant
  // CHECK:STDERR:        ·              │ [EvalRequiresConstantValue]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return F(t);
  // CHECK:STDERR:        ·          ┳
  // CHECK:STDERR:        ·          ┗━━┫ error: unable to monomorphize specific `F((type, type))`
  // CHECK:STDERR:        ·             ┃        [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return F(t);
}

// --- fail_tuple_index_as_conversion_target_on_instantiation.carbon
library "[[@TEST_NAME]]";

fn F[template T: type](x: T) -> i32 {
  return 2 as x.0;
}

fn Use(t: (type, type)) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_tuple_index_as_conversion_target_on_instantiation.carbon:[[@LINE+12]]:10
  // CHECK:STDERR:        │   return 2 as x.0;
  // CHECK:STDERR:        ·               ─┬─
  // CHECK:STDERR:        ·                ╰──┤ expression is runtime; expected constant
  // CHECK:STDERR:        ·                   │ [EvalRequiresConstantValue]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return F(t);
  // CHECK:STDERR:        ·          ┳
  // CHECK:STDERR:        ·          ┗━━┫ error: unable to monomorphize specific `F((type, type))`
  // CHECK:STDERR:        ·             ┃        [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return F(t);
}

// --- fail_tuple_index_as_return_type_on_instantiation.carbon
library "[[@TEST_NAME]]";

fn F[template T: type](x: T) -> x.0 {
  return 1;
}

fn Use(t: (type, type)) {
  // CHECK:STDERR:        ╭─┤ fail_tuple_index_as_return_type_on_instantiation.carbon:[[@LINE+12]]:3
  // CHECK:STDERR:        │ fn F[template T: type](x: T) -> x.0 {
  // CHECK:STDERR:        ·                                 ─┬─
  // CHECK:STDERR:        ·                                  ╰──┤ expression is runtime; expected constant
  // CHECK:STDERR:        ·                                     │ [EvalRequiresConstantValue]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   F(t);
  // CHECK:STDERR:        ·   ━━┳━
  // CHECK:STDERR:        ·     ┗━━┫ error: unable to monomorphize specific `F((type, type))`
  // CHECK:STDERR:        ·        ┃        [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  F(t);
}

// --- fail_tuple_index_as_var_type_on_instantiation.carbon
library "[[@TEST_NAME]]";

fn F[template T: type](x: T) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_tuple_index_as_var_type_on_instantiation.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   var a: x.0;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `x.0` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.DefaultOrUnformed`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var a: x.0;
  a = 1;
  return a;
}

fn Use(t: (type, type)) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_tuple_index_as_var_type_on_instantiation.carbon:[[@LINE+12]]:10
  // CHECK:STDERR:        │   var a: x.0;
  // CHECK:STDERR:        ·          ─┬─
  // CHECK:STDERR:        ·           ╰──┤ expression is runtime; expected constant
  // CHECK:STDERR:        ·              │ [EvalRequiresConstantValue]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return F(t);
  // CHECK:STDERR:        ·          ┳
  // CHECK:STDERR:        ·          ┗━━┫ error: unable to monomorphize specific `F((type, type))`
  // CHECK:STDERR:        ·             ┃        [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return F(t);
}

// --- fail_array_type_two_runtime_operands_on_instantiation.carbon
library "[[@TEST_NAME]]";

fn F[template T: type](x: T) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_array_type_two_runtime_operands_on_instantiation.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   var a: array(x.0, x.1);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `{}(x.0, x.1)` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.DefaultOrUnformed`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var a: array(x.0, x.1);
  return a[0];
}

fn Use(t: (type, i32)) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_array_type_two_runtime_operands_on_instantiation.carbon:[[@LINE+36]]:10
  // CHECK:STDERR:        │   var a: array(x.0, x.1);
  // CHECK:STDERR:        ·                     ─┬─
  // CHECK:STDERR:        ·                      ╰──┤ non-constant call to compile-time-only function
  // CHECK:STDERR:        ·                         │ [NonConstantCallToCompTimeOnlyFunction]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return F(t);
  // CHECK:STDERR:        ·          ┳
  // CHECK:STDERR:        ·          ┗━━┫ error: unable to monomorphize specific `F((type, i32))`
  // CHECK:STDERR:        ·             ┃        [ResolvingSpecificHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/types/int.carbon
  // CHECK:STDERR:        │   fn Convert(self) -> IntLiteral = "int.convert_checked";
  // CHECK:STDERR:        ·   ────────────────┬───────────────
  // CHECK:STDERR:        ·                   ╰──┤ compile-time-only function declared here
  // CHECK:STDERR:        ·                      │ [CompTimeOnlyFunctionHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_array_type_two_runtime_operands_on_instantiation.carbon:[[@LINE+18]]:10
  // CHECK:STDERR:        │   var a: array(x.0, x.1);
  // CHECK:STDERR:        ·          ─────┬─────────
  // CHECK:STDERR:        ·               ╰──┤ argument for generic parameter is not a compile-time constant
  // CHECK:STDERR:        ·                  │ [CompTimeArgumentNotConstant]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return F(t);
  // CHECK:STDERR:        ·          ┳
  // CHECK:STDERR:        ·          ┗━━┫ error: unable to monomorphize specific `F((type, i32))`
  // CHECK:STDERR:        ·             ┃        [ResolvingSpecificHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/types/array.carbon
  // CHECK:STDERR:        │ class Array(T: type, N: IntLiteral) {
  // CHECK:STDERR:        ·             ───┬───
  // CHECK:STDERR:        ·                ╰──┤ initializing generic parameter `T` declared here
  // CHECK:STDERR:        ·                   │ [InitializingGenericParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return F(t);
}

// --- fail_tuple_type_two_runtime_elements_on_instantiation.carbon
library "[[@TEST_NAME]]";

fn F[template T: type](x: T) -> i32 {
  let p: (x.0, x.1) = (1, 2);
  return p.1;
}

fn Use(t: (type, type)) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_tuple_type_two_runtime_elements_on_instantiation.carbon:[[@LINE+12]]:10
  // CHECK:STDERR:        │   let p: (x.0, x.1) = (1, 2);
  // CHECK:STDERR:        ·          ─────┬────
  // CHECK:STDERR:        ·               ╰──┤ expression is runtime; expected constant
  // CHECK:STDERR:        ·                  │ [EvalRequiresConstantValue]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return F(t);
  // CHECK:STDERR:        ·          ┳
  // CHECK:STDERR:        ·          ┗━━┫ error: unable to monomorphize specific `F((type, type))`
  // CHECK:STDERR:        ·             ┃        [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return F(t);
}

// --- template_value_as_type.carbon
library "[[@TEST_NAME]]";

fn F(template t: (type, type)) -> i32 {
  let a: t.0 = 5;
  let b: (t.1, i32) = (6, 7);
  return a + b.0 + b.1;
}

fn G(template s: {.p: type}) -> i32 {
  let a: s.p = 4;
  return a;
}

fn Use() -> i32 {
  return F((i32, i32)) + G({.p = i32});
}

// CHECK:STDOUT: --- tuple_index_param.carbon = $tuple_index_param
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.9a5: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.3a0592.1: %pattern_type.9a5 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.67db0b.1: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.51d: type = pattern_type %T.67db0b.1 [template]
// CHECK:STDOUT:   %p.param_patt.e58: %pattern_type.51d = value_param_pattern [template]
// CHECK:STDOUT:   %p.patt.0ba: %pattern_type.51d = wrapper_binding_pattern p, %p.param_patt.e58 [template]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %Second.type: type = fn_type @Second [concrete]
// CHECK:STDOUT:   %Second: %Second.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.944: <witness> = require_complete_type %T.67db0b.1 [template]
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %.a9b: type = type_of_inst @Second.%.loc5_11.3 [template]
// CHECK:STDOUT:   %.f4b: %.a9b = splice_inst @Second.%.loc5_11.3 [template]
// CHECK:STDOUT:   %.25d: %i32 = splice_inst @Second.%.loc5_13.3 [template]
// CHECK:STDOUT:   %.134: %empty_tuple.type = splice_inst @Second.%.loc5_13.5 [template]
// CHECK:STDOUT:   %tuple.type.35f: type = tuple_type (%i32, %i32) [concrete]
// CHECK:STDOUT:   %pattern_type.354: type = pattern_type %tuple.type.35f [concrete]
// CHECK:STDOUT:   %p.param_patt.8a3: %pattern_type.354 = value_param_pattern [concrete]
// CHECK:STDOUT:   %p.patt.d82: %pattern_type.354 = wrapper_binding_pattern p, %p.param_patt.8a3 [concrete]
// CHECK:STDOUT:   %complete_type.fa7: <witness> = complete_type_witness %tuple.type.35f [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.508: %i32 = splice_block %tuple.elem1 {
// CHECK:STDOUT:       %.1fb: %tuple.type.35f = specific_inst @Second.%p.ref, @Second(%tuple.type.35f)
// CHECK:STDOUT:       %tuple.elem1: %i32 = tuple_access %.1fb, element1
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
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.600: init %i32 = splice_block %Int.as.Copy.impl.Op.call {
// CHECK:STDOUT:       %impl.elem0.5a8: %.2b9 = impl_witness_access %Copy.impl_witness.8af, element0 [concrete = %Int.as.Copy.impl.Op.cae]
// CHECK:STDOUT:       %bound_method.b3a: <bound method> = bound_method %.508, %impl.elem0.5a8
// CHECK:STDOUT:       %specific_fn: <specific function> = specific_function %impl.elem0.5a8, @Int.as.Copy.impl.Op(%int_32) [concrete = %Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:       %bound_method.98a: <bound method> = bound_method %.508, %specific_fn
// CHECK:STDOUT:       %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.98a(%.508)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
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
// CHECK:STDOUT:   %Second.decl: %Second.type = fn_decl @Second [concrete = constants.%Second] {
// CHECK:STDOUT:     %T.patt.loc4_21.1: %pattern_type.9a5 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc4_21.2 (constants.%T.patt.3a0592.1)]
// CHECK:STDOUT:     %p.param_patt.loc4_30.1: @Second.%pattern_type (%pattern_type.51d) = value_param_pattern [template = %p.param_patt.loc4_30.2 (constants.%p.param_patt.e58)]
// CHECK:STDOUT:     %p.patt.loc4_30.1: @Second.%pattern_type (%pattern_type.51d) = wrapper_binding_pattern p, %p.param_patt.loc4_30.1 [template = %p.patt.loc4_30.2 (constants.%p.patt.0ba)]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc4_38: Core.Form = init_form %i32 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %.loc4_23.1: type = splice_block %.loc4_23.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc4_23.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc4_21.2: type = symbolic_binding T, 0, template [template = %T.loc4_21.1 (constants.%T.67db0b.1)]
// CHECK:STDOUT:     %p.param: @Second.%T.loc4_21.1 (%T.67db0b.1) = value_param call_param0
// CHECK:STDOUT:     %T.ref: type = name_ref T, %T.loc4_21.2 [template = %T.loc4_21.1 (constants.%T.67db0b.1)]
// CHECK:STDOUT:     %p: @Second.%T.loc4_21.1 (%T.67db0b.1) = wrapper_binding p, %p.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Second(%T.loc4_21.2: type) {
// CHECK:STDOUT:   %T.patt.loc4_21.2: %pattern_type.9a5 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc4_21.2 (constants.%T.patt.3a0592.1)]
// CHECK:STDOUT:   %T.loc4_21.1: type = symbolic_binding T, 0, template [template = %T.loc4_21.1 (constants.%T.67db0b.1)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %T.loc4_21.1 [template = %pattern_type (constants.%pattern_type.51d)]
// CHECK:STDOUT:   %p.param_patt.loc4_30.2: @Second.%pattern_type (%pattern_type.51d) = value_param_pattern [template = %p.param_patt.loc4_30.2 (constants.%p.param_patt.e58)]
// CHECK:STDOUT:   %p.patt.loc4_30.2: @Second.%pattern_type (%pattern_type.51d) = wrapper_binding_pattern p, %p.param_patt.loc4_30.2 [template = %p.patt.loc4_30.2 (constants.%p.patt.0ba)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %T.loc4_21.1 [template = %require_complete (constants.%require_complete.944)]
// CHECK:STDOUT:   %.loc5_11.3: <instruction> = tuple_index_action %p.ref, %int_1 [template]
// CHECK:STDOUT:   %.loc5_11.4: type = type_of_inst %.loc5_11.3 [template = %.loc5_11.4 (constants.%.a9b)]
// CHECK:STDOUT:   %.loc5_11.5: @Second.%.loc5_11.4 (%.a9b) = splice_inst %.loc5_11.3 [template = %.loc5_11.5 (constants.%.f4b)]
// CHECK:STDOUT:   %.loc5_13.3: <instruction> = convert_action %.loc5_11.2, constants.%i32, element10 [template]
// CHECK:STDOUT:   %.loc5_13.4: %i32 = splice_inst %.loc5_13.3 [template = %.loc5_13.4 (constants.%.25d)]
// CHECK:STDOUT:   %.loc5_13.5: <instruction> = destroy_temporaries_action (%.loc5_13.3, %.loc5_11.3), invalid [template]
// CHECK:STDOUT:   %.loc5_13.6: %empty_tuple.type = splice_inst %.loc5_13.5 [template = %.loc5_13.6 (constants.%.134)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%p.param: @Second.%T.loc4_21.1 (%T.67db0b.1)) -> out %return.param: %i32 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %p.ref: @Second.%T.loc4_21.1 (%T.67db0b.1) = name_ref p, %p
// CHECK:STDOUT:     %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1]
// CHECK:STDOUT:     %.loc5_11.1: type = type_of_inst %.loc5_11.3 [template = %.loc5_11.4 (constants.%.a9b)]
// CHECK:STDOUT:     %.loc5_11.2: @Second.%.loc5_11.4 (%.a9b) = splice_inst %.loc5_11.3 [template = %.loc5_11.5 (constants.%.f4b)]
// CHECK:STDOUT:     %.loc5_13.1: %i32 = splice_inst %.loc5_13.3 [template = %.loc5_13.4 (constants.%.25d)]
// CHECK:STDOUT:     %.loc5_13.2: %empty_tuple.type = splice_inst %.loc5_13.5 [template = %.loc5_13.6 (constants.%.134)]
// CHECK:STDOUT:     return %.loc5_13.1
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Second(constants.%T.67db0b.1) {
// CHECK:STDOUT:   %T.patt.loc4_21.2 => constants.%T.patt.3a0592.1
// CHECK:STDOUT:   %T.loc4_21.1 => constants.%T.67db0b.1
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.51d
// CHECK:STDOUT:   %p.param_patt.loc4_30.2 => constants.%p.param_patt.e58
// CHECK:STDOUT:   %p.patt.loc4_30.2 => constants.%p.patt.0ba
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Second(constants.%tuple.type.35f) {
// CHECK:STDOUT:   %T.patt.loc4_21.2 => constants.%T.patt.3a0592.1
// CHECK:STDOUT:   %T.loc4_21.1 => constants.%tuple.type.35f
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.354
// CHECK:STDOUT:   %p.param_patt.loc4_30.2 => constants.%p.param_patt.8a3
// CHECK:STDOUT:   %p.patt.loc4_30.2 => constants.%p.patt.d82
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.fa7
// CHECK:STDOUT:   %.loc5_11.3 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc5_11.4 => constants.%i32
// CHECK:STDOUT:   %.loc5_11.5 => <not constant>
// CHECK:STDOUT:   %.loc5_13.3 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc5_13.4 => <not constant>
// CHECK:STDOUT:   %.loc5_13.5 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc5_13.6 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- array_index_param.carbon = $array_index_param
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.9a5: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.3a0592.1: %pattern_type.9a5 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.67db0b.1: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.51d1c4.1: type = pattern_type %T.67db0b.1 [template]
// CHECK:STDOUT:   %a.param_patt.dac: %pattern_type.51d1c4.1 = value_param_pattern [template]
// CHECK:STDOUT:   %a.patt.46c: %pattern_type.51d1c4.1 = wrapper_binding_pattern a, %a.param_patt.dac [template]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %N.fe9: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %At1.type: type = fn_type @At1 [concrete]
// CHECK:STDOUT:   %At1: %At1.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.944: <witness> = require_complete_type %T.67db0b.1 [template]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %.2dd: type = type_of_inst @At1.%.loc5_13.3 [template]
// CHECK:STDOUT:   %.61f: %.2dd = splice_inst @At1.%.loc5_13.3 [template]
// CHECK:STDOUT:   %.25d: %i32 = splice_inst @At1.%.loc5_14.3 [template]
// CHECK:STDOUT:   %.bd2: %empty_tuple.type = splice_inst @At1.%.loc5_14.5 [template]
// CHECK:STDOUT:   %int_3: Core.IntLiteral = int_value 3 [concrete]
// CHECK:STDOUT:   %Array.95c: type = class_type @Array, @Array(%i32, %int_3) [concrete]
// CHECK:STDOUT:   %pattern_type.d4e: type = pattern_type %Array.95c [concrete]
// CHECK:STDOUT:   %a.param_patt.9c8: %pattern_type.d4e = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.2dc: %pattern_type.d4e = wrapper_binding_pattern a, %a.param_patt.9c8 [concrete]
// CHECK:STDOUT:   %array_type.afd: type = array_type %int_3, %i32 [concrete]
// CHECK:STDOUT:   %complete_type.4fe: <witness> = complete_type_witness %array_type.afd [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.0b0: %i32 = splice_block %.98b {
// CHECK:STDOUT:       %.0d8: %Array.95c = specific_inst @At1.%a.ref, @At1(%Array.95c)
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %.f4b: ref %Array.95c = value_as_ref %.0d8
// CHECK:STDOUT:       %.b155: ref %i32 = array_index %.f4b, %.eb6
// CHECK:STDOUT:       %.98b: %i32 = acquire_value %.b155
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.a1d: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N.fe9) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.3c1: %Int.as.Copy.impl.Op.type.a1d = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.8af: <witness> = impl_witness imports.%Copy.impl_witness_table.f44, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.95d: %Copy.type = facet_value %i32, (%Copy.impl_witness.8af) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.f76: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.95d) [concrete]
// CHECK:STDOUT:   %.2b9: type = fn_type_with_self_type %Copy.WithSelf.Op.type.f76, %Copy.facet.95d [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.648: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.cae: %Int.as.Copy.impl.Op.type.648 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.cae, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.bec: init %i32 = splice_block %Int.as.Copy.impl.Op.call {
// CHECK:STDOUT:       %impl.elem0.5a8: %.2b9 = impl_witness_access %Copy.impl_witness.8af, element0 [concrete = %Int.as.Copy.impl.Op.cae]
// CHECK:STDOUT:       %bound_method.05d: <bound method> = bound_method %.0b0, %impl.elem0.5a8
// CHECK:STDOUT:       %specific_fn.61e: <specific function> = specific_function %impl.elem0.5a8, @Int.as.Copy.impl.Op(%int_32) [concrete = %Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:       %bound_method.623: <bound method> = bound_method %.0b0, %specific_fn.61e
// CHECK:STDOUT:       %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.623(%.0b0)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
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
// CHECK:STDOUT:   %At1.decl: %At1.type = fn_decl @At1 [concrete = constants.%At1] {
// CHECK:STDOUT:     %T.patt.loc4_18.1: %pattern_type.9a5 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc4_18.2 (constants.%T.patt.3a0592.1)]
// CHECK:STDOUT:     %a.param_patt.loc4_27.1: @At1.%pattern_type (%pattern_type.51d1c4.1) = value_param_pattern [template = %a.param_patt.loc4_27.2 (constants.%a.param_patt.dac)]
// CHECK:STDOUT:     %a.patt.loc4_27.1: @At1.%pattern_type (%pattern_type.51d1c4.1) = wrapper_binding_pattern a, %a.param_patt.loc4_27.1 [template = %a.patt.loc4_27.2 (constants.%a.patt.46c)]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc4_35: Core.Form = init_form %i32 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %.loc4_20.1: type = splice_block %.loc4_20.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc4_20.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc4_18.2: type = symbolic_binding T, 0, template [template = %T.loc4_18.1 (constants.%T.67db0b.1)]
// CHECK:STDOUT:     %a.param: @At1.%T.loc4_18.1 (%T.67db0b.1) = value_param call_param0
// CHECK:STDOUT:     %T.ref: type = name_ref T, %T.loc4_18.2 [template = %T.loc4_18.1 (constants.%T.67db0b.1)]
// CHECK:STDOUT:     %a: @At1.%T.loc4_18.1 (%T.67db0b.1) = wrapper_binding a, %a.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @At1(%T.loc4_18.2: type) {
// CHECK:STDOUT:   %T.patt.loc4_18.2: %pattern_type.9a5 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc4_18.2 (constants.%T.patt.3a0592.1)]
// CHECK:STDOUT:   %T.loc4_18.1: type = symbolic_binding T, 0, template [template = %T.loc4_18.1 (constants.%T.67db0b.1)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %T.loc4_18.1 [template = %pattern_type (constants.%pattern_type.51d1c4.1)]
// CHECK:STDOUT:   %a.param_patt.loc4_27.2: @At1.%pattern_type (%pattern_type.51d1c4.1) = value_param_pattern [template = %a.param_patt.loc4_27.2 (constants.%a.param_patt.dac)]
// CHECK:STDOUT:   %a.patt.loc4_27.2: @At1.%pattern_type (%pattern_type.51d1c4.1) = wrapper_binding_pattern a, %a.param_patt.loc4_27.2 [template = %a.patt.loc4_27.2 (constants.%a.patt.46c)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %T.loc4_18.1 [template = %require_complete (constants.%require_complete.944)]
// CHECK:STDOUT:   %.loc5_13.3: <instruction> = index_action %a.ref, %int_1 [template]
// CHECK:STDOUT:   %.loc5_13.4: type = type_of_inst %.loc5_13.3 [template = %.loc5_13.4 (constants.%.2dd)]
// CHECK:STDOUT:   %.loc5_13.5: @At1.%.loc5_13.4 (%.2dd) = splice_inst %.loc5_13.3 [template = %.loc5_13.5 (constants.%.61f)]
// CHECK:STDOUT:   %.loc5_14.3: <instruction> = convert_action %.loc5_13.2, constants.%i32, element10 [template]
// CHECK:STDOUT:   %.loc5_14.4: %i32 = splice_inst %.loc5_14.3 [template = %.loc5_14.4 (constants.%.25d)]
// CHECK:STDOUT:   %.loc5_14.5: <instruction> = destroy_temporaries_action (%.loc5_14.3, %.loc5_13.3), invalid [template]
// CHECK:STDOUT:   %.loc5_14.6: %empty_tuple.type = splice_inst %.loc5_14.5 [template = %.loc5_14.6 (constants.%.bd2)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: @At1.%T.loc4_18.1 (%T.67db0b.1)) -> out %return.param: %i32 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %a.ref: @At1.%T.loc4_18.1 (%T.67db0b.1) = name_ref a, %a
// CHECK:STDOUT:     %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:     %.loc5_13.1: type = type_of_inst %.loc5_13.3 [template = %.loc5_13.4 (constants.%.2dd)]
// CHECK:STDOUT:     %.loc5_13.2: @At1.%.loc5_13.4 (%.2dd) = splice_inst %.loc5_13.3 [template = %.loc5_13.5 (constants.%.61f)]
// CHECK:STDOUT:     %.loc5_14.1: %i32 = splice_inst %.loc5_14.3 [template = %.loc5_14.4 (constants.%.25d)]
// CHECK:STDOUT:     %.loc5_14.2: %empty_tuple.type = splice_inst %.loc5_14.5 [template = %.loc5_14.6 (constants.%.bd2)]
// CHECK:STDOUT:     return %.loc5_14.1
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @At1(constants.%T.67db0b.1) {
// CHECK:STDOUT:   %T.patt.loc4_18.2 => constants.%T.patt.3a0592.1
// CHECK:STDOUT:   %T.loc4_18.1 => constants.%T.67db0b.1
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.51d1c4.1
// CHECK:STDOUT:   %a.param_patt.loc4_27.2 => constants.%a.param_patt.dac
// CHECK:STDOUT:   %a.patt.loc4_27.2 => constants.%a.patt.46c
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @At1(constants.%Array.95c) {
// CHECK:STDOUT:   %T.patt.loc4_18.2 => constants.%T.patt.3a0592.1
// CHECK:STDOUT:   %T.loc4_18.1 => constants.%Array.95c
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.d4e
// CHECK:STDOUT:   %a.param_patt.loc4_27.2 => constants.%a.param_patt.9c8
// CHECK:STDOUT:   %a.patt.loc4_27.2 => constants.%a.patt.2dc
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.4fe
// CHECK:STDOUT:   %.loc5_13.3 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc5_13.4 => constants.%i32
// CHECK:STDOUT:   %.loc5_13.5 => <not constant>
// CHECK:STDOUT:   %.loc5_14.3 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc5_14.4 => <not constant>
// CHECK:STDOUT:   %.loc5_14.5 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc5_14.6 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- fail_todo_index_class_with_index_with.carbon = $fail_todo_index_class_with_index_with
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen.e58: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.9a5: type = pattern_type type [concrete]
// CHECK:STDOUT:   %Vec.type: type = parameterized_class_name_type @Vec [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Vec.generic: %Vec.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %IndexWith.type.dc4: type = facet_type <@IndexWith, @IndexWith(%i32)> [concrete]
// CHECK:STDOUT:   %i.param_patt: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %struct_type.tag: type = struct_type {.tag: %i32} [concrete]
// CHECK:STDOUT:   %complete_type.89d: <witness> = complete_type_witness %struct_type.tag [concrete]
// CHECK:STDOUT:   %T.patt.3a0592.2: %pattern_type.9a5 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.67db0b.2: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %.ab6: type = type_of_inst @Get.%.loc13_34.1 [template]
// CHECK:STDOUT:   %.8d5: %.ab6 = splice_inst @Get.%.loc13_34.1 [template]
// CHECK:STDOUT:   %.5372ba.1: type = splice_inst @Get.%.loc13_34.4 [template]
// CHECK:STDOUT:   %pattern_type.fcb8f3.1: type = pattern_type %.5372ba.1 [template]
// CHECK:STDOUT:   %v.param_patt.fff943.1: %pattern_type.fcb8f3.1 = value_param_pattern [template]
// CHECK:STDOUT:   %v.patt.1c7111.1: %pattern_type.fcb8f3.1 = wrapper_binding_pattern v, %v.param_patt.fff943.1 [template]
// CHECK:STDOUT:   %i.patt.ff5403.2: %pattern_type.d94 = wrapper_binding_pattern i, %i.param_patt [concrete]
// CHECK:STDOUT:   %.2a0: <instruction> = call_action (%Vec.generic, %T.67db0b.2), false [template]
// CHECK:STDOUT:   %.7e0: type = type_of_inst %.2a0 [template]
// CHECK:STDOUT:   %.b8e: %.7e0 = splice_inst %.2a0 [template]
// CHECK:STDOUT:   %.c8c: <instruction> = convert_to_value_action %.b8e, type [template]
// CHECK:STDOUT:   %.5372ba.2: type = splice_inst %.c8c [template]
// CHECK:STDOUT:   %pattern_type.fcb8f3.2: type = pattern_type %.5372ba.2 [template]
// CHECK:STDOUT:   %v.param_patt.fff943.2: %pattern_type.fcb8f3.2 = value_param_pattern [template]
// CHECK:STDOUT:   %v.patt.1c7111.2: %pattern_type.fcb8f3.2 = wrapper_binding_pattern v, %v.param_patt.fff943.2 [template]
// CHECK:STDOUT:   %Get.type: type = fn_type @Get [concrete]
// CHECK:STDOUT:   %Get: %Get.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.cb0: <witness> = require_complete_type %.5372ba.1 [template]
// CHECK:STDOUT:   %.2dd: type = type_of_inst @Get.%.loc14_13.3 [template]
// CHECK:STDOUT:   %.61f: %.2dd = splice_inst @Get.%.loc14_13.3 [template]
// CHECK:STDOUT:   %.25d: %i32 = splice_inst @Get.%.loc14_14.3 [template]
// CHECK:STDOUT:   %.bd2: %empty_tuple.type = splice_inst @Get.%.loc14_14.5 [template]
// CHECK:STDOUT:   %Vec.62791b.1: type = class_type @Vec, @Vec(bool) [concrete]
// CHECK:STDOUT:   %pattern_type.d31: type = pattern_type %Vec.62791b.1 [concrete]
// CHECK:STDOUT:   %v.param_patt.4c9: %pattern_type.d31 = value_param_pattern [concrete]
// CHECK:STDOUT:   %v.patt.4fa: %pattern_type.d31 = wrapper_binding_pattern v, %v.param_patt.4c9 [concrete]
// CHECK:STDOUT:   %inst.class_type: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %Vec.62791b.2: type = class_type @Vec, @Vec(bool) [concrete = %Vec.62791b.1]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.726: type = splice_block %Vec.62791b.1 [concrete = %Vec.62791b.1] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %IndexWith.impl_witness.b18: <witness> = impl_witness @Vec.as.IndexWith.impl.%IndexWith.impl_witness_table, @Vec.as.IndexWith.impl(bool) [concrete]
// CHECK:STDOUT:   %IndexWith.facet.845: %IndexWith.type.dc4 = facet_value %Vec.62791b.1, (%IndexWith.impl_witness.b18) [concrete]
// CHECK:STDOUT:   %IndexWith.WithSelf.At.type.db2: type = fn_type @IndexWith.WithSelf.At, @IndexWith.WithSelf(%i32, %IndexWith.facet.845) [concrete]
// CHECK:STDOUT:   %.ae1: type = fn_type_with_self_type %IndexWith.WithSelf.At.type.db2, %IndexWith.facet.845 [concrete]
// CHECK:STDOUT:   %Vec.as.IndexWith.impl.At.type.143: type = fn_type @Vec.as.IndexWith.impl.At, @Vec.as.IndexWith.impl(bool) [concrete]
// CHECK:STDOUT:   %Vec.as.IndexWith.impl.At.1be: %Vec.as.IndexWith.impl.At.type.143 = struct_value () [concrete]
// CHECK:STDOUT:   %Vec.as.IndexWith.impl.At.specific_fn: <specific function> = specific_function %Vec.as.IndexWith.impl.At.1be, @Vec.as.IndexWith.impl.At(bool) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.d85: init %i32 = splice_block %Vec.as.IndexWith.impl.At.call {
// CHECK:STDOUT:       %.149: %Vec.62791b.1 = specific_inst @Get.%v.ref, @Get(bool)
// CHECK:STDOUT:       %impl.elem1.c5b: %.ae1 = impl_witness_access %IndexWith.impl_witness.b18, element1 [concrete = %Vec.as.IndexWith.impl.At.1be]
// CHECK:STDOUT:       %bound_method.598: <bound method> = bound_method %.149, %impl.elem1.c5b
// CHECK:STDOUT:       %specific_fn: <specific function> = specific_function %impl.elem1.c5b, @Vec.as.IndexWith.impl.At(bool) [concrete = %Vec.as.IndexWith.impl.At.specific_fn]
// CHECK:STDOUT:       %bound_method.557: <bound method> = bound_method %.149, %specific_fn
// CHECK:STDOUT:       %Vec.as.IndexWith.impl.At.call: init %i32 = call %bound_method.557(%.149, @Get.%i.ref)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.f7e: init %i32 = splice_block %.d85 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Get.decl: %Get.type = fn_decl @Get [concrete = constants.%Get] {
// CHECK:STDOUT:     %T.patt.loc13_18.1: %pattern_type.9a5 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc13_18.2 (constants.%T.patt.3a0592.2)]
// CHECK:STDOUT:     %v.param_patt.loc13_27.1: @Get.%pattern_type (%pattern_type.fcb8f3.1) = value_param_pattern [template = %v.param_patt.loc13_27.2 (constants.%v.param_patt.fff943.1)]
// CHECK:STDOUT:     %v.patt.loc13_27.1: @Get.%pattern_type (%pattern_type.fcb8f3.1) = wrapper_binding_pattern v, %v.param_patt.loc13_27.1 [template = %v.patt.loc13_27.2 (constants.%v.patt.1c7111.1)]
// CHECK:STDOUT:     %i.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%i.param_patt]
// CHECK:STDOUT:     %i.patt: %pattern_type.d94 = wrapper_binding_pattern i, %i.param_patt [concrete = constants.%i.patt.ff5403.2]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc13_48 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc13_48: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc13_48: Core.Form = init_form %i32.loc13_48 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %.loc13_20.1: type = splice_block %.loc13_20.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen.e58]
// CHECK:STDOUT:       %.loc13_20.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc13_18.2: type = symbolic_binding T, 0, template [template = %T.loc13_18.1 (constants.%T.67db0b.2)]
// CHECK:STDOUT:     %v.param: @Get.%.loc13_34.5 (%.5372ba.1) = value_param call_param0
// CHECK:STDOUT:     %.loc13_34.6: type = splice_block %.loc13_34.9 [template = %.loc13_34.5 (constants.%.5372ba.1)] {
// CHECK:STDOUT:       %Vec.ref: %Vec.type = name_ref Vec, file.%Vec.decl [concrete = constants.%Vec.generic]
// CHECK:STDOUT:       %T.ref: type = name_ref T, %T.loc13_18.2 [template = %T.loc13_18.1 (constants.%T.67db0b.2)]
// CHECK:STDOUT:       %.loc13_34.7: type = type_of_inst %.loc13_34.1 [template = %.loc13_34.2 (constants.%.ab6)]
// CHECK:STDOUT:       %.loc13_34.8: @Get.%.loc13_34.2 (%.ab6) = splice_inst %.loc13_34.1 [template = %.loc13_34.3 (constants.%.8d5)]
// CHECK:STDOUT:       %.loc13_34.9: type = splice_inst %.loc13_34.4 [template = %.loc13_34.5 (constants.%.5372ba.1)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %v: @Get.%.loc13_34.5 (%.5372ba.1) = wrapper_binding v, %v.param
// CHECK:STDOUT:     %i.param: %i32 = value_param call_param1
// CHECK:STDOUT:     %i32.loc13_40: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %i: %i32 = wrapper_binding i, %i.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param2
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Get(%T.loc13_18.2: type) {
// CHECK:STDOUT:   %T.patt.loc13_18.2: %pattern_type.9a5 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc13_18.2 (constants.%T.patt.3a0592.2)]
// CHECK:STDOUT:   %T.loc13_18.1: type = symbolic_binding T, 0, template [template = %T.loc13_18.1 (constants.%T.67db0b.2)]
// CHECK:STDOUT:   %.loc13_34.1: <instruction> = call_action (%Vec.ref, %T.ref), false [template]
// CHECK:STDOUT:   %.loc13_34.2: type = type_of_inst %.loc13_34.1 [template = %.loc13_34.2 (constants.%.ab6)]
// CHECK:STDOUT:   %.loc13_34.3: @Get.%.loc13_34.2 (%.ab6) = splice_inst %.loc13_34.1 [template = %.loc13_34.3 (constants.%.8d5)]
// CHECK:STDOUT:   %.loc13_34.4: <instruction> = convert_to_value_action %.loc13_34.8, type [template]
// CHECK:STDOUT:   %.loc13_34.5: type = splice_inst %.loc13_34.4 [template = %.loc13_34.5 (constants.%.5372ba.1)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %.loc13_34.5 [template = %pattern_type (constants.%pattern_type.fcb8f3.1)]
// CHECK:STDOUT:   %v.param_patt.loc13_27.2: @Get.%pattern_type (%pattern_type.fcb8f3.1) = value_param_pattern [template = %v.param_patt.loc13_27.2 (constants.%v.param_patt.fff943.1)]
// CHECK:STDOUT:   %v.patt.loc13_27.2: @Get.%pattern_type (%pattern_type.fcb8f3.1) = wrapper_binding_pattern v, %v.param_patt.loc13_27.2 [template = %v.patt.loc13_27.2 (constants.%v.patt.1c7111.1)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %.loc13_34.5 [template = %require_complete (constants.%require_complete.cb0)]
// CHECK:STDOUT:   %.loc14_13.3: <instruction> = index_action %v.ref, %i.ref [template]
// CHECK:STDOUT:   %.loc14_13.4: type = type_of_inst %.loc14_13.3 [template = %.loc14_13.4 (constants.%.2dd)]
// CHECK:STDOUT:   %.loc14_13.5: @Get.%.loc14_13.4 (%.2dd) = splice_inst %.loc14_13.3 [template = %.loc14_13.5 (constants.%.61f)]
// CHECK:STDOUT:   %.loc14_14.3: <instruction> = convert_action %.loc14_13.2, constants.%i32, element10 [template]
// CHECK:STDOUT:   %.loc14_14.4: %i32 = splice_inst %.loc14_14.3 [template = %.loc14_14.4 (constants.%.25d)]
// CHECK:STDOUT:   %.loc14_14.5: <instruction> = destroy_temporaries_action (%.loc14_14.3, %.loc14_13.3), invalid [template]
// CHECK:STDOUT:   %.loc14_14.6: %empty_tuple.type = splice_inst %.loc14_14.5 [template = %.loc14_14.6 (constants.%.bd2)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%v.param: @Get.%.loc13_34.5 (%.5372ba.1), %i.param: %i32) -> out %return.param: %i32 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %v.ref: @Get.%.loc13_34.5 (%.5372ba.1) = name_ref v, %v
// CHECK:STDOUT:     %i.ref: %i32 = name_ref i, %i
// CHECK:STDOUT:     %.loc14_13.1: type = type_of_inst %.loc14_13.3 [template = %.loc14_13.4 (constants.%.2dd)]
// CHECK:STDOUT:     %.loc14_13.2: @Get.%.loc14_13.4 (%.2dd) = splice_inst %.loc14_13.3 [template = %.loc14_13.5 (constants.%.61f)]
// CHECK:STDOUT:     %.loc14_14.1: %i32 = splice_inst %.loc14_14.3 [template = %.loc14_14.4 (constants.%.25d)]
// CHECK:STDOUT:     %.loc14_14.2: %empty_tuple.type = splice_inst %.loc14_14.5 [template = %.loc14_14.6 (constants.%.bd2)]
// CHECK:STDOUT:     return %.loc14_14.1
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Get(constants.%T.67db0b.2) {
// CHECK:STDOUT:   %T.patt.loc13_18.2 => constants.%T.patt.3a0592.2
// CHECK:STDOUT:   %T.loc13_18.1 => constants.%T.67db0b.2
// CHECK:STDOUT:   %.loc13_34.1 => constants.%.2a0
// CHECK:STDOUT:   %.loc13_34.2 => constants.%.7e0
// CHECK:STDOUT:   %.loc13_34.3 => constants.%.b8e
// CHECK:STDOUT:   %.loc13_34.4 => constants.%.c8c
// CHECK:STDOUT:   %.loc13_34.5 => constants.%.5372ba.2
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.fcb8f3.2
// CHECK:STDOUT:   %v.param_patt.loc13_27.2 => constants.%v.param_patt.fff943.2
// CHECK:STDOUT:   %v.patt.loc13_27.2 => constants.%v.patt.1c7111.2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Get(bool) {
// CHECK:STDOUT:   %T.patt.loc13_18.2 => constants.%T.patt.3a0592.2
// CHECK:STDOUT:   %T.loc13_18.1 => bool
// CHECK:STDOUT:   %.loc13_34.1 => constants.%inst.class_type
// CHECK:STDOUT:   %.loc13_34.2 => type
// CHECK:STDOUT:   %.loc13_34.3 => constants.%Vec.62791b.1
// CHECK:STDOUT:   %.loc13_34.4 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc13_34.5 => constants.%Vec.62791b.1
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.d31
// CHECK:STDOUT:   %v.param_patt.loc13_27.2 => constants.%v.param_patt.4c9
// CHECK:STDOUT:   %v.patt.loc13_27.2 => constants.%v.patt.4fa
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.89d
// CHECK:STDOUT:   %.loc14_13.3 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc14_13.4 => constants.%i32
// CHECK:STDOUT:   %.loc14_13.5 => <not constant>
// CHECK:STDOUT:   %.loc14_14.3 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc14_14.4 => <not constant>
// CHECK:STDOUT:   %.loc14_14.5 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc14_14.6 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- tuple_index_associated_type.carbon = $tuple_index_associated_type
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Container.type: type = facet_type <@Container> [concrete]
// CHECK:STDOUT:   %Container.assoc_type: type = assoc_entity_type @Container [concrete]
// CHECK:STDOUT:   %assoc0.318: %Container.assoc_type = assoc_entity element0, @Container.WithSelf.%Elem [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %assoc1: %Container.assoc_type = assoc_entity element1, @Container.WithSelf.%Container.WithSelf.Get.decl [concrete]
// CHECK:STDOUT:   %Pairs: type = class_type @Pairs [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %tuple.type.35f: type = tuple_type (%i32, %i32) [concrete]
// CHECK:STDOUT:   %pattern_type.354: type = pattern_type %tuple.type.35f [concrete]
// CHECK:STDOUT:   %Container.impl_witness: <witness> = impl_witness @Pairs.as.Container.impl.%Container.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.333: type = pattern_type %Pairs [concrete]
// CHECK:STDOUT:   %Pairs.as.Container.impl.Get.type: type = fn_type @Pairs.as.Container.impl.Get [concrete]
// CHECK:STDOUT:   %Pairs.as.Container.impl.Get: %Pairs.as.Container.impl.Get.type = struct_value () [concrete]
// CHECK:STDOUT:   %Container.facet.417: %Container.type = facet_value %Pairs, (%Container.impl_witness) [concrete]
// CHECK:STDOUT:   %Container.WithSelf.Get.type.fe0: type = fn_type @Container.WithSelf.Get, @Container.WithSelf(%Container.facet.417) [concrete]
// CHECK:STDOUT:   %struct_type.p.fe3: type = struct_type {.p: %tuple.type.35f} [concrete]
// CHECK:STDOUT:   %complete_type.bc9: <witness> = complete_type_witness %struct_type.p.fe3 [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.a1d: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.3c1: %Int.as.Copy.impl.Op.type.a1d = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.8af: <witness> = impl_witness imports.%Copy.impl_witness_table.f44, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %i32, (%Copy.impl_witness.8af) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.f76: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [concrete]
// CHECK:STDOUT:   %.2b9: type = fn_type_with_self_type %Copy.WithSelf.Op.type.f76, %Copy.facet [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.648: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.cae: %Int.as.Copy.impl.Op.type.648 = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.cae, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %.Self.frozen.e58: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.86b: type = pattern_type %Container.type [concrete]
// CHECK:STDOUT:   %T.patt.466: %pattern_type.86b = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.473: %Container.type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %T.as_type.612: type = facet_access_type %T.473 [template]
// CHECK:STDOUT:   %pattern_type.719: type = pattern_type %T.as_type.612 [template]
// CHECK:STDOUT:   %x.param_patt.4bb: %pattern_type.719 = value_param_pattern [template]
// CHECK:STDOUT:   %x.patt.644: %pattern_type.719 = wrapper_binding_pattern x, %x.param_patt.4bb [template]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %First.type: type = fn_type @First [concrete]
// CHECK:STDOUT:   %First: %First.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.b8c: <witness> = require_complete_type %T.as_type.612 [template]
// CHECK:STDOUT:   %.92e: type = type_of_inst @First.%.loc17_11.5 [template]
// CHECK:STDOUT:   %.76c: %.92e = splice_inst @First.%.loc17_11.5 [template]
// CHECK:STDOUT:   %.537: type = splice_inst @First.%.loc17_11.8 [template]
// CHECK:STDOUT:   %require_complete.cb0: <witness> = require_complete_type %.537 [template]
// CHECK:STDOUT:   %pattern_type.fcb: type = pattern_type %.537 [template]
// CHECK:STDOUT:   %e.patt.4c4: %pattern_type.fcb = value_binding_pattern e [template]
// CHECK:STDOUT:   %.1c3: type = type_of_inst @First.%.loc17_20.3 [template]
// CHECK:STDOUT:   %.3a7: %.1c3 = splice_inst @First.%.loc17_20.3 [template]
// CHECK:STDOUT:   %.c54: type = type_of_inst @First.%.loc17_25.4 [template]
// CHECK:STDOUT:   %.424: %.c54 = splice_inst @First.%.loc17_25.4 [template]
// CHECK:STDOUT:   %.739: %.537 = splice_inst @First.%.loc17_25.7 [template]
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %.a9b: type = type_of_inst @First.%.loc18_11.3 [template]
// CHECK:STDOUT:   %.f4b: %.a9b = splice_inst @First.%.loc18_11.3 [template]
// CHECK:STDOUT:   %.25d: %i32 = splice_inst @First.%.loc18_13.3 [template]
// CHECK:STDOUT:   %.82ff: %empty_tuple.type = splice_inst @First.%.loc18_13.5 [template]
// CHECK:STDOUT:   %x.param_patt.d84: %pattern_type.333 = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.a01: %pattern_type.333 = wrapper_binding_pattern x, %x.param_patt.d84 [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.4e3: type = splice_block %impl.elem0.c75 [concrete = %tuple.type.35f] {
// CHECK:STDOUT:       %as_type.eaa: type = facet_access_type %Container.facet.417 [concrete = %Pairs]
// CHECK:STDOUT:       %.cd3: type = converted %Container.facet.417, %as_type.eaa [concrete = %Pairs]
// CHECK:STDOUT:       %Elem.ref: %Container.assoc_type = name_ref Elem, @Elem.%assoc0 [concrete = %assoc0.318]
// CHECK:STDOUT:       %impl.elem0.c75: type = impl_witness_access %Container.impl_witness, element0 [concrete = %tuple.type.35f]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.d50: type = splice_block %tuple.type.35f [concrete = %tuple.type.35f] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %complete_type.fa7: <witness> = complete_type_witness %tuple.type.35f [concrete]
// CHECK:STDOUT:   %e.patt.e7a: %pattern_type.354 = value_binding_pattern e [concrete]
// CHECK:STDOUT:   %.28f: type = fn_type_with_self_type %Container.WithSelf.Get.type.fe0, %Container.facet.417 [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.4be: <bound method> = splice_block %bound_method.286 {
// CHECK:STDOUT:       %.6f6: %Pairs = specific_inst @First.%x.ref, @First(%Container.facet.417)
// CHECK:STDOUT:       %Get.ref: %Container.assoc_type = name_ref Get, @Container.WithSelf.%assoc1 [concrete = %assoc1]
// CHECK:STDOUT:       %impl.elem1: %.28f = impl_witness_access %Container.impl_witness, element1 [concrete = %Pairs.as.Container.impl.Get]
// CHECK:STDOUT:       %bound_method.286: <bound method> = bound_method %.6f6, %impl.elem1
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.1c1: init %tuple.type.35f = splice_block %Pairs.as.Container.impl.Get.call {
// CHECK:STDOUT:       %.905: ref %tuple.type.35f = temporary_storage
// CHECK:STDOUT:       %Pairs.as.Container.impl.Get.call: init %tuple.type.35f to %.905 = call %.4be(%.6f6)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.5: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.499: %tuple.type.35f = splice_block %tuple.f69 {
// CHECK:STDOUT:       %.a57: ref %tuple.type.35f = temporary %.905, %.1c1
// CHECK:STDOUT:       %tuple.elem0.aed: ref %i32 = tuple_access %.a57, element0
// CHECK:STDOUT:       %.82b: %i32 = acquire_value %tuple.elem0.aed
// CHECK:STDOUT:       %tuple.elem1: ref %i32 = tuple_access %.a57, element1
// CHECK:STDOUT:       %.492: %i32 = acquire_value %tuple.elem1
// CHECK:STDOUT:       %tuple.f69: %tuple.type.35f = tuple_value (%.82b, %.492)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.6: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.589: %i32 = splice_block %tuple.elem0.939 {
// CHECK:STDOUT:       %.427: %tuple.type.35f = specific_inst @First.%e.ref, @First(%Container.facet.417)
// CHECK:STDOUT:       %tuple.elem0.939: %i32 = tuple_access %.427, element0
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.7: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.d44: init %i32 = splice_block %Int.as.Copy.impl.Op.call {
// CHECK:STDOUT:       %impl.elem0.5a8: %.2b9 = impl_witness_access %Copy.impl_witness.8af, element0 [concrete = %Int.as.Copy.impl.Op.cae]
// CHECK:STDOUT:       %bound_method.b11: <bound method> = bound_method %.589, %impl.elem0.5a8
// CHECK:STDOUT:       %specific_fn: <specific function> = specific_function %impl.elem0.5a8, @Int.as.Copy.impl.Op(%int_32) [concrete = %Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:       %bound_method.a5e: <bound method> = bound_method %.589, %specific_fn
// CHECK:STDOUT:       %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.a5e(%.589)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc17_25.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc17_25.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c2b: %Destroy.type = facet_value %i32, (%DestroyImpl.impl_witness.077, %custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.ec1: %SubobjectDestroy.type = facet_value %tuple.type.35f, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.df1: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.ec1) [concrete]
// CHECK:STDOUT:   %Destroy.facet.58e5d9.1: %Destroy.type = facet_value %tuple.type.35f, (%DestroyImpl.impl_witness.df1, %custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.8: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.d7f: init %empty_tuple.type = splice_block %SelfDestruct.call {
// CHECK:STDOUT:       %Destroy.facet.58e5d9.2: %Destroy.type = facet_value %tuple.type.35f, (%DestroyImpl.impl_witness.df1, %custom_witness.b80ef6.2) [concrete = %Destroy.facet.58e5d9.1]
// CHECK:STDOUT:       %.d23279.1: %Destroy.type = converted %tuple.type.35f, %Destroy.facet.58e5d9.2 [concrete = %Destroy.facet.58e5d9.1]
// CHECK:STDOUT:       %Destroy.facet.58e5d9.3: %Destroy.type = facet_value %tuple.type.35f, (%DestroyImpl.impl_witness.df1, %custom_witness.b80ef6.2) [concrete = %Destroy.facet.58e5d9.1]
// CHECK:STDOUT:       %.d23279.2: %Destroy.type = converted %tuple.type.35f, %Destroy.facet.58e5d9.3 [concrete = %Destroy.facet.58e5d9.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn.269a2a.2(%.a57)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.72f: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.a1d) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.3c1)]
// CHECK:STDOUT:   %Copy.impl_witness_table.f44 = impl_witness_table (%Core.import_ref.72f), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %First.decl: %First.type = fn_decl @First [concrete = constants.%First] {
// CHECK:STDOUT:     %T.patt.loc16_20.1: %pattern_type.86b = symbolic_binding_pattern T, 0, template [template = %T.patt.loc16_20.2 (constants.%T.patt.466)]
// CHECK:STDOUT:     %x.param_patt.loc16_34.1: @First.%pattern_type.loc16 (%pattern_type.719) = value_param_pattern [template = %x.param_patt.loc16_34.2 (constants.%x.param_patt.4bb)]
// CHECK:STDOUT:     %x.patt.loc16_34.1: @First.%pattern_type.loc16 (%pattern_type.719) = wrapper_binding_pattern x, %x.param_patt.loc16_34.1 [template = %x.patt.loc16_34.2 (constants.%x.patt.644)]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc16_42: Core.Form = init_form %i32 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %.loc16_22: type = splice_block %Container.ref [concrete = constants.%Container.type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen.e58]
// CHECK:STDOUT:       %Container.ref: type = name_ref Container, file.%Container.decl [concrete = constants.%Container.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc16_20.2: %Container.type = symbolic_binding T, 0, template [template = %T.loc16_20.1 (constants.%T.473)]
// CHECK:STDOUT:     %x.param: @First.%T.as_type.loc16_36.1 (%T.as_type.612) = value_param call_param0
// CHECK:STDOUT:     %.loc16_36.1: type = splice_block %.loc16_36.2 [template = %T.as_type.loc16_36.1 (constants.%T.as_type.612)] {
// CHECK:STDOUT:       %T.ref.loc16: %Container.type = name_ref T, %T.loc16_20.2 [template = %T.loc16_20.1 (constants.%T.473)]
// CHECK:STDOUT:       %T.as_type.loc16_36.2: type = facet_access_type %T.ref.loc16 [template = %T.as_type.loc16_36.1 (constants.%T.as_type.612)]
// CHECK:STDOUT:       %.loc16_36.2: type = converted %T.ref.loc16, %T.as_type.loc16_36.2 [template = %T.as_type.loc16_36.1 (constants.%T.as_type.612)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %x: @First.%T.as_type.loc16_36.1 (%T.as_type.612) = wrapper_binding x, %x.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @First(%T.loc16_20.2: %Container.type) {
// CHECK:STDOUT:   %T.patt.loc16_20.2: %pattern_type.86b = symbolic_binding_pattern T, 0, template [template = %T.patt.loc16_20.2 (constants.%T.patt.466)]
// CHECK:STDOUT:   %T.loc16_20.1: %Container.type = symbolic_binding T, 0, template [template = %T.loc16_20.1 (constants.%T.473)]
// CHECK:STDOUT:   %T.as_type.loc16_36.1: type = facet_access_type %T.loc16_20.1 [template = %T.as_type.loc16_36.1 (constants.%T.as_type.612)]
// CHECK:STDOUT:   %pattern_type.loc16: type = pattern_type %T.as_type.loc16_36.1 [template = %pattern_type.loc16 (constants.%pattern_type.719)]
// CHECK:STDOUT:   %x.param_patt.loc16_34.2: @First.%pattern_type.loc16 (%pattern_type.719) = value_param_pattern [template = %x.param_patt.loc16_34.2 (constants.%x.param_patt.4bb)]
// CHECK:STDOUT:   %x.patt.loc16_34.2: @First.%pattern_type.loc16 (%pattern_type.719) = wrapper_binding_pattern x, %x.param_patt.loc16_34.2 [template = %x.patt.loc16_34.2 (constants.%x.patt.644)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc16: <witness> = require_complete_type %T.as_type.loc16_36.1 [template = %require_complete.loc16 (constants.%require_complete.b8c)]
// CHECK:STDOUT:   %.loc17_11.5: <instruction> = access_member_action %T.ref.loc17, Elem [template]
// CHECK:STDOUT:   %.loc17_11.6: type = type_of_inst %.loc17_11.5 [template = %.loc17_11.6 (constants.%.92e)]
// CHECK:STDOUT:   %.loc17_11.7: @First.%.loc17_11.6 (%.92e) = splice_inst %.loc17_11.5 [template = %.loc17_11.7 (constants.%.76c)]
// CHECK:STDOUT:   %.loc17_11.8: <instruction> = convert_to_value_action %.loc17_11.3, type [template]
// CHECK:STDOUT:   %.loc17_11.9: type = splice_inst %.loc17_11.8 [template = %.loc17_11.9 (constants.%.537)]
// CHECK:STDOUT:   %require_complete.loc17: <witness> = require_complete_type %.loc17_11.9 [template = %require_complete.loc17 (constants.%require_complete.cb0)]
// CHECK:STDOUT:   %pattern_type.loc17: type = pattern_type %.loc17_11.9 [template = %pattern_type.loc17 (constants.%pattern_type.fcb)]
// CHECK:STDOUT:   %e.patt.loc17_8.2: @First.%pattern_type.loc17 (%pattern_type.fcb) = value_binding_pattern e [template = %e.patt.loc17_8.2 (constants.%e.patt.4c4)]
// CHECK:STDOUT:   %.loc17_20.3: <instruction> = access_member_action %x.ref, Get [template]
// CHECK:STDOUT:   %.loc17_20.4: type = type_of_inst %.loc17_20.3 [template = %.loc17_20.4 (constants.%.1c3)]
// CHECK:STDOUT:   %.loc17_20.5: @First.%.loc17_20.4 (%.1c3) = splice_inst %.loc17_20.3 [template = %.loc17_20.5 (constants.%.3a7)]
// CHECK:STDOUT:   %.loc17_25.4: <instruction> = call_action (%.loc17_20.2), false [template]
// CHECK:STDOUT:   %.loc17_25.5: type = type_of_inst %.loc17_25.4 [template = %.loc17_25.5 (constants.%.c54)]
// CHECK:STDOUT:   %.loc17_25.6: @First.%.loc17_25.5 (%.c54) = splice_inst %.loc17_25.4 [template = %.loc17_25.6 (constants.%.424)]
// CHECK:STDOUT:   %.loc17_25.7: <instruction> = convert_to_value_action %.loc17_25.2, %.loc17_11.9 [template]
// CHECK:STDOUT:   %.loc17_25.8: @First.%.loc17_11.9 (%.537) = splice_inst %.loc17_25.7 [template = %.loc17_25.8 (constants.%.739)]
// CHECK:STDOUT:   %.loc18_11.3: <instruction> = tuple_index_action %e.ref, %int_0 [template]
// CHECK:STDOUT:   %.loc18_11.4: type = type_of_inst %.loc18_11.3 [template = %.loc18_11.4 (constants.%.a9b)]
// CHECK:STDOUT:   %.loc18_11.5: @First.%.loc18_11.4 (%.a9b) = splice_inst %.loc18_11.3 [template = %.loc18_11.5 (constants.%.f4b)]
// CHECK:STDOUT:   %.loc18_13.3: <instruction> = convert_action %.loc18_11.2, constants.%i32, element10 [template]
// CHECK:STDOUT:   %.loc18_13.4: %i32 = splice_inst %.loc18_13.3 [template = %.loc18_13.4 (constants.%.25d)]
// CHECK:STDOUT:   %.loc18_13.5: <instruction> = destroy_temporaries_action (%.loc18_13.3, %.loc18_11.3, %.loc17_25.7, %.loc17_25.4, %.loc17_20.3, %.loc17_11.5), invalid [template]
// CHECK:STDOUT:   %.loc18_13.6: %empty_tuple.type = splice_inst %.loc18_13.5 [template = %.loc18_13.6 (constants.%.82ff)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: @First.%T.as_type.loc16_36.1 (%T.as_type.612)) -> out %return.param: %i32 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %x.ref: @First.%T.as_type.loc16_36.1 (%T.as_type.612) = name_ref x, %x
// CHECK:STDOUT:     %.loc17_20.1: type = type_of_inst %.loc17_20.3 [template = %.loc17_20.4 (constants.%.1c3)]
// CHECK:STDOUT:     %.loc17_20.2: @First.%.loc17_20.4 (%.1c3) = splice_inst %.loc17_20.3 [template = %.loc17_20.5 (constants.%.3a7)]
// CHECK:STDOUT:     %.loc17_25.1: type = type_of_inst %.loc17_25.4 [template = %.loc17_25.5 (constants.%.c54)]
// CHECK:STDOUT:     %.loc17_25.2: @First.%.loc17_25.5 (%.c54) = splice_inst %.loc17_25.4 [template = %.loc17_25.6 (constants.%.424)]
// CHECK:STDOUT:     %.loc17_25.3: @First.%.loc17_11.9 (%.537) = splice_inst %.loc17_25.7 [template = %.loc17_25.8 (constants.%.739)]
// CHECK:STDOUT:     %.loc17_11.1: type = splice_block %.loc17_11.4 [template = %.loc17_11.9 (constants.%.537)] {
// CHECK:STDOUT:       %T.ref.loc17: %Container.type = name_ref T, %T.loc16_20.2 [template = %T.loc16_20.1 (constants.%T.473)]
// CHECK:STDOUT:       %.loc17_11.2: type = type_of_inst %.loc17_11.5 [template = %.loc17_11.6 (constants.%.92e)]
// CHECK:STDOUT:       %.loc17_11.3: @First.%.loc17_11.6 (%.92e) = splice_inst %.loc17_11.5 [template = %.loc17_11.7 (constants.%.76c)]
// CHECK:STDOUT:       %.loc17_11.4: type = splice_inst %.loc17_11.8 [template = %.loc17_11.9 (constants.%.537)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %e: @First.%.loc17_11.9 (%.537) = wrapper_binding e, %.loc17_25.3
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %e.patt.loc17_8.1: @First.%pattern_type.loc17 (%pattern_type.fcb) = value_binding_pattern e [template = %e.patt.loc17_8.2 (constants.%e.patt.4c4)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %e.ref: @First.%.loc17_11.9 (%.537) = name_ref e, %e
// CHECK:STDOUT:     %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0]
// CHECK:STDOUT:     %.loc18_11.1: type = type_of_inst %.loc18_11.3 [template = %.loc18_11.4 (constants.%.a9b)]
// CHECK:STDOUT:     %.loc18_11.2: @First.%.loc18_11.4 (%.a9b) = splice_inst %.loc18_11.3 [template = %.loc18_11.5 (constants.%.f4b)]
// CHECK:STDOUT:     %.loc18_13.1: %i32 = splice_inst %.loc18_13.3 [template = %.loc18_13.4 (constants.%.25d)]
// CHECK:STDOUT:     %.loc18_13.2: %empty_tuple.type = splice_inst %.loc18_13.5 [template = %.loc18_13.6 (constants.%.82ff)]
// CHECK:STDOUT:     return %.loc18_13.1
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_25.1(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_25.2(%self.param: ref %tuple.type.35f) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1]
// CHECK:STDOUT:   %tuple.elem1: ref %i32 = tuple_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc17_25.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc17_25.1: %Destroy.type = converted constants.%i32, %Destroy.facet.loc17_25.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc17_25.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc17_25.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc17_25.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc17_25.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%tuple.elem1)
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0]
// CHECK:STDOUT:   %tuple.elem0: ref %i32 = tuple_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc17_25.3: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc17_25.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc17_25.3 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc17_25.4: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc17_25.4: %Destroy.type = converted constants.%i32, %Destroy.facet.loc17_25.4 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc17_25.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%tuple.elem0)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @First(constants.%T.473) {
// CHECK:STDOUT:   %T.patt.loc16_20.2 => constants.%T.patt.466
// CHECK:STDOUT:   %T.loc16_20.1 => constants.%T.473
// CHECK:STDOUT:   %T.as_type.loc16_36.1 => constants.%T.as_type.612
// CHECK:STDOUT:   %pattern_type.loc16 => constants.%pattern_type.719
// CHECK:STDOUT:   %x.param_patt.loc16_34.2 => constants.%x.param_patt.4bb
// CHECK:STDOUT:   %x.patt.loc16_34.2 => constants.%x.patt.644
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @First(constants.%Container.facet.417) {
// CHECK:STDOUT:   %T.patt.loc16_20.2 => constants.%T.patt.466
// CHECK:STDOUT:   %T.loc16_20.1 => constants.%Container.facet.417
// CHECK:STDOUT:   %T.as_type.loc16_36.1 => constants.%Pairs
// CHECK:STDOUT:   %pattern_type.loc16 => constants.%pattern_type.333
// CHECK:STDOUT:   %x.param_patt.loc16_34.2 => constants.%x.param_patt.d84
// CHECK:STDOUT:   %x.patt.loc16_34.2 => constants.%x.patt.a01
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc16 => constants.%complete_type.bc9
// CHECK:STDOUT:   %.loc17_11.5 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc17_11.6 => type
// CHECK:STDOUT:   %.loc17_11.7 => constants.%tuple.type.35f
// CHECK:STDOUT:   %.loc17_11.8 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc17_11.9 => constants.%tuple.type.35f
// CHECK:STDOUT:   %require_complete.loc17 => constants.%complete_type.fa7
// CHECK:STDOUT:   %pattern_type.loc17 => constants.%pattern_type.354
// CHECK:STDOUT:   %e.patt.loc17_8.2 => constants.%e.patt.e7a
// CHECK:STDOUT:   %.loc17_20.3 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc17_20.4 => <bound method>
// CHECK:STDOUT:   %.loc17_20.5 => <not constant>
// CHECK:STDOUT:   %.loc17_25.4 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc17_25.5 => constants.%tuple.type.35f
// CHECK:STDOUT:   %.loc17_25.6 => <not constant>
// CHECK:STDOUT:   %.loc17_25.7 => constants.%inst.splice_block.426619.5
// CHECK:STDOUT:   %.loc17_25.8 => <not constant>
// CHECK:STDOUT:   %.loc18_11.3 => constants.%inst.splice_block.426619.6
// CHECK:STDOUT:   %.loc18_11.4 => constants.%i32
// CHECK:STDOUT:   %.loc18_11.5 => <not constant>
// CHECK:STDOUT:   %.loc18_13.3 => constants.%inst.splice_block.426619.7
// CHECK:STDOUT:   %.loc18_13.4 => <not constant>
// CHECK:STDOUT:   %.loc18_13.5 => constants.%inst.splice_block.426619.8
// CHECK:STDOUT:   %.loc18_13.6 => <not constant>
// CHECK:STDOUT: }
// CHECK:STDOUT:
