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
  dst = src;
}

fn F(ref a: Plain, b: Plain) {
  // CHECK:STDERR:        ╭─┤ fail_template_uncopyable_on_instantiation.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │   dst = src;
  // CHECK:STDERR:        ·         ─┬─
  // CHECK:STDERR:        ·          ╰──┤ cannot copy value of type `Plain` [CopyOfUncopyableType]
  // CHECK:STDERR:        ·          ╰────┤ type `Plain` does not implement interface `Core.Copy`
  // CHECK:STDERR:        ·               │ [MissingImplInMemberAccessInContext]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   AssignTemplate(ref a, b);
  // CHECK:STDERR:        ·   ━━━━━━━┳━━━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: unable to monomorphize specific `AssignTemplate(Plain)`
  // CHECK:STDERR:        ·             ┃        [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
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
// CHECK:STDOUT:   %AssignWith.type.447: type = facet_type <@AssignWith, @AssignWith(%C)> [concrete]
// CHECK:STDOUT:   %AssignWith.impl_witness.2aa: <witness> = impl_witness imports.%AssignWith.impl_witness_table.42b [concrete]
// CHECK:STDOUT:   %AssignWith.facet.da5: %AssignWith.type.447 = facet_value %C, (%AssignWith.impl_witness.2aa) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.e07: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%C, %AssignWith.facet.da5) [concrete]
// CHECK:STDOUT:   %.a01: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.e07, %AssignWith.facet.da5 [concrete]
// CHECK:STDOUT:   %C.as.AssignWith.impl.Op.type: type = fn_type @C.as.AssignWith.impl.Op [concrete]
// CHECK:STDOUT:   %C.as.AssignWith.impl.Op: %C.as.AssignWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.import_ref.b97: %C.as.AssignWith.impl.Op.type = import_ref Main//types, loc11_29, loaded [concrete = constants.%C.as.AssignWith.impl.Op]
// CHECK:STDOUT:   %AssignWith.impl_witness_table.42b = impl_witness_table (%Main.import_ref.b97), @C.as.AssignWith.impl.d5d [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%a.param: %ptr.6b6, %b.param: %C) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %ptr.6b6 = name_ref a, %a
// CHECK:STDOUT:   %.loc8: ref %C = deref %a.ref
// CHECK:STDOUT:   %b.ref: %C = name_ref b, %b
// CHECK:STDOUT:   %impl.elem0: %.a01 = impl_witness_access constants.%AssignWith.impl_witness.2aa, element0 [concrete = constants.%C.as.AssignWith.impl.Op]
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
// CHECK:STDOUT:   %AssignWith.impl_witness.cd3: <witness> = impl_witness imports.%AssignWith.impl_witness_table.4c9 [concrete]
// CHECK:STDOUT:   %AssignWith.facet.700: %AssignWith.type.43e = facet_value %C, (%AssignWith.impl_witness.cd3) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.6b4: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%D, %AssignWith.facet.700) [concrete]
// CHECK:STDOUT:   %.949: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.6b4, %AssignWith.facet.700 [concrete]
// CHECK:STDOUT:   %C.as.AssignWith.impl.Op.type: type = fn_type @C.as.AssignWith.impl.Op [concrete]
// CHECK:STDOUT:   %C.as.AssignWith.impl.Op: %C.as.AssignWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.import_ref.b97: %C.as.AssignWith.impl.Op.type = import_ref Main//types, loc15_36, loaded [concrete = constants.%C.as.AssignWith.impl.Op]
// CHECK:STDOUT:   %AssignWith.impl_witness_table.4c9 = impl_witness_table (%Main.import_ref.b97), @C.as.AssignWith.impl.89b [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%a.param: ref %C, %d.param: %D) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: ref %C = name_ref a, %a
// CHECK:STDOUT:   %d.ref: %D = name_ref d, %d
// CHECK:STDOUT:   %impl.elem0: %.949 = impl_witness_access constants.%AssignWith.impl_witness.cd3, element0 [concrete = constants.%C.as.AssignWith.impl.Op]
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
// CHECK:STDOUT:   %T.patt.3a0592.1: %pattern_type.9a587c.2 = symbolic_binding_pattern T, 0 [symbolic]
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
// CHECK:STDOUT:   %T.patt.loc6_16.2 => constants.%T.patt.3a0592.1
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
// CHECK:STDOUT:   %T.patt.loc6_16.2 => constants.%T.patt.3a0592.1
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
// CHECK:STDOUT: fn @F(%p.param: ref %Plain, %t.param: ref %tuple.type.35f) {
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
// CHECK:STDOUT:   %t.ref: ref %tuple.type.35f = name_ref t, %t
// CHECK:STDOUT:   %int_3: Core.IntLiteral = int_value 3 [concrete = constants.%int_3.1ba]
// CHECK:STDOUT:   %int_4: Core.IntLiteral = int_value 4 [concrete = constants.%int_4.0c1]
// CHECK:STDOUT:   %.loc9_12.1: %tuple.type.f94 = tuple_literal (%int_3, %int_4) [concrete = constants.%tuple.302]
// CHECK:STDOUT:   %impl.elem0.loc9_12.1: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc9_12.1: <bound method> = bound_method %int_3, %impl.elem0.loc9_12.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.b3c]
// CHECK:STDOUT:   %specific_fn.loc9_12.1: <specific function> = specific_function %impl.elem0.loc9_12.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc9_12.2: <bound method> = bound_method %int_3, %specific_fn.loc9_12.1 [concrete = constants.%bound_method.fb0]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc9_12.1: init %i32 = call %bound_method.loc9_12.2(%int_3) [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %.loc9_12.2: init %i32 = converted %int_3, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc9_12.1 [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %tuple.elem0: ref %i32 = tuple_access %t.ref, element0
// CHECK:STDOUT:   %.loc9_12.3: init %i32 to %tuple.elem0 = in_place_init %.loc9_12.2 [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %impl.elem0.loc9_12.2: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc9_12.3: <bound method> = bound_method %int_4, %impl.elem0.loc9_12.2 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.776]
// CHECK:STDOUT:   %specific_fn.loc9_12.2: <specific function> = specific_function %impl.elem0.loc9_12.2, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc9_12.4: <bound method> = bound_method %int_4, %specific_fn.loc9_12.2 [concrete = constants.%bound_method.7fa]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc9_12.2: init %i32 = call %bound_method.loc9_12.4(%int_4) [concrete = constants.%int_4.6bf]
// CHECK:STDOUT:   %.loc9_12.4: init %i32 = converted %int_4, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc9_12.2 [concrete = constants.%int_4.6bf]
// CHECK:STDOUT:   %tuple.elem1: ref %i32 = tuple_access %t.ref, element1
// CHECK:STDOUT:   %.loc9_12.5: init %i32 to %tuple.elem1 = in_place_init %.loc9_12.4 [concrete = constants.%int_4.6bf]
// CHECK:STDOUT:   %.loc9_12.6: init %tuple.type.35f to %t.ref = tuple_init (%.loc9_12.3, %.loc9_12.5) [concrete = constants.%tuple.859]
// CHECK:STDOUT:   %.loc9_5: init %tuple.type.35f = converted %.loc9_12.1, %.loc9_12.6 [concrete = constants.%tuple.859]
// CHECK:STDOUT:   assign %t.ref, %.loc9_5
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
// CHECK:STDOUT:   %AssignWith.impl_witness.096: <witness> = impl_witness @E.as.AssignWith.impl.%AssignWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %E.as.AssignWith.impl.Op.type: type = fn_type @E.as.AssignWith.impl.Op [concrete]
// CHECK:STDOUT:   %E.as.AssignWith.impl.Op: %E.as.AssignWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %AssignWith.facet.51c: %AssignWith.type.43e = facet_value %E, (%AssignWith.impl_witness.096) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.20b: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%D, %AssignWith.facet.51c) [concrete]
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
// CHECK:STDOUT:   %.953: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.20b, %AssignWith.facet.51c [concrete]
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
// CHECK:STDOUT:   %impl.elem0.loc19: %.953 = impl_witness_access constants.%AssignWith.impl_witness.096, element0 [concrete = constants.%E.as.AssignWith.impl.Op]
// CHECK:STDOUT:   %bound_method.loc19: <bound method> = bound_method %e.ref.loc19, %impl.elem0.loc19
// CHECK:STDOUT:   %E.as.AssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method.loc19(%e.ref.loc19, %d.ref)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- todo_assigned_above_impl.carbon = $todo_assigned_above_impl
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %C.elem: type = unbound_element_type %C, %i32 [concrete]
// CHECK:STDOUT:   %struct_type.n.4d4: type = struct_type {.n: %i32} [concrete]
// CHECK:STDOUT:   %MakeC.type: type = fn_type @MakeC [concrete]
// CHECK:STDOUT:   %MakeC: %MakeC.type = struct_value () [concrete]
// CHECK:STDOUT:   %AssignWith.type.447: type = facet_type <@AssignWith, @AssignWith(%C)> [concrete]
// CHECK:STDOUT:   %AssignWith.impl_witness.00b: <witness> = impl_witness @C.as.AssignWith.impl.%AssignWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %C.as.AssignWith.impl.Op.type: type = fn_type @C.as.AssignWith.impl.Op [concrete]
// CHECK:STDOUT:   %C.as.AssignWith.impl.Op: %C.as.AssignWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %AssignWith.facet.60a: %AssignWith.type.447 = facet_value %C, (%AssignWith.impl_witness.00b) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.0c0: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%C, %AssignWith.facet.60a) [concrete]
// CHECK:STDOUT:   %.587: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.0c0, %AssignWith.facet.60a [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc25_13.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c2b: %Destroy.type = facet_value %i32, (%DestroyImpl.impl_witness.077, %custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc25_13.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.3: %SubobjectDestroy.WithSelf.Op.type.6870fd.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.978: %SubobjectDestroy.type = facet_value %C, (%custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.1e5: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.978) [concrete]
// CHECK:STDOUT:   %Destroy.facet.eb2: %Destroy.type = facet_value %C, (%DestroyImpl.impl_witness.1e5, %custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Before(%c.param: ref %C) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %c.ref: ref %C = name_ref c, %c
// CHECK:STDOUT:   %MakeC.ref: %MakeC.type = name_ref MakeC, file.%MakeC.decl [concrete = constants.%MakeC]
// CHECK:STDOUT:   %.loc15: ref %C = splice_block %c.ref {}
// CHECK:STDOUT:   %MakeC.call: init %C to %.loc15 = call %MakeC.ref()
// CHECK:STDOUT:   assign %c.ref, %MakeC.call
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @After(%c.param: ref %C) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %c.ref: ref %C = name_ref c, %c
// CHECK:STDOUT:   %MakeC.ref: %MakeC.type = name_ref MakeC, file.%MakeC.decl [concrete = constants.%MakeC]
// CHECK:STDOUT:   %.loc25_13.1: ref %C = temporary_storage
// CHECK:STDOUT:   %MakeC.call: init %C to %.loc25_13.1 = call %MakeC.ref()
// CHECK:STDOUT:   %impl.elem0: %.587 = impl_witness_access constants.%AssignWith.impl_witness.00b, element0 [concrete = constants.%C.as.AssignWith.impl.Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %c.ref, %impl.elem0
// CHECK:STDOUT:   %.loc25_13.2: ref %C = temporary %.loc25_13.1, %MakeC.call
// CHECK:STDOUT:   %.loc25_13.3: %C = acquire_value %.loc25_13.2
// CHECK:STDOUT:   %C.as.AssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method(%c.ref, %.loc25_13.3)
// CHECK:STDOUT:   %Destroy.facet.loc25_13.1: %Destroy.type = facet_value constants.%C, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.eb2]
// CHECK:STDOUT:   %.loc25_13.4: %Destroy.type = converted constants.%C, %Destroy.facet.loc25_13.1 [concrete = constants.%Destroy.facet.eb2]
// CHECK:STDOUT:   %Destroy.facet.loc25_13.2: %Destroy.type = facet_value constants.%C, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.eb2]
// CHECK:STDOUT:   %.loc25_13.5: %Destroy.type = converted constants.%C, %Destroy.facet.loc25_13.2 [concrete = constants.%Destroy.facet.eb2]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc25_13.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc25_13.1(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc25_13.2(%self.param: ref %struct_type.n.4d4) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc25_13.1: ref %i32 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc25_13.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc25_13.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc25_13.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc25_13.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc25_13.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc25_13.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc25_13.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc25_13.3(%self.param: ref %C) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %n.ref: %C.elem = name_ref n, @C.%field_decl [concrete = @C.%field_decl]
// CHECK:STDOUT:   %.loc25_13.1: ref %i32 = class_element_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc25_13.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc25_13.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc25_13.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc25_13.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc25_13.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc25_13.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc25_13.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- todo_generic_without_assign_constraint.carbon = $todo_generic_without_assign_constraint
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %pattern_type.e81: type = pattern_type %Copy.type [concrete]
// CHECK:STDOUT:   %T.patt.fe6: %pattern_type.e81 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.f84: %Copy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type: type = facet_access_type %T.f84 [symbolic]
// CHECK:STDOUT:   %pattern_type.2c66b4.2: type = pattern_type %T.as_type [symbolic]
// CHECK:STDOUT:   %dst.param_patt.4e7: %pattern_type.2c66b4.2 = ref_param_pattern [symbolic]
// CHECK:STDOUT:   %dst.patt.2e6: %pattern_type.2c66b4.2 = wrapper_binding_pattern dst, %dst.param_patt.4e7 [symbolic]
// CHECK:STDOUT:   %src.param_patt.317: %pattern_type.2c66b4.2 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %src.patt.9fd: %pattern_type.2c66b4.2 = wrapper_binding_pattern src, %src.param_patt.317 [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.d9c: <witness> = lookup_impl_witness %T.f84, @Copy [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.d2f9c3.2: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%T.f84) [symbolic]
// CHECK:STDOUT:   %.8bf: type = fn_type_with_self_type %Copy.WithSelf.Op.type.d2f9c3.2, %T.f84 [symbolic]
// CHECK:STDOUT:   %impl.elem0.bb5: %.8bf = impl_witness_access %Copy.lookup_impl_witness.d9c, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.2ac: <specific function> = specific_impl_function %impl.elem0.bb5, @Copy.WithSelf.Op(%T.f84) [symbolic]
// CHECK:STDOUT:   %K: type = class_type @K [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %struct_type.n: type = struct_type {.n: %i32} [concrete]
// CHECK:STDOUT:   %complete_type.31e: <witness> = complete_type_witness %struct_type.n [concrete]
// CHECK:STDOUT:   %pattern_type.b70: type = pattern_type %K [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.c87: <witness> = impl_witness imports.%Copy.impl_witness_table.4d4 [concrete]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %K, (%Copy.impl_witness.c87) [concrete]
// CHECK:STDOUT:   %dst.param_patt.88c: %pattern_type.b70 = ref_param_pattern [concrete]
// CHECK:STDOUT:   %dst.patt.057: %pattern_type.b70 = wrapper_binding_pattern dst, %dst.param_patt.88c [concrete]
// CHECK:STDOUT:   %src.param_patt.dad: %pattern_type.b70 = value_param_pattern [concrete]
// CHECK:STDOUT:   %src.patt.067: %pattern_type.b70 = wrapper_binding_pattern src, %src.param_patt.dad [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.68f: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [concrete]
// CHECK:STDOUT:   %.49b: type = fn_type_with_self_type %Copy.WithSelf.Op.type.68f, %Copy.facet [concrete]
// CHECK:STDOUT:   %K.as.Copy.impl.Op.type: type = fn_type @K.as.Copy.impl.Op [concrete]
// CHECK:STDOUT:   %K.as.Copy.impl.Op: %K.as.Copy.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.import_ref.7b3: %K.as.Copy.impl.Op.type = import_ref Main//copyable, loc8_25, loaded [concrete = constants.%K.as.Copy.impl.Op]
// CHECK:STDOUT:   %Copy.impl_witness_table.4d4 = impl_witness_table (%Main.import_ref.7b3), @K.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @CopyInto(%T.loc8_14.2: %Copy.type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Copy.WithSelf.Op.type: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%T.loc8_14.1) [symbolic = %Copy.WithSelf.Op.type (constants.%Copy.WithSelf.Op.type.d2f9c3.2)]
// CHECK:STDOUT:   %.loc10_9.3: type = fn_type_with_self_type %Copy.WithSelf.Op.type, %T.loc8_14.1 [symbolic = %.loc10_9.3 (constants.%.8bf)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc8_14.1, @Copy [symbolic = %Copy.lookup_impl_witness (constants.%Copy.lookup_impl_witness.d9c)]
// CHECK:STDOUT:   %impl.elem0.loc10_9.2: @CopyInto.%.loc10_9.3 (%.8bf) = impl_witness_access %Copy.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc10_9.2 (constants.%impl.elem0.bb5)]
// CHECK:STDOUT:   %specific_impl_fn.loc10_9.2: <specific function> = specific_impl_function %impl.elem0.loc10_9.2, @Copy.WithSelf.Op(%T.loc8_14.1) [symbolic = %specific_impl_fn.loc10_9.2 (constants.%specific_impl_fn.2ac)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%dst.param: ref @CopyInto.%T.as_type.loc8_36.1 (%T.as_type), %src.param: @CopyInto.%T.as_type.loc8_36.1 (%T.as_type)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %dst.ref: ref @CopyInto.%T.as_type.loc8_36.1 (%T.as_type) = name_ref dst, %dst
// CHECK:STDOUT:     %src.ref: @CopyInto.%T.as_type.loc8_36.1 (%T.as_type) = name_ref src, %src
// CHECK:STDOUT:     %impl.elem0.loc10_9.1: @CopyInto.%.loc10_9.3 (%.8bf) = impl_witness_access constants.%Copy.lookup_impl_witness.d9c, element0 [symbolic = %impl.elem0.loc10_9.2 (constants.%impl.elem0.bb5)]
// CHECK:STDOUT:     %bound_method.loc10_9.1: <bound method> = bound_method %src.ref, %impl.elem0.loc10_9.1
// CHECK:STDOUT:     %.loc10_9.1: %Copy.type = converted constants.%T.as_type, constants.%T.f84 [symbolic = %T.loc8_14.1 (constants.%T.f84)]
// CHECK:STDOUT:     %.loc10_9.2: %Copy.type = converted constants.%T.as_type, constants.%T.f84 [symbolic = %T.loc8_14.1 (constants.%T.f84)]
// CHECK:STDOUT:     %specific_impl_fn.loc10_9.1: <specific function> = specific_impl_function %impl.elem0.loc10_9.1, @Copy.WithSelf.Op(constants.%T.f84) [symbolic = %specific_impl_fn.loc10_9.2 (constants.%specific_impl_fn.2ac)]
// CHECK:STDOUT:     %bound_method.loc10_9.2: <bound method> = bound_method %src.ref, %specific_impl_fn.loc10_9.1
// CHECK:STDOUT:     %.loc10_3: ref @CopyInto.%T.as_type.loc8_36.1 (%T.as_type) = splice_block %dst.ref {}
// CHECK:STDOUT:     %Copy.WithSelf.Op.call: init @CopyInto.%T.as_type.loc8_36.1 (%T.as_type) to %.loc10_3 = call %bound_method.loc10_9.2(%src.ref)
// CHECK:STDOUT:     assign %dst.ref, %Copy.WithSelf.Op.call
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @CopyInto(constants.%T.f84) {
// CHECK:STDOUT:   %T.patt.loc8_14.2 => constants.%T.patt.fe6
// CHECK:STDOUT:   %T.loc8_14.1 => constants.%T.f84
// CHECK:STDOUT:   %T.as_type.loc8_36.1 => constants.%T.as_type
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.2c66b4.2
// CHECK:STDOUT:   %dst.param_patt.loc8_34.2 => constants.%dst.param_patt.4e7
// CHECK:STDOUT:   %dst.patt.loc8_34.2 => constants.%dst.patt.2e6
// CHECK:STDOUT:   %src.param_patt.loc8_42.2 => constants.%src.param_patt.317
// CHECK:STDOUT:   %src.patt.loc8_42.2 => constants.%src.patt.9fd
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @CopyInto(constants.%Copy.facet) {
// CHECK:STDOUT:   %T.patt.loc8_14.2 => constants.%T.patt.fe6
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
// CHECK:STDOUT:   %Copy.WithSelf.Op.type => constants.%Copy.WithSelf.Op.type.68f
// CHECK:STDOUT:   %.loc10_9.3 => constants.%.49b
// CHECK:STDOUT:   %Copy.lookup_impl_witness => constants.%Copy.impl_witness.c87
// CHECK:STDOUT:   %impl.elem0.loc10_9.2 => constants.%K.as.Copy.impl.Op
// CHECK:STDOUT:   %specific_impl_fn.loc10_9.2 => constants.%K.as.Copy.impl.Op
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- template_dependent_uses_impl.carbon = $template_dependent_uses_impl
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %pattern_type.9a5: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.3a0592.1: %pattern_type.9a5 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.67db0b.1: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.51d1c4.1: type = pattern_type %T.67db0b.1 [template]
// CHECK:STDOUT:   %dst.param_patt.2ba: %pattern_type.51d1c4.1 = ref_param_pattern [template]
// CHECK:STDOUT:   %dst.patt.7e5: %pattern_type.51d1c4.1 = wrapper_binding_pattern dst, %dst.param_patt.2ba [template]
// CHECK:STDOUT:   %src.param_patt.b14: %pattern_type.51d1c4.1 = value_param_pattern [template]
// CHECK:STDOUT:   %src.patt.e98: %pattern_type.51d1c4.1 = wrapper_binding_pattern src, %src.param_patt.b14 [template]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (<instruction>) [concrete]
// CHECK:STDOUT:   %.1db: type = type_of_inst @AssignTemplate.%tuple.elem0 [template]
// CHECK:STDOUT:   %.f42: %.1db = splice_inst @AssignTemplate.%tuple.elem0 [template]
// CHECK:STDOUT:   %require_complete.2fe: <witness> = require_complete_type %.1db [template]
// CHECK:STDOUT:   %.9b7: %.1db = splice_inst @AssignTemplate.%.loc11_7.8 [template]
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
// CHECK:STDOUT:   %AssignWith.type.383: type = facet_type <@AssignWith, @AssignWith(%K)> [concrete]
// CHECK:STDOUT:   %AssignWith.impl_witness.f5e: <witness> = impl_witness imports.%AssignWith.impl_witness_table.f4d [concrete]
// CHECK:STDOUT:   %AssignWith.facet.404: %AssignWith.type.383 = facet_value %K, (%AssignWith.impl_witness.f5e) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.c91: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%K, %AssignWith.facet.404) [concrete]
// CHECK:STDOUT:   %.f05: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.c91, %AssignWith.facet.404 [concrete]
// CHECK:STDOUT:   %K.as.AssignWith.impl.Op.type: type = fn_type @K.as.AssignWith.impl.Op [concrete]
// CHECK:STDOUT:   %K.as.AssignWith.impl.Op: %K.as.AssignWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.67a: init %empty_tuple.type = splice_block %K.as.AssignWith.impl.Op.call {
// CHECK:STDOUT:       %.153: %K = specific_inst @AssignTemplate.%src.ref, @AssignTemplate(%K)
// CHECK:STDOUT:       %.afa: ref %K = specific_inst @AssignTemplate.%dst.ref, @AssignTemplate(%K)
// CHECK:STDOUT:       %impl.elem0.c55: %.f05 = impl_witness_access %AssignWith.impl_witness.f5e, element0 [concrete = %K.as.AssignWith.impl.Op]
// CHECK:STDOUT:       %bound_method: <bound method> = bound_method %.afa, %impl.elem0.c55
// CHECK:STDOUT:       %K.as.AssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method(%.afa, %.153)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %tuple: %tuple.type = tuple_value (%inst.splice_block.426619.1) [concrete]
// CHECK:STDOUT:   %complete_type.782: <witness> = complete_type_witness %empty_tuple.type [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.d35: init %empty_tuple.type = splice_block %.67a {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.import_ref.b97: %K.as.AssignWith.impl.Op.type = import_ref Main//copyable, loc13_29, loaded [concrete = constants.%K.as.AssignWith.impl.Op]
// CHECK:STDOUT:   %AssignWith.impl_witness_table.f4d = impl_witness_table (%Main.import_ref.b97), @K.as.AssignWith.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @AssignTemplate(%T.loc9_29.2: type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %.loc11_7.5: %tuple.type = assign_action %dst.ref, %src.ref [template]
// CHECK:STDOUT:   %tuple.elem0: <instruction> = tuple_access %.loc11_7.5, element0 [template]
// CHECK:STDOUT:   %.loc11_7.6: type = type_of_inst %tuple.elem0 [template = %.loc11_7.6 (constants.%.1db)]
// CHECK:STDOUT:   %.loc11_7.7: @AssignTemplate.%.loc11_7.6 (%.1db) = splice_inst %tuple.elem0 [template = %.loc11_7.7 (constants.%.f42)]
// CHECK:STDOUT:   %require_complete.loc11: <witness> = require_complete_type %.loc11_7.6 [template = %require_complete.loc11 (constants.%require_complete.2fe)]
// CHECK:STDOUT:   %.loc11_7.8: <instruction> = convert_to_category_action %.loc11_7.2, element9 [template]
// CHECK:STDOUT:   %.loc11_7.9: @AssignTemplate.%.loc11_7.6 (%.1db) = splice_inst %.loc11_7.8 [template = %.loc11_7.9 (constants.%.9b7)]
// CHECK:STDOUT:   %.loc11_7.10: <instruction> = destroy_temporaries_action (%.loc11_7.8), invalid [template]
// CHECK:STDOUT:   %.loc11_7.11: %empty_tuple.type = splice_inst %.loc11_7.10 [template = %.loc11_7.11 (constants.%.8e7)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%dst.param: ref @AssignTemplate.%T.loc9_29.1 (%T.67db0b.1), %src.param: @AssignTemplate.%T.loc9_29.1 (%T.67db0b.1)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %dst.ref: ref @AssignTemplate.%T.loc9_29.1 (%T.67db0b.1) = name_ref dst, %dst
// CHECK:STDOUT:     %src.ref: @AssignTemplate.%T.loc9_29.1 (%T.67db0b.1) = name_ref src, %src
// CHECK:STDOUT:     %.loc11_7.1: type = type_of_inst %tuple.elem0 [template = %.loc11_7.6 (constants.%.1db)]
// CHECK:STDOUT:     %.loc11_7.2: @AssignTemplate.%.loc11_7.6 (%.1db) = splice_inst %tuple.elem0 [template = %.loc11_7.7 (constants.%.f42)]
// CHECK:STDOUT:     %.loc11_7.3: @AssignTemplate.%.loc11_7.6 (%.1db) = splice_inst %.loc11_7.8 [template = %.loc11_7.9 (constants.%.9b7)]
// CHECK:STDOUT:     %.loc11_7.4: %empty_tuple.type = splice_inst %.loc11_7.10 [template = %.loc11_7.11 (constants.%.8e7)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AssignTemplate(constants.%T.67db0b.1) {
// CHECK:STDOUT:   %T.patt.loc9_29.2 => constants.%T.patt.3a0592.1
// CHECK:STDOUT:   %T.loc9_29.1 => constants.%T.67db0b.1
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.51d1c4.1
// CHECK:STDOUT:   %dst.param_patt.loc9_44.2 => constants.%dst.param_patt.2ba
// CHECK:STDOUT:   %dst.patt.loc9_44.2 => constants.%dst.patt.7e5
// CHECK:STDOUT:   %src.param_patt.loc9_52.2 => constants.%src.param_patt.b14
// CHECK:STDOUT:   %src.patt.loc9_52.2 => constants.%src.patt.e98
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AssignTemplate(constants.%K) {
// CHECK:STDOUT:   %T.patt.loc9_29.2 => constants.%T.patt.3a0592.1
// CHECK:STDOUT:   %T.loc9_29.1 => constants.%K
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.b70
// CHECK:STDOUT:   %dst.param_patt.loc9_44.2 => constants.%dst.param_patt.88c
// CHECK:STDOUT:   %dst.patt.loc9_44.2 => constants.%dst.patt.057
// CHECK:STDOUT:   %src.param_patt.loc9_52.2 => constants.%src.param_patt.dad
// CHECK:STDOUT:   %src.patt.loc9_52.2 => constants.%src.patt.067
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc9 => constants.%complete_type.31e
// CHECK:STDOUT:   %.loc11_7.5 => constants.%tuple
// CHECK:STDOUT:   %tuple.elem0 => constants.%inst.splice_block.426619.1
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
// CHECK:STDOUT:   %pattern_type.9a5: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.3a0592.1: %pattern_type.9a5 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.67db0b.1: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.51d1c4.1: type = pattern_type %T.67db0b.1 [template]
// CHECK:STDOUT:   %dst.param_patt.2ba: %pattern_type.51d1c4.1 = ref_param_pattern [template]
// CHECK:STDOUT:   %dst.patt.7e5: %pattern_type.51d1c4.1 = wrapper_binding_pattern dst, %dst.param_patt.2ba [template]
// CHECK:STDOUT:   %src.param_patt.b14: %pattern_type.51d1c4.1 = value_param_pattern [template]
// CHECK:STDOUT:   %src.patt.e98: %pattern_type.51d1c4.1 = wrapper_binding_pattern src, %src.param_patt.b14 [template]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %tuple.type.f7a: type = tuple_type (<instruction>) [concrete]
// CHECK:STDOUT:   %.1db: type = type_of_inst @AssignTemplate.%tuple.elem0 [template]
// CHECK:STDOUT:   %.f42: %.1db = splice_inst @AssignTemplate.%tuple.elem0 [template]
// CHECK:STDOUT:   %require_complete.2fe: <witness> = require_complete_type %.1db [template]
// CHECK:STDOUT:   %.9b7: %.1db = splice_inst @AssignTemplate.%.loc10_7.8 [template]
// CHECK:STDOUT:   %.8e7: %empty_tuple.type = splice_inst @AssignTemplate.%.loc10_7.10 [template]
// CHECK:STDOUT:   %Copyable: type = class_type @Copyable [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %struct_type.n: type = struct_type {.n: %i32} [concrete]
// CHECK:STDOUT:   %complete_type.31e: <witness> = complete_type_witness %struct_type.n [concrete]
// CHECK:STDOUT:   %pattern_type.26e: type = pattern_type %Copyable [concrete]
// CHECK:STDOUT:   %dst.param_patt.d04: %pattern_type.26e = ref_param_pattern [concrete]
// CHECK:STDOUT:   %dst.patt.12d: %pattern_type.26e = wrapper_binding_pattern dst, %dst.param_patt.d04 [concrete]
// CHECK:STDOUT:   %src.param_patt.8df: %pattern_type.26e = value_param_pattern [concrete]
// CHECK:STDOUT:   %src.patt.d61: %pattern_type.26e = wrapper_binding_pattern src, %src.param_patt.8df [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.c00: <witness> = impl_witness imports.%Copy.impl_witness_table.a69 [concrete]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %Copyable, (%Copy.impl_witness.c00) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.43f: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [concrete]
// CHECK:STDOUT:   %.9d4: type = fn_type_with_self_type %Copy.WithSelf.Op.type.43f, %Copy.facet [concrete]
// CHECK:STDOUT:   %Copyable.as.Copy.impl.Op.type: type = fn_type @Copyable.as.Copy.impl.Op [concrete]
// CHECK:STDOUT:   %Copyable.as.Copy.impl.Op: %Copyable.as.Copy.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.9c6: ref %Copyable = splice_block %.e85 {
// CHECK:STDOUT:       %.ade: %Copyable = specific_inst @AssignTemplate.%src.ref, @AssignTemplate(%Copyable)
// CHECK:STDOUT:       %impl.elem0.5d3: %.9d4 = impl_witness_access %Copy.impl_witness.c00, element0 [concrete = %Copyable.as.Copy.impl.Op]
// CHECK:STDOUT:       %bound_method: <bound method> = bound_method %.ade, %impl.elem0.5d3
// CHECK:STDOUT:       %.e85: ref %Copyable = specific_inst @AssignTemplate.%dst.ref, @AssignTemplate(%Copyable)
// CHECK:STDOUT:       %Copyable.as.Copy.impl.Op.call: init %Copyable to %.e85 = call %bound_method(%.ade)
// CHECK:STDOUT:       assign %.e85, %Copyable.as.Copy.impl.Op.call
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %tuple.242: %tuple.type.f7a = tuple_value (%inst.splice_block.426619.1) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.91b: ref %Copyable = splice_block %.9c6 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.import_ref.b8e: %Copyable.as.Copy.impl.Op.type = import_ref Main//types, loc27_25, loaded [concrete = constants.%Copyable.as.Copy.impl.Op]
// CHECK:STDOUT:   %Copy.impl_witness_table.a69 = impl_witness_table (%Main.import_ref.b8e), @Copyable.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @AssignTemplate(%T.loc8_29.2: type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %.loc10_7.5: %tuple.type.f7a = assign_action %dst.ref, %src.ref [template]
// CHECK:STDOUT:   %tuple.elem0: <instruction> = tuple_access %.loc10_7.5, element0 [template]
// CHECK:STDOUT:   %.loc10_7.6: type = type_of_inst %tuple.elem0 [template = %.loc10_7.6 (constants.%.1db)]
// CHECK:STDOUT:   %.loc10_7.7: @AssignTemplate.%.loc10_7.6 (%.1db) = splice_inst %tuple.elem0 [template = %.loc10_7.7 (constants.%.f42)]
// CHECK:STDOUT:   %require_complete.loc10: <witness> = require_complete_type %.loc10_7.6 [template = %require_complete.loc10 (constants.%require_complete.2fe)]
// CHECK:STDOUT:   %.loc10_7.8: <instruction> = convert_to_category_action %.loc10_7.2, element9 [template]
// CHECK:STDOUT:   %.loc10_7.9: @AssignTemplate.%.loc10_7.6 (%.1db) = splice_inst %.loc10_7.8 [template = %.loc10_7.9 (constants.%.9b7)]
// CHECK:STDOUT:   %.loc10_7.10: <instruction> = destroy_temporaries_action (%.loc10_7.8), invalid [template]
// CHECK:STDOUT:   %.loc10_7.11: %empty_tuple.type = splice_inst %.loc10_7.10 [template = %.loc10_7.11 (constants.%.8e7)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%dst.param: ref @AssignTemplate.%T.loc8_29.1 (%T.67db0b.1), %src.param: @AssignTemplate.%T.loc8_29.1 (%T.67db0b.1)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %dst.ref: ref @AssignTemplate.%T.loc8_29.1 (%T.67db0b.1) = name_ref dst, %dst
// CHECK:STDOUT:     %src.ref: @AssignTemplate.%T.loc8_29.1 (%T.67db0b.1) = name_ref src, %src
// CHECK:STDOUT:     %.loc10_7.1: type = type_of_inst %tuple.elem0 [template = %.loc10_7.6 (constants.%.1db)]
// CHECK:STDOUT:     %.loc10_7.2: @AssignTemplate.%.loc10_7.6 (%.1db) = splice_inst %tuple.elem0 [template = %.loc10_7.7 (constants.%.f42)]
// CHECK:STDOUT:     %.loc10_7.3: @AssignTemplate.%.loc10_7.6 (%.1db) = splice_inst %.loc10_7.8 [template = %.loc10_7.9 (constants.%.9b7)]
// CHECK:STDOUT:     %.loc10_7.4: %empty_tuple.type = splice_inst %.loc10_7.10 [template = %.loc10_7.11 (constants.%.8e7)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AssignTemplate(constants.%T.67db0b.1) {
// CHECK:STDOUT:   %T.patt.loc8_29.2 => constants.%T.patt.3a0592.1
// CHECK:STDOUT:   %T.loc8_29.1 => constants.%T.67db0b.1
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.51d1c4.1
// CHECK:STDOUT:   %dst.param_patt.loc8_44.2 => constants.%dst.param_patt.2ba
// CHECK:STDOUT:   %dst.patt.loc8_44.2 => constants.%dst.patt.7e5
// CHECK:STDOUT:   %src.param_patt.loc8_52.2 => constants.%src.param_patt.b14
// CHECK:STDOUT:   %src.patt.loc8_52.2 => constants.%src.patt.e98
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AssignTemplate(constants.%Copyable) {
// CHECK:STDOUT:   %T.patt.loc8_29.2 => constants.%T.patt.3a0592.1
// CHECK:STDOUT:   %T.loc8_29.1 => constants.%Copyable
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.26e
// CHECK:STDOUT:   %dst.param_patt.loc8_44.2 => constants.%dst.param_patt.d04
// CHECK:STDOUT:   %dst.patt.loc8_44.2 => constants.%dst.patt.12d
// CHECK:STDOUT:   %src.param_patt.loc8_52.2 => constants.%src.param_patt.8df
// CHECK:STDOUT:   %src.patt.loc8_52.2 => constants.%src.patt.d61
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc8 => constants.%complete_type.31e
// CHECK:STDOUT:   %.loc10_7.5 => constants.%tuple.242
// CHECK:STDOUT:   %tuple.elem0 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc10_7.6 => constants.%Copyable
// CHECK:STDOUT:   %.loc10_7.7 => <not constant>
// CHECK:STDOUT:   %require_complete.loc10 => constants.%complete_type.31e
// CHECK:STDOUT:   %.loc10_7.8 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc10_7.9 => <not constant>
// CHECK:STDOUT:   %.loc10_7.10 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc10_7.11 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
