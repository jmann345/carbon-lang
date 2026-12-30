// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/operators/overloaded/add.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/operators/overloaded/add.carbon

// This file was generated from binary_op.carbon.tmpl. Run make_tests.sh to regenerate.

package User;

class C {};

impl C as Core.AddWith(C) where .Result = C {
  fn Op(unused self: C, unused other: C) -> C {
    return {};
  }
}
impl C as Core.AddAssignWith(C) {
  fn Op(unused ref self: C, unused other: C) {}
}

fn TestOp(a: C, b: C) -> C {
  //@dump-sem-ir-begin
  return a + b;
  //@dump-sem-ir-end
}

fn TestAssign(a: C*, b: C) {
  //@dump-sem-ir-begin
  *a += b;
  //@dump-sem-ir-end
}

class D {};

impl D as Core.Add {
  fn Op(unused self: D, unused other: D) -> D {
    return {};
  }
}
impl D as Core.AddAssign {
  fn Op(unused ref self: D, unused other: D) {}
}

fn TestNamedConstraintOp(a: D, b: D) -> D {
  //@dump-sem-ir-begin
  return a + b;
  //@dump-sem-ir-end
}

fn TestNamedConstraintAssign(a: D*, b: D) {
  //@dump-sem-ir-begin
  *a += b;
  //@dump-sem-ir-end
}

fn TestGenericOp[T: Core.Add](a: T, b: T) -> T {
  //@dump-sem-ir-begin
  return a + b;
  //@dump-sem-ir-end
}

fn TestGenericAssign[T: Core.AddAssign](a: T*, b: T) {
  //@dump-sem-ir-begin
  *a += b;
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

// CHECK:STDOUT: --- add.carbon = $add
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type.357: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Other: type = symbolic_binding Other, 0 [symbolic]
// CHECK:STDOUT:   %AddWith.type.2223cb.1: type = facet_type <@AddWith, @AddWith(%Other)> [symbolic]
// CHECK:STDOUT:   %Self.fa2aec.1: %AddWith.type.2223cb.1 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %AddWith.assoc_type.ee893a.1: type = assoc_entity_type @AddWith, @AddWith(%Other) [symbolic]
// CHECK:STDOUT:   %assoc1.247cba.1: %AddWith.assoc_type.ee893a.1 = assoc_entity element1, imports.%Core.Op.e04 [symbolic]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.ce5: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%Other, %Self.fa2aec.1) [symbolic]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.675: %AddWith.WithSelf.Op.type.ce5 = struct_value () [symbolic]
// CHECK:STDOUT:   %AddWith.type.54b: type = facet_type <@AddWith, @AddWith(%C)> [concrete]
// CHECK:STDOUT:   %AddWith.assoc_type.d7a: type = assoc_entity_type @AddWith, @AddWith(%C) [concrete]
// CHECK:STDOUT:   %assoc1.a67: %AddWith.assoc_type.d7a = assoc_entity element1, imports.%Core.Op.e04 [concrete]
// CHECK:STDOUT:   %AddWith.impl_witness.b0e: <witness> = impl_witness @C.as.AddWith.impl.%AddWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.4a7: type = pattern_type %C [concrete]
// CHECK:STDOUT:   %.79c: Core.Form = init_form %C [concrete]
// CHECK:STDOUT:   %return.param_patt.415: %pattern_type.4a7 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.340: %pattern_type.4a7 = return_slot_pattern %return.param_patt.415, %C [concrete]
// CHECK:STDOUT:   %C.as.AddWith.impl.Op.type: type = fn_type @C.as.AddWith.impl.Op [concrete]
// CHECK:STDOUT:   %C.as.AddWith.impl.Op: %C.as.AddWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %AddWith.facet.da5: %AddWith.type.54b = facet_value %C, (%AddWith.impl_witness.b0e) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.a03: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%C, %AddWith.facet.da5) [concrete]
// CHECK:STDOUT:   %AddAssignWith.type.fe89b4.1: type = facet_type <@AddAssignWith, @AddAssignWith(%Other)> [symbolic]
// CHECK:STDOUT:   %Self.785b12.1: %AddAssignWith.type.fe89b4.1 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %AddAssignWith.assoc_type.698: type = assoc_entity_type @AddAssignWith, @AddAssignWith(%Other) [symbolic]
// CHECK:STDOUT:   %assoc0.530: %AddAssignWith.assoc_type.698 = assoc_entity element0, imports.%Core.Op.061 [symbolic]
// CHECK:STDOUT:   %AddAssignWith.WithSelf.Op.type.48b: type = fn_type @AddAssignWith.WithSelf.Op, @AddAssignWith.WithSelf(%Other, %Self.785b12.1) [symbolic]
// CHECK:STDOUT:   %AddAssignWith.WithSelf.Op.02c: %AddAssignWith.WithSelf.Op.type.48b = struct_value () [symbolic]
// CHECK:STDOUT:   %AddAssignWith.type.efd: type = facet_type <@AddAssignWith, @AddAssignWith(%C)> [concrete]
// CHECK:STDOUT:   %AddAssignWith.impl_witness.a04: <witness> = impl_witness @C.as.AddAssignWith.impl.%AddAssignWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %AddAssignWith.assoc_type.a0e: type = assoc_entity_type @AddAssignWith, @AddAssignWith(%C) [concrete]
// CHECK:STDOUT:   %assoc0.433: %AddAssignWith.assoc_type.a0e = assoc_entity element0, imports.%Core.Op.061 [concrete]
// CHECK:STDOUT:   %C.as.AddAssignWith.impl.Op.type: type = fn_type @C.as.AddAssignWith.impl.Op [concrete]
// CHECK:STDOUT:   %C.as.AddAssignWith.impl.Op: %C.as.AddAssignWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %AddAssignWith.facet.456: %AddAssignWith.type.efd = facet_value %C, (%AddAssignWith.impl_witness.a04) [concrete]
// CHECK:STDOUT:   %AddAssignWith.WithSelf.Op.type.e60: type = fn_type @AddAssignWith.WithSelf.Op, @AddAssignWith.WithSelf(%C, %AddAssignWith.facet.456) [concrete]
// CHECK:STDOUT:   %a.param_patt.2a5: %pattern_type.4a7 = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.a30: %pattern_type.4a7 = wrapper_binding_pattern a, %a.param_patt.2a5 [concrete]
// CHECK:STDOUT:   %b.param_patt.45f: %pattern_type.4a7 = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.562: %pattern_type.4a7 = wrapper_binding_pattern b, %b.param_patt.45f [concrete]
// CHECK:STDOUT:   %.370: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.a03, %AddWith.facet.da5 [concrete]
// CHECK:STDOUT:   %ptr.00e: type = ptr_type %C [concrete]
// CHECK:STDOUT:   %pattern_type.842: type = pattern_type %ptr.00e [concrete]
// CHECK:STDOUT:   %a.param_patt.4fa: %pattern_type.842 = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.eba: %pattern_type.842 = wrapper_binding_pattern a, %a.param_patt.4fa [concrete]
// CHECK:STDOUT:   %.287: type = fn_type_with_self_type %AddAssignWith.WithSelf.Op.type.e60, %AddAssignWith.facet.456 [concrete]
// CHECK:STDOUT:   %D: type = class_type @D [concrete]
// CHECK:STDOUT:   %Add.type: type = facet_type <@Add> [concrete]
// CHECK:STDOUT:   %AddWith.impl_witness.d49: <witness> = impl_witness @D.as.AddWith.impl.%AddWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.331: type = pattern_type %D [concrete]
// CHECK:STDOUT:   %.84d: Core.Form = init_form %D [concrete]
// CHECK:STDOUT:   %return.param_patt.835: %pattern_type.331 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.5ef: %pattern_type.331 = return_slot_pattern %return.param_patt.835, %D [concrete]
// CHECK:STDOUT:   %D.as.AddWith.impl.Op.type: type = fn_type @D.as.AddWith.impl.Op [concrete]
// CHECK:STDOUT:   %D.as.AddWith.impl.Op: %D.as.AddWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %AddWith.type.ceb: type = facet_type <@AddWith, @AddWith(%D)> [concrete]
// CHECK:STDOUT:   %AddWith.facet.bc4: %AddWith.type.ceb = facet_value %D, (%AddWith.impl_witness.d49) [concrete]
// CHECK:STDOUT:   %AddWith.assoc_type.805: type = assoc_entity_type @AddWith, @AddWith(%D) [concrete]
// CHECK:STDOUT:   %assoc1.254: %AddWith.assoc_type.805 = assoc_entity element1, imports.%Core.Op.e04 [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.a70: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%D, %AddWith.facet.bc4) [concrete]
// CHECK:STDOUT:   %AddAssign.type: type = facet_type <@AddAssign> [concrete]
// CHECK:STDOUT:   %AddAssignWith.impl_witness.068: <witness> = impl_witness @D.as.AddAssignWith.impl.%AddAssignWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %D.as.AddAssignWith.impl.Op.type: type = fn_type @D.as.AddAssignWith.impl.Op [concrete]
// CHECK:STDOUT:   %D.as.AddAssignWith.impl.Op: %D.as.AddAssignWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %AddAssignWith.type.4ae: type = facet_type <@AddAssignWith, @AddAssignWith(%D)> [concrete]
// CHECK:STDOUT:   %AddAssignWith.facet.119: %AddAssignWith.type.4ae = facet_value %D, (%AddAssignWith.impl_witness.068) [concrete]
// CHECK:STDOUT:   %AddAssignWith.assoc_type.fe5: type = assoc_entity_type @AddAssignWith, @AddAssignWith(%D) [concrete]
// CHECK:STDOUT:   %assoc0.101: %AddAssignWith.assoc_type.fe5 = assoc_entity element0, imports.%Core.Op.061 [concrete]
// CHECK:STDOUT:   %AddAssignWith.WithSelf.Op.type.901: type = fn_type @AddAssignWith.WithSelf.Op, @AddAssignWith.WithSelf(%D, %AddAssignWith.facet.119) [concrete]
// CHECK:STDOUT:   %a.param_patt.d0e: %pattern_type.331 = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.ec5: %pattern_type.331 = wrapper_binding_pattern a, %a.param_patt.d0e [concrete]
// CHECK:STDOUT:   %b.param_patt.110: %pattern_type.331 = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.14c: %pattern_type.331 = wrapper_binding_pattern b, %b.param_patt.110 [concrete]
// CHECK:STDOUT:   %.d9a: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.a70, %AddWith.facet.bc4 [concrete]
// CHECK:STDOUT:   %ptr.4a5: type = ptr_type %D [concrete]
// CHECK:STDOUT:   %pattern_type.ceb: type = pattern_type %ptr.4a5 [concrete]
// CHECK:STDOUT:   %a.param_patt.609: %pattern_type.ceb = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.fac: %pattern_type.ceb = wrapper_binding_pattern a, %a.param_patt.609 [concrete]
// CHECK:STDOUT:   %.001: type = fn_type_with_self_type %AddAssignWith.WithSelf.Op.type.901, %AddAssignWith.facet.119 [concrete]
// CHECK:STDOUT:   %pattern_type.9b5: type = pattern_type %Add.type [concrete]
// CHECK:STDOUT:   %T.patt.4d2: %pattern_type.9b5 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.745: %Add.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.b9f: type = facet_access_type %T.745 [symbolic]
// CHECK:STDOUT:   %pattern_type.b50: type = pattern_type %T.as_type.b9f [symbolic]
// CHECK:STDOUT:   %a.param_patt.e87: %pattern_type.b50 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %a.patt.362: %pattern_type.b50 = wrapper_binding_pattern a, %a.param_patt.e87 [symbolic]
// CHECK:STDOUT:   %b.param_patt.b05: %pattern_type.b50 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %b.patt.464: %pattern_type.b50 = wrapper_binding_pattern b, %b.param_patt.b05 [symbolic]
// CHECK:STDOUT:   %.966: Core.Form = init_form %T.as_type.b9f [symbolic]
// CHECK:STDOUT:   %return.param_patt.c24: %pattern_type.b50 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.f67: %pattern_type.b50 = return_slot_pattern %return.param_patt.c24, %T.as_type.b9f [symbolic]
// CHECK:STDOUT:   %AddWith.type.5320c0.2: type = facet_type <@AddWith, @AddWith(%T.as_type.b9f)> [symbolic]
// CHECK:STDOUT:   %AddWith.assoc_type.f864d6.2: type = assoc_entity_type @AddWith, @AddWith(%T.as_type.b9f) [symbolic]
// CHECK:STDOUT:   %assoc1.19b6f3.2: %AddWith.assoc_type.f864d6.2 = assoc_entity element1, imports.%Core.Op.e04 [symbolic]
// CHECK:STDOUT:   %require_complete.3de539.2: <witness> = require_complete_type %AddWith.type.5320c0.2 [symbolic]
// CHECK:STDOUT:   %AddWith.lookup_impl_witness.44f: <witness> = lookup_impl_witness %T.745, @AddWith, @AddWith(%T.as_type.b9f) [symbolic]
// CHECK:STDOUT:   %AddWith.facet.2a9: %AddWith.type.5320c0.2 = facet_value %T.as_type.b9f, (%AddWith.lookup_impl_witness.44f) [symbolic]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.ce9: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%T.as_type.b9f, %AddWith.facet.2a9) [symbolic]
// CHECK:STDOUT:   %.077: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.ce9, %AddWith.facet.2a9 [symbolic]
// CHECK:STDOUT:   %impl.elem1.600: %.077 = impl_witness_access %AddWith.lookup_impl_witness.44f, element1 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.1ff: <specific function> = specific_impl_function %impl.elem1.600, @AddWith.WithSelf.Op(%T.as_type.b9f, %AddWith.facet.2a9) [symbolic]
// CHECK:STDOUT:   %pattern_type.a377: type = pattern_type %AddAssign.type [concrete]
// CHECK:STDOUT:   %T.patt.511: %pattern_type.a377 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.3c7: %AddAssign.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.f18: type = facet_access_type %T.3c7 [symbolic]
// CHECK:STDOUT:   %ptr.058: type = ptr_type %T.as_type.f18 [symbolic]
// CHECK:STDOUT:   %pattern_type.08d: type = pattern_type %ptr.058 [symbolic]
// CHECK:STDOUT:   %a.param_patt.c82: %pattern_type.08d = value_param_pattern [symbolic]
// CHECK:STDOUT:   %a.patt.e9d: %pattern_type.08d = wrapper_binding_pattern a, %a.param_patt.c82 [symbolic]
// CHECK:STDOUT:   %pattern_type.cbd: type = pattern_type %T.as_type.f18 [symbolic]
// CHECK:STDOUT:   %b.param_patt.597: %pattern_type.cbd = value_param_pattern [symbolic]
// CHECK:STDOUT:   %b.patt.8e0: %pattern_type.cbd = wrapper_binding_pattern b, %b.param_patt.597 [symbolic]
// CHECK:STDOUT:   %AddAssignWith.type.269c22.2: type = facet_type <@AddAssignWith, @AddAssignWith(%T.as_type.f18)> [symbolic]
// CHECK:STDOUT:   %AddAssignWith.assoc_type.2ad3a3.2: type = assoc_entity_type @AddAssignWith, @AddAssignWith(%T.as_type.f18) [symbolic]
// CHECK:STDOUT:   %assoc0.b4d5ec.2: %AddAssignWith.assoc_type.2ad3a3.2 = assoc_entity element0, imports.%Core.Op.061 [symbolic]
// CHECK:STDOUT:   %require_complete.7d30ad.2: <witness> = require_complete_type %AddAssignWith.type.269c22.2 [symbolic]
// CHECK:STDOUT:   %AddAssignWith.lookup_impl_witness: <witness> = lookup_impl_witness %T.3c7, @AddAssignWith, @AddAssignWith(%T.as_type.f18) [symbolic]
// CHECK:STDOUT:   %AddAssignWith.facet.8d7: %AddAssignWith.type.269c22.2 = facet_value %T.as_type.f18, (%AddAssignWith.lookup_impl_witness) [symbolic]
// CHECK:STDOUT:   %AddAssignWith.WithSelf.Op.type.887: type = fn_type @AddAssignWith.WithSelf.Op, @AddAssignWith.WithSelf(%T.as_type.f18, %AddAssignWith.facet.8d7) [symbolic]
// CHECK:STDOUT:   %.e9a: type = fn_type_with_self_type %AddAssignWith.WithSelf.Op.type.887, %AddAssignWith.facet.8d7 [symbolic]
// CHECK:STDOUT:   %impl.elem0.eac: %.e9a = impl_witness_access %AddAssignWith.lookup_impl_witness, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.270: <specific function> = specific_impl_function %impl.elem0.eac, @AddAssignWith.WithSelf.Op(%T.as_type.f18, %AddAssignWith.facet.8d7) [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Int.f670f2.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.7dc: type = pattern_type %ptr.a17 [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %Add.facet.124: %Add.type = facet_value %C, (%AddWith.impl_witness.b0e) [concrete]
// CHECK:STDOUT:   %AddAssign.facet.842: %AddAssign.type = facet_value %C, (%AddAssignWith.impl_witness.a04) [concrete]
// CHECK:STDOUT:   %Add.facet.025: %Add.type = facet_value %D, (%AddWith.impl_witness.d49) [concrete]
// CHECK:STDOUT:   %AddAssign.facet.a6f: %AddAssign.type = facet_value %D, (%AddAssignWith.impl_witness.068) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.bd5: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.05a(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.339: %Int.as.AddWith.impl.Op.type.bd5 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.7163d0.1: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.f670f2.1)> [symbolic]
// CHECK:STDOUT:   %U.51d: %ImplicitAs.type.7163d0.1 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %AddWith.type.5d6: type = facet_type <@AddWith, @AddWith(%i32)> [concrete]
// CHECK:STDOUT:   %AddWith.assoc_type.ddd: type = assoc_entity_type @AddWith, @AddWith(%i32) [concrete]
// CHECK:STDOUT:   %assoc1.d5c: %AddWith.assoc_type.ddd = assoc_entity element1, imports.%Core.Op.e04 [concrete]
// CHECK:STDOUT:   %complete_type.931: <witness> = complete_type_witness %AddWith.type.5d6 [concrete]
// CHECK:STDOUT:   %AddWith.impl_witness.abf: <witness> = impl_witness imports.%AddWith.impl_witness_table.f9e, @Int.as.AddWith.impl.05a(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.85f: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.05a(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.e4c: %Int.as.AddWith.impl.Op.type.85f = struct_value () [concrete]
// CHECK:STDOUT:   %Add.facet.84e: %Add.type = facet_value %i32, (%AddWith.impl_witness.abf) [concrete]
// CHECK:STDOUT:   %a.param_patt.076: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.96f: %pattern_type.d94 = wrapper_binding_pattern a, %a.param_patt.076 [concrete]
// CHECK:STDOUT:   %b.param_patt.1a2: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.3ca: %pattern_type.d94 = wrapper_binding_pattern b, %b.param_patt.1a2 [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.type.4b4882.1: type = fn_type @Int.as.AddAssignWith.impl.Op.1, @Int.as.AddAssignWith.impl(%N, %U.51d) [symbolic]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.b7ae8f.1: %Int.as.AddAssignWith.impl.Op.type.4b4882.1 = struct_value () [symbolic]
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
// CHECK:STDOUT:   %AddAssignWith.type.243: type = facet_type <@AddAssignWith, @AddAssignWith(%i32)> [concrete]
// CHECK:STDOUT:   %AddAssignWith.impl_witness.1e3: <witness> = impl_witness imports.%AddAssignWith.impl_witness_table.158, @Int.as.AddAssignWith.impl(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %AddAssign.facet.85d: %AddAssign.type = facet_value %i32, (%AddAssignWith.impl_witness.1e3) [concrete]
// CHECK:STDOUT:   %a.param_patt.977: %pattern_type.7dc = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.b70: %pattern_type.7dc = wrapper_binding_pattern a, %a.param_patt.977 [concrete]
// CHECK:STDOUT:   %complete_type.150: <witness> = complete_type_witness %AddWith.type.54b [concrete]
// CHECK:STDOUT:   %complete_type.a56: <witness> = complete_type_witness %ptr.00e [concrete]
// CHECK:STDOUT:   %complete_type.559: <witness> = complete_type_witness %AddAssignWith.type.efd [concrete]
// CHECK:STDOUT:   %complete_type.770: <witness> = complete_type_witness %AddWith.type.ceb [concrete]
// CHECK:STDOUT:   %complete_type.320: <witness> = complete_type_witness %ptr.4a5 [concrete]
// CHECK:STDOUT:   %complete_type.a17: <witness> = complete_type_witness %AddAssignWith.type.4ae [concrete]
// CHECK:STDOUT:   %AddWith.facet.c42: %AddWith.type.5d6 = facet_value %i32, (%AddWith.impl_witness.abf) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.471: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%i32, %AddWith.facet.c42) [concrete]
// CHECK:STDOUT:   %.1f1: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.471, %AddWith.facet.c42 [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.453: <specific function> = specific_function %Int.as.AddWith.impl.Op.e4c, @Int.as.AddWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT:   %complete_type.1b1: <witness> = complete_type_witness %ptr.a17 [concrete]
// CHECK:STDOUT:   %AddAssignWith.assoc_type.144: type = assoc_entity_type @AddAssignWith, @AddAssignWith(%i32) [concrete]
// CHECK:STDOUT:   %assoc0.ed2: %AddAssignWith.assoc_type.144 = assoc_entity element0, imports.%Core.Op.061 [concrete]
// CHECK:STDOUT:   %complete_type.526: <witness> = complete_type_witness %AddAssignWith.type.243 [concrete]
// CHECK:STDOUT:   %AddAssignWith.facet.7c0: %AddAssignWith.type.243 = facet_value %i32, (%AddAssignWith.impl_witness.1e3) [concrete]
// CHECK:STDOUT:   %AddAssignWith.WithSelf.Op.type.e7d: type = fn_type @AddAssignWith.WithSelf.Op, @AddAssignWith.WithSelf(%i32, %AddAssignWith.facet.7c0) [concrete]
// CHECK:STDOUT:   %.41d: type = fn_type_with_self_type %AddAssignWith.WithSelf.Op.type.e7d, %AddAssignWith.facet.7c0 [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.type.758273.2: type = fn_type @Int.as.AddAssignWith.impl.Op.1, @Int.as.AddAssignWith.impl(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.549aa9.2: %Int.as.AddAssignWith.impl.Op.type.758273.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.specific_fn.2aca84.1: <specific function> = specific_function %Int.as.AddAssignWith.impl.Op.549aa9.2, @Int.as.AddAssignWith.impl.Op.1(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.380: @AddWith.WithSelf.%AddWith.assoc_type (%AddWith.assoc_type.ee893a.1) = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, loaded [symbolic = @AddWith.WithSelf.%assoc1 (constants.%assoc1.247cba.1)]
// CHECK:STDOUT:   %Core.Op.e04: @AddWith.WithSelf.%AddWith.WithSelf.Op.type (%AddWith.WithSelf.Op.type.ce5) = import_ref Core//prelude/operators/arithmetic, Op, loaded [symbolic = @AddWith.WithSelf.%AddWith.WithSelf.Op (constants.%AddWith.WithSelf.Op.675)]
// CHECK:STDOUT:   %Core.import_ref.492: @AddAssignWith.WithSelf.%AddAssignWith.assoc_type (%AddAssignWith.assoc_type.698) = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, loaded [symbolic = @AddAssignWith.WithSelf.%assoc0 (constants.%assoc0.530)]
// CHECK:STDOUT:   %Core.Op.061: @AddAssignWith.WithSelf.%AddAssignWith.WithSelf.Op.type (%AddAssignWith.WithSelf.Op.type.48b) = import_ref Core//prelude/operators/arithmetic, Op, loaded [symbolic = @AddAssignWith.WithSelf.%AddAssignWith.WithSelf.Op (constants.%AddAssignWith.WithSelf.Op.02c)]
// CHECK:STDOUT:   %Core.import_ref.3f9: type = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.05a.%Int (constants.%Int.f670f2.1)]
// CHECK:STDOUT:   %Core.import_ref.622: @Int.as.AddWith.impl.05a.%Int.as.AddWith.impl.Op.type (%Int.as.AddWith.impl.Op.type.bd5) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.05a.%Int.as.AddWith.impl.Op (constants.%Int.as.AddWith.impl.Op.339)]
// CHECK:STDOUT:   %AddWith.impl_witness_table.f9e = impl_witness_table (%Core.import_ref.3f9, %Core.import_ref.622), @Int.as.AddWith.impl.05a [concrete]
// CHECK:STDOUT:   %Core.import_ref.97d: @Int.as.AddAssignWith.impl.%Int.as.AddAssignWith.impl.Op.type.2 (%Int.as.AddAssignWith.impl.Op.type.4b4882.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddAssignWith.impl.%Int.as.AddAssignWith.impl.Op.2 (constants.%Int.as.AddAssignWith.impl.Op.b7ae8f.1)]
// CHECK:STDOUT:   %AddAssignWith.impl_witness_table.158 = impl_witness_table (%Core.import_ref.97d), @Int.as.AddAssignWith.impl [concrete]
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
// CHECK:STDOUT:   %impl.elem1: %.370 = impl_witness_access constants.%AddWith.impl_witness.b0e, element1 [concrete = constants.%C.as.AddWith.impl.Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %a.ref, %impl.elem1
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %C.as.AddWith.impl.Op.call: init %C to %.loc28_26.1 = call %bound_method(%a.ref, %b.ref)
// CHECK:STDOUT:   return %C.as.AddWith.impl.Op.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @TestAssign(%a.param: %ptr.00e, %b.param: %C) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %ptr.00e = name_ref a, %a
// CHECK:STDOUT:   %.loc36: ref %C = deref %a.ref
// CHECK:STDOUT:   %b.ref: %C = name_ref b, %b
// CHECK:STDOUT:   %impl.elem0: %.287 = impl_witness_access constants.%AddAssignWith.impl_witness.a04, element0 [concrete = constants.%C.as.AddAssignWith.impl.Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %.loc36, %impl.elem0
// CHECK:STDOUT:   %C.as.AddAssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method(%.loc36, %b.ref)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc36(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @TestNamedConstraintOp(%a.param: %D, %b.param: %D) -> out %return.param: %D {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %D = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %D = name_ref b, %b
// CHECK:STDOUT:   %impl.elem1: %.d9a = impl_witness_access constants.%AddWith.impl_witness.d49, element1 [concrete = constants.%D.as.AddWith.impl.Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %a.ref, %impl.elem1
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %D.as.AddWith.impl.Op.call: init %D to %.loc51_41.1 = call %bound_method(%a.ref, %b.ref)
// CHECK:STDOUT:   return %D.as.AddWith.impl.Op.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @TestNamedConstraintAssign(%a.param: %ptr.4a5, %b.param: %D) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %ptr.4a5 = name_ref a, %a
// CHECK:STDOUT:   %.loc59: ref %D = deref %a.ref
// CHECK:STDOUT:   %b.ref: %D = name_ref b, %b
// CHECK:STDOUT:   %impl.elem0: %.001 = impl_witness_access constants.%AddAssignWith.impl_witness.068, element0 [concrete = constants.%D.as.AddAssignWith.impl.Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %.loc59, %impl.elem0
// CHECK:STDOUT:   %D.as.AddAssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method(%.loc59, %b.ref)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @TestGenericOp(%T.loc63_19.2: %Add.type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %AddWith.type.loc65_12.2: type = facet_type <@AddWith, @AddWith(%T.as_type.loc63_34.1)> [symbolic = %AddWith.type.loc65_12.2 (constants.%AddWith.type.5320c0.2)]
// CHECK:STDOUT:   %require_complete.loc65: <witness> = require_complete_type %AddWith.type.loc65_12.2 [symbolic = %require_complete.loc65 (constants.%require_complete.3de539.2)]
// CHECK:STDOUT:   %AddWith.assoc_type: type = assoc_entity_type @AddWith, @AddWith(%T.as_type.loc63_34.1) [symbolic = %AddWith.assoc_type (constants.%AddWith.assoc_type.f864d6.2)]
// CHECK:STDOUT:   %assoc1: @TestGenericOp.%AddWith.assoc_type (%AddWith.assoc_type.f864d6.2) = assoc_entity element1, imports.%Core.Op.e04 [symbolic = %assoc1 (constants.%assoc1.19b6f3.2)]
// CHECK:STDOUT:   %AddWith.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc63_19.1, @AddWith, @AddWith(%T.as_type.loc63_34.1) [symbolic = %AddWith.lookup_impl_witness (constants.%AddWith.lookup_impl_witness.44f)]
// CHECK:STDOUT:   %AddWith.facet: @TestGenericOp.%AddWith.type.loc65_12.2 (%AddWith.type.5320c0.2) = facet_value %T.as_type.loc63_34.1, (%AddWith.lookup_impl_witness) [symbolic = %AddWith.facet (constants.%AddWith.facet.2a9)]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%T.as_type.loc63_34.1, %AddWith.facet) [symbolic = %AddWith.WithSelf.Op.type (constants.%AddWith.WithSelf.Op.type.ce9)]
// CHECK:STDOUT:   %.loc65_12.2: type = fn_type_with_self_type %AddWith.WithSelf.Op.type, %AddWith.facet [symbolic = %.loc65_12.2 (constants.%.077)]
// CHECK:STDOUT:   %impl.elem1.loc65_12.2: @TestGenericOp.%.loc65_12.2 (%.077) = impl_witness_access %AddWith.lookup_impl_witness, element1 [symbolic = %impl.elem1.loc65_12.2 (constants.%impl.elem1.600)]
// CHECK:STDOUT:   %specific_impl_fn.loc65_12.2: <specific function> = specific_impl_function %impl.elem1.loc65_12.2, @AddWith.WithSelf.Op(%T.as_type.loc63_34.1, %AddWith.facet) [symbolic = %specific_impl_fn.loc65_12.2 (constants.%specific_impl_fn.1ff)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: @TestGenericOp.%T.as_type.loc63_34.1 (%T.as_type.b9f), %b.param: @TestGenericOp.%T.as_type.loc63_34.1 (%T.as_type.b9f)) -> out %return.param: @TestGenericOp.%T.as_type.loc63_34.1 (%T.as_type.b9f) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %a.ref: @TestGenericOp.%T.as_type.loc63_34.1 (%T.as_type.b9f) = name_ref a, %a
// CHECK:STDOUT:     %b.ref: @TestGenericOp.%T.as_type.loc63_34.1 (%T.as_type.b9f) = name_ref b, %b
// CHECK:STDOUT:     %AddWith.type.loc65_12.1: type = facet_type <@AddWith, @AddWith(constants.%T.as_type.b9f)> [symbolic = %AddWith.type.loc65_12.2 (constants.%AddWith.type.5320c0.2)]
// CHECK:STDOUT:     %.loc65_12.1: @TestGenericOp.%AddWith.assoc_type (%AddWith.assoc_type.f864d6.2) = specific_constant imports.%Core.import_ref.380, @AddWith.WithSelf(constants.%T.as_type.b9f, constants.%Self.fa2aec.1) [symbolic = %assoc1 (constants.%assoc1.19b6f3.2)]
// CHECK:STDOUT:     %Op.ref: @TestGenericOp.%AddWith.assoc_type (%AddWith.assoc_type.f864d6.2) = name_ref Op, %.loc65_12.1 [symbolic = %assoc1 (constants.%assoc1.19b6f3.2)]
// CHECK:STDOUT:     %impl.elem1.loc65_12.1: @TestGenericOp.%.loc65_12.2 (%.077) = impl_witness_access constants.%AddWith.lookup_impl_witness.44f, element1 [symbolic = %impl.elem1.loc65_12.2 (constants.%impl.elem1.600)]
// CHECK:STDOUT:     %bound_method.loc65_12.1: <bound method> = bound_method %a.ref, %impl.elem1.loc65_12.1
// CHECK:STDOUT:     %specific_impl_fn.loc65_12.1: <specific function> = specific_impl_function %impl.elem1.loc65_12.1, @AddWith.WithSelf.Op(constants.%T.as_type.b9f, constants.%AddWith.facet.2a9) [symbolic = %specific_impl_fn.loc65_12.2 (constants.%specific_impl_fn.1ff)]
// CHECK:STDOUT:     %bound_method.loc65_12.2: <bound method> = bound_method %a.ref, %specific_impl_fn.loc65_12.1
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %AddWith.WithSelf.Op.call: init @TestGenericOp.%T.as_type.loc63_34.1 (%T.as_type.b9f) to %.loc63_46.1 = call %bound_method.loc65_12.2(%a.ref, %b.ref)
// CHECK:STDOUT:     return %AddWith.WithSelf.Op.call to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @TestGenericAssign(%T.loc69_23.2: %AddAssign.type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %AddAssignWith.type.loc71_6.2: type = facet_type <@AddAssignWith, @AddAssignWith(%T.as_type.loc69_45.1)> [symbolic = %AddAssignWith.type.loc71_6.2 (constants.%AddAssignWith.type.269c22.2)]
// CHECK:STDOUT:   %require_complete.loc71: <witness> = require_complete_type %AddAssignWith.type.loc71_6.2 [symbolic = %require_complete.loc71 (constants.%require_complete.7d30ad.2)]
// CHECK:STDOUT:   %AddAssignWith.assoc_type: type = assoc_entity_type @AddAssignWith, @AddAssignWith(%T.as_type.loc69_45.1) [symbolic = %AddAssignWith.assoc_type (constants.%AddAssignWith.assoc_type.2ad3a3.2)]
// CHECK:STDOUT:   %assoc0: @TestGenericAssign.%AddAssignWith.assoc_type (%AddAssignWith.assoc_type.2ad3a3.2) = assoc_entity element0, imports.%Core.Op.061 [symbolic = %assoc0 (constants.%assoc0.b4d5ec.2)]
// CHECK:STDOUT:   %AddAssignWith.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc69_23.1, @AddAssignWith, @AddAssignWith(%T.as_type.loc69_45.1) [symbolic = %AddAssignWith.lookup_impl_witness (constants.%AddAssignWith.lookup_impl_witness)]
// CHECK:STDOUT:   %AddAssignWith.facet: @TestGenericAssign.%AddAssignWith.type.loc71_6.2 (%AddAssignWith.type.269c22.2) = facet_value %T.as_type.loc69_45.1, (%AddAssignWith.lookup_impl_witness) [symbolic = %AddAssignWith.facet (constants.%AddAssignWith.facet.8d7)]
// CHECK:STDOUT:   %AddAssignWith.WithSelf.Op.type: type = fn_type @AddAssignWith.WithSelf.Op, @AddAssignWith.WithSelf(%T.as_type.loc69_45.1, %AddAssignWith.facet) [symbolic = %AddAssignWith.WithSelf.Op.type (constants.%AddAssignWith.WithSelf.Op.type.887)]
// CHECK:STDOUT:   %.loc71_6.2: type = fn_type_with_self_type %AddAssignWith.WithSelf.Op.type, %AddAssignWith.facet [symbolic = %.loc71_6.2 (constants.%.e9a)]
// CHECK:STDOUT:   %impl.elem0.loc71_6.2: @TestGenericAssign.%.loc71_6.2 (%.e9a) = impl_witness_access %AddAssignWith.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc71_6.2 (constants.%impl.elem0.eac)]
// CHECK:STDOUT:   %specific_impl_fn.loc71_6.2: <specific function> = specific_impl_function %impl.elem0.loc71_6.2, @AddAssignWith.WithSelf.Op(%T.as_type.loc69_45.1, %AddAssignWith.facet) [symbolic = %specific_impl_fn.loc71_6.2 (constants.%specific_impl_fn.270)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: @TestGenericAssign.%ptr.loc69_45.1 (%ptr.058), %b.param: @TestGenericAssign.%T.as_type.loc69_45.1 (%T.as_type.f18)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %a.ref: @TestGenericAssign.%ptr.loc69_45.1 (%ptr.058) = name_ref a, %a
// CHECK:STDOUT:     %.loc71_3: ref @TestGenericAssign.%T.as_type.loc69_45.1 (%T.as_type.f18) = deref %a.ref
// CHECK:STDOUT:     %b.ref: @TestGenericAssign.%T.as_type.loc69_45.1 (%T.as_type.f18) = name_ref b, %b
// CHECK:STDOUT:     %AddAssignWith.type.loc71_6.1: type = facet_type <@AddAssignWith, @AddAssignWith(constants.%T.as_type.f18)> [symbolic = %AddAssignWith.type.loc71_6.2 (constants.%AddAssignWith.type.269c22.2)]
// CHECK:STDOUT:     %.loc71_6.1: @TestGenericAssign.%AddAssignWith.assoc_type (%AddAssignWith.assoc_type.2ad3a3.2) = specific_constant imports.%Core.import_ref.492, @AddAssignWith.WithSelf(constants.%T.as_type.f18, constants.%Self.785b12.1) [symbolic = %assoc0 (constants.%assoc0.b4d5ec.2)]
// CHECK:STDOUT:     %Op.ref: @TestGenericAssign.%AddAssignWith.assoc_type (%AddAssignWith.assoc_type.2ad3a3.2) = name_ref Op, %.loc71_6.1 [symbolic = %assoc0 (constants.%assoc0.b4d5ec.2)]
// CHECK:STDOUT:     %impl.elem0.loc71_6.1: @TestGenericAssign.%.loc71_6.2 (%.e9a) = impl_witness_access constants.%AddAssignWith.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc71_6.2 (constants.%impl.elem0.eac)]
// CHECK:STDOUT:     %bound_method.loc71_6.1: <bound method> = bound_method %.loc71_3, %impl.elem0.loc71_6.1
// CHECK:STDOUT:     %specific_impl_fn.loc71_6.1: <specific function> = specific_impl_function %impl.elem0.loc71_6.1, @AddAssignWith.WithSelf.Op(constants.%T.as_type.f18, constants.%AddAssignWith.facet.8d7) [symbolic = %specific_impl_fn.loc71_6.2 (constants.%specific_impl_fn.270)]
// CHECK:STDOUT:     %bound_method.loc71_6.2: <bound method> = bound_method %.loc71_3, %specific_impl_fn.loc71_6.1
// CHECK:STDOUT:     %AddAssignWith.WithSelf.Op.call: init %empty_tuple.type = call %bound_method.loc71_6.2(%.loc71_3, %b.ref)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericOp(constants.%T.745) {
// CHECK:STDOUT:   %T.patt.loc63_19.2 => constants.%T.patt.4d2
// CHECK:STDOUT:   %T.loc63_19.1 => constants.%T.745
// CHECK:STDOUT:   %T.as_type.loc63_34.1 => constants.%T.as_type.b9f
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.b50
// CHECK:STDOUT:   %a.param_patt.loc63_32.2 => constants.%a.param_patt.e87
// CHECK:STDOUT:   %a.patt.loc63_32.2 => constants.%a.patt.362
// CHECK:STDOUT:   %b.param_patt.loc63_38.2 => constants.%b.param_patt.b05
// CHECK:STDOUT:   %b.patt.loc63_38.2 => constants.%b.patt.464
// CHECK:STDOUT:   %.loc63_46.2 => constants.%.966
// CHECK:STDOUT:   %return.param_patt.loc63_46.2 => constants.%return.param_patt.c24
// CHECK:STDOUT:   %return.patt.loc63_43.2 => constants.%return.patt.f67
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericAssign(constants.%T.3c7) {
// CHECK:STDOUT:   %T.patt.loc69_23.2 => constants.%T.patt.511
// CHECK:STDOUT:   %T.loc69_23.1 => constants.%T.3c7
// CHECK:STDOUT:   %T.as_type.loc69_45.1 => constants.%T.as_type.f18
// CHECK:STDOUT:   %ptr.loc69_45.1 => constants.%ptr.058
// CHECK:STDOUT:   %pattern_type.loc69_42 => constants.%pattern_type.08d
// CHECK:STDOUT:   %a.param_patt.loc69_42.2 => constants.%a.param_patt.c82
// CHECK:STDOUT:   %a.patt.loc69_42.2 => constants.%a.patt.e9d
// CHECK:STDOUT:   %pattern_type.loc69_49 => constants.%pattern_type.cbd
// CHECK:STDOUT:   %b.param_patt.loc69_49.2 => constants.%b.param_patt.597
// CHECK:STDOUT:   %b.patt.loc69_49.2 => constants.%b.patt.8e0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericOp(constants.%Add.facet.124) {
// CHECK:STDOUT:   %T.patt.loc63_19.2 => constants.%T.patt.4d2
// CHECK:STDOUT:   %T.loc63_19.1 => constants.%Add.facet.124
// CHECK:STDOUT:   %T.as_type.loc63_34.1 => constants.%C
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.4a7
// CHECK:STDOUT:   %a.param_patt.loc63_32.2 => constants.%a.param_patt.2a5
// CHECK:STDOUT:   %a.patt.loc63_32.2 => constants.%a.patt.a30
// CHECK:STDOUT:   %b.param_patt.loc63_38.2 => constants.%b.param_patt.45f
// CHECK:STDOUT:   %b.patt.loc63_38.2 => constants.%b.patt.562
// CHECK:STDOUT:   %.loc63_46.2 => constants.%.79c
// CHECK:STDOUT:   %return.param_patt.loc63_46.2 => constants.%return.param_patt.415
// CHECK:STDOUT:   %return.patt.loc63_43.2 => constants.%return.patt.340
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc63 => constants.%complete_type.357
// CHECK:STDOUT:   %AddWith.type.loc65_12.2 => constants.%AddWith.type.54b
// CHECK:STDOUT:   %require_complete.loc65 => constants.%complete_type.150
// CHECK:STDOUT:   %AddWith.assoc_type => constants.%AddWith.assoc_type.d7a
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.a67
// CHECK:STDOUT:   %AddWith.lookup_impl_witness => constants.%AddWith.impl_witness.b0e
// CHECK:STDOUT:   %AddWith.facet => constants.%AddWith.facet.da5
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type => constants.%AddWith.WithSelf.Op.type.a03
// CHECK:STDOUT:   %.loc65_12.2 => constants.%.370
// CHECK:STDOUT:   %impl.elem1.loc65_12.2 => constants.%C.as.AddWith.impl.Op
// CHECK:STDOUT:   %specific_impl_fn.loc65_12.2 => constants.%C.as.AddWith.impl.Op
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericAssign(constants.%AddAssign.facet.842) {
// CHECK:STDOUT:   %T.patt.loc69_23.2 => constants.%T.patt.511
// CHECK:STDOUT:   %T.loc69_23.1 => constants.%AddAssign.facet.842
// CHECK:STDOUT:   %T.as_type.loc69_45.1 => constants.%C
// CHECK:STDOUT:   %ptr.loc69_45.1 => constants.%ptr.00e
// CHECK:STDOUT:   %pattern_type.loc69_42 => constants.%pattern_type.842
// CHECK:STDOUT:   %a.param_patt.loc69_42.2 => constants.%a.param_patt.4fa
// CHECK:STDOUT:   %a.patt.loc69_42.2 => constants.%a.patt.eba
// CHECK:STDOUT:   %pattern_type.loc69_49 => constants.%pattern_type.4a7
// CHECK:STDOUT:   %b.param_patt.loc69_49.2 => constants.%b.param_patt.45f
// CHECK:STDOUT:   %b.patt.loc69_49.2 => constants.%b.patt.562
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc69_42 => constants.%complete_type.a56
// CHECK:STDOUT:   %require_complete.loc69_49 => constants.%complete_type.357
// CHECK:STDOUT:   %AddAssignWith.type.loc71_6.2 => constants.%AddAssignWith.type.efd
// CHECK:STDOUT:   %require_complete.loc71 => constants.%complete_type.559
// CHECK:STDOUT:   %AddAssignWith.assoc_type => constants.%AddAssignWith.assoc_type.a0e
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.433
// CHECK:STDOUT:   %AddAssignWith.lookup_impl_witness => constants.%AddAssignWith.impl_witness.a04
// CHECK:STDOUT:   %AddAssignWith.facet => constants.%AddAssignWith.facet.456
// CHECK:STDOUT:   %AddAssignWith.WithSelf.Op.type => constants.%AddAssignWith.WithSelf.Op.type.e60
// CHECK:STDOUT:   %.loc71_6.2 => constants.%.287
// CHECK:STDOUT:   %impl.elem0.loc71_6.2 => constants.%C.as.AddAssignWith.impl.Op
// CHECK:STDOUT:   %specific_impl_fn.loc71_6.2 => constants.%C.as.AddAssignWith.impl.Op
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericOp(constants.%Add.facet.025) {
// CHECK:STDOUT:   %T.patt.loc63_19.2 => constants.%T.patt.4d2
// CHECK:STDOUT:   %T.loc63_19.1 => constants.%Add.facet.025
// CHECK:STDOUT:   %T.as_type.loc63_34.1 => constants.%D
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.331
// CHECK:STDOUT:   %a.param_patt.loc63_32.2 => constants.%a.param_patt.d0e
// CHECK:STDOUT:   %a.patt.loc63_32.2 => constants.%a.patt.ec5
// CHECK:STDOUT:   %b.param_patt.loc63_38.2 => constants.%b.param_patt.110
// CHECK:STDOUT:   %b.patt.loc63_38.2 => constants.%b.patt.14c
// CHECK:STDOUT:   %.loc63_46.2 => constants.%.84d
// CHECK:STDOUT:   %return.param_patt.loc63_46.2 => constants.%return.param_patt.835
// CHECK:STDOUT:   %return.patt.loc63_43.2 => constants.%return.patt.5ef
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc63 => constants.%complete_type.357
// CHECK:STDOUT:   %AddWith.type.loc65_12.2 => constants.%AddWith.type.ceb
// CHECK:STDOUT:   %require_complete.loc65 => constants.%complete_type.770
// CHECK:STDOUT:   %AddWith.assoc_type => constants.%AddWith.assoc_type.805
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.254
// CHECK:STDOUT:   %AddWith.lookup_impl_witness => constants.%AddWith.impl_witness.d49
// CHECK:STDOUT:   %AddWith.facet => constants.%AddWith.facet.bc4
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type => constants.%AddWith.WithSelf.Op.type.a70
// CHECK:STDOUT:   %.loc65_12.2 => constants.%.d9a
// CHECK:STDOUT:   %impl.elem1.loc65_12.2 => constants.%D.as.AddWith.impl.Op
// CHECK:STDOUT:   %specific_impl_fn.loc65_12.2 => constants.%D.as.AddWith.impl.Op
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericAssign(constants.%AddAssign.facet.a6f) {
// CHECK:STDOUT:   %T.patt.loc69_23.2 => constants.%T.patt.511
// CHECK:STDOUT:   %T.loc69_23.1 => constants.%AddAssign.facet.a6f
// CHECK:STDOUT:   %T.as_type.loc69_45.1 => constants.%D
// CHECK:STDOUT:   %ptr.loc69_45.1 => constants.%ptr.4a5
// CHECK:STDOUT:   %pattern_type.loc69_42 => constants.%pattern_type.ceb
// CHECK:STDOUT:   %a.param_patt.loc69_42.2 => constants.%a.param_patt.609
// CHECK:STDOUT:   %a.patt.loc69_42.2 => constants.%a.patt.fac
// CHECK:STDOUT:   %pattern_type.loc69_49 => constants.%pattern_type.331
// CHECK:STDOUT:   %b.param_patt.loc69_49.2 => constants.%b.param_patt.110
// CHECK:STDOUT:   %b.patt.loc69_49.2 => constants.%b.patt.14c
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc69_42 => constants.%complete_type.320
// CHECK:STDOUT:   %require_complete.loc69_49 => constants.%complete_type.357
// CHECK:STDOUT:   %AddAssignWith.type.loc71_6.2 => constants.%AddAssignWith.type.4ae
// CHECK:STDOUT:   %require_complete.loc71 => constants.%complete_type.a17
// CHECK:STDOUT:   %AddAssignWith.assoc_type => constants.%AddAssignWith.assoc_type.fe5
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.101
// CHECK:STDOUT:   %AddAssignWith.lookup_impl_witness => constants.%AddAssignWith.impl_witness.068
// CHECK:STDOUT:   %AddAssignWith.facet => constants.%AddAssignWith.facet.119
// CHECK:STDOUT:   %AddAssignWith.WithSelf.Op.type => constants.%AddAssignWith.WithSelf.Op.type.901
// CHECK:STDOUT:   %.loc71_6.2 => constants.%.001
// CHECK:STDOUT:   %impl.elem0.loc71_6.2 => constants.%D.as.AddAssignWith.impl.Op
// CHECK:STDOUT:   %specific_impl_fn.loc71_6.2 => constants.%D.as.AddAssignWith.impl.Op
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericOp(constants.%Add.facet.84e) {
// CHECK:STDOUT:   %T.patt.loc63_19.2 => constants.%T.patt.4d2
// CHECK:STDOUT:   %T.loc63_19.1 => constants.%Add.facet.84e
// CHECK:STDOUT:   %T.as_type.loc63_34.1 => constants.%i32
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.d94
// CHECK:STDOUT:   %a.param_patt.loc63_32.2 => constants.%a.param_patt.076
// CHECK:STDOUT:   %a.patt.loc63_32.2 => constants.%a.patt.96f
// CHECK:STDOUT:   %b.param_patt.loc63_38.2 => constants.%b.param_patt.1a2
// CHECK:STDOUT:   %b.patt.loc63_38.2 => constants.%b.patt.3ca
// CHECK:STDOUT:   %.loc63_46.2 => constants.%.0b3
// CHECK:STDOUT:   %return.param_patt.loc63_46.2 => constants.%return.param_patt.299
// CHECK:STDOUT:   %return.patt.loc63_43.2 => constants.%return.patt.6fa
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc63 => constants.%complete_type.f8a
// CHECK:STDOUT:   %AddWith.type.loc65_12.2 => constants.%AddWith.type.5d6
// CHECK:STDOUT:   %require_complete.loc65 => constants.%complete_type.931
// CHECK:STDOUT:   %AddWith.assoc_type => constants.%AddWith.assoc_type.ddd
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.d5c
// CHECK:STDOUT:   %AddWith.lookup_impl_witness => constants.%AddWith.impl_witness.abf
// CHECK:STDOUT:   %AddWith.facet => constants.%AddWith.facet.c42
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type => constants.%AddWith.WithSelf.Op.type.471
// CHECK:STDOUT:   %.loc65_12.2 => constants.%.1f1
// CHECK:STDOUT:   %impl.elem1.loc65_12.2 => constants.%Int.as.AddWith.impl.Op.e4c
// CHECK:STDOUT:   %specific_impl_fn.loc65_12.2 => constants.%Int.as.AddWith.impl.Op.specific_fn.453
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericAssign(constants.%AddAssign.facet.85d) {
// CHECK:STDOUT:   %T.patt.loc69_23.2 => constants.%T.patt.511
// CHECK:STDOUT:   %T.loc69_23.1 => constants.%AddAssign.facet.85d
// CHECK:STDOUT:   %T.as_type.loc69_45.1 => constants.%i32
// CHECK:STDOUT:   %ptr.loc69_45.1 => constants.%ptr.a17
// CHECK:STDOUT:   %pattern_type.loc69_42 => constants.%pattern_type.7dc
// CHECK:STDOUT:   %a.param_patt.loc69_42.2 => constants.%a.param_patt.977
// CHECK:STDOUT:   %a.patt.loc69_42.2 => constants.%a.patt.b70
// CHECK:STDOUT:   %pattern_type.loc69_49 => constants.%pattern_type.d94
// CHECK:STDOUT:   %b.param_patt.loc69_49.2 => constants.%b.param_patt.1a2
// CHECK:STDOUT:   %b.patt.loc69_49.2 => constants.%b.patt.3ca
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc69_42 => constants.%complete_type.1b1
// CHECK:STDOUT:   %require_complete.loc69_49 => constants.%complete_type.f8a
// CHECK:STDOUT:   %AddAssignWith.type.loc71_6.2 => constants.%AddAssignWith.type.243
// CHECK:STDOUT:   %require_complete.loc71 => constants.%complete_type.526
// CHECK:STDOUT:   %AddAssignWith.assoc_type => constants.%AddAssignWith.assoc_type.144
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.ed2
// CHECK:STDOUT:   %AddAssignWith.lookup_impl_witness => constants.%AddAssignWith.impl_witness.1e3
// CHECK:STDOUT:   %AddAssignWith.facet => constants.%AddAssignWith.facet.7c0
// CHECK:STDOUT:   %AddAssignWith.WithSelf.Op.type => constants.%AddAssignWith.WithSelf.Op.type.e7d
// CHECK:STDOUT:   %.loc71_6.2 => constants.%.41d
// CHECK:STDOUT:   %impl.elem0.loc71_6.2 => constants.%Int.as.AddAssignWith.impl.Op.549aa9.2
// CHECK:STDOUT:   %specific_impl_fn.loc71_6.2 => constants.%Int.as.AddAssignWith.impl.Op.specific_fn.2aca84.1
// CHECK:STDOUT: }
// CHECK:STDOUT:
