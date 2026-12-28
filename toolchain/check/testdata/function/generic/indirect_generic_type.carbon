// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/convert.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/function/generic/indirect_generic_type.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/function/generic/indirect_generic_type.carbon

// --- pointer_to_pointer.carbon

library "[[@TEST_NAME]]";

fn F(generic T: type, p: T**) -> T* {
  //@dump-sem-ir-begin
  return *p;
  //@dump-sem-ir-end
}


// CHECK:STDOUT: --- pointer_to_pointer.carbon = $pointer_to_pointer
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.f66: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %ptr.4f0: type = ptr_type %T.d9f [symbolic]
// CHECK:STDOUT:   %ptr.3f2: type = ptr_type %ptr.4f0 [symbolic]
// CHECK:STDOUT:   %pattern_type.982: type = pattern_type %ptr.3f2 [symbolic]
// CHECK:STDOUT:   %p.param_patt: %pattern_type.982 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %p.patt: %pattern_type.982 = wrapper_binding_pattern p, %p.param_patt [symbolic]
// CHECK:STDOUT:   %.134: Core.Form = init_form %ptr.4f0 [symbolic]
// CHECK:STDOUT:   %pattern_type.a60: type = pattern_type %ptr.4f0 [symbolic]
// CHECK:STDOUT:   %return.param_patt.c1f: %pattern_type.a60 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.6de: %pattern_type.a60 = return_slot_pattern %return.param_patt.c1f, %ptr.4f0 [symbolic]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.959: <witness> = lookup_impl_witness %ptr.4f0, @Copy [symbolic]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %ptr.4f0, (%Copy.lookup_impl_witness.959) [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.810: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [symbolic]
// CHECK:STDOUT:   %.ab9: type = fn_type_with_self_type %Copy.WithSelf.Op.type.810, %Copy.facet [symbolic]
// CHECK:STDOUT:   %impl.elem0.2d4: %.ab9 = impl_witness_access %Copy.lookup_impl_witness.959, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.e53: <specific function> = specific_impl_function %impl.elem0.2d4, @Copy.WithSelf.Op(%Copy.facet) [symbolic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @F(%T.loc4_15.2: type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Copy.lookup_impl_witness: <witness> = lookup_impl_witness %ptr.loc4_27.1, @Copy [symbolic = %Copy.lookup_impl_witness (constants.%Copy.lookup_impl_witness.959)]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %ptr.loc4_27.1, (%Copy.lookup_impl_witness) [symbolic = %Copy.facet (constants.%Copy.facet)]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [symbolic = %Copy.WithSelf.Op.type (constants.%Copy.WithSelf.Op.type.810)]
// CHECK:STDOUT:   %.loc6_10.3: type = fn_type_with_self_type %Copy.WithSelf.Op.type, %Copy.facet [symbolic = %.loc6_10.3 (constants.%.ab9)]
// CHECK:STDOUT:   %impl.elem0.loc6_10.2: @F.%.loc6_10.3 (%.ab9) = impl_witness_access %Copy.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc6_10.2 (constants.%impl.elem0.2d4)]
// CHECK:STDOUT:   %specific_impl_fn.loc6_10.2: <specific function> = specific_impl_function %impl.elem0.loc6_10.2, @Copy.WithSelf.Op(%Copy.facet) [symbolic = %specific_impl_fn.loc6_10.2 (constants.%specific_impl_fn.e53)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%p.param: @F.%ptr.loc4_28.1 (%ptr.3f2)) -> out %return.param: @F.%ptr.loc4_27.1 (%ptr.4f0) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %p.ref: @F.%ptr.loc4_28.1 (%ptr.3f2) = name_ref p, %p
// CHECK:STDOUT:     %.loc6_10.1: ref @F.%ptr.loc4_27.1 (%ptr.4f0) = deref %p.ref
// CHECK:STDOUT:     %.loc6_10.2: @F.%ptr.loc4_27.1 (%ptr.4f0) = acquire_value %.loc6_10.1
// CHECK:STDOUT:     %impl.elem0.loc6_10.1: @F.%.loc6_10.3 (%.ab9) = impl_witness_access constants.%Copy.lookup_impl_witness.959, element0 [symbolic = %impl.elem0.loc6_10.2 (constants.%impl.elem0.2d4)]
// CHECK:STDOUT:     %bound_method.loc6_10.1: <bound method> = bound_method %.loc6_10.2, %impl.elem0.loc6_10.1
// CHECK:STDOUT:     %specific_impl_fn.loc6_10.1: <specific function> = specific_impl_function %impl.elem0.loc6_10.1, @Copy.WithSelf.Op(constants.%Copy.facet) [symbolic = %specific_impl_fn.loc6_10.2 (constants.%specific_impl_fn.e53)]
// CHECK:STDOUT:     %bound_method.loc6_10.2: <bound method> = bound_method %.loc6_10.2, %specific_impl_fn.loc6_10.1
// CHECK:STDOUT:     %Copy.WithSelf.Op.call: init @F.%ptr.loc4_27.1 (%ptr.4f0) = call %bound_method.loc6_10.2(%.loc6_10.2)
// CHECK:STDOUT:     return %Copy.WithSelf.Op.call
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%T.d9f) {
// CHECK:STDOUT:   %T.patt.loc4_15.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc4_15.1 => constants.%T.d9f
// CHECK:STDOUT:   %ptr.loc4_27.1 => constants.%ptr.4f0
// CHECK:STDOUT:   %ptr.loc4_28.1 => constants.%ptr.3f2
// CHECK:STDOUT:   %pattern_type.loc4_24 => constants.%pattern_type.982
// CHECK:STDOUT:   %p.param_patt.loc4_24.2 => constants.%p.param_patt
// CHECK:STDOUT:   %p.patt.loc4_24.2 => constants.%p.patt
// CHECK:STDOUT:   %.loc4_35.1 => constants.%.134
// CHECK:STDOUT:   %pattern_type.loc4_35 => constants.%pattern_type.a60
// CHECK:STDOUT:   %return.param_patt.loc4_35.2 => constants.%return.param_patt.c1f
// CHECK:STDOUT:   %return.patt.loc4_31.2 => constants.%return.patt.6de
// CHECK:STDOUT: }
// CHECK:STDOUT:
