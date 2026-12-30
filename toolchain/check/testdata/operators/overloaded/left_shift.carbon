// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/operators/overloaded/left_shift.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/operators/overloaded/left_shift.carbon

// This file was generated from binary_op.carbon.tmpl. Run make_tests.sh to regenerate.

package User;

class C {};

impl C as Core.LeftShiftWith(C) where .Result = C {
  fn Op(unused self: C, unused other: C) -> C {
    return {};
  }
}
impl C as Core.LeftShiftAssignWith(C) {
  fn Op(unused ref self: C, unused other: C) {}
}

fn TestOp(a: C, b: C) -> C {
  //@dump-sem-ir-begin
  return a << b;
  //@dump-sem-ir-end
}

fn TestAssign(a: C*, b: C) {
  //@dump-sem-ir-begin
  *a <<= b;
  //@dump-sem-ir-end
}

class D {};

impl D as Core.LeftShift {
  fn Op(unused self: D, unused other: D) -> D {
    return {};
  }
}
impl D as Core.LeftShiftAssign {
  fn Op(unused ref self: D, unused other: D) {}
}

fn TestNamedConstraintOp(a: D, b: D) -> D {
  //@dump-sem-ir-begin
  return a << b;
  //@dump-sem-ir-end
}

fn TestNamedConstraintAssign(a: D*, b: D) {
  //@dump-sem-ir-begin
  *a <<= b;
  //@dump-sem-ir-end
}

fn TestGenericOp[T: Core.LeftShift](a: T, b: T) -> T {
  //@dump-sem-ir-begin
  return a << b;
  //@dump-sem-ir-end
}

fn TestGenericAssign[T: Core.LeftShiftAssign](a: T*, b: T) {
  //@dump-sem-ir-begin
  *a <<= b;
  //@dump-sem-ir-end
}

fn CallGeneric(c: C, cp: C*, d: D, dp: D*, i: i32, ip: i32*) {
  let _: C = TestGenericOp(c, c);
  TestGenericAssign(cp, c);
  let _: D = TestGenericOp(d, d);
  TestGenericAssign(dp, d);
  let _: i32 = TestGenericOp(i, i);
  TestGenericAssign(ip, i);
}

// CHECK:STDOUT: --- left_shift.carbon = $left_shift
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type.357: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Other: type = symbolic_binding Other, 0 [symbolic]
// CHECK:STDOUT:   %LeftShiftWith.type.b25: type = facet_type <@LeftShiftWith, @LeftShiftWith(%Other)> [symbolic]
// CHECK:STDOUT:   %Self.14f: %LeftShiftWith.type.b25 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %LeftShiftWith.assoc_type.fae: type = assoc_entity_type @LeftShiftWith, @LeftShiftWith(%Other) [symbolic]
// CHECK:STDOUT:   %assoc1.0ab: %LeftShiftWith.assoc_type.fae = assoc_entity element1, imports.%Core.Op.8ec [symbolic]
// CHECK:STDOUT:   %LeftShiftWith.WithSelf.Op.type.299: type = fn_type @LeftShiftWith.WithSelf.Op, @LeftShiftWith.WithSelf(%Other, %Self.14f) [symbolic]
// CHECK:STDOUT:   %LeftShiftWith.WithSelf.Op.249: %LeftShiftWith.WithSelf.Op.type.299 = struct_value () [symbolic]
// CHECK:STDOUT:   %LeftShiftWith.type.1fd: type = facet_type <@LeftShiftWith, @LeftShiftWith(%C)> [concrete]
// CHECK:STDOUT:   %LeftShiftWith.assoc_type.deb: type = assoc_entity_type @LeftShiftWith, @LeftShiftWith(%C) [concrete]
// CHECK:STDOUT:   %assoc1.4ce: %LeftShiftWith.assoc_type.deb = assoc_entity element1, imports.%Core.Op.8ec [concrete]
// CHECK:STDOUT:   %LeftShiftWith.impl_witness.fa3: <witness> = impl_witness @C.as.LeftShiftWith.impl.%LeftShiftWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.4a7: type = pattern_type %C [concrete]
// CHECK:STDOUT:   %.79c: Core.Form = init_form %C [concrete]
// CHECK:STDOUT:   %return.param_patt.415: %pattern_type.4a7 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.340: %pattern_type.4a7 = return_slot_pattern %return.param_patt.415, %C [concrete]
// CHECK:STDOUT:   %C.as.LeftShiftWith.impl.Op.type: type = fn_type @C.as.LeftShiftWith.impl.Op [concrete]
// CHECK:STDOUT:   %C.as.LeftShiftWith.impl.Op: %C.as.LeftShiftWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %LeftShiftWith.facet.267: %LeftShiftWith.type.1fd = facet_value %C, (%LeftShiftWith.impl_witness.fa3) [concrete]
// CHECK:STDOUT:   %LeftShiftWith.WithSelf.Op.type.aa6: type = fn_type @LeftShiftWith.WithSelf.Op, @LeftShiftWith.WithSelf(%C, %LeftShiftWith.facet.267) [concrete]
// CHECK:STDOUT:   %LeftShiftAssignWith.type.41e: type = facet_type <@LeftShiftAssignWith, @LeftShiftAssignWith(%Other)> [symbolic]
// CHECK:STDOUT:   %Self.022: %LeftShiftAssignWith.type.41e = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %LeftShiftAssignWith.assoc_type.1d7: type = assoc_entity_type @LeftShiftAssignWith, @LeftShiftAssignWith(%Other) [symbolic]
// CHECK:STDOUT:   %assoc0.8d3: %LeftShiftAssignWith.assoc_type.1d7 = assoc_entity element0, imports.%Core.Op.2ea [symbolic]
// CHECK:STDOUT:   %LeftShiftAssignWith.WithSelf.Op.type.9a5: type = fn_type @LeftShiftAssignWith.WithSelf.Op, @LeftShiftAssignWith.WithSelf(%Other, %Self.022) [symbolic]
// CHECK:STDOUT:   %LeftShiftAssignWith.WithSelf.Op.20a: %LeftShiftAssignWith.WithSelf.Op.type.9a5 = struct_value () [symbolic]
// CHECK:STDOUT:   %LeftShiftAssignWith.type.3ec: type = facet_type <@LeftShiftAssignWith, @LeftShiftAssignWith(%C)> [concrete]
// CHECK:STDOUT:   %LeftShiftAssignWith.impl_witness.85a: <witness> = impl_witness @C.as.LeftShiftAssignWith.impl.%LeftShiftAssignWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %LeftShiftAssignWith.assoc_type.5fb: type = assoc_entity_type @LeftShiftAssignWith, @LeftShiftAssignWith(%C) [concrete]
// CHECK:STDOUT:   %assoc0.c35: %LeftShiftAssignWith.assoc_type.5fb = assoc_entity element0, imports.%Core.Op.2ea [concrete]
// CHECK:STDOUT:   %C.as.LeftShiftAssignWith.impl.Op.type: type = fn_type @C.as.LeftShiftAssignWith.impl.Op [concrete]
// CHECK:STDOUT:   %C.as.LeftShiftAssignWith.impl.Op: %C.as.LeftShiftAssignWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %LeftShiftAssignWith.facet.452: %LeftShiftAssignWith.type.3ec = facet_value %C, (%LeftShiftAssignWith.impl_witness.85a) [concrete]
// CHECK:STDOUT:   %LeftShiftAssignWith.WithSelf.Op.type.641: type = fn_type @LeftShiftAssignWith.WithSelf.Op, @LeftShiftAssignWith.WithSelf(%C, %LeftShiftAssignWith.facet.452) [concrete]
// CHECK:STDOUT:   %a.param_patt.2a5: %pattern_type.4a7 = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.a30: %pattern_type.4a7 = wrapper_binding_pattern a, %a.param_patt.2a5 [concrete]
// CHECK:STDOUT:   %b.param_patt.45f: %pattern_type.4a7 = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.562: %pattern_type.4a7 = wrapper_binding_pattern b, %b.param_patt.45f [concrete]
// CHECK:STDOUT:   %.822: type = fn_type_with_self_type %LeftShiftWith.WithSelf.Op.type.aa6, %LeftShiftWith.facet.267 [concrete]
// CHECK:STDOUT:   %ptr.00e: type = ptr_type %C [concrete]
// CHECK:STDOUT:   %pattern_type.842: type = pattern_type %ptr.00e [concrete]
// CHECK:STDOUT:   %a.param_patt.4fa: %pattern_type.842 = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.eba: %pattern_type.842 = wrapper_binding_pattern a, %a.param_patt.4fa [concrete]
// CHECK:STDOUT:   %.dc8: type = fn_type_with_self_type %LeftShiftAssignWith.WithSelf.Op.type.641, %LeftShiftAssignWith.facet.452 [concrete]
// CHECK:STDOUT:   %D: type = class_type @D [concrete]
// CHECK:STDOUT:   %LeftShift.type: type = facet_type <@LeftShift> [concrete]
// CHECK:STDOUT:   %LeftShiftWith.impl_witness.1e5: <witness> = impl_witness @D.as.LeftShiftWith.impl.%LeftShiftWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.331: type = pattern_type %D [concrete]
// CHECK:STDOUT:   %.84d: Core.Form = init_form %D [concrete]
// CHECK:STDOUT:   %return.param_patt.835: %pattern_type.331 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.5ef: %pattern_type.331 = return_slot_pattern %return.param_patt.835, %D [concrete]
// CHECK:STDOUT:   %D.as.LeftShiftWith.impl.Op.type: type = fn_type @D.as.LeftShiftWith.impl.Op [concrete]
// CHECK:STDOUT:   %D.as.LeftShiftWith.impl.Op: %D.as.LeftShiftWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %LeftShiftWith.type.bbc: type = facet_type <@LeftShiftWith, @LeftShiftWith(%D)> [concrete]
// CHECK:STDOUT:   %LeftShiftWith.facet.c7c: %LeftShiftWith.type.bbc = facet_value %D, (%LeftShiftWith.impl_witness.1e5) [concrete]
// CHECK:STDOUT:   %LeftShiftWith.assoc_type.c17: type = assoc_entity_type @LeftShiftWith, @LeftShiftWith(%D) [concrete]
// CHECK:STDOUT:   %assoc1.5c9: %LeftShiftWith.assoc_type.c17 = assoc_entity element1, imports.%Core.Op.8ec [concrete]
// CHECK:STDOUT:   %LeftShiftWith.WithSelf.Op.type.4a6: type = fn_type @LeftShiftWith.WithSelf.Op, @LeftShiftWith.WithSelf(%D, %LeftShiftWith.facet.c7c) [concrete]
// CHECK:STDOUT:   %LeftShiftAssign.type: type = facet_type <@LeftShiftAssign> [concrete]
// CHECK:STDOUT:   %LeftShiftAssignWith.impl_witness.18f: <witness> = impl_witness @D.as.LeftShiftAssignWith.impl.%LeftShiftAssignWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %D.as.LeftShiftAssignWith.impl.Op.type: type = fn_type @D.as.LeftShiftAssignWith.impl.Op [concrete]
// CHECK:STDOUT:   %D.as.LeftShiftAssignWith.impl.Op: %D.as.LeftShiftAssignWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %LeftShiftAssignWith.type.b07: type = facet_type <@LeftShiftAssignWith, @LeftShiftAssignWith(%D)> [concrete]
// CHECK:STDOUT:   %LeftShiftAssignWith.facet.d76: %LeftShiftAssignWith.type.b07 = facet_value %D, (%LeftShiftAssignWith.impl_witness.18f) [concrete]
// CHECK:STDOUT:   %LeftShiftAssignWith.assoc_type.2fa: type = assoc_entity_type @LeftShiftAssignWith, @LeftShiftAssignWith(%D) [concrete]
// CHECK:STDOUT:   %assoc0.49e: %LeftShiftAssignWith.assoc_type.2fa = assoc_entity element0, imports.%Core.Op.2ea [concrete]
// CHECK:STDOUT:   %LeftShiftAssignWith.WithSelf.Op.type.bcd: type = fn_type @LeftShiftAssignWith.WithSelf.Op, @LeftShiftAssignWith.WithSelf(%D, %LeftShiftAssignWith.facet.d76) [concrete]
// CHECK:STDOUT:   %a.param_patt.d0e: %pattern_type.331 = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.ec5: %pattern_type.331 = wrapper_binding_pattern a, %a.param_patt.d0e [concrete]
// CHECK:STDOUT:   %b.param_patt.110: %pattern_type.331 = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.14c: %pattern_type.331 = wrapper_binding_pattern b, %b.param_patt.110 [concrete]
// CHECK:STDOUT:   %.edc: type = fn_type_with_self_type %LeftShiftWith.WithSelf.Op.type.4a6, %LeftShiftWith.facet.c7c [concrete]
// CHECK:STDOUT:   %ptr.4a5: type = ptr_type %D [concrete]
// CHECK:STDOUT:   %pattern_type.ceb: type = pattern_type %ptr.4a5 [concrete]
// CHECK:STDOUT:   %a.param_patt.609: %pattern_type.ceb = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.fac: %pattern_type.ceb = wrapper_binding_pattern a, %a.param_patt.609 [concrete]
// CHECK:STDOUT:   %.027: type = fn_type_with_self_type %LeftShiftAssignWith.WithSelf.Op.type.bcd, %LeftShiftAssignWith.facet.d76 [concrete]
// CHECK:STDOUT:   %pattern_type.9cc: type = pattern_type %LeftShift.type [concrete]
// CHECK:STDOUT:   %T.patt.a0d: %pattern_type.9cc = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.379: %LeftShift.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.18e: type = facet_access_type %T.379 [symbolic]
// CHECK:STDOUT:   %pattern_type.f6b: type = pattern_type %T.as_type.18e [symbolic]
// CHECK:STDOUT:   %a.param_patt.30b: %pattern_type.f6b = value_param_pattern [symbolic]
// CHECK:STDOUT:   %a.patt.785: %pattern_type.f6b = wrapper_binding_pattern a, %a.param_patt.30b [symbolic]
// CHECK:STDOUT:   %b.param_patt.857: %pattern_type.f6b = value_param_pattern [symbolic]
// CHECK:STDOUT:   %b.patt.8a5: %pattern_type.f6b = wrapper_binding_pattern b, %b.param_patt.857 [symbolic]
// CHECK:STDOUT:   %.615: Core.Form = init_form %T.as_type.18e [symbolic]
// CHECK:STDOUT:   %return.param_patt.337: %pattern_type.f6b = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.422: %pattern_type.f6b = return_slot_pattern %return.param_patt.337, %T.as_type.18e [symbolic]
// CHECK:STDOUT:   %LeftShiftWith.type.9fe33f.2: type = facet_type <@LeftShiftWith, @LeftShiftWith(%T.as_type.18e)> [symbolic]
// CHECK:STDOUT:   %LeftShiftWith.assoc_type.51b60d.2: type = assoc_entity_type @LeftShiftWith, @LeftShiftWith(%T.as_type.18e) [symbolic]
// CHECK:STDOUT:   %assoc1.81f9f7.2: %LeftShiftWith.assoc_type.51b60d.2 = assoc_entity element1, imports.%Core.Op.8ec [symbolic]
// CHECK:STDOUT:   %require_complete.6ba9c7.2: <witness> = require_complete_type %LeftShiftWith.type.9fe33f.2 [symbolic]
// CHECK:STDOUT:   %LeftShiftWith.lookup_impl_witness.72c: <witness> = lookup_impl_witness %T.379, @LeftShiftWith, @LeftShiftWith(%T.as_type.18e) [symbolic]
// CHECK:STDOUT:   %LeftShiftWith.facet.f8b: %LeftShiftWith.type.9fe33f.2 = facet_value %T.as_type.18e, (%LeftShiftWith.lookup_impl_witness.72c) [symbolic]
// CHECK:STDOUT:   %LeftShiftWith.WithSelf.Op.type.577: type = fn_type @LeftShiftWith.WithSelf.Op, @LeftShiftWith.WithSelf(%T.as_type.18e, %LeftShiftWith.facet.f8b) [symbolic]
// CHECK:STDOUT:   %.dbc: type = fn_type_with_self_type %LeftShiftWith.WithSelf.Op.type.577, %LeftShiftWith.facet.f8b [symbolic]
// CHECK:STDOUT:   %impl.elem1.b25: %.dbc = impl_witness_access %LeftShiftWith.lookup_impl_witness.72c, element1 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.549: <specific function> = specific_impl_function %impl.elem1.b25, @LeftShiftWith.WithSelf.Op(%T.as_type.18e, %LeftShiftWith.facet.f8b) [symbolic]
// CHECK:STDOUT:   %pattern_type.24e: type = pattern_type %LeftShiftAssign.type [concrete]
// CHECK:STDOUT:   %T.patt.ed5: %pattern_type.24e = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.c0d: %LeftShiftAssign.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.10f: type = facet_access_type %T.c0d [symbolic]
// CHECK:STDOUT:   %ptr.332: type = ptr_type %T.as_type.10f [symbolic]
// CHECK:STDOUT:   %pattern_type.286: type = pattern_type %ptr.332 [symbolic]
// CHECK:STDOUT:   %a.param_patt.978: %pattern_type.286 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %a.patt.794: %pattern_type.286 = wrapper_binding_pattern a, %a.param_patt.978 [symbolic]
// CHECK:STDOUT:   %pattern_type.792: type = pattern_type %T.as_type.10f [symbolic]
// CHECK:STDOUT:   %b.param_patt.3ad: %pattern_type.792 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %b.patt.51a: %pattern_type.792 = wrapper_binding_pattern b, %b.param_patt.3ad [symbolic]
// CHECK:STDOUT:   %LeftShiftAssignWith.type.7f153a.2: type = facet_type <@LeftShiftAssignWith, @LeftShiftAssignWith(%T.as_type.10f)> [symbolic]
// CHECK:STDOUT:   %LeftShiftAssignWith.assoc_type.0bee88.2: type = assoc_entity_type @LeftShiftAssignWith, @LeftShiftAssignWith(%T.as_type.10f) [symbolic]
// CHECK:STDOUT:   %assoc0.d1a7f9.2: %LeftShiftAssignWith.assoc_type.0bee88.2 = assoc_entity element0, imports.%Core.Op.2ea [symbolic]
// CHECK:STDOUT:   %require_complete.56619e.2: <witness> = require_complete_type %LeftShiftAssignWith.type.7f153a.2 [symbolic]
// CHECK:STDOUT:   %LeftShiftAssignWith.lookup_impl_witness: <witness> = lookup_impl_witness %T.c0d, @LeftShiftAssignWith, @LeftShiftAssignWith(%T.as_type.10f) [symbolic]
// CHECK:STDOUT:   %LeftShiftAssignWith.facet.366: %LeftShiftAssignWith.type.7f153a.2 = facet_value %T.as_type.10f, (%LeftShiftAssignWith.lookup_impl_witness) [symbolic]
// CHECK:STDOUT:   %LeftShiftAssignWith.WithSelf.Op.type.570: type = fn_type @LeftShiftAssignWith.WithSelf.Op, @LeftShiftAssignWith.WithSelf(%T.as_type.10f, %LeftShiftAssignWith.facet.366) [symbolic]
// CHECK:STDOUT:   %.972: type = fn_type_with_self_type %LeftShiftAssignWith.WithSelf.Op.type.570, %LeftShiftAssignWith.facet.366 [symbolic]
// CHECK:STDOUT:   %impl.elem0.9db: %.972 = impl_witness_access %LeftShiftAssignWith.lookup_impl_witness, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.cb8: <specific function> = specific_impl_function %impl.elem0.9db, @LeftShiftAssignWith.WithSelf.Op(%T.as_type.10f, %LeftShiftAssignWith.facet.366) [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Int.f670f2.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.7dc: type = pattern_type %ptr.a17 [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %LeftShift.facet.1d4: %LeftShift.type = facet_value %C, (%LeftShiftWith.impl_witness.fa3) [concrete]
// CHECK:STDOUT:   %LeftShiftAssign.facet.29f: %LeftShiftAssign.type = facet_value %C, (%LeftShiftAssignWith.impl_witness.85a) [concrete]
// CHECK:STDOUT:   %LeftShift.facet.c80: %LeftShift.type = facet_value %D, (%LeftShiftWith.impl_witness.1e5) [concrete]
// CHECK:STDOUT:   %LeftShiftAssign.facet.5ff: %LeftShiftAssign.type = facet_value %D, (%LeftShiftAssignWith.impl_witness.18f) [concrete]
// CHECK:STDOUT:   %Int.as.LeftShiftWith.impl.Op.type.8f1: type = fn_type @Int.as.LeftShiftWith.impl.Op.1, @Int.as.LeftShiftWith.impl.bee(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.LeftShiftWith.impl.Op.ea7: %Int.as.LeftShiftWith.impl.Op.type.8f1 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.7163d0.1: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.f670f2.1)> [symbolic]
// CHECK:STDOUT:   %U.51d: %ImplicitAs.type.7163d0.1 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %LeftShiftWith.type.8ae: type = facet_type <@LeftShiftWith, @LeftShiftWith(%i32)> [concrete]
// CHECK:STDOUT:   %LeftShiftWith.assoc_type.3a2: type = assoc_entity_type @LeftShiftWith, @LeftShiftWith(%i32) [concrete]
// CHECK:STDOUT:   %assoc1.786: %LeftShiftWith.assoc_type.3a2 = assoc_entity element1, imports.%Core.Op.8ec [concrete]
// CHECK:STDOUT:   %complete_type.8eb: <witness> = complete_type_witness %LeftShiftWith.type.8ae [concrete]
// CHECK:STDOUT:   %LeftShiftWith.impl_witness.71e: <witness> = impl_witness imports.%LeftShiftWith.impl_witness_table.9c8, @Int.as.LeftShiftWith.impl.bee(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.LeftShiftWith.impl.Op.type.e8d: type = fn_type @Int.as.LeftShiftWith.impl.Op.1, @Int.as.LeftShiftWith.impl.bee(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.LeftShiftWith.impl.Op.652: %Int.as.LeftShiftWith.impl.Op.type.e8d = struct_value () [concrete]
// CHECK:STDOUT:   %LeftShift.facet.4e1: %LeftShift.type = facet_value %i32, (%LeftShiftWith.impl_witness.71e) [concrete]
// CHECK:STDOUT:   %a.param_patt.076: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.96f: %pattern_type.d94 = wrapper_binding_pattern a, %a.param_patt.076 [concrete]
// CHECK:STDOUT:   %b.param_patt.1a2: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.3ca: %pattern_type.d94 = wrapper_binding_pattern b, %b.param_patt.1a2 [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %Int.as.LeftShiftAssignWith.impl.Op.type.164958.1: type = fn_type @Int.as.LeftShiftAssignWith.impl.Op.1, @Int.as.LeftShiftAssignWith.impl(%N, %U.51d) [symbolic]
// CHECK:STDOUT:   %Int.as.LeftShiftAssignWith.impl.Op.59a29f.1: %Int.as.LeftShiftAssignWith.impl.Op.type.164958.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Int.f670f2.2: type = class_type @Int, @Int(%To) [symbolic]
// CHECK:STDOUT:   %facet_type.e61: type = facet_type <@IntFitsIn, @IntFitsIn(%Int.f670f2.2) & @AnyInt> [symbolic]
// CHECK:STDOUT:   %From.776: %facet_type.e61 = symbolic_binding From, 1 [symbolic]
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.type.021: type = fn_type @From.as_type.as.ImplicitAs.impl.Convert, @From.as_type.as.ImplicitAs.impl(%To, %From.776) [symbolic]
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.c43: %From.as_type.as.ImplicitAs.impl.Convert.type.021 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.AnyInt.impl.AsInt.type.9fe: type = fn_type @Int.as.AnyInt.impl.AsInt, @Int.as.AnyInt.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AnyInt.impl.AsInt.c51: %Int.as.AnyInt.impl.AsInt.type.9fe = struct_value () [symbolic]
// CHECK:STDOUT:   %facet_type.53e: type = facet_type <@IntFitsIn, @IntFitsIn(%i32) & @AnyInt> [concrete]
// CHECK:STDOUT:   %custom_witness.633: <witness> = custom_witness (), @IntFitsIn, @IntFitsIn(%i32) [concrete]
// CHECK:STDOUT:   %AnyInt.impl_witness.5e0: <witness> = impl_witness imports.%AnyInt.impl_witness_table, @Int.as.AnyInt.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value: %facet_type.53e = facet_value %i32, (%custom_witness.633, %AnyInt.impl_witness.5e0) [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.54a: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.883, @From.as_type.as.ImplicitAs.impl(%int_32, %facet_value) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.c90 = facet_value %i32, (%ImplicitAs.impl_witness.54a) [concrete]
// CHECK:STDOUT:   %LeftShiftAssignWith.type.c41: type = facet_type <@LeftShiftAssignWith, @LeftShiftAssignWith(%i32)> [concrete]
// CHECK:STDOUT:   %LeftShiftAssignWith.impl_witness.98d: <witness> = impl_witness imports.%LeftShiftAssignWith.impl_witness_table, @Int.as.LeftShiftAssignWith.impl(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %LeftShiftAssign.facet.bf9: %LeftShiftAssign.type = facet_value %i32, (%LeftShiftAssignWith.impl_witness.98d) [concrete]
// CHECK:STDOUT:   %a.param_patt.977: %pattern_type.7dc = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.b70: %pattern_type.7dc = wrapper_binding_pattern a, %a.param_patt.977 [concrete]
// CHECK:STDOUT:   %complete_type.f9e: <witness> = complete_type_witness %LeftShiftWith.type.1fd [concrete]
// CHECK:STDOUT:   %complete_type.a56: <witness> = complete_type_witness %ptr.00e [concrete]
// CHECK:STDOUT:   %complete_type.ee7: <witness> = complete_type_witness %LeftShiftAssignWith.type.3ec [concrete]
// CHECK:STDOUT:   %complete_type.3f0: <witness> = complete_type_witness %LeftShiftWith.type.bbc [concrete]
// CHECK:STDOUT:   %complete_type.320: <witness> = complete_type_witness %ptr.4a5 [concrete]
// CHECK:STDOUT:   %complete_type.26f: <witness> = complete_type_witness %LeftShiftAssignWith.type.b07 [concrete]
// CHECK:STDOUT:   %LeftShiftWith.facet.0ea: %LeftShiftWith.type.8ae = facet_value %i32, (%LeftShiftWith.impl_witness.71e) [concrete]
// CHECK:STDOUT:   %LeftShiftWith.WithSelf.Op.type.93f: type = fn_type @LeftShiftWith.WithSelf.Op, @LeftShiftWith.WithSelf(%i32, %LeftShiftWith.facet.0ea) [concrete]
// CHECK:STDOUT:   %.e67: type = fn_type_with_self_type %LeftShiftWith.WithSelf.Op.type.93f, %LeftShiftWith.facet.0ea [concrete]
// CHECK:STDOUT:   %Int.as.LeftShiftWith.impl.Op.specific_fn.d97: <specific function> = specific_function %Int.as.LeftShiftWith.impl.Op.652, @Int.as.LeftShiftWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT:   %complete_type.1b1: <witness> = complete_type_witness %ptr.a17 [concrete]
// CHECK:STDOUT:   %LeftShiftAssignWith.assoc_type.7f9: type = assoc_entity_type @LeftShiftAssignWith, @LeftShiftAssignWith(%i32) [concrete]
// CHECK:STDOUT:   %assoc0.ab7: %LeftShiftAssignWith.assoc_type.7f9 = assoc_entity element0, imports.%Core.Op.2ea [concrete]
// CHECK:STDOUT:   %complete_type.bbc: <witness> = complete_type_witness %LeftShiftAssignWith.type.c41 [concrete]
// CHECK:STDOUT:   %LeftShiftAssignWith.facet.c92: %LeftShiftAssignWith.type.c41 = facet_value %i32, (%LeftShiftAssignWith.impl_witness.98d) [concrete]
// CHECK:STDOUT:   %LeftShiftAssignWith.WithSelf.Op.type.6e1: type = fn_type @LeftShiftAssignWith.WithSelf.Op, @LeftShiftAssignWith.WithSelf(%i32, %LeftShiftAssignWith.facet.c92) [concrete]
// CHECK:STDOUT:   %.159: type = fn_type_with_self_type %LeftShiftAssignWith.WithSelf.Op.type.6e1, %LeftShiftAssignWith.facet.c92 [concrete]
// CHECK:STDOUT:   %Int.as.LeftShiftAssignWith.impl.Op.type.09952a.2: type = fn_type @Int.as.LeftShiftAssignWith.impl.Op.1, @Int.as.LeftShiftAssignWith.impl(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %Int.as.LeftShiftAssignWith.impl.Op.ba4a35.2: %Int.as.LeftShiftAssignWith.impl.Op.type.09952a.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.LeftShiftAssignWith.impl.Op.specific_fn.2c77b6.1: <specific function> = specific_function %Int.as.LeftShiftAssignWith.impl.Op.ba4a35.2, @Int.as.LeftShiftAssignWith.impl.Op.1(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.e2b: @LeftShiftWith.WithSelf.%LeftShiftWith.assoc_type (%LeftShiftWith.assoc_type.fae) = import_ref Core//prelude/operators/bitwise, loc{{\d+_\d+}}, loaded [symbolic = @LeftShiftWith.WithSelf.%assoc1 (constants.%assoc1.0ab)]
// CHECK:STDOUT:   %Core.Op.8ec: @LeftShiftWith.WithSelf.%LeftShiftWith.WithSelf.Op.type (%LeftShiftWith.WithSelf.Op.type.299) = import_ref Core//prelude/operators/bitwise, Op, loaded [symbolic = @LeftShiftWith.WithSelf.%LeftShiftWith.WithSelf.Op (constants.%LeftShiftWith.WithSelf.Op.249)]
// CHECK:STDOUT:   %Core.import_ref.865: @LeftShiftAssignWith.WithSelf.%LeftShiftAssignWith.assoc_type (%LeftShiftAssignWith.assoc_type.1d7) = import_ref Core//prelude/operators/bitwise, loc{{\d+_\d+}}, loaded [symbolic = @LeftShiftAssignWith.WithSelf.%assoc0 (constants.%assoc0.8d3)]
// CHECK:STDOUT:   %Core.Op.2ea: @LeftShiftAssignWith.WithSelf.%LeftShiftAssignWith.WithSelf.Op.type (%LeftShiftAssignWith.WithSelf.Op.type.9a5) = import_ref Core//prelude/operators/bitwise, Op, loaded [symbolic = @LeftShiftAssignWith.WithSelf.%LeftShiftAssignWith.WithSelf.Op (constants.%LeftShiftAssignWith.WithSelf.Op.20a)]
// CHECK:STDOUT:   %Core.import_ref.3f9: type = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.LeftShiftWith.impl.bee.%Int (constants.%Int.f670f2.1)]
// CHECK:STDOUT:   %Core.import_ref.ba8: @Int.as.LeftShiftWith.impl.bee.%Int.as.LeftShiftWith.impl.Op.type (%Int.as.LeftShiftWith.impl.Op.type.8f1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.LeftShiftWith.impl.bee.%Int.as.LeftShiftWith.impl.Op (constants.%Int.as.LeftShiftWith.impl.Op.ea7)]
// CHECK:STDOUT:   %LeftShiftWith.impl_witness_table.9c8 = impl_witness_table (%Core.import_ref.3f9, %Core.import_ref.ba8), @Int.as.LeftShiftWith.impl.bee [concrete]
// CHECK:STDOUT:   %Core.import_ref.e4da: @Int.as.LeftShiftAssignWith.impl.%Int.as.LeftShiftAssignWith.impl.Op.type.2 (%Int.as.LeftShiftAssignWith.impl.Op.type.164958.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.LeftShiftAssignWith.impl.%Int.as.LeftShiftAssignWith.impl.Op.2 (constants.%Int.as.LeftShiftAssignWith.impl.Op.59a29f.1)]
// CHECK:STDOUT:   %LeftShiftAssignWith.impl_witness_table = impl_witness_table (%Core.import_ref.e4da), @Int.as.LeftShiftAssignWith.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.043a: @From.as_type.as.ImplicitAs.impl.%From.as_type.as.ImplicitAs.impl.Convert.type (%From.as_type.as.ImplicitAs.impl.Convert.type.021) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @From.as_type.as.ImplicitAs.impl.%From.as_type.as.ImplicitAs.impl.Convert (constants.%From.as_type.as.ImplicitAs.impl.Convert.c43)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.883 = impl_witness_table (%Core.import_ref.043a), @From.as_type.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.f5f: Core.IntLiteral = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AnyInt.impl.%N (constants.%N)]
// CHECK:STDOUT:   %Core.import_ref.e37: @Int.as.AnyInt.impl.%Int.as.AnyInt.impl.AsInt.type (%Int.as.AnyInt.impl.AsInt.type.9fe) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AnyInt.impl.%Int.as.AnyInt.impl.AsInt (constants.%Int.as.AnyInt.impl.AsInt.c51)]
// CHECK:STDOUT:   %AnyInt.impl_witness_table = impl_witness_table (%Core.import_ref.f5f, %Core.import_ref.e37), @Int.as.AnyInt.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @TestOp(%a.param: %C, %b.param: %C) -> out %return.param: %C {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %C = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %C = name_ref b, %b
// CHECK:STDOUT:   %impl.elem1: %.822 = impl_witness_access constants.%LeftShiftWith.impl_witness.fa3, element1 [concrete = constants.%C.as.LeftShiftWith.impl.Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %a.ref, %impl.elem1
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %C.as.LeftShiftWith.impl.Op.call: init %C to %.loc28_26.1 = call %bound_method(%a.ref, %b.ref)
// CHECK:STDOUT:   return %C.as.LeftShiftWith.impl.Op.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @TestAssign(%a.param: %ptr.00e, %b.param: %C) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %ptr.00e = name_ref a, %a
// CHECK:STDOUT:   %.loc36: ref %C = deref %a.ref
// CHECK:STDOUT:   %b.ref: %C = name_ref b, %b
// CHECK:STDOUT:   %impl.elem0: %.dc8 = impl_witness_access constants.%LeftShiftAssignWith.impl_witness.85a, element0 [concrete = constants.%C.as.LeftShiftAssignWith.impl.Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %.loc36, %impl.elem0
// CHECK:STDOUT:   %C.as.LeftShiftAssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method(%.loc36, %b.ref)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc36(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @TestNamedConstraintOp(%a.param: %D, %b.param: %D) -> out %return.param: %D {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %D = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %D = name_ref b, %b
// CHECK:STDOUT:   %impl.elem1: %.edc = impl_witness_access constants.%LeftShiftWith.impl_witness.1e5, element1 [concrete = constants.%D.as.LeftShiftWith.impl.Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %a.ref, %impl.elem1
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %D.as.LeftShiftWith.impl.Op.call: init %D to %.loc51_41.1 = call %bound_method(%a.ref, %b.ref)
// CHECK:STDOUT:   return %D.as.LeftShiftWith.impl.Op.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @TestNamedConstraintAssign(%a.param: %ptr.4a5, %b.param: %D) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %ptr.4a5 = name_ref a, %a
// CHECK:STDOUT:   %.loc59: ref %D = deref %a.ref
// CHECK:STDOUT:   %b.ref: %D = name_ref b, %b
// CHECK:STDOUT:   %impl.elem0: %.027 = impl_witness_access constants.%LeftShiftAssignWith.impl_witness.18f, element0 [concrete = constants.%D.as.LeftShiftAssignWith.impl.Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %.loc59, %impl.elem0
// CHECK:STDOUT:   %D.as.LeftShiftAssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method(%.loc59, %b.ref)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @TestGenericOp(%T.loc63_19.2: %LeftShift.type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %LeftShiftWith.type.loc65_12.2: type = facet_type <@LeftShiftWith, @LeftShiftWith(%T.as_type.loc63_40.1)> [symbolic = %LeftShiftWith.type.loc65_12.2 (constants.%LeftShiftWith.type.9fe33f.2)]
// CHECK:STDOUT:   %require_complete.loc65: <witness> = require_complete_type %LeftShiftWith.type.loc65_12.2 [symbolic = %require_complete.loc65 (constants.%require_complete.6ba9c7.2)]
// CHECK:STDOUT:   %LeftShiftWith.assoc_type: type = assoc_entity_type @LeftShiftWith, @LeftShiftWith(%T.as_type.loc63_40.1) [symbolic = %LeftShiftWith.assoc_type (constants.%LeftShiftWith.assoc_type.51b60d.2)]
// CHECK:STDOUT:   %assoc1: @TestGenericOp.%LeftShiftWith.assoc_type (%LeftShiftWith.assoc_type.51b60d.2) = assoc_entity element1, imports.%Core.Op.8ec [symbolic = %assoc1 (constants.%assoc1.81f9f7.2)]
// CHECK:STDOUT:   %LeftShiftWith.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc63_19.1, @LeftShiftWith, @LeftShiftWith(%T.as_type.loc63_40.1) [symbolic = %LeftShiftWith.lookup_impl_witness (constants.%LeftShiftWith.lookup_impl_witness.72c)]
// CHECK:STDOUT:   %LeftShiftWith.facet: @TestGenericOp.%LeftShiftWith.type.loc65_12.2 (%LeftShiftWith.type.9fe33f.2) = facet_value %T.as_type.loc63_40.1, (%LeftShiftWith.lookup_impl_witness) [symbolic = %LeftShiftWith.facet (constants.%LeftShiftWith.facet.f8b)]
// CHECK:STDOUT:   %LeftShiftWith.WithSelf.Op.type: type = fn_type @LeftShiftWith.WithSelf.Op, @LeftShiftWith.WithSelf(%T.as_type.loc63_40.1, %LeftShiftWith.facet) [symbolic = %LeftShiftWith.WithSelf.Op.type (constants.%LeftShiftWith.WithSelf.Op.type.577)]
// CHECK:STDOUT:   %.loc65_12.2: type = fn_type_with_self_type %LeftShiftWith.WithSelf.Op.type, %LeftShiftWith.facet [symbolic = %.loc65_12.2 (constants.%.dbc)]
// CHECK:STDOUT:   %impl.elem1.loc65_12.2: @TestGenericOp.%.loc65_12.2 (%.dbc) = impl_witness_access %LeftShiftWith.lookup_impl_witness, element1 [symbolic = %impl.elem1.loc65_12.2 (constants.%impl.elem1.b25)]
// CHECK:STDOUT:   %specific_impl_fn.loc65_12.2: <specific function> = specific_impl_function %impl.elem1.loc65_12.2, @LeftShiftWith.WithSelf.Op(%T.as_type.loc63_40.1, %LeftShiftWith.facet) [symbolic = %specific_impl_fn.loc65_12.2 (constants.%specific_impl_fn.549)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: @TestGenericOp.%T.as_type.loc63_40.1 (%T.as_type.18e), %b.param: @TestGenericOp.%T.as_type.loc63_40.1 (%T.as_type.18e)) -> out %return.param: @TestGenericOp.%T.as_type.loc63_40.1 (%T.as_type.18e) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %a.ref: @TestGenericOp.%T.as_type.loc63_40.1 (%T.as_type.18e) = name_ref a, %a
// CHECK:STDOUT:     %b.ref: @TestGenericOp.%T.as_type.loc63_40.1 (%T.as_type.18e) = name_ref b, %b
// CHECK:STDOUT:     %LeftShiftWith.type.loc65_12.1: type = facet_type <@LeftShiftWith, @LeftShiftWith(constants.%T.as_type.18e)> [symbolic = %LeftShiftWith.type.loc65_12.2 (constants.%LeftShiftWith.type.9fe33f.2)]
// CHECK:STDOUT:     %.loc65_12.1: @TestGenericOp.%LeftShiftWith.assoc_type (%LeftShiftWith.assoc_type.51b60d.2) = specific_constant imports.%Core.import_ref.e2b, @LeftShiftWith.WithSelf(constants.%T.as_type.18e, constants.%Self.14f) [symbolic = %assoc1 (constants.%assoc1.81f9f7.2)]
// CHECK:STDOUT:     %Op.ref: @TestGenericOp.%LeftShiftWith.assoc_type (%LeftShiftWith.assoc_type.51b60d.2) = name_ref Op, %.loc65_12.1 [symbolic = %assoc1 (constants.%assoc1.81f9f7.2)]
// CHECK:STDOUT:     %impl.elem1.loc65_12.1: @TestGenericOp.%.loc65_12.2 (%.dbc) = impl_witness_access constants.%LeftShiftWith.lookup_impl_witness.72c, element1 [symbolic = %impl.elem1.loc65_12.2 (constants.%impl.elem1.b25)]
// CHECK:STDOUT:     %bound_method.loc65_12.1: <bound method> = bound_method %a.ref, %impl.elem1.loc65_12.1
// CHECK:STDOUT:     %specific_impl_fn.loc65_12.1: <specific function> = specific_impl_function %impl.elem1.loc65_12.1, @LeftShiftWith.WithSelf.Op(constants.%T.as_type.18e, constants.%LeftShiftWith.facet.f8b) [symbolic = %specific_impl_fn.loc65_12.2 (constants.%specific_impl_fn.549)]
// CHECK:STDOUT:     %bound_method.loc65_12.2: <bound method> = bound_method %a.ref, %specific_impl_fn.loc65_12.1
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %LeftShiftWith.WithSelf.Op.call: init @TestGenericOp.%T.as_type.loc63_40.1 (%T.as_type.18e) to %.loc63_52.1 = call %bound_method.loc65_12.2(%a.ref, %b.ref)
// CHECK:STDOUT:     return %LeftShiftWith.WithSelf.Op.call to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @TestGenericAssign(%T.loc69_23.2: %LeftShiftAssign.type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %LeftShiftAssignWith.type.loc71_6.2: type = facet_type <@LeftShiftAssignWith, @LeftShiftAssignWith(%T.as_type.loc69_51.1)> [symbolic = %LeftShiftAssignWith.type.loc71_6.2 (constants.%LeftShiftAssignWith.type.7f153a.2)]
// CHECK:STDOUT:   %require_complete.loc71: <witness> = require_complete_type %LeftShiftAssignWith.type.loc71_6.2 [symbolic = %require_complete.loc71 (constants.%require_complete.56619e.2)]
// CHECK:STDOUT:   %LeftShiftAssignWith.assoc_type: type = assoc_entity_type @LeftShiftAssignWith, @LeftShiftAssignWith(%T.as_type.loc69_51.1) [symbolic = %LeftShiftAssignWith.assoc_type (constants.%LeftShiftAssignWith.assoc_type.0bee88.2)]
// CHECK:STDOUT:   %assoc0: @TestGenericAssign.%LeftShiftAssignWith.assoc_type (%LeftShiftAssignWith.assoc_type.0bee88.2) = assoc_entity element0, imports.%Core.Op.2ea [symbolic = %assoc0 (constants.%assoc0.d1a7f9.2)]
// CHECK:STDOUT:   %LeftShiftAssignWith.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc69_23.1, @LeftShiftAssignWith, @LeftShiftAssignWith(%T.as_type.loc69_51.1) [symbolic = %LeftShiftAssignWith.lookup_impl_witness (constants.%LeftShiftAssignWith.lookup_impl_witness)]
// CHECK:STDOUT:   %LeftShiftAssignWith.facet: @TestGenericAssign.%LeftShiftAssignWith.type.loc71_6.2 (%LeftShiftAssignWith.type.7f153a.2) = facet_value %T.as_type.loc69_51.1, (%LeftShiftAssignWith.lookup_impl_witness) [symbolic = %LeftShiftAssignWith.facet (constants.%LeftShiftAssignWith.facet.366)]
// CHECK:STDOUT:   %LeftShiftAssignWith.WithSelf.Op.type: type = fn_type @LeftShiftAssignWith.WithSelf.Op, @LeftShiftAssignWith.WithSelf(%T.as_type.loc69_51.1, %LeftShiftAssignWith.facet) [symbolic = %LeftShiftAssignWith.WithSelf.Op.type (constants.%LeftShiftAssignWith.WithSelf.Op.type.570)]
// CHECK:STDOUT:   %.loc71_6.2: type = fn_type_with_self_type %LeftShiftAssignWith.WithSelf.Op.type, %LeftShiftAssignWith.facet [symbolic = %.loc71_6.2 (constants.%.972)]
// CHECK:STDOUT:   %impl.elem0.loc71_6.2: @TestGenericAssign.%.loc71_6.2 (%.972) = impl_witness_access %LeftShiftAssignWith.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc71_6.2 (constants.%impl.elem0.9db)]
// CHECK:STDOUT:   %specific_impl_fn.loc71_6.2: <specific function> = specific_impl_function %impl.elem0.loc71_6.2, @LeftShiftAssignWith.WithSelf.Op(%T.as_type.loc69_51.1, %LeftShiftAssignWith.facet) [symbolic = %specific_impl_fn.loc71_6.2 (constants.%specific_impl_fn.cb8)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: @TestGenericAssign.%ptr.loc69_51.1 (%ptr.332), %b.param: @TestGenericAssign.%T.as_type.loc69_51.1 (%T.as_type.10f)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %a.ref: @TestGenericAssign.%ptr.loc69_51.1 (%ptr.332) = name_ref a, %a
// CHECK:STDOUT:     %.loc71_3: ref @TestGenericAssign.%T.as_type.loc69_51.1 (%T.as_type.10f) = deref %a.ref
// CHECK:STDOUT:     %b.ref: @TestGenericAssign.%T.as_type.loc69_51.1 (%T.as_type.10f) = name_ref b, %b
// CHECK:STDOUT:     %LeftShiftAssignWith.type.loc71_6.1: type = facet_type <@LeftShiftAssignWith, @LeftShiftAssignWith(constants.%T.as_type.10f)> [symbolic = %LeftShiftAssignWith.type.loc71_6.2 (constants.%LeftShiftAssignWith.type.7f153a.2)]
// CHECK:STDOUT:     %.loc71_6.1: @TestGenericAssign.%LeftShiftAssignWith.assoc_type (%LeftShiftAssignWith.assoc_type.0bee88.2) = specific_constant imports.%Core.import_ref.865, @LeftShiftAssignWith.WithSelf(constants.%T.as_type.10f, constants.%Self.022) [symbolic = %assoc0 (constants.%assoc0.d1a7f9.2)]
// CHECK:STDOUT:     %Op.ref: @TestGenericAssign.%LeftShiftAssignWith.assoc_type (%LeftShiftAssignWith.assoc_type.0bee88.2) = name_ref Op, %.loc71_6.1 [symbolic = %assoc0 (constants.%assoc0.d1a7f9.2)]
// CHECK:STDOUT:     %impl.elem0.loc71_6.1: @TestGenericAssign.%.loc71_6.2 (%.972) = impl_witness_access constants.%LeftShiftAssignWith.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc71_6.2 (constants.%impl.elem0.9db)]
// CHECK:STDOUT:     %bound_method.loc71_6.1: <bound method> = bound_method %.loc71_3, %impl.elem0.loc71_6.1
// CHECK:STDOUT:     %specific_impl_fn.loc71_6.1: <specific function> = specific_impl_function %impl.elem0.loc71_6.1, @LeftShiftAssignWith.WithSelf.Op(constants.%T.as_type.10f, constants.%LeftShiftAssignWith.facet.366) [symbolic = %specific_impl_fn.loc71_6.2 (constants.%specific_impl_fn.cb8)]
// CHECK:STDOUT:     %bound_method.loc71_6.2: <bound method> = bound_method %.loc71_3, %specific_impl_fn.loc71_6.1
// CHECK:STDOUT:     %LeftShiftAssignWith.WithSelf.Op.call: init %empty_tuple.type = call %bound_method.loc71_6.2(%.loc71_3, %b.ref)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericOp(constants.%T.379) {
// CHECK:STDOUT:   %T.patt.loc63_19.2 => constants.%T.patt.a0d
// CHECK:STDOUT:   %T.loc63_19.1 => constants.%T.379
// CHECK:STDOUT:   %T.as_type.loc63_40.1 => constants.%T.as_type.18e
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.f6b
// CHECK:STDOUT:   %a.param_patt.loc63_38.2 => constants.%a.param_patt.30b
// CHECK:STDOUT:   %a.patt.loc63_38.2 => constants.%a.patt.785
// CHECK:STDOUT:   %b.param_patt.loc63_44.2 => constants.%b.param_patt.857
// CHECK:STDOUT:   %b.patt.loc63_44.2 => constants.%b.patt.8a5
// CHECK:STDOUT:   %.loc63_52.2 => constants.%.615
// CHECK:STDOUT:   %return.param_patt.loc63_52.2 => constants.%return.param_patt.337
// CHECK:STDOUT:   %return.patt.loc63_49.2 => constants.%return.patt.422
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericAssign(constants.%T.c0d) {
// CHECK:STDOUT:   %T.patt.loc69_23.2 => constants.%T.patt.ed5
// CHECK:STDOUT:   %T.loc69_23.1 => constants.%T.c0d
// CHECK:STDOUT:   %T.as_type.loc69_51.1 => constants.%T.as_type.10f
// CHECK:STDOUT:   %ptr.loc69_51.1 => constants.%ptr.332
// CHECK:STDOUT:   %pattern_type.loc69_48 => constants.%pattern_type.286
// CHECK:STDOUT:   %a.param_patt.loc69_48.2 => constants.%a.param_patt.978
// CHECK:STDOUT:   %a.patt.loc69_48.2 => constants.%a.patt.794
// CHECK:STDOUT:   %pattern_type.loc69_55 => constants.%pattern_type.792
// CHECK:STDOUT:   %b.param_patt.loc69_55.2 => constants.%b.param_patt.3ad
// CHECK:STDOUT:   %b.patt.loc69_55.2 => constants.%b.patt.51a
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericOp(constants.%LeftShift.facet.1d4) {
// CHECK:STDOUT:   %T.patt.loc63_19.2 => constants.%T.patt.a0d
// CHECK:STDOUT:   %T.loc63_19.1 => constants.%LeftShift.facet.1d4
// CHECK:STDOUT:   %T.as_type.loc63_40.1 => constants.%C
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.4a7
// CHECK:STDOUT:   %a.param_patt.loc63_38.2 => constants.%a.param_patt.2a5
// CHECK:STDOUT:   %a.patt.loc63_38.2 => constants.%a.patt.a30
// CHECK:STDOUT:   %b.param_patt.loc63_44.2 => constants.%b.param_patt.45f
// CHECK:STDOUT:   %b.patt.loc63_44.2 => constants.%b.patt.562
// CHECK:STDOUT:   %.loc63_52.2 => constants.%.79c
// CHECK:STDOUT:   %return.param_patt.loc63_52.2 => constants.%return.param_patt.415
// CHECK:STDOUT:   %return.patt.loc63_49.2 => constants.%return.patt.340
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc63 => constants.%complete_type.357
// CHECK:STDOUT:   %LeftShiftWith.type.loc65_12.2 => constants.%LeftShiftWith.type.1fd
// CHECK:STDOUT:   %require_complete.loc65 => constants.%complete_type.f9e
// CHECK:STDOUT:   %LeftShiftWith.assoc_type => constants.%LeftShiftWith.assoc_type.deb
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.4ce
// CHECK:STDOUT:   %LeftShiftWith.lookup_impl_witness => constants.%LeftShiftWith.impl_witness.fa3
// CHECK:STDOUT:   %LeftShiftWith.facet => constants.%LeftShiftWith.facet.267
// CHECK:STDOUT:   %LeftShiftWith.WithSelf.Op.type => constants.%LeftShiftWith.WithSelf.Op.type.aa6
// CHECK:STDOUT:   %.loc65_12.2 => constants.%.822
// CHECK:STDOUT:   %impl.elem1.loc65_12.2 => constants.%C.as.LeftShiftWith.impl.Op
// CHECK:STDOUT:   %specific_impl_fn.loc65_12.2 => constants.%C.as.LeftShiftWith.impl.Op
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericAssign(constants.%LeftShiftAssign.facet.29f) {
// CHECK:STDOUT:   %T.patt.loc69_23.2 => constants.%T.patt.ed5
// CHECK:STDOUT:   %T.loc69_23.1 => constants.%LeftShiftAssign.facet.29f
// CHECK:STDOUT:   %T.as_type.loc69_51.1 => constants.%C
// CHECK:STDOUT:   %ptr.loc69_51.1 => constants.%ptr.00e
// CHECK:STDOUT:   %pattern_type.loc69_48 => constants.%pattern_type.842
// CHECK:STDOUT:   %a.param_patt.loc69_48.2 => constants.%a.param_patt.4fa
// CHECK:STDOUT:   %a.patt.loc69_48.2 => constants.%a.patt.eba
// CHECK:STDOUT:   %pattern_type.loc69_55 => constants.%pattern_type.4a7
// CHECK:STDOUT:   %b.param_patt.loc69_55.2 => constants.%b.param_patt.45f
// CHECK:STDOUT:   %b.patt.loc69_55.2 => constants.%b.patt.562
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc69_48 => constants.%complete_type.a56
// CHECK:STDOUT:   %require_complete.loc69_55 => constants.%complete_type.357
// CHECK:STDOUT:   %LeftShiftAssignWith.type.loc71_6.2 => constants.%LeftShiftAssignWith.type.3ec
// CHECK:STDOUT:   %require_complete.loc71 => constants.%complete_type.ee7
// CHECK:STDOUT:   %LeftShiftAssignWith.assoc_type => constants.%LeftShiftAssignWith.assoc_type.5fb
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.c35
// CHECK:STDOUT:   %LeftShiftAssignWith.lookup_impl_witness => constants.%LeftShiftAssignWith.impl_witness.85a
// CHECK:STDOUT:   %LeftShiftAssignWith.facet => constants.%LeftShiftAssignWith.facet.452
// CHECK:STDOUT:   %LeftShiftAssignWith.WithSelf.Op.type => constants.%LeftShiftAssignWith.WithSelf.Op.type.641
// CHECK:STDOUT:   %.loc71_6.2 => constants.%.dc8
// CHECK:STDOUT:   %impl.elem0.loc71_6.2 => constants.%C.as.LeftShiftAssignWith.impl.Op
// CHECK:STDOUT:   %specific_impl_fn.loc71_6.2 => constants.%C.as.LeftShiftAssignWith.impl.Op
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericOp(constants.%LeftShift.facet.c80) {
// CHECK:STDOUT:   %T.patt.loc63_19.2 => constants.%T.patt.a0d
// CHECK:STDOUT:   %T.loc63_19.1 => constants.%LeftShift.facet.c80
// CHECK:STDOUT:   %T.as_type.loc63_40.1 => constants.%D
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.331
// CHECK:STDOUT:   %a.param_patt.loc63_38.2 => constants.%a.param_patt.d0e
// CHECK:STDOUT:   %a.patt.loc63_38.2 => constants.%a.patt.ec5
// CHECK:STDOUT:   %b.param_patt.loc63_44.2 => constants.%b.param_patt.110
// CHECK:STDOUT:   %b.patt.loc63_44.2 => constants.%b.patt.14c
// CHECK:STDOUT:   %.loc63_52.2 => constants.%.84d
// CHECK:STDOUT:   %return.param_patt.loc63_52.2 => constants.%return.param_patt.835
// CHECK:STDOUT:   %return.patt.loc63_49.2 => constants.%return.patt.5ef
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc63 => constants.%complete_type.357
// CHECK:STDOUT:   %LeftShiftWith.type.loc65_12.2 => constants.%LeftShiftWith.type.bbc
// CHECK:STDOUT:   %require_complete.loc65 => constants.%complete_type.3f0
// CHECK:STDOUT:   %LeftShiftWith.assoc_type => constants.%LeftShiftWith.assoc_type.c17
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.5c9
// CHECK:STDOUT:   %LeftShiftWith.lookup_impl_witness => constants.%LeftShiftWith.impl_witness.1e5
// CHECK:STDOUT:   %LeftShiftWith.facet => constants.%LeftShiftWith.facet.c7c
// CHECK:STDOUT:   %LeftShiftWith.WithSelf.Op.type => constants.%LeftShiftWith.WithSelf.Op.type.4a6
// CHECK:STDOUT:   %.loc65_12.2 => constants.%.edc
// CHECK:STDOUT:   %impl.elem1.loc65_12.2 => constants.%D.as.LeftShiftWith.impl.Op
// CHECK:STDOUT:   %specific_impl_fn.loc65_12.2 => constants.%D.as.LeftShiftWith.impl.Op
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericAssign(constants.%LeftShiftAssign.facet.5ff) {
// CHECK:STDOUT:   %T.patt.loc69_23.2 => constants.%T.patt.ed5
// CHECK:STDOUT:   %T.loc69_23.1 => constants.%LeftShiftAssign.facet.5ff
// CHECK:STDOUT:   %T.as_type.loc69_51.1 => constants.%D
// CHECK:STDOUT:   %ptr.loc69_51.1 => constants.%ptr.4a5
// CHECK:STDOUT:   %pattern_type.loc69_48 => constants.%pattern_type.ceb
// CHECK:STDOUT:   %a.param_patt.loc69_48.2 => constants.%a.param_patt.609
// CHECK:STDOUT:   %a.patt.loc69_48.2 => constants.%a.patt.fac
// CHECK:STDOUT:   %pattern_type.loc69_55 => constants.%pattern_type.331
// CHECK:STDOUT:   %b.param_patt.loc69_55.2 => constants.%b.param_patt.110
// CHECK:STDOUT:   %b.patt.loc69_55.2 => constants.%b.patt.14c
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc69_48 => constants.%complete_type.320
// CHECK:STDOUT:   %require_complete.loc69_55 => constants.%complete_type.357
// CHECK:STDOUT:   %LeftShiftAssignWith.type.loc71_6.2 => constants.%LeftShiftAssignWith.type.b07
// CHECK:STDOUT:   %require_complete.loc71 => constants.%complete_type.26f
// CHECK:STDOUT:   %LeftShiftAssignWith.assoc_type => constants.%LeftShiftAssignWith.assoc_type.2fa
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.49e
// CHECK:STDOUT:   %LeftShiftAssignWith.lookup_impl_witness => constants.%LeftShiftAssignWith.impl_witness.18f
// CHECK:STDOUT:   %LeftShiftAssignWith.facet => constants.%LeftShiftAssignWith.facet.d76
// CHECK:STDOUT:   %LeftShiftAssignWith.WithSelf.Op.type => constants.%LeftShiftAssignWith.WithSelf.Op.type.bcd
// CHECK:STDOUT:   %.loc71_6.2 => constants.%.027
// CHECK:STDOUT:   %impl.elem0.loc71_6.2 => constants.%D.as.LeftShiftAssignWith.impl.Op
// CHECK:STDOUT:   %specific_impl_fn.loc71_6.2 => constants.%D.as.LeftShiftAssignWith.impl.Op
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericOp(constants.%LeftShift.facet.4e1) {
// CHECK:STDOUT:   %T.patt.loc63_19.2 => constants.%T.patt.a0d
// CHECK:STDOUT:   %T.loc63_19.1 => constants.%LeftShift.facet.4e1
// CHECK:STDOUT:   %T.as_type.loc63_40.1 => constants.%i32
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.d94
// CHECK:STDOUT:   %a.param_patt.loc63_38.2 => constants.%a.param_patt.076
// CHECK:STDOUT:   %a.patt.loc63_38.2 => constants.%a.patt.96f
// CHECK:STDOUT:   %b.param_patt.loc63_44.2 => constants.%b.param_patt.1a2
// CHECK:STDOUT:   %b.patt.loc63_44.2 => constants.%b.patt.3ca
// CHECK:STDOUT:   %.loc63_52.2 => constants.%.0b3
// CHECK:STDOUT:   %return.param_patt.loc63_52.2 => constants.%return.param_patt.299
// CHECK:STDOUT:   %return.patt.loc63_49.2 => constants.%return.patt.6fa
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc63 => constants.%complete_type.f8a
// CHECK:STDOUT:   %LeftShiftWith.type.loc65_12.2 => constants.%LeftShiftWith.type.8ae
// CHECK:STDOUT:   %require_complete.loc65 => constants.%complete_type.8eb
// CHECK:STDOUT:   %LeftShiftWith.assoc_type => constants.%LeftShiftWith.assoc_type.3a2
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.786
// CHECK:STDOUT:   %LeftShiftWith.lookup_impl_witness => constants.%LeftShiftWith.impl_witness.71e
// CHECK:STDOUT:   %LeftShiftWith.facet => constants.%LeftShiftWith.facet.0ea
// CHECK:STDOUT:   %LeftShiftWith.WithSelf.Op.type => constants.%LeftShiftWith.WithSelf.Op.type.93f
// CHECK:STDOUT:   %.loc65_12.2 => constants.%.e67
// CHECK:STDOUT:   %impl.elem1.loc65_12.2 => constants.%Int.as.LeftShiftWith.impl.Op.652
// CHECK:STDOUT:   %specific_impl_fn.loc65_12.2 => constants.%Int.as.LeftShiftWith.impl.Op.specific_fn.d97
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericAssign(constants.%LeftShiftAssign.facet.bf9) {
// CHECK:STDOUT:   %T.patt.loc69_23.2 => constants.%T.patt.ed5
// CHECK:STDOUT:   %T.loc69_23.1 => constants.%LeftShiftAssign.facet.bf9
// CHECK:STDOUT:   %T.as_type.loc69_51.1 => constants.%i32
// CHECK:STDOUT:   %ptr.loc69_51.1 => constants.%ptr.a17
// CHECK:STDOUT:   %pattern_type.loc69_48 => constants.%pattern_type.7dc
// CHECK:STDOUT:   %a.param_patt.loc69_48.2 => constants.%a.param_patt.977
// CHECK:STDOUT:   %a.patt.loc69_48.2 => constants.%a.patt.b70
// CHECK:STDOUT:   %pattern_type.loc69_55 => constants.%pattern_type.d94
// CHECK:STDOUT:   %b.param_patt.loc69_55.2 => constants.%b.param_patt.1a2
// CHECK:STDOUT:   %b.patt.loc69_55.2 => constants.%b.patt.3ca
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc69_48 => constants.%complete_type.1b1
// CHECK:STDOUT:   %require_complete.loc69_55 => constants.%complete_type.f8a
// CHECK:STDOUT:   %LeftShiftAssignWith.type.loc71_6.2 => constants.%LeftShiftAssignWith.type.c41
// CHECK:STDOUT:   %require_complete.loc71 => constants.%complete_type.bbc
// CHECK:STDOUT:   %LeftShiftAssignWith.assoc_type => constants.%LeftShiftAssignWith.assoc_type.7f9
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.ab7
// CHECK:STDOUT:   %LeftShiftAssignWith.lookup_impl_witness => constants.%LeftShiftAssignWith.impl_witness.98d
// CHECK:STDOUT:   %LeftShiftAssignWith.facet => constants.%LeftShiftAssignWith.facet.c92
// CHECK:STDOUT:   %LeftShiftAssignWith.WithSelf.Op.type => constants.%LeftShiftAssignWith.WithSelf.Op.type.6e1
// CHECK:STDOUT:   %.loc71_6.2 => constants.%.159
// CHECK:STDOUT:   %impl.elem0.loc71_6.2 => constants.%Int.as.LeftShiftAssignWith.impl.Op.ba4a35.2
// CHECK:STDOUT:   %specific_impl_fn.loc71_6.2 => constants.%Int.as.LeftShiftAssignWith.impl.Op.specific_fn.2c77b6.1
// CHECK:STDOUT: }
// CHECK:STDOUT:
