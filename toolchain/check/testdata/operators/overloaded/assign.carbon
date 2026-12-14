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

fn F(ref p: Plain, ref n: i32, ref t: (i32, i32)) {
  //@dump-sem-ir-begin
  p = {.n = 1};
  n = 2;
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

// --- todo_template_dependent.carbon

library "[[@TEST_NAME]]";

import library "copyable";

// TODO: Whether `T` implements `Core.AssignWith(T)` is known when the template
// is instantiated. The assignment is performed directly for every `T`, also
// when `T` is `K`.
fn AssignTemplate[template T: type](ref dst: T, src: T) {
  //@dump-sem-ir-begin
  dst = src;
  //@dump-sem-ir-end
}

fn F(ref a: K, b: K) {
  AssignTemplate(ref a, b);
}

// --- fail_not_assignable.carbon

library "[[@TEST_NAME]]";

import library "types";

fn F(a: C, b: C) {
  // CHECK:STDERR:        ╭─┤ fail_not_assignable.carbon:[[@LINE+14]]:3
  // CHECK:STDERR: ->     │   a = b;
  // CHECK:STDERR:        ·   ┳
  // CHECK:STDERR:        ·   ┗━━┫ error: expression is not assignable [AssignmentToNonAssignable]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_not_assignable.carbon:[[@LINE+8]]:7
  // CHECK:STDERR: ->     │   a = b;
  // CHECK:STDERR:        ·       ┳
  // CHECK:STDERR:        ·       ┗━━┫ error: cannot copy value of type `C` [CopyOfUncopyableType]
  // CHECK:STDERR:        ·       ╰────┤ type `C` does not implement interface `Core.Copy`
  // CHECK:STDERR:        ·            │ [MissingImplInMemberAccessInContext]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  a = b;
}

// --- fail_no_impl_for_right_hand_type.carbon

library "[[@TEST_NAME]]";

import library "types";

class X {}

fn F(ref a: C, x: X) {
  // CHECK:STDERR:        ╭─┤ fail_no_impl_for_right_hand_type.carbon:[[@LINE+9]]:3
  // CHECK:STDERR: ->     │   a = x;
  // CHECK:STDERR:        ·   ━━┳━━
  // CHECK:STDERR:        ·     ┗━━┫ error: cannot implicitly convert expression of type `X` to `C`
  // CHECK:STDERR:        ·     │  ┃        [ConversionFailure]
  // CHECK:STDERR:        ·     ╰────┤ type `X` does not implement interface `Core.ImplicitAs(C)`
  // CHECK:STDERR:        ·          │ [MissingImplInMemberAccessInContext]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  a = x;
}

// --- fail_todo_builtin_type_does_not_impl_assign.carbon

library "[[@TEST_NAME]]";

fn AssignSame[T: Core.Assign](ref dst: T, src: T) {
  dst = src;
}

// TODO: The design provides impls for built-in types, so this call is valid.
fn F(ref n: i32) {
  // CHECK:STDERR:        ╭─┤ fail_todo_builtin_type_does_not_impl_assign.carbon:[[@LINE+12]]:3
  // CHECK:STDERR:        │ fn AssignSame[T: Core.Assign](ref dst: T, src: T) {
  // CHECK:STDERR:        · ─────────────────────────┬─────────────────────────
  // CHECK:STDERR:        ·                          ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·                             │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   AssignSame(ref n, 1 as i32);
  // CHECK:STDERR:        ·   ━━━━┳━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·       ┗━━┫ error: cannot convert type `i32` into type implementing `Core.Assign`
  // CHECK:STDERR:        ·          ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  AssignSame(ref n, 1 as i32);
}

// CHECK:STDOUT: --- same_type.carbon = $same_type
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %ptr.6b6: type = ptr_type %C [concrete]
// CHECK:STDOUT:   %AssignWith.type.447: type = facet_type <@AssignWith, @AssignWith(%C)> [concrete]
// CHECK:STDOUT:   %AssignWith.impl_witness: <witness> = impl_witness imports.%AssignWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %AssignWith.facet: %AssignWith.type.447 = facet_value %C, (%AssignWith.impl_witness) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.e07: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%C, %AssignWith.facet) [concrete]
// CHECK:STDOUT:   %.a01: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.e07, %AssignWith.facet [concrete]
// CHECK:STDOUT:   %C.as.AssignWith.impl.Op.type: type = fn_type @C.as.AssignWith.impl.Op [concrete]
// CHECK:STDOUT:   %C.as.AssignWith.impl.Op: %C.as.AssignWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.import_ref.b97: %C.as.AssignWith.impl.Op.type = import_ref Main//types, loc11_29, loaded [concrete = constants.%C.as.AssignWith.impl.Op]
// CHECK:STDOUT:   %AssignWith.impl_witness_table = impl_witness_table (%Main.import_ref.b97), @C.as.AssignWith.impl.d5d [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%a.param: %ptr.6b6, %b.param: %C) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %ptr.6b6 = name_ref a, %a
// CHECK:STDOUT:   %.loc8: ref %C = deref %a.ref
// CHECK:STDOUT:   %b.ref: %C = name_ref b, %b
// CHECK:STDOUT:   %impl.elem0: %.a01 = impl_witness_access constants.%AssignWith.impl_witness, element0 [concrete = constants.%C.as.AssignWith.impl.Op]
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
// CHECK:STDOUT:   %AssignWith.type.43e: type = facet_type <@AssignWith, @AssignWith(%D)> [concrete]
// CHECK:STDOUT:   %AssignWith.impl_witness: <witness> = impl_witness imports.%AssignWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %AssignWith.facet: %AssignWith.type.43e = facet_value %C, (%AssignWith.impl_witness) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.6b4: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%D, %AssignWith.facet) [concrete]
// CHECK:STDOUT:   %.949: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.6b4, %AssignWith.facet [concrete]
// CHECK:STDOUT:   %C.as.AssignWith.impl.Op.type: type = fn_type @C.as.AssignWith.impl.Op [concrete]
// CHECK:STDOUT:   %C.as.AssignWith.impl.Op: %C.as.AssignWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.import_ref.b97: %C.as.AssignWith.impl.Op.type = import_ref Main//types, loc15_36, loaded [concrete = constants.%C.as.AssignWith.impl.Op]
// CHECK:STDOUT:   %AssignWith.impl_witness_table = impl_witness_table (%Main.import_ref.b97), @C.as.AssignWith.impl.89b [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%a.param: ref %C, %d.param: %D) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: ref %C = name_ref a, %a
// CHECK:STDOUT:   %d.ref: %D = name_ref d, %d
// CHECK:STDOUT:   %impl.elem0: %.949 = impl_witness_access constants.%AssignWith.impl_witness, element0 [concrete = constants.%C.as.AssignWith.impl.Op]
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
// CHECK:STDOUT:   %AssignWith.type.2932dd.1: type = facet_type <@AssignWith, @AssignWith(%Other)> [symbolic]
// CHECK:STDOUT:   %Self.ea15c1.1: %AssignWith.type.2932dd.1 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %AssignWith.assoc_type.e617b6.1: type = assoc_entity_type @AssignWith, @AssignWith(%Other) [symbolic]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.e84fc6.1: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%Other, %Self.ea15c1.1) [symbolic]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.018bf8.1: %AssignWith.WithSelf.Op.type.e84fc6.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %pattern_type.9a587c.2: type = pattern_type %Assign.type [concrete]
// CHECK:STDOUT:   %T.patt.3a0: %pattern_type.9a587c.2 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.f45: %Assign.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.190: type = facet_access_type %T.f45 [symbolic]
// CHECK:STDOUT:   %pattern_type.86a: type = pattern_type %T.as_type.190 [symbolic]
// CHECK:STDOUT:   %dst.param_patt.30e: %pattern_type.86a = ref_param_pattern [symbolic]
// CHECK:STDOUT:   %dst.patt.9a8: %pattern_type.86a = wrapper_binding_pattern dst, %dst.param_patt.30e [symbolic]
// CHECK:STDOUT:   %src.param_patt.43e: %pattern_type.86a = value_param_pattern [symbolic]
// CHECK:STDOUT:   %src.patt.ddc: %pattern_type.86a = wrapper_binding_pattern src, %src.param_patt.43e [symbolic]
// CHECK:STDOUT:   %AssignWith.type.cb62ed.2: type = facet_type <@AssignWith, @AssignWith(%T.as_type.190)> [symbolic]
// CHECK:STDOUT:   %AssignWith.lookup_impl_witness.098: <witness> = lookup_impl_witness %T.f45, @AssignWith, @AssignWith(%T.as_type.190) [symbolic]
// CHECK:STDOUT:   %AssignWith.assoc_type.5b2: type = assoc_entity_type @AssignWith, @AssignWith(%T.as_type.190) [symbolic]
// CHECK:STDOUT:   %assoc0.3ba: %AssignWith.assoc_type.5b2 = assoc_entity element0, imports.%Core.import_ref.d62 [symbolic]
// CHECK:STDOUT:   %require_complete.2f01f9.2: <witness> = require_complete_type %AssignWith.type.cb62ed.2 [symbolic]
// CHECK:STDOUT:   %assoc0.45b: %AssignWith.assoc_type.e617b6.1 = assoc_entity element0, imports.%Core.import_ref.5cb [symbolic]
// CHECK:STDOUT:   %AssignWith.facet.eb2: %AssignWith.type.cb62ed.2 = facet_value %T.as_type.190, (%AssignWith.lookup_impl_witness.098) [symbolic]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.a64: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%T.as_type.190, %AssignWith.facet.eb2) [symbolic]
// CHECK:STDOUT:   %.0e3: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.a64, %AssignWith.facet.eb2 [symbolic]
// CHECK:STDOUT:   %impl.elem0.5d5: %.0e3 = impl_witness_access %AssignWith.lookup_impl_witness.098, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.88b: <specific function> = specific_impl_function %impl.elem0.5d5, @AssignWith.WithSelf.Op(%T.as_type.190, %AssignWith.facet.eb2) [symbolic]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %struct_type.n: type = struct_type {.n: %i32} [concrete]
// CHECK:STDOUT:   %complete_type.31e: <witness> = complete_type_witness %struct_type.n [concrete]
// CHECK:STDOUT:   %pattern_type.98b: type = pattern_type %C [concrete]
// CHECK:STDOUT:   %AssignWith.type.447: type = facet_type <@AssignWith, @AssignWith(%C)> [concrete]
// CHECK:STDOUT:   %AssignWith.impl_witness.2aa: <witness> = impl_witness imports.%AssignWith.impl_witness_table.42b [concrete]
// CHECK:STDOUT:   %Assign.facet: %Assign.type = facet_value %C, (%AssignWith.impl_witness.2aa) [concrete]
// CHECK:STDOUT:   %dst.param_patt.e80: %pattern_type.98b = ref_param_pattern [concrete]
// CHECK:STDOUT:   %dst.patt.2fa: %pattern_type.98b = wrapper_binding_pattern dst, %dst.param_patt.e80 [concrete]
// CHECK:STDOUT:   %src.param_patt.10b: %pattern_type.98b = value_param_pattern [concrete]
// CHECK:STDOUT:   %src.patt.994: %pattern_type.98b = wrapper_binding_pattern src, %src.param_patt.10b [concrete]
// CHECK:STDOUT:   %AssignWith.assoc_type.2e7: type = assoc_entity_type @AssignWith, @AssignWith(%C) [concrete]
// CHECK:STDOUT:   %assoc0.fc8: %AssignWith.assoc_type.2e7 = assoc_entity element0, imports.%Core.import_ref.d62 [concrete]
// CHECK:STDOUT:   %complete_type.a24: <witness> = complete_type_witness %AssignWith.type.447 [concrete]
// CHECK:STDOUT:   %AssignWith.facet.da5: %AssignWith.type.447 = facet_value %C, (%AssignWith.impl_witness.2aa) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.e07: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%C, %AssignWith.facet.da5) [concrete]
// CHECK:STDOUT:   %.a01: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.e07, %AssignWith.facet.da5 [concrete]
// CHECK:STDOUT:   %C.as.AssignWith.impl.Op.type.43d658.1: type = fn_type @C.as.AssignWith.impl.Op.1 [concrete]
// CHECK:STDOUT:   %C.as.AssignWith.impl.Op.cc70d5.1: %C.as.AssignWith.impl.Op.type.43d658.1 = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.792: @AssignWith.WithSelf.%AssignWith.assoc_type (%AssignWith.assoc_type.e617b6.1) = import_ref Core//prelude/operators/assign, loc{{\d+_\d+}}, loaded [symbolic = @AssignWith.WithSelf.%assoc0 (constants.%assoc0.45b)]
// CHECK:STDOUT:   %Core.import_ref.d62: @AssignWith.WithSelf.%AssignWith.WithSelf.Op.type (%AssignWith.WithSelf.Op.type.e84fc6.1) = import_ref Core//prelude/operators/assign, loc{{\d+_\d+}}, loaded [symbolic = @AssignWith.WithSelf.%AssignWith.WithSelf.Op (constants.%AssignWith.WithSelf.Op.018bf8.1)]
// CHECK:STDOUT:   %Core.import_ref.5cb = import_ref Core//prelude/operators/assign, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Main.import_ref.b974dc.1: %C.as.AssignWith.impl.Op.type.43d658.1 = import_ref Main//types, loc11_29, loaded [concrete = constants.%C.as.AssignWith.impl.Op.cc70d5.1]
// CHECK:STDOUT:   %AssignWith.impl_witness_table.42b = impl_witness_table (%Main.import_ref.b974dc.1), @C.as.AssignWith.impl.d5d [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @AssignSame(%T.loc6_16.2: %Assign.type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %AssignWith.type.loc8_7.2: type = facet_type <@AssignWith, @AssignWith(%T.as_type.loc6_40.1)> [symbolic = %AssignWith.type.loc8_7.2 (constants.%AssignWith.type.cb62ed.2)]
// CHECK:STDOUT:   %require_complete.loc8: <witness> = require_complete_type %AssignWith.type.loc8_7.2 [symbolic = %require_complete.loc8 (constants.%require_complete.2f01f9.2)]
// CHECK:STDOUT:   %AssignWith.assoc_type: type = assoc_entity_type @AssignWith, @AssignWith(%T.as_type.loc6_40.1) [symbolic = %AssignWith.assoc_type (constants.%AssignWith.assoc_type.5b2)]
// CHECK:STDOUT:   %assoc0: @AssignSame.%AssignWith.assoc_type (%AssignWith.assoc_type.5b2) = assoc_entity element0, imports.%Core.import_ref.d62 [symbolic = %assoc0 (constants.%assoc0.3ba)]
// CHECK:STDOUT:   %AssignWith.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc6_16.1, @AssignWith, @AssignWith(%T.as_type.loc6_40.1) [symbolic = %AssignWith.lookup_impl_witness (constants.%AssignWith.lookup_impl_witness.098)]
// CHECK:STDOUT:   %AssignWith.facet: @AssignSame.%AssignWith.type.loc8_7.2 (%AssignWith.type.cb62ed.2) = facet_value %T.as_type.loc6_40.1, (%AssignWith.lookup_impl_witness) [symbolic = %AssignWith.facet (constants.%AssignWith.facet.eb2)]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%T.as_type.loc6_40.1, %AssignWith.facet) [symbolic = %AssignWith.WithSelf.Op.type (constants.%AssignWith.WithSelf.Op.type.a64)]
// CHECK:STDOUT:   %.loc8_7.2: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type, %AssignWith.facet [symbolic = %.loc8_7.2 (constants.%.0e3)]
// CHECK:STDOUT:   %impl.elem0.loc8_7.2: @AssignSame.%.loc8_7.2 (%.0e3) = impl_witness_access %AssignWith.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc8_7.2 (constants.%impl.elem0.5d5)]
// CHECK:STDOUT:   %specific_impl_fn.loc8_7.2: <specific function> = specific_impl_function %impl.elem0.loc8_7.2, @AssignWith.WithSelf.Op(%T.as_type.loc6_40.1, %AssignWith.facet) [symbolic = %specific_impl_fn.loc8_7.2 (constants.%specific_impl_fn.88b)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%dst.param: ref @AssignSame.%T.as_type.loc6_40.1 (%T.as_type.190), %src.param: @AssignSame.%T.as_type.loc6_40.1 (%T.as_type.190)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %dst.ref: ref @AssignSame.%T.as_type.loc6_40.1 (%T.as_type.190) = name_ref dst, %dst
// CHECK:STDOUT:     %src.ref: @AssignSame.%T.as_type.loc6_40.1 (%T.as_type.190) = name_ref src, %src
// CHECK:STDOUT:     %AssignWith.type.loc8_7.1: type = facet_type <@AssignWith, @AssignWith(constants.%T.as_type.190)> [symbolic = %AssignWith.type.loc8_7.2 (constants.%AssignWith.type.cb62ed.2)]
// CHECK:STDOUT:     %.loc8_7.1: @AssignSame.%AssignWith.assoc_type (%AssignWith.assoc_type.5b2) = specific_constant imports.%Core.import_ref.792, @AssignWith.WithSelf(constants.%T.as_type.190, constants.%Self.ea15c1.1) [symbolic = %assoc0 (constants.%assoc0.3ba)]
// CHECK:STDOUT:     %Op.ref: @AssignSame.%AssignWith.assoc_type (%AssignWith.assoc_type.5b2) = name_ref Op, %.loc8_7.1 [symbolic = %assoc0 (constants.%assoc0.3ba)]
// CHECK:STDOUT:     %impl.elem0.loc8_7.1: @AssignSame.%.loc8_7.2 (%.0e3) = impl_witness_access constants.%AssignWith.lookup_impl_witness.098, element0 [symbolic = %impl.elem0.loc8_7.2 (constants.%impl.elem0.5d5)]
// CHECK:STDOUT:     %bound_method.loc8_7.1: <bound method> = bound_method %dst.ref, %impl.elem0.loc8_7.1
// CHECK:STDOUT:     %specific_impl_fn.loc8_7.1: <specific function> = specific_impl_function %impl.elem0.loc8_7.1, @AssignWith.WithSelf.Op(constants.%T.as_type.190, constants.%AssignWith.facet.eb2) [symbolic = %specific_impl_fn.loc8_7.2 (constants.%specific_impl_fn.88b)]
// CHECK:STDOUT:     %bound_method.loc8_7.2: <bound method> = bound_method %dst.ref, %specific_impl_fn.loc8_7.1
// CHECK:STDOUT:     %AssignWith.WithSelf.Op.call: init %empty_tuple.type = call %bound_method.loc8_7.2(%dst.ref, %src.ref)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AssignSame(constants.%T.f45) {
// CHECK:STDOUT:   %T.patt.loc6_16.2 => constants.%T.patt.3a0
// CHECK:STDOUT:   %T.loc6_16.1 => constants.%T.f45
// CHECK:STDOUT:   %T.as_type.loc6_40.1 => constants.%T.as_type.190
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.86a
// CHECK:STDOUT:   %dst.param_patt.loc6_38.2 => constants.%dst.param_patt.30e
// CHECK:STDOUT:   %dst.patt.loc6_38.2 => constants.%dst.patt.9a8
// CHECK:STDOUT:   %src.param_patt.loc6_46.2 => constants.%src.param_patt.43e
// CHECK:STDOUT:   %src.patt.loc6_46.2 => constants.%src.patt.ddc
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AssignSame(constants.%Assign.facet) {
// CHECK:STDOUT:   %T.patt.loc6_16.2 => constants.%T.patt.3a0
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
// CHECK:STDOUT:   %AssignWith.type.loc8_7.2 => constants.%AssignWith.type.447
// CHECK:STDOUT:   %require_complete.loc8 => constants.%complete_type.a24
// CHECK:STDOUT:   %AssignWith.assoc_type => constants.%AssignWith.assoc_type.2e7
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.fc8
// CHECK:STDOUT:   %AssignWith.lookup_impl_witness => constants.%AssignWith.impl_witness.2aa
// CHECK:STDOUT:   %AssignWith.facet => constants.%AssignWith.facet.da5
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type => constants.%AssignWith.WithSelf.Op.type.e07
// CHECK:STDOUT:   %.loc8_7.2 => constants.%.a01
// CHECK:STDOUT:   %impl.elem0.loc8_7.2 => constants.%C.as.AssignWith.impl.Op.cc70d5.1
// CHECK:STDOUT:   %specific_impl_fn.loc8_7.2 => constants.%C.as.AssignWith.impl.Op.cc70d5.1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- no_impl_assigns_directly.carbon = $no_impl_assigns_directly
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Plain: type = class_type @Plain [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %tuple.type.35f: type = tuple_type (%i32, %i32) [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %struct_type.n.44a: type = struct_type {.n: Core.IntLiteral} [concrete]
// CHECK:STDOUT:   %struct: %struct_type.n.44a = struct_value (%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.6b0: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.d73: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.6b0 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.d73) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.58f: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.33a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.58f, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.282: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.3bd: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %Plain.val: %Plain = struct_value (%int_1.68a) [concrete]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.8a6: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %bound_method.a55: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_2.2e0: %i32 = int_value 2 [concrete]
// CHECK:STDOUT:   %int_3.1ba: Core.IntLiteral = int_value 3 [concrete]
// CHECK:STDOUT:   %int_4.0c1: Core.IntLiteral = int_value 4 [concrete]
// CHECK:STDOUT:   %tuple.type.f94: type = tuple_type (Core.IntLiteral, Core.IntLiteral) [concrete]
// CHECK:STDOUT:   %tuple.302: %tuple.type.f94 = tuple_value (%int_3.1ba, %int_4.0c1) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.b3c: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %bound_method.fb0: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_3.9f3: %i32 = int_value 3 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.776: <bound method> = bound_method %int_4.0c1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %bound_method.7fa: <bound method> = bound_method %int_4.0c1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_4.6bf: %i32 = int_value 4 [concrete]
// CHECK:STDOUT:   %tuple.859: %tuple.type.35f = tuple_value (%int_3.9f3, %int_4.6bf) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%p.param: ref %Plain, %n.param: ref %i32, %t.param: ref %tuple.type.35f) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %p.ref: ref %Plain = name_ref p, %p
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %.loc8_14.1: %struct_type.n.44a = struct_literal (%int_1) [concrete = constants.%struct]
// CHECK:STDOUT:   %impl.elem0.loc8: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc8_14.1: <bound method> = bound_method %int_1, %impl.elem0.loc8 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.282]
// CHECK:STDOUT:   %specific_fn.loc8: <specific function> = specific_function %impl.elem0.loc8, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc8_14.2: <bound method> = bound_method %int_1, %specific_fn.loc8 [concrete = constants.%bound_method.3bd]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc8: init %i32 = call %bound_method.loc8_14.2(%int_1) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc8_14.2: init %i32 = converted %int_1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc8 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc8_14.3: ref %i32 = class_element_access %p.ref, element0
// CHECK:STDOUT:   %.loc8_14.4: init %i32 to %.loc8_14.3 = in_place_init %.loc8_14.2 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc8_14.5: init %Plain to %p.ref = class_init (%.loc8_14.4) [concrete = constants.%Plain.val]
// CHECK:STDOUT:   %.loc8_5: init %Plain = converted %.loc8_14.1, %.loc8_14.5 [concrete = constants.%Plain.val]
// CHECK:STDOUT:   assign %p.ref, %.loc8_5
// CHECK:STDOUT:   %n.ref: ref %i32 = name_ref n, %n
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %impl.elem0.loc9: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc9_5.1: <bound method> = bound_method %int_2, %impl.elem0.loc9 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.8a6]
// CHECK:STDOUT:   %specific_fn.loc9: <specific function> = specific_function %impl.elem0.loc9, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc9_5.2: <bound method> = bound_method %int_2, %specific_fn.loc9 [concrete = constants.%bound_method.a55]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc9: init %i32 = call %bound_method.loc9_5.2(%int_2) [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc9: init %i32 = converted %int_2, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc9 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   assign %n.ref, %.loc9
// CHECK:STDOUT:   %t.ref: ref %tuple.type.35f = name_ref t, %t
// CHECK:STDOUT:   %int_3: Core.IntLiteral = int_value 3 [concrete = constants.%int_3.1ba]
// CHECK:STDOUT:   %int_4: Core.IntLiteral = int_value 4 [concrete = constants.%int_4.0c1]
// CHECK:STDOUT:   %.loc10_12.1: %tuple.type.f94 = tuple_literal (%int_3, %int_4) [concrete = constants.%tuple.302]
// CHECK:STDOUT:   %impl.elem0.loc10_12.1: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc10_12.1: <bound method> = bound_method %int_3, %impl.elem0.loc10_12.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.b3c]
// CHECK:STDOUT:   %specific_fn.loc10_12.1: <specific function> = specific_function %impl.elem0.loc10_12.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc10_12.2: <bound method> = bound_method %int_3, %specific_fn.loc10_12.1 [concrete = constants.%bound_method.fb0]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc10_12.1: init %i32 = call %bound_method.loc10_12.2(%int_3) [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %.loc10_12.2: init %i32 = converted %int_3, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc10_12.1 [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %tuple.elem0: ref %i32 = tuple_access %t.ref, element0
// CHECK:STDOUT:   %.loc10_12.3: init %i32 to %tuple.elem0 = in_place_init %.loc10_12.2 [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %impl.elem0.loc10_12.2: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc10_12.3: <bound method> = bound_method %int_4, %impl.elem0.loc10_12.2 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.776]
// CHECK:STDOUT:   %specific_fn.loc10_12.2: <specific function> = specific_function %impl.elem0.loc10_12.2, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc10_12.4: <bound method> = bound_method %int_4, %specific_fn.loc10_12.2 [concrete = constants.%bound_method.7fa]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc10_12.2: init %i32 = call %bound_method.loc10_12.4(%int_4) [concrete = constants.%int_4.6bf]
// CHECK:STDOUT:   %.loc10_12.4: init %i32 = converted %int_4, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc10_12.2 [concrete = constants.%int_4.6bf]
// CHECK:STDOUT:   %tuple.elem1: ref %i32 = tuple_access %t.ref, element1
// CHECK:STDOUT:   %.loc10_12.5: init %i32 to %tuple.elem1 = in_place_init %.loc10_12.4 [concrete = constants.%int_4.6bf]
// CHECK:STDOUT:   %.loc10_12.6: init %tuple.type.35f to %t.ref = tuple_init (%.loc10_12.3, %.loc10_12.5) [concrete = constants.%tuple.859]
// CHECK:STDOUT:   %.loc10_5: init %tuple.type.35f = converted %.loc10_12.1, %.loc10_12.6 [concrete = constants.%tuple.859]
// CHECK:STDOUT:   assign %t.ref, %.loc10_5
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- impl_for_other_type_only.carbon = $impl_for_other_type_only
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %E: type = class_type @E [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %D: type = class_type @D [concrete]
// CHECK:STDOUT:   %AssignWith.type.43e: type = facet_type <@AssignWith, @AssignWith(%D)> [concrete]
// CHECK:STDOUT:   %AssignWith.impl_witness: <witness> = impl_witness @E.as.AssignWith.impl.%AssignWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %E.as.AssignWith.impl.Op.type: type = fn_type @E.as.AssignWith.impl.Op [concrete]
// CHECK:STDOUT:   %E.as.AssignWith.impl.Op: %E.as.AssignWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %AssignWith.facet: %AssignWith.type.43e = facet_value %E, (%AssignWith.impl_witness) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.20b: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%D, %AssignWith.facet) [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.6b0: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.d73: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.6b0 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.d73) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.58f: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.33a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.58f, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %struct_type.n.44a: type = struct_type {.n: Core.IntLiteral} [concrete]
// CHECK:STDOUT:   %struct: %struct_type.n.44a = struct_value (%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.282: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %bound_method.3bd: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %E.val: %E = struct_value (%int_1.68a) [concrete]
// CHECK:STDOUT:   %.953: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.20b, %AssignWith.facet [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%e.param: ref %E, %d.param: %D) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %e.ref.loc18: ref %E = name_ref e, %e
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %.loc18_14.1: %struct_type.n.44a = struct_literal (%int_1) [concrete = constants.%struct]
// CHECK:STDOUT:   %impl.elem0.loc18: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc18_14.1: <bound method> = bound_method %int_1, %impl.elem0.loc18 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.282]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0.loc18, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc18_14.2: <bound method> = bound_method %int_1, %specific_fn [concrete = constants.%bound_method.3bd]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i32 = call %bound_method.loc18_14.2(%int_1) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc18_14.2: init %i32 = converted %int_1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc18_14.3: ref %i32 = class_element_access %e.ref.loc18, element0
// CHECK:STDOUT:   %.loc18_14.4: init %i32 to %.loc18_14.3 = in_place_init %.loc18_14.2 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc18_14.5: init %E to %e.ref.loc18 = class_init (%.loc18_14.4) [concrete = constants.%E.val]
// CHECK:STDOUT:   %.loc18_5: init %E = converted %.loc18_14.1, %.loc18_14.5 [concrete = constants.%E.val]
// CHECK:STDOUT:   assign %e.ref.loc18, %.loc18_5
// CHECK:STDOUT:   %e.ref.loc19: ref %E = name_ref e, %e
// CHECK:STDOUT:   %d.ref: %D = name_ref d, %d
// CHECK:STDOUT:   %impl.elem0.loc19: %.953 = impl_witness_access constants.%AssignWith.impl_witness, element0 [concrete = constants.%E.as.AssignWith.impl.Op]
// CHECK:STDOUT:   %bound_method.loc19: <bound method> = bound_method %e.ref.loc19, %impl.elem0.loc19
// CHECK:STDOUT:   %E.as.AssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method.loc19(%e.ref.loc19, %d.ref)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
