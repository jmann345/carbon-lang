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
// CHECK:STDOUT:   %AddWith.type.6487e1.1: type = facet_type <@AddWith, @AddWith(%Other)> [symbolic]
// CHECK:STDOUT:   %Self.2b6967.1: %AddWith.type.6487e1.1 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %AddWith.assoc_type.1d5ede.1: type = assoc_entity_type @AddWith, @AddWith(%Other) [symbolic]
// CHECK:STDOUT:   %assoc1.4a3d71.1: %AddWith.assoc_type.1d5ede.1 = assoc_entity element1, imports.%Core.Op.8e4 [symbolic]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.ecf: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%Other, %Self.2b6967.1) [symbolic]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.828: %AddWith.WithSelf.Op.type.ecf = struct_value () [symbolic]
// CHECK:STDOUT:   %AddWith.type.54b: type = facet_type <@AddWith, @AddWith(%C)> [concrete]
// CHECK:STDOUT:   %AddWith.assoc_type.d7a: type = assoc_entity_type @AddWith, @AddWith(%C) [concrete]
// CHECK:STDOUT:   %assoc1.593: %AddWith.assoc_type.d7a = assoc_entity element1, imports.%Core.Op.8e4 [concrete]
// CHECK:STDOUT:   %AddWith.impl_witness.b0e: <witness> = impl_witness @C.as.AddWith.impl.%AddWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.4a7: type = pattern_type %C [concrete]
// CHECK:STDOUT:   %.79c: Core.Form = init_form %C [concrete]
// CHECK:STDOUT:   %return.param_patt.415: %pattern_type.4a7 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.340: %pattern_type.4a7 = return_slot_pattern %return.param_patt.415, %C [concrete]
// CHECK:STDOUT:   %C.as.AddWith.impl.Op.type: type = fn_type @C.as.AddWith.impl.Op [concrete]
// CHECK:STDOUT:   %C.as.AddWith.impl.Op: %C.as.AddWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %AddWith.facet.da5: %AddWith.type.54b = facet_value %C, (%AddWith.impl_witness.b0e) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.a03: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%C, %AddWith.facet.da5) [concrete]
// CHECK:STDOUT:   %AddAssignWith.type.0d7df5.1: type = facet_type <@AddAssignWith, @AddAssignWith(%Other)> [symbolic]
// CHECK:STDOUT:   %Self.301222.1: %AddAssignWith.type.0d7df5.1 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %AddAssignWith.assoc_type.084: type = assoc_entity_type @AddAssignWith, @AddAssignWith(%Other) [symbolic]
// CHECK:STDOUT:   %assoc0.fc3: %AddAssignWith.assoc_type.084 = assoc_entity element0, imports.%Core.Op.1e0 [symbolic]
// CHECK:STDOUT:   %AddAssignWith.WithSelf.Op.type.e49: type = fn_type @AddAssignWith.WithSelf.Op, @AddAssignWith.WithSelf(%Other, %Self.301222.1) [symbolic]
// CHECK:STDOUT:   %AddAssignWith.WithSelf.Op.40a: %AddAssignWith.WithSelf.Op.type.e49 = struct_value () [symbolic]
// CHECK:STDOUT:   %AddAssignWith.type.efd: type = facet_type <@AddAssignWith, @AddAssignWith(%C)> [concrete]
// CHECK:STDOUT:   %AddAssignWith.impl_witness.a04: <witness> = impl_witness @C.as.AddAssignWith.impl.%AddAssignWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %AddAssignWith.assoc_type.a0e: type = assoc_entity_type @AddAssignWith, @AddAssignWith(%C) [concrete]
// CHECK:STDOUT:   %assoc0.1a7: %AddAssignWith.assoc_type.a0e = assoc_entity element0, imports.%Core.Op.1e0 [concrete]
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
// CHECK:STDOUT:   %assoc1.9f7: %AddWith.assoc_type.805 = assoc_entity element1, imports.%Core.Op.8e4 [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.a70: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%D, %AddWith.facet.bc4) [concrete]
// CHECK:STDOUT:   %AddAssign.type: type = facet_type <@AddAssign> [concrete]
// CHECK:STDOUT:   %AddAssignWith.impl_witness.068: <witness> = impl_witness @D.as.AddAssignWith.impl.%AddAssignWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %D.as.AddAssignWith.impl.Op.type: type = fn_type @D.as.AddAssignWith.impl.Op [concrete]
// CHECK:STDOUT:   %D.as.AddAssignWith.impl.Op: %D.as.AddAssignWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %AddAssignWith.type.4ae: type = facet_type <@AddAssignWith, @AddAssignWith(%D)> [concrete]
// CHECK:STDOUT:   %AddAssignWith.facet.119: %AddAssignWith.type.4ae = facet_value %D, (%AddAssignWith.impl_witness.068) [concrete]
// CHECK:STDOUT:   %AddAssignWith.assoc_type.fe5: type = assoc_entity_type @AddAssignWith, @AddAssignWith(%D) [concrete]
// CHECK:STDOUT:   %assoc0.450: %AddAssignWith.assoc_type.fe5 = assoc_entity element0, imports.%Core.Op.1e0 [concrete]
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
// CHECK:STDOUT:   %T.patt.841: %pattern_type.9b5 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.34f: %Add.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.64b: type = facet_access_type %T.34f [symbolic]
// CHECK:STDOUT:   %pattern_type.5aa: type = pattern_type %T.as_type.64b [symbolic]
// CHECK:STDOUT:   %a.param_patt.59b: %pattern_type.5aa = value_param_pattern [symbolic]
// CHECK:STDOUT:   %a.patt.f17: %pattern_type.5aa = wrapper_binding_pattern a, %a.param_patt.59b [symbolic]
// CHECK:STDOUT:   %b.param_patt.944: %pattern_type.5aa = value_param_pattern [symbolic]
// CHECK:STDOUT:   %b.patt.68c: %pattern_type.5aa = wrapper_binding_pattern b, %b.param_patt.944 [symbolic]
// CHECK:STDOUT:   %.c7e: Core.Form = init_form %T.as_type.64b [symbolic]
// CHECK:STDOUT:   %return.param_patt.eb9: %pattern_type.5aa = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.cf8: %pattern_type.5aa = return_slot_pattern %return.param_patt.eb9, %T.as_type.64b [symbolic]
// CHECK:STDOUT:   %AddWith.type.fc1552.2: type = facet_type <@AddWith, @AddWith(%T.as_type.64b)> [symbolic]
// CHECK:STDOUT:   %AddWith.assoc_type.4e0c31.2: type = assoc_entity_type @AddWith, @AddWith(%T.as_type.64b) [symbolic]
// CHECK:STDOUT:   %assoc1.35de9a.2: %AddWith.assoc_type.4e0c31.2 = assoc_entity element1, imports.%Core.Op.8e4 [symbolic]
// CHECK:STDOUT:   %require_complete.189248.2: <witness> = require_complete_type %AddWith.type.fc1552.2 [symbolic]
// CHECK:STDOUT:   %AddWith.lookup_impl_witness.57a: <witness> = lookup_impl_witness %T.34f, @AddWith, @AddWith(%T.as_type.64b) [symbolic]
// CHECK:STDOUT:   %AddWith.facet.ad3: %AddWith.type.fc1552.2 = facet_value %T.as_type.64b, (%AddWith.lookup_impl_witness.57a) [symbolic]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.1f0: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%T.as_type.64b, %AddWith.facet.ad3) [symbolic]
// CHECK:STDOUT:   %.a86: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.1f0, %AddWith.facet.ad3 [symbolic]
// CHECK:STDOUT:   %impl.elem1.bc7: %.a86 = impl_witness_access %AddWith.lookup_impl_witness.57a, element1 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.6c3: <specific function> = specific_impl_function %impl.elem1.bc7, @AddWith.WithSelf.Op(%T.as_type.64b, %AddWith.facet.ad3) [symbolic]
// CHECK:STDOUT:   %pattern_type.a37: type = pattern_type %AddAssign.type [concrete]
// CHECK:STDOUT:   %T.patt.e23: %pattern_type.a37 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.657: %AddAssign.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.68a: type = facet_access_type %T.657 [symbolic]
// CHECK:STDOUT:   %ptr.dbe: type = ptr_type %T.as_type.68a [symbolic]
// CHECK:STDOUT:   %pattern_type.bb20: type = pattern_type %ptr.dbe [symbolic]
// CHECK:STDOUT:   %a.param_patt.149: %pattern_type.bb20 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %a.patt.dbd: %pattern_type.bb20 = wrapper_binding_pattern a, %a.param_patt.149 [symbolic]
// CHECK:STDOUT:   %pattern_type.278: type = pattern_type %T.as_type.68a [symbolic]
// CHECK:STDOUT:   %b.param_patt.982: %pattern_type.278 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %b.patt.45b: %pattern_type.278 = wrapper_binding_pattern b, %b.param_patt.982 [symbolic]
// CHECK:STDOUT:   %AddAssignWith.type.8a3739.2: type = facet_type <@AddAssignWith, @AddAssignWith(%T.as_type.68a)> [symbolic]
// CHECK:STDOUT:   %AddAssignWith.assoc_type.d425a5.2: type = assoc_entity_type @AddAssignWith, @AddAssignWith(%T.as_type.68a) [symbolic]
// CHECK:STDOUT:   %assoc0.64b772.2: %AddAssignWith.assoc_type.d425a5.2 = assoc_entity element0, imports.%Core.Op.1e0 [symbolic]
// CHECK:STDOUT:   %require_complete.4205c0.2: <witness> = require_complete_type %AddAssignWith.type.8a3739.2 [symbolic]
// CHECK:STDOUT:   %AddAssignWith.lookup_impl_witness: <witness> = lookup_impl_witness %T.657, @AddAssignWith, @AddAssignWith(%T.as_type.68a) [symbolic]
// CHECK:STDOUT:   %AddAssignWith.facet.d99: %AddAssignWith.type.8a3739.2 = facet_value %T.as_type.68a, (%AddAssignWith.lookup_impl_witness) [symbolic]
// CHECK:STDOUT:   %AddAssignWith.WithSelf.Op.type.ad0: type = fn_type @AddAssignWith.WithSelf.Op, @AddAssignWith.WithSelf(%T.as_type.68a, %AddAssignWith.facet.d99) [symbolic]
// CHECK:STDOUT:   %.b01: type = fn_type_with_self_type %AddAssignWith.WithSelf.Op.type.ad0, %AddAssignWith.facet.d99 [symbolic]
// CHECK:STDOUT:   %impl.elem0.b38: %.b01 = impl_witness_access %AddAssignWith.lookup_impl_witness, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.ab0: <specific function> = specific_impl_function %impl.elem0.b38, @AddAssignWith.WithSelf.Op(%T.as_type.68a, %AddAssignWith.facet.d99) [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Int.d4bbe0.1: type = class_type @Int, @Int(%N) [symbolic]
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
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.5fc: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.f48(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.304: %Int.as.AddWith.impl.Op.type.5fc = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.2af437.1: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.d4bbe0.1)> [symbolic]
// CHECK:STDOUT:   %U.4e4: %ImplicitAs.type.2af437.1 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %AddWith.type.5d6: type = facet_type <@AddWith, @AddWith(%i32)> [concrete]
// CHECK:STDOUT:   %AddWith.assoc_type.ddd: type = assoc_entity_type @AddWith, @AddWith(%i32) [concrete]
// CHECK:STDOUT:   %assoc1.e44: %AddWith.assoc_type.ddd = assoc_entity element1, imports.%Core.Op.8e4 [concrete]
// CHECK:STDOUT:   %complete_type.931: <witness> = complete_type_witness %AddWith.type.5d6 [concrete]
// CHECK:STDOUT:   %AddWith.impl_witness.adc: <witness> = impl_witness imports.%AddWith.impl_witness_table.828, @Int.as.AddWith.impl.f48(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.7e5: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.f48(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.c95: %Int.as.AddWith.impl.Op.type.7e5 = struct_value () [concrete]
// CHECK:STDOUT:   %Add.facet.4f5: %Add.type = facet_value %i32, (%AddWith.impl_witness.adc) [concrete]
// CHECK:STDOUT:   %a.param_patt.076: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.96f: %pattern_type.d94 = wrapper_binding_pattern a, %a.param_patt.076 [concrete]
// CHECK:STDOUT:   %b.param_patt.1a2: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.3ca: %pattern_type.d94 = wrapper_binding_pattern b, %b.param_patt.1a2 [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.type.dd814b.1: type = fn_type @Int.as.AddAssignWith.impl.Op.1, @Int.as.AddAssignWith.impl(%N, %U.4e4) [symbolic]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.4236a7.1: %Int.as.AddAssignWith.impl.Op.type.dd814b.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Int.d4bbe0.2: type = class_type @Int, @Int(%To) [symbolic]
// CHECK:STDOUT:   %facet_type.15c: type = facet_type <@IntFitsIn, @IntFitsIn(%Int.d4bbe0.2) & @AnyInt> [symbolic]
// CHECK:STDOUT:   %From.d68: %facet_type.15c = symbolic_binding From, 1 [symbolic]
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.type.fa0: type = fn_type @From.as_type.as.ImplicitAs.impl.Convert, @From.as_type.as.ImplicitAs.impl(%To, %From.d68) [symbolic]
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.a12: %From.as_type.as.ImplicitAs.impl.Convert.type.fa0 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.AnyInt.impl.AsInt.type.4ed: type = fn_type @Int.as.AnyInt.impl.AsInt, @Int.as.AnyInt.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AnyInt.impl.AsInt.d7b: %Int.as.AnyInt.impl.AsInt.type.4ed = struct_value () [symbolic]
// CHECK:STDOUT:   %facet_type.53e: type = facet_type <@IntFitsIn, @IntFitsIn(%i32) & @AnyInt> [concrete]
// CHECK:STDOUT:   %custom_witness.633: <witness> = custom_witness (), @IntFitsIn, @IntFitsIn(%i32) [concrete]
// CHECK:STDOUT:   %AnyInt.impl_witness.984: <witness> = impl_witness imports.%AnyInt.impl_witness_table, @Int.as.AnyInt.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value: %facet_type.53e = facet_value %i32, (%custom_witness.633, %AnyInt.impl_witness.984) [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.b4c: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.d87, @From.as_type.as.ImplicitAs.impl(%int_32, %facet_value) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.c90 = facet_value %i32, (%ImplicitAs.impl_witness.b4c) [concrete]
// CHECK:STDOUT:   %AddAssignWith.type.243: type = facet_type <@AddAssignWith, @AddAssignWith(%i32)> [concrete]
// CHECK:STDOUT:   %AddAssignWith.impl_witness.fc9: <witness> = impl_witness imports.%AddAssignWith.impl_witness_table.487, @Int.as.AddAssignWith.impl(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %AddAssign.facet.55e: %AddAssign.type = facet_value %i32, (%AddAssignWith.impl_witness.fc9) [concrete]
// CHECK:STDOUT:   %a.param_patt.977: %pattern_type.7dc = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.b70: %pattern_type.7dc = wrapper_binding_pattern a, %a.param_patt.977 [concrete]
// CHECK:STDOUT:   %complete_type.150: <witness> = complete_type_witness %AddWith.type.54b [concrete]
// CHECK:STDOUT:   %complete_type.a56: <witness> = complete_type_witness %ptr.00e [concrete]
// CHECK:STDOUT:   %complete_type.559: <witness> = complete_type_witness %AddAssignWith.type.efd [concrete]
// CHECK:STDOUT:   %complete_type.770: <witness> = complete_type_witness %AddWith.type.ceb [concrete]
// CHECK:STDOUT:   %complete_type.320: <witness> = complete_type_witness %ptr.4a5 [concrete]
// CHECK:STDOUT:   %complete_type.a17: <witness> = complete_type_witness %AddAssignWith.type.4ae [concrete]
// CHECK:STDOUT:   %AddWith.facet.a6c: %AddWith.type.5d6 = facet_value %i32, (%AddWith.impl_witness.adc) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.744: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%i32, %AddWith.facet.a6c) [concrete]
// CHECK:STDOUT:   %.eb4: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.744, %AddWith.facet.a6c [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.57a: <specific function> = specific_function %Int.as.AddWith.impl.Op.c95, @Int.as.AddWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT:   %complete_type.1b1: <witness> = complete_type_witness %ptr.a17 [concrete]
// CHECK:STDOUT:   %AddAssignWith.assoc_type.144: type = assoc_entity_type @AddAssignWith, @AddAssignWith(%i32) [concrete]
// CHECK:STDOUT:   %assoc0.fef: %AddAssignWith.assoc_type.144 = assoc_entity element0, imports.%Core.Op.1e0 [concrete]
// CHECK:STDOUT:   %complete_type.526: <witness> = complete_type_witness %AddAssignWith.type.243 [concrete]
// CHECK:STDOUT:   %AddAssignWith.facet.c04: %AddAssignWith.type.243 = facet_value %i32, (%AddAssignWith.impl_witness.fc9) [concrete]
// CHECK:STDOUT:   %AddAssignWith.WithSelf.Op.type.487: type = fn_type @AddAssignWith.WithSelf.Op, @AddAssignWith.WithSelf(%i32, %AddAssignWith.facet.c04) [concrete]
// CHECK:STDOUT:   %.fcc: type = fn_type_with_self_type %AddAssignWith.WithSelf.Op.type.487, %AddAssignWith.facet.c04 [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.type.131b3d.2: type = fn_type @Int.as.AddAssignWith.impl.Op.1, @Int.as.AddAssignWith.impl(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.50d3d3.2: %Int.as.AddAssignWith.impl.Op.type.131b3d.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.specific_fn.5511b7.1: <specific function> = specific_function %Int.as.AddAssignWith.impl.Op.50d3d3.2, @Int.as.AddAssignWith.impl.Op.1(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.b5a: @AddWith.WithSelf.%AddWith.assoc_type (%AddWith.assoc_type.1d5ede.1) = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, loaded [symbolic = @AddWith.WithSelf.%assoc1 (constants.%assoc1.4a3d71.1)]
// CHECK:STDOUT:   %Core.Op.8e4: @AddWith.WithSelf.%AddWith.WithSelf.Op.type (%AddWith.WithSelf.Op.type.ecf) = import_ref Core//prelude/operators/arithmetic, Op, loaded [symbolic = @AddWith.WithSelf.%AddWith.WithSelf.Op (constants.%AddWith.WithSelf.Op.828)]
// CHECK:STDOUT:   %Core.import_ref.1bb: @AddAssignWith.WithSelf.%AddAssignWith.assoc_type (%AddAssignWith.assoc_type.084) = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, loaded [symbolic = @AddAssignWith.WithSelf.%assoc0 (constants.%assoc0.fc3)]
// CHECK:STDOUT:   %Core.Op.1e0: @AddAssignWith.WithSelf.%AddAssignWith.WithSelf.Op.type (%AddAssignWith.WithSelf.Op.type.e49) = import_ref Core//prelude/operators/arithmetic, Op, loaded [symbolic = @AddAssignWith.WithSelf.%AddAssignWith.WithSelf.Op (constants.%AddAssignWith.WithSelf.Op.40a)]
// CHECK:STDOUT:   %Core.import_ref.ebd: type = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.f48.%Int (constants.%Int.d4bbe0.1)]
// CHECK:STDOUT:   %Core.import_ref.ca2: @Int.as.AddWith.impl.f48.%Int.as.AddWith.impl.Op.type (%Int.as.AddWith.impl.Op.type.5fc) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.f48.%Int.as.AddWith.impl.Op (constants.%Int.as.AddWith.impl.Op.304)]
// CHECK:STDOUT:   %AddWith.impl_witness_table.828 = impl_witness_table (%Core.import_ref.ebd, %Core.import_ref.ca2), @Int.as.AddWith.impl.f48 [concrete]
// CHECK:STDOUT:   %Core.import_ref.482: @Int.as.AddAssignWith.impl.%Int.as.AddAssignWith.impl.Op.type.2 (%Int.as.AddAssignWith.impl.Op.type.dd814b.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddAssignWith.impl.%Int.as.AddAssignWith.impl.Op.2 (constants.%Int.as.AddAssignWith.impl.Op.4236a7.1)]
// CHECK:STDOUT:   %AddAssignWith.impl_witness_table.487 = impl_witness_table (%Core.import_ref.482), @Int.as.AddAssignWith.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.4c5e: @From.as_type.as.ImplicitAs.impl.%From.as_type.as.ImplicitAs.impl.Convert.type (%From.as_type.as.ImplicitAs.impl.Convert.type.fa0) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @From.as_type.as.ImplicitAs.impl.%From.as_type.as.ImplicitAs.impl.Convert (constants.%From.as_type.as.ImplicitAs.impl.Convert.a12)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.d87 = impl_witness_table (%Core.import_ref.4c5e), @From.as_type.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.47b: Core.IntLiteral = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AnyInt.impl.%N (constants.%N)]
// CHECK:STDOUT:   %Core.import_ref.777: @Int.as.AnyInt.impl.%Int.as.AnyInt.impl.AsInt.type (%Int.as.AnyInt.impl.AsInt.type.4ed) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AnyInt.impl.%Int.as.AnyInt.impl.AsInt (constants.%Int.as.AnyInt.impl.AsInt.d7b)]
// CHECK:STDOUT:   %AnyInt.impl_witness_table = impl_witness_table (%Core.import_ref.47b, %Core.import_ref.777), @Int.as.AnyInt.impl [concrete]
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
// CHECK:STDOUT:   %AddWith.type.loc65_12.2: type = facet_type <@AddWith, @AddWith(%T.as_type.loc63_34.1)> [symbolic = %AddWith.type.loc65_12.2 (constants.%AddWith.type.fc1552.2)]
// CHECK:STDOUT:   %require_complete.loc65: <witness> = require_complete_type %AddWith.type.loc65_12.2 [symbolic = %require_complete.loc65 (constants.%require_complete.189248.2)]
// CHECK:STDOUT:   %AddWith.assoc_type: type = assoc_entity_type @AddWith, @AddWith(%T.as_type.loc63_34.1) [symbolic = %AddWith.assoc_type (constants.%AddWith.assoc_type.4e0c31.2)]
// CHECK:STDOUT:   %assoc1: @TestGenericOp.%AddWith.assoc_type (%AddWith.assoc_type.4e0c31.2) = assoc_entity element1, imports.%Core.Op.8e4 [symbolic = %assoc1 (constants.%assoc1.35de9a.2)]
// CHECK:STDOUT:   %AddWith.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc63_19.1, @AddWith, @AddWith(%T.as_type.loc63_34.1) [symbolic = %AddWith.lookup_impl_witness (constants.%AddWith.lookup_impl_witness.57a)]
// CHECK:STDOUT:   %AddWith.facet: @TestGenericOp.%AddWith.type.loc65_12.2 (%AddWith.type.fc1552.2) = facet_value %T.as_type.loc63_34.1, (%AddWith.lookup_impl_witness) [symbolic = %AddWith.facet (constants.%AddWith.facet.ad3)]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%T.as_type.loc63_34.1, %AddWith.facet) [symbolic = %AddWith.WithSelf.Op.type (constants.%AddWith.WithSelf.Op.type.1f0)]
// CHECK:STDOUT:   %.loc65_12.2: type = fn_type_with_self_type %AddWith.WithSelf.Op.type, %AddWith.facet [symbolic = %.loc65_12.2 (constants.%.a86)]
// CHECK:STDOUT:   %impl.elem1.loc65_12.2: @TestGenericOp.%.loc65_12.2 (%.a86) = impl_witness_access %AddWith.lookup_impl_witness, element1 [symbolic = %impl.elem1.loc65_12.2 (constants.%impl.elem1.bc7)]
// CHECK:STDOUT:   %specific_impl_fn.loc65_12.2: <specific function> = specific_impl_function %impl.elem1.loc65_12.2, @AddWith.WithSelf.Op(%T.as_type.loc63_34.1, %AddWith.facet) [symbolic = %specific_impl_fn.loc65_12.2 (constants.%specific_impl_fn.6c3)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: @TestGenericOp.%T.as_type.loc63_34.1 (%T.as_type.64b), %b.param: @TestGenericOp.%T.as_type.loc63_34.1 (%T.as_type.64b)) -> out %return.param: @TestGenericOp.%T.as_type.loc63_34.1 (%T.as_type.64b) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %a.ref: @TestGenericOp.%T.as_type.loc63_34.1 (%T.as_type.64b) = name_ref a, %a
// CHECK:STDOUT:     %b.ref: @TestGenericOp.%T.as_type.loc63_34.1 (%T.as_type.64b) = name_ref b, %b
// CHECK:STDOUT:     %AddWith.type.loc65_12.1: type = facet_type <@AddWith, @AddWith(constants.%T.as_type.64b)> [symbolic = %AddWith.type.loc65_12.2 (constants.%AddWith.type.fc1552.2)]
// CHECK:STDOUT:     %.loc65_12.1: @TestGenericOp.%AddWith.assoc_type (%AddWith.assoc_type.4e0c31.2) = specific_constant imports.%Core.import_ref.b5a, @AddWith.WithSelf(constants.%T.as_type.64b, constants.%Self.2b6967.1) [symbolic = %assoc1 (constants.%assoc1.35de9a.2)]
// CHECK:STDOUT:     %Op.ref: @TestGenericOp.%AddWith.assoc_type (%AddWith.assoc_type.4e0c31.2) = name_ref Op, %.loc65_12.1 [symbolic = %assoc1 (constants.%assoc1.35de9a.2)]
// CHECK:STDOUT:     %impl.elem1.loc65_12.1: @TestGenericOp.%.loc65_12.2 (%.a86) = impl_witness_access constants.%AddWith.lookup_impl_witness.57a, element1 [symbolic = %impl.elem1.loc65_12.2 (constants.%impl.elem1.bc7)]
// CHECK:STDOUT:     %bound_method.loc65_12.1: <bound method> = bound_method %a.ref, %impl.elem1.loc65_12.1
// CHECK:STDOUT:     %specific_impl_fn.loc65_12.1: <specific function> = specific_impl_function %impl.elem1.loc65_12.1, @AddWith.WithSelf.Op(constants.%T.as_type.64b, constants.%AddWith.facet.ad3) [symbolic = %specific_impl_fn.loc65_12.2 (constants.%specific_impl_fn.6c3)]
// CHECK:STDOUT:     %bound_method.loc65_12.2: <bound method> = bound_method %a.ref, %specific_impl_fn.loc65_12.1
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %AddWith.WithSelf.Op.call: init @TestGenericOp.%T.as_type.loc63_34.1 (%T.as_type.64b) to %.loc63_46.1 = call %bound_method.loc65_12.2(%a.ref, %b.ref)
// CHECK:STDOUT:     return %AddWith.WithSelf.Op.call to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @TestGenericAssign(%T.loc69_23.2: %AddAssign.type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %AddAssignWith.type.loc71_6.2: type = facet_type <@AddAssignWith, @AddAssignWith(%T.as_type.loc69_45.1)> [symbolic = %AddAssignWith.type.loc71_6.2 (constants.%AddAssignWith.type.8a3739.2)]
// CHECK:STDOUT:   %require_complete.loc71: <witness> = require_complete_type %AddAssignWith.type.loc71_6.2 [symbolic = %require_complete.loc71 (constants.%require_complete.4205c0.2)]
// CHECK:STDOUT:   %AddAssignWith.assoc_type: type = assoc_entity_type @AddAssignWith, @AddAssignWith(%T.as_type.loc69_45.1) [symbolic = %AddAssignWith.assoc_type (constants.%AddAssignWith.assoc_type.d425a5.2)]
// CHECK:STDOUT:   %assoc0: @TestGenericAssign.%AddAssignWith.assoc_type (%AddAssignWith.assoc_type.d425a5.2) = assoc_entity element0, imports.%Core.Op.1e0 [symbolic = %assoc0 (constants.%assoc0.64b772.2)]
// CHECK:STDOUT:   %AddAssignWith.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc69_23.1, @AddAssignWith, @AddAssignWith(%T.as_type.loc69_45.1) [symbolic = %AddAssignWith.lookup_impl_witness (constants.%AddAssignWith.lookup_impl_witness)]
// CHECK:STDOUT:   %AddAssignWith.facet: @TestGenericAssign.%AddAssignWith.type.loc71_6.2 (%AddAssignWith.type.8a3739.2) = facet_value %T.as_type.loc69_45.1, (%AddAssignWith.lookup_impl_witness) [symbolic = %AddAssignWith.facet (constants.%AddAssignWith.facet.d99)]
// CHECK:STDOUT:   %AddAssignWith.WithSelf.Op.type: type = fn_type @AddAssignWith.WithSelf.Op, @AddAssignWith.WithSelf(%T.as_type.loc69_45.1, %AddAssignWith.facet) [symbolic = %AddAssignWith.WithSelf.Op.type (constants.%AddAssignWith.WithSelf.Op.type.ad0)]
// CHECK:STDOUT:   %.loc71_6.2: type = fn_type_with_self_type %AddAssignWith.WithSelf.Op.type, %AddAssignWith.facet [symbolic = %.loc71_6.2 (constants.%.b01)]
// CHECK:STDOUT:   %impl.elem0.loc71_6.2: @TestGenericAssign.%.loc71_6.2 (%.b01) = impl_witness_access %AddAssignWith.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc71_6.2 (constants.%impl.elem0.b38)]
// CHECK:STDOUT:   %specific_impl_fn.loc71_6.2: <specific function> = specific_impl_function %impl.elem0.loc71_6.2, @AddAssignWith.WithSelf.Op(%T.as_type.loc69_45.1, %AddAssignWith.facet) [symbolic = %specific_impl_fn.loc71_6.2 (constants.%specific_impl_fn.ab0)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: @TestGenericAssign.%ptr.loc69_45.1 (%ptr.dbe), %b.param: @TestGenericAssign.%T.as_type.loc69_45.1 (%T.as_type.68a)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %a.ref: @TestGenericAssign.%ptr.loc69_45.1 (%ptr.dbe) = name_ref a, %a
// CHECK:STDOUT:     %.loc71_3: ref @TestGenericAssign.%T.as_type.loc69_45.1 (%T.as_type.68a) = deref %a.ref
// CHECK:STDOUT:     %b.ref: @TestGenericAssign.%T.as_type.loc69_45.1 (%T.as_type.68a) = name_ref b, %b
// CHECK:STDOUT:     %AddAssignWith.type.loc71_6.1: type = facet_type <@AddAssignWith, @AddAssignWith(constants.%T.as_type.68a)> [symbolic = %AddAssignWith.type.loc71_6.2 (constants.%AddAssignWith.type.8a3739.2)]
// CHECK:STDOUT:     %.loc71_6.1: @TestGenericAssign.%AddAssignWith.assoc_type (%AddAssignWith.assoc_type.d425a5.2) = specific_constant imports.%Core.import_ref.1bb, @AddAssignWith.WithSelf(constants.%T.as_type.68a, constants.%Self.301222.1) [symbolic = %assoc0 (constants.%assoc0.64b772.2)]
// CHECK:STDOUT:     %Op.ref: @TestGenericAssign.%AddAssignWith.assoc_type (%AddAssignWith.assoc_type.d425a5.2) = name_ref Op, %.loc71_6.1 [symbolic = %assoc0 (constants.%assoc0.64b772.2)]
// CHECK:STDOUT:     %impl.elem0.loc71_6.1: @TestGenericAssign.%.loc71_6.2 (%.b01) = impl_witness_access constants.%AddAssignWith.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc71_6.2 (constants.%impl.elem0.b38)]
// CHECK:STDOUT:     %bound_method.loc71_6.1: <bound method> = bound_method %.loc71_3, %impl.elem0.loc71_6.1
// CHECK:STDOUT:     %specific_impl_fn.loc71_6.1: <specific function> = specific_impl_function %impl.elem0.loc71_6.1, @AddAssignWith.WithSelf.Op(constants.%T.as_type.68a, constants.%AddAssignWith.facet.d99) [symbolic = %specific_impl_fn.loc71_6.2 (constants.%specific_impl_fn.ab0)]
// CHECK:STDOUT:     %bound_method.loc71_6.2: <bound method> = bound_method %.loc71_3, %specific_impl_fn.loc71_6.1
// CHECK:STDOUT:     %AddAssignWith.WithSelf.Op.call: init %empty_tuple.type = call %bound_method.loc71_6.2(%.loc71_3, %b.ref)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericOp(constants.%T.34f) {
// CHECK:STDOUT:   %T.patt.loc63_19.2 => constants.%T.patt.841
// CHECK:STDOUT:   %T.loc63_19.1 => constants.%T.34f
// CHECK:STDOUT:   %T.as_type.loc63_34.1 => constants.%T.as_type.64b
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.5aa
// CHECK:STDOUT:   %a.param_patt.loc63_32.2 => constants.%a.param_patt.59b
// CHECK:STDOUT:   %a.patt.loc63_32.2 => constants.%a.patt.f17
// CHECK:STDOUT:   %b.param_patt.loc63_38.2 => constants.%b.param_patt.944
// CHECK:STDOUT:   %b.patt.loc63_38.2 => constants.%b.patt.68c
// CHECK:STDOUT:   %.loc63_46.2 => constants.%.c7e
// CHECK:STDOUT:   %return.param_patt.loc63_46.2 => constants.%return.param_patt.eb9
// CHECK:STDOUT:   %return.patt.loc63_43.2 => constants.%return.patt.cf8
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericAssign(constants.%T.657) {
// CHECK:STDOUT:   %T.patt.loc69_23.2 => constants.%T.patt.e23
// CHECK:STDOUT:   %T.loc69_23.1 => constants.%T.657
// CHECK:STDOUT:   %T.as_type.loc69_45.1 => constants.%T.as_type.68a
// CHECK:STDOUT:   %ptr.loc69_45.1 => constants.%ptr.dbe
// CHECK:STDOUT:   %pattern_type.loc69_42 => constants.%pattern_type.bb20
// CHECK:STDOUT:   %a.param_patt.loc69_42.2 => constants.%a.param_patt.149
// CHECK:STDOUT:   %a.patt.loc69_42.2 => constants.%a.patt.dbd
// CHECK:STDOUT:   %pattern_type.loc69_49 => constants.%pattern_type.278
// CHECK:STDOUT:   %b.param_patt.loc69_49.2 => constants.%b.param_patt.982
// CHECK:STDOUT:   %b.patt.loc69_49.2 => constants.%b.patt.45b
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericOp(constants.%Add.facet.124) {
// CHECK:STDOUT:   %T.patt.loc63_19.2 => constants.%T.patt.841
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
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.593
// CHECK:STDOUT:   %AddWith.lookup_impl_witness => constants.%AddWith.impl_witness.b0e
// CHECK:STDOUT:   %AddWith.facet => constants.%AddWith.facet.da5
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type => constants.%AddWith.WithSelf.Op.type.a03
// CHECK:STDOUT:   %.loc65_12.2 => constants.%.370
// CHECK:STDOUT:   %impl.elem1.loc65_12.2 => constants.%C.as.AddWith.impl.Op
// CHECK:STDOUT:   %specific_impl_fn.loc65_12.2 => constants.%C.as.AddWith.impl.Op
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericAssign(constants.%AddAssign.facet.842) {
// CHECK:STDOUT:   %T.patt.loc69_23.2 => constants.%T.patt.e23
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
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.1a7
// CHECK:STDOUT:   %AddAssignWith.lookup_impl_witness => constants.%AddAssignWith.impl_witness.a04
// CHECK:STDOUT:   %AddAssignWith.facet => constants.%AddAssignWith.facet.456
// CHECK:STDOUT:   %AddAssignWith.WithSelf.Op.type => constants.%AddAssignWith.WithSelf.Op.type.e60
// CHECK:STDOUT:   %.loc71_6.2 => constants.%.287
// CHECK:STDOUT:   %impl.elem0.loc71_6.2 => constants.%C.as.AddAssignWith.impl.Op
// CHECK:STDOUT:   %specific_impl_fn.loc71_6.2 => constants.%C.as.AddAssignWith.impl.Op
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericOp(constants.%Add.facet.025) {
// CHECK:STDOUT:   %T.patt.loc63_19.2 => constants.%T.patt.841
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
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.9f7
// CHECK:STDOUT:   %AddWith.lookup_impl_witness => constants.%AddWith.impl_witness.d49
// CHECK:STDOUT:   %AddWith.facet => constants.%AddWith.facet.bc4
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type => constants.%AddWith.WithSelf.Op.type.a70
// CHECK:STDOUT:   %.loc65_12.2 => constants.%.d9a
// CHECK:STDOUT:   %impl.elem1.loc65_12.2 => constants.%D.as.AddWith.impl.Op
// CHECK:STDOUT:   %specific_impl_fn.loc65_12.2 => constants.%D.as.AddWith.impl.Op
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericAssign(constants.%AddAssign.facet.a6f) {
// CHECK:STDOUT:   %T.patt.loc69_23.2 => constants.%T.patt.e23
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
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.450
// CHECK:STDOUT:   %AddAssignWith.lookup_impl_witness => constants.%AddAssignWith.impl_witness.068
// CHECK:STDOUT:   %AddAssignWith.facet => constants.%AddAssignWith.facet.119
// CHECK:STDOUT:   %AddAssignWith.WithSelf.Op.type => constants.%AddAssignWith.WithSelf.Op.type.901
// CHECK:STDOUT:   %.loc71_6.2 => constants.%.001
// CHECK:STDOUT:   %impl.elem0.loc71_6.2 => constants.%D.as.AddAssignWith.impl.Op
// CHECK:STDOUT:   %specific_impl_fn.loc71_6.2 => constants.%D.as.AddAssignWith.impl.Op
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericOp(constants.%Add.facet.4f5) {
// CHECK:STDOUT:   %T.patt.loc63_19.2 => constants.%T.patt.841
// CHECK:STDOUT:   %T.loc63_19.1 => constants.%Add.facet.4f5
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
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.e44
// CHECK:STDOUT:   %AddWith.lookup_impl_witness => constants.%AddWith.impl_witness.adc
// CHECK:STDOUT:   %AddWith.facet => constants.%AddWith.facet.a6c
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type => constants.%AddWith.WithSelf.Op.type.744
// CHECK:STDOUT:   %.loc65_12.2 => constants.%.eb4
// CHECK:STDOUT:   %impl.elem1.loc65_12.2 => constants.%Int.as.AddWith.impl.Op.c95
// CHECK:STDOUT:   %specific_impl_fn.loc65_12.2 => constants.%Int.as.AddWith.impl.Op.specific_fn.57a
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGenericAssign(constants.%AddAssign.facet.55e) {
// CHECK:STDOUT:   %T.patt.loc69_23.2 => constants.%T.patt.e23
// CHECK:STDOUT:   %T.loc69_23.1 => constants.%AddAssign.facet.55e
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
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.fef
// CHECK:STDOUT:   %AddAssignWith.lookup_impl_witness => constants.%AddAssignWith.impl_witness.fc9
// CHECK:STDOUT:   %AddAssignWith.facet => constants.%AddAssignWith.facet.c04
// CHECK:STDOUT:   %AddAssignWith.WithSelf.Op.type => constants.%AddAssignWith.WithSelf.Op.type.487
// CHECK:STDOUT:   %.loc71_6.2 => constants.%.fcc
// CHECK:STDOUT:   %impl.elem0.loc71_6.2 => constants.%Int.as.AddAssignWith.impl.Op.50d3d3.2
// CHECK:STDOUT:   %specific_impl_fn.loc71_6.2 => constants.%Int.as.AddAssignWith.impl.Op.specific_fn.5511b7.1
// CHECK:STDOUT: }
// CHECK:STDOUT:
