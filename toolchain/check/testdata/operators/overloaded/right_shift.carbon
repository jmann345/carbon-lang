// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/operators/overloaded/right_shift.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/operators/overloaded/right_shift.carbon

// This file was generated from binary_op.carbon.tmpl. Run make_tests.sh to regenerate.

package User;

class C {};

impl C as Core.RightShiftWith(C) where .Result = C {
  fn Op(unused self: C, unused other: C) -> C {
    return {};
  }
}
impl C as Core.RightShiftAssignWith(C) {
  fn Op(unused ref self: C, unused other: C) {}
}

fn TestOp(a: C, b: C) -> C {
  //@dump-sem-ir-begin
  return a >> b;
  //@dump-sem-ir-end
}

fn TestAssign(a: C*, b: C) {
  //@dump-sem-ir-begin
  *a >>= b;
  //@dump-sem-ir-end
}

class D {};

impl D as Core.RightShift {
  fn Op(unused self: D, unused other: D) -> D {
    return {};
  }
}
impl D as Core.RightShiftAssign {
  fn Op(unused ref self: D, unused other: D) {}
}

fn TestNamedConstraintOp(a: D, b: D) -> D {
  //@dump-sem-ir-begin
  return a >> b;
  //@dump-sem-ir-end
}

fn TestNamedConstraintAssign(a: D*, b: D) {
  //@dump-sem-ir-begin
  *a >>= b;
  //@dump-sem-ir-end
}

fn TestGenericOp[T: Core.RightShift](a: T, b: T) -> T {
  //@dump-sem-ir-begin
  return a >> b;
  //@dump-sem-ir-end
}

fn TestGenericAssign[T: Core.RightShiftAssign](a: T*, b: T) {
  //@dump-sem-ir-begin
  *a >>= b;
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

// CHECK:STDOUT: --- right_shift.carbon = $right_shift
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type.357: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Other: type = symbolic_binding Other, 0 [symbolic]
// CHECK:STDOUT:   %RightShiftWith.type.1fd: type = facet_type <@RightShiftWith, @RightShiftWith(%Other)> [symbolic]
// CHECK:STDOUT:   %Self.f6a: %RightShiftWith.type.1fd = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %RightShiftWith.assoc_type.1e0: type = assoc_entity_type @RightShiftWith, @RightShiftWith(%Other) [symbolic]
// CHECK:STDOUT:   %assoc1.79a: %RightShiftWith.assoc_type.1e0 = assoc_entity element1, imports.%Core.Op.b9d [symbolic]
// CHECK:STDOUT:   %RightShiftWith.WithSelf.Op.type.f52: type = fn_type @RightShiftWith.WithSelf.Op, @RightShiftWith.WithSelf(%Other, %Self.f6a) [symbolic]
// CHECK:STDOUT:   %RightShiftWith.WithSelf.Op.a03: %RightShiftWith.WithSelf.Op.type.f52 = struct_value () [symbolic]
// CHECK:STDOUT:   %RightShiftWith.type.a80: type = facet_type <@RightShiftWith, @RightShiftWith(%C)> [concrete]
// CHECK:STDOUT:   %RightShiftWith.assoc_type.a32: type = assoc_entity_type @RightShiftWith, @RightShiftWith(%C) [concrete]
// CHECK:STDOUT:   %assoc1.7aa: %RightShiftWith.assoc_type.a32 = assoc_entity element1, imports.%Core.Op.b9d [concrete]
// CHECK:STDOUT:   %RightShiftWith.impl_witness.820: <witness> = impl_witness @C.as.RightShiftWith.impl.%RightShiftWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.4a7: type = pattern_type %C [concrete]
// CHECK:STDOUT:   %.79c: Core.Form = init_form %C [concrete]
// CHECK:STDOUT:   %return.param_patt.415: %pattern_type.4a7 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.340: %pattern_type.4a7 = return_slot_pattern %return.param_patt.415, %C [concrete]
// CHECK:STDOUT:   %C.as.RightShiftWith.impl.Op.type: type = fn_type @C.as.RightShiftWith.impl.Op [concrete]
// CHECK:STDOUT:   %C.as.RightShiftWith.impl.Op: %C.as.RightShiftWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %RightShiftWith.facet.4d9: %RightShiftWith.type.a80 = facet_value %C, (%RightShiftWith.impl_witness.820) [concrete]
// CHECK:STDOUT:   %RightShiftWith.WithSelf.Op.type.080: type = fn_type @RightShiftWith.WithSelf.Op, @RightShiftWith.WithSelf(%C, %RightShiftWith.facet.4d9) [concrete]
// CHECK:STDOUT:   %RightShiftAssignWith.type.877: type = facet_type <@RightShiftAssignWith, @RightShiftAssignWith(%Other)> [symbolic]
// CHECK:STDOUT:   %Self.281: %RightShiftAssignWith.type.877 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %RightShiftAssignWith.assoc_type.849: type = assoc_entity_type @RightShiftAssignWith, @RightShiftAssignWith(%Other) [symbolic]
// CHECK:STDOUT:   %assoc0.c6b: %RightShiftAssignWith.assoc_type.849 = assoc_entity element0, imports.%Core.Op.a94 [symbolic]
// CHECK:STDOUT:   %RightShiftAssignWith.WithSelf.Op.type.acb: type = fn_type @RightShiftAssignWith.WithSelf.Op, @RightShiftAssignWith.WithSelf(%Other, %Self.281) [symbolic]
// CHECK:STDOUT:   %RightShiftAssignWith.WithSelf.Op.06f: %RightShiftAssignWith.WithSelf.Op.type.acb = struct_value () [symbolic]
// CHECK:STDOUT:   %RightShiftAssignWith.type.12a: type = facet_type <@RightShiftAssignWith, @RightShiftAssignWith(%C)> [concrete]
// CHECK:STDOUT:   %RightShiftAssignWith.impl_witness.29b: <witness> = impl_witness @C.as.RightShiftAssignWith.impl.%RightShiftAssignWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %RightShiftAssignWith.assoc_type.407: type = assoc_entity_type @RightShiftAssignWith, @RightShiftAssignWith(%C) [concrete]
// CHECK:STDOUT:   %assoc0.fb6: %RightShiftAssignWith.assoc_type.407 = assoc_entity element0, imports.%Core.Op.a94 [concrete]
// CHECK:STDOUT:   %C.as.RightShiftAssignWith.impl.Op.type: type = fn_type @C.as.RightShiftAssignWith.impl.Op [concrete]
// CHECK:STDOUT:   %C.as.RightShiftAssignWith.impl.Op: %C.as.RightShiftAssignWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %RightShiftAssignWith.facet.49e: %RightShiftAssignWith.type.12a = facet_value %C, (%RightShiftAssignWith.impl_witness.29b) [concrete]
// CHECK:STDOUT:   %RightShiftAssignWith.WithSelf.Op.type.020: type = fn_type @RightShiftAssignWith.WithSelf.Op, @RightShiftAssignWith.WithSelf(%C, %RightShiftAssignWith.facet.49e) [concrete]
// CHECK:STDOUT:   %a.param_patt.2a5: %pattern_type.4a7 = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.a30: %pattern_type.4a7 = wrapper_binding_pattern a, %a.param_patt.2a5 [concrete]
// CHECK:STDOUT:   %b.param_patt.45f: %pattern_type.4a7 = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.562: %pattern_type.4a7 = wrapper_binding_pattern b, %b.param_patt.45f [concrete]
// CHECK:STDOUT:   %.a69: type = fn_type_with_self_type %RightShiftWith.WithSelf.Op.type.080, %RightShiftWith.facet.4d9 [concrete]
// CHECK:STDOUT:   %ptr.00e: type = ptr_type %C [concrete]
// CHECK:STDOUT:   %pattern_type.842: type = pattern_type %ptr.00e [concrete]
// CHECK:STDOUT:   %a.param_patt.4fa: %pattern_type.842 = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.eba: %pattern_type.842 = wrapper_binding_pattern a, %a.param_patt.4fa [concrete]
// CHECK:STDOUT:   %.a27: type = fn_type_with_self_type %RightShiftAssignWith.WithSelf.Op.type.020, %RightShiftAssignWith.facet.49e [concrete]
// CHECK:STDOUT:   %D: type = class_type @D [concrete]
// CHECK:STDOUT:   %RightShift.type: type = facet_type <@RightShift> [concrete]
// CHECK:STDOUT:   %RightShiftWith.impl_witness.69b: <witness> = impl_witness @D.as.RightShiftWith.impl.%RightShiftWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.331: type = pattern_type %D [concrete]
// CHECK:STDOUT:   %.84d: Core.Form = init_form %D [concrete]
// CHECK:STDOUT:   %return.param_patt.835: %pattern_type.331 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.5ef: %pattern_type.331 = return_slot_pattern %return.param_patt.835, %D [concrete]
// CHECK:STDOUT:   %D.as.RightShiftWith.impl.Op.type: type = fn_type @D.as.RightShiftWith.impl.Op [concrete]
// CHECK:STDOUT:   %D.as.RightShiftWith.impl.Op: %D.as.RightShiftWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %RightShiftWith.type.822: type = facet_type <@RightShiftWith, @RightShiftWith(%D)> [concrete]
// CHECK:STDOUT:   %RightShiftWith.facet.f99: %RightShiftWith.type.822 = facet_value %D, (%RightShiftWith.impl_witness.69b) [concrete]
// CHECK:STDOUT:   %RightShiftWith.assoc_type.080: type = assoc_entity_type @RightShiftWith, @RightShiftWith(%D) [concrete]
// CHECK:STDOUT:   %assoc1.7a2: %RightShiftWith.assoc_type.080 = assoc_entity element1, imports.%Core.Op.b9d [concrete]
// CHECK:STDOUT:   %RightShiftWith.WithSelf.Op.type.402: type = fn_type @RightShiftWith.WithSelf.Op, @RightShiftWith.WithSelf(%D, %RightShiftWith.facet.f99) [concrete]
// CHECK:STDOUT:   %RightShiftAssign.type: type = facet_type <@RightShiftAssign> [concrete]
// CHECK:STDOUT:   %RightShiftAssignWith.impl_witness.231: <witness> = impl_witness @D.as.RightShiftAssignWith.impl.%RightShiftAssignWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %D.as.RightShiftAssignWith.impl.Op.type: type = fn_type @D.as.RightShiftAssignWith.impl.Op [concrete]
// CHECK:STDOUT:   %D.as.RightShiftAssignWith.impl.Op: %D.as.RightShiftAssignWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %RightShiftAssignWith.type.adc: type = facet_type <@RightShiftAssignWith, @RightShiftAssignWith(%D)> [concrete]
// CHECK:STDOUT:   %RightShiftAssignWith.facet.93b: %RightShiftAssignWith.type.adc = facet_value %D, (%RightShiftAssignWith.impl_witness.231) [concrete]
// CHECK:STDOUT:   %RightShiftAssignWith.assoc_type.845: type = assoc_entity_type @RightShiftAssignWith, @RightShiftAssignWith(%D) [concrete]
// CHECK:STDOUT:   %assoc0.a30: %RightShiftAssignWith.assoc_type.845 = assoc_entity element0, imports.%Core.Op.a94 [concrete]
// CHECK:STDOUT:   %RightShiftAssignWith.WithSelf.Op.type.039: type = fn_type @RightShiftAssignWith.WithSelf.Op, @RightShiftAssignWith.WithSelf(%D, %RightShiftAssignWith.facet.93b) [concrete]
// CHECK:STDOUT:   %a.param_patt.d0e: %pattern_type.331 = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.ec5: %pattern_type.331 = wrapper_binding_pattern a, %a.param_patt.d0e [concrete]
// CHECK:STDOUT:   %b.param_patt.110: %pattern_type.331 = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.14c: %pattern_type.331 = wrapper_binding_pattern b, %b.param_patt.110 [concrete]
// CHECK:STDOUT:   %.977: type = fn_type_with_self_type %RightShiftWith.WithSelf.Op.type.402, %RightShiftWith.facet.f99 [concrete]
// CHECK:STDOUT:   %ptr.4a5: type = ptr_type %D [concrete]
// CHECK:STDOUT:   %pattern_type.ceb: type = pattern_type %ptr.4a5 [concrete]
// CHECK:STDOUT:   %a.param_patt.609: %pattern_type.ceb = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.fac: %pattern_type.ceb = wrapper_binding_pattern a, %a.param_patt.609 [concrete]
// CHECK:STDOUT:   %.ca58: type = fn_type_with_self_type %RightShiftAssignWith.WithSelf.Op.type.039, %RightShiftAssignWith.facet.93b [concrete]
// CHECK:STDOUT:   %pattern_type.e76: type = pattern_type %RightShift.type [concrete]
// CHECK:STDOUT:   %T.patt.45c: %pattern_type.e76 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.eb3: %RightShift.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.29a: type = facet_access_type %T.eb3 [symbolic]
// CHECK:STDOUT:   %pattern_type.543: type = pattern_type %T.as_type.29a [symbolic]
// CHECK:STDOUT:   %a.param_patt.e20: %pattern_type.543 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %a.patt.80c: %pattern_type.543 = wrapper_binding_pattern a, %a.param_patt.e20 [symbolic]
// CHECK:STDOUT:   %b.param_patt.c9e: %pattern_type.543 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %b.patt.880: %pattern_type.543 = wrapper_binding_pattern b, %b.param_patt.c9e [symbolic]
// CHECK:STDOUT:   %.5fa: Core.Form = init_form %T.as_type.29a [symbolic]
// CHECK:STDOUT:   %return.param_patt.46a: %pattern_type.543 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.2ba: %pattern_type.543 = return_slot_pattern %return.param_patt.46a, %T.as_type.29a [symbolic]
// CHECK:STDOUT:   %RightShiftWith.type.221128.2: type = facet_type <@RightShiftWith, @RightShiftWith(%T.as_type.29a)> [symbolic]
// CHECK:STDOUT:   %RightShiftWith.assoc_type.fd6513.2: type = assoc_entity_type @RightShiftWith, @RightShiftWith(%T.as_type.29a) [symbolic]
// CHECK:STDOUT:   %assoc1.5cd321.2: %RightShiftWith.assoc_type.fd6513.2 = assoc_entity element1, imports.%Core.Op.b9d [symbolic]
// CHECK:STDOUT:   %require_complete.a6d95c.2: <witness> = require_complete_type %RightShiftWith.type.221128.2 [symbolic]
// CHECK:STDOUT:   %RightShiftWith.lookup_impl_witness.f3b: <witness> = lookup_impl_witness %T.eb3, @RightShiftWith, @RightShiftWith(%T.as_type.29a) [symbolic]
// CHECK:STDOUT:   %RightShiftWith.facet.e2b: %RightShiftWith.type.221128.2 = facet_value %T.as_type.29a, (%RightShiftWith.lookup_impl_witness.f3b) [symbolic]
// CHECK:STDOUT:   %RightShiftWith.WithSelf.Op.type.edd: type = fn_type @RightShiftWith.WithSelf.Op, @RightShiftWith.WithSelf(%T.as_type.29a, %RightShiftWith.facet.e2b) [symbolic]
// CHECK:STDOUT:   %.2ba: type = fn_type_with_self_type %RightShiftWith.WithSelf.Op.type.edd, %RightShiftWith.facet.e2b [symbolic]
// CHECK:STDOUT:   %impl.elem1.7a3: %.2ba = impl_witness_access %RightShiftWith.lookup_impl_witness.f3b, element1 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.cd4: <specific function> = specific_impl_function %impl.elem1.7a3, @RightShiftWith.WithSelf.Op(%T.as_type.29a, %RightShiftWith.facet.e2b) [symbolic]
// CHECK:STDOUT:   %pattern_type.75a: type = pattern_type %RightShiftAssign.type [concrete]
// CHECK:STDOUT:   %T.patt.a60: %pattern_type.75a = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.7d1: %RightShiftAssign.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.a47: type = facet_access_type %T.7d1 [symbolic]
// CHECK:STDOUT:   %ptr.475: type = ptr_type %T.as_type.a47 [symbolic]
// CHECK:STDOUT:   %pattern_type.9f1: type = pattern_type %ptr.475 [symbolic]
// CHECK:STDOUT:   %a.param_patt.a04: %pattern_type.9f1 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %a.patt.a74: %pattern_type.9f1 = wrapper_binding_pattern a, %a.param_patt.a04 [symbolic]
// CHECK:STDOUT:   %pattern_type.706: type = pattern_type %T.as_type.a47 [symbolic]
// CHECK:STDOUT:   %b.param_patt.917: %pattern_type.706 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %b.patt.3f1: %pattern_type.706 = wrapper_binding_pattern b, %b.param_patt.917 [symbolic]
// CHECK:STDOUT:   %RightShiftAssignWith.type.f6b74e.2: type = facet_type <@RightShiftAssignWith, @RightShiftAssignWith(%T.as_type.a47)> [symbolic]
// CHECK:STDOUT:   %RightShiftAssignWith.assoc_type.8c4ae6.2: type = assoc_entity_type @RightShiftAssignWith, @RightShiftAssignWith(%T.as_type.a47) [symbolic]
// CHECK:STDOUT:   %assoc0.17a19f.2: %RightShiftAssignWith.assoc_type.8c4ae6.2 = assoc_entity element0, imports.%Core.Op.a94 [symbolic]
// CHECK:STDOUT:   %require_complete.c7ed6c.2: <witness> = require_complete_type %RightShiftAssignWith.type.f6b74e.2 [symbolic]
// CHECK:STDOUT:   %RightShiftAssignWith.lookup_impl_witness: <witness> = lookup_impl_witness %T.7d1, @RightShiftAssignWith, @RightShiftAssignWith(%T.as_type.a47) [symbolic]
// CHECK:STDOUT:   %RightShiftAssignWith.facet.5db: %RightShiftAssignWith.type.f6b74e.2 = facet_value %T.as_type.a47, (%RightShiftAssignWith.lookup_impl_witness) [symbolic]
// CHECK:STDOUT:   %RightShiftAssignWith.WithSelf.Op.type.f43: type = fn_type @RightShiftAssignWith.WithSelf.Op, @RightShiftAssignWith.WithSelf(%T.as_type.a47, %RightShiftAssignWith.facet.5db) [symbolic]
// CHECK:STDOUT:   %.149: type = fn_type_with_self_type %RightShiftAssignWith.WithSelf.Op.type.f43, %RightShiftAssignWith.facet.5db [symbolic]
// CHECK:STDOUT:   %impl.elem0.343: %.149 = impl_witness_access %RightShiftAssignWith.lookup_impl_witness, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.c51: <specific function> = specific_impl_function %impl.elem0.343, @RightShiftAssignWith.WithSelf.Op(%T.as_type.a47, %RightShiftAssignWith.facet.5db) [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Int.f670f2.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.7dc: type = pattern_type %ptr.a17 [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %RightShift.facet.43f: %RightShift.type = facet_value %C, (%RightShiftWith.impl_witness.820) [concrete]
// CHECK:STDOUT:   %RightShiftAssign.facet.ed3: %RightShiftAssign.type = facet_value %C, (%RightShiftAssignWith.impl_witness.29b) [concrete]
// CHECK:STDOUT:   %RightShift.facet.c31: %RightShift.type = facet_value %D, (%RightShiftWith.impl_witness.69b) [concrete]
// CHECK:STDOUT:   %RightShiftAssign.facet.7ab: %RightShiftAssign.type = facet_value %D, (%RightShiftAssignWith.impl_witness.231) [concrete]
// CHECK:STDOUT:   %Int.as.RightShiftWith.impl.Op.type.1bf: type = fn_type @Int.as.RightShiftWith.impl.Op.1, @Int.as.RightShiftWith.impl.8de(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.RightShiftWith.impl.Op.bff: %Int.as.RightShiftWith.impl.Op.type.1bf = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.7163d0.1: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.f670f2.1)> [symbolic]
// CHECK:STDOUT:   %U.51d: %ImplicitAs.type.7163d0.1 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %RightShiftWith.type.97e: type = facet_type <@RightShiftWith, @RightShiftWith(%i32)> [concrete]
// CHECK:STDOUT:   %RightShiftWith.assoc_type.415: type = assoc_entity_type @RightShiftWith, @RightShiftWith(%i32) [concrete]
// CHECK:STDOUT:   %assoc1.b09: %RightShiftWith.assoc_type.415 = assoc_entity element1, imports.%Core.Op.b9d [concrete]
// CHECK:STDOUT:   %complete_type.749: <witness> = complete_type_witness %RightShiftWith.type.97e [concrete]
// CHECK:STDOUT:   %RightShiftWith.impl_witness.cb5: <witness> = impl_witness imports.%RightShiftWith.impl_witness_table.9bc, @Int.as.RightShiftWith.impl.8de(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.RightShiftWith.impl.Op.type.1aa: type = fn_type @Int.as.RightShiftWith.impl.Op.1, @Int.as.RightShiftWith.impl.8de(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.RightShiftWith.impl.Op.249: %Int.as.RightShiftWith.impl.Op.type.1aa = struct_value () [concrete]
// CHECK:STDOUT:   %RightShift.facet.ecc: %RightShift.type = facet_value %i32, (%RightShiftWith.impl_witness.cb5) [concrete]
// CHECK:STDOUT:   %a.param_patt.076: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.96f: %pattern_type.d94 = wrapper_binding_pattern a, %a.param_patt.076 [concrete]
// CHECK:STDOUT:   %b.param_patt.1a2: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.3ca: %pattern_type.d94 = wrapper_binding_pattern b, %b.param_patt.1a2 [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %Int.as.RightShiftAssignWith.impl.Op.type.950b2e.1: type = fn_type @Int.as.RightShiftAssignWith.impl.Op.1, @Int.as.RightShiftAssignWith.impl(%N, %U.51d) [symbolic]
// CHECK:STDOUT:   %Int.as.RightShiftAssignWith.impl.Op.a435dc.1: %Int.as.RightShiftAssignWith.impl.Op.type.950b2e.1 = struct_value () [symbolic]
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
// CHECK:STDOUT:   %RightShiftAssignWith.type.ee2: type = facet_type <@RightShiftAssignWith, @RightShiftAssignWith(%i32)> [concrete]
// CHECK:STDOUT:   %RightShiftAssignWith.impl_witness.a2f: <witness> = impl_witness imports.%RightShiftAssignWith.impl_witness_table, @Int.as.RightShiftAssignWith.impl(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %RightShiftAssign.facet.77f: %RightShiftAssign.type = facet_value %i32, (%RightShiftAssignWith.impl_witness.a2f) [concrete]
// CHECK:STDOUT:   %a.param_patt.977: %pattern_type.7dc = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.b70: %pattern_type.7dc = wrapper_binding_pattern a, %a.param_patt.977 [concrete]
// CHECK:STDOUT:   %complete_type.74c: <witness> = complete_type_witness %RightShiftWith.type.a80 [concrete]
// CHECK:STDOUT:   %complete_type.a56: <witness> = complete_type_witness %ptr.00e [concrete]
// CHECK:STDOUT:   %complete_type.ab8: <witness> = complete_type_witness %RightShiftAssignWith.type.12a [concrete]
// CHECK:STDOUT:   %complete_type.7e9: <witness> = complete_type_witness %RightShiftWith.type.822 [concrete]
// CHECK:STDOUT:   %complete_type.320: <witness> = complete_type_witness %ptr.4a5 [concrete]
// CHECK:STDOUT:   %complete_type.c3e: <witness> = complete_type_witness %RightShiftAssignWith.type.adc [concrete]
// CHECK:STDOUT:   %RightShiftWith.facet.8ec: %RightShiftWith.type.97e = facet_value %i32, (%RightShiftWith.impl_witness.cb5) [concrete]
// CHECK:STDOUT:   %RightShiftWith.WithSelf.Op.type.38d: type = fn_type @RightShiftWith.WithSelf.Op, @RightShiftWith.WithSelf(%i32, %RightShiftWith.facet.8ec) [concrete]
// CHECK:STDOUT:   %.f92: type = fn_type_with_self_type %RightShiftWith.WithSelf.Op.type.38d, %RightShiftWith.facet.8ec [concrete]
// CHECK:STDOUT:   %Int.as.RightShiftWith.impl.Op.specific_fn.955: <specific function> = specific_function %Int.as.RightShiftWith.impl.Op.249, @Int.as.RightShiftWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT:   %complete_type.1b1: <witness> = complete_type_witness %ptr.a17 [concrete]
// CHECK:STDOUT:   %RightShiftAssignWith.assoc_type.0da: type = assoc_entity_type @RightShiftAssignWith, @RightShiftAssignWith(%i32) [concrete]
// CHECK:STDOUT:   %assoc0.134: %RightShiftAssignWith.assoc_type.0da = assoc_entity element0, imports.%Core.Op.a94 [concrete]
// CHECK:STDOUT:   %complete_type.19b: <witness> = complete_type_witness %RightShiftAssignWith.type.ee2 [concrete]
// CHECK:STDOUT:   %RightShiftAssignWith.facet.026: %RightShiftAssignWith.type.ee2 = facet_value %i32, (%RightShiftAssignWith.impl_witness.a2f) [concrete]
// CHECK:STDOUT:   %RightShiftAssignWith.WithSelf.Op.type.240: type = fn_type @RightShiftAssignWith.WithSelf.Op, @RightShiftAssignWith.WithSelf(%i32, %RightShiftAssignWith.facet.026) [concrete]
// CHECK:STDOUT:   %.e67: type = fn_type_with_self_type %RightShiftAssignWith.WithSelf.Op.type.240, %RightShiftAssignWith.facet.026 [concrete]
// CHECK:STDOUT:   %Int.as.RightShiftAssignWith.impl.Op.type.3f92f4.2: type = fn_type @Int.as.RightShiftAssignWith.impl.Op.1, @Int.as.RightShiftAssignWith.impl(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %Int.as.RightShiftAssignWith.impl.Op.d9734f.2: %Int.as.RightShiftAssignWith.impl.Op.type.3f92f4.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.RightShiftAssignWith.impl.Op.specific_fn.413f58.1: <specific function> = specific_function %Int.as.RightShiftAssignWith.impl.Op.d9734f.2, @Int.as.RightShiftAssignWith.impl.Op.1(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.32d: @RightShiftWith.WithSelf.%RightShiftWith.assoc_type (%RightShiftWith.assoc_type.1e0) = import_ref Core//prelude/operators/bitwise, loc{{\d+_\d+}}, loaded [symbolic = @RightShiftWith.WithSelf.%assoc1 (constants.%assoc1.79a)]
// CHECK:STDOUT:   %Core.Op.b9d: @RightShiftWith.WithSelf.%RightShiftWith.WithSelf.Op.type (%RightShiftWith.WithSelf.Op.type.f52) = import_ref Core//prelude/operators/bitwise, Op, loaded [symbolic = @RightShiftWith.WithSelf.%RightShiftWith.WithSelf.Op (constants.%RightShiftWith.WithSelf.Op.a03)]
// CHECK:STDOUT:   %Core.import_ref.dcf: @RightShiftAssignWith.WithSelf.%RightShiftAssignWith.assoc_type (%RightShiftAssignWith.assoc_type.849) = import_ref Core//prelude/operators/bitwise, loc{{\d+_\d+}}, loaded [symbolic = @RightShiftAssignWith.WithSelf.%assoc0 (constants.%assoc0.c6b)]
// CHECK:STDOUT:   %Core.Op.a94: @RightShiftAssignWith.WithSelf.%RightShiftAssignWith.WithSelf.Op.type (%RightShiftAssignWith.WithSelf.Op.type.acb) = import_ref Core//prelude/operators/bitwise, Op, loaded [symbolic = @RightShiftAssignWith.WithSelf.%RightShiftAssignWith.WithSelf.Op (constants.%RightShiftAssignWith.WithSelf.Op.06f)]
// CHECK:STDOUT:   %Core.import_ref.3f9: type = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.RightShiftWith.impl.8de.%Int (constants.%Int.f670f2.1)]
// CHECK:STDOUT:   %Core.import_ref.ef9: @Int.as.RightShiftWith.impl.8de.%Int.as.RightShiftWith.impl.Op.type (%Int.as.RightShiftWith.impl.Op.type.1bf) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.RightShiftWith.impl.8de.%Int.as.RightShiftWith.impl.Op (constants.%Int.as.RightShiftWith.impl.Op.bff)]
// CHECK:STDOUT:   %RightShiftWith.impl_witness_table.9bc = impl_witness_table (%Core.import_ref.3f9, %Core.import_ref.ef9), @Int.as.RightShiftWith.impl.8de [concrete]
// CHECK:STDOUT:   %Core.import_ref.835: @Int.as.RightShiftAssignWith.impl.%Int.as.RightShiftAssignWith.impl.Op.type.2 (%Int.as.RightShiftAssignWith.impl.Op.type.950b2e.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.RightShiftAssignWith.impl.%Int.as.RightShiftAssignWith.impl.Op.2 (constants.%Int.as.RightShiftAssignWith.impl.Op.a435dc.1)]
// CHECK:STDOUT:   %RightShiftAssignWith.impl_witness_table = impl_witness_table (%Core.import_ref.835), @Int.as.RightShiftAssignWith.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.043: @From.as_type.as.ImplicitAs.impl.%From.as_type.as.ImplicitAs.impl.Convert.type (%From.as_type.as.ImplicitAs.impl.Convert.type.021) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @From.as_type.as.ImplicitAs.impl.%From.as_type.as.ImplicitAs.impl.Convert (constants.%From.as_type.as.ImplicitAs.impl.Convert.c43)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.883 = impl_witness_table (%Core.import_ref.043), @From.as_type.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.f5f: Core.IntLiteral = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AnyInt.impl.%N (constants.%N)]
// CHECK:STDOUT:   %Core.import_ref.e37: @Int.as.AnyInt.impl.%Int.as.AnyInt.impl.AsInt.type (%Int.as.AnyInt.impl.AsInt.type.9fe) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AnyInt.impl.%Int.as.AnyInt.impl.AsInt (constants.%Int.as.AnyInt.impl.AsInt.c51)]
// CHECK:STDOUT:   %AnyInt.impl_witness_table = impl_witness_table (%Core.import_ref.f5f, %Core.import_ref.e37), @Int.as.AnyInt.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @TestOp(%a.param: %C, %b.param: %C) -> out %return.param: %C {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %C = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %C = name_ref b, %b
// CHECK:STDOUT:   %impl.elem1: %.a69 = impl_witness_access constants.%RightShiftWith.impl_witness.820, element1 [concrete = constants.%C.as.RightShiftWith.impl.Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %a.ref, %impl.elem1
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %C.as.RightShiftWith.impl.Op.call: init %C to %.loc28_26.1 = call %bound_method(%a.ref, %b.ref)
// CHECK:STDOUT:   return %C.as.RightShiftWith.impl.Op.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @TestAssign(%a.param: %ptr.00e, %b.param: %C) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %ptr.00e = name_ref a, %a
// CHECK:STDOUT:   %.loc36: ref %C = deref %a.ref
// CHECK:STDOUT:   %b.ref: %C = name_ref b, %b
// CHECK:STDOUT:   %impl.elem0: %.a27 = impl_witness_access constants.%RightShiftAssignWith.impl_witness.29b, element0 [concrete = constants.%C.as.RightShiftAssignWith.impl.Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %.loc36, %impl.elem0
// CHECK:STDOUT:   %C.as.RightShiftAssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method(%.loc36, %b.ref)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc36(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @TestNamedConstraintOp(%a.param: %D, %b.param: %D) -> out %return.param: %D {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %D = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %D = name_ref b, %b
// CHECK:STDOUT:   %impl.elem1: %.977 = impl_witness_access constants.%RightShiftWith.impl_witness.69b, element1 [concrete = constants.%D.as.RightShiftWith.impl.Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %a.ref, %impl.elem1
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %D.as.RightShiftWith.impl.Op.call: init %D to %.loc51_41.1 = call %bound_method(%a.ref, %b.ref)
// CHECK:STDOUT:   return %D.as.RightShiftWith.impl.Op.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @TestNamedConstraintAssign(%a.param: %ptr.4a5, %b.param: %D) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %ptr.4a5 = name_ref a, %a
// CHECK:STDOUT:   %.loc59: ref %D = deref %a.ref
// CHECK:STDOUT:   %b.ref: %D = name_ref b, %b
// CHECK:STDOUT:   %impl.elem0: %.ca58 = impl_witness_access constants.%RightShiftAssignWith.impl_witness.231, element0 [concrete = constants.%D.as.RightShiftAssignWith.impl.Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %.loc59, %impl.elem0
// CHECK:STDOUT:   %D.as.RightShiftAssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method(%.loc59, %b.ref)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @TestGenericOp(%T.loc63_19.2: %RightShift.type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %RightShiftWith.type.loc65_12.2: type = facet_type <@RightShiftWith, @RightShiftWith(%T.as_type.loc63_41.1)> [symbolic = %RightShiftWith.type.loc65_12.2 (constants.%RightShiftWith.type.221128.2)]
// CHECK:STDOUT:   %require_complete.loc65: <witness> = require_complete_type %RightShiftWith.type.loc65_12.2 [symbolic = %require_complete.loc65 (constants.%require_complete.a6d95c.2)]
// CHECK:STDOUT:   %RightShiftWith.assoc_type: type = assoc_entity_type @RightShiftWith, @RightShiftWith(%T.as_type.loc63_41.1) [symbolic = %RightShiftWith.assoc_type (constants.%RightShiftWith.assoc_type.fd6513.2)]
// CHECK:STDOUT:   %assoc1: @TestGenericOp.%RightShiftWith.assoc_type (%RightShiftWith.assoc_type.fd6513.2) = assoc_entity element1, imports.%Core.Op.b9d [symbolic = %assoc1 (constants.%assoc1.5cd321.2)]
// CHECK:STDOUT:   %RightShiftWith.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc63_19.1, @RightShiftWith, @RightShiftWith(%T.as_type.loc63_41.1) [symbolic = %RightShiftWith.lookup_impl_witness (constants.%RightShiftWith.lookup_impl_witness.f3b)]
// CHECK:STDOUT:   %RightShiftWith.facet: @TestGenericOp.%RightShiftWith.type.loc65_12.2 (%RightShiftWith.type.221128.2) = facet_value %T.as_type.loc63_41.1, (%RightShiftWith.lookup_impl_witness) [symbolic = %RightShiftWith.facet (constants.%RightShiftWith.facet.e2b)]
// CHECK:STDOUT:   %RightShiftWith.WithSelf.Op.type: type = fn_type @RightShiftWith.WithSelf.Op, @RightShiftWith.WithSelf(%T.as_type.loc63_41.1, %RightShiftWith.facet) [symbolic = %RightShiftWith.WithSelf.Op.type (constants.%RightShiftWith.WithSelf.Op.type.edd)]
// CHECK:STDOUT:   %.loc65_12.2: type = fn_type_with_self_type %RightShiftWith.WithSelf.Op.type, %RightShiftWith.facet [symbolic = %.loc65_12.2 (constants.%.2ba)]
// CHECK:STDOUT:   %impl.elem1.loc65_12.2: @TestGenericOp.%.loc65_12.2 (%.2ba) = impl_witness_access %RightShiftWith.lookup_impl_witness, element1 [symbolic = %impl.elem1.loc65_12.2 (constants.%impl.elem1.7a3)]
// CHECK:STDOUT:   %specific_impl_fn.loc65_12.2: <specific function> = specific_impl_function %impl.elem1.loc65_12.2, @RightShiftWith.WithSelf.Op(%T.as_type.loc63_41.1, %RightShiftWith.facet) [symbolic = %specific_impl_fn.loc65_12.2 (constants.%specific_impl_fn.cd4)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: @TestGenericOp.%T.as_type.loc63_41.1 (%T.as_type.29a), %b.param: @TestGenericOp.%T.as_type.loc63_41.1 (%T.as_type.29a)) -> out %return.param: @TestGenericOp.%T.as_type.loc63_41.1 (%T.as_type.29a) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %a.ref: @TestGenericOp.%T.as_type.loc63_41.1 (%T.as_type.29a) = name_ref a, %a
// CHECK:STDOUT:     %b.ref: @TestGenericOp.%T.as_type.loc63_41.1 (%T.as_type.29a) = name_ref b, %b
// CHECK:STDOUT:     %RightShiftWith.type.loc65_12.1: type = facet_type <@RightShiftWith, @RightShiftWith(constants.%T.as_type.29a)> [symbolic = %RightShiftWith.type.loc65_12.2 (constants.%RightShiftWith.type.221128.2)]
// CHECK:STDOUT:     %.loc65_12.1: @TestGenericOp.%RightShiftWith.assoc_type (%RightShiftWith.assoc_type.fd6513.2) = specific_constant imports.%Core.import_ref.32d, @RightShiftWith.WithSelf(constants.%T.as_type.29a, constants.%Self.f6a) [symbolic = %assoc1 (constants.%assoc1.5cd321.2)]
// CHECK:STDOUT:     %Op.ref: @TestGenericOp.%RightShiftWith.assoc_type (%RightShiftWith.assoc_type.fd6513.2) = name_ref Op, %.loc65_12.1 [symbolic = %assoc1 (constants.%assoc1.5cd321.2)]
// CHECK:STDOUT:     %impl.elem1.loc65_12.1: @TestGenericOp.%.loc65_12.2 (%.2ba) = impl_witness_access constants.%RightShiftWith.lookup_impl_witness.f3b, element1 [symbolic = %impl.elem1.loc65_12.2 (constants.%impl.elem1.7a3)]
// CHECK:STDOUT:     %bound_method.loc65_12.1: <bound method> = bound_method %a.ref, %impl.elem1.loc65_12.1
// CHECK:STDOUT:     %specific_impl_fn.loc65_12.1: <specific function> = specific_impl_function %impl.elem1.loc65_12.1, @RightShiftWith.WithSelf.Op(constants.%T.as_type.29a, constants.%RightShiftWith.facet.e2b) [symbolic = %specific_impl_fn.loc65_12.2 (constants.%specific_impl_fn.cd4)]
// CHECK:STDOUT:     %bound_method.loc65_12.2: <bound method> = bound_method %a.ref, %specific_impl_fn.loc65_12.1
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %RightShiftWith.WithSelf.Op.call: init @TestGenericOp.%T.as_type.loc63_41.1 (%T.as_type.29a) to %.loc63_53.1 = call %bound_method.loc65_12.2(%a.ref, %b.ref)
// CHECK:STDOUT:     return %RightShiftWith.WithSelf.Op.call to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @TestGenericAssign(%T.loc69_23.2: %RightShiftAssign.type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %RightShiftAssignWith.type.loc71_6.2: type = facet_type <@RightShiftAssignWith, @RightShiftAssignWith(%T.as_type.loc69_52.1)> [symbolic = %RightShiftAssignWith.type.loc71_6.2 (constants.%RightShiftAssignWith.type.f6b74e.2)]
// CHECK:STDOUT:   %require_complete.loc71: <witness> = require_complete_type %RightShiftAssignWith.type.loc71_6.2 [symbolic = %require_complete.loc71 (constants.%require_complete.c7ed6c.2)]
// CHECK:STDOUT:   %RightShiftAssignWith.assoc_type: type = assoc_entity_type @RightShiftAssignWith, @RightShiftAssignWith(%T.as_type.loc69_52.1) [symbolic = %RightShiftAssignWith.assoc_type (constants.%RightShiftAssignWith.assoc_type.8c4ae6.2)]
// CHECK:STDOUT:   %assoc0: @TestGenericAssign.%RightShiftAssignWith.assoc_type (%RightShiftAssignWith.assoc_type.8c4ae6.2) = assoc_entity element0, imports.%Core.Op.a94 [symbolic = %assoc0 (constants.%assoc0.17a19f.2)]
// CHECK:STDOUT:   %RightShiftAssignWith.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc69_23.1, @RightShiftAssignWith, @RightShiftAssignWith(%T.as_type.loc69_52.1) [symbolic = %RightShiftAssignWith.lookup_impl_witness (constants.%RightShiftAssignWith.lookup_impl_witness)]
// CHECK:STDOUT:   %RightShiftAssignWith.facet: @TestGenericAssign.%RightShiftAssignWith.type.loc71_6.2 (%RightShiftAssignWith.type.f6b74e.2) = facet_value %T.as_type.loc69_52.1, (%RightShiftAssignWith.lookup_impl_witness) [symbolic = %RightShiftAssignWith.facet (constants.%RightShiftAssignWith.facet.5db)]
// CHECK:STDOUT:   %RightShiftAssignWith.WithSelf.Op.type: type = fn_type @RightShiftAssignWith.WithSelf.Op, @RightShiftAssignWith.WithSelf(%T.as_type.loc69_52.1, %RightShiftAssignWith.facet) [symbolic = %RightShiftAssignWith.WithSelf.Op.type (constants.%RightShiftAssignWith.WithSelf.Op.type.f43)]
// CHECK:STDOUT:   %.loc71_6.2: type = fn_type_with_self_type %RightShiftAssignWith.WithSelf.Op.type, %RightShiftAssignWith.facet [symbolic = %.loc71_6.2 (constants.%.149)]
// CHECK:STDOUT:   %impl.elem0.loc71_6.2: @TestGenericAssign.%.loc71_6.2 (%.149) = impl_witness_access %RightShiftAssignWith.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc71_6.2 (constants.%impl.elem0.343)]
// CHECK:STDOUT:   %specific_impl_fn.loc71_6.2: <specific function> = specific_impl_function %impl.elem0.loc71_6.2, @RightShiftAssignWith.WithSelf.Op(%T.as_type.loc69_52.1, %RightShiftAssignWith.facet) [symbolic = %specific_impl_fn.loc71_6.2 (constants.%specific_impl_fn.c51)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: @TestGenericAssign.%ptr.loc69_52.1 (%ptr.475), %b.param: @TestGenericAssign.%T.as_type.loc69_52.1 (%T.as_type.a47)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %a.ref: @TestGenericAssign.%ptr.loc69_52.1 (%ptr.475) = name_ref a, %a
// CHECK:STDOUT:     %.loc71_3: ref @TestGenericAssign.%T.as_type.loc69_52.1 (%T.as_type.a47) = deref %a.ref
// CHECK:STDOUT:     %b.ref: @TestGenericAssign.%T.as_type.loc69_52.1 (%T.as_type.a47) = name_ref b, %b
// CHECK:STDOUT:     %RightShiftAssignWith.type.loc71_6.1: type = facet_type <@RightShiftAssignWith, @RightShiftAssignWith(constants.%T.as_type.a47)> [symbolic = %RightShiftAssignWith.type.loc71_6.2 (constants.%RightShiftAssignWith.type.f6b74e.2)]
// CHECK:STDOUT:     %.loc71_6.1: @TestGenericAssign.%RightShiftAssignWith.assoc_type (%RightShiftAssignWith.assoc_type.8c4ae6.2) = specific_constant imports.%Core.import_ref.dcf, @RightShiftAssignWith.WithSelf(constants.%T.as_type.a47, constants.%Self.281) [symbolic = %assoc0 (constants.%assoc0.17a19f.2)]
// CHECK:STDOUT:     %Op.ref: @TestGenericAssign.%RightShiftAssignWith.assoc_type (%RightShiftAssignWith.assoc_type.8c4ae6.2) = name_ref Op, %.loc71_6.1 [symbolic = %assoc0 (constants.%assoc0.17a19f.2)]
// CHECK:STDOUT:     %impl.elem0.loc71_6.1: @TestGenericAssign.%.loc71_6.2 (%.149) = impl_witness_access constants.%RightShiftAssignWith.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc71_6.2 (constants.%impl.elem0.343)]
// CHECK:STDOUT:     %bound_method.loc71_6.1: <bound method> = bound_method %.loc71_3, %impl.elem0.loc71_6.1
// CHECK:STDOUT:     %specific_impl_fn.loc71_6.1: <specific function> = specific_impl_function %impl.elem0.loc71_6.1, @RightShiftAssignWith.WithSelf.Op(constants.%T.as_type.a47, constants.%RightShiftAssignWith.facet.5db) [symbolic = %specific_impl_fn.loc71_6.2 (constants.%specific_impl_fn.c51)]
// CHECK:STDOUT:     %bound_method.loc71_6.2: <bound method> = bound_method %.loc71_3, %specific_impl_fn.loc71_6.1
// CHECK:STDOUT:     %RightShiftAssignWith.WithSelf.Op.call: init %empty_tuple.type = call %bound_method.loc71_6.2(%.loc71_3, %b.ref)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericOp(constants.%T.eb3) {
// CHECK:STDOUT:   %T.patt.loc63_19.2 => constants.%T.patt.45c
// CHECK:STDOUT:   %T.loc63_19.1 => constants.%T.eb3
// CHECK:STDOUT:   %T.as_type.loc63_41.1 => constants.%T.as_type.29a
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.543
// CHECK:STDOUT:   %a.param_patt.loc63_39.2 => constants.%a.param_patt.e20
// CHECK:STDOUT:   %a.patt.loc63_39.2 => constants.%a.patt.80c
// CHECK:STDOUT:   %b.param_patt.loc63_45.2 => constants.%b.param_patt.c9e
// CHECK:STDOUT:   %b.patt.loc63_45.2 => constants.%b.patt.880
// CHECK:STDOUT:   %.loc63_53.2 => constants.%.5fa
// CHECK:STDOUT:   %return.param_patt.loc63_53.2 => constants.%return.param_patt.46a
// CHECK:STDOUT:   %return.patt.loc63_50.2 => constants.%return.patt.2ba
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericAssign(constants.%T.7d1) {
// CHECK:STDOUT:   %T.patt.loc69_23.2 => constants.%T.patt.a60
// CHECK:STDOUT:   %T.loc69_23.1 => constants.%T.7d1
// CHECK:STDOUT:   %T.as_type.loc69_52.1 => constants.%T.as_type.a47
// CHECK:STDOUT:   %ptr.loc69_52.1 => constants.%ptr.475
// CHECK:STDOUT:   %pattern_type.loc69_49 => constants.%pattern_type.9f1
// CHECK:STDOUT:   %a.param_patt.loc69_49.2 => constants.%a.param_patt.a04
// CHECK:STDOUT:   %a.patt.loc69_49.2 => constants.%a.patt.a74
// CHECK:STDOUT:   %pattern_type.loc69_56 => constants.%pattern_type.706
// CHECK:STDOUT:   %b.param_patt.loc69_56.2 => constants.%b.param_patt.917
// CHECK:STDOUT:   %b.patt.loc69_56.2 => constants.%b.patt.3f1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericOp(constants.%RightShift.facet.43f) {
// CHECK:STDOUT:   %T.patt.loc63_19.2 => constants.%T.patt.45c
// CHECK:STDOUT:   %T.loc63_19.1 => constants.%RightShift.facet.43f
// CHECK:STDOUT:   %T.as_type.loc63_41.1 => constants.%C
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.4a7
// CHECK:STDOUT:   %a.param_patt.loc63_39.2 => constants.%a.param_patt.2a5
// CHECK:STDOUT:   %a.patt.loc63_39.2 => constants.%a.patt.a30
// CHECK:STDOUT:   %b.param_patt.loc63_45.2 => constants.%b.param_patt.45f
// CHECK:STDOUT:   %b.patt.loc63_45.2 => constants.%b.patt.562
// CHECK:STDOUT:   %.loc63_53.2 => constants.%.79c
// CHECK:STDOUT:   %return.param_patt.loc63_53.2 => constants.%return.param_patt.415
// CHECK:STDOUT:   %return.patt.loc63_50.2 => constants.%return.patt.340
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc63 => constants.%complete_type.357
// CHECK:STDOUT:   %RightShiftWith.type.loc65_12.2 => constants.%RightShiftWith.type.a80
// CHECK:STDOUT:   %require_complete.loc65 => constants.%complete_type.74c
// CHECK:STDOUT:   %RightShiftWith.assoc_type => constants.%RightShiftWith.assoc_type.a32
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.7aa
// CHECK:STDOUT:   %RightShiftWith.lookup_impl_witness => constants.%RightShiftWith.impl_witness.820
// CHECK:STDOUT:   %RightShiftWith.facet => constants.%RightShiftWith.facet.4d9
// CHECK:STDOUT:   %RightShiftWith.WithSelf.Op.type => constants.%RightShiftWith.WithSelf.Op.type.080
// CHECK:STDOUT:   %.loc65_12.2 => constants.%.a69
// CHECK:STDOUT:   %impl.elem1.loc65_12.2 => constants.%C.as.RightShiftWith.impl.Op
// CHECK:STDOUT:   %specific_impl_fn.loc65_12.2 => constants.%C.as.RightShiftWith.impl.Op
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericAssign(constants.%RightShiftAssign.facet.ed3) {
// CHECK:STDOUT:   %T.patt.loc69_23.2 => constants.%T.patt.a60
// CHECK:STDOUT:   %T.loc69_23.1 => constants.%RightShiftAssign.facet.ed3
// CHECK:STDOUT:   %T.as_type.loc69_52.1 => constants.%C
// CHECK:STDOUT:   %ptr.loc69_52.1 => constants.%ptr.00e
// CHECK:STDOUT:   %pattern_type.loc69_49 => constants.%pattern_type.842
// CHECK:STDOUT:   %a.param_patt.loc69_49.2 => constants.%a.param_patt.4fa
// CHECK:STDOUT:   %a.patt.loc69_49.2 => constants.%a.patt.eba
// CHECK:STDOUT:   %pattern_type.loc69_56 => constants.%pattern_type.4a7
// CHECK:STDOUT:   %b.param_patt.loc69_56.2 => constants.%b.param_patt.45f
// CHECK:STDOUT:   %b.patt.loc69_56.2 => constants.%b.patt.562
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc69_49 => constants.%complete_type.a56
// CHECK:STDOUT:   %require_complete.loc69_56 => constants.%complete_type.357
// CHECK:STDOUT:   %RightShiftAssignWith.type.loc71_6.2 => constants.%RightShiftAssignWith.type.12a
// CHECK:STDOUT:   %require_complete.loc71 => constants.%complete_type.ab8
// CHECK:STDOUT:   %RightShiftAssignWith.assoc_type => constants.%RightShiftAssignWith.assoc_type.407
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.fb6
// CHECK:STDOUT:   %RightShiftAssignWith.lookup_impl_witness => constants.%RightShiftAssignWith.impl_witness.29b
// CHECK:STDOUT:   %RightShiftAssignWith.facet => constants.%RightShiftAssignWith.facet.49e
// CHECK:STDOUT:   %RightShiftAssignWith.WithSelf.Op.type => constants.%RightShiftAssignWith.WithSelf.Op.type.020
// CHECK:STDOUT:   %.loc71_6.2 => constants.%.a27
// CHECK:STDOUT:   %impl.elem0.loc71_6.2 => constants.%C.as.RightShiftAssignWith.impl.Op
// CHECK:STDOUT:   %specific_impl_fn.loc71_6.2 => constants.%C.as.RightShiftAssignWith.impl.Op
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericOp(constants.%RightShift.facet.c31) {
// CHECK:STDOUT:   %T.patt.loc63_19.2 => constants.%T.patt.45c
// CHECK:STDOUT:   %T.loc63_19.1 => constants.%RightShift.facet.c31
// CHECK:STDOUT:   %T.as_type.loc63_41.1 => constants.%D
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.331
// CHECK:STDOUT:   %a.param_patt.loc63_39.2 => constants.%a.param_patt.d0e
// CHECK:STDOUT:   %a.patt.loc63_39.2 => constants.%a.patt.ec5
// CHECK:STDOUT:   %b.param_patt.loc63_45.2 => constants.%b.param_patt.110
// CHECK:STDOUT:   %b.patt.loc63_45.2 => constants.%b.patt.14c
// CHECK:STDOUT:   %.loc63_53.2 => constants.%.84d
// CHECK:STDOUT:   %return.param_patt.loc63_53.2 => constants.%return.param_patt.835
// CHECK:STDOUT:   %return.patt.loc63_50.2 => constants.%return.patt.5ef
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc63 => constants.%complete_type.357
// CHECK:STDOUT:   %RightShiftWith.type.loc65_12.2 => constants.%RightShiftWith.type.822
// CHECK:STDOUT:   %require_complete.loc65 => constants.%complete_type.7e9
// CHECK:STDOUT:   %RightShiftWith.assoc_type => constants.%RightShiftWith.assoc_type.080
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.7a2
// CHECK:STDOUT:   %RightShiftWith.lookup_impl_witness => constants.%RightShiftWith.impl_witness.69b
// CHECK:STDOUT:   %RightShiftWith.facet => constants.%RightShiftWith.facet.f99
// CHECK:STDOUT:   %RightShiftWith.WithSelf.Op.type => constants.%RightShiftWith.WithSelf.Op.type.402
// CHECK:STDOUT:   %.loc65_12.2 => constants.%.977
// CHECK:STDOUT:   %impl.elem1.loc65_12.2 => constants.%D.as.RightShiftWith.impl.Op
// CHECK:STDOUT:   %specific_impl_fn.loc65_12.2 => constants.%D.as.RightShiftWith.impl.Op
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericAssign(constants.%RightShiftAssign.facet.7ab) {
// CHECK:STDOUT:   %T.patt.loc69_23.2 => constants.%T.patt.a60
// CHECK:STDOUT:   %T.loc69_23.1 => constants.%RightShiftAssign.facet.7ab
// CHECK:STDOUT:   %T.as_type.loc69_52.1 => constants.%D
// CHECK:STDOUT:   %ptr.loc69_52.1 => constants.%ptr.4a5
// CHECK:STDOUT:   %pattern_type.loc69_49 => constants.%pattern_type.ceb
// CHECK:STDOUT:   %a.param_patt.loc69_49.2 => constants.%a.param_patt.609
// CHECK:STDOUT:   %a.patt.loc69_49.2 => constants.%a.patt.fac
// CHECK:STDOUT:   %pattern_type.loc69_56 => constants.%pattern_type.331
// CHECK:STDOUT:   %b.param_patt.loc69_56.2 => constants.%b.param_patt.110
// CHECK:STDOUT:   %b.patt.loc69_56.2 => constants.%b.patt.14c
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc69_49 => constants.%complete_type.320
// CHECK:STDOUT:   %require_complete.loc69_56 => constants.%complete_type.357
// CHECK:STDOUT:   %RightShiftAssignWith.type.loc71_6.2 => constants.%RightShiftAssignWith.type.adc
// CHECK:STDOUT:   %require_complete.loc71 => constants.%complete_type.c3e
// CHECK:STDOUT:   %RightShiftAssignWith.assoc_type => constants.%RightShiftAssignWith.assoc_type.845
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.a30
// CHECK:STDOUT:   %RightShiftAssignWith.lookup_impl_witness => constants.%RightShiftAssignWith.impl_witness.231
// CHECK:STDOUT:   %RightShiftAssignWith.facet => constants.%RightShiftAssignWith.facet.93b
// CHECK:STDOUT:   %RightShiftAssignWith.WithSelf.Op.type => constants.%RightShiftAssignWith.WithSelf.Op.type.039
// CHECK:STDOUT:   %.loc71_6.2 => constants.%.ca58
// CHECK:STDOUT:   %impl.elem0.loc71_6.2 => constants.%D.as.RightShiftAssignWith.impl.Op
// CHECK:STDOUT:   %specific_impl_fn.loc71_6.2 => constants.%D.as.RightShiftAssignWith.impl.Op
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericOp(constants.%RightShift.facet.ecc) {
// CHECK:STDOUT:   %T.patt.loc63_19.2 => constants.%T.patt.45c
// CHECK:STDOUT:   %T.loc63_19.1 => constants.%RightShift.facet.ecc
// CHECK:STDOUT:   %T.as_type.loc63_41.1 => constants.%i32
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.d94
// CHECK:STDOUT:   %a.param_patt.loc63_39.2 => constants.%a.param_patt.076
// CHECK:STDOUT:   %a.patt.loc63_39.2 => constants.%a.patt.96f
// CHECK:STDOUT:   %b.param_patt.loc63_45.2 => constants.%b.param_patt.1a2
// CHECK:STDOUT:   %b.patt.loc63_45.2 => constants.%b.patt.3ca
// CHECK:STDOUT:   %.loc63_53.2 => constants.%.0b3
// CHECK:STDOUT:   %return.param_patt.loc63_53.2 => constants.%return.param_patt.299
// CHECK:STDOUT:   %return.patt.loc63_50.2 => constants.%return.patt.6fa
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc63 => constants.%complete_type.f8a
// CHECK:STDOUT:   %RightShiftWith.type.loc65_12.2 => constants.%RightShiftWith.type.97e
// CHECK:STDOUT:   %require_complete.loc65 => constants.%complete_type.749
// CHECK:STDOUT:   %RightShiftWith.assoc_type => constants.%RightShiftWith.assoc_type.415
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.b09
// CHECK:STDOUT:   %RightShiftWith.lookup_impl_witness => constants.%RightShiftWith.impl_witness.cb5
// CHECK:STDOUT:   %RightShiftWith.facet => constants.%RightShiftWith.facet.8ec
// CHECK:STDOUT:   %RightShiftWith.WithSelf.Op.type => constants.%RightShiftWith.WithSelf.Op.type.38d
// CHECK:STDOUT:   %.loc65_12.2 => constants.%.f92
// CHECK:STDOUT:   %impl.elem1.loc65_12.2 => constants.%Int.as.RightShiftWith.impl.Op.249
// CHECK:STDOUT:   %specific_impl_fn.loc65_12.2 => constants.%Int.as.RightShiftWith.impl.Op.specific_fn.955
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericAssign(constants.%RightShiftAssign.facet.77f) {
// CHECK:STDOUT:   %T.patt.loc69_23.2 => constants.%T.patt.a60
// CHECK:STDOUT:   %T.loc69_23.1 => constants.%RightShiftAssign.facet.77f
// CHECK:STDOUT:   %T.as_type.loc69_52.1 => constants.%i32
// CHECK:STDOUT:   %ptr.loc69_52.1 => constants.%ptr.a17
// CHECK:STDOUT:   %pattern_type.loc69_49 => constants.%pattern_type.7dc
// CHECK:STDOUT:   %a.param_patt.loc69_49.2 => constants.%a.param_patt.977
// CHECK:STDOUT:   %a.patt.loc69_49.2 => constants.%a.patt.b70
// CHECK:STDOUT:   %pattern_type.loc69_56 => constants.%pattern_type.d94
// CHECK:STDOUT:   %b.param_patt.loc69_56.2 => constants.%b.param_patt.1a2
// CHECK:STDOUT:   %b.patt.loc69_56.2 => constants.%b.patt.3ca
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc69_49 => constants.%complete_type.1b1
// CHECK:STDOUT:   %require_complete.loc69_56 => constants.%complete_type.f8a
// CHECK:STDOUT:   %RightShiftAssignWith.type.loc71_6.2 => constants.%RightShiftAssignWith.type.ee2
// CHECK:STDOUT:   %require_complete.loc71 => constants.%complete_type.19b
// CHECK:STDOUT:   %RightShiftAssignWith.assoc_type => constants.%RightShiftAssignWith.assoc_type.0da
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.134
// CHECK:STDOUT:   %RightShiftAssignWith.lookup_impl_witness => constants.%RightShiftAssignWith.impl_witness.a2f
// CHECK:STDOUT:   %RightShiftAssignWith.facet => constants.%RightShiftAssignWith.facet.026
// CHECK:STDOUT:   %RightShiftAssignWith.WithSelf.Op.type => constants.%RightShiftAssignWith.WithSelf.Op.type.240
// CHECK:STDOUT:   %.loc71_6.2 => constants.%.e67
// CHECK:STDOUT:   %impl.elem0.loc71_6.2 => constants.%Int.as.RightShiftAssignWith.impl.Op.d9734f.2
// CHECK:STDOUT:   %specific_impl_fn.loc71_6.2 => constants.%Int.as.RightShiftAssignWith.impl.Op.specific_fn.413f58.1
// CHECK:STDOUT: }
// CHECK:STDOUT:
