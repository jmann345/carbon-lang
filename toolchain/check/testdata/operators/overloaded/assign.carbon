// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/operators/overloaded/assign.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/operators/overloaded/assign.carbon

// --- types.carbon

library "[[@TEST_NAME]]";

class D {}

class C {
  var n: i32;
}

impl C as Core.AssignWith(C) {
  fn Op(ref self, other: C) { self.n = other.n; }
}

impl C as Core.AssignWith(D) {
  fn Op(ref self, unused other: D) { self.n = 0; }
}

// A class with no `Core.AssignWith` impl.
class Plain {
  var n: i32;
}

// A class with no `Core.AssignWith` impl that can be copied.
class Copyable {
  var n: i32;
  impl as Core.Copy {
    fn Op(self) -> Self { return {.n = self.n}; }
  }
}

// --- same_type.carbon

library "[[@TEST_NAME]]";

import library "types";

fn F(a: C*, b: C) {
  //@dump-sem-ir-begin
  *a = b;
  //@dump-sem-ir-end
}

// --- other_type.carbon

library "[[@TEST_NAME]]";

import library "types";

fn F(ref a: C, d: D) {
  //@dump-sem-ir-begin
  a = d;
  //@dump-sem-ir-end
}

// --- checked_generic.carbon

library "[[@TEST_NAME]]";

import library "types";

fn AssignSame[T: Core.Assign](ref dst: T, src: T) {
  //@dump-sem-ir-begin
  dst = src;
  //@dump-sem-ir-end
}

fn AssignFrom[U: type, T: Core.AssignWith(U)](ref dst: T, src: U) {
  dst = src;
}

fn G(ref a: C, b: C, d: D) {
  AssignSame(ref a, b);
  AssignFrom(ref a, d);
}

// --- no_impl_assigns_directly.carbon

library "[[@TEST_NAME]]";

import library "types";

fn F(ref p: Plain, ref t: (i32, i32)) {
  //@dump-sem-ir-begin
  p = {.n = 1};
  t = (3, 4);
  //@dump-sem-ir-end
}

// --- impl_for_other_type_only.carbon

library "[[@TEST_NAME]]";

import library "types";

class E {
  var n: i32;
}

impl E as Core.AssignWith(D) {
  fn Op(ref self, unused other: D) { self.n = 0; }
}

// `E` implements `AssignWith(D)` only, so a struct literal still initializes it
// directly.
fn F(ref e: E, d: D) {
  //@dump-sem-ir-begin
  e = {.n = 1};
  e = d;
  //@dump-sem-ir-end
}

// --- todo_assigned_above_impl.carbon

library "[[@TEST_NAME]]";

class C {
  var n: i32;
}

fn MakeC() -> C { return {.n = 1}; }

// TODO: Impl lookup does not find the impl below from here, so this assignment
// is performed directly and is not diagnosed. A use of any other operator above
// its impl is an error.
fn Before(ref c: C) {
  //@dump-sem-ir-begin
  c = MakeC();
  //@dump-sem-ir-end
}

impl C as Core.AssignWith(C) {
  fn Op(ref self, other: C) { self.n = other.n; }
}

fn After(ref c: C) {
  //@dump-sem-ir-begin
  c = MakeC();
  //@dump-sem-ir-end
}

// --- copyable.carbon

library "[[@TEST_NAME]]";

class K {
  var n: i32;

  impl as Core.Copy {
    fn Op(self) -> Self { return {.n = self.n}; }
  }
}

impl K as Core.AssignWith(K) {
  fn Op(ref self, other: K) { self.n = other.n; }
}

// --- todo_generic_without_assign_constraint.carbon

library "[[@TEST_NAME]]";

import library "copyable";

// TODO: `T` is not required to implement `Core.AssignWith(T)`, so the design
// rejects this assignment. It is performed directly, also when `T` is `K`.
fn CopyInto[T: Core.Copy](ref dst: T, src: T) {
  //@dump-sem-ir-begin
  dst = src;
  //@dump-sem-ir-end
}

fn F(ref a: K, b: K) {
  CopyInto(ref a, b);
}

// --- template_dependent_uses_impl.carbon

library "[[@TEST_NAME]]";

import library "copyable";

// Whether `T` implements `Core.AssignWith(T)` is known when the template is
// instantiated, so the assignment is decided then. The specific for `K` calls
// the `Op` of its `Core.AssignWith(K)` impl.
fn AssignTemplate[template T: type](ref dst: T, src: T) {
  //@dump-sem-ir-begin
  dst = src;
  //@dump-sem-ir-end
}

fn F(ref a: K, b: K) {
  AssignTemplate(ref a, b);
}

// --- template_no_impl_assigns_directly.carbon

library "[[@TEST_NAME]]";

import library "types";

// `Copyable` has no `Core.AssignWith` impl, so the specific for `Copyable`
// copies the right operand into the left one directly, as concrete code does.
fn AssignTemplate[template T: type](ref dst: T, src: T) {
  //@dump-sem-ir-begin
  dst = src;
  //@dump-sem-ir-end
}

fn F(ref a: Copyable, b: Copyable) {
  AssignTemplate(ref a, b);
}

// --- fail_template_uncopyable_on_instantiation.carbon

library "[[@TEST_NAME]]";

import library "types";

// `Plain` has neither a `Core.AssignWith` impl nor a `Core.Copy` impl, so the
// specific for `Plain` fails as the same statement does in concrete code.
fn AssignTemplate[template T: type](ref dst: T, src: T) {
  // CHECK:STDERR:        ╭─┤ fail_template_uncopyable_on_instantiation.carbon:[[@LINE+11]]:9
  // CHECK:STDERR: ->     │   dst = src;
  // CHECK:STDERR:        ·         ━┳━
  // CHECK:STDERR:        ·          ┗━━┫ error: cannot copy value of type `Plain` [CopyOfUncopyableType]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │   AssignTemplate(ref a, b);
  // CHECK:STDERR:        ·   ───────┬──────
  // CHECK:STDERR:        ·          ╰──┤ in monomorphization of `AssignTemplate(Plain)` here
  // CHECK:STDERR:        ·             │ [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  dst = src;
}

fn F(ref a: Plain, b: Plain) {
  AssignTemplate(ref a, b);
}

// --- fail_not_assignable.carbon

library "[[@TEST_NAME]]";

import library "types";

// The left operand is rejected, and the statement gets no second error: the
// copy of `b` is not checked.
fn F(a: C, b: C) {
  // CHECK:STDERR:        ╭─┤ fail_not_assignable.carbon:[[@LINE+6]]:3
  // CHECK:STDERR: ->     │   a = b;
  // CHECK:STDERR:        ·   ┳
  // CHECK:STDERR:        ·   ┗━━┫ error: expression is not assignable [AssignmentToNonAssignable]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  a = b;
}

// --- fail_no_impl_for_right_hand_type.carbon

library "[[@TEST_NAME]]";

import library "types";

class X {}

fn F(ref a: C, x: X) {
  // CHECK:STDERR:        ╭─┤ fail_no_impl_for_right_hand_type.carbon:[[@LINE+7]]:3
  // CHECK:STDERR: ->     │   a = x;
  // CHECK:STDERR:        ·   ━━┳━━
  // CHECK:STDERR:        ·     ┗━━┫ error: cannot implicitly convert expression of type `X` to `C`
  // CHECK:STDERR:        ·        ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  a = x;
}

// --- builtin_type_impls_assign.carbon

library "[[@TEST_NAME]]";

fn AssignSame[T: Core.Assign](ref dst: T, src: T) {
  dst = src;
}

// `i32` implements `Core.AssignWith(i32)`, so it satisfies `Core.Assign`.
fn F(ref n: i32) {
  AssignSame(ref n, 1 as i32);
}

// CHECK:STDOUT: --- same_type.carbon = $same_type
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %ptr.6b6: type = ptr_type %C [concrete]
// CHECK:STDOUT:   %AssignWith.type.836: type = facet_type <@AssignWith, @AssignWith(%C)> [concrete]
// CHECK:STDOUT:   %AssignWith.impl_witness.a46: <witness> = impl_witness imports.%AssignWith.impl_witness_table.14e [concrete]
// CHECK:STDOUT:   %AssignWith.facet.786: %AssignWith.type.836 = facet_value %C, (%AssignWith.impl_witness.a46) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.e8b: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%C, %AssignWith.facet.786) [concrete]
// CHECK:STDOUT:   %.094: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.e8b, %AssignWith.facet.786 [concrete]
// CHECK:STDOUT:   %C.as.AssignWith.impl.Op.type: type = fn_type @C.as.AssignWith.impl.Op [concrete]
// CHECK:STDOUT:   %C.as.AssignWith.impl.Op: %C.as.AssignWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.import_ref.8bb: %C.as.AssignWith.impl.Op.type = import_ref Main//types, loc11_29, loaded [concrete = constants.%C.as.AssignWith.impl.Op]
// CHECK:STDOUT:   %AssignWith.impl_witness_table.14e = impl_witness_table (%Main.import_ref.8bb), @C.as.AssignWith.impl.721 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%a.param: %ptr.6b6, %b.param: %C) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %ptr.6b6 = name_ref a, %a
// CHECK:STDOUT:   %.loc8: ref %C = deref %a.ref
// CHECK:STDOUT:   %b.ref: %C = name_ref b, %b
// CHECK:STDOUT:   %impl.elem0: %.094 = impl_witness_access constants.%AssignWith.impl_witness.a46, element0 [concrete = constants.%C.as.AssignWith.impl.Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %.loc8, %impl.elem0
// CHECK:STDOUT:   %C.as.AssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method(%.loc8, %b.ref)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- other_type.carbon = $other_type
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %D: type = class_type @D [concrete]
// CHECK:STDOUT:   %AssignWith.type.ec6: type = facet_type <@AssignWith, @AssignWith(%D)> [concrete]
// CHECK:STDOUT:   %AssignWith.impl_witness.a6c: <witness> = impl_witness imports.%AssignWith.impl_witness_table.781 [concrete]
// CHECK:STDOUT:   %AssignWith.facet.847: %AssignWith.type.ec6 = facet_value %C, (%AssignWith.impl_witness.a6c) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.c02: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%D, %AssignWith.facet.847) [concrete]
// CHECK:STDOUT:   %.aee: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.c02, %AssignWith.facet.847 [concrete]
// CHECK:STDOUT:   %C.as.AssignWith.impl.Op.type: type = fn_type @C.as.AssignWith.impl.Op [concrete]
// CHECK:STDOUT:   %C.as.AssignWith.impl.Op: %C.as.AssignWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.import_ref.2d9: %C.as.AssignWith.impl.Op.type = import_ref Main//types, loc15_36, loaded [concrete = constants.%C.as.AssignWith.impl.Op]
// CHECK:STDOUT:   %AssignWith.impl_witness_table.781 = impl_witness_table (%Main.import_ref.2d9), @C.as.AssignWith.impl.4c0 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%a.param: ref %C, %d.param: %D) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: ref %C = name_ref a, %a
// CHECK:STDOUT:   %d.ref: %D = name_ref d, %d
// CHECK:STDOUT:   %impl.elem0: %.aee = impl_witness_access constants.%AssignWith.impl_witness.a6c, element0 [concrete = constants.%C.as.AssignWith.impl.Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %a.ref, %impl.elem0
// CHECK:STDOUT:   %C.as.AssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method(%a.ref, %d.ref)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- checked_generic.carbon = $checked_generic
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Assign.type: type = facet_type <@Assign> [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Other: type = symbolic_binding Other, 0 [symbolic]
// CHECK:STDOUT:   %AssignWith.type.5da1c5.1: type = facet_type <@AssignWith, @AssignWith(%Other)> [symbolic]
// CHECK:STDOUT:   %Self.96ee97.1: %AssignWith.type.5da1c5.1 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %AssignWith.assoc_type.53a928.1: type = assoc_entity_type @AssignWith, @AssignWith(%Other) [symbolic]
// CHECK:STDOUT:   %assoc0.2637f4.1: %AssignWith.assoc_type.53a928.1 = assoc_entity element0, imports.%Core.Op.d70 [symbolic]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.980962.1: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%Other, %Self.96ee97.1) [symbolic]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.430407.1: %AssignWith.WithSelf.Op.type.980962.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %pattern_type.e1b: type = pattern_type %Assign.type [concrete]
// CHECK:STDOUT:   %T.patt.040: %pattern_type.e1b = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.728: %Assign.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.4a5: type = facet_access_type %T.728 [symbolic]
// CHECK:STDOUT:   %pattern_type.319: type = pattern_type %T.as_type.4a5 [symbolic]
// CHECK:STDOUT:   %dst.param_patt.101: %pattern_type.319 = ref_param_pattern [symbolic]
// CHECK:STDOUT:   %dst.patt.f1b: %pattern_type.319 = wrapper_binding_pattern dst, %dst.param_patt.101 [symbolic]
// CHECK:STDOUT:   %src.param_patt.9e9: %pattern_type.319 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %src.patt.75c: %pattern_type.319 = wrapper_binding_pattern src, %src.param_patt.9e9 [symbolic]
// CHECK:STDOUT:   %AssignWith.type.84c060.2: type = facet_type <@AssignWith, @AssignWith(%T.as_type.4a5)> [symbolic]
// CHECK:STDOUT:   %AssignWith.lookup_impl_witness.9eb: <witness> = lookup_impl_witness %T.728, @AssignWith, @AssignWith(%T.as_type.4a5) [symbolic]
// CHECK:STDOUT:   %AssignWith.assoc_type.0c5: type = assoc_entity_type @AssignWith, @AssignWith(%T.as_type.4a5) [symbolic]
// CHECK:STDOUT:   %assoc0.810: %AssignWith.assoc_type.0c5 = assoc_entity element0, imports.%Core.Op.d70 [symbolic]
// CHECK:STDOUT:   %require_complete.9a5c8e.2: <witness> = require_complete_type %AssignWith.type.84c060.2 [symbolic]
// CHECK:STDOUT:   %AssignWith.facet.9b4: %AssignWith.type.84c060.2 = facet_value %T.as_type.4a5, (%AssignWith.lookup_impl_witness.9eb) [symbolic]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.17f: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%T.as_type.4a5, %AssignWith.facet.9b4) [symbolic]
// CHECK:STDOUT:   %.638: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.17f, %AssignWith.facet.9b4 [symbolic]
// CHECK:STDOUT:   %impl.elem0.db7: %.638 = impl_witness_access %AssignWith.lookup_impl_witness.9eb, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.74d: <specific function> = specific_impl_function %impl.elem0.db7, @AssignWith.WithSelf.Op(%T.as_type.4a5, %AssignWith.facet.9b4) [symbolic]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %struct_type.n: type = struct_type {.n: %i32} [concrete]
// CHECK:STDOUT:   %complete_type.31e: <witness> = complete_type_witness %struct_type.n [concrete]
// CHECK:STDOUT:   %pattern_type.98b: type = pattern_type %C [concrete]
// CHECK:STDOUT:   %AssignWith.type.836: type = facet_type <@AssignWith, @AssignWith(%C)> [concrete]
// CHECK:STDOUT:   %AssignWith.impl_witness.a46: <witness> = impl_witness imports.%AssignWith.impl_witness_table.14e [concrete]
// CHECK:STDOUT:   %Assign.facet: %Assign.type = facet_value %C, (%AssignWith.impl_witness.a46) [concrete]
// CHECK:STDOUT:   %dst.param_patt.e80: %pattern_type.98b = ref_param_pattern [concrete]
// CHECK:STDOUT:   %dst.patt.2fa: %pattern_type.98b = wrapper_binding_pattern dst, %dst.param_patt.e80 [concrete]
// CHECK:STDOUT:   %src.param_patt.10b: %pattern_type.98b = value_param_pattern [concrete]
// CHECK:STDOUT:   %src.patt.994: %pattern_type.98b = wrapper_binding_pattern src, %src.param_patt.10b [concrete]
// CHECK:STDOUT:   %AssignWith.assoc_type.2e7: type = assoc_entity_type @AssignWith, @AssignWith(%C) [concrete]
// CHECK:STDOUT:   %assoc0.f13: %AssignWith.assoc_type.2e7 = assoc_entity element0, imports.%Core.Op.d70 [concrete]
// CHECK:STDOUT:   %complete_type.2a7: <witness> = complete_type_witness %AssignWith.type.836 [concrete]
// CHECK:STDOUT:   %AssignWith.facet.786: %AssignWith.type.836 = facet_value %C, (%AssignWith.impl_witness.a46) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.e8b: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%C, %AssignWith.facet.786) [concrete]
// CHECK:STDOUT:   %.094: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.e8b, %AssignWith.facet.786 [concrete]
// CHECK:STDOUT:   %C.as.AssignWith.impl.Op.type.48d: type = fn_type @C.as.AssignWith.impl.Op.1 [concrete]
// CHECK:STDOUT:   %C.as.AssignWith.impl.Op.10e: %C.as.AssignWith.impl.Op.type.48d = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.852: @AssignWith.WithSelf.%AssignWith.assoc_type (%AssignWith.assoc_type.53a928.1) = import_ref Core//prelude/operators/assign, loc{{\d+_\d+}}, loaded [symbolic = @AssignWith.WithSelf.%assoc0 (constants.%assoc0.2637f4.1)]
// CHECK:STDOUT:   %Core.Op.d70: @AssignWith.WithSelf.%AssignWith.WithSelf.Op.type (%AssignWith.WithSelf.Op.type.980962.1) = import_ref Core//prelude/operators/assign, Op, loaded [symbolic = @AssignWith.WithSelf.%AssignWith.WithSelf.Op (constants.%AssignWith.WithSelf.Op.430407.1)]
// CHECK:STDOUT:   %Main.import_ref.8bb: %C.as.AssignWith.impl.Op.type.48d = import_ref Main//types, loc11_29, loaded [concrete = constants.%C.as.AssignWith.impl.Op.10e]
// CHECK:STDOUT:   %AssignWith.impl_witness_table.14e = impl_witness_table (%Main.import_ref.8bb), @C.as.AssignWith.impl.721 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @AssignSame(%T.loc6_16.2: %Assign.type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %AssignWith.type.loc8_7.2: type = facet_type <@AssignWith, @AssignWith(%T.as_type.loc6_40.1)> [symbolic = %AssignWith.type.loc8_7.2 (constants.%AssignWith.type.84c060.2)]
// CHECK:STDOUT:   %require_complete.loc8: <witness> = require_complete_type %AssignWith.type.loc8_7.2 [symbolic = %require_complete.loc8 (constants.%require_complete.9a5c8e.2)]
// CHECK:STDOUT:   %AssignWith.assoc_type: type = assoc_entity_type @AssignWith, @AssignWith(%T.as_type.loc6_40.1) [symbolic = %AssignWith.assoc_type (constants.%AssignWith.assoc_type.0c5)]
// CHECK:STDOUT:   %assoc0: @AssignSame.%AssignWith.assoc_type (%AssignWith.assoc_type.0c5) = assoc_entity element0, imports.%Core.Op.d70 [symbolic = %assoc0 (constants.%assoc0.810)]
// CHECK:STDOUT:   %AssignWith.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc6_16.1, @AssignWith, @AssignWith(%T.as_type.loc6_40.1) [symbolic = %AssignWith.lookup_impl_witness (constants.%AssignWith.lookup_impl_witness.9eb)]
// CHECK:STDOUT:   %AssignWith.facet: @AssignSame.%AssignWith.type.loc8_7.2 (%AssignWith.type.84c060.2) = facet_value %T.as_type.loc6_40.1, (%AssignWith.lookup_impl_witness) [symbolic = %AssignWith.facet (constants.%AssignWith.facet.9b4)]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%T.as_type.loc6_40.1, %AssignWith.facet) [symbolic = %AssignWith.WithSelf.Op.type (constants.%AssignWith.WithSelf.Op.type.17f)]
// CHECK:STDOUT:   %.loc8_7.2: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type, %AssignWith.facet [symbolic = %.loc8_7.2 (constants.%.638)]
// CHECK:STDOUT:   %impl.elem0.loc8_7.2: @AssignSame.%.loc8_7.2 (%.638) = impl_witness_access %AssignWith.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc8_7.2 (constants.%impl.elem0.db7)]
// CHECK:STDOUT:   %specific_impl_fn.loc8_7.2: <specific function> = specific_impl_function %impl.elem0.loc8_7.2, @AssignWith.WithSelf.Op(%T.as_type.loc6_40.1, %AssignWith.facet) [symbolic = %specific_impl_fn.loc8_7.2 (constants.%specific_impl_fn.74d)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%dst.param: ref @AssignSame.%T.as_type.loc6_40.1 (%T.as_type.4a5), %src.param: @AssignSame.%T.as_type.loc6_40.1 (%T.as_type.4a5)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %dst.ref: ref @AssignSame.%T.as_type.loc6_40.1 (%T.as_type.4a5) = name_ref dst, %dst
// CHECK:STDOUT:     %src.ref: @AssignSame.%T.as_type.loc6_40.1 (%T.as_type.4a5) = name_ref src, %src
// CHECK:STDOUT:     %AssignWith.type.loc8_7.1: type = facet_type <@AssignWith, @AssignWith(constants.%T.as_type.4a5)> [symbolic = %AssignWith.type.loc8_7.2 (constants.%AssignWith.type.84c060.2)]
// CHECK:STDOUT:     %.loc8_7.1: @AssignSame.%AssignWith.assoc_type (%AssignWith.assoc_type.0c5) = specific_constant imports.%Core.import_ref.852, @AssignWith.WithSelf(constants.%T.as_type.4a5, constants.%Self.96ee97.1) [symbolic = %assoc0 (constants.%assoc0.810)]
// CHECK:STDOUT:     %Op.ref: @AssignSame.%AssignWith.assoc_type (%AssignWith.assoc_type.0c5) = name_ref Op, %.loc8_7.1 [symbolic = %assoc0 (constants.%assoc0.810)]
// CHECK:STDOUT:     %impl.elem0.loc8_7.1: @AssignSame.%.loc8_7.2 (%.638) = impl_witness_access constants.%AssignWith.lookup_impl_witness.9eb, element0 [symbolic = %impl.elem0.loc8_7.2 (constants.%impl.elem0.db7)]
// CHECK:STDOUT:     %bound_method.loc8_7.1: <bound method> = bound_method %dst.ref, %impl.elem0.loc8_7.1
// CHECK:STDOUT:     %specific_impl_fn.loc8_7.1: <specific function> = specific_impl_function %impl.elem0.loc8_7.1, @AssignWith.WithSelf.Op(constants.%T.as_type.4a5, constants.%AssignWith.facet.9b4) [symbolic = %specific_impl_fn.loc8_7.2 (constants.%specific_impl_fn.74d)]
// CHECK:STDOUT:     %bound_method.loc8_7.2: <bound method> = bound_method %dst.ref, %specific_impl_fn.loc8_7.1
// CHECK:STDOUT:     %AssignWith.WithSelf.Op.call: init %empty_tuple.type = call %bound_method.loc8_7.2(%dst.ref, %src.ref)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AssignSame(constants.%T.728) {
// CHECK:STDOUT:   %T.patt.loc6_16.2 => constants.%T.patt.040
// CHECK:STDOUT:   %T.loc6_16.1 => constants.%T.728
// CHECK:STDOUT:   %T.as_type.loc6_40.1 => constants.%T.as_type.4a5
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.319
// CHECK:STDOUT:   %dst.param_patt.loc6_38.2 => constants.%dst.param_patt.101
// CHECK:STDOUT:   %dst.patt.loc6_38.2 => constants.%dst.patt.f1b
// CHECK:STDOUT:   %src.param_patt.loc6_46.2 => constants.%src.param_patt.9e9
// CHECK:STDOUT:   %src.patt.loc6_46.2 => constants.%src.patt.75c
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AssignSame(constants.%Assign.facet) {
// CHECK:STDOUT:   %T.patt.loc6_16.2 => constants.%T.patt.040
// CHECK:STDOUT:   %T.loc6_16.1 => constants.%Assign.facet
// CHECK:STDOUT:   %T.as_type.loc6_40.1 => constants.%C
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.98b
// CHECK:STDOUT:   %dst.param_patt.loc6_38.2 => constants.%dst.param_patt.e80
// CHECK:STDOUT:   %dst.patt.loc6_38.2 => constants.%dst.patt.2fa
// CHECK:STDOUT:   %src.param_patt.loc6_46.2 => constants.%src.param_patt.10b
// CHECK:STDOUT:   %src.patt.loc6_46.2 => constants.%src.patt.994
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc6 => constants.%complete_type.31e
// CHECK:STDOUT:   %AssignWith.type.loc8_7.2 => constants.%AssignWith.type.836
// CHECK:STDOUT:   %require_complete.loc8 => constants.%complete_type.2a7
// CHECK:STDOUT:   %AssignWith.assoc_type => constants.%AssignWith.assoc_type.2e7
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.f13
// CHECK:STDOUT:   %AssignWith.lookup_impl_witness => constants.%AssignWith.impl_witness.a46
// CHECK:STDOUT:   %AssignWith.facet => constants.%AssignWith.facet.786
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type => constants.%AssignWith.WithSelf.Op.type.e8b
// CHECK:STDOUT:   %.loc8_7.2 => constants.%.094
// CHECK:STDOUT:   %impl.elem0.loc8_7.2 => constants.%C.as.AssignWith.impl.Op.10e
// CHECK:STDOUT:   %specific_impl_fn.loc8_7.2 => constants.%C.as.AssignWith.impl.Op.10e
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- no_impl_assigns_directly.carbon = $no_impl_assigns_directly
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Plain: type = class_type @Plain [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %tuple.type.35f: type = tuple_type (%i32, %i32) [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %struct_type.n.44a: type = struct_type {.n: Core.IntLiteral} [concrete]
// CHECK:STDOUT:   %struct: %struct_type.n.44a = struct_value (%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0da(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.196: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.196) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.3a0: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.be9: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.3a0, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.121: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %Plain.val: %Plain = struct_value (%int_1.68a) [concrete]
// CHECK:STDOUT:   %int_3.1ba: Core.IntLiteral = int_value 3 [concrete]
// CHECK:STDOUT:   %int_4.0c1: Core.IntLiteral = int_value 4 [concrete]
// CHECK:STDOUT:   %tuple.type.f94: type = tuple_type (Core.IntLiteral, Core.IntLiteral) [concrete]
// CHECK:STDOUT:   %tuple.302: %tuple.type.f94 = tuple_value (%int_3.1ba, %int_4.0c1) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.345: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.09c: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_3.9f3: %i32 = int_value 3 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.98a: <bound method> = bound_method %int_4.0c1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.08e: <bound method> = bound_method %int_4.0c1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_4.6bf: %i32 = int_value 4 [concrete]
// CHECK:STDOUT:   %tuple.859: %tuple.type.35f = tuple_value (%int_3.9f3, %int_4.6bf) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.6f5: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%p.param: ref %Plain, %t.param: ref %tuple.type.35f) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %p.ref: ref %Plain = name_ref p, %p
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %.loc8_14.1: %struct_type.n.44a = struct_literal (%int_1) [concrete = constants.%struct]
// CHECK:STDOUT:   %impl.elem0.loc8: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc8_14.1: <bound method> = bound_method %int_1, %impl.elem0.loc8 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21]
// CHECK:STDOUT:   %specific_fn.loc8: <specific function> = specific_function %impl.elem0.loc8, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc8_14.2: <bound method> = bound_method %int_1, %specific_fn.loc8 [concrete = constants.%bound_method.121]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc8: init %i32 = call %bound_method.loc8_14.2(%int_1) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc8_14.2: init %i32 = converted %int_1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc8 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc8_5.1: ref %Plain = assign_storage %p.ref
// CHECK:STDOUT:   %.loc8_14.3: ref %i32 = class_element_access %.loc8_5.1, element0
// CHECK:STDOUT:   %.loc8_14.4: init %i32 to %.loc8_14.3 = in_place_init %.loc8_14.2 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc8_14.5: init %Plain to %.loc8_5.1 = class_init (%.loc8_14.4) [concrete = constants.%Plain.val]
// CHECK:STDOUT:   %.loc8_5.2: init %Plain = converted %.loc8_14.1, %.loc8_14.5 [concrete = constants.%Plain.val]
// CHECK:STDOUT:   assign %.loc8_5.1, %.loc8_5.2
// CHECK:STDOUT:   finish_assign %p.ref, %.loc8_5.1
// CHECK:STDOUT:   %t.ref: ref %tuple.type.35f = name_ref t, %t
// CHECK:STDOUT:   %int_3: Core.IntLiteral = int_value 3 [concrete = constants.%int_3.1ba]
// CHECK:STDOUT:   %int_4: Core.IntLiteral = int_value 4 [concrete = constants.%int_4.0c1]
// CHECK:STDOUT:   %.loc9_12.1: %tuple.type.f94 = tuple_literal (%int_3, %int_4) [concrete = constants.%tuple.302]
// CHECK:STDOUT:   %impl.elem0.loc9_12.1: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc9_12.1: <bound method> = bound_method %int_3, %impl.elem0.loc9_12.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.345]
// CHECK:STDOUT:   %specific_fn.loc9_12.1: <specific function> = specific_function %impl.elem0.loc9_12.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc9_12.2: <bound method> = bound_method %int_3, %specific_fn.loc9_12.1 [concrete = constants.%bound_method.09c]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc9_12.1: init %i32 = call %bound_method.loc9_12.2(%int_3) [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %.loc9_12.2: init %i32 = converted %int_3, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc9_12.1 [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %.loc9_5.1: ref %tuple.type.35f = assign_storage %t.ref
// CHECK:STDOUT:   %tuple.elem0: ref %i32 = tuple_access %.loc9_5.1, element0
// CHECK:STDOUT:   %.loc9_12.3: init %i32 to %tuple.elem0 = in_place_init %.loc9_12.2 [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %impl.elem0.loc9_12.2: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc9_12.3: <bound method> = bound_method %int_4, %impl.elem0.loc9_12.2 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.98a]
// CHECK:STDOUT:   %specific_fn.loc9_12.2: <specific function> = specific_function %impl.elem0.loc9_12.2, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc9_12.4: <bound method> = bound_method %int_4, %specific_fn.loc9_12.2 [concrete = constants.%bound_method.08e]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc9_12.2: init %i32 = call %bound_method.loc9_12.4(%int_4) [concrete = constants.%int_4.6bf]
// CHECK:STDOUT:   %.loc9_12.4: init %i32 = converted %int_4, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc9_12.2 [concrete = constants.%int_4.6bf]
// CHECK:STDOUT:   %tuple.elem1: ref %i32 = tuple_access %.loc9_5.1, element1
// CHECK:STDOUT:   %.loc9_12.5: init %i32 to %tuple.elem1 = in_place_init %.loc9_12.4 [concrete = constants.%int_4.6bf]
// CHECK:STDOUT:   %.loc9_12.6: init %tuple.type.35f to %.loc9_5.1 = tuple_init (%.loc9_12.3, %.loc9_12.5) [concrete = constants.%tuple.859]
// CHECK:STDOUT:   %.loc9_5.2: init %tuple.type.35f = converted %.loc9_12.1, %.loc9_12.6 [concrete = constants.%tuple.859]
// CHECK:STDOUT:   assign %.loc9_5.1, %.loc9_5.2
// CHECK:STDOUT:   finish_assign %t.ref, %.loc9_5.1
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc8_3.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc8_3.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc8_3.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc8_3.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc8_3.3(%self.param: ref %Plain) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc8_3.3(%self.param: ref %Plain) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9(%self.param: ref %tuple.type.35f) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc9(%self.param: ref %tuple.type.35f) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- impl_for_other_type_only.carbon = $impl_for_other_type_only
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %E: type = class_type @E [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %D: type = class_type @D [concrete]
// CHECK:STDOUT:   %AssignWith.type.ec6: type = facet_type <@AssignWith, @AssignWith(%D)> [concrete]
// CHECK:STDOUT:   %AssignWith.impl_witness.1a3: <witness> = impl_witness @E.as.AssignWith.impl.%AssignWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %E.as.AssignWith.impl.Op.type: type = fn_type @E.as.AssignWith.impl.Op [concrete]
// CHECK:STDOUT:   %E.as.AssignWith.impl.Op: %E.as.AssignWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %AssignWith.facet.9ee: %AssignWith.type.ec6 = facet_value %E, (%AssignWith.impl_witness.1a3) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.182: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%D, %AssignWith.facet.9ee) [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0da(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.196: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.196) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.3a0: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.be9: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.3a0, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %struct_type.n.44a: type = struct_type {.n: Core.IntLiteral} [concrete]
// CHECK:STDOUT:   %struct: %struct_type.n.44a = struct_value (%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.121: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %E.val: %E = struct_value (%int_1.68a) [concrete]
// CHECK:STDOUT:   %.938: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.182, %AssignWith.facet.9ee [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.6f5: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%e.param: ref %E, %d.param: %D) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %e.ref.loc18: ref %E = name_ref e, %e
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %.loc18_14.1: %struct_type.n.44a = struct_literal (%int_1) [concrete = constants.%struct]
// CHECK:STDOUT:   %impl.elem0.loc18: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc18_14.1: <bound method> = bound_method %int_1, %impl.elem0.loc18 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0.loc18, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc18_14.2: <bound method> = bound_method %int_1, %specific_fn [concrete = constants.%bound_method.121]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i32 = call %bound_method.loc18_14.2(%int_1) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc18_14.2: init %i32 = converted %int_1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc18_5.1: ref %E = assign_storage %e.ref.loc18
// CHECK:STDOUT:   %.loc18_14.3: ref %i32 = class_element_access %.loc18_5.1, element0
// CHECK:STDOUT:   %.loc18_14.4: init %i32 to %.loc18_14.3 = in_place_init %.loc18_14.2 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc18_14.5: init %E to %.loc18_5.1 = class_init (%.loc18_14.4) [concrete = constants.%E.val]
// CHECK:STDOUT:   %.loc18_5.2: init %E = converted %.loc18_14.1, %.loc18_14.5 [concrete = constants.%E.val]
// CHECK:STDOUT:   assign %.loc18_5.1, %.loc18_5.2
// CHECK:STDOUT:   finish_assign %e.ref.loc18, %.loc18_5.1
// CHECK:STDOUT:   %e.ref.loc19: ref %E = name_ref e, %e
// CHECK:STDOUT:   %d.ref: %D = name_ref d, %d
// CHECK:STDOUT:   %impl.elem0.loc19: %.938 = impl_witness_access constants.%AssignWith.impl_witness.1a3, element0 [concrete = constants.%E.as.AssignWith.impl.Op]
// CHECK:STDOUT:   %bound_method.loc19: <bound method> = bound_method %e.ref.loc19, %impl.elem0.loc19
// CHECK:STDOUT:   %E.as.AssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method.loc19(%e.ref.loc19, %d.ref)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc18_3.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc18_3.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc18_3.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc18_3.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc18_3.3(%self.param: ref %E) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc18_3.3(%self.param: ref %E) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- todo_assigned_above_impl.carbon = $todo_assigned_above_impl
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %MakeC.type: type = fn_type @MakeC [concrete]
// CHECK:STDOUT:   %MakeC: %MakeC.type = struct_value () [concrete]
// CHECK:STDOUT:   %AssignWith.type.836: type = facet_type <@AssignWith, @AssignWith(%C)> [concrete]
// CHECK:STDOUT:   %AssignWith.impl_witness.a46: <witness> = impl_witness @C.as.AssignWith.impl.%AssignWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %C.as.AssignWith.impl.Op.type: type = fn_type @C.as.AssignWith.impl.Op [concrete]
// CHECK:STDOUT:   %C.as.AssignWith.impl.Op: %C.as.AssignWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %AssignWith.facet.786: %AssignWith.type.836 = facet_value %C, (%AssignWith.impl_witness.a46) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.e8b: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%C, %AssignWith.facet.786) [concrete]
// CHECK:STDOUT:   %.094: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.e8b, %AssignWith.facet.786 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Before(%c.param: ref %C) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %c.ref: ref %C = name_ref c, %c
// CHECK:STDOUT:   %MakeC.ref: %MakeC.type = name_ref MakeC, file.%MakeC.decl [concrete = constants.%MakeC]
// CHECK:STDOUT:   %.loc15: ref %C = assign_storage %c.ref
// CHECK:STDOUT:   %MakeC.call: init %C to %.loc15 = call %MakeC.ref()
// CHECK:STDOUT:   assign %.loc15, %MakeC.call
// CHECK:STDOUT:   finish_assign %c.ref, %.loc15
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_3.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc15_3.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_3.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc15_3.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_3.3(%self.param: ref %C) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc15_3.3(%self.param: ref %C) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @After(%c.param: ref %C) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %c.ref: ref %C = name_ref c, %c
// CHECK:STDOUT:   %MakeC.ref: %MakeC.type = name_ref MakeC, file.%MakeC.decl [concrete = constants.%MakeC]
// CHECK:STDOUT:   %.loc25_13.1: ref %C = temporary_storage
// CHECK:STDOUT:   %MakeC.call: init %C to %.loc25_13.1 = call %MakeC.ref()
// CHECK:STDOUT:   %impl.elem0: %.094 = impl_witness_access constants.%AssignWith.impl_witness.a46, element0 [concrete = constants.%C.as.AssignWith.impl.Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %c.ref, %impl.elem0
// CHECK:STDOUT:   %.loc25_13.2: ref %C = temporary %.loc25_13.1, %MakeC.call
// CHECK:STDOUT:   %.loc25_13.3: %C = acquire_value %.loc25_13.2
// CHECK:STDOUT:   %C.as.AssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method(%c.ref, %.loc25_13.3)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- todo_generic_without_assign_constraint.carbon = $todo_generic_without_assign_constraint
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %pattern_type.966: type = pattern_type %Copy.type [concrete]
// CHECK:STDOUT:   %T.patt.d0f: %pattern_type.966 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.ceb: %Copy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.501: type = facet_access_type %T.ceb [symbolic]
// CHECK:STDOUT:   %pattern_type.e86ed7.2: type = pattern_type %T.as_type.501 [symbolic]
// CHECK:STDOUT:   %dst.param_patt.5c4: %pattern_type.e86ed7.2 = ref_param_pattern [symbolic]
// CHECK:STDOUT:   %dst.patt.176: %pattern_type.e86ed7.2 = wrapper_binding_pattern dst, %dst.param_patt.5c4 [symbolic]
// CHECK:STDOUT:   %src.param_patt.f06: %pattern_type.e86ed7.2 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %src.patt.362: %pattern_type.e86ed7.2 = wrapper_binding_pattern src, %src.param_patt.f06 [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.765: <witness> = lookup_impl_witness %T.ceb, @Copy [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.19c6e5.2: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%T.ceb) [symbolic]
// CHECK:STDOUT:   %.544: type = fn_type_with_self_type %Copy.WithSelf.Op.type.19c6e5.2, %T.ceb [symbolic]
// CHECK:STDOUT:   %impl.elem0.cfd: %.544 = impl_witness_access %Copy.lookup_impl_witness.765, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.a4e: <specific function> = specific_impl_function %impl.elem0.cfd, @Copy.WithSelf.Op(%T.ceb) [symbolic]
// CHECK:STDOUT:   %K: type = class_type @K [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %struct_type.n: type = struct_type {.n: %i32} [concrete]
// CHECK:STDOUT:   %complete_type.31e: <witness> = complete_type_witness %struct_type.n [concrete]
// CHECK:STDOUT:   %pattern_type.b70: type = pattern_type %K [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.f0e: <witness> = impl_witness imports.%Copy.impl_witness_table.25e [concrete]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %K, (%Copy.impl_witness.f0e) [concrete]
// CHECK:STDOUT:   %dst.param_patt.88c: %pattern_type.b70 = ref_param_pattern [concrete]
// CHECK:STDOUT:   %dst.patt.057: %pattern_type.b70 = wrapper_binding_pattern dst, %dst.param_patt.88c [concrete]
// CHECK:STDOUT:   %src.param_patt.dad: %pattern_type.b70 = value_param_pattern [concrete]
// CHECK:STDOUT:   %src.patt.067: %pattern_type.b70 = wrapper_binding_pattern src, %src.param_patt.dad [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.279: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [concrete]
// CHECK:STDOUT:   %.564: type = fn_type_with_self_type %Copy.WithSelf.Op.type.279, %Copy.facet [concrete]
// CHECK:STDOUT:   %K.as.Copy.impl.Op.type: type = fn_type @K.as.Copy.impl.Op [concrete]
// CHECK:STDOUT:   %K.as.Copy.impl.Op: %K.as.Copy.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.import_ref.d10: %K.as.Copy.impl.Op.type = import_ref Main//copyable, loc8_25, loaded [concrete = constants.%K.as.Copy.impl.Op]
// CHECK:STDOUT:   %Copy.impl_witness_table.25e = impl_witness_table (%Main.import_ref.d10), @K.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @CopyInto(%T.loc8_14.2: %Copy.type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Copy.WithSelf.Op.type: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%T.loc8_14.1) [symbolic = %Copy.WithSelf.Op.type (constants.%Copy.WithSelf.Op.type.19c6e5.2)]
// CHECK:STDOUT:   %.loc10_9: type = fn_type_with_self_type %Copy.WithSelf.Op.type, %T.loc8_14.1 [symbolic = %.loc10_9 (constants.%.544)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc8_14.1, @Copy [symbolic = %Copy.lookup_impl_witness (constants.%Copy.lookup_impl_witness.765)]
// CHECK:STDOUT:   %impl.elem0.loc10_9.2: @CopyInto.%.loc10_9 (%.544) = impl_witness_access %Copy.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc10_9.2 (constants.%impl.elem0.cfd)]
// CHECK:STDOUT:   %specific_impl_fn.loc10_9.2: <specific function> = specific_impl_function %impl.elem0.loc10_9.2, @Copy.WithSelf.Op(%T.loc8_14.1) [symbolic = %specific_impl_fn.loc10_9.2 (constants.%specific_impl_fn.a4e)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%dst.param: ref @CopyInto.%T.as_type.loc8_36.1 (%T.as_type.501), %src.param: @CopyInto.%T.as_type.loc8_36.1 (%T.as_type.501)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %dst.ref: ref @CopyInto.%T.as_type.loc8_36.1 (%T.as_type.501) = name_ref dst, %dst
// CHECK:STDOUT:     %src.ref: @CopyInto.%T.as_type.loc8_36.1 (%T.as_type.501) = name_ref src, %src
// CHECK:STDOUT:     %impl.elem0.loc10_9.1: @CopyInto.%.loc10_9 (%.544) = impl_witness_access constants.%Copy.lookup_impl_witness.765, element0 [symbolic = %impl.elem0.loc10_9.2 (constants.%impl.elem0.cfd)]
// CHECK:STDOUT:     %bound_method.loc10_9.1: <bound method> = bound_method %src.ref, %impl.elem0.loc10_9.1
// CHECK:STDOUT:     %specific_impl_fn.loc10_9.1: <specific function> = specific_impl_function %impl.elem0.loc10_9.1, @Copy.WithSelf.Op(constants.%T.ceb) [symbolic = %specific_impl_fn.loc10_9.2 (constants.%specific_impl_fn.a4e)]
// CHECK:STDOUT:     %bound_method.loc10_9.2: <bound method> = bound_method %src.ref, %specific_impl_fn.loc10_9.1
// CHECK:STDOUT:     %.loc10_7: ref @CopyInto.%T.as_type.loc8_36.1 (%T.as_type.501) = assign_storage %dst.ref
// CHECK:STDOUT:     %Copy.WithSelf.Op.call: init @CopyInto.%T.as_type.loc8_36.1 (%T.as_type.501) to %.loc10_7 = call %bound_method.loc10_9.2(%src.ref)
// CHECK:STDOUT:     assign %.loc10_7, %Copy.WithSelf.Op.call
// CHECK:STDOUT:     finish_assign %dst.ref, %.loc10_7
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @CopyInto(constants.%T.ceb) {
// CHECK:STDOUT:   %T.patt.loc8_14.2 => constants.%T.patt.d0f
// CHECK:STDOUT:   %T.loc8_14.1 => constants.%T.ceb
// CHECK:STDOUT:   %T.as_type.loc8_36.1 => constants.%T.as_type.501
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.e86ed7.2
// CHECK:STDOUT:   %dst.param_patt.loc8_34.2 => constants.%dst.param_patt.5c4
// CHECK:STDOUT:   %dst.patt.loc8_34.2 => constants.%dst.patt.176
// CHECK:STDOUT:   %src.param_patt.loc8_42.2 => constants.%src.param_patt.f06
// CHECK:STDOUT:   %src.patt.loc8_42.2 => constants.%src.patt.362
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @CopyInto(constants.%Copy.facet) {
// CHECK:STDOUT:   %T.patt.loc8_14.2 => constants.%T.patt.d0f
// CHECK:STDOUT:   %T.loc8_14.1 => constants.%Copy.facet
// CHECK:STDOUT:   %T.as_type.loc8_36.1 => constants.%K
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.b70
// CHECK:STDOUT:   %dst.param_patt.loc8_34.2 => constants.%dst.param_patt.88c
// CHECK:STDOUT:   %dst.patt.loc8_34.2 => constants.%dst.patt.057
// CHECK:STDOUT:   %src.param_patt.loc8_42.2 => constants.%src.param_patt.dad
// CHECK:STDOUT:   %src.patt.loc8_42.2 => constants.%src.patt.067
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.31e
// CHECK:STDOUT:   %Copy.WithSelf.Op.type => constants.%Copy.WithSelf.Op.type.279
// CHECK:STDOUT:   %.loc10_9 => constants.%.564
// CHECK:STDOUT:   %Copy.lookup_impl_witness => constants.%Copy.impl_witness.f0e
// CHECK:STDOUT:   %impl.elem0.loc10_9.2 => constants.%K.as.Copy.impl.Op
// CHECK:STDOUT:   %specific_impl_fn.loc10_9.2 => constants.%K.as.Copy.impl.Op
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- template_dependent_uses_impl.carbon = $template_dependent_uses_impl
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.f66dc0.1: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.d9fe7a.1: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.e6836e.1: type = pattern_type %T.d9fe7a.1 [template]
// CHECK:STDOUT:   %dst.param_patt.d21: %pattern_type.e6836e.1 = ref_param_pattern [template]
// CHECK:STDOUT:   %dst.patt.df1: %pattern_type.e6836e.1 = wrapper_binding_pattern dst, %dst.param_patt.d21 [template]
// CHECK:STDOUT:   %src.param_patt.531: %pattern_type.e6836e.1 = value_param_pattern [template]
// CHECK:STDOUT:   %src.patt.609: %pattern_type.e6836e.1 = wrapper_binding_pattern src, %src.param_patt.531 [template]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %.a73: type = type_of_inst @AssignTemplate.%.loc11_7.5 [template]
// CHECK:STDOUT:   %.96e: %.a73 = splice_inst @AssignTemplate.%.loc11_7.5 [template]
// CHECK:STDOUT:   %require_complete.cda: <witness> = require_complete_type %.a73 [template]
// CHECK:STDOUT:   %.eab: %.a73 = splice_inst @AssignTemplate.%.loc11_7.8 [template]
// CHECK:STDOUT:   %.8e7: %empty_tuple.type = splice_inst @AssignTemplate.%.loc11_7.10 [template]
// CHECK:STDOUT:   %K: type = class_type @K [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %struct_type.n: type = struct_type {.n: %i32} [concrete]
// CHECK:STDOUT:   %complete_type.31e: <witness> = complete_type_witness %struct_type.n [concrete]
// CHECK:STDOUT:   %pattern_type.b70: type = pattern_type %K [concrete]
// CHECK:STDOUT:   %dst.param_patt.88c: %pattern_type.b70 = ref_param_pattern [concrete]
// CHECK:STDOUT:   %dst.patt.057: %pattern_type.b70 = wrapper_binding_pattern dst, %dst.param_patt.88c [concrete]
// CHECK:STDOUT:   %src.param_patt.dad: %pattern_type.b70 = value_param_pattern [concrete]
// CHECK:STDOUT:   %src.patt.067: %pattern_type.b70 = wrapper_binding_pattern src, %src.param_patt.dad [concrete]
// CHECK:STDOUT:   %AssignWith.type.3a4: type = facet_type <@AssignWith, @AssignWith(%K)> [concrete]
// CHECK:STDOUT:   %AssignWith.impl_witness.a9a: <witness> = impl_witness imports.%AssignWith.impl_witness_table.9c4 [concrete]
// CHECK:STDOUT:   %AssignWith.facet.364: %AssignWith.type.3a4 = facet_value %K, (%AssignWith.impl_witness.a9a) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.1bb: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%K, %AssignWith.facet.364) [concrete]
// CHECK:STDOUT:   %.fd4: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.1bb, %AssignWith.facet.364 [concrete]
// CHECK:STDOUT:   %K.as.AssignWith.impl.Op.type: type = fn_type @K.as.AssignWith.impl.Op [concrete]
// CHECK:STDOUT:   %K.as.AssignWith.impl.Op: %K.as.AssignWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.f5e: init %empty_tuple.type = splice_block %K.as.AssignWith.impl.Op.call {
// CHECK:STDOUT:       %.114: %K = specific_inst @AssignTemplate.%src.ref, @AssignTemplate(%K)
// CHECK:STDOUT:       %.457: ref %K = specific_inst @AssignTemplate.%dst.ref, @AssignTemplate(%K)
// CHECK:STDOUT:       %impl.elem0.a22: %.fd4 = impl_witness_access %AssignWith.impl_witness.a9a, element0 [concrete = %K.as.AssignWith.impl.Op]
// CHECK:STDOUT:       %bound_method: <bound method> = bound_method %.457, %impl.elem0.a22
// CHECK:STDOUT:       %K.as.AssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method(%.457, %.114)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %complete_type.782: <witness> = complete_type_witness %empty_tuple.type [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.6c7: init %empty_tuple.type = splice_block %.f5e {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.import_ref.023: %K.as.AssignWith.impl.Op.type = import_ref Main//copyable, loc13_29, loaded [concrete = constants.%K.as.AssignWith.impl.Op]
// CHECK:STDOUT:   %AssignWith.impl_witness_table.9c4 = impl_witness_table (%Main.import_ref.023), @K.as.AssignWith.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @AssignTemplate(%T.loc9_29.2: type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %.loc11_7.5: <instruction> = assign_action %dst.ref, %src.ref [template]
// CHECK:STDOUT:   %.loc11_7.6: type = type_of_inst %.loc11_7.5 [template = %.loc11_7.6 (constants.%.a73)]
// CHECK:STDOUT:   %.loc11_7.7: @AssignTemplate.%.loc11_7.6 (%.a73) = splice_inst %.loc11_7.5 [template = %.loc11_7.7 (constants.%.96e)]
// CHECK:STDOUT:   %require_complete.loc11: <witness> = require_complete_type %.loc11_7.6 [template = %require_complete.loc11 (constants.%require_complete.cda)]
// CHECK:STDOUT:   %.loc11_7.8: <instruction> = convert_to_category_action %.loc11_7.2, discarded [template]
// CHECK:STDOUT:   %.loc11_7.9: @AssignTemplate.%.loc11_7.6 (%.a73) = splice_inst %.loc11_7.8 [template = %.loc11_7.9 (constants.%.eab)]
// CHECK:STDOUT:   %.loc11_7.10: <instruction> = destroy_temporaries_action (%.loc11_7.8), invalid [template]
// CHECK:STDOUT:   %.loc11_7.11: %empty_tuple.type = splice_inst %.loc11_7.10 [template = %.loc11_7.11 (constants.%.8e7)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%dst.param: ref @AssignTemplate.%T.loc9_29.1 (%T.d9fe7a.1), %src.param: @AssignTemplate.%T.loc9_29.1 (%T.d9fe7a.1)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %dst.ref: ref @AssignTemplate.%T.loc9_29.1 (%T.d9fe7a.1) = name_ref dst, %dst
// CHECK:STDOUT:     %src.ref: @AssignTemplate.%T.loc9_29.1 (%T.d9fe7a.1) = name_ref src, %src
// CHECK:STDOUT:     %.loc11_7.1: type = type_of_inst %.loc11_7.5 [template = %.loc11_7.6 (constants.%.a73)]
// CHECK:STDOUT:     %.loc11_7.2: @AssignTemplate.%.loc11_7.6 (%.a73) = splice_inst %.loc11_7.5 [template = %.loc11_7.7 (constants.%.96e)]
// CHECK:STDOUT:     %.loc11_7.3: @AssignTemplate.%.loc11_7.6 (%.a73) = splice_inst %.loc11_7.8 [template = %.loc11_7.9 (constants.%.eab)]
// CHECK:STDOUT:     %.loc11_7.4: %empty_tuple.type = splice_inst %.loc11_7.10 [template = %.loc11_7.11 (constants.%.8e7)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AssignTemplate(constants.%T.d9fe7a.1) {
// CHECK:STDOUT:   %T.patt.loc9_29.2 => constants.%T.patt.f66dc0.1
// CHECK:STDOUT:   %T.loc9_29.1 => constants.%T.d9fe7a.1
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.e6836e.1
// CHECK:STDOUT:   %dst.param_patt.loc9_44.2 => constants.%dst.param_patt.d21
// CHECK:STDOUT:   %dst.patt.loc9_44.2 => constants.%dst.patt.df1
// CHECK:STDOUT:   %src.param_patt.loc9_52.2 => constants.%src.param_patt.531
// CHECK:STDOUT:   %src.patt.loc9_52.2 => constants.%src.patt.609
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AssignTemplate(constants.%K) {
// CHECK:STDOUT:   %T.patt.loc9_29.2 => constants.%T.patt.f66dc0.1
// CHECK:STDOUT:   %T.loc9_29.1 => constants.%K
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.b70
// CHECK:STDOUT:   %dst.param_patt.loc9_44.2 => constants.%dst.param_patt.88c
// CHECK:STDOUT:   %dst.patt.loc9_44.2 => constants.%dst.patt.057
// CHECK:STDOUT:   %src.param_patt.loc9_52.2 => constants.%src.param_patt.dad
// CHECK:STDOUT:   %src.patt.loc9_52.2 => constants.%src.patt.067
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc9 => constants.%complete_type.31e
// CHECK:STDOUT:   %.loc11_7.5 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc11_7.6 => constants.%empty_tuple.type
// CHECK:STDOUT:   %.loc11_7.7 => <not constant>
// CHECK:STDOUT:   %require_complete.loc11 => constants.%complete_type.782
// CHECK:STDOUT:   %.loc11_7.8 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc11_7.9 => <not constant>
// CHECK:STDOUT:   %.loc11_7.10 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc11_7.11 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- template_no_impl_assigns_directly.carbon = $template_no_impl_assigns_directly
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.f66dc0.1: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.d9fe7a.1: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.e6836e.1: type = pattern_type %T.d9fe7a.1 [template]
// CHECK:STDOUT:   %dst.param_patt.d21: %pattern_type.e6836e.1 = ref_param_pattern [template]
// CHECK:STDOUT:   %dst.patt.df1: %pattern_type.e6836e.1 = wrapper_binding_pattern dst, %dst.param_patt.d21 [template]
// CHECK:STDOUT:   %src.param_patt.531: %pattern_type.e6836e.1 = value_param_pattern [template]
// CHECK:STDOUT:   %src.patt.609: %pattern_type.e6836e.1 = wrapper_binding_pattern src, %src.param_patt.531 [template]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %.a73: type = type_of_inst @AssignTemplate.%.loc10_7.5 [template]
// CHECK:STDOUT:   %.96e: %.a73 = splice_inst @AssignTemplate.%.loc10_7.5 [template]
// CHECK:STDOUT:   %require_complete.cda: <witness> = require_complete_type %.a73 [template]
// CHECK:STDOUT:   %.eab: %.a73 = splice_inst @AssignTemplate.%.loc10_7.8 [template]
// CHECK:STDOUT:   %.8e7: %empty_tuple.type = splice_inst @AssignTemplate.%.loc10_7.10 [template]
// CHECK:STDOUT:   %Copyable: type = class_type @Copyable [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %struct_type.n: type = struct_type {.n: %i32} [concrete]
// CHECK:STDOUT:   %complete_type.31e: <witness> = complete_type_witness %struct_type.n [concrete]
// CHECK:STDOUT:   %pattern_type.26e: type = pattern_type %Copyable [concrete]
// CHECK:STDOUT:   %dst.param_patt.d04: %pattern_type.26e = ref_param_pattern [concrete]
// CHECK:STDOUT:   %dst.patt.12d: %pattern_type.26e = wrapper_binding_pattern dst, %dst.param_patt.d04 [concrete]
// CHECK:STDOUT:   %src.param_patt.8df: %pattern_type.26e = value_param_pattern [concrete]
// CHECK:STDOUT:   %src.patt.d61: %pattern_type.26e = wrapper_binding_pattern src, %src.param_patt.8df [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.cda: <witness> = impl_witness imports.%Copy.impl_witness_table.463 [concrete]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %Copyable, (%Copy.impl_witness.cda) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.e76: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [concrete]
// CHECK:STDOUT:   %.dee: type = fn_type_with_self_type %Copy.WithSelf.Op.type.e76, %Copy.facet [concrete]
// CHECK:STDOUT:   %Copyable.as.Copy.impl.Op.type: type = fn_type @Copyable.as.Copy.impl.Op [concrete]
// CHECK:STDOUT:   %Copyable.as.Copy.impl.Op: %Copyable.as.Copy.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ae9: ref %Copyable = splice_block %.0d6 {
// CHECK:STDOUT:       %.fa1: %Copyable = specific_inst @AssignTemplate.%src.ref, @AssignTemplate(%Copyable)
// CHECK:STDOUT:       %impl.elem0.428: %.dee = impl_witness_access %Copy.impl_witness.cda, element0 [concrete = %Copyable.as.Copy.impl.Op]
// CHECK:STDOUT:       %bound_method: <bound method> = bound_method %.fa1, %impl.elem0.428
// CHECK:STDOUT:       %.245: ref %Copyable = splice_block %.d20 {
// CHECK:STDOUT:         %.0d6: ref %Copyable = specific_inst @AssignTemplate.%dst.ref, @AssignTemplate(%Copyable)
// CHECK:STDOUT:         %.d20: ref %Copyable = assign_storage %.0d6
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %Copyable.as.Copy.impl.Op.call: init %Copyable to %.245 = call %bound_method(%.fa1)
// CHECK:STDOUT:       assign %.245, %Copyable.as.Copy.impl.Op.call
// CHECK:STDOUT:       finish_assign %.0d6, %.245
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.db1: ref %Copyable = splice_block %.ae9 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.import_ref.feed: %Copyable.as.Copy.impl.Op.type = import_ref Main//types, loc27_25, loaded [concrete = constants.%Copyable.as.Copy.impl.Op]
// CHECK:STDOUT:   %Copy.impl_witness_table.463 = impl_witness_table (%Main.import_ref.feed), @Copyable.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @AssignTemplate(%T.loc8_29.2: type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %.loc10_7.5: <instruction> = assign_action %dst.ref, %src.ref [template]
// CHECK:STDOUT:   %.loc10_7.6: type = type_of_inst %.loc10_7.5 [template = %.loc10_7.6 (constants.%.a73)]
// CHECK:STDOUT:   %.loc10_7.7: @AssignTemplate.%.loc10_7.6 (%.a73) = splice_inst %.loc10_7.5 [template = %.loc10_7.7 (constants.%.96e)]
// CHECK:STDOUT:   %require_complete.loc10: <witness> = require_complete_type %.loc10_7.6 [template = %require_complete.loc10 (constants.%require_complete.cda)]
// CHECK:STDOUT:   %.loc10_7.8: <instruction> = convert_to_category_action %.loc10_7.2, discarded [template]
// CHECK:STDOUT:   %.loc10_7.9: @AssignTemplate.%.loc10_7.6 (%.a73) = splice_inst %.loc10_7.8 [template = %.loc10_7.9 (constants.%.eab)]
// CHECK:STDOUT:   %.loc10_7.10: <instruction> = destroy_temporaries_action (%.loc10_7.8), invalid [template]
// CHECK:STDOUT:   %.loc10_7.11: %empty_tuple.type = splice_inst %.loc10_7.10 [template = %.loc10_7.11 (constants.%.8e7)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%dst.param: ref @AssignTemplate.%T.loc8_29.1 (%T.d9fe7a.1), %src.param: @AssignTemplate.%T.loc8_29.1 (%T.d9fe7a.1)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %dst.ref: ref @AssignTemplate.%T.loc8_29.1 (%T.d9fe7a.1) = name_ref dst, %dst
// CHECK:STDOUT:     %src.ref: @AssignTemplate.%T.loc8_29.1 (%T.d9fe7a.1) = name_ref src, %src
// CHECK:STDOUT:     %.loc10_7.1: type = type_of_inst %.loc10_7.5 [template = %.loc10_7.6 (constants.%.a73)]
// CHECK:STDOUT:     %.loc10_7.2: @AssignTemplate.%.loc10_7.6 (%.a73) = splice_inst %.loc10_7.5 [template = %.loc10_7.7 (constants.%.96e)]
// CHECK:STDOUT:     %.loc10_7.3: @AssignTemplate.%.loc10_7.6 (%.a73) = splice_inst %.loc10_7.8 [template = %.loc10_7.9 (constants.%.eab)]
// CHECK:STDOUT:     %.loc10_7.4: %empty_tuple.type = splice_inst %.loc10_7.10 [template = %.loc10_7.11 (constants.%.8e7)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_3.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc10_3.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_3.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc10_3.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_3.3(%self.param: ref %Copyable) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc10_3.3(%self.param: ref %Copyable) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AssignTemplate(constants.%T.d9fe7a.1) {
// CHECK:STDOUT:   %T.patt.loc8_29.2 => constants.%T.patt.f66dc0.1
// CHECK:STDOUT:   %T.loc8_29.1 => constants.%T.d9fe7a.1
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.e6836e.1
// CHECK:STDOUT:   %dst.param_patt.loc8_44.2 => constants.%dst.param_patt.d21
// CHECK:STDOUT:   %dst.patt.loc8_44.2 => constants.%dst.patt.df1
// CHECK:STDOUT:   %src.param_patt.loc8_52.2 => constants.%src.param_patt.531
// CHECK:STDOUT:   %src.patt.loc8_52.2 => constants.%src.patt.609
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AssignTemplate(constants.%Copyable) {
// CHECK:STDOUT:   %T.patt.loc8_29.2 => constants.%T.patt.f66dc0.1
// CHECK:STDOUT:   %T.loc8_29.1 => constants.%Copyable
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.26e
// CHECK:STDOUT:   %dst.param_patt.loc8_44.2 => constants.%dst.param_patt.d04
// CHECK:STDOUT:   %dst.patt.loc8_44.2 => constants.%dst.patt.12d
// CHECK:STDOUT:   %src.param_patt.loc8_52.2 => constants.%src.param_patt.8df
// CHECK:STDOUT:   %src.patt.loc8_52.2 => constants.%src.patt.d61
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc8 => constants.%complete_type.31e
// CHECK:STDOUT:   %.loc10_7.5 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc10_7.6 => constants.%Copyable
// CHECK:STDOUT:   %.loc10_7.7 => <not constant>
// CHECK:STDOUT:   %require_complete.loc10 => constants.%complete_type.31e
// CHECK:STDOUT:   %.loc10_7.8 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc10_7.9 => <not constant>
// CHECK:STDOUT:   %.loc10_7.10 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc10_7.11 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
