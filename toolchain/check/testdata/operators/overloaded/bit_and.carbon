// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/operators/overloaded/bit_and.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/operators/overloaded/bit_and.carbon

// This file was generated from binary_op.carbon.tmpl. Run make_tests.sh to regenerate.

package User;

class C {};

impl C as Core.BitAndWith(C) where .Result = C {
  fn Op(unused self: C, unused other: C) -> C {
    return {};
  }
}
impl C as Core.BitAndAssignWith(C) {
  fn Op(unused ref self: C, unused other: C) {}
}

fn TestOp(a: C, b: C) -> C {
  //@dump-sem-ir-begin
  return a & b;
  //@dump-sem-ir-end
}

fn TestAssign(a: C*, b: C) {
  //@dump-sem-ir-begin
  *a &= b;
  //@dump-sem-ir-end
}

class D {};

impl D as Core.BitAnd {
  fn Op(unused self: D, unused other: D) -> D {
    return {};
  }
}
impl D as Core.BitAndAssign {
  fn Op(unused ref self: D, unused other: D) {}
}

fn TestNamedConstraintOp(a: D, b: D) -> D {
  //@dump-sem-ir-begin
  return a & b;
  //@dump-sem-ir-end
}

fn TestNamedConstraintAssign(a: D*, b: D) {
  //@dump-sem-ir-begin
  *a &= b;
  //@dump-sem-ir-end
}

fn TestGenericOp[T: Core.BitAnd](a: T, b: T) -> T {
  //@dump-sem-ir-begin
  return a & b;
  //@dump-sem-ir-end
}

fn TestGenericAssign[T: Core.BitAndAssign](a: T*, b: T) {
  //@dump-sem-ir-begin
  *a &= b;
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

// CHECK:STDOUT: --- bit_and.carbon = $bit_and
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type.357: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Other: type = symbolic_binding Other, 0 [symbolic]
// CHECK:STDOUT:   %BitAndWith.type.cb7: type = facet_type <@BitAndWith, @BitAndWith(%Other)> [symbolic]
// CHECK:STDOUT:   %Self.8b0: %BitAndWith.type.cb7 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %BitAndWith.assoc_type.6f3: type = assoc_entity_type @BitAndWith, @BitAndWith(%Other) [symbolic]
// CHECK:STDOUT:   %assoc1.33d: %BitAndWith.assoc_type.6f3 = assoc_entity element1, imports.%Core.Op.d39 [symbolic]
// CHECK:STDOUT:   %BitAndWith.WithSelf.Op.type.0a4: type = fn_type @BitAndWith.WithSelf.Op, @BitAndWith.WithSelf(%Other, %Self.8b0) [symbolic]
// CHECK:STDOUT:   %BitAndWith.WithSelf.Op.9fb: %BitAndWith.WithSelf.Op.type.0a4 = struct_value () [symbolic]
// CHECK:STDOUT:   %BitAndWith.type.d29: type = facet_type <@BitAndWith, @BitAndWith(%C)> [concrete]
// CHECK:STDOUT:   %BitAndWith.assoc_type.409: type = assoc_entity_type @BitAndWith, @BitAndWith(%C) [concrete]
// CHECK:STDOUT:   %assoc1.5ea: %BitAndWith.assoc_type.409 = assoc_entity element1, imports.%Core.Op.d39 [concrete]
// CHECK:STDOUT:   %BitAndWith.impl_witness.17b: <witness> = impl_witness @C.as.BitAndWith.impl.%BitAndWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.4a7: type = pattern_type %C [concrete]
// CHECK:STDOUT:   %.79c: Core.Form = init_form %C [concrete]
// CHECK:STDOUT:   %return.param_patt.415: %pattern_type.4a7 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.340: %pattern_type.4a7 = return_slot_pattern %return.param_patt.415, %C [concrete]
// CHECK:STDOUT:   %C.as.BitAndWith.impl.Op.type: type = fn_type @C.as.BitAndWith.impl.Op [concrete]
// CHECK:STDOUT:   %C.as.BitAndWith.impl.Op: %C.as.BitAndWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %BitAndWith.facet.921: %BitAndWith.type.d29 = facet_value %C, (%BitAndWith.impl_witness.17b) [concrete]
// CHECK:STDOUT:   %BitAndWith.WithSelf.Op.type.3f0: type = fn_type @BitAndWith.WithSelf.Op, @BitAndWith.WithSelf(%C, %BitAndWith.facet.921) [concrete]
// CHECK:STDOUT:   %BitAndAssignWith.type.fb5: type = facet_type <@BitAndAssignWith, @BitAndAssignWith(%Other)> [symbolic]
// CHECK:STDOUT:   %Self.5d4: %BitAndAssignWith.type.fb5 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %BitAndAssignWith.assoc_type.ac0: type = assoc_entity_type @BitAndAssignWith, @BitAndAssignWith(%Other) [symbolic]
// CHECK:STDOUT:   %assoc0.caf: %BitAndAssignWith.assoc_type.ac0 = assoc_entity element0, imports.%Core.Op.ca4 [symbolic]
// CHECK:STDOUT:   %BitAndAssignWith.WithSelf.Op.type.48c: type = fn_type @BitAndAssignWith.WithSelf.Op, @BitAndAssignWith.WithSelf(%Other, %Self.5d4) [symbolic]
// CHECK:STDOUT:   %BitAndAssignWith.WithSelf.Op.284: %BitAndAssignWith.WithSelf.Op.type.48c = struct_value () [symbolic]
// CHECK:STDOUT:   %BitAndAssignWith.type.5ad: type = facet_type <@BitAndAssignWith, @BitAndAssignWith(%C)> [concrete]
// CHECK:STDOUT:   %BitAndAssignWith.impl_witness.0e7: <witness> = impl_witness @C.as.BitAndAssignWith.impl.%BitAndAssignWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %BitAndAssignWith.assoc_type.c8f: type = assoc_entity_type @BitAndAssignWith, @BitAndAssignWith(%C) [concrete]
// CHECK:STDOUT:   %assoc0.768: %BitAndAssignWith.assoc_type.c8f = assoc_entity element0, imports.%Core.Op.ca4 [concrete]
// CHECK:STDOUT:   %C.as.BitAndAssignWith.impl.Op.type: type = fn_type @C.as.BitAndAssignWith.impl.Op [concrete]
// CHECK:STDOUT:   %C.as.BitAndAssignWith.impl.Op: %C.as.BitAndAssignWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %BitAndAssignWith.facet.289: %BitAndAssignWith.type.5ad = facet_value %C, (%BitAndAssignWith.impl_witness.0e7) [concrete]
// CHECK:STDOUT:   %BitAndAssignWith.WithSelf.Op.type.a0e: type = fn_type @BitAndAssignWith.WithSelf.Op, @BitAndAssignWith.WithSelf(%C, %BitAndAssignWith.facet.289) [concrete]
// CHECK:STDOUT:   %a.param_patt.2a5: %pattern_type.4a7 = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.a30: %pattern_type.4a7 = wrapper_binding_pattern a, %a.param_patt.2a5 [concrete]
// CHECK:STDOUT:   %b.param_patt.45f: %pattern_type.4a7 = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.562: %pattern_type.4a7 = wrapper_binding_pattern b, %b.param_patt.45f [concrete]
// CHECK:STDOUT:   %.476: type = fn_type_with_self_type %BitAndWith.WithSelf.Op.type.3f0, %BitAndWith.facet.921 [concrete]
// CHECK:STDOUT:   %ptr.00e: type = ptr_type %C [concrete]
// CHECK:STDOUT:   %pattern_type.842: type = pattern_type %ptr.00e [concrete]
// CHECK:STDOUT:   %a.param_patt.4fa: %pattern_type.842 = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.eba: %pattern_type.842 = wrapper_binding_pattern a, %a.param_patt.4fa [concrete]
// CHECK:STDOUT:   %.0f9: type = fn_type_with_self_type %BitAndAssignWith.WithSelf.Op.type.a0e, %BitAndAssignWith.facet.289 [concrete]
// CHECK:STDOUT:   %D: type = class_type @D [concrete]
// CHECK:STDOUT:   %BitAnd.type: type = facet_type <@BitAnd> [concrete]
// CHECK:STDOUT:   %BitAndWith.impl_witness.2f2: <witness> = impl_witness @D.as.BitAndWith.impl.%BitAndWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.331: type = pattern_type %D [concrete]
// CHECK:STDOUT:   %.84d: Core.Form = init_form %D [concrete]
// CHECK:STDOUT:   %return.param_patt.835: %pattern_type.331 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.5ef: %pattern_type.331 = return_slot_pattern %return.param_patt.835, %D [concrete]
// CHECK:STDOUT:   %D.as.BitAndWith.impl.Op.type: type = fn_type @D.as.BitAndWith.impl.Op [concrete]
// CHECK:STDOUT:   %D.as.BitAndWith.impl.Op: %D.as.BitAndWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %BitAndWith.type.335: type = facet_type <@BitAndWith, @BitAndWith(%D)> [concrete]
// CHECK:STDOUT:   %BitAndWith.facet.cef: %BitAndWith.type.335 = facet_value %D, (%BitAndWith.impl_witness.2f2) [concrete]
// CHECK:STDOUT:   %BitAndWith.assoc_type.aa1: type = assoc_entity_type @BitAndWith, @BitAndWith(%D) [concrete]
// CHECK:STDOUT:   %assoc1.3a7: %BitAndWith.assoc_type.aa1 = assoc_entity element1, imports.%Core.Op.d39 [concrete]
// CHECK:STDOUT:   %BitAndWith.WithSelf.Op.type.618: type = fn_type @BitAndWith.WithSelf.Op, @BitAndWith.WithSelf(%D, %BitAndWith.facet.cef) [concrete]
// CHECK:STDOUT:   %BitAndAssign.type: type = facet_type <@BitAndAssign> [concrete]
// CHECK:STDOUT:   %BitAndAssignWith.impl_witness.224: <witness> = impl_witness @D.as.BitAndAssignWith.impl.%BitAndAssignWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %D.as.BitAndAssignWith.impl.Op.type: type = fn_type @D.as.BitAndAssignWith.impl.Op [concrete]
// CHECK:STDOUT:   %D.as.BitAndAssignWith.impl.Op: %D.as.BitAndAssignWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %BitAndAssignWith.type.f36: type = facet_type <@BitAndAssignWith, @BitAndAssignWith(%D)> [concrete]
// CHECK:STDOUT:   %BitAndAssignWith.facet.695: %BitAndAssignWith.type.f36 = facet_value %D, (%BitAndAssignWith.impl_witness.224) [concrete]
// CHECK:STDOUT:   %BitAndAssignWith.assoc_type.dd9: type = assoc_entity_type @BitAndAssignWith, @BitAndAssignWith(%D) [concrete]
// CHECK:STDOUT:   %assoc0.f81: %BitAndAssignWith.assoc_type.dd9 = assoc_entity element0, imports.%Core.Op.ca4 [concrete]
// CHECK:STDOUT:   %BitAndAssignWith.WithSelf.Op.type.463: type = fn_type @BitAndAssignWith.WithSelf.Op, @BitAndAssignWith.WithSelf(%D, %BitAndAssignWith.facet.695) [concrete]
// CHECK:STDOUT:   %a.param_patt.d0e: %pattern_type.331 = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.ec5: %pattern_type.331 = wrapper_binding_pattern a, %a.param_patt.d0e [concrete]
// CHECK:STDOUT:   %b.param_patt.110: %pattern_type.331 = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.14c: %pattern_type.331 = wrapper_binding_pattern b, %b.param_patt.110 [concrete]
// CHECK:STDOUT:   %.8bf: type = fn_type_with_self_type %BitAndWith.WithSelf.Op.type.618, %BitAndWith.facet.cef [concrete]
// CHECK:STDOUT:   %ptr.4a5: type = ptr_type %D [concrete]
// CHECK:STDOUT:   %pattern_type.ceb: type = pattern_type %ptr.4a5 [concrete]
// CHECK:STDOUT:   %a.param_patt.609: %pattern_type.ceb = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.fac: %pattern_type.ceb = wrapper_binding_pattern a, %a.param_patt.609 [concrete]
// CHECK:STDOUT:   %.0a8: type = fn_type_with_self_type %BitAndAssignWith.WithSelf.Op.type.463, %BitAndAssignWith.facet.695 [concrete]
// CHECK:STDOUT:   %pattern_type.a87: type = pattern_type %BitAnd.type [concrete]
// CHECK:STDOUT:   %T.patt.407: %pattern_type.a87 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.136: %BitAnd.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.c79: type = facet_access_type %T.136 [symbolic]
// CHECK:STDOUT:   %pattern_type.0de: type = pattern_type %T.as_type.c79 [symbolic]
// CHECK:STDOUT:   %a.param_patt.37d: %pattern_type.0de = value_param_pattern [symbolic]
// CHECK:STDOUT:   %a.patt.3d8: %pattern_type.0de = wrapper_binding_pattern a, %a.param_patt.37d [symbolic]
// CHECK:STDOUT:   %b.param_patt.41c: %pattern_type.0de = value_param_pattern [symbolic]
// CHECK:STDOUT:   %b.patt.fdf: %pattern_type.0de = wrapper_binding_pattern b, %b.param_patt.41c [symbolic]
// CHECK:STDOUT:   %.585: Core.Form = init_form %T.as_type.c79 [symbolic]
// CHECK:STDOUT:   %return.param_patt.909: %pattern_type.0de = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.624: %pattern_type.0de = return_slot_pattern %return.param_patt.909, %T.as_type.c79 [symbolic]
// CHECK:STDOUT:   %BitAndWith.type.0cad82.2: type = facet_type <@BitAndWith, @BitAndWith(%T.as_type.c79)> [symbolic]
// CHECK:STDOUT:   %BitAndWith.assoc_type.928d0e.2: type = assoc_entity_type @BitAndWith, @BitAndWith(%T.as_type.c79) [symbolic]
// CHECK:STDOUT:   %assoc1.211dcf.2: %BitAndWith.assoc_type.928d0e.2 = assoc_entity element1, imports.%Core.Op.d39 [symbolic]
// CHECK:STDOUT:   %require_complete.fa4e24.2: <witness> = require_complete_type %BitAndWith.type.0cad82.2 [symbolic]
// CHECK:STDOUT:   %BitAndWith.lookup_impl_witness.750: <witness> = lookup_impl_witness %T.136, @BitAndWith, @BitAndWith(%T.as_type.c79) [symbolic]
// CHECK:STDOUT:   %BitAndWith.facet.dd3: %BitAndWith.type.0cad82.2 = facet_value %T.as_type.c79, (%BitAndWith.lookup_impl_witness.750) [symbolic]
// CHECK:STDOUT:   %BitAndWith.WithSelf.Op.type.f7a: type = fn_type @BitAndWith.WithSelf.Op, @BitAndWith.WithSelf(%T.as_type.c79, %BitAndWith.facet.dd3) [symbolic]
// CHECK:STDOUT:   %.98a: type = fn_type_with_self_type %BitAndWith.WithSelf.Op.type.f7a, %BitAndWith.facet.dd3 [symbolic]
// CHECK:STDOUT:   %impl.elem1.36d: %.98a = impl_witness_access %BitAndWith.lookup_impl_witness.750, element1 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.883: <specific function> = specific_impl_function %impl.elem1.36d, @BitAndWith.WithSelf.Op(%T.as_type.c79, %BitAndWith.facet.dd3) [symbolic]
// CHECK:STDOUT:   %pattern_type.a036: type = pattern_type %BitAndAssign.type [concrete]
// CHECK:STDOUT:   %T.patt.afc: %pattern_type.a036 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.6e8: %BitAndAssign.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.bd2: type = facet_access_type %T.6e8 [symbolic]
// CHECK:STDOUT:   %ptr.cfa: type = ptr_type %T.as_type.bd2 [symbolic]
// CHECK:STDOUT:   %pattern_type.65f: type = pattern_type %ptr.cfa [symbolic]
// CHECK:STDOUT:   %a.param_patt.f99: %pattern_type.65f = value_param_pattern [symbolic]
// CHECK:STDOUT:   %a.patt.08e: %pattern_type.65f = wrapper_binding_pattern a, %a.param_patt.f99 [symbolic]
// CHECK:STDOUT:   %pattern_type.1d0: type = pattern_type %T.as_type.bd2 [symbolic]
// CHECK:STDOUT:   %b.param_patt.22f: %pattern_type.1d0 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %b.patt.f97: %pattern_type.1d0 = wrapper_binding_pattern b, %b.param_patt.22f [symbolic]
// CHECK:STDOUT:   %BitAndAssignWith.type.164672.2: type = facet_type <@BitAndAssignWith, @BitAndAssignWith(%T.as_type.bd2)> [symbolic]
// CHECK:STDOUT:   %BitAndAssignWith.assoc_type.32100a.2: type = assoc_entity_type @BitAndAssignWith, @BitAndAssignWith(%T.as_type.bd2) [symbolic]
// CHECK:STDOUT:   %assoc0.0c73f7.2: %BitAndAssignWith.assoc_type.32100a.2 = assoc_entity element0, imports.%Core.Op.ca4 [symbolic]
// CHECK:STDOUT:   %require_complete.f72594.2: <witness> = require_complete_type %BitAndAssignWith.type.164672.2 [symbolic]
// CHECK:STDOUT:   %BitAndAssignWith.lookup_impl_witness: <witness> = lookup_impl_witness %T.6e8, @BitAndAssignWith, @BitAndAssignWith(%T.as_type.bd2) [symbolic]
// CHECK:STDOUT:   %BitAndAssignWith.facet.6ae: %BitAndAssignWith.type.164672.2 = facet_value %T.as_type.bd2, (%BitAndAssignWith.lookup_impl_witness) [symbolic]
// CHECK:STDOUT:   %BitAndAssignWith.WithSelf.Op.type.3c5: type = fn_type @BitAndAssignWith.WithSelf.Op, @BitAndAssignWith.WithSelf(%T.as_type.bd2, %BitAndAssignWith.facet.6ae) [symbolic]
// CHECK:STDOUT:   %.aaa: type = fn_type_with_self_type %BitAndAssignWith.WithSelf.Op.type.3c5, %BitAndAssignWith.facet.6ae [symbolic]
// CHECK:STDOUT:   %impl.elem0.edd: %.aaa = impl_witness_access %BitAndAssignWith.lookup_impl_witness, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.c1d: <specific function> = specific_impl_function %impl.elem0.edd, @BitAndAssignWith.WithSelf.Op(%T.as_type.bd2, %BitAndAssignWith.facet.6ae) [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Int.f670f2.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.7dc: type = pattern_type %ptr.a17 [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %BitAnd.facet.edf: %BitAnd.type = facet_value %C, (%BitAndWith.impl_witness.17b) [concrete]
// CHECK:STDOUT:   %BitAndAssign.facet.8bd: %BitAndAssign.type = facet_value %C, (%BitAndAssignWith.impl_witness.0e7) [concrete]
// CHECK:STDOUT:   %BitAnd.facet.479: %BitAnd.type = facet_value %D, (%BitAndWith.impl_witness.2f2) [concrete]
// CHECK:STDOUT:   %BitAndAssign.facet.de6: %BitAndAssign.type = facet_value %D, (%BitAndAssignWith.impl_witness.224) [concrete]
// CHECK:STDOUT:   %Int.as.BitAndWith.impl.Op.type.e84: type = fn_type @Int.as.BitAndWith.impl.Op.1, @Int.as.BitAndWith.impl.804(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.BitAndWith.impl.Op.662: %Int.as.BitAndWith.impl.Op.type.e84 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.7163d0.1: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.f670f2.1)> [symbolic]
// CHECK:STDOUT:   %U.51d: %ImplicitAs.type.7163d0.1 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %BitAndWith.type.f60: type = facet_type <@BitAndWith, @BitAndWith(%i32)> [concrete]
// CHECK:STDOUT:   %BitAndWith.assoc_type.4cc: type = assoc_entity_type @BitAndWith, @BitAndWith(%i32) [concrete]
// CHECK:STDOUT:   %assoc1.d36: %BitAndWith.assoc_type.4cc = assoc_entity element1, imports.%Core.Op.d39 [concrete]
// CHECK:STDOUT:   %complete_type.45e: <witness> = complete_type_witness %BitAndWith.type.f60 [concrete]
// CHECK:STDOUT:   %BitAndWith.impl_witness.98b: <witness> = impl_witness imports.%BitAndWith.impl_witness_table.017, @Int.as.BitAndWith.impl.804(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.BitAndWith.impl.Op.type.4b4: type = fn_type @Int.as.BitAndWith.impl.Op.1, @Int.as.BitAndWith.impl.804(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.BitAndWith.impl.Op.487: %Int.as.BitAndWith.impl.Op.type.4b4 = struct_value () [concrete]
// CHECK:STDOUT:   %BitAnd.facet.6ed: %BitAnd.type = facet_value %i32, (%BitAndWith.impl_witness.98b) [concrete]
// CHECK:STDOUT:   %a.param_patt.076: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.96f: %pattern_type.d94 = wrapper_binding_pattern a, %a.param_patt.076 [concrete]
// CHECK:STDOUT:   %b.param_patt.1a2: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.3ca: %pattern_type.d94 = wrapper_binding_pattern b, %b.param_patt.1a2 [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %Int.as.BitAndAssignWith.impl.Op.type.23c4ef.1: type = fn_type @Int.as.BitAndAssignWith.impl.Op.1, @Int.as.BitAndAssignWith.impl(%N, %U.51d) [symbolic]
// CHECK:STDOUT:   %Int.as.BitAndAssignWith.impl.Op.67788d.1: %Int.as.BitAndAssignWith.impl.Op.type.23c4ef.1 = struct_value () [symbolic]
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
// CHECK:STDOUT:   %BitAndAssignWith.type.bff: type = facet_type <@BitAndAssignWith, @BitAndAssignWith(%i32)> [concrete]
// CHECK:STDOUT:   %BitAndAssignWith.impl_witness.a7d: <witness> = impl_witness imports.%BitAndAssignWith.impl_witness_table, @Int.as.BitAndAssignWith.impl(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %BitAndAssign.facet.610: %BitAndAssign.type = facet_value %i32, (%BitAndAssignWith.impl_witness.a7d) [concrete]
// CHECK:STDOUT:   %a.param_patt.977: %pattern_type.7dc = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.b70: %pattern_type.7dc = wrapper_binding_pattern a, %a.param_patt.977 [concrete]
// CHECK:STDOUT:   %complete_type.cda: <witness> = complete_type_witness %BitAndWith.type.d29 [concrete]
// CHECK:STDOUT:   %complete_type.a56: <witness> = complete_type_witness %ptr.00e [concrete]
// CHECK:STDOUT:   %complete_type.397b: <witness> = complete_type_witness %BitAndAssignWith.type.5ad [concrete]
// CHECK:STDOUT:   %complete_type.92d: <witness> = complete_type_witness %BitAndWith.type.335 [concrete]
// CHECK:STDOUT:   %complete_type.320: <witness> = complete_type_witness %ptr.4a5 [concrete]
// CHECK:STDOUT:   %complete_type.e61: <witness> = complete_type_witness %BitAndAssignWith.type.f36 [concrete]
// CHECK:STDOUT:   %BitAndWith.facet.60a: %BitAndWith.type.f60 = facet_value %i32, (%BitAndWith.impl_witness.98b) [concrete]
// CHECK:STDOUT:   %BitAndWith.WithSelf.Op.type.390: type = fn_type @BitAndWith.WithSelf.Op, @BitAndWith.WithSelf(%i32, %BitAndWith.facet.60a) [concrete]
// CHECK:STDOUT:   %.0ab: type = fn_type_with_self_type %BitAndWith.WithSelf.Op.type.390, %BitAndWith.facet.60a [concrete]
// CHECK:STDOUT:   %Int.as.BitAndWith.impl.Op.specific_fn.207: <specific function> = specific_function %Int.as.BitAndWith.impl.Op.487, @Int.as.BitAndWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT:   %complete_type.1b1: <witness> = complete_type_witness %ptr.a17 [concrete]
// CHECK:STDOUT:   %BitAndAssignWith.assoc_type.875: type = assoc_entity_type @BitAndAssignWith, @BitAndAssignWith(%i32) [concrete]
// CHECK:STDOUT:   %assoc0.217: %BitAndAssignWith.assoc_type.875 = assoc_entity element0, imports.%Core.Op.ca4 [concrete]
// CHECK:STDOUT:   %complete_type.5f2: <witness> = complete_type_witness %BitAndAssignWith.type.bff [concrete]
// CHECK:STDOUT:   %BitAndAssignWith.facet.79a: %BitAndAssignWith.type.bff = facet_value %i32, (%BitAndAssignWith.impl_witness.a7d) [concrete]
// CHECK:STDOUT:   %BitAndAssignWith.WithSelf.Op.type.d43: type = fn_type @BitAndAssignWith.WithSelf.Op, @BitAndAssignWith.WithSelf(%i32, %BitAndAssignWith.facet.79a) [concrete]
// CHECK:STDOUT:   %.807: type = fn_type_with_self_type %BitAndAssignWith.WithSelf.Op.type.d43, %BitAndAssignWith.facet.79a [concrete]
// CHECK:STDOUT:   %Int.as.BitAndAssignWith.impl.Op.type.4f816f.2: type = fn_type @Int.as.BitAndAssignWith.impl.Op.1, @Int.as.BitAndAssignWith.impl(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %Int.as.BitAndAssignWith.impl.Op.d39193.2: %Int.as.BitAndAssignWith.impl.Op.type.4f816f.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.BitAndAssignWith.impl.Op.specific_fn.dc399d.1: <specific function> = specific_function %Int.as.BitAndAssignWith.impl.Op.d39193.2, @Int.as.BitAndAssignWith.impl.Op.1(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.0a8: @BitAndWith.WithSelf.%BitAndWith.assoc_type (%BitAndWith.assoc_type.6f3) = import_ref Core//prelude/operators/bitwise, loc{{\d+_\d+}}, loaded [symbolic = @BitAndWith.WithSelf.%assoc1 (constants.%assoc1.33d)]
// CHECK:STDOUT:   %Core.Op.d39: @BitAndWith.WithSelf.%BitAndWith.WithSelf.Op.type (%BitAndWith.WithSelf.Op.type.0a4) = import_ref Core//prelude/operators/bitwise, Op, loaded [symbolic = @BitAndWith.WithSelf.%BitAndWith.WithSelf.Op (constants.%BitAndWith.WithSelf.Op.9fb)]
// CHECK:STDOUT:   %Core.import_ref.8ab: @BitAndAssignWith.WithSelf.%BitAndAssignWith.assoc_type (%BitAndAssignWith.assoc_type.ac0) = import_ref Core//prelude/operators/bitwise, loc{{\d+_\d+}}, loaded [symbolic = @BitAndAssignWith.WithSelf.%assoc0 (constants.%assoc0.caf)]
// CHECK:STDOUT:   %Core.Op.ca4: @BitAndAssignWith.WithSelf.%BitAndAssignWith.WithSelf.Op.type (%BitAndAssignWith.WithSelf.Op.type.48c) = import_ref Core//prelude/operators/bitwise, Op, loaded [symbolic = @BitAndAssignWith.WithSelf.%BitAndAssignWith.WithSelf.Op (constants.%BitAndAssignWith.WithSelf.Op.284)]
// CHECK:STDOUT:   %Core.import_ref.3f9: type = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.BitAndWith.impl.804.%Int (constants.%Int.f670f2.1)]
// CHECK:STDOUT:   %Core.import_ref.fba: @Int.as.BitAndWith.impl.804.%Int.as.BitAndWith.impl.Op.type (%Int.as.BitAndWith.impl.Op.type.e84) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.BitAndWith.impl.804.%Int.as.BitAndWith.impl.Op (constants.%Int.as.BitAndWith.impl.Op.662)]
// CHECK:STDOUT:   %BitAndWith.impl_witness_table.017 = impl_witness_table (%Core.import_ref.3f9, %Core.import_ref.fba), @Int.as.BitAndWith.impl.804 [concrete]
// CHECK:STDOUT:   %Core.import_ref.dae: @Int.as.BitAndAssignWith.impl.%Int.as.BitAndAssignWith.impl.Op.type.2 (%Int.as.BitAndAssignWith.impl.Op.type.23c4ef.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.BitAndAssignWith.impl.%Int.as.BitAndAssignWith.impl.Op.2 (constants.%Int.as.BitAndAssignWith.impl.Op.67788d.1)]
// CHECK:STDOUT:   %BitAndAssignWith.impl_witness_table = impl_witness_table (%Core.import_ref.dae), @Int.as.BitAndAssignWith.impl [concrete]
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
// CHECK:STDOUT:   %impl.elem1: %.476 = impl_witness_access constants.%BitAndWith.impl_witness.17b, element1 [concrete = constants.%C.as.BitAndWith.impl.Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %a.ref, %impl.elem1
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %C.as.BitAndWith.impl.Op.call: init %C to %.loc28_26.1 = call %bound_method(%a.ref, %b.ref)
// CHECK:STDOUT:   return %C.as.BitAndWith.impl.Op.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @TestAssign(%a.param: %ptr.00e, %b.param: %C) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %ptr.00e = name_ref a, %a
// CHECK:STDOUT:   %.loc36: ref %C = deref %a.ref
// CHECK:STDOUT:   %b.ref: %C = name_ref b, %b
// CHECK:STDOUT:   %impl.elem0: %.0f9 = impl_witness_access constants.%BitAndAssignWith.impl_witness.0e7, element0 [concrete = constants.%C.as.BitAndAssignWith.impl.Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %.loc36, %impl.elem0
// CHECK:STDOUT:   %C.as.BitAndAssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method(%.loc36, %b.ref)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc36(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @TestNamedConstraintOp(%a.param: %D, %b.param: %D) -> out %return.param: %D {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %D = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %D = name_ref b, %b
// CHECK:STDOUT:   %impl.elem1: %.8bf = impl_witness_access constants.%BitAndWith.impl_witness.2f2, element1 [concrete = constants.%D.as.BitAndWith.impl.Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %a.ref, %impl.elem1
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %D.as.BitAndWith.impl.Op.call: init %D to %.loc51_41.1 = call %bound_method(%a.ref, %b.ref)
// CHECK:STDOUT:   return %D.as.BitAndWith.impl.Op.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @TestNamedConstraintAssign(%a.param: %ptr.4a5, %b.param: %D) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %ptr.4a5 = name_ref a, %a
// CHECK:STDOUT:   %.loc59: ref %D = deref %a.ref
// CHECK:STDOUT:   %b.ref: %D = name_ref b, %b
// CHECK:STDOUT:   %impl.elem0: %.0a8 = impl_witness_access constants.%BitAndAssignWith.impl_witness.224, element0 [concrete = constants.%D.as.BitAndAssignWith.impl.Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %.loc59, %impl.elem0
// CHECK:STDOUT:   %D.as.BitAndAssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method(%.loc59, %b.ref)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @TestGenericOp(%T.loc63_19.2: %BitAnd.type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %BitAndWith.type.loc65_12.2: type = facet_type <@BitAndWith, @BitAndWith(%T.as_type.loc63_37.1)> [symbolic = %BitAndWith.type.loc65_12.2 (constants.%BitAndWith.type.0cad82.2)]
// CHECK:STDOUT:   %require_complete.loc65: <witness> = require_complete_type %BitAndWith.type.loc65_12.2 [symbolic = %require_complete.loc65 (constants.%require_complete.fa4e24.2)]
// CHECK:STDOUT:   %BitAndWith.assoc_type: type = assoc_entity_type @BitAndWith, @BitAndWith(%T.as_type.loc63_37.1) [symbolic = %BitAndWith.assoc_type (constants.%BitAndWith.assoc_type.928d0e.2)]
// CHECK:STDOUT:   %assoc1: @TestGenericOp.%BitAndWith.assoc_type (%BitAndWith.assoc_type.928d0e.2) = assoc_entity element1, imports.%Core.Op.d39 [symbolic = %assoc1 (constants.%assoc1.211dcf.2)]
// CHECK:STDOUT:   %BitAndWith.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc63_19.1, @BitAndWith, @BitAndWith(%T.as_type.loc63_37.1) [symbolic = %BitAndWith.lookup_impl_witness (constants.%BitAndWith.lookup_impl_witness.750)]
// CHECK:STDOUT:   %BitAndWith.facet: @TestGenericOp.%BitAndWith.type.loc65_12.2 (%BitAndWith.type.0cad82.2) = facet_value %T.as_type.loc63_37.1, (%BitAndWith.lookup_impl_witness) [symbolic = %BitAndWith.facet (constants.%BitAndWith.facet.dd3)]
// CHECK:STDOUT:   %BitAndWith.WithSelf.Op.type: type = fn_type @BitAndWith.WithSelf.Op, @BitAndWith.WithSelf(%T.as_type.loc63_37.1, %BitAndWith.facet) [symbolic = %BitAndWith.WithSelf.Op.type (constants.%BitAndWith.WithSelf.Op.type.f7a)]
// CHECK:STDOUT:   %.loc65_12.2: type = fn_type_with_self_type %BitAndWith.WithSelf.Op.type, %BitAndWith.facet [symbolic = %.loc65_12.2 (constants.%.98a)]
// CHECK:STDOUT:   %impl.elem1.loc65_12.2: @TestGenericOp.%.loc65_12.2 (%.98a) = impl_witness_access %BitAndWith.lookup_impl_witness, element1 [symbolic = %impl.elem1.loc65_12.2 (constants.%impl.elem1.36d)]
// CHECK:STDOUT:   %specific_impl_fn.loc65_12.2: <specific function> = specific_impl_function %impl.elem1.loc65_12.2, @BitAndWith.WithSelf.Op(%T.as_type.loc63_37.1, %BitAndWith.facet) [symbolic = %specific_impl_fn.loc65_12.2 (constants.%specific_impl_fn.883)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: @TestGenericOp.%T.as_type.loc63_37.1 (%T.as_type.c79), %b.param: @TestGenericOp.%T.as_type.loc63_37.1 (%T.as_type.c79)) -> out %return.param: @TestGenericOp.%T.as_type.loc63_37.1 (%T.as_type.c79) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %a.ref: @TestGenericOp.%T.as_type.loc63_37.1 (%T.as_type.c79) = name_ref a, %a
// CHECK:STDOUT:     %b.ref: @TestGenericOp.%T.as_type.loc63_37.1 (%T.as_type.c79) = name_ref b, %b
// CHECK:STDOUT:     %BitAndWith.type.loc65_12.1: type = facet_type <@BitAndWith, @BitAndWith(constants.%T.as_type.c79)> [symbolic = %BitAndWith.type.loc65_12.2 (constants.%BitAndWith.type.0cad82.2)]
// CHECK:STDOUT:     %.loc65_12.1: @TestGenericOp.%BitAndWith.assoc_type (%BitAndWith.assoc_type.928d0e.2) = specific_constant imports.%Core.import_ref.0a8, @BitAndWith.WithSelf(constants.%T.as_type.c79, constants.%Self.8b0) [symbolic = %assoc1 (constants.%assoc1.211dcf.2)]
// CHECK:STDOUT:     %Op.ref: @TestGenericOp.%BitAndWith.assoc_type (%BitAndWith.assoc_type.928d0e.2) = name_ref Op, %.loc65_12.1 [symbolic = %assoc1 (constants.%assoc1.211dcf.2)]
// CHECK:STDOUT:     %impl.elem1.loc65_12.1: @TestGenericOp.%.loc65_12.2 (%.98a) = impl_witness_access constants.%BitAndWith.lookup_impl_witness.750, element1 [symbolic = %impl.elem1.loc65_12.2 (constants.%impl.elem1.36d)]
// CHECK:STDOUT:     %bound_method.loc65_12.1: <bound method> = bound_method %a.ref, %impl.elem1.loc65_12.1
// CHECK:STDOUT:     %specific_impl_fn.loc65_12.1: <specific function> = specific_impl_function %impl.elem1.loc65_12.1, @BitAndWith.WithSelf.Op(constants.%T.as_type.c79, constants.%BitAndWith.facet.dd3) [symbolic = %specific_impl_fn.loc65_12.2 (constants.%specific_impl_fn.883)]
// CHECK:STDOUT:     %bound_method.loc65_12.2: <bound method> = bound_method %a.ref, %specific_impl_fn.loc65_12.1
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %BitAndWith.WithSelf.Op.call: init @TestGenericOp.%T.as_type.loc63_37.1 (%T.as_type.c79) to %.loc63_49.1 = call %bound_method.loc65_12.2(%a.ref, %b.ref)
// CHECK:STDOUT:     return %BitAndWith.WithSelf.Op.call to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @TestGenericAssign(%T.loc69_23.2: %BitAndAssign.type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %BitAndAssignWith.type.loc71_6.2: type = facet_type <@BitAndAssignWith, @BitAndAssignWith(%T.as_type.loc69_48.1)> [symbolic = %BitAndAssignWith.type.loc71_6.2 (constants.%BitAndAssignWith.type.164672.2)]
// CHECK:STDOUT:   %require_complete.loc71: <witness> = require_complete_type %BitAndAssignWith.type.loc71_6.2 [symbolic = %require_complete.loc71 (constants.%require_complete.f72594.2)]
// CHECK:STDOUT:   %BitAndAssignWith.assoc_type: type = assoc_entity_type @BitAndAssignWith, @BitAndAssignWith(%T.as_type.loc69_48.1) [symbolic = %BitAndAssignWith.assoc_type (constants.%BitAndAssignWith.assoc_type.32100a.2)]
// CHECK:STDOUT:   %assoc0: @TestGenericAssign.%BitAndAssignWith.assoc_type (%BitAndAssignWith.assoc_type.32100a.2) = assoc_entity element0, imports.%Core.Op.ca4 [symbolic = %assoc0 (constants.%assoc0.0c73f7.2)]
// CHECK:STDOUT:   %BitAndAssignWith.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc69_23.1, @BitAndAssignWith, @BitAndAssignWith(%T.as_type.loc69_48.1) [symbolic = %BitAndAssignWith.lookup_impl_witness (constants.%BitAndAssignWith.lookup_impl_witness)]
// CHECK:STDOUT:   %BitAndAssignWith.facet: @TestGenericAssign.%BitAndAssignWith.type.loc71_6.2 (%BitAndAssignWith.type.164672.2) = facet_value %T.as_type.loc69_48.1, (%BitAndAssignWith.lookup_impl_witness) [symbolic = %BitAndAssignWith.facet (constants.%BitAndAssignWith.facet.6ae)]
// CHECK:STDOUT:   %BitAndAssignWith.WithSelf.Op.type: type = fn_type @BitAndAssignWith.WithSelf.Op, @BitAndAssignWith.WithSelf(%T.as_type.loc69_48.1, %BitAndAssignWith.facet) [symbolic = %BitAndAssignWith.WithSelf.Op.type (constants.%BitAndAssignWith.WithSelf.Op.type.3c5)]
// CHECK:STDOUT:   %.loc71_6.2: type = fn_type_with_self_type %BitAndAssignWith.WithSelf.Op.type, %BitAndAssignWith.facet [symbolic = %.loc71_6.2 (constants.%.aaa)]
// CHECK:STDOUT:   %impl.elem0.loc71_6.2: @TestGenericAssign.%.loc71_6.2 (%.aaa) = impl_witness_access %BitAndAssignWith.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc71_6.2 (constants.%impl.elem0.edd)]
// CHECK:STDOUT:   %specific_impl_fn.loc71_6.2: <specific function> = specific_impl_function %impl.elem0.loc71_6.2, @BitAndAssignWith.WithSelf.Op(%T.as_type.loc69_48.1, %BitAndAssignWith.facet) [symbolic = %specific_impl_fn.loc71_6.2 (constants.%specific_impl_fn.c1d)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: @TestGenericAssign.%ptr.loc69_48.1 (%ptr.cfa), %b.param: @TestGenericAssign.%T.as_type.loc69_48.1 (%T.as_type.bd2)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %a.ref: @TestGenericAssign.%ptr.loc69_48.1 (%ptr.cfa) = name_ref a, %a
// CHECK:STDOUT:     %.loc71_3: ref @TestGenericAssign.%T.as_type.loc69_48.1 (%T.as_type.bd2) = deref %a.ref
// CHECK:STDOUT:     %b.ref: @TestGenericAssign.%T.as_type.loc69_48.1 (%T.as_type.bd2) = name_ref b, %b
// CHECK:STDOUT:     %BitAndAssignWith.type.loc71_6.1: type = facet_type <@BitAndAssignWith, @BitAndAssignWith(constants.%T.as_type.bd2)> [symbolic = %BitAndAssignWith.type.loc71_6.2 (constants.%BitAndAssignWith.type.164672.2)]
// CHECK:STDOUT:     %.loc71_6.1: @TestGenericAssign.%BitAndAssignWith.assoc_type (%BitAndAssignWith.assoc_type.32100a.2) = specific_constant imports.%Core.import_ref.8ab, @BitAndAssignWith.WithSelf(constants.%T.as_type.bd2, constants.%Self.5d4) [symbolic = %assoc0 (constants.%assoc0.0c73f7.2)]
// CHECK:STDOUT:     %Op.ref: @TestGenericAssign.%BitAndAssignWith.assoc_type (%BitAndAssignWith.assoc_type.32100a.2) = name_ref Op, %.loc71_6.1 [symbolic = %assoc0 (constants.%assoc0.0c73f7.2)]
// CHECK:STDOUT:     %impl.elem0.loc71_6.1: @TestGenericAssign.%.loc71_6.2 (%.aaa) = impl_witness_access constants.%BitAndAssignWith.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc71_6.2 (constants.%impl.elem0.edd)]
// CHECK:STDOUT:     %bound_method.loc71_6.1: <bound method> = bound_method %.loc71_3, %impl.elem0.loc71_6.1
// CHECK:STDOUT:     %specific_impl_fn.loc71_6.1: <specific function> = specific_impl_function %impl.elem0.loc71_6.1, @BitAndAssignWith.WithSelf.Op(constants.%T.as_type.bd2, constants.%BitAndAssignWith.facet.6ae) [symbolic = %specific_impl_fn.loc71_6.2 (constants.%specific_impl_fn.c1d)]
// CHECK:STDOUT:     %bound_method.loc71_6.2: <bound method> = bound_method %.loc71_3, %specific_impl_fn.loc71_6.1
// CHECK:STDOUT:     %BitAndAssignWith.WithSelf.Op.call: init %empty_tuple.type = call %bound_method.loc71_6.2(%.loc71_3, %b.ref)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericOp(constants.%T.136) {
// CHECK:STDOUT:   %T.patt.loc63_19.2 => constants.%T.patt.407
// CHECK:STDOUT:   %T.loc63_19.1 => constants.%T.136
// CHECK:STDOUT:   %T.as_type.loc63_37.1 => constants.%T.as_type.c79
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.0de
// CHECK:STDOUT:   %a.param_patt.loc63_35.2 => constants.%a.param_patt.37d
// CHECK:STDOUT:   %a.patt.loc63_35.2 => constants.%a.patt.3d8
// CHECK:STDOUT:   %b.param_patt.loc63_41.2 => constants.%b.param_patt.41c
// CHECK:STDOUT:   %b.patt.loc63_41.2 => constants.%b.patt.fdf
// CHECK:STDOUT:   %.loc63_49.2 => constants.%.585
// CHECK:STDOUT:   %return.param_patt.loc63_49.2 => constants.%return.param_patt.909
// CHECK:STDOUT:   %return.patt.loc63_46.2 => constants.%return.patt.624
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericAssign(constants.%T.6e8) {
// CHECK:STDOUT:   %T.patt.loc69_23.2 => constants.%T.patt.afc
// CHECK:STDOUT:   %T.loc69_23.1 => constants.%T.6e8
// CHECK:STDOUT:   %T.as_type.loc69_48.1 => constants.%T.as_type.bd2
// CHECK:STDOUT:   %ptr.loc69_48.1 => constants.%ptr.cfa
// CHECK:STDOUT:   %pattern_type.loc69_45 => constants.%pattern_type.65f
// CHECK:STDOUT:   %a.param_patt.loc69_45.2 => constants.%a.param_patt.f99
// CHECK:STDOUT:   %a.patt.loc69_45.2 => constants.%a.patt.08e
// CHECK:STDOUT:   %pattern_type.loc69_52 => constants.%pattern_type.1d0
// CHECK:STDOUT:   %b.param_patt.loc69_52.2 => constants.%b.param_patt.22f
// CHECK:STDOUT:   %b.patt.loc69_52.2 => constants.%b.patt.f97
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericOp(constants.%BitAnd.facet.edf) {
// CHECK:STDOUT:   %T.patt.loc63_19.2 => constants.%T.patt.407
// CHECK:STDOUT:   %T.loc63_19.1 => constants.%BitAnd.facet.edf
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
// CHECK:STDOUT:   %BitAndWith.type.loc65_12.2 => constants.%BitAndWith.type.d29
// CHECK:STDOUT:   %require_complete.loc65 => constants.%complete_type.cda
// CHECK:STDOUT:   %BitAndWith.assoc_type => constants.%BitAndWith.assoc_type.409
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.5ea
// CHECK:STDOUT:   %BitAndWith.lookup_impl_witness => constants.%BitAndWith.impl_witness.17b
// CHECK:STDOUT:   %BitAndWith.facet => constants.%BitAndWith.facet.921
// CHECK:STDOUT:   %BitAndWith.WithSelf.Op.type => constants.%BitAndWith.WithSelf.Op.type.3f0
// CHECK:STDOUT:   %.loc65_12.2 => constants.%.476
// CHECK:STDOUT:   %impl.elem1.loc65_12.2 => constants.%C.as.BitAndWith.impl.Op
// CHECK:STDOUT:   %specific_impl_fn.loc65_12.2 => constants.%C.as.BitAndWith.impl.Op
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericAssign(constants.%BitAndAssign.facet.8bd) {
// CHECK:STDOUT:   %T.patt.loc69_23.2 => constants.%T.patt.afc
// CHECK:STDOUT:   %T.loc69_23.1 => constants.%BitAndAssign.facet.8bd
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
// CHECK:STDOUT:   %BitAndAssignWith.type.loc71_6.2 => constants.%BitAndAssignWith.type.5ad
// CHECK:STDOUT:   %require_complete.loc71 => constants.%complete_type.397b
// CHECK:STDOUT:   %BitAndAssignWith.assoc_type => constants.%BitAndAssignWith.assoc_type.c8f
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.768
// CHECK:STDOUT:   %BitAndAssignWith.lookup_impl_witness => constants.%BitAndAssignWith.impl_witness.0e7
// CHECK:STDOUT:   %BitAndAssignWith.facet => constants.%BitAndAssignWith.facet.289
// CHECK:STDOUT:   %BitAndAssignWith.WithSelf.Op.type => constants.%BitAndAssignWith.WithSelf.Op.type.a0e
// CHECK:STDOUT:   %.loc71_6.2 => constants.%.0f9
// CHECK:STDOUT:   %impl.elem0.loc71_6.2 => constants.%C.as.BitAndAssignWith.impl.Op
// CHECK:STDOUT:   %specific_impl_fn.loc71_6.2 => constants.%C.as.BitAndAssignWith.impl.Op
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericOp(constants.%BitAnd.facet.479) {
// CHECK:STDOUT:   %T.patt.loc63_19.2 => constants.%T.patt.407
// CHECK:STDOUT:   %T.loc63_19.1 => constants.%BitAnd.facet.479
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
// CHECK:STDOUT:   %BitAndWith.type.loc65_12.2 => constants.%BitAndWith.type.335
// CHECK:STDOUT:   %require_complete.loc65 => constants.%complete_type.92d
// CHECK:STDOUT:   %BitAndWith.assoc_type => constants.%BitAndWith.assoc_type.aa1
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.3a7
// CHECK:STDOUT:   %BitAndWith.lookup_impl_witness => constants.%BitAndWith.impl_witness.2f2
// CHECK:STDOUT:   %BitAndWith.facet => constants.%BitAndWith.facet.cef
// CHECK:STDOUT:   %BitAndWith.WithSelf.Op.type => constants.%BitAndWith.WithSelf.Op.type.618
// CHECK:STDOUT:   %.loc65_12.2 => constants.%.8bf
// CHECK:STDOUT:   %impl.elem1.loc65_12.2 => constants.%D.as.BitAndWith.impl.Op
// CHECK:STDOUT:   %specific_impl_fn.loc65_12.2 => constants.%D.as.BitAndWith.impl.Op
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericAssign(constants.%BitAndAssign.facet.de6) {
// CHECK:STDOUT:   %T.patt.loc69_23.2 => constants.%T.patt.afc
// CHECK:STDOUT:   %T.loc69_23.1 => constants.%BitAndAssign.facet.de6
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
// CHECK:STDOUT:   %BitAndAssignWith.type.loc71_6.2 => constants.%BitAndAssignWith.type.f36
// CHECK:STDOUT:   %require_complete.loc71 => constants.%complete_type.e61
// CHECK:STDOUT:   %BitAndAssignWith.assoc_type => constants.%BitAndAssignWith.assoc_type.dd9
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.f81
// CHECK:STDOUT:   %BitAndAssignWith.lookup_impl_witness => constants.%BitAndAssignWith.impl_witness.224
// CHECK:STDOUT:   %BitAndAssignWith.facet => constants.%BitAndAssignWith.facet.695
// CHECK:STDOUT:   %BitAndAssignWith.WithSelf.Op.type => constants.%BitAndAssignWith.WithSelf.Op.type.463
// CHECK:STDOUT:   %.loc71_6.2 => constants.%.0a8
// CHECK:STDOUT:   %impl.elem0.loc71_6.2 => constants.%D.as.BitAndAssignWith.impl.Op
// CHECK:STDOUT:   %specific_impl_fn.loc71_6.2 => constants.%D.as.BitAndAssignWith.impl.Op
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericOp(constants.%BitAnd.facet.6ed) {
// CHECK:STDOUT:   %T.patt.loc63_19.2 => constants.%T.patt.407
// CHECK:STDOUT:   %T.loc63_19.1 => constants.%BitAnd.facet.6ed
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
// CHECK:STDOUT:   %BitAndWith.type.loc65_12.2 => constants.%BitAndWith.type.f60
// CHECK:STDOUT:   %require_complete.loc65 => constants.%complete_type.45e
// CHECK:STDOUT:   %BitAndWith.assoc_type => constants.%BitAndWith.assoc_type.4cc
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.d36
// CHECK:STDOUT:   %BitAndWith.lookup_impl_witness => constants.%BitAndWith.impl_witness.98b
// CHECK:STDOUT:   %BitAndWith.facet => constants.%BitAndWith.facet.60a
// CHECK:STDOUT:   %BitAndWith.WithSelf.Op.type => constants.%BitAndWith.WithSelf.Op.type.390
// CHECK:STDOUT:   %.loc65_12.2 => constants.%.0ab
// CHECK:STDOUT:   %impl.elem1.loc65_12.2 => constants.%Int.as.BitAndWith.impl.Op.487
// CHECK:STDOUT:   %specific_impl_fn.loc65_12.2 => constants.%Int.as.BitAndWith.impl.Op.specific_fn.207
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericAssign(constants.%BitAndAssign.facet.610) {
// CHECK:STDOUT:   %T.patt.loc69_23.2 => constants.%T.patt.afc
// CHECK:STDOUT:   %T.loc69_23.1 => constants.%BitAndAssign.facet.610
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
// CHECK:STDOUT:   %BitAndAssignWith.type.loc71_6.2 => constants.%BitAndAssignWith.type.bff
// CHECK:STDOUT:   %require_complete.loc71 => constants.%complete_type.5f2
// CHECK:STDOUT:   %BitAndAssignWith.assoc_type => constants.%BitAndAssignWith.assoc_type.875
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.217
// CHECK:STDOUT:   %BitAndAssignWith.lookup_impl_witness => constants.%BitAndAssignWith.impl_witness.a7d
// CHECK:STDOUT:   %BitAndAssignWith.facet => constants.%BitAndAssignWith.facet.79a
// CHECK:STDOUT:   %BitAndAssignWith.WithSelf.Op.type => constants.%BitAndAssignWith.WithSelf.Op.type.d43
// CHECK:STDOUT:   %.loc71_6.2 => constants.%.807
// CHECK:STDOUT:   %impl.elem0.loc71_6.2 => constants.%Int.as.BitAndAssignWith.impl.Op.d39193.2
// CHECK:STDOUT:   %specific_impl_fn.loc71_6.2 => constants.%Int.as.BitAndAssignWith.impl.Op.specific_fn.dc399d.1
// CHECK:STDOUT: }
// CHECK:STDOUT:
