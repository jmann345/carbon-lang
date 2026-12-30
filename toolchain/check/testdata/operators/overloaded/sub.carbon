// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/operators/overloaded/sub.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/operators/overloaded/sub.carbon

// This file was generated from binary_op.carbon.tmpl. Run make_tests.sh to regenerate.

package User;

class C {};

impl C as Core.SubWith(C) where .Result = C {
  fn Op(unused self: C, unused other: C) -> C {
    return {};
  }
}
impl C as Core.SubAssignWith(C) {
  fn Op(unused ref self: C, unused other: C) {}
}

fn TestOp(a: C, b: C) -> C {
  //@dump-sem-ir-begin
  return a - b;
  //@dump-sem-ir-end
}

fn TestAssign(a: C*, b: C) {
  //@dump-sem-ir-begin
  *a -= b;
  //@dump-sem-ir-end
}

class D {};

impl D as Core.Sub {
  fn Op(unused self: D, unused other: D) -> D {
    return {};
  }
}
impl D as Core.SubAssign {
  fn Op(unused ref self: D, unused other: D) {}
}

fn TestNamedConstraintOp(a: D, b: D) -> D {
  //@dump-sem-ir-begin
  return a - b;
  //@dump-sem-ir-end
}

fn TestNamedConstraintAssign(a: D*, b: D) {
  //@dump-sem-ir-begin
  *a -= b;
  //@dump-sem-ir-end
}

fn TestGenericOp[T: Core.Sub](a: T, b: T) -> T {
  //@dump-sem-ir-begin
  return a - b;
  //@dump-sem-ir-end
}

fn TestGenericAssign[T: Core.SubAssign](a: T*, b: T) {
  //@dump-sem-ir-begin
  *a -= b;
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

// CHECK:STDOUT: --- sub.carbon = $sub
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type.357: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Other: type = symbolic_binding Other, 0 [symbolic]
// CHECK:STDOUT:   %SubWith.type.da19d5.1: type = facet_type <@SubWith, @SubWith(%Other)> [symbolic]
// CHECK:STDOUT:   %Self.de5b14.1: %SubWith.type.da19d5.1 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %SubWith.assoc_type.dcd231.1: type = assoc_entity_type @SubWith, @SubWith(%Other) [symbolic]
// CHECK:STDOUT:   %assoc1.d5c412.1: %SubWith.assoc_type.dcd231.1 = assoc_entity element1, imports.%Core.Op.3f2 [symbolic]
// CHECK:STDOUT:   %SubWith.WithSelf.Op.type.556: type = fn_type @SubWith.WithSelf.Op, @SubWith.WithSelf(%Other, %Self.de5b14.1) [symbolic]
// CHECK:STDOUT:   %SubWith.WithSelf.Op.394: %SubWith.WithSelf.Op.type.556 = struct_value () [symbolic]
// CHECK:STDOUT:   %SubWith.type.cbd: type = facet_type <@SubWith, @SubWith(%C)> [concrete]
// CHECK:STDOUT:   %SubWith.assoc_type.4d9: type = assoc_entity_type @SubWith, @SubWith(%C) [concrete]
// CHECK:STDOUT:   %assoc1.ee3: %SubWith.assoc_type.4d9 = assoc_entity element1, imports.%Core.Op.3f2 [concrete]
// CHECK:STDOUT:   %SubWith.impl_witness.f19: <witness> = impl_witness @C.as.SubWith.impl.%SubWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.4a7: type = pattern_type %C [concrete]
// CHECK:STDOUT:   %.79c: Core.Form = init_form %C [concrete]
// CHECK:STDOUT:   %return.param_patt.415: %pattern_type.4a7 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.340: %pattern_type.4a7 = return_slot_pattern %return.param_patt.415, %C [concrete]
// CHECK:STDOUT:   %C.as.SubWith.impl.Op.type: type = fn_type @C.as.SubWith.impl.Op [concrete]
// CHECK:STDOUT:   %C.as.SubWith.impl.Op: %C.as.SubWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubWith.facet.f9a: %SubWith.type.cbd = facet_value %C, (%SubWith.impl_witness.f19) [concrete]
// CHECK:STDOUT:   %SubWith.WithSelf.Op.type.022: type = fn_type @SubWith.WithSelf.Op, @SubWith.WithSelf(%C, %SubWith.facet.f9a) [concrete]
// CHECK:STDOUT:   %SubAssignWith.type.2b63c1.1: type = facet_type <@SubAssignWith, @SubAssignWith(%Other)> [symbolic]
// CHECK:STDOUT:   %Self.7a909a.1: %SubAssignWith.type.2b63c1.1 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %SubAssignWith.assoc_type.d95: type = assoc_entity_type @SubAssignWith, @SubAssignWith(%Other) [symbolic]
// CHECK:STDOUT:   %assoc0.edf: %SubAssignWith.assoc_type.d95 = assoc_entity element0, imports.%Core.Op.0cb [symbolic]
// CHECK:STDOUT:   %SubAssignWith.WithSelf.Op.type.718: type = fn_type @SubAssignWith.WithSelf.Op, @SubAssignWith.WithSelf(%Other, %Self.7a909a.1) [symbolic]
// CHECK:STDOUT:   %SubAssignWith.WithSelf.Op.47e: %SubAssignWith.WithSelf.Op.type.718 = struct_value () [symbolic]
// CHECK:STDOUT:   %SubAssignWith.type.ad3: type = facet_type <@SubAssignWith, @SubAssignWith(%C)> [concrete]
// CHECK:STDOUT:   %SubAssignWith.impl_witness.1f4: <witness> = impl_witness @C.as.SubAssignWith.impl.%SubAssignWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %SubAssignWith.assoc_type.4d8: type = assoc_entity_type @SubAssignWith, @SubAssignWith(%C) [concrete]
// CHECK:STDOUT:   %assoc0.cfb: %SubAssignWith.assoc_type.4d8 = assoc_entity element0, imports.%Core.Op.0cb [concrete]
// CHECK:STDOUT:   %C.as.SubAssignWith.impl.Op.type: type = fn_type @C.as.SubAssignWith.impl.Op [concrete]
// CHECK:STDOUT:   %C.as.SubAssignWith.impl.Op: %C.as.SubAssignWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubAssignWith.facet.b92: %SubAssignWith.type.ad3 = facet_value %C, (%SubAssignWith.impl_witness.1f4) [concrete]
// CHECK:STDOUT:   %SubAssignWith.WithSelf.Op.type.6e3: type = fn_type @SubAssignWith.WithSelf.Op, @SubAssignWith.WithSelf(%C, %SubAssignWith.facet.b92) [concrete]
// CHECK:STDOUT:   %a.param_patt.2a5: %pattern_type.4a7 = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.a30: %pattern_type.4a7 = wrapper_binding_pattern a, %a.param_patt.2a5 [concrete]
// CHECK:STDOUT:   %b.param_patt.45f: %pattern_type.4a7 = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.562: %pattern_type.4a7 = wrapper_binding_pattern b, %b.param_patt.45f [concrete]
// CHECK:STDOUT:   %.3ed: type = fn_type_with_self_type %SubWith.WithSelf.Op.type.022, %SubWith.facet.f9a [concrete]
// CHECK:STDOUT:   %ptr.00e: type = ptr_type %C [concrete]
// CHECK:STDOUT:   %pattern_type.842: type = pattern_type %ptr.00e [concrete]
// CHECK:STDOUT:   %a.param_patt.4fa: %pattern_type.842 = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.eba: %pattern_type.842 = wrapper_binding_pattern a, %a.param_patt.4fa [concrete]
// CHECK:STDOUT:   %.51c: type = fn_type_with_self_type %SubAssignWith.WithSelf.Op.type.6e3, %SubAssignWith.facet.b92 [concrete]
// CHECK:STDOUT:   %D: type = class_type @D [concrete]
// CHECK:STDOUT:   %Sub.type: type = facet_type <@Sub> [concrete]
// CHECK:STDOUT:   %SubWith.impl_witness.f30: <witness> = impl_witness @D.as.SubWith.impl.%SubWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.331: type = pattern_type %D [concrete]
// CHECK:STDOUT:   %.84d: Core.Form = init_form %D [concrete]
// CHECK:STDOUT:   %return.param_patt.835: %pattern_type.331 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.5ef: %pattern_type.331 = return_slot_pattern %return.param_patt.835, %D [concrete]
// CHECK:STDOUT:   %D.as.SubWith.impl.Op.type: type = fn_type @D.as.SubWith.impl.Op [concrete]
// CHECK:STDOUT:   %D.as.SubWith.impl.Op: %D.as.SubWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubWith.type.bd8: type = facet_type <@SubWith, @SubWith(%D)> [concrete]
// CHECK:STDOUT:   %SubWith.facet.53c: %SubWith.type.bd8 = facet_value %D, (%SubWith.impl_witness.f30) [concrete]
// CHECK:STDOUT:   %SubWith.assoc_type.12c: type = assoc_entity_type @SubWith, @SubWith(%D) [concrete]
// CHECK:STDOUT:   %assoc1.4ad: %SubWith.assoc_type.12c = assoc_entity element1, imports.%Core.Op.3f2 [concrete]
// CHECK:STDOUT:   %SubWith.WithSelf.Op.type.9537: type = fn_type @SubWith.WithSelf.Op, @SubWith.WithSelf(%D, %SubWith.facet.53c) [concrete]
// CHECK:STDOUT:   %SubAssign.type: type = facet_type <@SubAssign> [concrete]
// CHECK:STDOUT:   %SubAssignWith.impl_witness.1c4: <witness> = impl_witness @D.as.SubAssignWith.impl.%SubAssignWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %D.as.SubAssignWith.impl.Op.type: type = fn_type @D.as.SubAssignWith.impl.Op [concrete]
// CHECK:STDOUT:   %D.as.SubAssignWith.impl.Op: %D.as.SubAssignWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubAssignWith.type.364: type = facet_type <@SubAssignWith, @SubAssignWith(%D)> [concrete]
// CHECK:STDOUT:   %SubAssignWith.facet.74a: %SubAssignWith.type.364 = facet_value %D, (%SubAssignWith.impl_witness.1c4) [concrete]
// CHECK:STDOUT:   %SubAssignWith.assoc_type.3bb: type = assoc_entity_type @SubAssignWith, @SubAssignWith(%D) [concrete]
// CHECK:STDOUT:   %assoc0.61c: %SubAssignWith.assoc_type.3bb = assoc_entity element0, imports.%Core.Op.0cb [concrete]
// CHECK:STDOUT:   %SubAssignWith.WithSelf.Op.type.d48: type = fn_type @SubAssignWith.WithSelf.Op, @SubAssignWith.WithSelf(%D, %SubAssignWith.facet.74a) [concrete]
// CHECK:STDOUT:   %a.param_patt.d0e: %pattern_type.331 = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.ec5: %pattern_type.331 = wrapper_binding_pattern a, %a.param_patt.d0e [concrete]
// CHECK:STDOUT:   %b.param_patt.110: %pattern_type.331 = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.14c: %pattern_type.331 = wrapper_binding_pattern b, %b.param_patt.110 [concrete]
// CHECK:STDOUT:   %.a88: type = fn_type_with_self_type %SubWith.WithSelf.Op.type.9537, %SubWith.facet.53c [concrete]
// CHECK:STDOUT:   %ptr.4a5: type = ptr_type %D [concrete]
// CHECK:STDOUT:   %pattern_type.ceb: type = pattern_type %ptr.4a5 [concrete]
// CHECK:STDOUT:   %a.param_patt.609: %pattern_type.ceb = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.fac: %pattern_type.ceb = wrapper_binding_pattern a, %a.param_patt.609 [concrete]
// CHECK:STDOUT:   %.325: type = fn_type_with_self_type %SubAssignWith.WithSelf.Op.type.d48, %SubAssignWith.facet.74a [concrete]
// CHECK:STDOUT:   %pattern_type.f93: type = pattern_type %Sub.type [concrete]
// CHECK:STDOUT:   %T.patt.302: %pattern_type.f93 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.431: %Sub.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.4a2: type = facet_access_type %T.431 [symbolic]
// CHECK:STDOUT:   %pattern_type.f43: type = pattern_type %T.as_type.4a2 [symbolic]
// CHECK:STDOUT:   %a.param_patt.3bf: %pattern_type.f43 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %a.patt.bcd: %pattern_type.f43 = wrapper_binding_pattern a, %a.param_patt.3bf [symbolic]
// CHECK:STDOUT:   %b.param_patt.7e1: %pattern_type.f43 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %b.patt.5a9: %pattern_type.f43 = wrapper_binding_pattern b, %b.param_patt.7e1 [symbolic]
// CHECK:STDOUT:   %.888: Core.Form = init_form %T.as_type.4a2 [symbolic]
// CHECK:STDOUT:   %return.param_patt.591: %pattern_type.f43 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.eae: %pattern_type.f43 = return_slot_pattern %return.param_patt.591, %T.as_type.4a2 [symbolic]
// CHECK:STDOUT:   %SubWith.type.df6189.2: type = facet_type <@SubWith, @SubWith(%T.as_type.4a2)> [symbolic]
// CHECK:STDOUT:   %SubWith.assoc_type.a78d86.2: type = assoc_entity_type @SubWith, @SubWith(%T.as_type.4a2) [symbolic]
// CHECK:STDOUT:   %assoc1.ca1267.2: %SubWith.assoc_type.a78d86.2 = assoc_entity element1, imports.%Core.Op.3f2 [symbolic]
// CHECK:STDOUT:   %require_complete.9c167a.2: <witness> = require_complete_type %SubWith.type.df6189.2 [symbolic]
// CHECK:STDOUT:   %SubWith.lookup_impl_witness.c8a: <witness> = lookup_impl_witness %T.431, @SubWith, @SubWith(%T.as_type.4a2) [symbolic]
// CHECK:STDOUT:   %SubWith.facet.c55: %SubWith.type.df6189.2 = facet_value %T.as_type.4a2, (%SubWith.lookup_impl_witness.c8a) [symbolic]
// CHECK:STDOUT:   %SubWith.WithSelf.Op.type.0a7: type = fn_type @SubWith.WithSelf.Op, @SubWith.WithSelf(%T.as_type.4a2, %SubWith.facet.c55) [symbolic]
// CHECK:STDOUT:   %.b24: type = fn_type_with_self_type %SubWith.WithSelf.Op.type.0a7, %SubWith.facet.c55 [symbolic]
// CHECK:STDOUT:   %impl.elem1.060: %.b24 = impl_witness_access %SubWith.lookup_impl_witness.c8a, element1 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.4c2: <specific function> = specific_impl_function %impl.elem1.060, @SubWith.WithSelf.Op(%T.as_type.4a2, %SubWith.facet.c55) [symbolic]
// CHECK:STDOUT:   %pattern_type.ad6: type = pattern_type %SubAssign.type [concrete]
// CHECK:STDOUT:   %T.patt.b6d: %pattern_type.ad6 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.02a: %SubAssign.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.392: type = facet_access_type %T.02a [symbolic]
// CHECK:STDOUT:   %ptr.713: type = ptr_type %T.as_type.392 [symbolic]
// CHECK:STDOUT:   %pattern_type.4d0: type = pattern_type %ptr.713 [symbolic]
// CHECK:STDOUT:   %a.param_patt.221: %pattern_type.4d0 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %a.patt.776: %pattern_type.4d0 = wrapper_binding_pattern a, %a.param_patt.221 [symbolic]
// CHECK:STDOUT:   %pattern_type.5e3: type = pattern_type %T.as_type.392 [symbolic]
// CHECK:STDOUT:   %b.param_patt.005: %pattern_type.5e3 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %b.patt.e5c: %pattern_type.5e3 = wrapper_binding_pattern b, %b.param_patt.005 [symbolic]
// CHECK:STDOUT:   %SubAssignWith.type.32142c.2: type = facet_type <@SubAssignWith, @SubAssignWith(%T.as_type.392)> [symbolic]
// CHECK:STDOUT:   %SubAssignWith.assoc_type.47e075.2: type = assoc_entity_type @SubAssignWith, @SubAssignWith(%T.as_type.392) [symbolic]
// CHECK:STDOUT:   %assoc0.b5a13c.2: %SubAssignWith.assoc_type.47e075.2 = assoc_entity element0, imports.%Core.Op.0cb [symbolic]
// CHECK:STDOUT:   %require_complete.76d6e7.2: <witness> = require_complete_type %SubAssignWith.type.32142c.2 [symbolic]
// CHECK:STDOUT:   %SubAssignWith.lookup_impl_witness: <witness> = lookup_impl_witness %T.02a, @SubAssignWith, @SubAssignWith(%T.as_type.392) [symbolic]
// CHECK:STDOUT:   %SubAssignWith.facet.45d: %SubAssignWith.type.32142c.2 = facet_value %T.as_type.392, (%SubAssignWith.lookup_impl_witness) [symbolic]
// CHECK:STDOUT:   %SubAssignWith.WithSelf.Op.type.76b: type = fn_type @SubAssignWith.WithSelf.Op, @SubAssignWith.WithSelf(%T.as_type.392, %SubAssignWith.facet.45d) [symbolic]
// CHECK:STDOUT:   %.57b: type = fn_type_with_self_type %SubAssignWith.WithSelf.Op.type.76b, %SubAssignWith.facet.45d [symbolic]
// CHECK:STDOUT:   %impl.elem0.e97: %.57b = impl_witness_access %SubAssignWith.lookup_impl_witness, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.377: <specific function> = specific_impl_function %impl.elem0.e97, @SubAssignWith.WithSelf.Op(%T.as_type.392, %SubAssignWith.facet.45d) [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Int.f670f2.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.7dc: type = pattern_type %ptr.a17 [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %Sub.facet.55b: %Sub.type = facet_value %C, (%SubWith.impl_witness.f19) [concrete]
// CHECK:STDOUT:   %SubAssign.facet.35f: %SubAssign.type = facet_value %C, (%SubAssignWith.impl_witness.1f4) [concrete]
// CHECK:STDOUT:   %Sub.facet.e29: %Sub.type = facet_value %D, (%SubWith.impl_witness.f30) [concrete]
// CHECK:STDOUT:   %SubAssign.facet.193: %SubAssign.type = facet_value %D, (%SubAssignWith.impl_witness.1c4) [concrete]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.type.9ae: type = fn_type @Int.as.SubWith.impl.Op.1, @Int.as.SubWith.impl.456(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.d5d: %Int.as.SubWith.impl.Op.type.9ae = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.7163d0.1: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.f670f2.1)> [symbolic]
// CHECK:STDOUT:   %U.51d: %ImplicitAs.type.7163d0.1 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %SubWith.type.65f: type = facet_type <@SubWith, @SubWith(%i32)> [concrete]
// CHECK:STDOUT:   %SubWith.assoc_type.9b6: type = assoc_entity_type @SubWith, @SubWith(%i32) [concrete]
// CHECK:STDOUT:   %assoc1.c2a: %SubWith.assoc_type.9b6 = assoc_entity element1, imports.%Core.Op.3f2 [concrete]
// CHECK:STDOUT:   %complete_type.ec9: <witness> = complete_type_witness %SubWith.type.65f [concrete]
// CHECK:STDOUT:   %SubWith.impl_witness.491: <witness> = impl_witness imports.%SubWith.impl_witness_table.4e3, @Int.as.SubWith.impl.456(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.type.562: type = fn_type @Int.as.SubWith.impl.Op.1, @Int.as.SubWith.impl.456(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.577: %Int.as.SubWith.impl.Op.type.562 = struct_value () [concrete]
// CHECK:STDOUT:   %Sub.facet.b4a: %Sub.type = facet_value %i32, (%SubWith.impl_witness.491) [concrete]
// CHECK:STDOUT:   %a.param_patt.076: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.96f: %pattern_type.d94 = wrapper_binding_pattern a, %a.param_patt.076 [concrete]
// CHECK:STDOUT:   %b.param_patt.1a2: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.3ca: %pattern_type.d94 = wrapper_binding_pattern b, %b.param_patt.1a2 [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %Int.as.SubAssignWith.impl.Op.type.006fca.1: type = fn_type @Int.as.SubAssignWith.impl.Op.1, @Int.as.SubAssignWith.impl(%N, %U.51d) [symbolic]
// CHECK:STDOUT:   %Int.as.SubAssignWith.impl.Op.bf44bb.1: %Int.as.SubAssignWith.impl.Op.type.006fca.1 = struct_value () [symbolic]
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
// CHECK:STDOUT:   %SubAssignWith.type.00e: type = facet_type <@SubAssignWith, @SubAssignWith(%i32)> [concrete]
// CHECK:STDOUT:   %SubAssignWith.impl_witness.b41: <witness> = impl_witness imports.%SubAssignWith.impl_witness_table.263, @Int.as.SubAssignWith.impl(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %SubAssign.facet.795: %SubAssign.type = facet_value %i32, (%SubAssignWith.impl_witness.b41) [concrete]
// CHECK:STDOUT:   %a.param_patt.977: %pattern_type.7dc = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.b70: %pattern_type.7dc = wrapper_binding_pattern a, %a.param_patt.977 [concrete]
// CHECK:STDOUT:   %complete_type.77d: <witness> = complete_type_witness %SubWith.type.cbd [concrete]
// CHECK:STDOUT:   %complete_type.a56: <witness> = complete_type_witness %ptr.00e [concrete]
// CHECK:STDOUT:   %complete_type.83c: <witness> = complete_type_witness %SubAssignWith.type.ad3 [concrete]
// CHECK:STDOUT:   %complete_type.9c3: <witness> = complete_type_witness %SubWith.type.bd8 [concrete]
// CHECK:STDOUT:   %complete_type.320: <witness> = complete_type_witness %ptr.4a5 [concrete]
// CHECK:STDOUT:   %complete_type.dce: <witness> = complete_type_witness %SubAssignWith.type.364 [concrete]
// CHECK:STDOUT:   %SubWith.facet.1e2: %SubWith.type.65f = facet_value %i32, (%SubWith.impl_witness.491) [concrete]
// CHECK:STDOUT:   %SubWith.WithSelf.Op.type.ec6: type = fn_type @SubWith.WithSelf.Op, @SubWith.WithSelf(%i32, %SubWith.facet.1e2) [concrete]
// CHECK:STDOUT:   %.5ae: type = fn_type_with_self_type %SubWith.WithSelf.Op.type.ec6, %SubWith.facet.1e2 [concrete]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.specific_fn.c36: <specific function> = specific_function %Int.as.SubWith.impl.Op.577, @Int.as.SubWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT:   %complete_type.1b1: <witness> = complete_type_witness %ptr.a17 [concrete]
// CHECK:STDOUT:   %SubAssignWith.assoc_type.ec0: type = assoc_entity_type @SubAssignWith, @SubAssignWith(%i32) [concrete]
// CHECK:STDOUT:   %assoc0.c97: %SubAssignWith.assoc_type.ec0 = assoc_entity element0, imports.%Core.Op.0cb [concrete]
// CHECK:STDOUT:   %complete_type.c65: <witness> = complete_type_witness %SubAssignWith.type.00e [concrete]
// CHECK:STDOUT:   %SubAssignWith.facet.cac: %SubAssignWith.type.00e = facet_value %i32, (%SubAssignWith.impl_witness.b41) [concrete]
// CHECK:STDOUT:   %SubAssignWith.WithSelf.Op.type.edf: type = fn_type @SubAssignWith.WithSelf.Op, @SubAssignWith.WithSelf(%i32, %SubAssignWith.facet.cac) [concrete]
// CHECK:STDOUT:   %.56c: type = fn_type_with_self_type %SubAssignWith.WithSelf.Op.type.edf, %SubAssignWith.facet.cac [concrete]
// CHECK:STDOUT:   %Int.as.SubAssignWith.impl.Op.type.88d5d9.2: type = fn_type @Int.as.SubAssignWith.impl.Op.1, @Int.as.SubAssignWith.impl(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %Int.as.SubAssignWith.impl.Op.a9f98e.2: %Int.as.SubAssignWith.impl.Op.type.88d5d9.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.SubAssignWith.impl.Op.specific_fn.5935f4.1: <specific function> = specific_function %Int.as.SubAssignWith.impl.Op.a9f98e.2, @Int.as.SubAssignWith.impl.Op.1(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.163: @SubWith.WithSelf.%SubWith.assoc_type (%SubWith.assoc_type.dcd231.1) = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, loaded [symbolic = @SubWith.WithSelf.%assoc1 (constants.%assoc1.d5c412.1)]
// CHECK:STDOUT:   %Core.Op.3f2: @SubWith.WithSelf.%SubWith.WithSelf.Op.type (%SubWith.WithSelf.Op.type.556) = import_ref Core//prelude/operators/arithmetic, Op, loaded [symbolic = @SubWith.WithSelf.%SubWith.WithSelf.Op (constants.%SubWith.WithSelf.Op.394)]
// CHECK:STDOUT:   %Core.import_ref.fd1: @SubAssignWith.WithSelf.%SubAssignWith.assoc_type (%SubAssignWith.assoc_type.d95) = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, loaded [symbolic = @SubAssignWith.WithSelf.%assoc0 (constants.%assoc0.edf)]
// CHECK:STDOUT:   %Core.Op.0cb: @SubAssignWith.WithSelf.%SubAssignWith.WithSelf.Op.type (%SubAssignWith.WithSelf.Op.type.718) = import_ref Core//prelude/operators/arithmetic, Op, loaded [symbolic = @SubAssignWith.WithSelf.%SubAssignWith.WithSelf.Op (constants.%SubAssignWith.WithSelf.Op.47e)]
// CHECK:STDOUT:   %Core.import_ref.3f9: type = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.SubWith.impl.456.%Int (constants.%Int.f670f2.1)]
// CHECK:STDOUT:   %Core.import_ref.d86: @Int.as.SubWith.impl.456.%Int.as.SubWith.impl.Op.type (%Int.as.SubWith.impl.Op.type.9ae) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.SubWith.impl.456.%Int.as.SubWith.impl.Op (constants.%Int.as.SubWith.impl.Op.d5d)]
// CHECK:STDOUT:   %SubWith.impl_witness_table.4e3 = impl_witness_table (%Core.import_ref.3f9, %Core.import_ref.d86), @Int.as.SubWith.impl.456 [concrete]
// CHECK:STDOUT:   %Core.import_ref.7a6: @Int.as.SubAssignWith.impl.%Int.as.SubAssignWith.impl.Op.type.2 (%Int.as.SubAssignWith.impl.Op.type.006fca.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.SubAssignWith.impl.%Int.as.SubAssignWith.impl.Op.2 (constants.%Int.as.SubAssignWith.impl.Op.bf44bb.1)]
// CHECK:STDOUT:   %SubAssignWith.impl_witness_table.263 = impl_witness_table (%Core.import_ref.7a6), @Int.as.SubAssignWith.impl [concrete]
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
// CHECK:STDOUT:   %impl.elem1: %.3ed = impl_witness_access constants.%SubWith.impl_witness.f19, element1 [concrete = constants.%C.as.SubWith.impl.Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %a.ref, %impl.elem1
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %C.as.SubWith.impl.Op.call: init %C to %.loc28_26.1 = call %bound_method(%a.ref, %b.ref)
// CHECK:STDOUT:   return %C.as.SubWith.impl.Op.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @TestAssign(%a.param: %ptr.00e, %b.param: %C) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %ptr.00e = name_ref a, %a
// CHECK:STDOUT:   %.loc36: ref %C = deref %a.ref
// CHECK:STDOUT:   %b.ref: %C = name_ref b, %b
// CHECK:STDOUT:   %impl.elem0: %.51c = impl_witness_access constants.%SubAssignWith.impl_witness.1f4, element0 [concrete = constants.%C.as.SubAssignWith.impl.Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %.loc36, %impl.elem0
// CHECK:STDOUT:   %C.as.SubAssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method(%.loc36, %b.ref)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc36(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @TestNamedConstraintOp(%a.param: %D, %b.param: %D) -> out %return.param: %D {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %D = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %D = name_ref b, %b
// CHECK:STDOUT:   %impl.elem1: %.a88 = impl_witness_access constants.%SubWith.impl_witness.f30, element1 [concrete = constants.%D.as.SubWith.impl.Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %a.ref, %impl.elem1
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %D.as.SubWith.impl.Op.call: init %D to %.loc51_41.1 = call %bound_method(%a.ref, %b.ref)
// CHECK:STDOUT:   return %D.as.SubWith.impl.Op.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @TestNamedConstraintAssign(%a.param: %ptr.4a5, %b.param: %D) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %ptr.4a5 = name_ref a, %a
// CHECK:STDOUT:   %.loc59: ref %D = deref %a.ref
// CHECK:STDOUT:   %b.ref: %D = name_ref b, %b
// CHECK:STDOUT:   %impl.elem0: %.325 = impl_witness_access constants.%SubAssignWith.impl_witness.1c4, element0 [concrete = constants.%D.as.SubAssignWith.impl.Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %.loc59, %impl.elem0
// CHECK:STDOUT:   %D.as.SubAssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method(%.loc59, %b.ref)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @TestGenericOp(%T.loc63_19.2: %Sub.type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SubWith.type.loc65_12.2: type = facet_type <@SubWith, @SubWith(%T.as_type.loc63_34.1)> [symbolic = %SubWith.type.loc65_12.2 (constants.%SubWith.type.df6189.2)]
// CHECK:STDOUT:   %require_complete.loc65: <witness> = require_complete_type %SubWith.type.loc65_12.2 [symbolic = %require_complete.loc65 (constants.%require_complete.9c167a.2)]
// CHECK:STDOUT:   %SubWith.assoc_type: type = assoc_entity_type @SubWith, @SubWith(%T.as_type.loc63_34.1) [symbolic = %SubWith.assoc_type (constants.%SubWith.assoc_type.a78d86.2)]
// CHECK:STDOUT:   %assoc1: @TestGenericOp.%SubWith.assoc_type (%SubWith.assoc_type.a78d86.2) = assoc_entity element1, imports.%Core.Op.3f2 [symbolic = %assoc1 (constants.%assoc1.ca1267.2)]
// CHECK:STDOUT:   %SubWith.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc63_19.1, @SubWith, @SubWith(%T.as_type.loc63_34.1) [symbolic = %SubWith.lookup_impl_witness (constants.%SubWith.lookup_impl_witness.c8a)]
// CHECK:STDOUT:   %SubWith.facet: @TestGenericOp.%SubWith.type.loc65_12.2 (%SubWith.type.df6189.2) = facet_value %T.as_type.loc63_34.1, (%SubWith.lookup_impl_witness) [symbolic = %SubWith.facet (constants.%SubWith.facet.c55)]
// CHECK:STDOUT:   %SubWith.WithSelf.Op.type: type = fn_type @SubWith.WithSelf.Op, @SubWith.WithSelf(%T.as_type.loc63_34.1, %SubWith.facet) [symbolic = %SubWith.WithSelf.Op.type (constants.%SubWith.WithSelf.Op.type.0a7)]
// CHECK:STDOUT:   %.loc65_12.2: type = fn_type_with_self_type %SubWith.WithSelf.Op.type, %SubWith.facet [symbolic = %.loc65_12.2 (constants.%.b24)]
// CHECK:STDOUT:   %impl.elem1.loc65_12.2: @TestGenericOp.%.loc65_12.2 (%.b24) = impl_witness_access %SubWith.lookup_impl_witness, element1 [symbolic = %impl.elem1.loc65_12.2 (constants.%impl.elem1.060)]
// CHECK:STDOUT:   %specific_impl_fn.loc65_12.2: <specific function> = specific_impl_function %impl.elem1.loc65_12.2, @SubWith.WithSelf.Op(%T.as_type.loc63_34.1, %SubWith.facet) [symbolic = %specific_impl_fn.loc65_12.2 (constants.%specific_impl_fn.4c2)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: @TestGenericOp.%T.as_type.loc63_34.1 (%T.as_type.4a2), %b.param: @TestGenericOp.%T.as_type.loc63_34.1 (%T.as_type.4a2)) -> out %return.param: @TestGenericOp.%T.as_type.loc63_34.1 (%T.as_type.4a2) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %a.ref: @TestGenericOp.%T.as_type.loc63_34.1 (%T.as_type.4a2) = name_ref a, %a
// CHECK:STDOUT:     %b.ref: @TestGenericOp.%T.as_type.loc63_34.1 (%T.as_type.4a2) = name_ref b, %b
// CHECK:STDOUT:     %SubWith.type.loc65_12.1: type = facet_type <@SubWith, @SubWith(constants.%T.as_type.4a2)> [symbolic = %SubWith.type.loc65_12.2 (constants.%SubWith.type.df6189.2)]
// CHECK:STDOUT:     %.loc65_12.1: @TestGenericOp.%SubWith.assoc_type (%SubWith.assoc_type.a78d86.2) = specific_constant imports.%Core.import_ref.163, @SubWith.WithSelf(constants.%T.as_type.4a2, constants.%Self.de5b14.1) [symbolic = %assoc1 (constants.%assoc1.ca1267.2)]
// CHECK:STDOUT:     %Op.ref: @TestGenericOp.%SubWith.assoc_type (%SubWith.assoc_type.a78d86.2) = name_ref Op, %.loc65_12.1 [symbolic = %assoc1 (constants.%assoc1.ca1267.2)]
// CHECK:STDOUT:     %impl.elem1.loc65_12.1: @TestGenericOp.%.loc65_12.2 (%.b24) = impl_witness_access constants.%SubWith.lookup_impl_witness.c8a, element1 [symbolic = %impl.elem1.loc65_12.2 (constants.%impl.elem1.060)]
// CHECK:STDOUT:     %bound_method.loc65_12.1: <bound method> = bound_method %a.ref, %impl.elem1.loc65_12.1
// CHECK:STDOUT:     %specific_impl_fn.loc65_12.1: <specific function> = specific_impl_function %impl.elem1.loc65_12.1, @SubWith.WithSelf.Op(constants.%T.as_type.4a2, constants.%SubWith.facet.c55) [symbolic = %specific_impl_fn.loc65_12.2 (constants.%specific_impl_fn.4c2)]
// CHECK:STDOUT:     %bound_method.loc65_12.2: <bound method> = bound_method %a.ref, %specific_impl_fn.loc65_12.1
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SubWith.WithSelf.Op.call: init @TestGenericOp.%T.as_type.loc63_34.1 (%T.as_type.4a2) to %.loc63_46.1 = call %bound_method.loc65_12.2(%a.ref, %b.ref)
// CHECK:STDOUT:     return %SubWith.WithSelf.Op.call to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @TestGenericAssign(%T.loc69_23.2: %SubAssign.type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SubAssignWith.type.loc71_6.2: type = facet_type <@SubAssignWith, @SubAssignWith(%T.as_type.loc69_45.1)> [symbolic = %SubAssignWith.type.loc71_6.2 (constants.%SubAssignWith.type.32142c.2)]
// CHECK:STDOUT:   %require_complete.loc71: <witness> = require_complete_type %SubAssignWith.type.loc71_6.2 [symbolic = %require_complete.loc71 (constants.%require_complete.76d6e7.2)]
// CHECK:STDOUT:   %SubAssignWith.assoc_type: type = assoc_entity_type @SubAssignWith, @SubAssignWith(%T.as_type.loc69_45.1) [symbolic = %SubAssignWith.assoc_type (constants.%SubAssignWith.assoc_type.47e075.2)]
// CHECK:STDOUT:   %assoc0: @TestGenericAssign.%SubAssignWith.assoc_type (%SubAssignWith.assoc_type.47e075.2) = assoc_entity element0, imports.%Core.Op.0cb [symbolic = %assoc0 (constants.%assoc0.b5a13c.2)]
// CHECK:STDOUT:   %SubAssignWith.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc69_23.1, @SubAssignWith, @SubAssignWith(%T.as_type.loc69_45.1) [symbolic = %SubAssignWith.lookup_impl_witness (constants.%SubAssignWith.lookup_impl_witness)]
// CHECK:STDOUT:   %SubAssignWith.facet: @TestGenericAssign.%SubAssignWith.type.loc71_6.2 (%SubAssignWith.type.32142c.2) = facet_value %T.as_type.loc69_45.1, (%SubAssignWith.lookup_impl_witness) [symbolic = %SubAssignWith.facet (constants.%SubAssignWith.facet.45d)]
// CHECK:STDOUT:   %SubAssignWith.WithSelf.Op.type: type = fn_type @SubAssignWith.WithSelf.Op, @SubAssignWith.WithSelf(%T.as_type.loc69_45.1, %SubAssignWith.facet) [symbolic = %SubAssignWith.WithSelf.Op.type (constants.%SubAssignWith.WithSelf.Op.type.76b)]
// CHECK:STDOUT:   %.loc71_6.2: type = fn_type_with_self_type %SubAssignWith.WithSelf.Op.type, %SubAssignWith.facet [symbolic = %.loc71_6.2 (constants.%.57b)]
// CHECK:STDOUT:   %impl.elem0.loc71_6.2: @TestGenericAssign.%.loc71_6.2 (%.57b) = impl_witness_access %SubAssignWith.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc71_6.2 (constants.%impl.elem0.e97)]
// CHECK:STDOUT:   %specific_impl_fn.loc71_6.2: <specific function> = specific_impl_function %impl.elem0.loc71_6.2, @SubAssignWith.WithSelf.Op(%T.as_type.loc69_45.1, %SubAssignWith.facet) [symbolic = %specific_impl_fn.loc71_6.2 (constants.%specific_impl_fn.377)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: @TestGenericAssign.%ptr.loc69_45.1 (%ptr.713), %b.param: @TestGenericAssign.%T.as_type.loc69_45.1 (%T.as_type.392)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %a.ref: @TestGenericAssign.%ptr.loc69_45.1 (%ptr.713) = name_ref a, %a
// CHECK:STDOUT:     %.loc71_3: ref @TestGenericAssign.%T.as_type.loc69_45.1 (%T.as_type.392) = deref %a.ref
// CHECK:STDOUT:     %b.ref: @TestGenericAssign.%T.as_type.loc69_45.1 (%T.as_type.392) = name_ref b, %b
// CHECK:STDOUT:     %SubAssignWith.type.loc71_6.1: type = facet_type <@SubAssignWith, @SubAssignWith(constants.%T.as_type.392)> [symbolic = %SubAssignWith.type.loc71_6.2 (constants.%SubAssignWith.type.32142c.2)]
// CHECK:STDOUT:     %.loc71_6.1: @TestGenericAssign.%SubAssignWith.assoc_type (%SubAssignWith.assoc_type.47e075.2) = specific_constant imports.%Core.import_ref.fd1, @SubAssignWith.WithSelf(constants.%T.as_type.392, constants.%Self.7a909a.1) [symbolic = %assoc0 (constants.%assoc0.b5a13c.2)]
// CHECK:STDOUT:     %Op.ref: @TestGenericAssign.%SubAssignWith.assoc_type (%SubAssignWith.assoc_type.47e075.2) = name_ref Op, %.loc71_6.1 [symbolic = %assoc0 (constants.%assoc0.b5a13c.2)]
// CHECK:STDOUT:     %impl.elem0.loc71_6.1: @TestGenericAssign.%.loc71_6.2 (%.57b) = impl_witness_access constants.%SubAssignWith.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc71_6.2 (constants.%impl.elem0.e97)]
// CHECK:STDOUT:     %bound_method.loc71_6.1: <bound method> = bound_method %.loc71_3, %impl.elem0.loc71_6.1
// CHECK:STDOUT:     %specific_impl_fn.loc71_6.1: <specific function> = specific_impl_function %impl.elem0.loc71_6.1, @SubAssignWith.WithSelf.Op(constants.%T.as_type.392, constants.%SubAssignWith.facet.45d) [symbolic = %specific_impl_fn.loc71_6.2 (constants.%specific_impl_fn.377)]
// CHECK:STDOUT:     %bound_method.loc71_6.2: <bound method> = bound_method %.loc71_3, %specific_impl_fn.loc71_6.1
// CHECK:STDOUT:     %SubAssignWith.WithSelf.Op.call: init %empty_tuple.type = call %bound_method.loc71_6.2(%.loc71_3, %b.ref)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericOp(constants.%T.431) {
// CHECK:STDOUT:   %T.patt.loc63_19.2 => constants.%T.patt.302
// CHECK:STDOUT:   %T.loc63_19.1 => constants.%T.431
// CHECK:STDOUT:   %T.as_type.loc63_34.1 => constants.%T.as_type.4a2
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.f43
// CHECK:STDOUT:   %a.param_patt.loc63_32.2 => constants.%a.param_patt.3bf
// CHECK:STDOUT:   %a.patt.loc63_32.2 => constants.%a.patt.bcd
// CHECK:STDOUT:   %b.param_patt.loc63_38.2 => constants.%b.param_patt.7e1
// CHECK:STDOUT:   %b.patt.loc63_38.2 => constants.%b.patt.5a9
// CHECK:STDOUT:   %.loc63_46.2 => constants.%.888
// CHECK:STDOUT:   %return.param_patt.loc63_46.2 => constants.%return.param_patt.591
// CHECK:STDOUT:   %return.patt.loc63_43.2 => constants.%return.patt.eae
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericAssign(constants.%T.02a) {
// CHECK:STDOUT:   %T.patt.loc69_23.2 => constants.%T.patt.b6d
// CHECK:STDOUT:   %T.loc69_23.1 => constants.%T.02a
// CHECK:STDOUT:   %T.as_type.loc69_45.1 => constants.%T.as_type.392
// CHECK:STDOUT:   %ptr.loc69_45.1 => constants.%ptr.713
// CHECK:STDOUT:   %pattern_type.loc69_42 => constants.%pattern_type.4d0
// CHECK:STDOUT:   %a.param_patt.loc69_42.2 => constants.%a.param_patt.221
// CHECK:STDOUT:   %a.patt.loc69_42.2 => constants.%a.patt.776
// CHECK:STDOUT:   %pattern_type.loc69_49 => constants.%pattern_type.5e3
// CHECK:STDOUT:   %b.param_patt.loc69_49.2 => constants.%b.param_patt.005
// CHECK:STDOUT:   %b.patt.loc69_49.2 => constants.%b.patt.e5c
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericOp(constants.%Sub.facet.55b) {
// CHECK:STDOUT:   %T.patt.loc63_19.2 => constants.%T.patt.302
// CHECK:STDOUT:   %T.loc63_19.1 => constants.%Sub.facet.55b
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
// CHECK:STDOUT:   %SubWith.type.loc65_12.2 => constants.%SubWith.type.cbd
// CHECK:STDOUT:   %require_complete.loc65 => constants.%complete_type.77d
// CHECK:STDOUT:   %SubWith.assoc_type => constants.%SubWith.assoc_type.4d9
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.ee3
// CHECK:STDOUT:   %SubWith.lookup_impl_witness => constants.%SubWith.impl_witness.f19
// CHECK:STDOUT:   %SubWith.facet => constants.%SubWith.facet.f9a
// CHECK:STDOUT:   %SubWith.WithSelf.Op.type => constants.%SubWith.WithSelf.Op.type.022
// CHECK:STDOUT:   %.loc65_12.2 => constants.%.3ed
// CHECK:STDOUT:   %impl.elem1.loc65_12.2 => constants.%C.as.SubWith.impl.Op
// CHECK:STDOUT:   %specific_impl_fn.loc65_12.2 => constants.%C.as.SubWith.impl.Op
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericAssign(constants.%SubAssign.facet.35f) {
// CHECK:STDOUT:   %T.patt.loc69_23.2 => constants.%T.patt.b6d
// CHECK:STDOUT:   %T.loc69_23.1 => constants.%SubAssign.facet.35f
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
// CHECK:STDOUT:   %SubAssignWith.type.loc71_6.2 => constants.%SubAssignWith.type.ad3
// CHECK:STDOUT:   %require_complete.loc71 => constants.%complete_type.83c
// CHECK:STDOUT:   %SubAssignWith.assoc_type => constants.%SubAssignWith.assoc_type.4d8
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.cfb
// CHECK:STDOUT:   %SubAssignWith.lookup_impl_witness => constants.%SubAssignWith.impl_witness.1f4
// CHECK:STDOUT:   %SubAssignWith.facet => constants.%SubAssignWith.facet.b92
// CHECK:STDOUT:   %SubAssignWith.WithSelf.Op.type => constants.%SubAssignWith.WithSelf.Op.type.6e3
// CHECK:STDOUT:   %.loc71_6.2 => constants.%.51c
// CHECK:STDOUT:   %impl.elem0.loc71_6.2 => constants.%C.as.SubAssignWith.impl.Op
// CHECK:STDOUT:   %specific_impl_fn.loc71_6.2 => constants.%C.as.SubAssignWith.impl.Op
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericOp(constants.%Sub.facet.e29) {
// CHECK:STDOUT:   %T.patt.loc63_19.2 => constants.%T.patt.302
// CHECK:STDOUT:   %T.loc63_19.1 => constants.%Sub.facet.e29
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
// CHECK:STDOUT:   %SubWith.type.loc65_12.2 => constants.%SubWith.type.bd8
// CHECK:STDOUT:   %require_complete.loc65 => constants.%complete_type.9c3
// CHECK:STDOUT:   %SubWith.assoc_type => constants.%SubWith.assoc_type.12c
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.4ad
// CHECK:STDOUT:   %SubWith.lookup_impl_witness => constants.%SubWith.impl_witness.f30
// CHECK:STDOUT:   %SubWith.facet => constants.%SubWith.facet.53c
// CHECK:STDOUT:   %SubWith.WithSelf.Op.type => constants.%SubWith.WithSelf.Op.type.9537
// CHECK:STDOUT:   %.loc65_12.2 => constants.%.a88
// CHECK:STDOUT:   %impl.elem1.loc65_12.2 => constants.%D.as.SubWith.impl.Op
// CHECK:STDOUT:   %specific_impl_fn.loc65_12.2 => constants.%D.as.SubWith.impl.Op
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericAssign(constants.%SubAssign.facet.193) {
// CHECK:STDOUT:   %T.patt.loc69_23.2 => constants.%T.patt.b6d
// CHECK:STDOUT:   %T.loc69_23.1 => constants.%SubAssign.facet.193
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
// CHECK:STDOUT:   %SubAssignWith.type.loc71_6.2 => constants.%SubAssignWith.type.364
// CHECK:STDOUT:   %require_complete.loc71 => constants.%complete_type.dce
// CHECK:STDOUT:   %SubAssignWith.assoc_type => constants.%SubAssignWith.assoc_type.3bb
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.61c
// CHECK:STDOUT:   %SubAssignWith.lookup_impl_witness => constants.%SubAssignWith.impl_witness.1c4
// CHECK:STDOUT:   %SubAssignWith.facet => constants.%SubAssignWith.facet.74a
// CHECK:STDOUT:   %SubAssignWith.WithSelf.Op.type => constants.%SubAssignWith.WithSelf.Op.type.d48
// CHECK:STDOUT:   %.loc71_6.2 => constants.%.325
// CHECK:STDOUT:   %impl.elem0.loc71_6.2 => constants.%D.as.SubAssignWith.impl.Op
// CHECK:STDOUT:   %specific_impl_fn.loc71_6.2 => constants.%D.as.SubAssignWith.impl.Op
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericOp(constants.%Sub.facet.b4a) {
// CHECK:STDOUT:   %T.patt.loc63_19.2 => constants.%T.patt.302
// CHECK:STDOUT:   %T.loc63_19.1 => constants.%Sub.facet.b4a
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
// CHECK:STDOUT:   %SubWith.type.loc65_12.2 => constants.%SubWith.type.65f
// CHECK:STDOUT:   %require_complete.loc65 => constants.%complete_type.ec9
// CHECK:STDOUT:   %SubWith.assoc_type => constants.%SubWith.assoc_type.9b6
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.c2a
// CHECK:STDOUT:   %SubWith.lookup_impl_witness => constants.%SubWith.impl_witness.491
// CHECK:STDOUT:   %SubWith.facet => constants.%SubWith.facet.1e2
// CHECK:STDOUT:   %SubWith.WithSelf.Op.type => constants.%SubWith.WithSelf.Op.type.ec6
// CHECK:STDOUT:   %.loc65_12.2 => constants.%.5ae
// CHECK:STDOUT:   %impl.elem1.loc65_12.2 => constants.%Int.as.SubWith.impl.Op.577
// CHECK:STDOUT:   %specific_impl_fn.loc65_12.2 => constants.%Int.as.SubWith.impl.Op.specific_fn.c36
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericAssign(constants.%SubAssign.facet.795) {
// CHECK:STDOUT:   %T.patt.loc69_23.2 => constants.%T.patt.b6d
// CHECK:STDOUT:   %T.loc69_23.1 => constants.%SubAssign.facet.795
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
// CHECK:STDOUT:   %SubAssignWith.type.loc71_6.2 => constants.%SubAssignWith.type.00e
// CHECK:STDOUT:   %require_complete.loc71 => constants.%complete_type.c65
// CHECK:STDOUT:   %SubAssignWith.assoc_type => constants.%SubAssignWith.assoc_type.ec0
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.c97
// CHECK:STDOUT:   %SubAssignWith.lookup_impl_witness => constants.%SubAssignWith.impl_witness.b41
// CHECK:STDOUT:   %SubAssignWith.facet => constants.%SubAssignWith.facet.cac
// CHECK:STDOUT:   %SubAssignWith.WithSelf.Op.type => constants.%SubAssignWith.WithSelf.Op.type.edf
// CHECK:STDOUT:   %.loc71_6.2 => constants.%.56c
// CHECK:STDOUT:   %impl.elem0.loc71_6.2 => constants.%Int.as.SubAssignWith.impl.Op.a9f98e.2
// CHECK:STDOUT:   %specific_impl_fn.loc71_6.2 => constants.%Int.as.SubAssignWith.impl.Op.specific_fn.5935f4.1
// CHECK:STDOUT: }
// CHECK:STDOUT:
