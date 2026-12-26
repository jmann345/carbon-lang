// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/convert.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/if_expr/facet_type_result.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/if_expr/facet_type_result.carbon

// An `if` expression whose result is a value of a facet type formed with `&`.
// Forming the facet type does not complete it, so the `if` expression does.

// --- combined.carbon
library "[[@TEST_NAME]]";

interface I {}
interface K {}

fn F[T: I & K](p: T*) -> T* {
  //@dump-sem-ir-begin
  var q: (if true then T else T)* = p;
  //@dump-sem-ir-end
  return q;
}

// --- symbolic.carbon
library "[[@TEST_NAME]]";

interface I {}
interface J(X: type) {}

fn G[X: type, U: J(X) & I](unused x: X*, p: U*) -> U* {
  //@dump-sem-ir-begin
  var q: (if true then U else U)* = p;
  //@dump-sem-ir-end
  return q;
}

// CHECK:STDOUT: --- combined.carbon = $combined
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %facet_type.f34: type = facet_type <@I & @K> [concrete]
// CHECK:STDOUT:   %pattern_type.b20: type = pattern_type %facet_type.f34 [concrete]
// CHECK:STDOUT:   %T.patt.839: %pattern_type.b20 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.d68: %facet_type.f34 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.b24: type = facet_access_type %T.d68 [symbolic]
// CHECK:STDOUT:   %ptr.0c9: type = ptr_type %T.as_type.b24 [symbolic]
// CHECK:STDOUT:   %pattern_type.285: type = pattern_type %ptr.0c9 [symbolic]
// CHECK:STDOUT:   %p.param_patt: %pattern_type.285 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %p.patt: %pattern_type.285 = wrapper_binding_pattern p, %p.param_patt [symbolic]
// CHECK:STDOUT:   %.573: Core.Form = init_form %ptr.0c9 [symbolic]
// CHECK:STDOUT:   %return.param_patt.ac3: %pattern_type.285 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.591: %pattern_type.285 = return_slot_pattern %return.param_patt.ac3, %ptr.0c9 [symbolic]
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete]
// CHECK:STDOUT:   %q.patt: %pattern_type.285 = ref_binding_pattern q [symbolic]
// CHECK:STDOUT:   %q.var_patt: %pattern_type.285 = var_pattern %q.patt [symbolic]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.605: <witness> = lookup_impl_witness %ptr.0c9, @Copy [symbolic]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %ptr.0c9, (%Copy.lookup_impl_witness.605) [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.b46: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [symbolic]
// CHECK:STDOUT:   %.e24: type = fn_type_with_self_type %Copy.WithSelf.Op.type.b46, %Copy.facet [symbolic]
// CHECK:STDOUT:   %impl.elem0.954: %.e24 = impl_witness_access %Copy.lookup_impl_witness.605, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.7be: <specific function> = specific_impl_function %impl.elem0.954, @Copy.WithSelf.Op(%Copy.facet) [symbolic]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.cf0: <witness> = lookup_impl_witness %ptr.0c9, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.a14: <witness> = lookup_impl_witness %ptr.0c9, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %Destroy.facet: %Destroy.type = facet_value %ptr.0c9, (%DestroyImpl.lookup_impl_witness.cf0, %SubobjectDestroy.lookup_impl_witness.a14) [symbolic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @F(%T.loc6_7.2: %facet_type.f34) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %q.patt.loc8_8.2: @F.%pattern_type (%pattern_type.285) = ref_binding_pattern q [symbolic = %q.patt.loc8_8.2 (constants.%q.patt)]
// CHECK:STDOUT:   %q.var_patt.loc8_3.2: @F.%pattern_type (%pattern_type.285) = var_pattern %q.patt.loc8_8.2 [symbolic = %q.var_patt.loc8_3.2 (constants.%q.var_patt)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness: <witness> = lookup_impl_witness %ptr.loc6_20.1, @Copy [symbolic = %Copy.lookup_impl_witness (constants.%Copy.lookup_impl_witness.605)]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %ptr.loc6_20.1, (%Copy.lookup_impl_witness) [symbolic = %Copy.facet (constants.%Copy.facet)]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [symbolic = %Copy.WithSelf.Op.type (constants.%Copy.WithSelf.Op.type.b46)]
// CHECK:STDOUT:   %.loc8_37: type = fn_type_with_self_type %Copy.WithSelf.Op.type, %Copy.facet [symbolic = %.loc8_37 (constants.%.e24)]
// CHECK:STDOUT:   %impl.elem0.loc8_37.2: @F.%.loc8_37 (%.e24) = impl_witness_access %Copy.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc8_37.2 (constants.%impl.elem0.954)]
// CHECK:STDOUT:   %specific_impl_fn.loc8_37.2: <specific function> = specific_impl_function %impl.elem0.loc8_37.2, @Copy.WithSelf.Op(%Copy.facet) [symbolic = %specific_impl_fn.loc8_37.2 (constants.%specific_impl_fn.7be)]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness: <witness> = lookup_impl_witness %ptr.loc6_20.1, @DestroyImpl [symbolic = %DestroyImpl.lookup_impl_witness (constants.%DestroyImpl.lookup_impl_witness.cf0)]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness: <witness> = lookup_impl_witness %ptr.loc6_20.1, @SubobjectDestroy [symbolic = %SubobjectDestroy.lookup_impl_witness (constants.%SubobjectDestroy.lookup_impl_witness.a14)]
// CHECK:STDOUT:   %Destroy.facet.loc8_3.3: %Destroy.type = facet_value %ptr.loc6_20.1, (%DestroyImpl.lookup_impl_witness, %SubobjectDestroy.lookup_impl_witness) [symbolic = %Destroy.facet.loc8_3.3 (constants.%Destroy.facet)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%p.param: @F.%ptr.loc6_20.1 (%ptr.0c9)) -> out %return.param: @F.%ptr.loc6_20.1 (%ptr.0c9) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %q.var: ref @F.%ptr.loc6_20.1 (%ptr.0c9) = var_storage %q.var_patt.loc8_3.1
// CHECK:STDOUT:     %p.ref: @F.%ptr.loc6_20.1 (%ptr.0c9) = name_ref p, %p
// CHECK:STDOUT:     %impl.elem0.loc8_37.1: @F.%.loc8_37 (%.e24) = impl_witness_access constants.%Copy.lookup_impl_witness.605, element0 [symbolic = %impl.elem0.loc8_37.2 (constants.%impl.elem0.954)]
// CHECK:STDOUT:     %bound_method.loc8_37.1: <bound method> = bound_method %p.ref, %impl.elem0.loc8_37.1
// CHECK:STDOUT:     %specific_impl_fn.loc8_37.1: <specific function> = specific_impl_function %impl.elem0.loc8_37.1, @Copy.WithSelf.Op(constants.%Copy.facet) [symbolic = %specific_impl_fn.loc8_37.2 (constants.%specific_impl_fn.7be)]
// CHECK:STDOUT:     %bound_method.loc8_37.2: <bound method> = bound_method %p.ref, %specific_impl_fn.loc8_37.1
// CHECK:STDOUT:     %Copy.WithSelf.Op.call.loc8: init @F.%ptr.loc6_20.1 (%ptr.0c9) = call %bound_method.loc8_37.2(%p.ref)
// CHECK:STDOUT:     assign %q.var, %Copy.WithSelf.Op.call.loc8
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc8_14:
// CHECK:STDOUT:     %true: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:     if %true br !if.expr.then else br !if.expr.else
// CHECK:STDOUT:
// CHECK:STDOUT:   !if.expr.then:
// CHECK:STDOUT:     %T.ref.loc8_24: %facet_type.f34 = name_ref T, %T.loc6_7.2 [symbolic = %T.loc6_7.1 (constants.%T.d68)]
// CHECK:STDOUT:     br !if.expr.result(%T.ref.loc8_24)
// CHECK:STDOUT:
// CHECK:STDOUT:   !if.expr.else:
// CHECK:STDOUT:     %T.ref.loc8_31: %facet_type.f34 = name_ref T, %T.loc6_7.2 [symbolic = %T.loc6_7.1 (constants.%T.d68)]
// CHECK:STDOUT:     br !if.expr.result(%T.ref.loc8_31)
// CHECK:STDOUT:
// CHECK:STDOUT:   !if.expr.result:
// CHECK:STDOUT:     %.loc8_11: %facet_type.f34 = block_arg !if.expr.result [symbolic = constants.%T.d68]
// CHECK:STDOUT:     %as_type: type = facet_access_type %.loc8_11 [symbolic = %T.as_type.loc6_20.1 (constants.%T.as_type.b24)]
// CHECK:STDOUT:     %.loc8_33: type = converted %.loc8_11, %as_type [symbolic = %T.as_type.loc6_20.1 (constants.%T.as_type.b24)]
// CHECK:STDOUT:     %ptr.loc8: type = ptr_type %.loc8_33 [symbolic = %ptr.loc6_20.1 (constants.%ptr.0c9)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc8_8:
// CHECK:STDOUT:     %q: ref @F.%ptr.loc6_20.1 (%ptr.0c9) = wrapper_binding q, %q.var
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %q.patt.loc8_8.1: @F.%pattern_type (%pattern_type.285) = ref_binding_pattern q [symbolic = %q.patt.loc8_8.2 (constants.%q.patt)]
// CHECK:STDOUT:       %q.var_patt.loc8_3.1: @F.%pattern_type (%pattern_type.285) = var_pattern %q.patt.loc8_8.1 [symbolic = %q.var_patt.loc8_3.2 (constants.%q.var_patt)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %Destroy.facet.loc8_3.1: %Destroy.type = facet_value constants.%ptr.0c9, (constants.%DestroyImpl.lookup_impl_witness.cf0, constants.%SubobjectDestroy.lookup_impl_witness.a14) [symbolic = %Destroy.facet.loc8_3.3 (constants.%Destroy.facet)]
// CHECK:STDOUT:     %.loc8_3.1: %Destroy.type = converted constants.%ptr.0c9, %Destroy.facet.loc8_3.1 [symbolic = %Destroy.facet.loc8_3.3 (constants.%Destroy.facet)]
// CHECK:STDOUT:     %Destroy.facet.loc8_3.2: %Destroy.type = facet_value constants.%ptr.0c9, (constants.%DestroyImpl.lookup_impl_witness.cf0, constants.%SubobjectDestroy.lookup_impl_witness.a14) [symbolic = %Destroy.facet.loc8_3.3 (constants.%Destroy.facet)]
// CHECK:STDOUT:     %.loc8_3.2: %Destroy.type = converted constants.%ptr.0c9, %Destroy.facet.loc8_3.2 [symbolic = %Destroy.facet.loc8_3.3 (constants.%Destroy.facet)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%q.var)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%T.d68) {
// CHECK:STDOUT:   %T.patt.loc6_7.2 => constants.%T.patt.839
// CHECK:STDOUT:   %T.loc6_7.1 => constants.%T.d68
// CHECK:STDOUT:   %T.as_type.loc6_20.1 => constants.%T.as_type.b24
// CHECK:STDOUT:   %ptr.loc6_20.1 => constants.%ptr.0c9
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.285
// CHECK:STDOUT:   %p.param_patt.loc6_17.2 => constants.%p.param_patt
// CHECK:STDOUT:   %p.patt.loc6_17.2 => constants.%p.patt
// CHECK:STDOUT:   %.loc6_27.1 => constants.%.573
// CHECK:STDOUT:   %return.param_patt.loc6_27.2 => constants.%return.param_patt.ac3
// CHECK:STDOUT:   %return.patt.loc6_23.2 => constants.%return.patt.591
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- symbolic.carbon = $symbolic
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %X.patt: %pattern_type.e48 = symbolic_binding_pattern X, 0 [symbolic]
// CHECK:STDOUT:   %X: type = symbolic_binding X, 0 [symbolic]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %J.type.1e9: type = facet_type <@J, @J(%X)> [symbolic]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op.type: type = fn_type @type.as.BitAndWith.impl.Op [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op: %type.as.BitAndWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op.bound: <bound method> = bound_method %J.type.1e9, %type.as.BitAndWith.impl.Op [symbolic]
// CHECK:STDOUT:   %facet_type.fa6: type = facet_type <@I & @J, @J(%X)> [symbolic]
// CHECK:STDOUT:   %pattern_type.9e7: type = pattern_type %facet_type.fa6 [symbolic]
// CHECK:STDOUT:   %U.patt.0c5: %pattern_type.9e7 = symbolic_binding_pattern U, 1 [symbolic]
// CHECK:STDOUT:   %U.133: %facet_type.fa6 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %ptr.e8f8f9.1: type = ptr_type %X [symbolic]
// CHECK:STDOUT:   %pattern_type.4f4b84.1: type = pattern_type %ptr.e8f8f9.1 [symbolic]
// CHECK:STDOUT:   %x.param_patt: %pattern_type.4f4b84.1 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %x.patt: %pattern_type.4f4b84.1 = wrapper_binding_pattern x, %x.param_patt [symbolic]
// CHECK:STDOUT:   %U.as_type.0c7: type = facet_access_type %U.133 [symbolic]
// CHECK:STDOUT:   %ptr.dea: type = ptr_type %U.as_type.0c7 [symbolic]
// CHECK:STDOUT:   %pattern_type.27e: type = pattern_type %ptr.dea [symbolic]
// CHECK:STDOUT:   %p.param_patt: %pattern_type.27e = value_param_pattern [symbolic]
// CHECK:STDOUT:   %p.patt: %pattern_type.27e = wrapper_binding_pattern p, %p.param_patt [symbolic]
// CHECK:STDOUT:   %.d8a: Core.Form = init_form %ptr.dea [symbolic]
// CHECK:STDOUT:   %return.param_patt.a23: %pattern_type.27e = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.809: %pattern_type.27e = return_slot_pattern %return.param_patt.a23, %ptr.dea [symbolic]
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete]
// CHECK:STDOUT:   %require_complete.2cf: <witness> = require_complete_type %facet_type.fa6 [symbolic]
// CHECK:STDOUT:   %q.patt: %pattern_type.27e = ref_binding_pattern q [symbolic]
// CHECK:STDOUT:   %q.var_patt: %pattern_type.27e = var_pattern %q.patt [symbolic]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.dc7: <witness> = lookup_impl_witness %ptr.dea, @Copy [symbolic]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %ptr.dea, (%Copy.lookup_impl_witness.dc7) [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.915: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [symbolic]
// CHECK:STDOUT:   %.44f: type = fn_type_with_self_type %Copy.WithSelf.Op.type.915, %Copy.facet [symbolic]
// CHECK:STDOUT:   %impl.elem0.461: %.44f = impl_witness_access %Copy.lookup_impl_witness.dc7, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.c34: <specific function> = specific_impl_function %impl.elem0.461, @Copy.WithSelf.Op(%Copy.facet) [symbolic]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.175: <witness> = lookup_impl_witness %ptr.dea, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.f75: <witness> = lookup_impl_witness %ptr.dea, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %Destroy.facet: %Destroy.type = facet_value %ptr.dea, (%DestroyImpl.lookup_impl_witness.175, %SubobjectDestroy.lookup_impl_witness.f75) [symbolic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @G(%X.loc6_7.2: type, %U.loc6_16.2: @G.%facet_type (%facet_type.fa6)) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %require_complete.loc8: <witness> = require_complete_type %facet_type [symbolic = %require_complete.loc8 (constants.%require_complete.2cf)]
// CHECK:STDOUT:   %q.patt.loc8_8.2: @G.%pattern_type.loc6_43 (%pattern_type.27e) = ref_binding_pattern q [symbolic = %q.patt.loc8_8.2 (constants.%q.patt)]
// CHECK:STDOUT:   %q.var_patt.loc8_3.2: @G.%pattern_type.loc6_43 (%pattern_type.27e) = var_pattern %q.patt.loc8_8.2 [symbolic = %q.var_patt.loc8_3.2 (constants.%q.var_patt)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness: <witness> = lookup_impl_witness %ptr.loc6_46.1, @Copy [symbolic = %Copy.lookup_impl_witness (constants.%Copy.lookup_impl_witness.dc7)]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %ptr.loc6_46.1, (%Copy.lookup_impl_witness) [symbolic = %Copy.facet (constants.%Copy.facet)]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [symbolic = %Copy.WithSelf.Op.type (constants.%Copy.WithSelf.Op.type.915)]
// CHECK:STDOUT:   %.loc8_37: type = fn_type_with_self_type %Copy.WithSelf.Op.type, %Copy.facet [symbolic = %.loc8_37 (constants.%.44f)]
// CHECK:STDOUT:   %impl.elem0.loc8_37.2: @G.%.loc8_37 (%.44f) = impl_witness_access %Copy.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc8_37.2 (constants.%impl.elem0.461)]
// CHECK:STDOUT:   %specific_impl_fn.loc8_37.2: <specific function> = specific_impl_function %impl.elem0.loc8_37.2, @Copy.WithSelf.Op(%Copy.facet) [symbolic = %specific_impl_fn.loc8_37.2 (constants.%specific_impl_fn.c34)]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness: <witness> = lookup_impl_witness %ptr.loc6_46.1, @DestroyImpl [symbolic = %DestroyImpl.lookup_impl_witness (constants.%DestroyImpl.lookup_impl_witness.175)]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness: <witness> = lookup_impl_witness %ptr.loc6_46.1, @SubobjectDestroy [symbolic = %SubobjectDestroy.lookup_impl_witness (constants.%SubobjectDestroy.lookup_impl_witness.f75)]
// CHECK:STDOUT:   %Destroy.facet.loc8_3.3: %Destroy.type = facet_value %ptr.loc6_46.1, (%DestroyImpl.lookup_impl_witness, %SubobjectDestroy.lookup_impl_witness) [symbolic = %Destroy.facet.loc8_3.3 (constants.%Destroy.facet)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: @G.%ptr.loc6_39.1 (%ptr.e8f8f9.1), %p.param: @G.%ptr.loc6_46.1 (%ptr.dea)) -> out %return.param: @G.%ptr.loc6_46.1 (%ptr.dea) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %q.var: ref @G.%ptr.loc6_46.1 (%ptr.dea) = var_storage %q.var_patt.loc8_3.1
// CHECK:STDOUT:     %p.ref: @G.%ptr.loc6_46.1 (%ptr.dea) = name_ref p, %p
// CHECK:STDOUT:     %impl.elem0.loc8_37.1: @G.%.loc8_37 (%.44f) = impl_witness_access constants.%Copy.lookup_impl_witness.dc7, element0 [symbolic = %impl.elem0.loc8_37.2 (constants.%impl.elem0.461)]
// CHECK:STDOUT:     %bound_method.loc8_37.1: <bound method> = bound_method %p.ref, %impl.elem0.loc8_37.1
// CHECK:STDOUT:     %specific_impl_fn.loc8_37.1: <specific function> = specific_impl_function %impl.elem0.loc8_37.1, @Copy.WithSelf.Op(constants.%Copy.facet) [symbolic = %specific_impl_fn.loc8_37.2 (constants.%specific_impl_fn.c34)]
// CHECK:STDOUT:     %bound_method.loc8_37.2: <bound method> = bound_method %p.ref, %specific_impl_fn.loc8_37.1
// CHECK:STDOUT:     %Copy.WithSelf.Op.call.loc8: init @G.%ptr.loc6_46.1 (%ptr.dea) = call %bound_method.loc8_37.2(%p.ref)
// CHECK:STDOUT:     assign %q.var, %Copy.WithSelf.Op.call.loc8
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc8_14:
// CHECK:STDOUT:     %true: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:     if %true br !if.expr.then else br !if.expr.else
// CHECK:STDOUT:
// CHECK:STDOUT:   !if.expr.then:
// CHECK:STDOUT:     %U.ref.loc8_24: @G.%facet_type (%facet_type.fa6) = name_ref U, %U.loc6_16.2 [symbolic = %U.loc6_16.1 (constants.%U.133)]
// CHECK:STDOUT:     br !if.expr.result(%U.ref.loc8_24)
// CHECK:STDOUT:
// CHECK:STDOUT:   !if.expr.else:
// CHECK:STDOUT:     %U.ref.loc8_31: @G.%facet_type (%facet_type.fa6) = name_ref U, %U.loc6_16.2 [symbolic = %U.loc6_16.1 (constants.%U.133)]
// CHECK:STDOUT:     br !if.expr.result(%U.ref.loc8_31)
// CHECK:STDOUT:
// CHECK:STDOUT:   !if.expr.result:
// CHECK:STDOUT:     %.loc8_11: @G.%facet_type (%facet_type.fa6) = block_arg !if.expr.result [symbolic = constants.%U.133]
// CHECK:STDOUT:     %as_type: type = facet_access_type %.loc8_11 [symbolic = %U.as_type.loc6_46.1 (constants.%U.as_type.0c7)]
// CHECK:STDOUT:     %.loc8_33: type = converted %.loc8_11, %as_type [symbolic = %U.as_type.loc6_46.1 (constants.%U.as_type.0c7)]
// CHECK:STDOUT:     %ptr.loc8: type = ptr_type %.loc8_33 [symbolic = %ptr.loc6_46.1 (constants.%ptr.dea)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc8_8:
// CHECK:STDOUT:     %q: ref @G.%ptr.loc6_46.1 (%ptr.dea) = wrapper_binding q, %q.var
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %q.patt.loc8_8.1: @G.%pattern_type.loc6_43 (%pattern_type.27e) = ref_binding_pattern q [symbolic = %q.patt.loc8_8.2 (constants.%q.patt)]
// CHECK:STDOUT:       %q.var_patt.loc8_3.1: @G.%pattern_type.loc6_43 (%pattern_type.27e) = var_pattern %q.patt.loc8_8.1 [symbolic = %q.var_patt.loc8_3.2 (constants.%q.var_patt)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %Destroy.facet.loc8_3.1: %Destroy.type = facet_value constants.%ptr.dea, (constants.%DestroyImpl.lookup_impl_witness.175, constants.%SubobjectDestroy.lookup_impl_witness.f75) [symbolic = %Destroy.facet.loc8_3.3 (constants.%Destroy.facet)]
// CHECK:STDOUT:     %.loc8_3.1: %Destroy.type = converted constants.%ptr.dea, %Destroy.facet.loc8_3.1 [symbolic = %Destroy.facet.loc8_3.3 (constants.%Destroy.facet)]
// CHECK:STDOUT:     %Destroy.facet.loc8_3.2: %Destroy.type = facet_value constants.%ptr.dea, (constants.%DestroyImpl.lookup_impl_witness.175, constants.%SubobjectDestroy.lookup_impl_witness.f75) [symbolic = %Destroy.facet.loc8_3.3 (constants.%Destroy.facet)]
// CHECK:STDOUT:     %.loc8_3.2: %Destroy.type = converted constants.%ptr.dea, %Destroy.facet.loc8_3.2 [symbolic = %Destroy.facet.loc8_3.3 (constants.%Destroy.facet)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%q.var)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @G(constants.%X, constants.%U.133) {
// CHECK:STDOUT:   %X.patt.loc6_7.2 => constants.%X.patt
// CHECK:STDOUT:   %X.loc6_7.1 => constants.%X
// CHECK:STDOUT:   %J.type.loc6_21.1 => constants.%J.type.1e9
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op.bound => constants.%type.as.BitAndWith.impl.Op.bound
// CHECK:STDOUT:   %facet_type => constants.%facet_type.fa6
// CHECK:STDOUT:   %pattern_type.loc6_16 => constants.%pattern_type.9e7
// CHECK:STDOUT:   %U.patt.loc6_16.2 => constants.%U.patt.0c5
// CHECK:STDOUT:   %U.loc6_16.1 => constants.%U.133
// CHECK:STDOUT:   %ptr.loc6_39.1 => constants.%ptr.e8f8f9.1
// CHECK:STDOUT:   %pattern_type.loc6_36 => constants.%pattern_type.4f4b84.1
// CHECK:STDOUT:   %x.param_patt.loc6_36.2 => constants.%x.param_patt
// CHECK:STDOUT:   %x.patt.loc6_36.2 => constants.%x.patt
// CHECK:STDOUT:   %U.as_type.loc6_46.1 => constants.%U.as_type.0c7
// CHECK:STDOUT:   %ptr.loc6_46.1 => constants.%ptr.dea
// CHECK:STDOUT:   %pattern_type.loc6_43 => constants.%pattern_type.27e
// CHECK:STDOUT:   %p.param_patt.loc6_43.2 => constants.%p.param_patt
// CHECK:STDOUT:   %p.patt.loc6_43.2 => constants.%p.patt
// CHECK:STDOUT:   %.loc6_53.1 => constants.%.d8a
// CHECK:STDOUT:   %return.param_patt.loc6_53.2 => constants.%return.param_patt.a23
// CHECK:STDOUT:   %return.patt.loc6_49.2 => constants.%return.patt.809
// CHECK:STDOUT: }
// CHECK:STDOUT:
