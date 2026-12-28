// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/convert.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/impl/lookup/impl_forall.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/impl/lookup/impl_forall.carbon

// --- impl_forall.carbon
library "[[@TEST_NAME]]";

class A(T: type) {
  var n: T;
}

interface I(U: type) {
  fn F(ref self) -> U*;
}

//@dump-sem-ir-begin
impl forall [V: type] A(V) as I(V) {
  fn F(ref self) -> V* {
    return &self.n;
  }
}
//@dump-sem-ir-end

fn TestGeneric[W: type](a: A(W)*) -> W* {
  //@dump-sem-ir-begin
  return a->(I(W).F)();
  //@dump-sem-ir-end
}

fn TestSpecific(a: A({})*) -> {}* {
  //@dump-sem-ir-begin
  return a->(I({}).F)();
  //@dump-sem-ir-end
}


// CHECK:STDOUT: --- impl_forall.carbon = $impl_forall
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %A.type: type = parameterized_class_name_type @A [concrete]
// CHECK:STDOUT:   %A.generic: %A.type = struct_value () [concrete]
// CHECK:STDOUT:   %U.d9f: type = symbolic_binding U, 0 [symbolic]
// CHECK:STDOUT:   %I.type.335: type = generic_interface_type @I [concrete]
// CHECK:STDOUT:   %I.generic: %I.type.335 = struct_value () [concrete]
// CHECK:STDOUT:   %I.type.951fe7.1: type = facet_type <@I, @I(%U.d9f)> [symbolic]
// CHECK:STDOUT:   %Self.fbbb69.1: %I.type.951fe7.1 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %V.patt.f66: %pattern_type.e48 = symbolic_binding_pattern V, 0 [symbolic]
// CHECK:STDOUT:   %V.d9f: type = symbolic_binding V, 0 [symbolic]
// CHECK:STDOUT:   %A.31c3cb.2: type = class_type @A, @A(%V.d9f) [symbolic]
// CHECK:STDOUT:   %I.type.951fe7.2: type = facet_type <@I, @I(%V.d9f)> [symbolic]
// CHECK:STDOUT:   %.a9fe26.1: <witness> = impl_self_witness %A.31c3cb.2, @I, @I(%V.d9f) [symbolic]
// CHECK:STDOUT:   %I.impl_witness.bc3dc8.1: <witness> = impl_witness @A.as.I.impl.%I.impl_witness_table, @A.as.I.impl(%V.d9f) [symbolic]
// CHECK:STDOUT:   %require_complete.7b50f7.1: <witness> = require_complete_type %I.type.951fe7.2 [symbolic]
// CHECK:STDOUT:   %pattern_type.7148f5.1: type = pattern_type %A.31c3cb.2 [symbolic]
// CHECK:STDOUT:   %self.param_patt.abbc99.1: %pattern_type.7148f5.1 = ref_param_pattern [symbolic]
// CHECK:STDOUT:   %self.patt.911bf0.1: %pattern_type.7148f5.1 = wrapper_binding_pattern self, %self.param_patt.abbc99.1 [symbolic]
// CHECK:STDOUT:   %ptr.4f0b5c.2: type = ptr_type %V.d9f [symbolic]
// CHECK:STDOUT:   %.1344a6.2: Core.Form = init_form %ptr.4f0b5c.2 [symbolic]
// CHECK:STDOUT:   %pattern_type.a603a0.2: type = pattern_type %ptr.4f0b5c.2 [symbolic]
// CHECK:STDOUT:   %return.param_patt.c1fe8e.2: %pattern_type.a603a0.2 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.6dece9.2: %pattern_type.a603a0.2 = return_slot_pattern %return.param_patt.c1fe8e.2, %ptr.4f0b5c.2 [symbolic]
// CHECK:STDOUT:   %A.as.I.impl.F.type.433: type = fn_type @A.as.I.impl.F, @A.as.I.impl(%V.d9f) [symbolic]
// CHECK:STDOUT:   %A.as.I.impl.F.dbd: %A.as.I.impl.F.type.433 = struct_value () [symbolic]
// CHECK:STDOUT:   %A.elem.d22455.2: type = unbound_element_type %A.31c3cb.2, %V.d9f [symbolic]
// CHECK:STDOUT:   %require_complete.a08: <witness> = require_complete_type %A.31c3cb.2 [symbolic]
// CHECK:STDOUT:   %require_complete.482d3f.1: <witness> = require_complete_type %ptr.4f0b5c.2 [symbolic]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.type.656: type = fn_type @ptr.as.Copy.impl.Op, @ptr.as.Copy.impl(%T.d9f) [symbolic]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.d16: %ptr.as.Copy.impl.Op.type.656 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.959: <witness> = lookup_impl_witness %ptr.4f0b5c.2, @Copy [symbolic]
// CHECK:STDOUT:   %Copy.facet.1dc: %Copy.type = facet_value %ptr.4f0b5c.2, (%Copy.lookup_impl_witness.959) [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.810: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.1dc) [symbolic]
// CHECK:STDOUT:   %.ab9: type = fn_type_with_self_type %Copy.WithSelf.Op.type.810, %Copy.facet.1dc [symbolic]
// CHECK:STDOUT:   %impl.elem0.2d4: %.ab9 = impl_witness_access %Copy.lookup_impl_witness.959, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.e53: <specific function> = specific_impl_function %impl.elem0.2d4, @Copy.WithSelf.Op(%Copy.facet.1dc) [symbolic]
// CHECK:STDOUT:   %W.patt: %pattern_type.e48 = symbolic_binding_pattern W, 0 [symbolic]
// CHECK:STDOUT:   %W: type = symbolic_binding W, 0 [symbolic]
// CHECK:STDOUT:   %A.31c3cb.3: type = class_type @A, @A(%W) [symbolic]
// CHECK:STDOUT:   %ptr.695: type = ptr_type %A.31c3cb.3 [symbolic]
// CHECK:STDOUT:   %pattern_type.549: type = pattern_type %ptr.695 [symbolic]
// CHECK:STDOUT:   %a.param_patt.796: %pattern_type.549 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %a.patt.254: %pattern_type.549 = wrapper_binding_pattern a, %a.param_patt.796 [symbolic]
// CHECK:STDOUT:   %ptr.4f0b5c.4: type = ptr_type %W [symbolic]
// CHECK:STDOUT:   %.1344a6.4: Core.Form = init_form %ptr.4f0b5c.4 [symbolic]
// CHECK:STDOUT:   %pattern_type.a603a0.4: type = pattern_type %ptr.4f0b5c.4 [symbolic]
// CHECK:STDOUT:   %return.param_patt.c1fe8e.4: %pattern_type.a603a0.4 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.6dece9.3: %pattern_type.a603a0.4 = return_slot_pattern %return.param_patt.c1fe8e.4, %ptr.4f0b5c.4 [symbolic]
// CHECK:STDOUT:   %I.type.951fe7.3: type = facet_type <@I, @I(%W)> [symbolic]
// CHECK:STDOUT:   %I.assoc_type.aeaf1a.3: type = assoc_entity_type @I, @I(%W) [symbolic]
// CHECK:STDOUT:   %assoc0.838e35.3: %I.assoc_type.aeaf1a.3 = assoc_entity element0, @I.WithSelf.%I.WithSelf.F.decl [symbolic]
// CHECK:STDOUT:   %require_complete.7b50f7.2: <witness> = require_complete_type %I.type.951fe7.3 [symbolic]
// CHECK:STDOUT:   %I.lookup_impl_witness: <witness> = lookup_impl_witness %A.31c3cb.3, @I, @I(%W) [symbolic]
// CHECK:STDOUT:   %.a9fe26.2: <witness> = impl_self_witness %A.31c3cb.3, @I, @I(%W) [symbolic]
// CHECK:STDOUT:   %I.impl_witness.bc3dc8.2: <witness> = impl_witness @A.as.I.impl.%I.impl_witness_table, @A.as.I.impl(%W) [symbolic]
// CHECK:STDOUT:   %I.facet.781: %I.type.951fe7.3 = facet_value %A.31c3cb.3, (%I.lookup_impl_witness) [symbolic]
// CHECK:STDOUT:   %I.WithSelf.F.type.285: type = fn_type @I.WithSelf.F, @I.WithSelf(%W, %I.facet.781) [symbolic]
// CHECK:STDOUT:   %.f8e: type = fn_type_with_self_type %I.WithSelf.F.type.285, %I.facet.781 [symbolic]
// CHECK:STDOUT:   %impl.elem0.b8c: %.f8e = impl_witness_access %I.lookup_impl_witness, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.791: <specific function> = specific_impl_function %impl.elem0.b8c, @I.WithSelf.F(%W, %I.facet.781) [symbolic]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %empty_struct: %empty_struct_type = struct_value () [concrete]
// CHECK:STDOUT:   %A.e9e: type = class_type @A, @A(%empty_struct_type) [concrete]
// CHECK:STDOUT:   %ptr.1f3: type = ptr_type %A.e9e [concrete]
// CHECK:STDOUT:   %ptr.c28: type = ptr_type %empty_struct_type [concrete]
// CHECK:STDOUT:   %.9ba: Core.Form = init_form %ptr.c28 [concrete]
// CHECK:STDOUT:   %pattern_type.1cc: type = pattern_type %ptr.c28 [concrete]
// CHECK:STDOUT:   %return.param_patt.07a: %pattern_type.1cc = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.da5: %pattern_type.1cc = return_slot_pattern %return.param_patt.07a, %ptr.c28 [concrete]
// CHECK:STDOUT:   %I.type.67b: type = facet_type <@I, @I(%empty_struct_type)> [concrete]
// CHECK:STDOUT:   %I.assoc_type.e84: type = assoc_entity_type @I, @I(%empty_struct_type) [concrete]
// CHECK:STDOUT:   %assoc0.2db: %I.assoc_type.e84 = assoc_entity element0, @I.WithSelf.%I.WithSelf.F.decl [concrete]
// CHECK:STDOUT:   %.d21: <witness> = impl_self_witness %A.e9e, @I, @I(%empty_struct_type) [symbolic_self]
// CHECK:STDOUT:   %I.impl_witness.171: <witness> = impl_witness @A.as.I.impl.%I.impl_witness_table, @A.as.I.impl(%empty_struct_type) [concrete]
// CHECK:STDOUT:   %I.facet.33b: %I.type.67b = facet_value %A.e9e, (%I.impl_witness.171) [concrete]
// CHECK:STDOUT:   %I.WithSelf.F.type.24b: type = fn_type @I.WithSelf.F, @I.WithSelf(%empty_struct_type, %I.facet.33b) [concrete]
// CHECK:STDOUT:   %.e7d: type = fn_type_with_self_type %I.WithSelf.F.type.24b, %I.facet.33b [concrete]
// CHECK:STDOUT:   %complete_type.6ca: <witness> = complete_type_witness %I.type.67b [concrete]
// CHECK:STDOUT:   %A.as.I.impl.F.type.e7f: type = fn_type @A.as.I.impl.F, @A.as.I.impl(%empty_struct_type) [concrete]
// CHECK:STDOUT:   %A.as.I.impl.F.737: %A.as.I.impl.F.type.e7f = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.304: type = pattern_type %A.e9e [concrete]
// CHECK:STDOUT:   %self.param_patt.300: %pattern_type.304 = ref_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.b46: %pattern_type.304 = wrapper_binding_pattern self, %self.param_patt.300 [concrete]
// CHECK:STDOUT:   %A.as.I.impl.F.specific_fn: <specific function> = specific_function %A.as.I.impl.F.737, @A.as.I.impl.F(%empty_struct_type) [concrete]
// CHECK:STDOUT:   %A.elem.bf5: type = unbound_element_type %A.e9e, %empty_struct_type [concrete]
// CHECK:STDOUT:   %struct_type.n.91c: type = struct_type {.n: %empty_struct_type} [concrete]
// CHECK:STDOUT:   %complete_type.0a6: <witness> = complete_type_witness %struct_type.n.91c [concrete]
// CHECK:STDOUT:   %complete_type.38e: <witness> = complete_type_witness %ptr.c28 [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.edb: <witness> = impl_witness imports.%Copy.impl_witness_table.661, @ptr.as.Copy.impl(%empty_struct_type) [concrete]
// CHECK:STDOUT:   %Copy.facet.456: %Copy.type = facet_value %ptr.c28, (%Copy.impl_witness.edb) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.16a: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.456) [concrete]
// CHECK:STDOUT:   %.629: type = fn_type_with_self_type %Copy.WithSelf.Op.type.16a, %Copy.facet.456 [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.type.a7b: type = fn_type @ptr.as.Copy.impl.Op, @ptr.as.Copy.impl(%empty_struct_type) [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.165: %ptr.as.Copy.impl.Op.type.a7b = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %ptr.as.Copy.impl.Op.165, @ptr.as.Copy.impl.Op(%empty_struct_type) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.e21: @ptr.as.Copy.impl.%ptr.as.Copy.impl.Op.type (%ptr.as.Copy.impl.Op.type.656) = import_ref Core//prelude/parts/copy, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.Copy.impl.%ptr.as.Copy.impl.Op (constants.%ptr.as.Copy.impl.Op.d16)]
// CHECK:STDOUT:   %Copy.impl_witness_table.661 = impl_witness_table (%Core.import_ref.e21), @ptr.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   impl_decl @A.as.I.impl [concrete] {
// CHECK:STDOUT:     %V.patt.loc12_15.1: %pattern_type.e48 = symbolic_binding_pattern V, 0 [symbolic = %V.patt.loc12_15.2 (constants.%V.patt.f66)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %A.ref: %A.type = name_ref A, file.%A.decl [concrete = constants.%A.generic]
// CHECK:STDOUT:     %V.ref.loc12_25: type = name_ref V, %V.loc12_15.2 [symbolic = %V.loc12_15.1 (constants.%V.d9f)]
// CHECK:STDOUT:     %A.loc12_26.2: type = class_type @A, @A(constants.%V.d9f) [symbolic = %A.loc12_26.1 (constants.%A.31c3cb.2)]
// CHECK:STDOUT:     %I.ref: %I.type.335 = name_ref I, file.%I.decl [concrete = constants.%I.generic]
// CHECK:STDOUT:     %V.ref.loc12_33: type = name_ref V, %V.loc12_15.2 [symbolic = %V.loc12_15.1 (constants.%V.d9f)]
// CHECK:STDOUT:     %I.type.loc12_34.2: type = facet_type <@I, @I(constants.%V.d9f)> [symbolic = %I.type.loc12_34.1 (constants.%I.type.951fe7.2)]
// CHECK:STDOUT:     %.loc12_17.1: type = splice_block %.loc12_17.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc12_17.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %V.loc12_15.2: type = symbolic_binding V, 0 [symbolic = %V.loc12_15.1 (constants.%V.d9f)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc12: <witness> = impl_self_witness @A.as.I.impl.%A.loc12_26.2, @I, @I(constants.%V.d9f) [symbolic = @A.as.I.impl.%.loc12_36 (constants.%.a9fe26.1)]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic impl @A.as.I.impl(%V.loc12_15.2: type) {
// CHECK:STDOUT:   %V.patt.loc12_15.2: %pattern_type.e48 = symbolic_binding_pattern V, 0 [symbolic = %V.patt.loc12_15.2 (constants.%V.patt.f66)]
// CHECK:STDOUT:   %V.loc12_15.1: type = symbolic_binding V, 0 [symbolic = %V.loc12_15.1 (constants.%V.d9f)]
// CHECK:STDOUT:   %A.loc12_26.1: type = class_type @A, @A(%V.loc12_15.1) [symbolic = %A.loc12_26.1 (constants.%A.31c3cb.2)]
// CHECK:STDOUT:   %I.type.loc12_34.1: type = facet_type <@I, @I(%V.loc12_15.1)> [symbolic = %I.type.loc12_34.1 (constants.%I.type.951fe7.2)]
// CHECK:STDOUT:   %.loc12_36: <witness> = impl_self_witness %A.loc12_26.1, @I, @I(%V.loc12_15.1) [symbolic = %.loc12_36 (constants.%.a9fe26.1)]
// CHECK:STDOUT:   %I.impl_witness.loc12_36.2: <witness> = impl_witness %I.impl_witness_table, @A.as.I.impl(%V.loc12_15.1) [symbolic = %I.impl_witness.loc12_36.2 (constants.%I.impl_witness.bc3dc8.1)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %I.type.loc12_34.1 [symbolic = %require_complete (constants.%require_complete.7b50f7.1)]
// CHECK:STDOUT:   %A.as.I.impl.F.type: type = fn_type @A.as.I.impl.F, @A.as.I.impl(%V.loc12_15.1) [symbolic = %A.as.I.impl.F.type (constants.%A.as.I.impl.F.type.433)]
// CHECK:STDOUT:   %A.as.I.impl.F: @A.as.I.impl.%A.as.I.impl.F.type (%A.as.I.impl.F.type.433) = struct_value () [symbolic = %A.as.I.impl.F (constants.%A.as.I.impl.F.dbd)]
// CHECK:STDOUT:
// CHECK:STDOUT:   impl: %A.loc12_26.2 as %I.type.loc12_34.2 {
// CHECK:STDOUT:     %A.as.I.impl.F.decl: @A.as.I.impl.%A.as.I.impl.F.type (%A.as.I.impl.F.type.433) = fn_decl @A.as.I.impl.F [symbolic = @A.as.I.impl.%A.as.I.impl.F (constants.%A.as.I.impl.F.dbd)] {
// CHECK:STDOUT:       %self.param_patt.loc13_12.1: @A.as.I.impl.F.%pattern_type.loc13_12 (%pattern_type.7148f5.1) = ref_param_pattern [symbolic = %self.param_patt.loc13_12.2 (constants.%self.param_patt.abbc99.1)]
// CHECK:STDOUT:       %self.patt.loc13_12.1: @A.as.I.impl.F.%pattern_type.loc13_12 (%pattern_type.7148f5.1) = wrapper_binding_pattern self, %self.param_patt.loc13_12.1 [symbolic = %self.patt.loc13_12.2 (constants.%self.patt.911bf0.1)]
// CHECK:STDOUT:       %return.param_patt.loc13_22.1: @A.as.I.impl.F.%pattern_type.loc13_22 (%pattern_type.a603a0.2) = out_param_pattern [symbolic = %return.param_patt.loc13_22.2 (constants.%return.param_patt.c1fe8e.2)]
// CHECK:STDOUT:       %return.patt.loc13_18.1: @A.as.I.impl.F.%pattern_type.loc13_22 (%pattern_type.a603a0.2) = return_slot_pattern %return.param_patt.loc13_22.1, %ptr.loc13_22.2 [symbolic = %return.patt.loc13_18.2 (constants.%return.patt.6dece9.2)]
// CHECK:STDOUT:     } {
// CHECK:STDOUT:       %.loc13_21: type = specific_constant @A.as.I.impl.%V.loc12_15.2, @A.as.I.impl(constants.%V.d9f) [symbolic = %V (constants.%V.d9f)]
// CHECK:STDOUT:       %V.ref: type = name_ref V, %.loc13_21 [symbolic = %V (constants.%V.d9f)]
// CHECK:STDOUT:       %ptr.loc13_22.2: type = ptr_type %V.ref [symbolic = %ptr.loc13_22.1 (constants.%ptr.4f0b5c.2)]
// CHECK:STDOUT:       %.loc13_22.2: Core.Form = init_form %ptr.loc13_22.2 [symbolic = %.loc13_22.1 (constants.%.1344a6.2)]
// CHECK:STDOUT:       %self.param: ref @A.as.I.impl.F.%A (%A.31c3cb.2) = ref_param call_param0
// CHECK:STDOUT:       %.loc13_12.1: type = splice_block %Self.ref [symbolic = %A (constants.%A.31c3cb.2)] {
// CHECK:STDOUT:         %.loc13_12.2: type = specific_constant @A.as.I.impl.%A.loc12_26.2, @A.as.I.impl(constants.%V.d9f) [symbolic = %A (constants.%A.31c3cb.2)]
// CHECK:STDOUT:         %Self.ref: type = name_ref Self, %.loc13_12.2 [symbolic = %A (constants.%A.31c3cb.2)]
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %self: ref @A.as.I.impl.F.%A (%A.31c3cb.2) = wrapper_binding self, %self.param
// CHECK:STDOUT:       %return.param: ref @A.as.I.impl.F.%ptr.loc13_22.1 (%ptr.4f0b5c.2) = out_param call_param1
// CHECK:STDOUT:       %return: ref @A.as.I.impl.F.%ptr.loc13_22.1 (%ptr.4f0b5c.2) = return_slot %return.param
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %I.impl_witness_table = impl_witness_table (%A.as.I.impl.F.decl), @A.as.I.impl [concrete]
// CHECK:STDOUT:     %I.impl_witness.loc12_36.1: <witness> = impl_witness %I.impl_witness_table, @A.as.I.impl(constants.%V.d9f) [symbolic = %I.impl_witness.loc12_36.2 (constants.%I.impl_witness.bc3dc8.1)]
// CHECK:STDOUT:
// CHECK:STDOUT:   !members:
// CHECK:STDOUT:     .V = <poisoned>
// CHECK:STDOUT:     .F = %A.as.I.impl.F.decl
// CHECK:STDOUT:     extend %I.type.loc12_34.2
// CHECK:STDOUT:     witness = %I.impl_witness.loc12_36.1
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @A.as.I.impl.F(@A.as.I.impl.%V.loc12_15.2: type) {
// CHECK:STDOUT:   %V: type = symbolic_binding V, 0 [symbolic = %V (constants.%V.d9f)]
// CHECK:STDOUT:   %A: type = class_type @A, @A(%V) [symbolic = %A (constants.%A.31c3cb.2)]
// CHECK:STDOUT:   %pattern_type.loc13_12: type = pattern_type %A [symbolic = %pattern_type.loc13_12 (constants.%pattern_type.7148f5.1)]
// CHECK:STDOUT:   %self.param_patt.loc13_12.2: @A.as.I.impl.F.%pattern_type.loc13_12 (%pattern_type.7148f5.1) = ref_param_pattern [symbolic = %self.param_patt.loc13_12.2 (constants.%self.param_patt.abbc99.1)]
// CHECK:STDOUT:   %self.patt.loc13_12.2: @A.as.I.impl.F.%pattern_type.loc13_12 (%pattern_type.7148f5.1) = wrapper_binding_pattern self, %self.param_patt.loc13_12.2 [symbolic = %self.patt.loc13_12.2 (constants.%self.patt.911bf0.1)]
// CHECK:STDOUT:   %ptr.loc13_22.1: type = ptr_type %V [symbolic = %ptr.loc13_22.1 (constants.%ptr.4f0b5c.2)]
// CHECK:STDOUT:   %.loc13_22.1: Core.Form = init_form %ptr.loc13_22.1 [symbolic = %.loc13_22.1 (constants.%.1344a6.2)]
// CHECK:STDOUT:   %pattern_type.loc13_22: type = pattern_type %ptr.loc13_22.1 [symbolic = %pattern_type.loc13_22 (constants.%pattern_type.a603a0.2)]
// CHECK:STDOUT:   %return.param_patt.loc13_22.2: @A.as.I.impl.F.%pattern_type.loc13_22 (%pattern_type.a603a0.2) = out_param_pattern [symbolic = %return.param_patt.loc13_22.2 (constants.%return.param_patt.c1fe8e.2)]
// CHECK:STDOUT:   %return.patt.loc13_18.2: @A.as.I.impl.F.%pattern_type.loc13_22 (%pattern_type.a603a0.2) = return_slot_pattern %return.param_patt.loc13_22.2, %ptr.loc13_22.1 [symbolic = %return.patt.loc13_18.2 (constants.%return.patt.6dece9.2)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc13_12: <witness> = require_complete_type %A [symbolic = %require_complete.loc13_12 (constants.%require_complete.a08)]
// CHECK:STDOUT:   %require_complete.loc13_18: <witness> = require_complete_type %ptr.loc13_22.1 [symbolic = %require_complete.loc13_18 (constants.%require_complete.482d3f.1)]
// CHECK:STDOUT:   %A.elem: type = unbound_element_type %A, %V [symbolic = %A.elem (constants.%A.elem.d22455.2)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness: <witness> = lookup_impl_witness %ptr.loc13_22.1, @Copy [symbolic = %Copy.lookup_impl_witness (constants.%Copy.lookup_impl_witness.959)]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %ptr.loc13_22.1, (%Copy.lookup_impl_witness) [symbolic = %Copy.facet (constants.%Copy.facet.1dc)]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [symbolic = %Copy.WithSelf.Op.type (constants.%Copy.WithSelf.Op.type.810)]
// CHECK:STDOUT:   %.loc14_12: type = fn_type_with_self_type %Copy.WithSelf.Op.type, %Copy.facet [symbolic = %.loc14_12 (constants.%.ab9)]
// CHECK:STDOUT:   %impl.elem0.loc14_12.2: @A.as.I.impl.F.%.loc14_12 (%.ab9) = impl_witness_access %Copy.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc14_12.2 (constants.%impl.elem0.2d4)]
// CHECK:STDOUT:   %specific_impl_fn.loc14_12.2: <specific function> = specific_impl_function %impl.elem0.loc14_12.2, @Copy.WithSelf.Op(%Copy.facet) [symbolic = %specific_impl_fn.loc14_12.2 (constants.%specific_impl_fn.e53)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%self.param: ref @A.as.I.impl.F.%A (%A.31c3cb.2)) -> out %return.param: @A.as.I.impl.F.%ptr.loc13_22.1 (%ptr.4f0b5c.2) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %self.ref: ref @A.as.I.impl.F.%A (%A.31c3cb.2) = name_ref self, %self
// CHECK:STDOUT:     %n.ref: @A.as.I.impl.F.%A.elem (%A.elem.d22455.2) = name_ref n, @A.%field_decl [concrete = @A.%field_decl]
// CHECK:STDOUT:     %.loc14_17: ref @A.as.I.impl.F.%V (%V.d9f) = class_element_access %self.ref, element0
// CHECK:STDOUT:     %addr: @A.as.I.impl.F.%ptr.loc13_22.1 (%ptr.4f0b5c.2) = addr_of %.loc14_17
// CHECK:STDOUT:     %impl.elem0.loc14_12.1: @A.as.I.impl.F.%.loc14_12 (%.ab9) = impl_witness_access constants.%Copy.lookup_impl_witness.959, element0 [symbolic = %impl.elem0.loc14_12.2 (constants.%impl.elem0.2d4)]
// CHECK:STDOUT:     %bound_method.loc14_12.1: <bound method> = bound_method %addr, %impl.elem0.loc14_12.1
// CHECK:STDOUT:     %specific_impl_fn.loc14_12.1: <specific function> = specific_impl_function %impl.elem0.loc14_12.1, @Copy.WithSelf.Op(constants.%Copy.facet.1dc) [symbolic = %specific_impl_fn.loc14_12.2 (constants.%specific_impl_fn.e53)]
// CHECK:STDOUT:     %bound_method.loc14_12.2: <bound method> = bound_method %addr, %specific_impl_fn.loc14_12.1
// CHECK:STDOUT:     %Copy.WithSelf.Op.call: init @A.as.I.impl.F.%ptr.loc13_22.1 (%ptr.4f0b5c.2) = call %bound_method.loc14_12.2(%addr)
// CHECK:STDOUT:     return %Copy.WithSelf.Op.call
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @TestGeneric(%W.loc19_17.2: type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %I.type.loc21_17.2: type = facet_type <@I, @I(%W.loc19_17.1)> [symbolic = %I.type.loc21_17.2 (constants.%I.type.951fe7.3)]
// CHECK:STDOUT:   %require_complete.loc21: <witness> = require_complete_type %I.type.loc21_17.2 [symbolic = %require_complete.loc21 (constants.%require_complete.7b50f7.2)]
// CHECK:STDOUT:   %I.assoc_type: type = assoc_entity_type @I, @I(%W.loc19_17.1) [symbolic = %I.assoc_type (constants.%I.assoc_type.aeaf1a.3)]
// CHECK:STDOUT:   %assoc0: @TestGeneric.%I.assoc_type (%I.assoc_type.aeaf1a.3) = assoc_entity element0, @I.WithSelf.%I.WithSelf.F.decl [symbolic = %assoc0 (constants.%assoc0.838e35.3)]
// CHECK:STDOUT:   %I.lookup_impl_witness: <witness> = lookup_impl_witness %A.loc19_31.1, @I, @I(%W.loc19_17.1) [symbolic = %I.lookup_impl_witness (constants.%I.lookup_impl_witness)]
// CHECK:STDOUT:   %I.facet: @TestGeneric.%I.type.loc21_17.2 (%I.type.951fe7.3) = facet_value %A.loc19_31.1, (%I.lookup_impl_witness) [symbolic = %I.facet (constants.%I.facet.781)]
// CHECK:STDOUT:   %I.WithSelf.F.type: type = fn_type @I.WithSelf.F, @I.WithSelf(%W.loc19_17.1, %I.facet) [symbolic = %I.WithSelf.F.type (constants.%I.WithSelf.F.type.285)]
// CHECK:STDOUT:   %.loc21_11.2: type = fn_type_with_self_type %I.WithSelf.F.type, %I.facet [symbolic = %.loc21_11.2 (constants.%.f8e)]
// CHECK:STDOUT:   %impl.elem0.loc21_11.2: @TestGeneric.%.loc21_11.2 (%.f8e) = impl_witness_access %I.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc21_11.2 (constants.%impl.elem0.b8c)]
// CHECK:STDOUT:   %specific_impl_fn.loc21_11.2: <specific function> = specific_impl_function %impl.elem0.loc21_11.2, @I.WithSelf.F(%W.loc19_17.1, %I.facet) [symbolic = %specific_impl_fn.loc21_11.2 (constants.%specific_impl_fn.791)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: @TestGeneric.%ptr.loc19_32.1 (%ptr.695)) -> out %return.param: @TestGeneric.%ptr.loc19_39.1 (%ptr.4f0b5c.4) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %a.ref: @TestGeneric.%ptr.loc19_32.1 (%ptr.695) = name_ref a, %a
// CHECK:STDOUT:     %I.ref: %I.type.335 = name_ref I, file.%I.decl [concrete = constants.%I.generic]
// CHECK:STDOUT:     %W.ref.loc21: type = name_ref W, %W.loc19_17.2 [symbolic = %W.loc19_17.1 (constants.%W)]
// CHECK:STDOUT:     %I.type.loc21_17.1: type = facet_type <@I, @I(constants.%W)> [symbolic = %I.type.loc21_17.2 (constants.%I.type.951fe7.3)]
// CHECK:STDOUT:     %.loc21_18: @TestGeneric.%I.assoc_type (%I.assoc_type.aeaf1a.3) = specific_constant @I.WithSelf.%assoc0.loc8_23.1, @I.WithSelf(constants.%W, constants.%Self.fbbb69.1) [symbolic = %assoc0 (constants.%assoc0.838e35.3)]
// CHECK:STDOUT:     %F.ref: @TestGeneric.%I.assoc_type (%I.assoc_type.aeaf1a.3) = name_ref F, %.loc21_18 [symbolic = %assoc0 (constants.%assoc0.838e35.3)]
// CHECK:STDOUT:     %.loc21_11.1: ref @TestGeneric.%A.loc19_31.1 (%A.31c3cb.3) = deref %a.ref
// CHECK:STDOUT:     %impl.elem0.loc21_11.1: @TestGeneric.%.loc21_11.2 (%.f8e) = impl_witness_access constants.%I.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc21_11.2 (constants.%impl.elem0.b8c)]
// CHECK:STDOUT:     %bound_method.loc21_11: <bound method> = bound_method %.loc21_11.1, %impl.elem0.loc21_11.1
// CHECK:STDOUT:     %specific_impl_fn.loc21_11.1: <specific function> = specific_impl_function %impl.elem0.loc21_11.1, @I.WithSelf.F(constants.%W, constants.%I.facet.781) [symbolic = %specific_impl_fn.loc21_11.2 (constants.%specific_impl_fn.791)]
// CHECK:STDOUT:     %bound_method.loc21_22: <bound method> = bound_method %.loc21_11.1, %specific_impl_fn.loc21_11.1
// CHECK:STDOUT:     %I.WithSelf.F.call: init @TestGeneric.%ptr.loc19_39.1 (%ptr.4f0b5c.4) = call %bound_method.loc21_22(%.loc21_11.1)
// CHECK:STDOUT:     return %I.WithSelf.F.call
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @TestSpecific(%a.param: %ptr.1f3) -> out %return.param: %ptr.c28 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %ptr.1f3 = name_ref a, %a
// CHECK:STDOUT:   %I.ref: %I.type.335 = name_ref I, file.%I.decl [concrete = constants.%I.generic]
// CHECK:STDOUT:   %.loc27_17: %empty_struct_type = struct_literal () [concrete = constants.%empty_struct]
// CHECK:STDOUT:   %.loc27_18: type = converted %.loc27_17, constants.%empty_struct_type [concrete = constants.%empty_struct_type]
// CHECK:STDOUT:   %I.type: type = facet_type <@I, @I(constants.%empty_struct_type)> [concrete = constants.%I.type.67b]
// CHECK:STDOUT:   %.loc27_19: %I.assoc_type.e84 = specific_constant @I.WithSelf.%assoc0.loc8_23.1, @I.WithSelf(constants.%empty_struct_type, constants.%Self.fbbb69.1) [concrete = constants.%assoc0.2db]
// CHECK:STDOUT:   %F.ref: %I.assoc_type.e84 = name_ref F, %.loc27_19 [concrete = constants.%assoc0.2db]
// CHECK:STDOUT:   %.loc27_11: ref %A.e9e = deref %a.ref
// CHECK:STDOUT:   %impl.elem0: %.e7d = impl_witness_access constants.%I.impl_witness.171, element0 [concrete = constants.%A.as.I.impl.F.737]
// CHECK:STDOUT:   %bound_method.loc27_11: <bound method> = bound_method %.loc27_11, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @A.as.I.impl.F(constants.%empty_struct_type) [concrete = constants.%A.as.I.impl.F.specific_fn]
// CHECK:STDOUT:   %bound_method.loc27_23: <bound method> = bound_method %.loc27_11, %specific_fn
// CHECK:STDOUT:   %A.as.I.impl.F.call: init %ptr.c28 = call %bound_method.loc27_23(%.loc27_11)
// CHECK:STDOUT:   return %A.as.I.impl.F.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @A.as.I.impl(constants.%V.d9f) {
// CHECK:STDOUT:   %V.patt.loc12_15.2 => constants.%V.patt.f66
// CHECK:STDOUT:   %V.loc12_15.1 => constants.%V.d9f
// CHECK:STDOUT:   %A.loc12_26.1 => constants.%A.31c3cb.2
// CHECK:STDOUT:   %I.type.loc12_34.1 => constants.%I.type.951fe7.2
// CHECK:STDOUT:   %.loc12_36 => constants.%.a9fe26.1
// CHECK:STDOUT:   %I.impl_witness.loc12_36.2 => constants.%I.impl_witness.bc3dc8.1
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%require_complete.7b50f7.1
// CHECK:STDOUT:   %A.as.I.impl.F.type => constants.%A.as.I.impl.F.type.433
// CHECK:STDOUT:   %A.as.I.impl.F => constants.%A.as.I.impl.F.dbd
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @A.as.I.impl.F(constants.%V.d9f) {
// CHECK:STDOUT:   %V => constants.%V.d9f
// CHECK:STDOUT:   %A => constants.%A.31c3cb.2
// CHECK:STDOUT:   %pattern_type.loc13_12 => constants.%pattern_type.7148f5.1
// CHECK:STDOUT:   %self.param_patt.loc13_12.2 => constants.%self.param_patt.abbc99.1
// CHECK:STDOUT:   %self.patt.loc13_12.2 => constants.%self.patt.911bf0.1
// CHECK:STDOUT:   %ptr.loc13_22.1 => constants.%ptr.4f0b5c.2
// CHECK:STDOUT:   %.loc13_22.1 => constants.%.1344a6.2
// CHECK:STDOUT:   %pattern_type.loc13_22 => constants.%pattern_type.a603a0.2
// CHECK:STDOUT:   %return.param_patt.loc13_22.2 => constants.%return.param_patt.c1fe8e.2
// CHECK:STDOUT:   %return.patt.loc13_18.2 => constants.%return.patt.6dece9.2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestGeneric(constants.%W) {
// CHECK:STDOUT:   %W.patt.loc19_17.2 => constants.%W.patt
// CHECK:STDOUT:   %W.loc19_17.1 => constants.%W
// CHECK:STDOUT:   %A.loc19_31.1 => constants.%A.31c3cb.3
// CHECK:STDOUT:   %ptr.loc19_32.1 => constants.%ptr.695
// CHECK:STDOUT:   %pattern_type.loc19_26 => constants.%pattern_type.549
// CHECK:STDOUT:   %a.param_patt.loc19_26.2 => constants.%a.param_patt.796
// CHECK:STDOUT:   %a.patt.loc19_26.2 => constants.%a.patt.254
// CHECK:STDOUT:   %ptr.loc19_39.1 => constants.%ptr.4f0b5c.4
// CHECK:STDOUT:   %.loc19_39.1 => constants.%.1344a6.4
// CHECK:STDOUT:   %pattern_type.loc19_39 => constants.%pattern_type.a603a0.4
// CHECK:STDOUT:   %return.param_patt.loc19_39.2 => constants.%return.param_patt.c1fe8e.4
// CHECK:STDOUT:   %return.patt.loc19_35.2 => constants.%return.patt.6dece9.3
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @A.as.I.impl(constants.%W) {
// CHECK:STDOUT:   %V.patt.loc12_15.2 => constants.%V.patt.f66
// CHECK:STDOUT:   %V.loc12_15.1 => constants.%W
// CHECK:STDOUT:   %A.loc12_26.1 => constants.%A.31c3cb.3
// CHECK:STDOUT:   %I.type.loc12_34.1 => constants.%I.type.951fe7.3
// CHECK:STDOUT:   %.loc12_36 => constants.%.a9fe26.2
// CHECK:STDOUT:   %I.impl_witness.loc12_36.2 => constants.%I.impl_witness.bc3dc8.2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @A.as.I.impl(constants.%empty_struct_type) {
// CHECK:STDOUT:   %V.patt.loc12_15.2 => constants.%V.patt.f66
// CHECK:STDOUT:   %V.loc12_15.1 => constants.%empty_struct_type
// CHECK:STDOUT:   %A.loc12_26.1 => constants.%A.e9e
// CHECK:STDOUT:   %I.type.loc12_34.1 => constants.%I.type.67b
// CHECK:STDOUT:   %.loc12_36 => constants.%.d21
// CHECK:STDOUT:   %I.impl_witness.loc12_36.2 => constants.%I.impl_witness.171
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.6ca
// CHECK:STDOUT:   %A.as.I.impl.F.type => constants.%A.as.I.impl.F.type.e7f
// CHECK:STDOUT:   %A.as.I.impl.F => constants.%A.as.I.impl.F.737
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @A.as.I.impl.F(constants.%empty_struct_type) {
// CHECK:STDOUT:   %V => constants.%empty_struct_type
// CHECK:STDOUT:   %A => constants.%A.e9e
// CHECK:STDOUT:   %pattern_type.loc13_12 => constants.%pattern_type.304
// CHECK:STDOUT:   %self.param_patt.loc13_12.2 => constants.%self.param_patt.300
// CHECK:STDOUT:   %self.patt.loc13_12.2 => constants.%self.patt.b46
// CHECK:STDOUT:   %ptr.loc13_22.1 => constants.%ptr.c28
// CHECK:STDOUT:   %.loc13_22.1 => constants.%.9ba
// CHECK:STDOUT:   %pattern_type.loc13_22 => constants.%pattern_type.1cc
// CHECK:STDOUT:   %return.param_patt.loc13_22.2 => constants.%return.param_patt.07a
// CHECK:STDOUT:   %return.patt.loc13_18.2 => constants.%return.patt.da5
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc13_12 => constants.%complete_type.0a6
// CHECK:STDOUT:   %require_complete.loc13_18 => constants.%complete_type.38e
// CHECK:STDOUT:   %A.elem => constants.%A.elem.bf5
// CHECK:STDOUT:   %Copy.lookup_impl_witness => constants.%Copy.impl_witness.edb
// CHECK:STDOUT:   %Copy.facet => constants.%Copy.facet.456
// CHECK:STDOUT:   %Copy.WithSelf.Op.type => constants.%Copy.WithSelf.Op.type.16a
// CHECK:STDOUT:   %.loc14_12 => constants.%.629
// CHECK:STDOUT:   %impl.elem0.loc14_12.2 => constants.%ptr.as.Copy.impl.Op.165
// CHECK:STDOUT:   %specific_impl_fn.loc14_12.2 => constants.%ptr.as.Copy.impl.Op.specific_fn
// CHECK:STDOUT: }
// CHECK:STDOUT:
