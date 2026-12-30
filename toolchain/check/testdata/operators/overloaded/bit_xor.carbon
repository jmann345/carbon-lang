// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/operators/overloaded/bit_xor.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/operators/overloaded/bit_xor.carbon

// This file was generated from binary_op.carbon.tmpl. Run make_tests.sh to regenerate.

package User;

class C {};

impl C as Core.BitXorWith(C) where .Result = C {
  fn Op(unused self: C, unused other: C) -> C {
    return {};
  }
}
impl C as Core.BitXorAssignWith(C) {
  fn Op(unused ref self: C, unused other: C) {}
}

fn TestOp(a: C, b: C) -> C {
  //@dump-sem-ir-begin
  return a ^ b;
  //@dump-sem-ir-end
}

fn TestAssign(a: C*, b: C) {
  //@dump-sem-ir-begin
  *a ^= b;
  //@dump-sem-ir-end
}

class D {};

impl D as Core.BitXor {
  fn Op(unused self: D, unused other: D) -> D {
    return {};
  }
}
impl D as Core.BitXorAssign {
  fn Op(unused ref self: D, unused other: D) {}
}

fn TestNamedConstraintOp(a: D, b: D) -> D {
  //@dump-sem-ir-begin
  return a ^ b;
  //@dump-sem-ir-end
}

fn TestNamedConstraintAssign(a: D*, b: D) {
  //@dump-sem-ir-begin
  *a ^= b;
  //@dump-sem-ir-end
}

fn TestGenericOp[T: Core.BitXor](a: T, b: T) -> T {
  //@dump-sem-ir-begin
  return a ^ b;
  //@dump-sem-ir-end
}

fn TestGenericAssign[T: Core.BitXorAssign](a: T*, b: T) {
  //@dump-sem-ir-begin
  *a ^= b;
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

// CHECK:STDOUT: --- bit_xor.carbon = $bit_xor
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type.357: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Other: type = symbolic_binding Other, 0 [symbolic]
// CHECK:STDOUT:   %BitXorWith.type.eb7: type = facet_type <@BitXorWith, @BitXorWith(%Other)> [symbolic]
// CHECK:STDOUT:   %Self.3aa: %BitXorWith.type.eb7 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %BitXorWith.assoc_type.464: type = assoc_entity_type @BitXorWith, @BitXorWith(%Other) [symbolic]
// CHECK:STDOUT:   %assoc1.b93: %BitXorWith.assoc_type.464 = assoc_entity element1, imports.%Core.Op.5cc [symbolic]
// CHECK:STDOUT:   %BitXorWith.WithSelf.Op.type.0fe: type = fn_type @BitXorWith.WithSelf.Op, @BitXorWith.WithSelf(%Other, %Self.3aa) [symbolic]
// CHECK:STDOUT:   %BitXorWith.WithSelf.Op.110: %BitXorWith.WithSelf.Op.type.0fe = struct_value () [symbolic]
// CHECK:STDOUT:   %BitXorWith.type.e5b: type = facet_type <@BitXorWith, @BitXorWith(%C)> [concrete]
// CHECK:STDOUT:   %BitXorWith.assoc_type.2ce: type = assoc_entity_type @BitXorWith, @BitXorWith(%C) [concrete]
// CHECK:STDOUT:   %assoc1.378: %BitXorWith.assoc_type.2ce = assoc_entity element1, imports.%Core.Op.5cc [concrete]
// CHECK:STDOUT:   %BitXorWith.impl_witness.380: <witness> = impl_witness @C.as.BitXorWith.impl.%BitXorWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.4a7: type = pattern_type %C [concrete]
// CHECK:STDOUT:   %.79c: Core.Form = init_form %C [concrete]
// CHECK:STDOUT:   %return.param_patt.415: %pattern_type.4a7 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.340: %pattern_type.4a7 = return_slot_pattern %return.param_patt.415, %C [concrete]
// CHECK:STDOUT:   %C.as.BitXorWith.impl.Op.type: type = fn_type @C.as.BitXorWith.impl.Op [concrete]
// CHECK:STDOUT:   %C.as.BitXorWith.impl.Op: %C.as.BitXorWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %BitXorWith.facet.48e: %BitXorWith.type.e5b = facet_value %C, (%BitXorWith.impl_witness.380) [concrete]
// CHECK:STDOUT:   %BitXorWith.WithSelf.Op.type.a8e: type = fn_type @BitXorWith.WithSelf.Op, @BitXorWith.WithSelf(%C, %BitXorWith.facet.48e) [concrete]
// CHECK:STDOUT:   %BitXorAssignWith.type.eda: type = facet_type <@BitXorAssignWith, @BitXorAssignWith(%Other)> [symbolic]
// CHECK:STDOUT:   %Self.cc2: %BitXorAssignWith.type.eda = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %BitXorAssignWith.assoc_type.211: type = assoc_entity_type @BitXorAssignWith, @BitXorAssignWith(%Other) [symbolic]
// CHECK:STDOUT:   %assoc0.129: %BitXorAssignWith.assoc_type.211 = assoc_entity element0, imports.%Core.Op.8d9 [symbolic]
// CHECK:STDOUT:   %BitXorAssignWith.WithSelf.Op.type.fa2: type = fn_type @BitXorAssignWith.WithSelf.Op, @BitXorAssignWith.WithSelf(%Other, %Self.cc2) [symbolic]
// CHECK:STDOUT:   %BitXorAssignWith.WithSelf.Op.8bb: %BitXorAssignWith.WithSelf.Op.type.fa2 = struct_value () [symbolic]
// CHECK:STDOUT:   %BitXorAssignWith.type.01b: type = facet_type <@BitXorAssignWith, @BitXorAssignWith(%C)> [concrete]
// CHECK:STDOUT:   %BitXorAssignWith.impl_witness.430: <witness> = impl_witness @C.as.BitXorAssignWith.impl.%BitXorAssignWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %BitXorAssignWith.assoc_type.ec9: type = assoc_entity_type @BitXorAssignWith, @BitXorAssignWith(%C) [concrete]
// CHECK:STDOUT:   %assoc0.e6b: %BitXorAssignWith.assoc_type.ec9 = assoc_entity element0, imports.%Core.Op.8d9 [concrete]
// CHECK:STDOUT:   %C.as.BitXorAssignWith.impl.Op.type: type = fn_type @C.as.BitXorAssignWith.impl.Op [concrete]
// CHECK:STDOUT:   %C.as.BitXorAssignWith.impl.Op: %C.as.BitXorAssignWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %BitXorAssignWith.facet.801: %BitXorAssignWith.type.01b = facet_value %C, (%BitXorAssignWith.impl_witness.430) [concrete]
// CHECK:STDOUT:   %BitXorAssignWith.WithSelf.Op.type.404: type = fn_type @BitXorAssignWith.WithSelf.Op, @BitXorAssignWith.WithSelf(%C, %BitXorAssignWith.facet.801) [concrete]
// CHECK:STDOUT:   %a.param_patt.2a5: %pattern_type.4a7 = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.a30: %pattern_type.4a7 = wrapper_binding_pattern a, %a.param_patt.2a5 [concrete]
// CHECK:STDOUT:   %b.param_patt.45f: %pattern_type.4a7 = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.562: %pattern_type.4a7 = wrapper_binding_pattern b, %b.param_patt.45f [concrete]
// CHECK:STDOUT:   %.75d: type = fn_type_with_self_type %BitXorWith.WithSelf.Op.type.a8e, %BitXorWith.facet.48e [concrete]
// CHECK:STDOUT:   %ptr.00e: type = ptr_type %C [concrete]
// CHECK:STDOUT:   %pattern_type.842: type = pattern_type %ptr.00e [concrete]
// CHECK:STDOUT:   %a.param_patt.4fa: %pattern_type.842 = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.eba: %pattern_type.842 = wrapper_binding_pattern a, %a.param_patt.4fa [concrete]
// CHECK:STDOUT:   %.132: type = fn_type_with_self_type %BitXorAssignWith.WithSelf.Op.type.404, %BitXorAssignWith.facet.801 [concrete]
// CHECK:STDOUT:   %D: type = class_type @D [concrete]
// CHECK:STDOUT:   %BitXor.type: type = facet_type <@BitXor> [concrete]
// CHECK:STDOUT:   %BitXorWith.impl_witness.c27: <witness> = impl_witness @D.as.BitXorWith.impl.%BitXorWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.331: type = pattern_type %D [concrete]
// CHECK:STDOUT:   %.84d: Core.Form = init_form %D [concrete]
// CHECK:STDOUT:   %return.param_patt.835: %pattern_type.331 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.5ef: %pattern_type.331 = return_slot_pattern %return.param_patt.835, %D [concrete]
// CHECK:STDOUT:   %D.as.BitXorWith.impl.Op.type: type = fn_type @D.as.BitXorWith.impl.Op [concrete]
// CHECK:STDOUT:   %D.as.BitXorWith.impl.Op: %D.as.BitXorWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %BitXorWith.type.63e: type = facet_type <@BitXorWith, @BitXorWith(%D)> [concrete]
// CHECK:STDOUT:   %BitXorWith.facet.2f0: %BitXorWith.type.63e = facet_value %D, (%BitXorWith.impl_witness.c27) [concrete]
// CHECK:STDOUT:   %BitXorWith.assoc_type.a37: type = assoc_entity_type @BitXorWith, @BitXorWith(%D) [concrete]
// CHECK:STDOUT:   %assoc1.c41: %BitXorWith.assoc_type.a37 = assoc_entity element1, imports.%Core.Op.5cc [concrete]
// CHECK:STDOUT:   %BitXorWith.WithSelf.Op.type.91e: type = fn_type @BitXorWith.WithSelf.Op, @BitXorWith.WithSelf(%D, %BitXorWith.facet.2f0) [concrete]
// CHECK:STDOUT:   %BitXorAssign.type: type = facet_type <@BitXorAssign> [concrete]
// CHECK:STDOUT:   %BitXorAssignWith.impl_witness.9f8: <witness> = impl_witness @D.as.BitXorAssignWith.impl.%BitXorAssignWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %D.as.BitXorAssignWith.impl.Op.type: type = fn_type @D.as.BitXorAssignWith.impl.Op [concrete]
// CHECK:STDOUT:   %D.as.BitXorAssignWith.impl.Op: %D.as.BitXorAssignWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %BitXorAssignWith.type.9e3: type = facet_type <@BitXorAssignWith, @BitXorAssignWith(%D)> [concrete]
// CHECK:STDOUT:   %BitXorAssignWith.facet.be4: %BitXorAssignWith.type.9e3 = facet_value %D, (%BitXorAssignWith.impl_witness.9f8) [concrete]
// CHECK:STDOUT:   %BitXorAssignWith.assoc_type.545: type = assoc_entity_type @BitXorAssignWith, @BitXorAssignWith(%D) [concrete]
// CHECK:STDOUT:   %assoc0.f56: %BitXorAssignWith.assoc_type.545 = assoc_entity element0, imports.%Core.Op.8d9 [concrete]
// CHECK:STDOUT:   %BitXorAssignWith.WithSelf.Op.type.ecc: type = fn_type @BitXorAssignWith.WithSelf.Op, @BitXorAssignWith.WithSelf(%D, %BitXorAssignWith.facet.be4) [concrete]
// CHECK:STDOUT:   %a.param_patt.d0e: %pattern_type.331 = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.ec5: %pattern_type.331 = wrapper_binding_pattern a, %a.param_patt.d0e [concrete]
// CHECK:STDOUT:   %b.param_patt.110: %pattern_type.331 = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.14c: %pattern_type.331 = wrapper_binding_pattern b, %b.param_patt.110 [concrete]
// CHECK:STDOUT:   %.6b8: type = fn_type_with_self_type %BitXorWith.WithSelf.Op.type.91e, %BitXorWith.facet.2f0 [concrete]
// CHECK:STDOUT:   %ptr.4a5: type = ptr_type %D [concrete]
// CHECK:STDOUT:   %pattern_type.ceb: type = pattern_type %ptr.4a5 [concrete]
// CHECK:STDOUT:   %a.param_patt.609: %pattern_type.ceb = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.fac: %pattern_type.ceb = wrapper_binding_pattern a, %a.param_patt.609 [concrete]
// CHECK:STDOUT:   %.ae5: type = fn_type_with_self_type %BitXorAssignWith.WithSelf.Op.type.ecc, %BitXorAssignWith.facet.be4 [concrete]
// CHECK:STDOUT:   %pattern_type.b9c: type = pattern_type %BitXor.type [concrete]
// CHECK:STDOUT:   %T.patt.896: %pattern_type.b9c = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.856: %BitXor.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.92a: type = facet_access_type %T.856 [symbolic]
// CHECK:STDOUT:   %pattern_type.c67: type = pattern_type %T.as_type.92a [symbolic]
// CHECK:STDOUT:   %a.param_patt.cb1: %pattern_type.c67 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %a.patt.600: %pattern_type.c67 = wrapper_binding_pattern a, %a.param_patt.cb1 [symbolic]
// CHECK:STDOUT:   %b.param_patt.997: %pattern_type.c67 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %b.patt.509: %pattern_type.c67 = wrapper_binding_pattern b, %b.param_patt.997 [symbolic]
// CHECK:STDOUT:   %.ede: Core.Form = init_form %T.as_type.92a [symbolic]
// CHECK:STDOUT:   %return.param_patt.927: %pattern_type.c67 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.57c: %pattern_type.c67 = return_slot_pattern %return.param_patt.927, %T.as_type.92a [symbolic]
// CHECK:STDOUT:   %BitXorWith.type.38b675.2: type = facet_type <@BitXorWith, @BitXorWith(%T.as_type.92a)> [symbolic]
// CHECK:STDOUT:   %BitXorWith.assoc_type.3674fe.2: type = assoc_entity_type @BitXorWith, @BitXorWith(%T.as_type.92a) [symbolic]
// CHECK:STDOUT:   %assoc1.3cc24b.2: %BitXorWith.assoc_type.3674fe.2 = assoc_entity element1, imports.%Core.Op.5cc [symbolic]
// CHECK:STDOUT:   %require_complete.3a9af5.2: <witness> = require_complete_type %BitXorWith.type.38b675.2 [symbolic]
// CHECK:STDOUT:   %BitXorWith.lookup_impl_witness.7c2: <witness> = lookup_impl_witness %T.856, @BitXorWith, @BitXorWith(%T.as_type.92a) [symbolic]
// CHECK:STDOUT:   %BitXorWith.facet.351: %BitXorWith.type.38b675.2 = facet_value %T.as_type.92a, (%BitXorWith.lookup_impl_witness.7c2) [symbolic]
// CHECK:STDOUT:   %BitXorWith.WithSelf.Op.type.602: type = fn_type @BitXorWith.WithSelf.Op, @BitXorWith.WithSelf(%T.as_type.92a, %BitXorWith.facet.351) [symbolic]
// CHECK:STDOUT:   %.43d: type = fn_type_with_self_type %BitXorWith.WithSelf.Op.type.602, %BitXorWith.facet.351 [symbolic]
// CHECK:STDOUT:   %impl.elem1.4dc: %.43d = impl_witness_access %BitXorWith.lookup_impl_witness.7c2, element1 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.a83: <specific function> = specific_impl_function %impl.elem1.4dc, @BitXorWith.WithSelf.Op(%T.as_type.92a, %BitXorWith.facet.351) [symbolic]
// CHECK:STDOUT:   %pattern_type.a84: type = pattern_type %BitXorAssign.type [concrete]
// CHECK:STDOUT:   %T.patt.d0e4: %pattern_type.a84 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.892: %BitXorAssign.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.fd1: type = facet_access_type %T.892 [symbolic]
// CHECK:STDOUT:   %ptr.19c: type = ptr_type %T.as_type.fd1 [symbolic]
// CHECK:STDOUT:   %pattern_type.60c: type = pattern_type %ptr.19c [symbolic]
// CHECK:STDOUT:   %a.param_patt.e35: %pattern_type.60c = value_param_pattern [symbolic]
// CHECK:STDOUT:   %a.patt.075: %pattern_type.60c = wrapper_binding_pattern a, %a.param_patt.e35 [symbolic]
// CHECK:STDOUT:   %pattern_type.603: type = pattern_type %T.as_type.fd1 [symbolic]
// CHECK:STDOUT:   %b.param_patt.2e8: %pattern_type.603 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %b.patt.40c: %pattern_type.603 = wrapper_binding_pattern b, %b.param_patt.2e8 [symbolic]
// CHECK:STDOUT:   %BitXorAssignWith.type.cc6bf1.2: type = facet_type <@BitXorAssignWith, @BitXorAssignWith(%T.as_type.fd1)> [symbolic]
// CHECK:STDOUT:   %BitXorAssignWith.assoc_type.4a99e9.2: type = assoc_entity_type @BitXorAssignWith, @BitXorAssignWith(%T.as_type.fd1) [symbolic]
// CHECK:STDOUT:   %assoc0.31839a.2: %BitXorAssignWith.assoc_type.4a99e9.2 = assoc_entity element0, imports.%Core.Op.8d9 [symbolic]
// CHECK:STDOUT:   %require_complete.06552e.2: <witness> = require_complete_type %BitXorAssignWith.type.cc6bf1.2 [symbolic]
// CHECK:STDOUT:   %BitXorAssignWith.lookup_impl_witness: <witness> = lookup_impl_witness %T.892, @BitXorAssignWith, @BitXorAssignWith(%T.as_type.fd1) [symbolic]
// CHECK:STDOUT:   %BitXorAssignWith.facet.af5: %BitXorAssignWith.type.cc6bf1.2 = facet_value %T.as_type.fd1, (%BitXorAssignWith.lookup_impl_witness) [symbolic]
// CHECK:STDOUT:   %BitXorAssignWith.WithSelf.Op.type.74b: type = fn_type @BitXorAssignWith.WithSelf.Op, @BitXorAssignWith.WithSelf(%T.as_type.fd1, %BitXorAssignWith.facet.af5) [symbolic]
// CHECK:STDOUT:   %.1af: type = fn_type_with_self_type %BitXorAssignWith.WithSelf.Op.type.74b, %BitXorAssignWith.facet.af5 [symbolic]
// CHECK:STDOUT:   %impl.elem0.8ac: %.1af = impl_witness_access %BitXorAssignWith.lookup_impl_witness, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.375: <specific function> = specific_impl_function %impl.elem0.8ac, @BitXorAssignWith.WithSelf.Op(%T.as_type.fd1, %BitXorAssignWith.facet.af5) [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Int.f670f2.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.7dc: type = pattern_type %ptr.a17 [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %BitXor.facet.370: %BitXor.type = facet_value %C, (%BitXorWith.impl_witness.380) [concrete]
// CHECK:STDOUT:   %BitXorAssign.facet.71b: %BitXorAssign.type = facet_value %C, (%BitXorAssignWith.impl_witness.430) [concrete]
// CHECK:STDOUT:   %BitXor.facet.dcc: %BitXor.type = facet_value %D, (%BitXorWith.impl_witness.c27) [concrete]
// CHECK:STDOUT:   %BitXorAssign.facet.7e9: %BitXorAssign.type = facet_value %D, (%BitXorAssignWith.impl_witness.9f8) [concrete]
// CHECK:STDOUT:   %Int.as.BitXorWith.impl.Op.type.869: type = fn_type @Int.as.BitXorWith.impl.Op.1, @Int.as.BitXorWith.impl.2cc(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.BitXorWith.impl.Op.e8e: %Int.as.BitXorWith.impl.Op.type.869 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.7163d0.1: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.f670f2.1)> [symbolic]
// CHECK:STDOUT:   %U.51d: %ImplicitAs.type.7163d0.1 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %BitXorWith.type.db2: type = facet_type <@BitXorWith, @BitXorWith(%i32)> [concrete]
// CHECK:STDOUT:   %BitXorWith.assoc_type.38b: type = assoc_entity_type @BitXorWith, @BitXorWith(%i32) [concrete]
// CHECK:STDOUT:   %assoc1.dfb: %BitXorWith.assoc_type.38b = assoc_entity element1, imports.%Core.Op.5cc [concrete]
// CHECK:STDOUT:   %complete_type.f45: <witness> = complete_type_witness %BitXorWith.type.db2 [concrete]
// CHECK:STDOUT:   %BitXorWith.impl_witness.c9e: <witness> = impl_witness imports.%BitXorWith.impl_witness_table.931, @Int.as.BitXorWith.impl.2cc(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.BitXorWith.impl.Op.type.7d9: type = fn_type @Int.as.BitXorWith.impl.Op.1, @Int.as.BitXorWith.impl.2cc(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.BitXorWith.impl.Op.f1a: %Int.as.BitXorWith.impl.Op.type.7d9 = struct_value () [concrete]
// CHECK:STDOUT:   %BitXor.facet.6aa: %BitXor.type = facet_value %i32, (%BitXorWith.impl_witness.c9e) [concrete]
// CHECK:STDOUT:   %a.param_patt.076: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.96f: %pattern_type.d94 = wrapper_binding_pattern a, %a.param_patt.076 [concrete]
// CHECK:STDOUT:   %b.param_patt.1a2: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.3ca: %pattern_type.d94 = wrapper_binding_pattern b, %b.param_patt.1a2 [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %Int.as.BitXorAssignWith.impl.Op.type.8a75f9.1: type = fn_type @Int.as.BitXorAssignWith.impl.Op.1, @Int.as.BitXorAssignWith.impl(%N, %U.51d) [symbolic]
// CHECK:STDOUT:   %Int.as.BitXorAssignWith.impl.Op.f0b65c.1: %Int.as.BitXorAssignWith.impl.Op.type.8a75f9.1 = struct_value () [symbolic]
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
// CHECK:STDOUT:   %BitXorAssignWith.type.8f2: type = facet_type <@BitXorAssignWith, @BitXorAssignWith(%i32)> [concrete]
// CHECK:STDOUT:   %BitXorAssignWith.impl_witness.e28: <witness> = impl_witness imports.%BitXorAssignWith.impl_witness_table, @Int.as.BitXorAssignWith.impl(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %BitXorAssign.facet.26d: %BitXorAssign.type = facet_value %i32, (%BitXorAssignWith.impl_witness.e28) [concrete]
// CHECK:STDOUT:   %a.param_patt.977: %pattern_type.7dc = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.b70: %pattern_type.7dc = wrapper_binding_pattern a, %a.param_patt.977 [concrete]
// CHECK:STDOUT:   %complete_type.83b: <witness> = complete_type_witness %BitXorWith.type.e5b [concrete]
// CHECK:STDOUT:   %complete_type.a56: <witness> = complete_type_witness %ptr.00e [concrete]
// CHECK:STDOUT:   %complete_type.e6c: <witness> = complete_type_witness %BitXorAssignWith.type.01b [concrete]
// CHECK:STDOUT:   %complete_type.012: <witness> = complete_type_witness %BitXorWith.type.63e [concrete]
// CHECK:STDOUT:   %complete_type.320: <witness> = complete_type_witness %ptr.4a5 [concrete]
// CHECK:STDOUT:   %complete_type.2f8: <witness> = complete_type_witness %BitXorAssignWith.type.9e3 [concrete]
// CHECK:STDOUT:   %BitXorWith.facet.4db: %BitXorWith.type.db2 = facet_value %i32, (%BitXorWith.impl_witness.c9e) [concrete]
// CHECK:STDOUT:   %BitXorWith.WithSelf.Op.type.7d3: type = fn_type @BitXorWith.WithSelf.Op, @BitXorWith.WithSelf(%i32, %BitXorWith.facet.4db) [concrete]
// CHECK:STDOUT:   %.cbb: type = fn_type_with_self_type %BitXorWith.WithSelf.Op.type.7d3, %BitXorWith.facet.4db [concrete]
// CHECK:STDOUT:   %Int.as.BitXorWith.impl.Op.specific_fn.111: <specific function> = specific_function %Int.as.BitXorWith.impl.Op.f1a, @Int.as.BitXorWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT:   %complete_type.1b1: <witness> = complete_type_witness %ptr.a17 [concrete]
// CHECK:STDOUT:   %BitXorAssignWith.assoc_type.874: type = assoc_entity_type @BitXorAssignWith, @BitXorAssignWith(%i32) [concrete]
// CHECK:STDOUT:   %assoc0.09c: %BitXorAssignWith.assoc_type.874 = assoc_entity element0, imports.%Core.Op.8d9 [concrete]
// CHECK:STDOUT:   %complete_type.813: <witness> = complete_type_witness %BitXorAssignWith.type.8f2 [concrete]
// CHECK:STDOUT:   %BitXorAssignWith.facet.884: %BitXorAssignWith.type.8f2 = facet_value %i32, (%BitXorAssignWith.impl_witness.e28) [concrete]
// CHECK:STDOUT:   %BitXorAssignWith.WithSelf.Op.type.131: type = fn_type @BitXorAssignWith.WithSelf.Op, @BitXorAssignWith.WithSelf(%i32, %BitXorAssignWith.facet.884) [concrete]
// CHECK:STDOUT:   %.50c: type = fn_type_with_self_type %BitXorAssignWith.WithSelf.Op.type.131, %BitXorAssignWith.facet.884 [concrete]
// CHECK:STDOUT:   %Int.as.BitXorAssignWith.impl.Op.type.d41327.2: type = fn_type @Int.as.BitXorAssignWith.impl.Op.1, @Int.as.BitXorAssignWith.impl(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %Int.as.BitXorAssignWith.impl.Op.e01ce8.2: %Int.as.BitXorAssignWith.impl.Op.type.d41327.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.BitXorAssignWith.impl.Op.specific_fn.db2bee.1: <specific function> = specific_function %Int.as.BitXorAssignWith.impl.Op.e01ce8.2, @Int.as.BitXorAssignWith.impl.Op.1(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.b76: @BitXorWith.WithSelf.%BitXorWith.assoc_type (%BitXorWith.assoc_type.464) = import_ref Core//prelude/operators/bitwise, loc{{\d+_\d+}}, loaded [symbolic = @BitXorWith.WithSelf.%assoc1 (constants.%assoc1.b93)]
// CHECK:STDOUT:   %Core.Op.5cc: @BitXorWith.WithSelf.%BitXorWith.WithSelf.Op.type (%BitXorWith.WithSelf.Op.type.0fe) = import_ref Core//prelude/operators/bitwise, Op, loaded [symbolic = @BitXorWith.WithSelf.%BitXorWith.WithSelf.Op (constants.%BitXorWith.WithSelf.Op.110)]
// CHECK:STDOUT:   %Core.import_ref.93d: @BitXorAssignWith.WithSelf.%BitXorAssignWith.assoc_type (%BitXorAssignWith.assoc_type.211) = import_ref Core//prelude/operators/bitwise, loc{{\d+_\d+}}, loaded [symbolic = @BitXorAssignWith.WithSelf.%assoc0 (constants.%assoc0.129)]
// CHECK:STDOUT:   %Core.Op.8d9: @BitXorAssignWith.WithSelf.%BitXorAssignWith.WithSelf.Op.type (%BitXorAssignWith.WithSelf.Op.type.fa2) = import_ref Core//prelude/operators/bitwise, Op, loaded [symbolic = @BitXorAssignWith.WithSelf.%BitXorAssignWith.WithSelf.Op (constants.%BitXorAssignWith.WithSelf.Op.8bb)]
// CHECK:STDOUT:   %Core.import_ref.3f9: type = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.BitXorWith.impl.2cc.%Int (constants.%Int.f670f2.1)]
// CHECK:STDOUT:   %Core.import_ref.28f: @Int.as.BitXorWith.impl.2cc.%Int.as.BitXorWith.impl.Op.type (%Int.as.BitXorWith.impl.Op.type.869) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.BitXorWith.impl.2cc.%Int.as.BitXorWith.impl.Op (constants.%Int.as.BitXorWith.impl.Op.e8e)]
// CHECK:STDOUT:   %BitXorWith.impl_witness_table.931 = impl_witness_table (%Core.import_ref.3f9, %Core.import_ref.28f), @Int.as.BitXorWith.impl.2cc [concrete]
// CHECK:STDOUT:   %Core.import_ref.196d: @Int.as.BitXorAssignWith.impl.%Int.as.BitXorAssignWith.impl.Op.type.2 (%Int.as.BitXorAssignWith.impl.Op.type.8a75f9.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.BitXorAssignWith.impl.%Int.as.BitXorAssignWith.impl.Op.2 (constants.%Int.as.BitXorAssignWith.impl.Op.f0b65c.1)]
// CHECK:STDOUT:   %BitXorAssignWith.impl_witness_table = impl_witness_table (%Core.import_ref.196d), @Int.as.BitXorAssignWith.impl [concrete]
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
// CHECK:STDOUT:   %impl.elem1: %.75d = impl_witness_access constants.%BitXorWith.impl_witness.380, element1 [concrete = constants.%C.as.BitXorWith.impl.Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %a.ref, %impl.elem1
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %C.as.BitXorWith.impl.Op.call: init %C to %.loc28_26.1 = call %bound_method(%a.ref, %b.ref)
// CHECK:STDOUT:   return %C.as.BitXorWith.impl.Op.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @TestAssign(%a.param: %ptr.00e, %b.param: %C) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %ptr.00e = name_ref a, %a
// CHECK:STDOUT:   %.loc36: ref %C = deref %a.ref
// CHECK:STDOUT:   %b.ref: %C = name_ref b, %b
// CHECK:STDOUT:   %impl.elem0: %.132 = impl_witness_access constants.%BitXorAssignWith.impl_witness.430, element0 [concrete = constants.%C.as.BitXorAssignWith.impl.Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %.loc36, %impl.elem0
// CHECK:STDOUT:   %C.as.BitXorAssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method(%.loc36, %b.ref)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc36(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @TestNamedConstraintOp(%a.param: %D, %b.param: %D) -> out %return.param: %D {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %D = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %D = name_ref b, %b
// CHECK:STDOUT:   %impl.elem1: %.6b8 = impl_witness_access constants.%BitXorWith.impl_witness.c27, element1 [concrete = constants.%D.as.BitXorWith.impl.Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %a.ref, %impl.elem1
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %D.as.BitXorWith.impl.Op.call: init %D to %.loc51_41.1 = call %bound_method(%a.ref, %b.ref)
// CHECK:STDOUT:   return %D.as.BitXorWith.impl.Op.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @TestNamedConstraintAssign(%a.param: %ptr.4a5, %b.param: %D) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %ptr.4a5 = name_ref a, %a
// CHECK:STDOUT:   %.loc59: ref %D = deref %a.ref
// CHECK:STDOUT:   %b.ref: %D = name_ref b, %b
// CHECK:STDOUT:   %impl.elem0: %.ae5 = impl_witness_access constants.%BitXorAssignWith.impl_witness.9f8, element0 [concrete = constants.%D.as.BitXorAssignWith.impl.Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %.loc59, %impl.elem0
// CHECK:STDOUT:   %D.as.BitXorAssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method(%.loc59, %b.ref)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @TestGenericOp(%T.loc63_19.2: %BitXor.type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %BitXorWith.type.loc65_12.2: type = facet_type <@BitXorWith, @BitXorWith(%T.as_type.loc63_37.1)> [symbolic = %BitXorWith.type.loc65_12.2 (constants.%BitXorWith.type.38b675.2)]
// CHECK:STDOUT:   %require_complete.loc65: <witness> = require_complete_type %BitXorWith.type.loc65_12.2 [symbolic = %require_complete.loc65 (constants.%require_complete.3a9af5.2)]
// CHECK:STDOUT:   %BitXorWith.assoc_type: type = assoc_entity_type @BitXorWith, @BitXorWith(%T.as_type.loc63_37.1) [symbolic = %BitXorWith.assoc_type (constants.%BitXorWith.assoc_type.3674fe.2)]
// CHECK:STDOUT:   %assoc1: @TestGenericOp.%BitXorWith.assoc_type (%BitXorWith.assoc_type.3674fe.2) = assoc_entity element1, imports.%Core.Op.5cc [symbolic = %assoc1 (constants.%assoc1.3cc24b.2)]
// CHECK:STDOUT:   %BitXorWith.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc63_19.1, @BitXorWith, @BitXorWith(%T.as_type.loc63_37.1) [symbolic = %BitXorWith.lookup_impl_witness (constants.%BitXorWith.lookup_impl_witness.7c2)]
// CHECK:STDOUT:   %BitXorWith.facet: @TestGenericOp.%BitXorWith.type.loc65_12.2 (%BitXorWith.type.38b675.2) = facet_value %T.as_type.loc63_37.1, (%BitXorWith.lookup_impl_witness) [symbolic = %BitXorWith.facet (constants.%BitXorWith.facet.351)]
// CHECK:STDOUT:   %BitXorWith.WithSelf.Op.type: type = fn_type @BitXorWith.WithSelf.Op, @BitXorWith.WithSelf(%T.as_type.loc63_37.1, %BitXorWith.facet) [symbolic = %BitXorWith.WithSelf.Op.type (constants.%BitXorWith.WithSelf.Op.type.602)]
// CHECK:STDOUT:   %.loc65_12.2: type = fn_type_with_self_type %BitXorWith.WithSelf.Op.type, %BitXorWith.facet [symbolic = %.loc65_12.2 (constants.%.43d)]
// CHECK:STDOUT:   %impl.elem1.loc65_12.2: @TestGenericOp.%.loc65_12.2 (%.43d) = impl_witness_access %BitXorWith.lookup_impl_witness, element1 [symbolic = %impl.elem1.loc65_12.2 (constants.%impl.elem1.4dc)]
// CHECK:STDOUT:   %specific_impl_fn.loc65_12.2: <specific function> = specific_impl_function %impl.elem1.loc65_12.2, @BitXorWith.WithSelf.Op(%T.as_type.loc63_37.1, %BitXorWith.facet) [symbolic = %specific_impl_fn.loc65_12.2 (constants.%specific_impl_fn.a83)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: @TestGenericOp.%T.as_type.loc63_37.1 (%T.as_type.92a), %b.param: @TestGenericOp.%T.as_type.loc63_37.1 (%T.as_type.92a)) -> out %return.param: @TestGenericOp.%T.as_type.loc63_37.1 (%T.as_type.92a) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %a.ref: @TestGenericOp.%T.as_type.loc63_37.1 (%T.as_type.92a) = name_ref a, %a
// CHECK:STDOUT:     %b.ref: @TestGenericOp.%T.as_type.loc63_37.1 (%T.as_type.92a) = name_ref b, %b
// CHECK:STDOUT:     %BitXorWith.type.loc65_12.1: type = facet_type <@BitXorWith, @BitXorWith(constants.%T.as_type.92a)> [symbolic = %BitXorWith.type.loc65_12.2 (constants.%BitXorWith.type.38b675.2)]
// CHECK:STDOUT:     %.loc65_12.1: @TestGenericOp.%BitXorWith.assoc_type (%BitXorWith.assoc_type.3674fe.2) = specific_constant imports.%Core.import_ref.b76, @BitXorWith.WithSelf(constants.%T.as_type.92a, constants.%Self.3aa) [symbolic = %assoc1 (constants.%assoc1.3cc24b.2)]
// CHECK:STDOUT:     %Op.ref: @TestGenericOp.%BitXorWith.assoc_type (%BitXorWith.assoc_type.3674fe.2) = name_ref Op, %.loc65_12.1 [symbolic = %assoc1 (constants.%assoc1.3cc24b.2)]
// CHECK:STDOUT:     %impl.elem1.loc65_12.1: @TestGenericOp.%.loc65_12.2 (%.43d) = impl_witness_access constants.%BitXorWith.lookup_impl_witness.7c2, element1 [symbolic = %impl.elem1.loc65_12.2 (constants.%impl.elem1.4dc)]
// CHECK:STDOUT:     %bound_method.loc65_12.1: <bound method> = bound_method %a.ref, %impl.elem1.loc65_12.1
// CHECK:STDOUT:     %specific_impl_fn.loc65_12.1: <specific function> = specific_impl_function %impl.elem1.loc65_12.1, @BitXorWith.WithSelf.Op(constants.%T.as_type.92a, constants.%BitXorWith.facet.351) [symbolic = %specific_impl_fn.loc65_12.2 (constants.%specific_impl_fn.a83)]
// CHECK:STDOUT:     %bound_method.loc65_12.2: <bound method> = bound_method %a.ref, %specific_impl_fn.loc65_12.1
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %BitXorWith.WithSelf.Op.call: init @TestGenericOp.%T.as_type.loc63_37.1 (%T.as_type.92a) to %.loc63_49.1 = call %bound_method.loc65_12.2(%a.ref, %b.ref)
// CHECK:STDOUT:     return %BitXorWith.WithSelf.Op.call to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @TestGenericAssign(%T.loc69_23.2: %BitXorAssign.type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %BitXorAssignWith.type.loc71_6.2: type = facet_type <@BitXorAssignWith, @BitXorAssignWith(%T.as_type.loc69_48.1)> [symbolic = %BitXorAssignWith.type.loc71_6.2 (constants.%BitXorAssignWith.type.cc6bf1.2)]
// CHECK:STDOUT:   %require_complete.loc71: <witness> = require_complete_type %BitXorAssignWith.type.loc71_6.2 [symbolic = %require_complete.loc71 (constants.%require_complete.06552e.2)]
// CHECK:STDOUT:   %BitXorAssignWith.assoc_type: type = assoc_entity_type @BitXorAssignWith, @BitXorAssignWith(%T.as_type.loc69_48.1) [symbolic = %BitXorAssignWith.assoc_type (constants.%BitXorAssignWith.assoc_type.4a99e9.2)]
// CHECK:STDOUT:   %assoc0: @TestGenericAssign.%BitXorAssignWith.assoc_type (%BitXorAssignWith.assoc_type.4a99e9.2) = assoc_entity element0, imports.%Core.Op.8d9 [symbolic = %assoc0 (constants.%assoc0.31839a.2)]
// CHECK:STDOUT:   %BitXorAssignWith.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc69_23.1, @BitXorAssignWith, @BitXorAssignWith(%T.as_type.loc69_48.1) [symbolic = %BitXorAssignWith.lookup_impl_witness (constants.%BitXorAssignWith.lookup_impl_witness)]
// CHECK:STDOUT:   %BitXorAssignWith.facet: @TestGenericAssign.%BitXorAssignWith.type.loc71_6.2 (%BitXorAssignWith.type.cc6bf1.2) = facet_value %T.as_type.loc69_48.1, (%BitXorAssignWith.lookup_impl_witness) [symbolic = %BitXorAssignWith.facet (constants.%BitXorAssignWith.facet.af5)]
// CHECK:STDOUT:   %BitXorAssignWith.WithSelf.Op.type: type = fn_type @BitXorAssignWith.WithSelf.Op, @BitXorAssignWith.WithSelf(%T.as_type.loc69_48.1, %BitXorAssignWith.facet) [symbolic = %BitXorAssignWith.WithSelf.Op.type (constants.%BitXorAssignWith.WithSelf.Op.type.74b)]
// CHECK:STDOUT:   %.loc71_6.2: type = fn_type_with_self_type %BitXorAssignWith.WithSelf.Op.type, %BitXorAssignWith.facet [symbolic = %.loc71_6.2 (constants.%.1af)]
// CHECK:STDOUT:   %impl.elem0.loc71_6.2: @TestGenericAssign.%.loc71_6.2 (%.1af) = impl_witness_access %BitXorAssignWith.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc71_6.2 (constants.%impl.elem0.8ac)]
// CHECK:STDOUT:   %specific_impl_fn.loc71_6.2: <specific function> = specific_impl_function %impl.elem0.loc71_6.2, @BitXorAssignWith.WithSelf.Op(%T.as_type.loc69_48.1, %BitXorAssignWith.facet) [symbolic = %specific_impl_fn.loc71_6.2 (constants.%specific_impl_fn.375)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: @TestGenericAssign.%ptr.loc69_48.1 (%ptr.19c), %b.param: @TestGenericAssign.%T.as_type.loc69_48.1 (%T.as_type.fd1)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %a.ref: @TestGenericAssign.%ptr.loc69_48.1 (%ptr.19c) = name_ref a, %a
// CHECK:STDOUT:     %.loc71_3: ref @TestGenericAssign.%T.as_type.loc69_48.1 (%T.as_type.fd1) = deref %a.ref
// CHECK:STDOUT:     %b.ref: @TestGenericAssign.%T.as_type.loc69_48.1 (%T.as_type.fd1) = name_ref b, %b
// CHECK:STDOUT:     %BitXorAssignWith.type.loc71_6.1: type = facet_type <@BitXorAssignWith, @BitXorAssignWith(constants.%T.as_type.fd1)> [symbolic = %BitXorAssignWith.type.loc71_6.2 (constants.%BitXorAssignWith.type.cc6bf1.2)]
// CHECK:STDOUT:     %.loc71_6.1: @TestGenericAssign.%BitXorAssignWith.assoc_type (%BitXorAssignWith.assoc_type.4a99e9.2) = specific_constant imports.%Core.import_ref.93d, @BitXorAssignWith.WithSelf(constants.%T.as_type.fd1, constants.%Self.cc2) [symbolic = %assoc0 (constants.%assoc0.31839a.2)]
// CHECK:STDOUT:     %Op.ref: @TestGenericAssign.%BitXorAssignWith.assoc_type (%BitXorAssignWith.assoc_type.4a99e9.2) = name_ref Op, %.loc71_6.1 [symbolic = %assoc0 (constants.%assoc0.31839a.2)]
// CHECK:STDOUT:     %impl.elem0.loc71_6.1: @TestGenericAssign.%.loc71_6.2 (%.1af) = impl_witness_access constants.%BitXorAssignWith.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc71_6.2 (constants.%impl.elem0.8ac)]
// CHECK:STDOUT:     %bound_method.loc71_6.1: <bound method> = bound_method %.loc71_3, %impl.elem0.loc71_6.1
// CHECK:STDOUT:     %specific_impl_fn.loc71_6.1: <specific function> = specific_impl_function %impl.elem0.loc71_6.1, @BitXorAssignWith.WithSelf.Op(constants.%T.as_type.fd1, constants.%BitXorAssignWith.facet.af5) [symbolic = %specific_impl_fn.loc71_6.2 (constants.%specific_impl_fn.375)]
// CHECK:STDOUT:     %bound_method.loc71_6.2: <bound method> = bound_method %.loc71_3, %specific_impl_fn.loc71_6.1
// CHECK:STDOUT:     %BitXorAssignWith.WithSelf.Op.call: init %empty_tuple.type = call %bound_method.loc71_6.2(%.loc71_3, %b.ref)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericOp(constants.%T.856) {
// CHECK:STDOUT:   %T.patt.loc63_19.2 => constants.%T.patt.896
// CHECK:STDOUT:   %T.loc63_19.1 => constants.%T.856
// CHECK:STDOUT:   %T.as_type.loc63_37.1 => constants.%T.as_type.92a
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.c67
// CHECK:STDOUT:   %a.param_patt.loc63_35.2 => constants.%a.param_patt.cb1
// CHECK:STDOUT:   %a.patt.loc63_35.2 => constants.%a.patt.600
// CHECK:STDOUT:   %b.param_patt.loc63_41.2 => constants.%b.param_patt.997
// CHECK:STDOUT:   %b.patt.loc63_41.2 => constants.%b.patt.509
// CHECK:STDOUT:   %.loc63_49.2 => constants.%.ede
// CHECK:STDOUT:   %return.param_patt.loc63_49.2 => constants.%return.param_patt.927
// CHECK:STDOUT:   %return.patt.loc63_46.2 => constants.%return.patt.57c
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericAssign(constants.%T.892) {
// CHECK:STDOUT:   %T.patt.loc69_23.2 => constants.%T.patt.d0e4
// CHECK:STDOUT:   %T.loc69_23.1 => constants.%T.892
// CHECK:STDOUT:   %T.as_type.loc69_48.1 => constants.%T.as_type.fd1
// CHECK:STDOUT:   %ptr.loc69_48.1 => constants.%ptr.19c
// CHECK:STDOUT:   %pattern_type.loc69_45 => constants.%pattern_type.60c
// CHECK:STDOUT:   %a.param_patt.loc69_45.2 => constants.%a.param_patt.e35
// CHECK:STDOUT:   %a.patt.loc69_45.2 => constants.%a.patt.075
// CHECK:STDOUT:   %pattern_type.loc69_52 => constants.%pattern_type.603
// CHECK:STDOUT:   %b.param_patt.loc69_52.2 => constants.%b.param_patt.2e8
// CHECK:STDOUT:   %b.patt.loc69_52.2 => constants.%b.patt.40c
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericOp(constants.%BitXor.facet.370) {
// CHECK:STDOUT:   %T.patt.loc63_19.2 => constants.%T.patt.896
// CHECK:STDOUT:   %T.loc63_19.1 => constants.%BitXor.facet.370
// CHECK:STDOUT:   %T.as_type.loc63_37.1 => constants.%C
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.4a7
// CHECK:STDOUT:   %a.param_patt.loc63_35.2 => constants.%a.param_patt.2a5
// CHECK:STDOUT:   %a.patt.loc63_35.2 => constants.%a.patt.a30
// CHECK:STDOUT:   %b.param_patt.loc63_41.2 => constants.%b.param_patt.45f
// CHECK:STDOUT:   %b.patt.loc63_41.2 => constants.%b.patt.562
// CHECK:STDOUT:   %.loc63_49.2 => constants.%.79c
// CHECK:STDOUT:   %return.param_patt.loc63_49.2 => constants.%return.param_patt.415
// CHECK:STDOUT:   %return.patt.loc63_46.2 => constants.%return.patt.340
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc63 => constants.%complete_type.357
// CHECK:STDOUT:   %BitXorWith.type.loc65_12.2 => constants.%BitXorWith.type.e5b
// CHECK:STDOUT:   %require_complete.loc65 => constants.%complete_type.83b
// CHECK:STDOUT:   %BitXorWith.assoc_type => constants.%BitXorWith.assoc_type.2ce
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.378
// CHECK:STDOUT:   %BitXorWith.lookup_impl_witness => constants.%BitXorWith.impl_witness.380
// CHECK:STDOUT:   %BitXorWith.facet => constants.%BitXorWith.facet.48e
// CHECK:STDOUT:   %BitXorWith.WithSelf.Op.type => constants.%BitXorWith.WithSelf.Op.type.a8e
// CHECK:STDOUT:   %.loc65_12.2 => constants.%.75d
// CHECK:STDOUT:   %impl.elem1.loc65_12.2 => constants.%C.as.BitXorWith.impl.Op
// CHECK:STDOUT:   %specific_impl_fn.loc65_12.2 => constants.%C.as.BitXorWith.impl.Op
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericAssign(constants.%BitXorAssign.facet.71b) {
// CHECK:STDOUT:   %T.patt.loc69_23.2 => constants.%T.patt.d0e4
// CHECK:STDOUT:   %T.loc69_23.1 => constants.%BitXorAssign.facet.71b
// CHECK:STDOUT:   %T.as_type.loc69_48.1 => constants.%C
// CHECK:STDOUT:   %ptr.loc69_48.1 => constants.%ptr.00e
// CHECK:STDOUT:   %pattern_type.loc69_45 => constants.%pattern_type.842
// CHECK:STDOUT:   %a.param_patt.loc69_45.2 => constants.%a.param_patt.4fa
// CHECK:STDOUT:   %a.patt.loc69_45.2 => constants.%a.patt.eba
// CHECK:STDOUT:   %pattern_type.loc69_52 => constants.%pattern_type.4a7
// CHECK:STDOUT:   %b.param_patt.loc69_52.2 => constants.%b.param_patt.45f
// CHECK:STDOUT:   %b.patt.loc69_52.2 => constants.%b.patt.562
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc69_45 => constants.%complete_type.a56
// CHECK:STDOUT:   %require_complete.loc69_52 => constants.%complete_type.357
// CHECK:STDOUT:   %BitXorAssignWith.type.loc71_6.2 => constants.%BitXorAssignWith.type.01b
// CHECK:STDOUT:   %require_complete.loc71 => constants.%complete_type.e6c
// CHECK:STDOUT:   %BitXorAssignWith.assoc_type => constants.%BitXorAssignWith.assoc_type.ec9
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.e6b
// CHECK:STDOUT:   %BitXorAssignWith.lookup_impl_witness => constants.%BitXorAssignWith.impl_witness.430
// CHECK:STDOUT:   %BitXorAssignWith.facet => constants.%BitXorAssignWith.facet.801
// CHECK:STDOUT:   %BitXorAssignWith.WithSelf.Op.type => constants.%BitXorAssignWith.WithSelf.Op.type.404
// CHECK:STDOUT:   %.loc71_6.2 => constants.%.132
// CHECK:STDOUT:   %impl.elem0.loc71_6.2 => constants.%C.as.BitXorAssignWith.impl.Op
// CHECK:STDOUT:   %specific_impl_fn.loc71_6.2 => constants.%C.as.BitXorAssignWith.impl.Op
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericOp(constants.%BitXor.facet.dcc) {
// CHECK:STDOUT:   %T.patt.loc63_19.2 => constants.%T.patt.896
// CHECK:STDOUT:   %T.loc63_19.1 => constants.%BitXor.facet.dcc
// CHECK:STDOUT:   %T.as_type.loc63_37.1 => constants.%D
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.331
// CHECK:STDOUT:   %a.param_patt.loc63_35.2 => constants.%a.param_patt.d0e
// CHECK:STDOUT:   %a.patt.loc63_35.2 => constants.%a.patt.ec5
// CHECK:STDOUT:   %b.param_patt.loc63_41.2 => constants.%b.param_patt.110
// CHECK:STDOUT:   %b.patt.loc63_41.2 => constants.%b.patt.14c
// CHECK:STDOUT:   %.loc63_49.2 => constants.%.84d
// CHECK:STDOUT:   %return.param_patt.loc63_49.2 => constants.%return.param_patt.835
// CHECK:STDOUT:   %return.patt.loc63_46.2 => constants.%return.patt.5ef
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc63 => constants.%complete_type.357
// CHECK:STDOUT:   %BitXorWith.type.loc65_12.2 => constants.%BitXorWith.type.63e
// CHECK:STDOUT:   %require_complete.loc65 => constants.%complete_type.012
// CHECK:STDOUT:   %BitXorWith.assoc_type => constants.%BitXorWith.assoc_type.a37
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.c41
// CHECK:STDOUT:   %BitXorWith.lookup_impl_witness => constants.%BitXorWith.impl_witness.c27
// CHECK:STDOUT:   %BitXorWith.facet => constants.%BitXorWith.facet.2f0
// CHECK:STDOUT:   %BitXorWith.WithSelf.Op.type => constants.%BitXorWith.WithSelf.Op.type.91e
// CHECK:STDOUT:   %.loc65_12.2 => constants.%.6b8
// CHECK:STDOUT:   %impl.elem1.loc65_12.2 => constants.%D.as.BitXorWith.impl.Op
// CHECK:STDOUT:   %specific_impl_fn.loc65_12.2 => constants.%D.as.BitXorWith.impl.Op
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericAssign(constants.%BitXorAssign.facet.7e9) {
// CHECK:STDOUT:   %T.patt.loc69_23.2 => constants.%T.patt.d0e4
// CHECK:STDOUT:   %T.loc69_23.1 => constants.%BitXorAssign.facet.7e9
// CHECK:STDOUT:   %T.as_type.loc69_48.1 => constants.%D
// CHECK:STDOUT:   %ptr.loc69_48.1 => constants.%ptr.4a5
// CHECK:STDOUT:   %pattern_type.loc69_45 => constants.%pattern_type.ceb
// CHECK:STDOUT:   %a.param_patt.loc69_45.2 => constants.%a.param_patt.609
// CHECK:STDOUT:   %a.patt.loc69_45.2 => constants.%a.patt.fac
// CHECK:STDOUT:   %pattern_type.loc69_52 => constants.%pattern_type.331
// CHECK:STDOUT:   %b.param_patt.loc69_52.2 => constants.%b.param_patt.110
// CHECK:STDOUT:   %b.patt.loc69_52.2 => constants.%b.patt.14c
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc69_45 => constants.%complete_type.320
// CHECK:STDOUT:   %require_complete.loc69_52 => constants.%complete_type.357
// CHECK:STDOUT:   %BitXorAssignWith.type.loc71_6.2 => constants.%BitXorAssignWith.type.9e3
// CHECK:STDOUT:   %require_complete.loc71 => constants.%complete_type.2f8
// CHECK:STDOUT:   %BitXorAssignWith.assoc_type => constants.%BitXorAssignWith.assoc_type.545
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.f56
// CHECK:STDOUT:   %BitXorAssignWith.lookup_impl_witness => constants.%BitXorAssignWith.impl_witness.9f8
// CHECK:STDOUT:   %BitXorAssignWith.facet => constants.%BitXorAssignWith.facet.be4
// CHECK:STDOUT:   %BitXorAssignWith.WithSelf.Op.type => constants.%BitXorAssignWith.WithSelf.Op.type.ecc
// CHECK:STDOUT:   %.loc71_6.2 => constants.%.ae5
// CHECK:STDOUT:   %impl.elem0.loc71_6.2 => constants.%D.as.BitXorAssignWith.impl.Op
// CHECK:STDOUT:   %specific_impl_fn.loc71_6.2 => constants.%D.as.BitXorAssignWith.impl.Op
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericOp(constants.%BitXor.facet.6aa) {
// CHECK:STDOUT:   %T.patt.loc63_19.2 => constants.%T.patt.896
// CHECK:STDOUT:   %T.loc63_19.1 => constants.%BitXor.facet.6aa
// CHECK:STDOUT:   %T.as_type.loc63_37.1 => constants.%i32
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.d94
// CHECK:STDOUT:   %a.param_patt.loc63_35.2 => constants.%a.param_patt.076
// CHECK:STDOUT:   %a.patt.loc63_35.2 => constants.%a.patt.96f
// CHECK:STDOUT:   %b.param_patt.loc63_41.2 => constants.%b.param_patt.1a2
// CHECK:STDOUT:   %b.patt.loc63_41.2 => constants.%b.patt.3ca
// CHECK:STDOUT:   %.loc63_49.2 => constants.%.0b3
// CHECK:STDOUT:   %return.param_patt.loc63_49.2 => constants.%return.param_patt.299
// CHECK:STDOUT:   %return.patt.loc63_46.2 => constants.%return.patt.6fa
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc63 => constants.%complete_type.f8a
// CHECK:STDOUT:   %BitXorWith.type.loc65_12.2 => constants.%BitXorWith.type.db2
// CHECK:STDOUT:   %require_complete.loc65 => constants.%complete_type.f45
// CHECK:STDOUT:   %BitXorWith.assoc_type => constants.%BitXorWith.assoc_type.38b
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.dfb
// CHECK:STDOUT:   %BitXorWith.lookup_impl_witness => constants.%BitXorWith.impl_witness.c9e
// CHECK:STDOUT:   %BitXorWith.facet => constants.%BitXorWith.facet.4db
// CHECK:STDOUT:   %BitXorWith.WithSelf.Op.type => constants.%BitXorWith.WithSelf.Op.type.7d3
// CHECK:STDOUT:   %.loc65_12.2 => constants.%.cbb
// CHECK:STDOUT:   %impl.elem1.loc65_12.2 => constants.%Int.as.BitXorWith.impl.Op.f1a
// CHECK:STDOUT:   %specific_impl_fn.loc65_12.2 => constants.%Int.as.BitXorWith.impl.Op.specific_fn.111
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericAssign(constants.%BitXorAssign.facet.26d) {
// CHECK:STDOUT:   %T.patt.loc69_23.2 => constants.%T.patt.d0e4
// CHECK:STDOUT:   %T.loc69_23.1 => constants.%BitXorAssign.facet.26d
// CHECK:STDOUT:   %T.as_type.loc69_48.1 => constants.%i32
// CHECK:STDOUT:   %ptr.loc69_48.1 => constants.%ptr.a17
// CHECK:STDOUT:   %pattern_type.loc69_45 => constants.%pattern_type.7dc
// CHECK:STDOUT:   %a.param_patt.loc69_45.2 => constants.%a.param_patt.977
// CHECK:STDOUT:   %a.patt.loc69_45.2 => constants.%a.patt.b70
// CHECK:STDOUT:   %pattern_type.loc69_52 => constants.%pattern_type.d94
// CHECK:STDOUT:   %b.param_patt.loc69_52.2 => constants.%b.param_patt.1a2
// CHECK:STDOUT:   %b.patt.loc69_52.2 => constants.%b.patt.3ca
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc69_45 => constants.%complete_type.1b1
// CHECK:STDOUT:   %require_complete.loc69_52 => constants.%complete_type.f8a
// CHECK:STDOUT:   %BitXorAssignWith.type.loc71_6.2 => constants.%BitXorAssignWith.type.8f2
// CHECK:STDOUT:   %require_complete.loc71 => constants.%complete_type.813
// CHECK:STDOUT:   %BitXorAssignWith.assoc_type => constants.%BitXorAssignWith.assoc_type.874
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.09c
// CHECK:STDOUT:   %BitXorAssignWith.lookup_impl_witness => constants.%BitXorAssignWith.impl_witness.e28
// CHECK:STDOUT:   %BitXorAssignWith.facet => constants.%BitXorAssignWith.facet.884
// CHECK:STDOUT:   %BitXorAssignWith.WithSelf.Op.type => constants.%BitXorAssignWith.WithSelf.Op.type.131
// CHECK:STDOUT:   %.loc71_6.2 => constants.%.50c
// CHECK:STDOUT:   %impl.elem0.loc71_6.2 => constants.%Int.as.BitXorAssignWith.impl.Op.e01ce8.2
// CHECK:STDOUT:   %specific_impl_fn.loc71_6.2 => constants.%Int.as.BitXorAssignWith.impl.Op.specific_fn.db2bee.1
// CHECK:STDOUT: }
// CHECK:STDOUT:
