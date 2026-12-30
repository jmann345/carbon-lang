// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/operators/overloaded/mul.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/operators/overloaded/mul.carbon

// This file was generated from binary_op.carbon.tmpl. Run make_tests.sh to regenerate.

package User;

class C {};

impl C as Core.MulWith(C) where .Result = C {
  fn Op(unused self: C, unused other: C) -> C {
    return {};
  }
}
impl C as Core.MulAssignWith(C) {
  fn Op(unused ref self: C, unused other: C) {}
}

fn TestOp(a: C, b: C) -> C {
  //@dump-sem-ir-begin
  return a * b;
  //@dump-sem-ir-end
}

fn TestAssign(a: C*, b: C) {
  //@dump-sem-ir-begin
  *a *= b;
  //@dump-sem-ir-end
}

class D {};

impl D as Core.Mul {
  fn Op(unused self: D, unused other: D) -> D {
    return {};
  }
}
impl D as Core.MulAssign {
  fn Op(unused ref self: D, unused other: D) {}
}

fn TestNamedConstraintOp(a: D, b: D) -> D {
  //@dump-sem-ir-begin
  return a * b;
  //@dump-sem-ir-end
}

fn TestNamedConstraintAssign(a: D*, b: D) {
  //@dump-sem-ir-begin
  *a *= b;
  //@dump-sem-ir-end
}

fn TestGenericOp[T: Core.Mul](a: T, b: T) -> T {
  //@dump-sem-ir-begin
  return a * b;
  //@dump-sem-ir-end
}

fn TestGenericAssign[T: Core.MulAssign](a: T*, b: T) {
  //@dump-sem-ir-begin
  *a *= b;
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

// CHECK:STDOUT: --- mul.carbon = $mul
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type.357: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Other: type = symbolic_binding Other, 0 [symbolic]
// CHECK:STDOUT:   %MulWith.type.090ec3.1: type = facet_type <@MulWith, @MulWith(%Other)> [symbolic]
// CHECK:STDOUT:   %Self.073ddf.1: %MulWith.type.090ec3.1 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %MulWith.assoc_type.45815a.1: type = assoc_entity_type @MulWith, @MulWith(%Other) [symbolic]
// CHECK:STDOUT:   %assoc1.968904.1: %MulWith.assoc_type.45815a.1 = assoc_entity element1, imports.%Core.Op.e6a [symbolic]
// CHECK:STDOUT:   %MulWith.WithSelf.Op.type.8b9: type = fn_type @MulWith.WithSelf.Op, @MulWith.WithSelf(%Other, %Self.073ddf.1) [symbolic]
// CHECK:STDOUT:   %MulWith.WithSelf.Op.55a: %MulWith.WithSelf.Op.type.8b9 = struct_value () [symbolic]
// CHECK:STDOUT:   %MulWith.type.965: type = facet_type <@MulWith, @MulWith(%C)> [concrete]
// CHECK:STDOUT:   %MulWith.assoc_type.813: type = assoc_entity_type @MulWith, @MulWith(%C) [concrete]
// CHECK:STDOUT:   %assoc1.2b8: %MulWith.assoc_type.813 = assoc_entity element1, imports.%Core.Op.e6a [concrete]
// CHECK:STDOUT:   %MulWith.impl_witness.aa7: <witness> = impl_witness @C.as.MulWith.impl.%MulWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.4a7: type = pattern_type %C [concrete]
// CHECK:STDOUT:   %.79c: Core.Form = init_form %C [concrete]
// CHECK:STDOUT:   %return.param_patt.415: %pattern_type.4a7 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.340: %pattern_type.4a7 = return_slot_pattern %return.param_patt.415, %C [concrete]
// CHECK:STDOUT:   %C.as.MulWith.impl.Op.type: type = fn_type @C.as.MulWith.impl.Op [concrete]
// CHECK:STDOUT:   %C.as.MulWith.impl.Op: %C.as.MulWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %MulWith.facet.c64: %MulWith.type.965 = facet_value %C, (%MulWith.impl_witness.aa7) [concrete]
// CHECK:STDOUT:   %MulWith.WithSelf.Op.type.4dc: type = fn_type @MulWith.WithSelf.Op, @MulWith.WithSelf(%C, %MulWith.facet.c64) [concrete]
// CHECK:STDOUT:   %MulAssignWith.type.9b4d77.1: type = facet_type <@MulAssignWith, @MulAssignWith(%Other)> [symbolic]
// CHECK:STDOUT:   %Self.da84c1.1: %MulAssignWith.type.9b4d77.1 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %MulAssignWith.assoc_type.28b: type = assoc_entity_type @MulAssignWith, @MulAssignWith(%Other) [symbolic]
// CHECK:STDOUT:   %assoc0.59e: %MulAssignWith.assoc_type.28b = assoc_entity element0, imports.%Core.Op.566 [symbolic]
// CHECK:STDOUT:   %MulAssignWith.WithSelf.Op.type.11b: type = fn_type @MulAssignWith.WithSelf.Op, @MulAssignWith.WithSelf(%Other, %Self.da84c1.1) [symbolic]
// CHECK:STDOUT:   %MulAssignWith.WithSelf.Op.aae: %MulAssignWith.WithSelf.Op.type.11b = struct_value () [symbolic]
// CHECK:STDOUT:   %MulAssignWith.type.5f6: type = facet_type <@MulAssignWith, @MulAssignWith(%C)> [concrete]
// CHECK:STDOUT:   %MulAssignWith.impl_witness.cc2: <witness> = impl_witness @C.as.MulAssignWith.impl.%MulAssignWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %MulAssignWith.assoc_type.06c: type = assoc_entity_type @MulAssignWith, @MulAssignWith(%C) [concrete]
// CHECK:STDOUT:   %assoc0.a16: %MulAssignWith.assoc_type.06c = assoc_entity element0, imports.%Core.Op.566 [concrete]
// CHECK:STDOUT:   %C.as.MulAssignWith.impl.Op.type: type = fn_type @C.as.MulAssignWith.impl.Op [concrete]
// CHECK:STDOUT:   %C.as.MulAssignWith.impl.Op: %C.as.MulAssignWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %MulAssignWith.facet.c2e: %MulAssignWith.type.5f6 = facet_value %C, (%MulAssignWith.impl_witness.cc2) [concrete]
// CHECK:STDOUT:   %MulAssignWith.WithSelf.Op.type.7dd: type = fn_type @MulAssignWith.WithSelf.Op, @MulAssignWith.WithSelf(%C, %MulAssignWith.facet.c2e) [concrete]
// CHECK:STDOUT:   %a.param_patt.2a5: %pattern_type.4a7 = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.a30: %pattern_type.4a7 = wrapper_binding_pattern a, %a.param_patt.2a5 [concrete]
// CHECK:STDOUT:   %b.param_patt.45f: %pattern_type.4a7 = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.562: %pattern_type.4a7 = wrapper_binding_pattern b, %b.param_patt.45f [concrete]
// CHECK:STDOUT:   %.819: type = fn_type_with_self_type %MulWith.WithSelf.Op.type.4dc, %MulWith.facet.c64 [concrete]
// CHECK:STDOUT:   %ptr.00e: type = ptr_type %C [concrete]
// CHECK:STDOUT:   %pattern_type.842: type = pattern_type %ptr.00e [concrete]
// CHECK:STDOUT:   %a.param_patt.4fa: %pattern_type.842 = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.eba: %pattern_type.842 = wrapper_binding_pattern a, %a.param_patt.4fa [concrete]
// CHECK:STDOUT:   %.caa: type = fn_type_with_self_type %MulAssignWith.WithSelf.Op.type.7dd, %MulAssignWith.facet.c2e [concrete]
// CHECK:STDOUT:   %D: type = class_type @D [concrete]
// CHECK:STDOUT:   %Mul.type: type = facet_type <@Mul> [concrete]
// CHECK:STDOUT:   %MulWith.impl_witness.157: <witness> = impl_witness @D.as.MulWith.impl.%MulWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.331: type = pattern_type %D [concrete]
// CHECK:STDOUT:   %.84d: Core.Form = init_form %D [concrete]
// CHECK:STDOUT:   %return.param_patt.835: %pattern_type.331 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.5ef: %pattern_type.331 = return_slot_pattern %return.param_patt.835, %D [concrete]
// CHECK:STDOUT:   %D.as.MulWith.impl.Op.type: type = fn_type @D.as.MulWith.impl.Op [concrete]
// CHECK:STDOUT:   %D.as.MulWith.impl.Op: %D.as.MulWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %MulWith.type.181: type = facet_type <@MulWith, @MulWith(%D)> [concrete]
// CHECK:STDOUT:   %MulWith.facet.f87: %MulWith.type.181 = facet_value %D, (%MulWith.impl_witness.157) [concrete]
// CHECK:STDOUT:   %MulWith.assoc_type.1e9: type = assoc_entity_type @MulWith, @MulWith(%D) [concrete]
// CHECK:STDOUT:   %assoc1.322: %MulWith.assoc_type.1e9 = assoc_entity element1, imports.%Core.Op.e6a [concrete]
// CHECK:STDOUT:   %MulWith.WithSelf.Op.type.5a7: type = fn_type @MulWith.WithSelf.Op, @MulWith.WithSelf(%D, %MulWith.facet.f87) [concrete]
// CHECK:STDOUT:   %MulAssign.type: type = facet_type <@MulAssign> [concrete]
// CHECK:STDOUT:   %MulAssignWith.impl_witness.4bf: <witness> = impl_witness @D.as.MulAssignWith.impl.%MulAssignWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %D.as.MulAssignWith.impl.Op.type: type = fn_type @D.as.MulAssignWith.impl.Op [concrete]
// CHECK:STDOUT:   %D.as.MulAssignWith.impl.Op: %D.as.MulAssignWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %MulAssignWith.type.068: type = facet_type <@MulAssignWith, @MulAssignWith(%D)> [concrete]
// CHECK:STDOUT:   %MulAssignWith.facet.d39: %MulAssignWith.type.068 = facet_value %D, (%MulAssignWith.impl_witness.4bf) [concrete]
// CHECK:STDOUT:   %MulAssignWith.assoc_type.26b: type = assoc_entity_type @MulAssignWith, @MulAssignWith(%D) [concrete]
// CHECK:STDOUT:   %assoc0.285: %MulAssignWith.assoc_type.26b = assoc_entity element0, imports.%Core.Op.566 [concrete]
// CHECK:STDOUT:   %MulAssignWith.WithSelf.Op.type.c8d: type = fn_type @MulAssignWith.WithSelf.Op, @MulAssignWith.WithSelf(%D, %MulAssignWith.facet.d39) [concrete]
// CHECK:STDOUT:   %a.param_patt.d0e: %pattern_type.331 = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.ec5: %pattern_type.331 = wrapper_binding_pattern a, %a.param_patt.d0e [concrete]
// CHECK:STDOUT:   %b.param_patt.110: %pattern_type.331 = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.14c: %pattern_type.331 = wrapper_binding_pattern b, %b.param_patt.110 [concrete]
// CHECK:STDOUT:   %.9b7: type = fn_type_with_self_type %MulWith.WithSelf.Op.type.5a7, %MulWith.facet.f87 [concrete]
// CHECK:STDOUT:   %ptr.4a5: type = ptr_type %D [concrete]
// CHECK:STDOUT:   %pattern_type.ceb: type = pattern_type %ptr.4a5 [concrete]
// CHECK:STDOUT:   %a.param_patt.609: %pattern_type.ceb = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.fac: %pattern_type.ceb = wrapper_binding_pattern a, %a.param_patt.609 [concrete]
// CHECK:STDOUT:   %.979: type = fn_type_with_self_type %MulAssignWith.WithSelf.Op.type.c8d, %MulAssignWith.facet.d39 [concrete]
// CHECK:STDOUT:   %pattern_type.ddb: type = pattern_type %Mul.type [concrete]
// CHECK:STDOUT:   %T.patt.662: %pattern_type.ddb = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.671: %Mul.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.cb6: type = facet_access_type %T.671 [symbolic]
// CHECK:STDOUT:   %pattern_type.7fa: type = pattern_type %T.as_type.cb6 [symbolic]
// CHECK:STDOUT:   %a.param_patt.697: %pattern_type.7fa = value_param_pattern [symbolic]
// CHECK:STDOUT:   %a.patt.7a8: %pattern_type.7fa = wrapper_binding_pattern a, %a.param_patt.697 [symbolic]
// CHECK:STDOUT:   %b.param_patt.fce: %pattern_type.7fa = value_param_pattern [symbolic]
// CHECK:STDOUT:   %b.patt.53a: %pattern_type.7fa = wrapper_binding_pattern b, %b.param_patt.fce [symbolic]
// CHECK:STDOUT:   %.a60: Core.Form = init_form %T.as_type.cb6 [symbolic]
// CHECK:STDOUT:   %return.param_patt.5d9: %pattern_type.7fa = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.7ad: %pattern_type.7fa = return_slot_pattern %return.param_patt.5d9, %T.as_type.cb6 [symbolic]
// CHECK:STDOUT:   %MulWith.type.5fad33.2: type = facet_type <@MulWith, @MulWith(%T.as_type.cb6)> [symbolic]
// CHECK:STDOUT:   %MulWith.assoc_type.01671b.2: type = assoc_entity_type @MulWith, @MulWith(%T.as_type.cb6) [symbolic]
// CHECK:STDOUT:   %assoc1.9d4457.2: %MulWith.assoc_type.01671b.2 = assoc_entity element1, imports.%Core.Op.e6a [symbolic]
// CHECK:STDOUT:   %require_complete.0caab3.2: <witness> = require_complete_type %MulWith.type.5fad33.2 [symbolic]
// CHECK:STDOUT:   %MulWith.lookup_impl_witness.114: <witness> = lookup_impl_witness %T.671, @MulWith, @MulWith(%T.as_type.cb6) [symbolic]
// CHECK:STDOUT:   %MulWith.facet.a28: %MulWith.type.5fad33.2 = facet_value %T.as_type.cb6, (%MulWith.lookup_impl_witness.114) [symbolic]
// CHECK:STDOUT:   %MulWith.WithSelf.Op.type.c89: type = fn_type @MulWith.WithSelf.Op, @MulWith.WithSelf(%T.as_type.cb6, %MulWith.facet.a28) [symbolic]
// CHECK:STDOUT:   %.ed0: type = fn_type_with_self_type %MulWith.WithSelf.Op.type.c89, %MulWith.facet.a28 [symbolic]
// CHECK:STDOUT:   %impl.elem1.fbf: %.ed0 = impl_witness_access %MulWith.lookup_impl_witness.114, element1 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.dd7: <specific function> = specific_impl_function %impl.elem1.fbf, @MulWith.WithSelf.Op(%T.as_type.cb6, %MulWith.facet.a28) [symbolic]
// CHECK:STDOUT:   %pattern_type.60d: type = pattern_type %MulAssign.type [concrete]
// CHECK:STDOUT:   %T.patt.574: %pattern_type.60d = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.80d: %MulAssign.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.d28: type = facet_access_type %T.80d [symbolic]
// CHECK:STDOUT:   %ptr.1e2: type = ptr_type %T.as_type.d28 [symbolic]
// CHECK:STDOUT:   %pattern_type.eb45: type = pattern_type %ptr.1e2 [symbolic]
// CHECK:STDOUT:   %a.param_patt.310: %pattern_type.eb45 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %a.patt.176: %pattern_type.eb45 = wrapper_binding_pattern a, %a.param_patt.310 [symbolic]
// CHECK:STDOUT:   %pattern_type.3de: type = pattern_type %T.as_type.d28 [symbolic]
// CHECK:STDOUT:   %b.param_patt.a8b: %pattern_type.3de = value_param_pattern [symbolic]
// CHECK:STDOUT:   %b.patt.32e: %pattern_type.3de = wrapper_binding_pattern b, %b.param_patt.a8b [symbolic]
// CHECK:STDOUT:   %MulAssignWith.type.3bd80c.2: type = facet_type <@MulAssignWith, @MulAssignWith(%T.as_type.d28)> [symbolic]
// CHECK:STDOUT:   %MulAssignWith.assoc_type.8d0f63.2: type = assoc_entity_type @MulAssignWith, @MulAssignWith(%T.as_type.d28) [symbolic]
// CHECK:STDOUT:   %assoc0.749ad9.2: %MulAssignWith.assoc_type.8d0f63.2 = assoc_entity element0, imports.%Core.Op.566 [symbolic]
// CHECK:STDOUT:   %require_complete.dbb802.2: <witness> = require_complete_type %MulAssignWith.type.3bd80c.2 [symbolic]
// CHECK:STDOUT:   %MulAssignWith.lookup_impl_witness: <witness> = lookup_impl_witness %T.80d, @MulAssignWith, @MulAssignWith(%T.as_type.d28) [symbolic]
// CHECK:STDOUT:   %MulAssignWith.facet.1df: %MulAssignWith.type.3bd80c.2 = facet_value %T.as_type.d28, (%MulAssignWith.lookup_impl_witness) [symbolic]
// CHECK:STDOUT:   %MulAssignWith.WithSelf.Op.type.46a: type = fn_type @MulAssignWith.WithSelf.Op, @MulAssignWith.WithSelf(%T.as_type.d28, %MulAssignWith.facet.1df) [symbolic]
// CHECK:STDOUT:   %.c13: type = fn_type_with_self_type %MulAssignWith.WithSelf.Op.type.46a, %MulAssignWith.facet.1df [symbolic]
// CHECK:STDOUT:   %impl.elem0.2d6: %.c13 = impl_witness_access %MulAssignWith.lookup_impl_witness, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.1ea: <specific function> = specific_impl_function %impl.elem0.2d6, @MulAssignWith.WithSelf.Op(%T.as_type.d28, %MulAssignWith.facet.1df) [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Int.f670f2.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.7dc: type = pattern_type %ptr.a17 [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %Mul.facet.ef0: %Mul.type = facet_value %C, (%MulWith.impl_witness.aa7) [concrete]
// CHECK:STDOUT:   %MulAssign.facet.644: %MulAssign.type = facet_value %C, (%MulAssignWith.impl_witness.cc2) [concrete]
// CHECK:STDOUT:   %Mul.facet.e20: %Mul.type = facet_value %D, (%MulWith.impl_witness.157) [concrete]
// CHECK:STDOUT:   %MulAssign.facet.e80: %MulAssign.type = facet_value %D, (%MulAssignWith.impl_witness.4bf) [concrete]
// CHECK:STDOUT:   %Int.as.MulWith.impl.Op.type.adc: type = fn_type @Int.as.MulWith.impl.Op.1, @Int.as.MulWith.impl.a09(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.MulWith.impl.Op.36a: %Int.as.MulWith.impl.Op.type.adc = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.7163d0.1: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.f670f2.1)> [symbolic]
// CHECK:STDOUT:   %U.51d: %ImplicitAs.type.7163d0.1 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %MulWith.type.5ad: type = facet_type <@MulWith, @MulWith(%i32)> [concrete]
// CHECK:STDOUT:   %MulWith.assoc_type.dd0: type = assoc_entity_type @MulWith, @MulWith(%i32) [concrete]
// CHECK:STDOUT:   %assoc1.ab6: %MulWith.assoc_type.dd0 = assoc_entity element1, imports.%Core.Op.e6a [concrete]
// CHECK:STDOUT:   %complete_type.219: <witness> = complete_type_witness %MulWith.type.5ad [concrete]
// CHECK:STDOUT:   %MulWith.impl_witness.309: <witness> = impl_witness imports.%MulWith.impl_witness_table.622, @Int.as.MulWith.impl.a09(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.MulWith.impl.Op.type.17d: type = fn_type @Int.as.MulWith.impl.Op.1, @Int.as.MulWith.impl.a09(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.MulWith.impl.Op.090: %Int.as.MulWith.impl.Op.type.17d = struct_value () [concrete]
// CHECK:STDOUT:   %Mul.facet.5e1: %Mul.type = facet_value %i32, (%MulWith.impl_witness.309) [concrete]
// CHECK:STDOUT:   %a.param_patt.076: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.96f: %pattern_type.d94 = wrapper_binding_pattern a, %a.param_patt.076 [concrete]
// CHECK:STDOUT:   %b.param_patt.1a2: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.3ca: %pattern_type.d94 = wrapper_binding_pattern b, %b.param_patt.1a2 [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %Int.as.MulAssignWith.impl.Op.type.22af39.1: type = fn_type @Int.as.MulAssignWith.impl.Op.1, @Int.as.MulAssignWith.impl(%N, %U.51d) [symbolic]
// CHECK:STDOUT:   %Int.as.MulAssignWith.impl.Op.9af4c0.1: %Int.as.MulAssignWith.impl.Op.type.22af39.1 = struct_value () [symbolic]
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
// CHECK:STDOUT:   %MulAssignWith.type.806: type = facet_type <@MulAssignWith, @MulAssignWith(%i32)> [concrete]
// CHECK:STDOUT:   %MulAssignWith.impl_witness.3af: <witness> = impl_witness imports.%MulAssignWith.impl_witness_table.48f, @Int.as.MulAssignWith.impl(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %MulAssign.facet.50a: %MulAssign.type = facet_value %i32, (%MulAssignWith.impl_witness.3af) [concrete]
// CHECK:STDOUT:   %a.param_patt.977: %pattern_type.7dc = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.b70: %pattern_type.7dc = wrapper_binding_pattern a, %a.param_patt.977 [concrete]
// CHECK:STDOUT:   %complete_type.82c: <witness> = complete_type_witness %MulWith.type.965 [concrete]
// CHECK:STDOUT:   %complete_type.a56: <witness> = complete_type_witness %ptr.00e [concrete]
// CHECK:STDOUT:   %complete_type.772: <witness> = complete_type_witness %MulAssignWith.type.5f6 [concrete]
// CHECK:STDOUT:   %complete_type.dfa: <witness> = complete_type_witness %MulWith.type.181 [concrete]
// CHECK:STDOUT:   %complete_type.320: <witness> = complete_type_witness %ptr.4a5 [concrete]
// CHECK:STDOUT:   %complete_type.6d9: <witness> = complete_type_witness %MulAssignWith.type.068 [concrete]
// CHECK:STDOUT:   %MulWith.facet.79d: %MulWith.type.5ad = facet_value %i32, (%MulWith.impl_witness.309) [concrete]
// CHECK:STDOUT:   %MulWith.WithSelf.Op.type.63c: type = fn_type @MulWith.WithSelf.Op, @MulWith.WithSelf(%i32, %MulWith.facet.79d) [concrete]
// CHECK:STDOUT:   %.b99: type = fn_type_with_self_type %MulWith.WithSelf.Op.type.63c, %MulWith.facet.79d [concrete]
// CHECK:STDOUT:   %Int.as.MulWith.impl.Op.specific_fn.eda: <specific function> = specific_function %Int.as.MulWith.impl.Op.090, @Int.as.MulWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT:   %complete_type.1b1: <witness> = complete_type_witness %ptr.a17 [concrete]
// CHECK:STDOUT:   %MulAssignWith.assoc_type.fc8: type = assoc_entity_type @MulAssignWith, @MulAssignWith(%i32) [concrete]
// CHECK:STDOUT:   %assoc0.a67: %MulAssignWith.assoc_type.fc8 = assoc_entity element0, imports.%Core.Op.566 [concrete]
// CHECK:STDOUT:   %complete_type.e6a: <witness> = complete_type_witness %MulAssignWith.type.806 [concrete]
// CHECK:STDOUT:   %MulAssignWith.facet.022: %MulAssignWith.type.806 = facet_value %i32, (%MulAssignWith.impl_witness.3af) [concrete]
// CHECK:STDOUT:   %MulAssignWith.WithSelf.Op.type.584: type = fn_type @MulAssignWith.WithSelf.Op, @MulAssignWith.WithSelf(%i32, %MulAssignWith.facet.022) [concrete]
// CHECK:STDOUT:   %.c6d: type = fn_type_with_self_type %MulAssignWith.WithSelf.Op.type.584, %MulAssignWith.facet.022 [concrete]
// CHECK:STDOUT:   %Int.as.MulAssignWith.impl.Op.type.085625.2: type = fn_type @Int.as.MulAssignWith.impl.Op.1, @Int.as.MulAssignWith.impl(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %Int.as.MulAssignWith.impl.Op.5c8072.2: %Int.as.MulAssignWith.impl.Op.type.085625.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.MulAssignWith.impl.Op.specific_fn.ca9a73.1: <specific function> = specific_function %Int.as.MulAssignWith.impl.Op.5c8072.2, @Int.as.MulAssignWith.impl.Op.1(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.c60: @MulWith.WithSelf.%MulWith.assoc_type (%MulWith.assoc_type.45815a.1) = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, loaded [symbolic = @MulWith.WithSelf.%assoc1 (constants.%assoc1.968904.1)]
// CHECK:STDOUT:   %Core.Op.e6a: @MulWith.WithSelf.%MulWith.WithSelf.Op.type (%MulWith.WithSelf.Op.type.8b9) = import_ref Core//prelude/operators/arithmetic, Op, loaded [symbolic = @MulWith.WithSelf.%MulWith.WithSelf.Op (constants.%MulWith.WithSelf.Op.55a)]
// CHECK:STDOUT:   %Core.import_ref.62d: @MulAssignWith.WithSelf.%MulAssignWith.assoc_type (%MulAssignWith.assoc_type.28b) = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, loaded [symbolic = @MulAssignWith.WithSelf.%assoc0 (constants.%assoc0.59e)]
// CHECK:STDOUT:   %Core.Op.566: @MulAssignWith.WithSelf.%MulAssignWith.WithSelf.Op.type (%MulAssignWith.WithSelf.Op.type.11b) = import_ref Core//prelude/operators/arithmetic, Op, loaded [symbolic = @MulAssignWith.WithSelf.%MulAssignWith.WithSelf.Op (constants.%MulAssignWith.WithSelf.Op.aae)]
// CHECK:STDOUT:   %Core.import_ref.3f9: type = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.MulWith.impl.a09.%Int (constants.%Int.f670f2.1)]
// CHECK:STDOUT:   %Core.import_ref.22e: @Int.as.MulWith.impl.a09.%Int.as.MulWith.impl.Op.type (%Int.as.MulWith.impl.Op.type.adc) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.MulWith.impl.a09.%Int.as.MulWith.impl.Op (constants.%Int.as.MulWith.impl.Op.36a)]
// CHECK:STDOUT:   %MulWith.impl_witness_table.622 = impl_witness_table (%Core.import_ref.3f9, %Core.import_ref.22e), @Int.as.MulWith.impl.a09 [concrete]
// CHECK:STDOUT:   %Core.import_ref.11f: @Int.as.MulAssignWith.impl.%Int.as.MulAssignWith.impl.Op.type.2 (%Int.as.MulAssignWith.impl.Op.type.22af39.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.MulAssignWith.impl.%Int.as.MulAssignWith.impl.Op.2 (constants.%Int.as.MulAssignWith.impl.Op.9af4c0.1)]
// CHECK:STDOUT:   %MulAssignWith.impl_witness_table.48f = impl_witness_table (%Core.import_ref.11f), @Int.as.MulAssignWith.impl [concrete]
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
// CHECK:STDOUT:   %impl.elem1: %.819 = impl_witness_access constants.%MulWith.impl_witness.aa7, element1 [concrete = constants.%C.as.MulWith.impl.Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %a.ref, %impl.elem1
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %C.as.MulWith.impl.Op.call: init %C to %.loc28_26.1 = call %bound_method(%a.ref, %b.ref)
// CHECK:STDOUT:   return %C.as.MulWith.impl.Op.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @TestAssign(%a.param: %ptr.00e, %b.param: %C) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %ptr.00e = name_ref a, %a
// CHECK:STDOUT:   %.loc36: ref %C = deref %a.ref
// CHECK:STDOUT:   %b.ref: %C = name_ref b, %b
// CHECK:STDOUT:   %impl.elem0: %.caa = impl_witness_access constants.%MulAssignWith.impl_witness.cc2, element0 [concrete = constants.%C.as.MulAssignWith.impl.Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %.loc36, %impl.elem0
// CHECK:STDOUT:   %C.as.MulAssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method(%.loc36, %b.ref)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc36(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @TestNamedConstraintOp(%a.param: %D, %b.param: %D) -> out %return.param: %D {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %D = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %D = name_ref b, %b
// CHECK:STDOUT:   %impl.elem1: %.9b7 = impl_witness_access constants.%MulWith.impl_witness.157, element1 [concrete = constants.%D.as.MulWith.impl.Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %a.ref, %impl.elem1
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %D.as.MulWith.impl.Op.call: init %D to %.loc51_41.1 = call %bound_method(%a.ref, %b.ref)
// CHECK:STDOUT:   return %D.as.MulWith.impl.Op.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @TestNamedConstraintAssign(%a.param: %ptr.4a5, %b.param: %D) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %ptr.4a5 = name_ref a, %a
// CHECK:STDOUT:   %.loc59: ref %D = deref %a.ref
// CHECK:STDOUT:   %b.ref: %D = name_ref b, %b
// CHECK:STDOUT:   %impl.elem0: %.979 = impl_witness_access constants.%MulAssignWith.impl_witness.4bf, element0 [concrete = constants.%D.as.MulAssignWith.impl.Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %.loc59, %impl.elem0
// CHECK:STDOUT:   %D.as.MulAssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method(%.loc59, %b.ref)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @TestGenericOp(%T.loc63_19.2: %Mul.type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %MulWith.type.loc65_12.2: type = facet_type <@MulWith, @MulWith(%T.as_type.loc63_34.1)> [symbolic = %MulWith.type.loc65_12.2 (constants.%MulWith.type.5fad33.2)]
// CHECK:STDOUT:   %require_complete.loc65: <witness> = require_complete_type %MulWith.type.loc65_12.2 [symbolic = %require_complete.loc65 (constants.%require_complete.0caab3.2)]
// CHECK:STDOUT:   %MulWith.assoc_type: type = assoc_entity_type @MulWith, @MulWith(%T.as_type.loc63_34.1) [symbolic = %MulWith.assoc_type (constants.%MulWith.assoc_type.01671b.2)]
// CHECK:STDOUT:   %assoc1: @TestGenericOp.%MulWith.assoc_type (%MulWith.assoc_type.01671b.2) = assoc_entity element1, imports.%Core.Op.e6a [symbolic = %assoc1 (constants.%assoc1.9d4457.2)]
// CHECK:STDOUT:   %MulWith.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc63_19.1, @MulWith, @MulWith(%T.as_type.loc63_34.1) [symbolic = %MulWith.lookup_impl_witness (constants.%MulWith.lookup_impl_witness.114)]
// CHECK:STDOUT:   %MulWith.facet: @TestGenericOp.%MulWith.type.loc65_12.2 (%MulWith.type.5fad33.2) = facet_value %T.as_type.loc63_34.1, (%MulWith.lookup_impl_witness) [symbolic = %MulWith.facet (constants.%MulWith.facet.a28)]
// CHECK:STDOUT:   %MulWith.WithSelf.Op.type: type = fn_type @MulWith.WithSelf.Op, @MulWith.WithSelf(%T.as_type.loc63_34.1, %MulWith.facet) [symbolic = %MulWith.WithSelf.Op.type (constants.%MulWith.WithSelf.Op.type.c89)]
// CHECK:STDOUT:   %.loc65_12.2: type = fn_type_with_self_type %MulWith.WithSelf.Op.type, %MulWith.facet [symbolic = %.loc65_12.2 (constants.%.ed0)]
// CHECK:STDOUT:   %impl.elem1.loc65_12.2: @TestGenericOp.%.loc65_12.2 (%.ed0) = impl_witness_access %MulWith.lookup_impl_witness, element1 [symbolic = %impl.elem1.loc65_12.2 (constants.%impl.elem1.fbf)]
// CHECK:STDOUT:   %specific_impl_fn.loc65_12.2: <specific function> = specific_impl_function %impl.elem1.loc65_12.2, @MulWith.WithSelf.Op(%T.as_type.loc63_34.1, %MulWith.facet) [symbolic = %specific_impl_fn.loc65_12.2 (constants.%specific_impl_fn.dd7)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: @TestGenericOp.%T.as_type.loc63_34.1 (%T.as_type.cb6), %b.param: @TestGenericOp.%T.as_type.loc63_34.1 (%T.as_type.cb6)) -> out %return.param: @TestGenericOp.%T.as_type.loc63_34.1 (%T.as_type.cb6) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %a.ref: @TestGenericOp.%T.as_type.loc63_34.1 (%T.as_type.cb6) = name_ref a, %a
// CHECK:STDOUT:     %b.ref: @TestGenericOp.%T.as_type.loc63_34.1 (%T.as_type.cb6) = name_ref b, %b
// CHECK:STDOUT:     %MulWith.type.loc65_12.1: type = facet_type <@MulWith, @MulWith(constants.%T.as_type.cb6)> [symbolic = %MulWith.type.loc65_12.2 (constants.%MulWith.type.5fad33.2)]
// CHECK:STDOUT:     %.loc65_12.1: @TestGenericOp.%MulWith.assoc_type (%MulWith.assoc_type.01671b.2) = specific_constant imports.%Core.import_ref.c60, @MulWith.WithSelf(constants.%T.as_type.cb6, constants.%Self.073ddf.1) [symbolic = %assoc1 (constants.%assoc1.9d4457.2)]
// CHECK:STDOUT:     %Op.ref: @TestGenericOp.%MulWith.assoc_type (%MulWith.assoc_type.01671b.2) = name_ref Op, %.loc65_12.1 [symbolic = %assoc1 (constants.%assoc1.9d4457.2)]
// CHECK:STDOUT:     %impl.elem1.loc65_12.1: @TestGenericOp.%.loc65_12.2 (%.ed0) = impl_witness_access constants.%MulWith.lookup_impl_witness.114, element1 [symbolic = %impl.elem1.loc65_12.2 (constants.%impl.elem1.fbf)]
// CHECK:STDOUT:     %bound_method.loc65_12.1: <bound method> = bound_method %a.ref, %impl.elem1.loc65_12.1
// CHECK:STDOUT:     %specific_impl_fn.loc65_12.1: <specific function> = specific_impl_function %impl.elem1.loc65_12.1, @MulWith.WithSelf.Op(constants.%T.as_type.cb6, constants.%MulWith.facet.a28) [symbolic = %specific_impl_fn.loc65_12.2 (constants.%specific_impl_fn.dd7)]
// CHECK:STDOUT:     %bound_method.loc65_12.2: <bound method> = bound_method %a.ref, %specific_impl_fn.loc65_12.1
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %MulWith.WithSelf.Op.call: init @TestGenericOp.%T.as_type.loc63_34.1 (%T.as_type.cb6) to %.loc63_46.1 = call %bound_method.loc65_12.2(%a.ref, %b.ref)
// CHECK:STDOUT:     return %MulWith.WithSelf.Op.call to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @TestGenericAssign(%T.loc69_23.2: %MulAssign.type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %MulAssignWith.type.loc71_6.2: type = facet_type <@MulAssignWith, @MulAssignWith(%T.as_type.loc69_45.1)> [symbolic = %MulAssignWith.type.loc71_6.2 (constants.%MulAssignWith.type.3bd80c.2)]
// CHECK:STDOUT:   %require_complete.loc71: <witness> = require_complete_type %MulAssignWith.type.loc71_6.2 [symbolic = %require_complete.loc71 (constants.%require_complete.dbb802.2)]
// CHECK:STDOUT:   %MulAssignWith.assoc_type: type = assoc_entity_type @MulAssignWith, @MulAssignWith(%T.as_type.loc69_45.1) [symbolic = %MulAssignWith.assoc_type (constants.%MulAssignWith.assoc_type.8d0f63.2)]
// CHECK:STDOUT:   %assoc0: @TestGenericAssign.%MulAssignWith.assoc_type (%MulAssignWith.assoc_type.8d0f63.2) = assoc_entity element0, imports.%Core.Op.566 [symbolic = %assoc0 (constants.%assoc0.749ad9.2)]
// CHECK:STDOUT:   %MulAssignWith.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc69_23.1, @MulAssignWith, @MulAssignWith(%T.as_type.loc69_45.1) [symbolic = %MulAssignWith.lookup_impl_witness (constants.%MulAssignWith.lookup_impl_witness)]
// CHECK:STDOUT:   %MulAssignWith.facet: @TestGenericAssign.%MulAssignWith.type.loc71_6.2 (%MulAssignWith.type.3bd80c.2) = facet_value %T.as_type.loc69_45.1, (%MulAssignWith.lookup_impl_witness) [symbolic = %MulAssignWith.facet (constants.%MulAssignWith.facet.1df)]
// CHECK:STDOUT:   %MulAssignWith.WithSelf.Op.type: type = fn_type @MulAssignWith.WithSelf.Op, @MulAssignWith.WithSelf(%T.as_type.loc69_45.1, %MulAssignWith.facet) [symbolic = %MulAssignWith.WithSelf.Op.type (constants.%MulAssignWith.WithSelf.Op.type.46a)]
// CHECK:STDOUT:   %.loc71_6.2: type = fn_type_with_self_type %MulAssignWith.WithSelf.Op.type, %MulAssignWith.facet [symbolic = %.loc71_6.2 (constants.%.c13)]
// CHECK:STDOUT:   %impl.elem0.loc71_6.2: @TestGenericAssign.%.loc71_6.2 (%.c13) = impl_witness_access %MulAssignWith.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc71_6.2 (constants.%impl.elem0.2d6)]
// CHECK:STDOUT:   %specific_impl_fn.loc71_6.2: <specific function> = specific_impl_function %impl.elem0.loc71_6.2, @MulAssignWith.WithSelf.Op(%T.as_type.loc69_45.1, %MulAssignWith.facet) [symbolic = %specific_impl_fn.loc71_6.2 (constants.%specific_impl_fn.1ea)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: @TestGenericAssign.%ptr.loc69_45.1 (%ptr.1e2), %b.param: @TestGenericAssign.%T.as_type.loc69_45.1 (%T.as_type.d28)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %a.ref: @TestGenericAssign.%ptr.loc69_45.1 (%ptr.1e2) = name_ref a, %a
// CHECK:STDOUT:     %.loc71_3: ref @TestGenericAssign.%T.as_type.loc69_45.1 (%T.as_type.d28) = deref %a.ref
// CHECK:STDOUT:     %b.ref: @TestGenericAssign.%T.as_type.loc69_45.1 (%T.as_type.d28) = name_ref b, %b
// CHECK:STDOUT:     %MulAssignWith.type.loc71_6.1: type = facet_type <@MulAssignWith, @MulAssignWith(constants.%T.as_type.d28)> [symbolic = %MulAssignWith.type.loc71_6.2 (constants.%MulAssignWith.type.3bd80c.2)]
// CHECK:STDOUT:     %.loc71_6.1: @TestGenericAssign.%MulAssignWith.assoc_type (%MulAssignWith.assoc_type.8d0f63.2) = specific_constant imports.%Core.import_ref.62d, @MulAssignWith.WithSelf(constants.%T.as_type.d28, constants.%Self.da84c1.1) [symbolic = %assoc0 (constants.%assoc0.749ad9.2)]
// CHECK:STDOUT:     %Op.ref: @TestGenericAssign.%MulAssignWith.assoc_type (%MulAssignWith.assoc_type.8d0f63.2) = name_ref Op, %.loc71_6.1 [symbolic = %assoc0 (constants.%assoc0.749ad9.2)]
// CHECK:STDOUT:     %impl.elem0.loc71_6.1: @TestGenericAssign.%.loc71_6.2 (%.c13) = impl_witness_access constants.%MulAssignWith.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc71_6.2 (constants.%impl.elem0.2d6)]
// CHECK:STDOUT:     %bound_method.loc71_6.1: <bound method> = bound_method %.loc71_3, %impl.elem0.loc71_6.1
// CHECK:STDOUT:     %specific_impl_fn.loc71_6.1: <specific function> = specific_impl_function %impl.elem0.loc71_6.1, @MulAssignWith.WithSelf.Op(constants.%T.as_type.d28, constants.%MulAssignWith.facet.1df) [symbolic = %specific_impl_fn.loc71_6.2 (constants.%specific_impl_fn.1ea)]
// CHECK:STDOUT:     %bound_method.loc71_6.2: <bound method> = bound_method %.loc71_3, %specific_impl_fn.loc71_6.1
// CHECK:STDOUT:     %MulAssignWith.WithSelf.Op.call: init %empty_tuple.type = call %bound_method.loc71_6.2(%.loc71_3, %b.ref)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericOp(constants.%T.671) {
// CHECK:STDOUT:   %T.patt.loc63_19.2 => constants.%T.patt.662
// CHECK:STDOUT:   %T.loc63_19.1 => constants.%T.671
// CHECK:STDOUT:   %T.as_type.loc63_34.1 => constants.%T.as_type.cb6
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.7fa
// CHECK:STDOUT:   %a.param_patt.loc63_32.2 => constants.%a.param_patt.697
// CHECK:STDOUT:   %a.patt.loc63_32.2 => constants.%a.patt.7a8
// CHECK:STDOUT:   %b.param_patt.loc63_38.2 => constants.%b.param_patt.fce
// CHECK:STDOUT:   %b.patt.loc63_38.2 => constants.%b.patt.53a
// CHECK:STDOUT:   %.loc63_46.2 => constants.%.a60
// CHECK:STDOUT:   %return.param_patt.loc63_46.2 => constants.%return.param_patt.5d9
// CHECK:STDOUT:   %return.patt.loc63_43.2 => constants.%return.patt.7ad
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericAssign(constants.%T.80d) {
// CHECK:STDOUT:   %T.patt.loc69_23.2 => constants.%T.patt.574
// CHECK:STDOUT:   %T.loc69_23.1 => constants.%T.80d
// CHECK:STDOUT:   %T.as_type.loc69_45.1 => constants.%T.as_type.d28
// CHECK:STDOUT:   %ptr.loc69_45.1 => constants.%ptr.1e2
// CHECK:STDOUT:   %pattern_type.loc69_42 => constants.%pattern_type.eb45
// CHECK:STDOUT:   %a.param_patt.loc69_42.2 => constants.%a.param_patt.310
// CHECK:STDOUT:   %a.patt.loc69_42.2 => constants.%a.patt.176
// CHECK:STDOUT:   %pattern_type.loc69_49 => constants.%pattern_type.3de
// CHECK:STDOUT:   %b.param_patt.loc69_49.2 => constants.%b.param_patt.a8b
// CHECK:STDOUT:   %b.patt.loc69_49.2 => constants.%b.patt.32e
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericOp(constants.%Mul.facet.ef0) {
// CHECK:STDOUT:   %T.patt.loc63_19.2 => constants.%T.patt.662
// CHECK:STDOUT:   %T.loc63_19.1 => constants.%Mul.facet.ef0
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
// CHECK:STDOUT:   %MulWith.type.loc65_12.2 => constants.%MulWith.type.965
// CHECK:STDOUT:   %require_complete.loc65 => constants.%complete_type.82c
// CHECK:STDOUT:   %MulWith.assoc_type => constants.%MulWith.assoc_type.813
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.2b8
// CHECK:STDOUT:   %MulWith.lookup_impl_witness => constants.%MulWith.impl_witness.aa7
// CHECK:STDOUT:   %MulWith.facet => constants.%MulWith.facet.c64
// CHECK:STDOUT:   %MulWith.WithSelf.Op.type => constants.%MulWith.WithSelf.Op.type.4dc
// CHECK:STDOUT:   %.loc65_12.2 => constants.%.819
// CHECK:STDOUT:   %impl.elem1.loc65_12.2 => constants.%C.as.MulWith.impl.Op
// CHECK:STDOUT:   %specific_impl_fn.loc65_12.2 => constants.%C.as.MulWith.impl.Op
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericAssign(constants.%MulAssign.facet.644) {
// CHECK:STDOUT:   %T.patt.loc69_23.2 => constants.%T.patt.574
// CHECK:STDOUT:   %T.loc69_23.1 => constants.%MulAssign.facet.644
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
// CHECK:STDOUT:   %MulAssignWith.type.loc71_6.2 => constants.%MulAssignWith.type.5f6
// CHECK:STDOUT:   %require_complete.loc71 => constants.%complete_type.772
// CHECK:STDOUT:   %MulAssignWith.assoc_type => constants.%MulAssignWith.assoc_type.06c
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.a16
// CHECK:STDOUT:   %MulAssignWith.lookup_impl_witness => constants.%MulAssignWith.impl_witness.cc2
// CHECK:STDOUT:   %MulAssignWith.facet => constants.%MulAssignWith.facet.c2e
// CHECK:STDOUT:   %MulAssignWith.WithSelf.Op.type => constants.%MulAssignWith.WithSelf.Op.type.7dd
// CHECK:STDOUT:   %.loc71_6.2 => constants.%.caa
// CHECK:STDOUT:   %impl.elem0.loc71_6.2 => constants.%C.as.MulAssignWith.impl.Op
// CHECK:STDOUT:   %specific_impl_fn.loc71_6.2 => constants.%C.as.MulAssignWith.impl.Op
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericOp(constants.%Mul.facet.e20) {
// CHECK:STDOUT:   %T.patt.loc63_19.2 => constants.%T.patt.662
// CHECK:STDOUT:   %T.loc63_19.1 => constants.%Mul.facet.e20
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
// CHECK:STDOUT:   %MulWith.type.loc65_12.2 => constants.%MulWith.type.181
// CHECK:STDOUT:   %require_complete.loc65 => constants.%complete_type.dfa
// CHECK:STDOUT:   %MulWith.assoc_type => constants.%MulWith.assoc_type.1e9
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.322
// CHECK:STDOUT:   %MulWith.lookup_impl_witness => constants.%MulWith.impl_witness.157
// CHECK:STDOUT:   %MulWith.facet => constants.%MulWith.facet.f87
// CHECK:STDOUT:   %MulWith.WithSelf.Op.type => constants.%MulWith.WithSelf.Op.type.5a7
// CHECK:STDOUT:   %.loc65_12.2 => constants.%.9b7
// CHECK:STDOUT:   %impl.elem1.loc65_12.2 => constants.%D.as.MulWith.impl.Op
// CHECK:STDOUT:   %specific_impl_fn.loc65_12.2 => constants.%D.as.MulWith.impl.Op
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericAssign(constants.%MulAssign.facet.e80) {
// CHECK:STDOUT:   %T.patt.loc69_23.2 => constants.%T.patt.574
// CHECK:STDOUT:   %T.loc69_23.1 => constants.%MulAssign.facet.e80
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
// CHECK:STDOUT:   %MulAssignWith.type.loc71_6.2 => constants.%MulAssignWith.type.068
// CHECK:STDOUT:   %require_complete.loc71 => constants.%complete_type.6d9
// CHECK:STDOUT:   %MulAssignWith.assoc_type => constants.%MulAssignWith.assoc_type.26b
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.285
// CHECK:STDOUT:   %MulAssignWith.lookup_impl_witness => constants.%MulAssignWith.impl_witness.4bf
// CHECK:STDOUT:   %MulAssignWith.facet => constants.%MulAssignWith.facet.d39
// CHECK:STDOUT:   %MulAssignWith.WithSelf.Op.type => constants.%MulAssignWith.WithSelf.Op.type.c8d
// CHECK:STDOUT:   %.loc71_6.2 => constants.%.979
// CHECK:STDOUT:   %impl.elem0.loc71_6.2 => constants.%D.as.MulAssignWith.impl.Op
// CHECK:STDOUT:   %specific_impl_fn.loc71_6.2 => constants.%D.as.MulAssignWith.impl.Op
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericOp(constants.%Mul.facet.5e1) {
// CHECK:STDOUT:   %T.patt.loc63_19.2 => constants.%T.patt.662
// CHECK:STDOUT:   %T.loc63_19.1 => constants.%Mul.facet.5e1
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
// CHECK:STDOUT:   %MulWith.type.loc65_12.2 => constants.%MulWith.type.5ad
// CHECK:STDOUT:   %require_complete.loc65 => constants.%complete_type.219
// CHECK:STDOUT:   %MulWith.assoc_type => constants.%MulWith.assoc_type.dd0
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.ab6
// CHECK:STDOUT:   %MulWith.lookup_impl_witness => constants.%MulWith.impl_witness.309
// CHECK:STDOUT:   %MulWith.facet => constants.%MulWith.facet.79d
// CHECK:STDOUT:   %MulWith.WithSelf.Op.type => constants.%MulWith.WithSelf.Op.type.63c
// CHECK:STDOUT:   %.loc65_12.2 => constants.%.b99
// CHECK:STDOUT:   %impl.elem1.loc65_12.2 => constants.%Int.as.MulWith.impl.Op.090
// CHECK:STDOUT:   %specific_impl_fn.loc65_12.2 => constants.%Int.as.MulWith.impl.Op.specific_fn.eda
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericAssign(constants.%MulAssign.facet.50a) {
// CHECK:STDOUT:   %T.patt.loc69_23.2 => constants.%T.patt.574
// CHECK:STDOUT:   %T.loc69_23.1 => constants.%MulAssign.facet.50a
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
// CHECK:STDOUT:   %MulAssignWith.type.loc71_6.2 => constants.%MulAssignWith.type.806
// CHECK:STDOUT:   %require_complete.loc71 => constants.%complete_type.e6a
// CHECK:STDOUT:   %MulAssignWith.assoc_type => constants.%MulAssignWith.assoc_type.fc8
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.a67
// CHECK:STDOUT:   %MulAssignWith.lookup_impl_witness => constants.%MulAssignWith.impl_witness.3af
// CHECK:STDOUT:   %MulAssignWith.facet => constants.%MulAssignWith.facet.022
// CHECK:STDOUT:   %MulAssignWith.WithSelf.Op.type => constants.%MulAssignWith.WithSelf.Op.type.584
// CHECK:STDOUT:   %.loc71_6.2 => constants.%.c6d
// CHECK:STDOUT:   %impl.elem0.loc71_6.2 => constants.%Int.as.MulAssignWith.impl.Op.5c8072.2
// CHECK:STDOUT:   %specific_impl_fn.loc71_6.2 => constants.%Int.as.MulAssignWith.impl.Op.specific_fn.ca9a73.1
// CHECK:STDOUT: }
// CHECK:STDOUT:
