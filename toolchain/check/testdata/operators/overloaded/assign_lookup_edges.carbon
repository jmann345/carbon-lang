// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/operators/overloaded/assign_lookup_edges.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/operators/overloaded/assign_lookup_edges.carbon

// --- lhs.carbon

library "[[@TEST_NAME]]";

class C {
  var n: i32;
}

// --- rhs.carbon

library "[[@TEST_NAME]]";

import library "lhs";

class D {}

// The impl is in the library of the right-hand type, not of `C`.
impl C as Core.AssignWith(D) {
  fn Op(ref self, unused other: D) { self.n = 0; }
}

// --- middle.carbon

library "[[@TEST_NAME]]";

import library "rhs";

fn MakeD() -> D { return {}; }

// --- indirect_import.carbon

library "[[@TEST_NAME]]";

import library "lhs";
import library "middle";

// `D` and the impl are reachable only through the return type of `MakeD`.
fn F(ref c: C) {
  //@dump-sem-ir-begin
  c = MakeD();
  //@dump-sem-ir-end
}

// --- box.carbon

library "[[@TEST_NAME]]";

class Box(T: type) {
  var v: T;
}

impl forall [T: Core.Copy] Box(T) as Core.AssignWith(Box(T)) {
  fn Op(ref self, other: Box(T)) { self.v = other.v; }
}

// --- nested_generic.carbon

library "[[@TEST_NAME]]";

import library "box";

fn AssignBox[T: Core.Copy](ref dst: Box(T), src: Box(T)) {
  //@dump-sem-ir-begin
  dst = src;
  //@dump-sem-ir-end
}

fn G(ref a: Box(i32), b: Box(i32)) {
  AssignBox(ref a, b);
  //@dump-sem-ir-begin
  a = b;
  //@dump-sem-ir-end
}

// --- fail_generic_impl_requirement_not_met.carbon

library "[[@TEST_NAME]]";

import library "box";

// `T` is not known to be `Core.Copy`, so the impl for `Box(T)` does not apply.
fn AssignAnyBox[T: type](ref dst: Box(T), src: Box(T)) {
  // CHECK:STDERR:        ╭─┤ fail_generic_impl_requirement_not_met.carbon:[[@LINE+8]]:9
  // CHECK:STDERR: ->     │   dst = src;
  // CHECK:STDERR:        ·         ━┳━
  // CHECK:STDERR:        ·          ┗━━┫ error: cannot copy value of type `Box(T)` [CopyOfUncopyableType]
  // CHECK:STDERR:        ·          ╰────┤ type `Box(T)` does not implement interface `Core.Copy`
  // CHECK:STDERR:        ·               │ [MissingImplInMemberAccessInContext]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  dst = src;
}

// --- fail_specialized_after_assignment.carbon

library "[[@TEST_NAME]]";

class W(U: type) {
  var n: i32;
}

impl forall [U: type] W(U) as Core.AssignWith(W(U)) {
  fn Op(ref self, unused other: W(U)) { self.n = 0; }
}

fn F(ref a: W(()), b: W(())) {
  // CHECK:STDERR:        ╭─┤ fail_specialized_after_assignment.carbon:[[@LINE+18]]:3
  // CHECK:STDERR:        │ impl forall [U: type] W(U) as Core.AssignWith(W(U)) {
  // CHECK:STDERR:        · ──────────────────────────┬──────────────────────────
  // CHECK:STDERR:        ·                           ╰──┤ the use had selected the `impl` here
  // CHECK:STDERR:        ·                              │ [PoisonedImplLookupConcreteResultNotePreviousImpl]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   a = b;
  // CHECK:STDERR:        ·   ┳━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: found `impl` that would change the result of an earlier use of
  // CHECK:STDERR:        ·      ┃        `W(()) as Core.AssignWith(W(()))`
  // CHECK:STDERR:        ·      ┃        [PoisonedImplLookupConcreteResult]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ impl W(()) as Core.AssignWith(W(())) {
  // CHECK:STDERR:        · ──────────────┬───────────────────────
  // CHECK:STDERR:        ·               ╰──┤ the use would select the `impl` here but it was not found yet
  // CHECK:STDERR:        ·                  │ [PoisonedImplLookupConcreteResultNoteBadImpl]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  a = b;
}

impl W(()) as Core.AssignWith(W(())) {
  fn Op(ref self, unused other: W(())) { self.n = 1; }
}

// --- fail_impl_missing_op.carbon

library "[[@TEST_NAME]]";

class C {
  var n: i32;
}

// CHECK:STDERR:        ╭─┤ fail_impl_missing_op.carbon:[[@LINE+13]]:1
// CHECK:STDERR: ->     │ impl C as Core.AssignWith(C) {}
// CHECK:STDERR:        · ━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·         ┗━━┫ error: missing implementation of Op in impl of interface AssignWith
// CHECK:STDERR:        ·            ┃        [ImplMissingFunction]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ {{.*}}/prelude/operators/assign.carbon
// CHECK:STDERR:        │   fn Op(ref self, other: Other);
// CHECK:STDERR:        ·   ───────────────┬──────────────
// CHECK:STDERR:        ·                  ╰──┤ associated function Op declared here
// CHECK:STDERR:        ·                     │ [AssociatedFunctionHere]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
impl C as Core.AssignWith(C) {}

fn F(ref a: C, b: C) {
  a = b;
}

// CHECK:STDOUT: --- indirect_import.carbon = $indirect_import
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %MakeD.type: type = fn_type @MakeD [concrete]
// CHECK:STDOUT:   %MakeD: %MakeD.type = struct_value () [concrete]
// CHECK:STDOUT:   %D: type = class_type @D [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %AssignWith.type.43e: type = facet_type <@AssignWith, @AssignWith(%D)> [concrete]
// CHECK:STDOUT:   %AssignWith.impl_witness.cd3: <witness> = impl_witness imports.%AssignWith.impl_witness_table.4c9 [concrete]
// CHECK:STDOUT:   %AssignWith.facet.700: %AssignWith.type.43e = facet_value %C, (%AssignWith.impl_witness.cd3) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.6b4: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%D, %AssignWith.facet.700) [concrete]
// CHECK:STDOUT:   %.949: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.6b4, %AssignWith.facet.700 [concrete]
// CHECK:STDOUT:   %C.as.AssignWith.impl.Op.type: type = fn_type @C.as.AssignWith.impl.Op [concrete]
// CHECK:STDOUT:   %C.as.AssignWith.impl.Op: %C.as.AssignWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc10_13.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.f61: %SubobjectDestroy.type = facet_value %D, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.30f: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.f61) [concrete]
// CHECK:STDOUT:   %Destroy.facet: %Destroy.type = facet_value %D, (%DestroyImpl.impl_witness.30f, %custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.MakeD: %MakeD.type = import_ref Main//middle, MakeD, loaded [concrete = constants.%MakeD]
// CHECK:STDOUT:   %Main.import_ref.b97: %C.as.AssignWith.impl.Op.type = import_ref Main//rhs, loc10_36, loaded [concrete = constants.%C.as.AssignWith.impl.Op]
// CHECK:STDOUT:   %AssignWith.impl_witness_table.4c9 = impl_witness_table (%Main.import_ref.b97), @C.as.AssignWith.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%c.param: ref %C) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %c.ref: ref %C = name_ref c, %c
// CHECK:STDOUT:   %MakeD.ref: %MakeD.type = name_ref MakeD, imports.%Main.MakeD [concrete = constants.%MakeD]
// CHECK:STDOUT:   %.loc10_13.1: ref %D = temporary_storage
// CHECK:STDOUT:   %MakeD.call: init %D to %.loc10_13.1 = call %MakeD.ref()
// CHECK:STDOUT:   %impl.elem0: %.949 = impl_witness_access constants.%AssignWith.impl_witness.cd3, element0 [concrete = constants.%C.as.AssignWith.impl.Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %c.ref, %impl.elem0
// CHECK:STDOUT:   %.loc10_13.2: ref %D = temporary %.loc10_13.1, %MakeD.call
// CHECK:STDOUT:   %.loc10_13.3: %D = acquire_value %.loc10_13.2
// CHECK:STDOUT:   %C.as.AssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method(%c.ref, %.loc10_13.3)
// CHECK:STDOUT:   %Destroy.facet.loc10_13.1: %Destroy.type = facet_value constants.%D, (constants.%DestroyImpl.impl_witness.30f, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc10_13.4: %Destroy.type = converted constants.%D, %Destroy.facet.loc10_13.1 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %Destroy.facet.loc10_13.2: %Destroy.type = facet_value constants.%D, (constants.%DestroyImpl.impl_witness.30f, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc10_13.5: %Destroy.type = converted constants.%D, %Destroy.facet.loc10_13.2 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc10_13.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_13.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_13.2(%self.param: ref %D) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- nested_generic.carbon = $nested_generic
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %pattern_type.e81: type = pattern_type %Copy.type [concrete]
// CHECK:STDOUT:   %T.patt.fe6: %pattern_type.e81 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.f84: %Copy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %T.as_type: type = facet_access_type %T.f84 [symbolic]
// CHECK:STDOUT:   %Box.e3a: type = class_type @Box, @Box(%T.as_type) [symbolic]
// CHECK:STDOUT:   %pattern_type.bea: type = pattern_type %Box.e3a [symbolic]
// CHECK:STDOUT:   %dst.param_patt.a47: %pattern_type.bea = ref_param_pattern [symbolic]
// CHECK:STDOUT:   %dst.patt.7ba: %pattern_type.bea = wrapper_binding_pattern dst, %dst.param_patt.a47 [symbolic]
// CHECK:STDOUT:   %src.param_patt.224: %pattern_type.bea = value_param_pattern [symbolic]
// CHECK:STDOUT:   %src.patt.d0f: %pattern_type.bea = wrapper_binding_pattern src, %src.param_patt.224 [symbolic]
// CHECK:STDOUT:   %Other: type = symbolic_binding Other, 0 [symbolic]
// CHECK:STDOUT:   %AssignWith.type.293: type = facet_type <@AssignWith, @AssignWith(%Other)> [symbolic]
// CHECK:STDOUT:   %Self.ea1: %AssignWith.type.293 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %AssignWith.assoc_type.e61: type = assoc_entity_type @AssignWith, @AssignWith(%Other) [symbolic]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.e84: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%Other, %Self.ea1) [symbolic]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.018: %AssignWith.WithSelf.Op.type.e84 = struct_value () [symbolic]
// CHECK:STDOUT:   %AssignWith.type.a8e: type = facet_type <@AssignWith, @AssignWith(%Box.e3a)> [symbolic]
// CHECK:STDOUT:   %Box.as.AssignWith.impl.Op.type.7f9: type = fn_type @Box.as.AssignWith.impl.Op, @Box.as.AssignWith.impl(%T.f84) [symbolic]
// CHECK:STDOUT:   %Box.as.AssignWith.impl.Op.476: %Box.as.AssignWith.impl.Op.type.7f9 = struct_value () [symbolic]
// CHECK:STDOUT:   %require_complete.357: <witness> = require_complete_type %AssignWith.type.a8e [symbolic]
// CHECK:STDOUT:   %AssignWith.lookup_impl_witness: <witness> = lookup_impl_witness %Box.e3a, @AssignWith, @AssignWith(%Box.e3a) [symbolic]
// CHECK:STDOUT:   %AssignWith.assoc_type.896: type = assoc_entity_type @AssignWith, @AssignWith(%Box.e3a) [symbolic]
// CHECK:STDOUT:   %assoc0.962: %AssignWith.assoc_type.896 = assoc_entity element0, imports.%Core.import_ref.d62 [symbolic]
// CHECK:STDOUT:   %assoc0.45b: %AssignWith.assoc_type.e61 = assoc_entity element0, imports.%Core.import_ref.5cb [symbolic]
// CHECK:STDOUT:   %AssignWith.facet.8df: %AssignWith.type.a8e = facet_value %Box.e3a, (%AssignWith.lookup_impl_witness) [symbolic]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.e39: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%Box.e3a, %AssignWith.facet.8df) [symbolic]
// CHECK:STDOUT:   %.1f5: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.e39, %AssignWith.facet.8df [symbolic]
// CHECK:STDOUT:   %impl.elem0.f32: %.1f5 = impl_witness_access %AssignWith.lookup_impl_witness, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.c41: <specific function> = specific_impl_function %impl.elem0.f32, @AssignWith.WithSelf.Op(%Box.e3a, %AssignWith.facet.8df) [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Box.c70: type = class_type @Box, @Box(%i32) [concrete]
// CHECK:STDOUT:   %pattern_type.d1b: type = pattern_type %Box.c70 [concrete]
// CHECK:STDOUT:   %struct_type.v.8ce: type = struct_type {.v: %i32} [concrete]
// CHECK:STDOUT:   %complete_type.b70: <witness> = complete_type_witness %struct_type.v.8ce [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.a1d: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.3c1: %Int.as.Copy.impl.Op.type.a1d = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.8af: <witness> = impl_witness imports.%Copy.impl_witness_table.f44, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %i32, (%Copy.impl_witness.8af) [concrete]
// CHECK:STDOUT:   %dst.param_patt.31d: %pattern_type.d1b = ref_param_pattern [concrete]
// CHECK:STDOUT:   %dst.patt.635: %pattern_type.d1b = wrapper_binding_pattern dst, %dst.param_patt.31d [concrete]
// CHECK:STDOUT:   %src.param_patt.cdf: %pattern_type.d1b = value_param_pattern [concrete]
// CHECK:STDOUT:   %src.patt.413: %pattern_type.d1b = wrapper_binding_pattern src, %src.param_patt.cdf [concrete]
// CHECK:STDOUT:   %AssignWith.type.875: type = facet_type <@AssignWith, @AssignWith(%Box.c70)> [concrete]
// CHECK:STDOUT:   %AssignWith.impl_witness.964: <witness> = impl_witness imports.%AssignWith.impl_witness_table.305, @Box.as.AssignWith.impl(%Copy.facet) [concrete]
// CHECK:STDOUT:   %AssignWith.assoc_type.0ac: type = assoc_entity_type @AssignWith, @AssignWith(%Box.c70) [concrete]
// CHECK:STDOUT:   %assoc0.cdc: %AssignWith.assoc_type.0ac = assoc_entity element0, imports.%Core.import_ref.d62 [concrete]
// CHECK:STDOUT:   %AssignWith.facet.870: %AssignWith.type.875 = facet_value %Box.c70, (%AssignWith.impl_witness.964) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.404: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%Box.c70, %AssignWith.facet.870) [concrete]
// CHECK:STDOUT:   %.d4d: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.404, %AssignWith.facet.870 [concrete]
// CHECK:STDOUT:   %complete_type.09d: <witness> = complete_type_witness %AssignWith.type.875 [concrete]
// CHECK:STDOUT:   %Box.as.AssignWith.impl.Op.type.9e8: type = fn_type @Box.as.AssignWith.impl.Op, @Box.as.AssignWith.impl(%Copy.facet) [concrete]
// CHECK:STDOUT:   %Box.as.AssignWith.impl.Op.f4a: %Box.as.AssignWith.impl.Op.type.9e8 = struct_value () [concrete]
// CHECK:STDOUT:   %Box.as.AssignWith.impl.Op.specific_fn: <specific function> = specific_function %Box.as.AssignWith.impl.Op.f4a, @Box.as.AssignWith.impl.Op(%Copy.facet) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.7929: @AssignWith.WithSelf.%AssignWith.assoc_type (%AssignWith.assoc_type.e61) = import_ref Core//prelude/operators/assign, loc{{\d+_\d+}}, loaded [symbolic = @AssignWith.WithSelf.%assoc0 (constants.%assoc0.45b)]
// CHECK:STDOUT:   %Core.import_ref.d62: @AssignWith.WithSelf.%AssignWith.WithSelf.Op.type (%AssignWith.WithSelf.Op.type.e84) = import_ref Core//prelude/operators/assign, loc{{\d+_\d+}}, loaded [symbolic = @AssignWith.WithSelf.%AssignWith.WithSelf.Op (constants.%AssignWith.WithSelf.Op.018)]
// CHECK:STDOUT:   %Main.import_ref.cdc: @Box.as.AssignWith.impl.%Box.as.AssignWith.impl.Op.type (%Box.as.AssignWith.impl.Op.type.7f9) = import_ref Main//box, loc9_34, loaded [symbolic = @Box.as.AssignWith.impl.%Box.as.AssignWith.impl.Op (constants.%Box.as.AssignWith.impl.Op.476)]
// CHECK:STDOUT:   %AssignWith.impl_witness_table.305 = impl_witness_table (%Main.import_ref.cdc), @Box.as.AssignWith.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.5cb = import_ref Core//prelude/operators/assign, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.72f: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.a1d) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.3c1)]
// CHECK:STDOUT:   %Copy.impl_witness_table.f44 = impl_witness_table (%Core.import_ref.72f), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @AssignBox(%T.loc6_15.2: %Copy.type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %AssignWith.type.loc8_7.2: type = facet_type <@AssignWith, @AssignWith(%Box.loc6_42.1)> [symbolic = %AssignWith.type.loc8_7.2 (constants.%AssignWith.type.a8e)]
// CHECK:STDOUT:   %require_complete.loc8: <witness> = require_complete_type %AssignWith.type.loc8_7.2 [symbolic = %require_complete.loc8 (constants.%require_complete.357)]
// CHECK:STDOUT:   %AssignWith.assoc_type: type = assoc_entity_type @AssignWith, @AssignWith(%Box.loc6_42.1) [symbolic = %AssignWith.assoc_type (constants.%AssignWith.assoc_type.896)]
// CHECK:STDOUT:   %assoc0: @AssignBox.%AssignWith.assoc_type (%AssignWith.assoc_type.896) = assoc_entity element0, imports.%Core.import_ref.d62 [symbolic = %assoc0 (constants.%assoc0.962)]
// CHECK:STDOUT:   %AssignWith.lookup_impl_witness: <witness> = lookup_impl_witness %Box.loc6_42.1, @AssignWith, @AssignWith(%Box.loc6_42.1) [symbolic = %AssignWith.lookup_impl_witness (constants.%AssignWith.lookup_impl_witness)]
// CHECK:STDOUT:   %AssignWith.facet: @AssignBox.%AssignWith.type.loc8_7.2 (%AssignWith.type.a8e) = facet_value %Box.loc6_42.1, (%AssignWith.lookup_impl_witness) [symbolic = %AssignWith.facet (constants.%AssignWith.facet.8df)]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%Box.loc6_42.1, %AssignWith.facet) [symbolic = %AssignWith.WithSelf.Op.type (constants.%AssignWith.WithSelf.Op.type.e39)]
// CHECK:STDOUT:   %.loc8_7.2: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type, %AssignWith.facet [symbolic = %.loc8_7.2 (constants.%.1f5)]
// CHECK:STDOUT:   %impl.elem0.loc8_7.2: @AssignBox.%.loc8_7.2 (%.1f5) = impl_witness_access %AssignWith.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc8_7.2 (constants.%impl.elem0.f32)]
// CHECK:STDOUT:   %specific_impl_fn.loc8_7.2: <specific function> = specific_impl_function %impl.elem0.loc8_7.2, @AssignWith.WithSelf.Op(%Box.loc6_42.1, %AssignWith.facet) [symbolic = %specific_impl_fn.loc8_7.2 (constants.%specific_impl_fn.c41)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%dst.param: ref @AssignBox.%Box.loc6_42.1 (%Box.e3a), %src.param: @AssignBox.%Box.loc6_42.1 (%Box.e3a)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %dst.ref: ref @AssignBox.%Box.loc6_42.1 (%Box.e3a) = name_ref dst, %dst
// CHECK:STDOUT:     %src.ref: @AssignBox.%Box.loc6_42.1 (%Box.e3a) = name_ref src, %src
// CHECK:STDOUT:     %AssignWith.type.loc8_7.1: type = facet_type <@AssignWith, @AssignWith(constants.%Box.e3a)> [symbolic = %AssignWith.type.loc8_7.2 (constants.%AssignWith.type.a8e)]
// CHECK:STDOUT:     %.loc8_7.1: @AssignBox.%AssignWith.assoc_type (%AssignWith.assoc_type.896) = specific_constant imports.%Core.import_ref.7929, @AssignWith.WithSelf(constants.%Box.e3a, constants.%Self.ea1) [symbolic = %assoc0 (constants.%assoc0.962)]
// CHECK:STDOUT:     %Op.ref: @AssignBox.%AssignWith.assoc_type (%AssignWith.assoc_type.896) = name_ref Op, %.loc8_7.1 [symbolic = %assoc0 (constants.%assoc0.962)]
// CHECK:STDOUT:     %impl.elem0.loc8_7.1: @AssignBox.%.loc8_7.2 (%.1f5) = impl_witness_access constants.%AssignWith.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc8_7.2 (constants.%impl.elem0.f32)]
// CHECK:STDOUT:     %bound_method.loc8_7.1: <bound method> = bound_method %dst.ref, %impl.elem0.loc8_7.1
// CHECK:STDOUT:     %specific_impl_fn.loc8_7.1: <specific function> = specific_impl_function %impl.elem0.loc8_7.1, @AssignWith.WithSelf.Op(constants.%Box.e3a, constants.%AssignWith.facet.8df) [symbolic = %specific_impl_fn.loc8_7.2 (constants.%specific_impl_fn.c41)]
// CHECK:STDOUT:     %bound_method.loc8_7.2: <bound method> = bound_method %dst.ref, %specific_impl_fn.loc8_7.1
// CHECK:STDOUT:     %AssignWith.WithSelf.Op.call: init %empty_tuple.type = call %bound_method.loc8_7.2(%dst.ref, %src.ref)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @G(%a.param: ref %Box.c70, %b.param: %Box.c70) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %a.ref.loc15: ref %Box.c70 = name_ref a, %a
// CHECK:STDOUT:   %b.ref.loc15: %Box.c70 = name_ref b, %b
// CHECK:STDOUT:   %impl.elem0: %.d4d = impl_witness_access constants.%AssignWith.impl_witness.964, element0 [concrete = constants.%Box.as.AssignWith.impl.Op.f4a]
// CHECK:STDOUT:   %bound_method.loc15_5.1: <bound method> = bound_method %a.ref.loc15, %impl.elem0
// CHECK:STDOUT:   %Copy.facet.loc15_5.1: %Copy.type = facet_value constants.%i32, (constants.%Copy.impl_witness.8af) [concrete = constants.%Copy.facet]
// CHECK:STDOUT:   %.loc15_5.1: %Copy.type = converted constants.%i32, %Copy.facet.loc15_5.1 [concrete = constants.%Copy.facet]
// CHECK:STDOUT:   %Copy.facet.loc15_5.2: %Copy.type = facet_value constants.%i32, (constants.%Copy.impl_witness.8af) [concrete = constants.%Copy.facet]
// CHECK:STDOUT:   %.loc15_5.2: %Copy.type = converted constants.%i32, %Copy.facet.loc15_5.2 [concrete = constants.%Copy.facet]
// CHECK:STDOUT:   %Copy.facet.loc15_5.3: %Copy.type = facet_value constants.%i32, (constants.%Copy.impl_witness.8af) [concrete = constants.%Copy.facet]
// CHECK:STDOUT:   %.loc15_5.3: %Copy.type = converted constants.%i32, %Copy.facet.loc15_5.3 [concrete = constants.%Copy.facet]
// CHECK:STDOUT:   %Copy.facet.loc15_5.4: %Copy.type = facet_value constants.%i32, (constants.%Copy.impl_witness.8af) [concrete = constants.%Copy.facet]
// CHECK:STDOUT:   %.loc15_5.4: %Copy.type = converted constants.%i32, %Copy.facet.loc15_5.4 [concrete = constants.%Copy.facet]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Box.as.AssignWith.impl.Op(constants.%Copy.facet) [concrete = constants.%Box.as.AssignWith.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc15_5.2: <bound method> = bound_method %a.ref.loc15, %specific_fn
// CHECK:STDOUT:   %Box.as.AssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method.loc15_5.2(%a.ref.loc15, %b.ref.loc15)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AssignBox(constants.%T.f84) {
// CHECK:STDOUT:   %T.patt.loc6_15.2 => constants.%T.patt.fe6
// CHECK:STDOUT:   %T.loc6_15.1 => constants.%T.f84
// CHECK:STDOUT:   %T.as_type.loc6_42.1 => constants.%T.as_type
// CHECK:STDOUT:   %Box.loc6_42.1 => constants.%Box.e3a
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.bea
// CHECK:STDOUT:   %dst.param_patt.loc6_35.2 => constants.%dst.param_patt.a47
// CHECK:STDOUT:   %dst.patt.loc6_35.2 => constants.%dst.patt.7ba
// CHECK:STDOUT:   %src.param_patt.loc6_48.2 => constants.%src.param_patt.224
// CHECK:STDOUT:   %src.patt.loc6_48.2 => constants.%src.patt.d0f
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AssignBox(constants.%Copy.facet) {
// CHECK:STDOUT:   %T.patt.loc6_15.2 => constants.%T.patt.fe6
// CHECK:STDOUT:   %T.loc6_15.1 => constants.%Copy.facet
// CHECK:STDOUT:   %T.as_type.loc6_42.1 => constants.%i32
// CHECK:STDOUT:   %Box.loc6_42.1 => constants.%Box.c70
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.d1b
// CHECK:STDOUT:   %dst.param_patt.loc6_35.2 => constants.%dst.param_patt.31d
// CHECK:STDOUT:   %dst.patt.loc6_35.2 => constants.%dst.patt.635
// CHECK:STDOUT:   %src.param_patt.loc6_48.2 => constants.%src.param_patt.cdf
// CHECK:STDOUT:   %src.patt.loc6_48.2 => constants.%src.patt.413
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc6 => constants.%complete_type.b70
// CHECK:STDOUT:   %AssignWith.type.loc8_7.2 => constants.%AssignWith.type.875
// CHECK:STDOUT:   %require_complete.loc8 => constants.%complete_type.09d
// CHECK:STDOUT:   %AssignWith.assoc_type => constants.%AssignWith.assoc_type.0ac
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.cdc
// CHECK:STDOUT:   %AssignWith.lookup_impl_witness => constants.%AssignWith.impl_witness.964
// CHECK:STDOUT:   %AssignWith.facet => constants.%AssignWith.facet.870
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type => constants.%AssignWith.WithSelf.Op.type.404
// CHECK:STDOUT:   %.loc8_7.2 => constants.%.d4d
// CHECK:STDOUT:   %impl.elem0.loc8_7.2 => constants.%Box.as.AssignWith.impl.Op.f4a
// CHECK:STDOUT:   %specific_impl_fn.loc8_7.2 => constants.%Box.as.AssignWith.impl.Op.specific_fn
// CHECK:STDOUT: }
// CHECK:STDOUT:
