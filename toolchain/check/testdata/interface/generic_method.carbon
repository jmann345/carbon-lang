// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/convert.carbon
// TODO: Add ranges and switch to "--dump-sem-ir-ranges=only".
// EXTRA-ARGS: --dump-sem-ir-ranges=if-present
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interface/generic_method.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interface/generic_method.carbon

// --- generic_method_fewer_params.carbon

library "[[@TEST_NAME]]";

// T has index 0, Self has index 1, U has index 2.
interface A(T: type) {
  fn F(generic U: type, u: U*) -> (T, Self, U*);
}

class X {}
class Y {}
class Z {}

impl Y as A(X) {
  // Here, U has index 0. The specific used for A.F needs to renumber its U from
  // index 2 to index 0.
  fn F(generic U: type, u: U*) -> (X, Y, U*) {
    return ({}, {}, u);
  }
}

fn Call() {
  var u: Z;
  (Y as A(X)).F(Z, &u);
}

fn CallGeneric(generic T: A(X) & Core.Destroy) {
  var u: Z;
  T.F(Z, &u);
}

fn CallIndirect() {
  CallGeneric(Y);
}

// --- generic_method_more_params.carbon

library "[[@TEST_NAME]]";

// T has index 0, Self has index 1, U has index 2.
interface A(T: type) {
  fn F(generic U: type, u: U) -> (T, Self, U);
}

class X {}
class Y1 {}
class Y2 {}
class Z {}

impl forall [V1: type, V2: type, W: type] (V1, V2) as A(W) {
  // Here, U has index 3. The specific used for A.F needs to renumber its U from
  // index 2 to index 3.
  fn F(generic U: type, u: U) -> (W, (V1, V2), U) {
    return F(U, u);
  }
}

fn Call() {
  // TODO: The `as type` here should not be necessary.
  (((Y1, Y2) as type) as A(X)).F(Z, {});
}

fn CallGeneric(generic T: A(X) & Core.Destroy) {
  T.F(Z, {});
}

fn CallIndirect() {
  // TODO: The `as type` here should not be necessary.
  CallGeneric((Y1, Y2) as type);
}


// CHECK:STDOUT: --- generic_method_fewer_params.carbon = $generic_method_fewer_params
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.f66: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %A.type.55a: type = generic_interface_type @A [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %A.generic: %A.type.55a = struct_value () [concrete]
// CHECK:STDOUT:   %A.type.ef8: type = facet_type <@A, @A(%T.d9f)> [symbolic]
// CHECK:STDOUT:   %Self.934: %A.type.ef8 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %U.patt.d13: %pattern_type.e48 = symbolic_binding_pattern U, 2 [symbolic]
// CHECK:STDOUT:   %U.63a: type = symbolic_binding U, 2 [symbolic]
// CHECK:STDOUT:   %ptr.e49: type = ptr_type %U.63a [symbolic]
// CHECK:STDOUT:   %pattern_type.854: type = pattern_type %ptr.e49 [symbolic]
// CHECK:STDOUT:   %u.param_patt.d1b: %pattern_type.854 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %u.patt.3e9: %pattern_type.854 = wrapper_binding_pattern u, %u.param_patt.d1b [symbolic]
// CHECK:STDOUT:   %tuple.type.0a2: type = tuple_type (type, %A.type.ef8, type) [symbolic]
// CHECK:STDOUT:   %tuple.949: %tuple.type.0a2 = tuple_value (%T.d9f, %Self.934, %ptr.e49) [symbolic]
// CHECK:STDOUT:   %Self.as_type.c02: type = facet_access_type %Self.934 [symbolic]
// CHECK:STDOUT:   %tuple.type.6e1: type = tuple_type (%T.d9f, %Self.as_type.c02, %ptr.e49) [symbolic]
// CHECK:STDOUT:   %.f15: Core.Form = init_form %tuple.type.6e1 [symbolic]
// CHECK:STDOUT:   %pattern_type.b57: type = pattern_type %tuple.type.6e1 [symbolic]
// CHECK:STDOUT:   %return.param_patt.805: %pattern_type.b57 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.d78: %pattern_type.b57 = return_slot_pattern %return.param_patt.805, %tuple.type.6e1 [symbolic]
// CHECK:STDOUT:   %A.WithSelf.F.type.c7e: type = fn_type @A.WithSelf.F, @A.WithSelf(%T.d9f, %Self.934) [symbolic]
// CHECK:STDOUT:   %A.WithSelf.F.ed8: %A.WithSelf.F.type.c7e = struct_value () [symbolic]
// CHECK:STDOUT:   %A.assoc_type.493: type = assoc_entity_type @A, @A(%T.d9f) [symbolic]
// CHECK:STDOUT:   %assoc0.408: %A.assoc_type.493 = assoc_entity element0, @A.WithSelf.%A.WithSelf.F.decl [symbolic]
// CHECK:STDOUT:   %X: type = class_type @X [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type.357: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %Y: type = class_type @Y [concrete]
// CHECK:STDOUT:   %Z: type = class_type @Z [concrete]
// CHECK:STDOUT:   %A.type.e9b: type = facet_type <@A, @A(%X)> [concrete]
// CHECK:STDOUT:   %.276: <witness> = impl_self_witness %Y, @A, @A(%X) [symbolic_self]
// CHECK:STDOUT:   %A.impl_witness: <witness> = impl_witness @Y.as.A.impl.%A.impl_witness_table [concrete]
// CHECK:STDOUT:   %Self.33e: %A.type.e9b = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %A.WithSelf.F.type.7c0: type = fn_type @A.WithSelf.F, @A.WithSelf(%X, %Self.934) [symbolic]
// CHECK:STDOUT:   %A.WithSelf.F.ca9: %A.WithSelf.F.type.7c0 = struct_value () [symbolic]
// CHECK:STDOUT:   %A.assoc_type.7e3: type = assoc_entity_type @A, @A(%X) [concrete]
// CHECK:STDOUT:   %assoc0.740: %A.assoc_type.7e3 = assoc_entity element0, @A.WithSelf.%A.WithSelf.F.decl [concrete]
// CHECK:STDOUT:   %U.patt.f66: %pattern_type.e48 = symbolic_binding_pattern U, 0 [symbolic]
// CHECK:STDOUT:   %U.d9f: type = symbolic_binding U, 0 [symbolic]
// CHECK:STDOUT:   %ptr.4f0b5c.1: type = ptr_type %U.d9f [symbolic]
// CHECK:STDOUT:   %pattern_type.a603a0.1: type = pattern_type %ptr.4f0b5c.1 [symbolic]
// CHECK:STDOUT:   %u.param_patt.fe9: %pattern_type.a603a0.1 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %u.patt.576: %pattern_type.a603a0.1 = wrapper_binding_pattern u, %u.param_patt.fe9 [symbolic]
// CHECK:STDOUT:   %tuple.type.48d: type = tuple_type (type, type, type) [concrete]
// CHECK:STDOUT:   %tuple.fb0: %tuple.type.48d = tuple_value (%X, %Y, %ptr.4f0b5c.1) [symbolic]
// CHECK:STDOUT:   %tuple.type.4cb: type = tuple_type (%X, %Y, %ptr.4f0b5c.1) [symbolic]
// CHECK:STDOUT:   %.57a: Core.Form = init_form %tuple.type.4cb [symbolic]
// CHECK:STDOUT:   %pattern_type.e7e: type = pattern_type %tuple.type.4cb [symbolic]
// CHECK:STDOUT:   %return.param_patt.e1e: %pattern_type.e7e = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.fcd: %pattern_type.e7e = return_slot_pattern %return.param_patt.e1e, %tuple.type.4cb [symbolic]
// CHECK:STDOUT:   %Y.as.A.impl.F.type: type = fn_type @Y.as.A.impl.F [concrete]
// CHECK:STDOUT:   %Y.as.A.impl.F: %Y.as.A.impl.F.type = struct_value () [concrete]
// CHECK:STDOUT:   %A.facet.918: %A.type.e9b = facet_value %Y, (%A.impl_witness) [concrete]
// CHECK:STDOUT:   %A.WithSelf.F.type.50c: type = fn_type @A.WithSelf.F, @A.WithSelf(%X, %A.facet.918) [concrete]
// CHECK:STDOUT:   %A.WithSelf.F.0e1: %A.WithSelf.F.type.50c = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.c5f: type = tuple_type (type, %A.type.e9b, type) [concrete]
// CHECK:STDOUT:   %tuple.dad: %tuple.type.c5f = tuple_value (%X, %A.facet.918, %ptr.4f0b5c.1) [symbolic]
// CHECK:STDOUT:   %require_complete.482d3f.1: <witness> = require_complete_type %ptr.4f0b5c.1 [symbolic]
// CHECK:STDOUT:   %require_complete.193: <witness> = require_complete_type %tuple.type.4cb [symbolic]
// CHECK:STDOUT:   %empty_struct: %empty_struct_type = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.f88: type = tuple_type (%empty_struct_type, %empty_struct_type, %ptr.4f0b5c.1) [symbolic]
// CHECK:STDOUT:   %X.val: %X = struct_value () [concrete]
// CHECK:STDOUT:   %Y.val: %Y = struct_value () [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.type.656: type = fn_type @ptr.as.Copy.impl.Op, @ptr.as.Copy.impl(%T.d9f) [symbolic]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.d16: %ptr.as.Copy.impl.Op.type.656 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.959: <witness> = lookup_impl_witness %ptr.4f0b5c.1, @Copy [symbolic]
// CHECK:STDOUT:   %Copy.facet.1dc: %Copy.type = facet_value %ptr.4f0b5c.1, (%Copy.lookup_impl_witness.959) [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.810: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.1dc) [symbolic]
// CHECK:STDOUT:   %.ab9: type = fn_type_with_self_type %Copy.WithSelf.Op.type.810, %Copy.facet.1dc [symbolic]
// CHECK:STDOUT:   %impl.elem0.2d4: %.ab9 = impl_witness_access %Copy.lookup_impl_witness.959, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.e53: <specific function> = specific_impl_function %impl.elem0.2d4, @Copy.WithSelf.Op(%Copy.facet.1dc) [symbolic]
// CHECK:STDOUT:   %Call.type: type = fn_type @Call [concrete]
// CHECK:STDOUT:   %Call: %Call.type = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.34e: type = pattern_type %Z [concrete]
// CHECK:STDOUT:   %u.patt.352: %pattern_type.34e = ref_binding_pattern u [concrete]
// CHECK:STDOUT:   %u.var_patt: %pattern_type.34e = var_pattern %u.patt.352 [concrete]
// CHECK:STDOUT:   %DefaultOrUnformed.type: type = facet_type <@DefaultOrUnformed> [concrete]
// CHECK:STDOUT:   %T.as.DefaultOrUnformed.impl.Op.type.dc0: type = fn_type @T.as.DefaultOrUnformed.impl.Op, @T.as.DefaultOrUnformed.impl(%T.d9f) [symbolic]
// CHECK:STDOUT:   %T.as.DefaultOrUnformed.impl.Op.98f: %T.as.DefaultOrUnformed.impl.Op.type.dc0 = struct_value () [symbolic]
// CHECK:STDOUT:   %DefaultOrUnformed.impl_witness.316: <witness> = impl_witness imports.%DefaultOrUnformed.impl_witness_table.dff, @T.as.DefaultOrUnformed.impl(%Z) [concrete]
// CHECK:STDOUT:   %DefaultOrUnformed.facet: %DefaultOrUnformed.type = facet_value %Z, (%DefaultOrUnformed.impl_witness.316) [concrete]
// CHECK:STDOUT:   %T.as.DefaultOrUnformed.impl.Op.type.3b3: type = fn_type @T.as.DefaultOrUnformed.impl.Op, @T.as.DefaultOrUnformed.impl(%Z) [concrete]
// CHECK:STDOUT:   %T.as.DefaultOrUnformed.impl.Op.3d5: %T.as.DefaultOrUnformed.impl.Op.type.3b3 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as.DefaultOrUnformed.impl.Op.specific_fn: <specific function> = specific_function %T.as.DefaultOrUnformed.impl.Op.3d5, @T.as.DefaultOrUnformed.impl.Op(%Z) [concrete]
// CHECK:STDOUT:   %.3ec: type = fn_type_with_self_type %A.WithSelf.F.type.50c, %A.facet.918 [concrete]
// CHECK:STDOUT:   %ptr.415: type = ptr_type %Z [concrete]
// CHECK:STDOUT:   %pattern_type.b4b: type = pattern_type %ptr.415 [concrete]
// CHECK:STDOUT:   %u.param_patt.5c1: %pattern_type.b4b = value_param_pattern [concrete]
// CHECK:STDOUT:   %u.patt.d7f: %pattern_type.b4b = wrapper_binding_pattern u, %u.param_patt.5c1 [concrete]
// CHECK:STDOUT:   %tuple.272: %tuple.type.48d = tuple_value (%X, %Y, %ptr.415) [concrete]
// CHECK:STDOUT:   %tuple.type.2cd: type = tuple_type (%X, %Y, %ptr.415) [concrete]
// CHECK:STDOUT:   %.5bc: Core.Form = init_form %tuple.type.2cd [concrete]
// CHECK:STDOUT:   %pattern_type.b33: type = pattern_type %tuple.type.2cd [concrete]
// CHECK:STDOUT:   %return.param_patt.75d: %pattern_type.b33 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.8bb: %pattern_type.b33 = return_slot_pattern %return.param_patt.75d, %tuple.type.2cd [concrete]
// CHECK:STDOUT:   %Y.as.A.impl.F.specific_fn: <specific function> = specific_function %Y.as.A.impl.F, @Y.as.A.impl.F(%Z) [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc23_22.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.3: %SubobjectDestroy.WithSelf.Op.type.2cb159.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.96d: %SubobjectDestroy.type = facet_value %Y, (%custom_witness.d60edf.3) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.406: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.96d) [concrete]
// CHECK:STDOUT:   %complete_type.458: <witness> = complete_type_witness %ptr.415 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.5: type = fn_type @SubobjectDestroy.WithSelf.Op.loc23_22.5 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.5: %SubobjectDestroy.WithSelf.Op.type.2cb159.5 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.5: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.5), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.653: %SubobjectDestroy.type = facet_value %tuple.type.2cd, (%custom_witness.d60edf.5) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.641: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.653) [concrete]
// CHECK:STDOUT:   %complete_type.dec: <witness> = complete_type_witness %tuple.type.2cd [concrete]
// CHECK:STDOUT:   %BitAndWith.type.a06: type = generic_interface_type @BitAndWith [concrete]
// CHECK:STDOUT:   %BitAndWith.generic: %BitAndWith.type.a06 = struct_value () [concrete]
// CHECK:STDOUT:   %BitAndWith.type.968: type = facet_type <@BitAndWith, @BitAndWith(type)> [concrete]
// CHECK:STDOUT:   %BitAndWith.impl_witness: <witness> = impl_witness imports.%BitAndWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %BitAndWith.facet: %BitAndWith.type.968 = facet_value type, (%BitAndWith.impl_witness) [concrete]
// CHECK:STDOUT:   %BitAndWith.WithSelf.Op.type.cc7: type = fn_type @BitAndWith.WithSelf.Op, @BitAndWith.WithSelf(type, %BitAndWith.facet) [concrete]
// CHECK:STDOUT:   %.b2b: type = fn_type_with_self_type %BitAndWith.WithSelf.Op.type.cc7, %BitAndWith.facet [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op.type: type = fn_type @type.as.BitAndWith.impl.Op [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op: %type.as.BitAndWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op.bound: <bound method> = bound_method %A.type.e9b, %type.as.BitAndWith.impl.Op [concrete]
// CHECK:STDOUT:   %facet_type.93e: type = facet_type <@A, @A(%X) & @Destroy> [concrete]
// CHECK:STDOUT:   %pattern_type.0de: type = pattern_type %facet_type.93e [concrete]
// CHECK:STDOUT:   %T.patt.bb2: %pattern_type.0de = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.93e: %facet_type.93e = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %CallGeneric.type: type = fn_type @CallGeneric [concrete]
// CHECK:STDOUT:   %CallGeneric: %CallGeneric.type = struct_value () [concrete]
// CHECK:STDOUT:   %A.WithSelf.F.type.16e: type = fn_type @A.WithSelf.F, @A.WithSelf(%X, %T.93e) [symbolic]
// CHECK:STDOUT:   %A.WithSelf.F.a4d: %A.WithSelf.F.type.16e = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.802: type = facet_access_type %T.93e [symbolic]
// CHECK:STDOUT:   %A.lookup_impl_witness: <witness> = lookup_impl_witness %T.93e, @A, @A(%X) [symbolic]
// CHECK:STDOUT:   %A.facet.76d: %A.type.e9b = facet_value %T.as_type.802, (%A.lookup_impl_witness) [symbolic]
// CHECK:STDOUT:   %A.WithSelf.F.type.251: type = fn_type @A.WithSelf.F, @A.WithSelf(%X, %A.facet.76d) [symbolic]
// CHECK:STDOUT:   %A.WithSelf.F.276: %A.WithSelf.F.type.251 = struct_value () [symbolic]
// CHECK:STDOUT:   %.f69: type = fn_type_with_self_type %A.WithSelf.F.type.251, %A.facet.76d [symbolic]
// CHECK:STDOUT:   %impl.elem0.ca8: %.f69 = impl_witness_access %A.lookup_impl_witness, element0 [symbolic]
// CHECK:STDOUT:   %tuple.bc7: %tuple.type.c5f = tuple_value (%X, %A.facet.76d, %ptr.415) [symbolic]
// CHECK:STDOUT:   %tuple.type.fb9: type = tuple_type (%X, %T.as_type.802, %ptr.415) [symbolic]
// CHECK:STDOUT:   %.6d0: Core.Form = init_form %tuple.type.fb9 [symbolic]
// CHECK:STDOUT:   %pattern_type.31b: type = pattern_type %tuple.type.fb9 [symbolic]
// CHECK:STDOUT:   %return.param_patt.4c3: %pattern_type.31b = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.a3b: %pattern_type.31b = return_slot_pattern %return.param_patt.4c3, %tuple.type.fb9 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.04f: <specific function> = specific_impl_function %impl.elem0.ca8, @A.WithSelf.F(%X, %A.facet.76d, %Z) [symbolic]
// CHECK:STDOUT:   %require_complete.b9a: <witness> = require_complete_type %tuple.type.fb9 [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.491: <witness> = lookup_impl_witness %tuple.type.fb9, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.2cc: <witness> = lookup_impl_witness %tuple.type.fb9, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.ca5: %Destroy.type = facet_value %tuple.type.fb9, (%SubobjectDestroy.lookup_impl_witness.491, %DestroyImpl.lookup_impl_witness.2cc) [symbolic]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.cf4: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.ca5) [symbolic]
// CHECK:STDOUT:   %CallIndirect.type: type = fn_type @CallIndirect [concrete]
// CHECK:STDOUT:   %CallIndirect: %CallIndirect.type = struct_value () [concrete]
// CHECK:STDOUT:   %facet_value: %facet_type.93e = facet_value %Y, (%A.impl_witness, %custom_witness.d60edf.3, %DestroyImpl.impl_witness.406) [concrete]
// CHECK:STDOUT:   %CallGeneric.specific_fn: <specific function> = specific_function %CallGeneric, @CallGeneric(%facet_value) [concrete]
// CHECK:STDOUT:   %tuple.type.2c5: type = tuple_type (%empty_struct_type, %empty_struct_type, %ptr.415) [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.745: <witness> = impl_witness imports.%Copy.impl_witness_table.661, @ptr.as.Copy.impl(%Z) [concrete]
// CHECK:STDOUT:   %Copy.facet.674: %Copy.type = facet_value %ptr.415, (%Copy.impl_witness.745) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.fb6: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.674) [concrete]
// CHECK:STDOUT:   %.d23: type = fn_type_with_self_type %Copy.WithSelf.Op.type.fb6, %Copy.facet.674 [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.type.662: type = fn_type @ptr.as.Copy.impl.Op, @ptr.as.Copy.impl(%Z) [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.59d: %ptr.as.Copy.impl.Op.type.662 = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %ptr.as.Copy.impl.Op.59d, @ptr.as.Copy.impl.Op(%Z) [concrete]
// CHECK:STDOUT:   %tuple.8e9: %tuple.type.c5f = tuple_value (%X, %A.facet.918, %ptr.415) [concrete]
// CHECK:STDOUT:   %Destroy.facet.8e4: %Destroy.type = facet_value %tuple.type.2cd, (%custom_witness.d60edf.5, %DestroyImpl.impl_witness.641) [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.6ed: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.8e4) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Copy = %Core.Copy
// CHECK:STDOUT:     .DefaultOrUnformed = %Core.DefaultOrUnformed
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .Destroy = %Core.Destroy
// CHECK:STDOUT:     .BitAndWith = %Core.BitAndWith
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Copy: type = import_ref Core//prelude/parts/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.import_ref.e21: @ptr.as.Copy.impl.%ptr.as.Copy.impl.Op.type (%ptr.as.Copy.impl.Op.type.656) = import_ref Core//prelude/parts/copy, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.Copy.impl.%ptr.as.Copy.impl.Op (constants.%ptr.as.Copy.impl.Op.d16)]
// CHECK:STDOUT:   %Copy.impl_witness_table.661 = impl_witness_table (%Core.import_ref.e21), @ptr.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.DefaultOrUnformed: type = import_ref Core//prelude/parts/default, DefaultOrUnformed, loaded [concrete = constants.%DefaultOrUnformed.type]
// CHECK:STDOUT:   %Core.import_ref.66f: @T.as.DefaultOrUnformed.impl.%T.as.DefaultOrUnformed.impl.Op.type (%T.as.DefaultOrUnformed.impl.Op.type.dc0) = import_ref Core//prelude/parts/default, loc{{\d+_\d+}}, loaded [symbolic = @T.as.DefaultOrUnformed.impl.%T.as.DefaultOrUnformed.impl.Op (constants.%T.as.DefaultOrUnformed.impl.Op.98f)]
// CHECK:STDOUT:   %DefaultOrUnformed.impl_witness_table.dff = impl_witness_table (%Core.import_ref.66f), @T.as.DefaultOrUnformed.impl [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/parts/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/parts/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.25a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.25a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.Destroy: type = import_ref Core//prelude/parts/destroy, Destroy, loaded [concrete = constants.%Destroy.type]
// CHECK:STDOUT:   %Core.BitAndWith: %BitAndWith.type.a06 = import_ref Core//prelude/parts/as, BitAndWith, loaded [concrete = constants.%BitAndWith.generic]
// CHECK:STDOUT:   %Core.import_ref.ed7: %type.as.BitAndWith.impl.Op.type = import_ref Core//prelude/parts/as, loc{{\d+_\d+}}, loaded [concrete = constants.%type.as.BitAndWith.impl.Op]
// CHECK:STDOUT:   %BitAndWith.impl_witness_table = impl_witness_table (%Core.import_ref.ed7), @type.as.BitAndWith.impl [concrete]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/parts/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   package: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .Core = imports.%Core
// CHECK:STDOUT:     .A = %A.decl
// CHECK:STDOUT:     .X = %X.decl
// CHECK:STDOUT:     .Y = %Y.decl
// CHECK:STDOUT:     .Z = %Z.decl
// CHECK:STDOUT:     .Call = %Call.decl
// CHECK:STDOUT:     .CallGeneric = %CallGeneric.decl
// CHECK:STDOUT:     .CallIndirect = %CallIndirect.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import = import Core
// CHECK:STDOUT:   %A.decl: %A.type.55a = interface_decl @A [concrete = constants.%A.generic] {
// CHECK:STDOUT:     %T.patt.loc5_14.1: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc5_14.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc5_16.1: type = splice_block %.loc5_16.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc5_16.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc5_14.2: type = symbolic_binding T, 0 [symbolic = %T.loc5_14.1 (constants.%T.d9f)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %X.decl: type = class_decl @X [concrete = constants.%X] {} {}
// CHECK:STDOUT:   %Y.decl: type = class_decl @Y [concrete = constants.%Y] {} {}
// CHECK:STDOUT:   %Z.decl: type = class_decl @Z [concrete = constants.%Z] {} {}
// CHECK:STDOUT:   impl_decl @Y.as.A.impl [concrete] {} {
// CHECK:STDOUT:     %Y.ref: type = name_ref Y, file.%Y.decl [concrete = constants.%Y]
// CHECK:STDOUT:     %A.ref: %A.type.55a = name_ref A, file.%A.decl [concrete = constants.%A.generic]
// CHECK:STDOUT:     %X.ref: type = name_ref X, file.%X.decl [concrete = constants.%X]
// CHECK:STDOUT:     %A.type: type = facet_type <@A, @A(constants.%X)> [concrete = constants.%A.type.e9b]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc13: <witness> = impl_self_witness @Y.as.A.impl.%Y.ref, @A, @A(constants.%X) [symbolic_self = constants.%.276]
// CHECK:STDOUT:   %Call.decl: %Call.type = fn_decl @Call [concrete = constants.%Call] {} {}
// CHECK:STDOUT:   %CallGeneric.decl: %CallGeneric.type = fn_decl @CallGeneric [concrete = constants.%CallGeneric] {
// CHECK:STDOUT:     %T.patt.loc26_25.1: %pattern_type.0de = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc26_25.2 (constants.%T.patt.bb2)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc26_32.1: type = splice_block %.loc26_32.3 [concrete = constants.%facet_type.93e] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %A.ref: %A.type.55a = name_ref A, file.%A.decl [concrete = constants.%A.generic]
// CHECK:STDOUT:       %X.ref: type = name_ref X, file.%X.decl [concrete = constants.%X]
// CHECK:STDOUT:       %A.type: type = facet_type <@A, @A(constants.%X)> [concrete = constants.%A.type.e9b]
// CHECK:STDOUT:       %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Destroy.ref: type = name_ref Destroy, imports.%Core.Destroy [concrete = constants.%Destroy.type]
// CHECK:STDOUT:       %impl.elem0.loc26: %.b2b = impl_witness_access constants.%BitAndWith.impl_witness, element0 [concrete = constants.%type.as.BitAndWith.impl.Op]
// CHECK:STDOUT:       %bound_method: <bound method> = bound_method %A.type, %impl.elem0.loc26 [concrete = constants.%type.as.BitAndWith.impl.Op.bound]
// CHECK:STDOUT:       %type.as.BitAndWith.impl.Op.call: init type = call %bound_method(%A.type, %Destroy.ref) [concrete = constants.%facet_type.93e]
// CHECK:STDOUT:       %.loc26_32.2: type = value_of_initializer %type.as.BitAndWith.impl.Op.call [concrete = constants.%facet_type.93e]
// CHECK:STDOUT:       %.loc26_32.3: type = converted %type.as.BitAndWith.impl.Op.call, %.loc26_32.2 [concrete = constants.%facet_type.93e]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc26_25.2: %facet_type.93e = symbolic_binding T, 0 [symbolic = %T.loc26_25.1 (constants.%T.93e)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %CallIndirect.decl: %CallIndirect.type = fn_decl @CallIndirect [concrete = constants.%CallIndirect] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic interface @A(%T.loc5_14.2: type) {
// CHECK:STDOUT:   %T.patt.loc5_14.2: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc5_14.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:   %T.loc5_14.1: type = symbolic_binding T, 0 [symbolic = %T.loc5_14.1 (constants.%T.d9f)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %A.type: type = facet_type <@A, @A(%T.loc5_14.1)> [symbolic = %A.type (constants.%A.type.ef8)]
// CHECK:STDOUT:   %Self.loc5_22.2: @A.%A.type (%A.type.ef8) = symbolic_binding Self, 1 [symbolic = %Self.loc5_22.2 (constants.%Self.934)]
// CHECK:STDOUT:
// CHECK:STDOUT:   interface {
// CHECK:STDOUT:     %Self.loc5_22.1: @A.%A.type (%A.type.ef8) = symbolic_binding Self, 1 [symbolic = %Self.loc5_22.2 (constants.%Self.934)]
// CHECK:STDOUT:     %A.WithSelf.decl = interface_with_self_decl @A [concrete]
// CHECK:STDOUT:
// CHECK:STDOUT:   !with Self:
// CHECK:STDOUT:     %A.WithSelf.F.decl: @A.WithSelf.%A.WithSelf.F.type (%A.WithSelf.F.type.c7e) = fn_decl @A.WithSelf.F [symbolic = @A.WithSelf.%A.WithSelf.F (constants.%A.WithSelf.F.ed8)] {
// CHECK:STDOUT:       %U.patt.loc6_17.1: %pattern_type.e48 = symbolic_binding_pattern U, 2 [symbolic = %U.patt.loc6_17.2 (constants.%U.patt.d13)]
// CHECK:STDOUT:       %u.param_patt.loc6_26.1: @A.WithSelf.F.%pattern_type.loc6_26 (%pattern_type.854) = value_param_pattern [symbolic = %u.param_patt.loc6_26.2 (constants.%u.param_patt.d1b)]
// CHECK:STDOUT:       %u.patt.loc6_26.1: @A.WithSelf.F.%pattern_type.loc6_26 (%pattern_type.854) = wrapper_binding_pattern u, %u.param_patt.loc6_26.1 [symbolic = %u.patt.loc6_26.2 (constants.%u.patt.3e9)]
// CHECK:STDOUT:       %return.param_patt.loc6_47.1: @A.WithSelf.F.%pattern_type.loc6_47 (%pattern_type.b57) = out_param_pattern [symbolic = %return.param_patt.loc6_47.2 (constants.%return.param_patt.805)]
// CHECK:STDOUT:       %return.patt.loc6_32.1: @A.WithSelf.F.%pattern_type.loc6_47 (%pattern_type.b57) = return_slot_pattern %return.param_patt.loc6_47.1, %.loc6_47.4 [symbolic = %return.patt.loc6_32.2 (constants.%return.patt.d78)]
// CHECK:STDOUT:     } {
// CHECK:STDOUT:       %.loc6_36: type = specific_constant @A.%T.loc5_14.2, @A(constants.%T.d9f) [symbolic = %T (constants.%T.d9f)]
// CHECK:STDOUT:       %T.ref: type = name_ref T, %.loc6_36 [symbolic = %T (constants.%T.d9f)]
// CHECK:STDOUT:       %.loc6_39: @A.WithSelf.F.%A.type (%A.type.ef8) = specific_constant @A.%Self.loc5_22.1, @A(constants.%T.d9f) [symbolic = %Self (constants.%Self.934)]
// CHECK:STDOUT:       %Self.ref: @A.WithSelf.F.%A.type (%A.type.ef8) = name_ref Self, %.loc6_39 [symbolic = %Self (constants.%Self.934)]
// CHECK:STDOUT:       %U.ref.loc6_45: type = name_ref U, %U.loc6_17.2 [symbolic = %U.loc6_17.1 (constants.%U.63a)]
// CHECK:STDOUT:       %ptr.loc6_46: type = ptr_type %U.ref.loc6_45 [symbolic = %ptr.loc6_29.1 (constants.%ptr.e49)]
// CHECK:STDOUT:       %.loc6_47.2: @A.WithSelf.F.%tuple.type.loc6_47.1 (%tuple.type.0a2) = tuple_literal (%T.ref, %Self.ref, %ptr.loc6_46) [symbolic = %tuple (constants.%tuple.949)]
// CHECK:STDOUT:       %Self.as_type.loc6_47.2: type = facet_access_type constants.%Self.934 [symbolic = %Self.as_type.loc6_47.1 (constants.%Self.as_type.c02)]
// CHECK:STDOUT:       %.loc6_47.3: type = converted constants.%Self.934, %Self.as_type.loc6_47.2 [symbolic = %Self.as_type.loc6_47.1 (constants.%Self.as_type.c02)]
// CHECK:STDOUT:       %.loc6_47.4: type = converted %.loc6_47.2, constants.%tuple.type.6e1 [symbolic = %tuple.type.loc6_47.2 (constants.%tuple.type.6e1)]
// CHECK:STDOUT:       %.loc6_47.5: Core.Form = init_form %.loc6_47.4 [symbolic = %.loc6_47.1 (constants.%.f15)]
// CHECK:STDOUT:       %.loc6_19.1: type = splice_block %.loc6_19.2 [concrete = type] {
// CHECK:STDOUT:         %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:         %.loc6_19.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %U.loc6_17.2: type = symbolic_binding U, 2 [symbolic = %U.loc6_17.1 (constants.%U.63a)]
// CHECK:STDOUT:       %u.param: @A.WithSelf.F.%ptr.loc6_29.1 (%ptr.e49) = value_param call_param0
// CHECK:STDOUT:       %.loc6_29: type = splice_block %ptr.loc6_29.2 [symbolic = %ptr.loc6_29.1 (constants.%ptr.e49)] {
// CHECK:STDOUT:         %U.ref.loc6_28: type = name_ref U, %U.loc6_17.2 [symbolic = %U.loc6_17.1 (constants.%U.63a)]
// CHECK:STDOUT:         %ptr.loc6_29.2: type = ptr_type %U.ref.loc6_28 [symbolic = %ptr.loc6_29.1 (constants.%ptr.e49)]
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %u: @A.WithSelf.F.%ptr.loc6_29.1 (%ptr.e49) = wrapper_binding u, %u.param
// CHECK:STDOUT:       %return.param: ref @A.WithSelf.F.%tuple.type.loc6_47.2 (%tuple.type.6e1) = out_param call_param1
// CHECK:STDOUT:       %return: ref @A.WithSelf.F.%tuple.type.loc6_47.2 (%tuple.type.6e1) = return_slot %return.param
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %assoc0.loc6_48.1: @A.WithSelf.%A.assoc_type (%A.assoc_type.493) = assoc_entity element0, %A.WithSelf.F.decl [symbolic = %assoc0.loc6_48.2 (constants.%assoc0.408)]
// CHECK:STDOUT:
// CHECK:STDOUT:   !members:
// CHECK:STDOUT:     .Self = %Self.loc5_22.1
// CHECK:STDOUT:     .T = <poisoned>
// CHECK:STDOUT:     .T = <poisoned>
// CHECK:STDOUT:     .F = @A.WithSelf.%assoc0.loc6_48.1
// CHECK:STDOUT:     .X = <poisoned>
// CHECK:STDOUT:     .Y = <poisoned>
// CHECK:STDOUT:     witness = (@A.WithSelf.%A.WithSelf.F.decl)
// CHECK:STDOUT:
// CHECK:STDOUT:   !requires:
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: impl @Y.as.A.impl: %Y.ref as %A.type {
// CHECK:STDOUT:   %Y.as.A.impl.F.decl: %Y.as.A.impl.F.type = fn_decl @Y.as.A.impl.F [concrete = constants.%Y.as.A.impl.F] {
// CHECK:STDOUT:     %U.patt.loc16_17.1: %pattern_type.e48 = symbolic_binding_pattern U, 0 [symbolic = %U.patt.loc16_17.2 (constants.%U.patt.f66)]
// CHECK:STDOUT:     %u.param_patt.loc16_26.1: @Y.as.A.impl.F.%pattern_type.loc16_26 (%pattern_type.a603a0.1) = value_param_pattern [symbolic = %u.param_patt.loc16_26.2 (constants.%u.param_patt.fe9)]
// CHECK:STDOUT:     %u.patt.loc16_26.1: @Y.as.A.impl.F.%pattern_type.loc16_26 (%pattern_type.a603a0.1) = wrapper_binding_pattern u, %u.param_patt.loc16_26.1 [symbolic = %u.patt.loc16_26.2 (constants.%u.patt.576)]
// CHECK:STDOUT:     %return.param_patt.loc16_44.1: @Y.as.A.impl.F.%pattern_type.loc16_44 (%pattern_type.e7e) = out_param_pattern [symbolic = %return.param_patt.loc16_44.2 (constants.%return.param_patt.e1e)]
// CHECK:STDOUT:     %return.patt.loc16_32.1: @Y.as.A.impl.F.%pattern_type.loc16_44 (%pattern_type.e7e) = return_slot_pattern %return.param_patt.loc16_44.1, %.loc16_44.3 [symbolic = %return.patt.loc16_32.2 (constants.%return.patt.fcd)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %X.ref: type = name_ref X, file.%X.decl [concrete = constants.%X]
// CHECK:STDOUT:     %Y.ref: type = name_ref Y, file.%Y.decl [concrete = constants.%Y]
// CHECK:STDOUT:     %U.ref.loc16_42: type = name_ref U, %U.loc16_17.2 [symbolic = %U.loc16_17.1 (constants.%U.d9f)]
// CHECK:STDOUT:     %ptr.loc16_43: type = ptr_type %U.ref.loc16_42 [symbolic = %ptr.loc16_29.1 (constants.%ptr.4f0b5c.1)]
// CHECK:STDOUT:     %.loc16_44.2: %tuple.type.48d = tuple_literal (%X.ref, %Y.ref, %ptr.loc16_43) [symbolic = %tuple (constants.%tuple.fb0)]
// CHECK:STDOUT:     %.loc16_44.3: type = converted %.loc16_44.2, constants.%tuple.type.4cb [symbolic = %tuple.type.loc16 (constants.%tuple.type.4cb)]
// CHECK:STDOUT:     %.loc16_44.4: Core.Form = init_form %.loc16_44.3 [symbolic = %.loc16_44.1 (constants.%.57a)]
// CHECK:STDOUT:     %.loc16_19.1: type = splice_block %.loc16_19.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc16_19.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %U.loc16_17.2: type = symbolic_binding U, 0 [symbolic = %U.loc16_17.1 (constants.%U.d9f)]
// CHECK:STDOUT:     %u.param: @Y.as.A.impl.F.%ptr.loc16_29.1 (%ptr.4f0b5c.1) = value_param call_param0
// CHECK:STDOUT:     %.loc16_29: type = splice_block %ptr.loc16_29.2 [symbolic = %ptr.loc16_29.1 (constants.%ptr.4f0b5c.1)] {
// CHECK:STDOUT:       %U.ref.loc16_28: type = name_ref U, %U.loc16_17.2 [symbolic = %U.loc16_17.1 (constants.%U.d9f)]
// CHECK:STDOUT:       %ptr.loc16_29.2: type = ptr_type %U.ref.loc16_28 [symbolic = %ptr.loc16_29.1 (constants.%ptr.4f0b5c.1)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %u: @Y.as.A.impl.F.%ptr.loc16_29.1 (%ptr.4f0b5c.1) = wrapper_binding u, %u.param
// CHECK:STDOUT:     %return.param: ref @Y.as.A.impl.F.%tuple.type.loc16 (%tuple.type.4cb) = out_param call_param1
// CHECK:STDOUT:     %return: ref @Y.as.A.impl.F.%tuple.type.loc16 (%tuple.type.4cb) = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %A.impl_witness_table = impl_witness_table (%Y.as.A.impl.F.decl), @Y.as.A.impl [concrete]
// CHECK:STDOUT:   %A.impl_witness: <witness> = impl_witness %A.impl_witness_table [concrete = constants.%A.impl_witness]
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .X = <poisoned>
// CHECK:STDOUT:   .Y = <poisoned>
// CHECK:STDOUT:   .F = %Y.as.A.impl.F.decl
// CHECK:STDOUT:   extend %A.type
// CHECK:STDOUT:   witness = %A.impl_witness
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @X {
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%empty_struct_type [concrete = constants.%complete_type.357]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%X
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Y {
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%empty_struct_type [concrete = constants.%complete_type.357]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Y
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Z {
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%empty_struct_type [concrete = constants.%complete_type.357]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Z
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @A.WithSelf.F(@A.%T.loc5_14.2: type, @A.%Self.loc5_22.1: @A.%A.type (%A.type.ef8), %U.loc6_17.2: type) {
// CHECK:STDOUT:   %U.patt.loc6_17.2: %pattern_type.e48 = symbolic_binding_pattern U, 2 [symbolic = %U.patt.loc6_17.2 (constants.%U.patt.d13)]
// CHECK:STDOUT:   %U.loc6_17.1: type = symbolic_binding U, 2 [symbolic = %U.loc6_17.1 (constants.%U.63a)]
// CHECK:STDOUT:   %ptr.loc6_29.1: type = ptr_type %U.loc6_17.1 [symbolic = %ptr.loc6_29.1 (constants.%ptr.e49)]
// CHECK:STDOUT:   %pattern_type.loc6_26: type = pattern_type %ptr.loc6_29.1 [symbolic = %pattern_type.loc6_26 (constants.%pattern_type.854)]
// CHECK:STDOUT:   %u.param_patt.loc6_26.2: @A.WithSelf.F.%pattern_type.loc6_26 (%pattern_type.854) = value_param_pattern [symbolic = %u.param_patt.loc6_26.2 (constants.%u.param_patt.d1b)]
// CHECK:STDOUT:   %u.patt.loc6_26.2: @A.WithSelf.F.%pattern_type.loc6_26 (%pattern_type.854) = wrapper_binding_pattern u, %u.param_patt.loc6_26.2 [symbolic = %u.patt.loc6_26.2 (constants.%u.patt.3e9)]
// CHECK:STDOUT:   %T: type = symbolic_binding T, 0 [symbolic = %T (constants.%T.d9f)]
// CHECK:STDOUT:   %A.type: type = facet_type <@A, @A(%T)> [symbolic = %A.type (constants.%A.type.ef8)]
// CHECK:STDOUT:   %Self: @A.WithSelf.F.%A.type (%A.type.ef8) = symbolic_binding Self, 1 [symbolic = %Self (constants.%Self.934)]
// CHECK:STDOUT:   %tuple.type.loc6_47.1: type = tuple_type (type, %A.type, type) [symbolic = %tuple.type.loc6_47.1 (constants.%tuple.type.0a2)]
// CHECK:STDOUT:   %tuple: @A.WithSelf.F.%tuple.type.loc6_47.1 (%tuple.type.0a2) = tuple_value (%T, %Self, %ptr.loc6_29.1) [symbolic = %tuple (constants.%tuple.949)]
// CHECK:STDOUT:   %Self.as_type.loc6_47.1: type = facet_access_type %Self [symbolic = %Self.as_type.loc6_47.1 (constants.%Self.as_type.c02)]
// CHECK:STDOUT:   %tuple.type.loc6_47.2: type = tuple_type (%T, %Self.as_type.loc6_47.1, %ptr.loc6_29.1) [symbolic = %tuple.type.loc6_47.2 (constants.%tuple.type.6e1)]
// CHECK:STDOUT:   %.loc6_47.1: Core.Form = init_form %tuple.type.loc6_47.2 [symbolic = %.loc6_47.1 (constants.%.f15)]
// CHECK:STDOUT:   %pattern_type.loc6_47: type = pattern_type %tuple.type.loc6_47.2 [symbolic = %pattern_type.loc6_47 (constants.%pattern_type.b57)]
// CHECK:STDOUT:   %return.param_patt.loc6_47.2: @A.WithSelf.F.%pattern_type.loc6_47 (%pattern_type.b57) = out_param_pattern [symbolic = %return.param_patt.loc6_47.2 (constants.%return.param_patt.805)]
// CHECK:STDOUT:   %return.patt.loc6_32.2: @A.WithSelf.F.%pattern_type.loc6_47 (%pattern_type.b57) = return_slot_pattern %return.param_patt.loc6_47.2, %tuple.type.loc6_47.2 [symbolic = %return.patt.loc6_32.2 (constants.%return.patt.d78)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%u.param: @A.WithSelf.F.%ptr.loc6_29.1 (%ptr.e49)) -> out %return.param: @A.WithSelf.F.%tuple.type.loc6_47.2 (%tuple.type.6e1);
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Y.as.A.impl.F(%U.loc16_17.2: type) {
// CHECK:STDOUT:   %U.patt.loc16_17.2: %pattern_type.e48 = symbolic_binding_pattern U, 0 [symbolic = %U.patt.loc16_17.2 (constants.%U.patt.f66)]
// CHECK:STDOUT:   %U.loc16_17.1: type = symbolic_binding U, 0 [symbolic = %U.loc16_17.1 (constants.%U.d9f)]
// CHECK:STDOUT:   %ptr.loc16_29.1: type = ptr_type %U.loc16_17.1 [symbolic = %ptr.loc16_29.1 (constants.%ptr.4f0b5c.1)]
// CHECK:STDOUT:   %pattern_type.loc16_26: type = pattern_type %ptr.loc16_29.1 [symbolic = %pattern_type.loc16_26 (constants.%pattern_type.a603a0.1)]
// CHECK:STDOUT:   %u.param_patt.loc16_26.2: @Y.as.A.impl.F.%pattern_type.loc16_26 (%pattern_type.a603a0.1) = value_param_pattern [symbolic = %u.param_patt.loc16_26.2 (constants.%u.param_patt.fe9)]
// CHECK:STDOUT:   %u.patt.loc16_26.2: @Y.as.A.impl.F.%pattern_type.loc16_26 (%pattern_type.a603a0.1) = wrapper_binding_pattern u, %u.param_patt.loc16_26.2 [symbolic = %u.patt.loc16_26.2 (constants.%u.patt.576)]
// CHECK:STDOUT:   %tuple: %tuple.type.48d = tuple_value (constants.%X, constants.%Y, %ptr.loc16_29.1) [symbolic = %tuple (constants.%tuple.fb0)]
// CHECK:STDOUT:   %tuple.type.loc16: type = tuple_type (constants.%X, constants.%Y, %ptr.loc16_29.1) [symbolic = %tuple.type.loc16 (constants.%tuple.type.4cb)]
// CHECK:STDOUT:   %.loc16_44.1: Core.Form = init_form %tuple.type.loc16 [symbolic = %.loc16_44.1 (constants.%.57a)]
// CHECK:STDOUT:   %pattern_type.loc16_44: type = pattern_type %tuple.type.loc16 [symbolic = %pattern_type.loc16_44 (constants.%pattern_type.e7e)]
// CHECK:STDOUT:   %return.param_patt.loc16_44.2: @Y.as.A.impl.F.%pattern_type.loc16_44 (%pattern_type.e7e) = out_param_pattern [symbolic = %return.param_patt.loc16_44.2 (constants.%return.param_patt.e1e)]
// CHECK:STDOUT:   %return.patt.loc16_32.2: @Y.as.A.impl.F.%pattern_type.loc16_44 (%pattern_type.e7e) = return_slot_pattern %return.param_patt.loc16_44.2, %tuple.type.loc16 [symbolic = %return.patt.loc16_32.2 (constants.%return.patt.fcd)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc16_26: <witness> = require_complete_type %ptr.loc16_29.1 [symbolic = %require_complete.loc16_26 (constants.%require_complete.482d3f.1)]
// CHECK:STDOUT:   %require_complete.loc16_32: <witness> = require_complete_type %tuple.type.loc16 [symbolic = %require_complete.loc16_32 (constants.%require_complete.193)]
// CHECK:STDOUT:   %tuple.type.loc17: type = tuple_type (constants.%empty_struct_type, constants.%empty_struct_type, %ptr.loc16_29.1) [symbolic = %tuple.type.loc17 (constants.%tuple.type.f88)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness: <witness> = lookup_impl_witness %ptr.loc16_29.1, @Copy [symbolic = %Copy.lookup_impl_witness (constants.%Copy.lookup_impl_witness.959)]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %ptr.loc16_29.1, (%Copy.lookup_impl_witness) [symbolic = %Copy.facet (constants.%Copy.facet.1dc)]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [symbolic = %Copy.WithSelf.Op.type (constants.%Copy.WithSelf.Op.type.810)]
// CHECK:STDOUT:   %.loc17_21: type = fn_type_with_self_type %Copy.WithSelf.Op.type, %Copy.facet [symbolic = %.loc17_21 (constants.%.ab9)]
// CHECK:STDOUT:   %impl.elem0.loc17_21.2: @Y.as.A.impl.F.%.loc17_21 (%.ab9) = impl_witness_access %Copy.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc17_21.2 (constants.%impl.elem0.2d4)]
// CHECK:STDOUT:   %specific_impl_fn.loc17_21.2: <specific function> = specific_impl_function %impl.elem0.loc17_21.2, @Copy.WithSelf.Op(%Copy.facet) [symbolic = %specific_impl_fn.loc17_21.2 (constants.%specific_impl_fn.e53)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%u.param: @Y.as.A.impl.F.%ptr.loc16_29.1 (%ptr.4f0b5c.1)) -> out %return.param: @Y.as.A.impl.F.%tuple.type.loc16 (%tuple.type.4cb) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %.loc17_14.1: %empty_struct_type = struct_literal () [concrete = constants.%empty_struct]
// CHECK:STDOUT:     %.loc17_18.1: %empty_struct_type = struct_literal () [concrete = constants.%empty_struct]
// CHECK:STDOUT:     %u.ref: @Y.as.A.impl.F.%ptr.loc16_29.1 (%ptr.4f0b5c.1) = name_ref u, %u
// CHECK:STDOUT:     %.loc17_22.1: @Y.as.A.impl.F.%tuple.type.loc17 (%tuple.type.f88) = tuple_literal (%.loc17_14.1, %.loc17_18.1, %u.ref)
// CHECK:STDOUT:     %tuple.elem0: ref %X = tuple_access %return.param, element0
// CHECK:STDOUT:     %.loc17_14.2: init %X to %tuple.elem0 = class_init () [concrete = constants.%X.val]
// CHECK:STDOUT:     %.loc17_22.2: init %X = converted %.loc17_14.1, %.loc17_14.2 [concrete = constants.%X.val]
// CHECK:STDOUT:     %tuple.elem1: ref %Y = tuple_access %return.param, element1
// CHECK:STDOUT:     %.loc17_18.2: init %Y to %tuple.elem1 = class_init () [concrete = constants.%Y.val]
// CHECK:STDOUT:     %.loc17_22.3: init %Y = converted %.loc17_18.1, %.loc17_18.2 [concrete = constants.%Y.val]
// CHECK:STDOUT:     %impl.elem0.loc17_21.1: @Y.as.A.impl.F.%.loc17_21 (%.ab9) = impl_witness_access constants.%Copy.lookup_impl_witness.959, element0 [symbolic = %impl.elem0.loc17_21.2 (constants.%impl.elem0.2d4)]
// CHECK:STDOUT:     %bound_method.loc17_21.1: <bound method> = bound_method %u.ref, %impl.elem0.loc17_21.1
// CHECK:STDOUT:     %specific_impl_fn.loc17_21.1: <specific function> = specific_impl_function %impl.elem0.loc17_21.1, @Copy.WithSelf.Op(constants.%Copy.facet.1dc) [symbolic = %specific_impl_fn.loc17_21.2 (constants.%specific_impl_fn.e53)]
// CHECK:STDOUT:     %bound_method.loc17_21.2: <bound method> = bound_method %u.ref, %specific_impl_fn.loc17_21.1
// CHECK:STDOUT:     %Copy.WithSelf.Op.call: init @Y.as.A.impl.F.%ptr.loc16_29.1 (%ptr.4f0b5c.1) = call %bound_method.loc17_21.2(%u.ref)
// CHECK:STDOUT:     %tuple.elem2: ref @Y.as.A.impl.F.%ptr.loc16_29.1 (%ptr.4f0b5c.1) = tuple_access %return.param, element2
// CHECK:STDOUT:     %.loc17_22.4: init @Y.as.A.impl.F.%ptr.loc16_29.1 (%ptr.4f0b5c.1) to %tuple.elem2 = in_place_init %Copy.WithSelf.Op.call
// CHECK:STDOUT:     %.loc17_22.5: init @Y.as.A.impl.F.%tuple.type.loc16 (%tuple.type.4cb) to %return.param = tuple_init (%.loc17_22.2, %.loc17_22.3, %.loc17_22.4)
// CHECK:STDOUT:     %.loc17_23: init @Y.as.A.impl.F.%tuple.type.loc16 (%tuple.type.4cb) = converted %.loc17_22.1, %.loc17_22.5
// CHECK:STDOUT:     return %.loc17_23 to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %u.var: ref %Z = var_storage %u.var_patt
// CHECK:STDOUT:   %DefaultOrUnformed.facet: %DefaultOrUnformed.type = facet_value constants.%Z, (constants.%DefaultOrUnformed.impl_witness.316) [concrete = constants.%DefaultOrUnformed.facet]
// CHECK:STDOUT:   %.loc22_11.1: %DefaultOrUnformed.type = converted constants.%Z, %DefaultOrUnformed.facet [concrete = constants.%DefaultOrUnformed.facet]
// CHECK:STDOUT:   %as_type.loc22: type = facet_access_type %.loc22_11.1 [concrete = constants.%Z]
// CHECK:STDOUT:   %.loc22_11.2: type = converted %.loc22_11.1, %as_type.loc22 [concrete = constants.%Z]
// CHECK:STDOUT:   %T.as.DefaultOrUnformed.impl.Op.specific_fn: <specific function> = specific_function constants.%T.as.DefaultOrUnformed.impl.Op.3d5, @T.as.DefaultOrUnformed.impl.Op(constants.%Z) [concrete = constants.%T.as.DefaultOrUnformed.impl.Op.specific_fn]
// CHECK:STDOUT:   %.loc22_3: ref %Z = splice_block %u.var {}
// CHECK:STDOUT:   %T.as.DefaultOrUnformed.impl.Op.call: init %Z to %.loc22_3 = call %T.as.DefaultOrUnformed.impl.Op.specific_fn()
// CHECK:STDOUT:   assign %u.var, %T.as.DefaultOrUnformed.impl.Op.call
// CHECK:STDOUT:   %Z.ref.loc22: type = name_ref Z, file.%Z.decl [concrete = constants.%Z]
// CHECK:STDOUT:   %u: ref %Z = wrapper_binding u, %u.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %u.patt: %pattern_type.34e = ref_binding_pattern u [concrete = constants.%u.patt.352]
// CHECK:STDOUT:     %u.var_patt: %pattern_type.34e = var_pattern %u.patt [concrete = constants.%u.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Y.ref: type = name_ref Y, file.%Y.decl [concrete = constants.%Y]
// CHECK:STDOUT:   %A.ref: %A.type.55a = name_ref A, file.%A.decl [concrete = constants.%A.generic]
// CHECK:STDOUT:   %X.ref: type = name_ref X, file.%X.decl [concrete = constants.%X]
// CHECK:STDOUT:   %A.type: type = facet_type <@A, @A(constants.%X)> [concrete = constants.%A.type.e9b]
// CHECK:STDOUT:   %A.facet: %A.type.e9b = facet_value %Y.ref, (constants.%A.impl_witness) [concrete = constants.%A.facet.918]
// CHECK:STDOUT:   %.loc23_6: %A.type.e9b = converted %Y.ref, %A.facet [concrete = constants.%A.facet.918]
// CHECK:STDOUT:   %as_type.loc23: type = facet_access_type %.loc23_6 [concrete = constants.%Y]
// CHECK:STDOUT:   %.loc23_14.1: type = converted %.loc23_6, %as_type.loc23 [concrete = constants.%Y]
// CHECK:STDOUT:   %.loc23_14.2: %A.assoc_type.7e3 = specific_constant @A.WithSelf.%assoc0.loc6_48.1, @A.WithSelf(constants.%X, constants.%A.facet.918) [concrete = constants.%assoc0.740]
// CHECK:STDOUT:   %F.ref: %A.assoc_type.7e3 = name_ref F, %.loc23_14.2 [concrete = constants.%assoc0.740]
// CHECK:STDOUT:   %impl.elem0: %.3ec = impl_witness_access constants.%A.impl_witness, element0 [concrete = constants.%Y.as.A.impl.F]
// CHECK:STDOUT:   %Z.ref.loc23: type = name_ref Z, file.%Z.decl [concrete = constants.%Z]
// CHECK:STDOUT:   %u.ref: ref %Z = name_ref u, %u
// CHECK:STDOUT:   %addr: %ptr.415 = addr_of %u.ref
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Y.as.A.impl.F(constants.%Z) [concrete = constants.%Y.as.A.impl.F.specific_fn]
// CHECK:STDOUT:   %.loc23_22.1: ref %tuple.type.2cd = temporary_storage
// CHECK:STDOUT:   %Y.as.A.impl.F.call: init %tuple.type.2cd to %.loc23_22.1 = call %specific_fn(%addr)
// CHECK:STDOUT:   %.loc23_22.2: ref %tuple.type.2cd = temporary %.loc23_22.1, %Y.as.A.impl.F.call
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc23_22.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc23_22.2(%self.param: ref %X) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc23_22.3(%self.param: ref %Y) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc23_22.4(%self.param: ref %ptr.415) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc23_22.5(%self.param: ref %tuple.type.2cd) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22(%self.param: ref %Z) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @CallGeneric(%T.loc26_25.2: %facet_type.93e) {
// CHECK:STDOUT:   %T.patt.loc26_25.2: %pattern_type.0de = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc26_25.2 (constants.%T.patt.bb2)]
// CHECK:STDOUT:   %T.loc26_25.1: %facet_type.93e = symbolic_binding T, 0 [symbolic = %T.loc26_25.1 (constants.%T.93e)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %T.as_type.loc28_4.2: type = facet_access_type %T.loc26_25.1 [symbolic = %T.as_type.loc28_4.2 (constants.%T.as_type.802)]
// CHECK:STDOUT:   %A.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc26_25.1, @A, @A(constants.%X) [symbolic = %A.lookup_impl_witness (constants.%A.lookup_impl_witness)]
// CHECK:STDOUT:   %A.facet: %A.type.e9b = facet_value %T.as_type.loc28_4.2, (%A.lookup_impl_witness) [symbolic = %A.facet (constants.%A.facet.76d)]
// CHECK:STDOUT:   %A.WithSelf.F.type: type = fn_type @A.WithSelf.F, @A.WithSelf(constants.%X, %A.facet) [symbolic = %A.WithSelf.F.type (constants.%A.WithSelf.F.type.251)]
// CHECK:STDOUT:   %.loc28_4.3: type = fn_type_with_self_type %A.WithSelf.F.type, %A.facet [symbolic = %.loc28_4.3 (constants.%.f69)]
// CHECK:STDOUT:   %impl.elem0.loc28_4.2: @CallGeneric.%.loc28_4.3 (%.f69) = impl_witness_access %A.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc28_4.2 (constants.%impl.elem0.ca8)]
// CHECK:STDOUT:   %specific_impl_fn.loc28_4.2: <specific function> = specific_impl_function %impl.elem0.loc28_4.2, @A.WithSelf.F(constants.%X, %A.facet, constants.%Z) [symbolic = %specific_impl_fn.loc28_4.2 (constants.%specific_impl_fn.04f)]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (constants.%X, %T.as_type.loc28_4.2, constants.%ptr.415) [symbolic = %tuple.type (constants.%tuple.type.fb9)]
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %tuple.type [symbolic = %require_complete (constants.%require_complete.b9a)]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness: <witness> = lookup_impl_witness %tuple.type, @SubobjectDestroy [symbolic = %SubobjectDestroy.lookup_impl_witness (constants.%SubobjectDestroy.lookup_impl_witness.491)]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness: <witness> = lookup_impl_witness %tuple.type, @DestroyImpl [symbolic = %DestroyImpl.lookup_impl_witness (constants.%DestroyImpl.lookup_impl_witness.2cc)]
// CHECK:STDOUT:   %Destroy.facet.loc28_12.3: %Destroy.type = facet_value %tuple.type, (%SubobjectDestroy.lookup_impl_witness, %DestroyImpl.lookup_impl_witness) [symbolic = %Destroy.facet.loc28_12.3 (constants.%Destroy.facet.ca5)]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2: <specific function> = specific_function constants.%SelfDestruct, @SelfDestruct(%Destroy.facet.loc28_12.3) [symbolic = %SelfDestruct.specific_fn.2 (constants.%SelfDestruct.specific_fn.cf4)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn() {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %u.var: ref %Z = var_storage %u.var_patt
// CHECK:STDOUT:     %DefaultOrUnformed.facet: %DefaultOrUnformed.type = facet_value constants.%Z, (constants.%DefaultOrUnformed.impl_witness.316) [concrete = constants.%DefaultOrUnformed.facet]
// CHECK:STDOUT:     %.loc27_11.1: %DefaultOrUnformed.type = converted constants.%Z, %DefaultOrUnformed.facet [concrete = constants.%DefaultOrUnformed.facet]
// CHECK:STDOUT:     %as_type: type = facet_access_type %.loc27_11.1 [concrete = constants.%Z]
// CHECK:STDOUT:     %.loc27_11.2: type = converted %.loc27_11.1, %as_type [concrete = constants.%Z]
// CHECK:STDOUT:     %T.as.DefaultOrUnformed.impl.Op.specific_fn: <specific function> = specific_function constants.%T.as.DefaultOrUnformed.impl.Op.3d5, @T.as.DefaultOrUnformed.impl.Op(constants.%Z) [concrete = constants.%T.as.DefaultOrUnformed.impl.Op.specific_fn]
// CHECK:STDOUT:     %.loc27_3: ref %Z = splice_block %u.var {}
// CHECK:STDOUT:     %T.as.DefaultOrUnformed.impl.Op.call: init %Z to %.loc27_3 = call %T.as.DefaultOrUnformed.impl.Op.specific_fn()
// CHECK:STDOUT:     assign %u.var, %T.as.DefaultOrUnformed.impl.Op.call
// CHECK:STDOUT:     %Z.ref.loc27: type = name_ref Z, file.%Z.decl [concrete = constants.%Z]
// CHECK:STDOUT:     %u: ref %Z = wrapper_binding u, %u.var
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %u.patt: %pattern_type.34e = ref_binding_pattern u [concrete = constants.%u.patt.352]
// CHECK:STDOUT:       %u.var_patt: %pattern_type.34e = var_pattern %u.patt [concrete = constants.%u.var_patt]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.ref: %facet_type.93e = name_ref T, %T.loc26_25.2 [symbolic = %T.loc26_25.1 (constants.%T.93e)]
// CHECK:STDOUT:     %T.as_type.loc28_4.1: type = facet_access_type %T.ref [symbolic = %T.as_type.loc28_4.2 (constants.%T.as_type.802)]
// CHECK:STDOUT:     %.loc28_4.1: type = converted %T.ref, %T.as_type.loc28_4.1 [symbolic = %T.as_type.loc28_4.2 (constants.%T.as_type.802)]
// CHECK:STDOUT:     %.loc28_4.2: %A.assoc_type.7e3 = specific_constant @A.WithSelf.%assoc0.loc6_48.1, @A.WithSelf(constants.%X, constants.%T.93e) [concrete = constants.%assoc0.740]
// CHECK:STDOUT:     %F.ref: %A.assoc_type.7e3 = name_ref F, %.loc28_4.2 [concrete = constants.%assoc0.740]
// CHECK:STDOUT:     %impl.elem0.loc28_4.1: @CallGeneric.%.loc28_4.3 (%.f69) = impl_witness_access constants.%A.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc28_4.2 (constants.%impl.elem0.ca8)]
// CHECK:STDOUT:     %Z.ref.loc28: type = name_ref Z, file.%Z.decl [concrete = constants.%Z]
// CHECK:STDOUT:     %u.ref: ref %Z = name_ref u, %u
// CHECK:STDOUT:     %addr: %ptr.415 = addr_of %u.ref
// CHECK:STDOUT:     %specific_impl_fn.loc28_4.1: <specific function> = specific_impl_function %impl.elem0.loc28_4.1, @A.WithSelf.F(constants.%X, constants.%A.facet.76d, constants.%Z) [symbolic = %specific_impl_fn.loc28_4.2 (constants.%specific_impl_fn.04f)]
// CHECK:STDOUT:     %.loc28_12.1: ref @CallGeneric.%tuple.type (%tuple.type.fb9) = temporary_storage
// CHECK:STDOUT:     %A.WithSelf.F.call: init @CallGeneric.%tuple.type (%tuple.type.fb9) to %.loc28_12.1 = call %specific_impl_fn.loc28_4.1(%addr)
// CHECK:STDOUT:     %.loc28_12.2: ref @CallGeneric.%tuple.type (%tuple.type.fb9) = temporary %.loc28_12.1, %A.WithSelf.F.call
// CHECK:STDOUT:     %Destroy.facet.loc28_12.1: %Destroy.type = facet_value constants.%tuple.type.fb9, (constants.%SubobjectDestroy.lookup_impl_witness.491, constants.%DestroyImpl.lookup_impl_witness.2cc) [symbolic = %Destroy.facet.loc28_12.3 (constants.%Destroy.facet.ca5)]
// CHECK:STDOUT:     %.loc28_12.3: %Destroy.type = converted constants.%tuple.type.fb9, %Destroy.facet.loc28_12.1 [symbolic = %Destroy.facet.loc28_12.3 (constants.%Destroy.facet.ca5)]
// CHECK:STDOUT:     %Destroy.facet.loc28_12.2: %Destroy.type = facet_value constants.%tuple.type.fb9, (constants.%SubobjectDestroy.lookup_impl_witness.491, constants.%DestroyImpl.lookup_impl_witness.2cc) [symbolic = %Destroy.facet.loc28_12.3 (constants.%Destroy.facet.ca5)]
// CHECK:STDOUT:     %.loc28_12.4: %Destroy.type = converted constants.%tuple.type.fb9, %Destroy.facet.loc28_12.2 [symbolic = %Destroy.facet.loc28_12.3 (constants.%Destroy.facet.ca5)]
// CHECK:STDOUT:     %SelfDestruct.specific_fn.1: <specific function> = specific_function constants.%SelfDestruct, @SelfDestruct(constants.%Destroy.facet.ca5) [symbolic = %SelfDestruct.specific_fn.2 (constants.%SelfDestruct.specific_fn.cf4)]
// CHECK:STDOUT:     %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc28_12.2)
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @CallIndirect() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %CallGeneric.ref: %CallGeneric.type = name_ref CallGeneric, file.%CallGeneric.decl [concrete = constants.%CallGeneric]
// CHECK:STDOUT:   %Y.ref: type = name_ref Y, file.%Y.decl [concrete = constants.%Y]
// CHECK:STDOUT:   %facet_value: %facet_type.93e = facet_value %Y.ref, (constants.%A.impl_witness, constants.%custom_witness.d60edf.3, constants.%DestroyImpl.impl_witness.406) [concrete = constants.%facet_value]
// CHECK:STDOUT:   %.loc32: %facet_type.93e = converted %Y.ref, %facet_value [concrete = constants.%facet_value]
// CHECK:STDOUT:   %CallGeneric.specific_fn: <specific function> = specific_function %CallGeneric.ref, @CallGeneric(constants.%facet_value) [concrete = constants.%CallGeneric.specific_fn]
// CHECK:STDOUT:   %CallGeneric.call: init %empty_tuple.type = call %CallGeneric.specific_fn()
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @A(constants.%T.d9f) {
// CHECK:STDOUT:   %T.patt.loc5_14.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc5_14.1 => constants.%T.d9f
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @A.WithSelf(constants.%T.d9f, constants.%Self.934) {}
// CHECK:STDOUT:
// CHECK:STDOUT: specific @A.WithSelf.F(constants.%T.d9f, constants.%Self.934, constants.%U.63a) {
// CHECK:STDOUT:   %U.patt.loc6_17.2 => constants.%U.patt.d13
// CHECK:STDOUT:   %U.loc6_17.1 => constants.%U.63a
// CHECK:STDOUT:   %ptr.loc6_29.1 => constants.%ptr.e49
// CHECK:STDOUT:   %pattern_type.loc6_26 => constants.%pattern_type.854
// CHECK:STDOUT:   %u.param_patt.loc6_26.2 => constants.%u.param_patt.d1b
// CHECK:STDOUT:   %u.patt.loc6_26.2 => constants.%u.patt.3e9
// CHECK:STDOUT:   %T => constants.%T.d9f
// CHECK:STDOUT:   %A.type => constants.%A.type.ef8
// CHECK:STDOUT:   %Self => constants.%Self.934
// CHECK:STDOUT:   %tuple.type.loc6_47.1 => constants.%tuple.type.0a2
// CHECK:STDOUT:   %tuple => constants.%tuple.949
// CHECK:STDOUT:   %Self.as_type.loc6_47.1 => constants.%Self.as_type.c02
// CHECK:STDOUT:   %tuple.type.loc6_47.2 => constants.%tuple.type.6e1
// CHECK:STDOUT:   %.loc6_47.1 => constants.%.f15
// CHECK:STDOUT:   %pattern_type.loc6_47 => constants.%pattern_type.b57
// CHECK:STDOUT:   %return.param_patt.loc6_47.2 => constants.%return.param_patt.805
// CHECK:STDOUT:   %return.patt.loc6_32.2 => constants.%return.patt.d78
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @A(constants.%X) {
// CHECK:STDOUT:   %T.patt.loc5_14.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc5_14.1 => constants.%X
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %A.type => constants.%A.type.e9b
// CHECK:STDOUT:   %Self.loc5_22.2 => constants.%Self.33e
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @A.WithSelf(constants.%X, constants.%Self.934) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %T => constants.%X
// CHECK:STDOUT:   %A.type => constants.%A.type.e9b
// CHECK:STDOUT:   %Self => constants.%Self.934
// CHECK:STDOUT:   %A.WithSelf.F.type => constants.%A.WithSelf.F.type.7c0
// CHECK:STDOUT:   %A.WithSelf.F => constants.%A.WithSelf.F.ca9
// CHECK:STDOUT:   %A.assoc_type => constants.%A.assoc_type.7e3
// CHECK:STDOUT:   %assoc0.loc6_48.2 => constants.%assoc0.740
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Y.as.A.impl.F(constants.%U.d9f) {
// CHECK:STDOUT:   %U.patt.loc16_17.2 => constants.%U.patt.f66
// CHECK:STDOUT:   %U.loc16_17.1 => constants.%U.d9f
// CHECK:STDOUT:   %ptr.loc16_29.1 => constants.%ptr.4f0b5c.1
// CHECK:STDOUT:   %pattern_type.loc16_26 => constants.%pattern_type.a603a0.1
// CHECK:STDOUT:   %u.param_patt.loc16_26.2 => constants.%u.param_patt.fe9
// CHECK:STDOUT:   %u.patt.loc16_26.2 => constants.%u.patt.576
// CHECK:STDOUT:   %tuple => constants.%tuple.fb0
// CHECK:STDOUT:   %tuple.type.loc16 => constants.%tuple.type.4cb
// CHECK:STDOUT:   %.loc16_44.1 => constants.%.57a
// CHECK:STDOUT:   %pattern_type.loc16_44 => constants.%pattern_type.e7e
// CHECK:STDOUT:   %return.param_patt.loc16_44.2 => constants.%return.param_patt.e1e
// CHECK:STDOUT:   %return.patt.loc16_32.2 => constants.%return.patt.fcd
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @A.WithSelf(constants.%X, constants.%A.facet.918) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %T => constants.%X
// CHECK:STDOUT:   %A.type => constants.%A.type.e9b
// CHECK:STDOUT:   %Self => constants.%A.facet.918
// CHECK:STDOUT:   %A.WithSelf.F.type => constants.%A.WithSelf.F.type.50c
// CHECK:STDOUT:   %A.WithSelf.F => constants.%A.WithSelf.F.0e1
// CHECK:STDOUT:   %A.assoc_type => constants.%A.assoc_type.7e3
// CHECK:STDOUT:   %assoc0.loc6_48.2 => constants.%assoc0.740
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @A.WithSelf.F(constants.%X, constants.%A.facet.918, constants.%U.d9f) {
// CHECK:STDOUT:   %U.patt.loc6_17.2 => constants.%U.patt.d13
// CHECK:STDOUT:   %U.loc6_17.1 => constants.%U.d9f
// CHECK:STDOUT:   %ptr.loc6_29.1 => constants.%ptr.4f0b5c.1
// CHECK:STDOUT:   %pattern_type.loc6_26 => constants.%pattern_type.a603a0.1
// CHECK:STDOUT:   %u.param_patt.loc6_26.2 => constants.%u.param_patt.fe9
// CHECK:STDOUT:   %u.patt.loc6_26.2 => constants.%u.patt.576
// CHECK:STDOUT:   %T => constants.%X
// CHECK:STDOUT:   %A.type => constants.%A.type.e9b
// CHECK:STDOUT:   %Self => constants.%A.facet.918
// CHECK:STDOUT:   %tuple.type.loc6_47.1 => constants.%tuple.type.c5f
// CHECK:STDOUT:   %tuple => constants.%tuple.dad
// CHECK:STDOUT:   %Self.as_type.loc6_47.1 => constants.%Y
// CHECK:STDOUT:   %tuple.type.loc6_47.2 => constants.%tuple.type.4cb
// CHECK:STDOUT:   %.loc6_47.1 => constants.%.57a
// CHECK:STDOUT:   %pattern_type.loc6_47 => constants.%pattern_type.e7e
// CHECK:STDOUT:   %return.param_patt.loc6_47.2 => constants.%return.param_patt.e1e
// CHECK:STDOUT:   %return.patt.loc6_32.2 => constants.%return.patt.fcd
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Y.as.A.impl.F(constants.%Z) {
// CHECK:STDOUT:   %U.patt.loc16_17.2 => constants.%U.patt.f66
// CHECK:STDOUT:   %U.loc16_17.1 => constants.%Z
// CHECK:STDOUT:   %ptr.loc16_29.1 => constants.%ptr.415
// CHECK:STDOUT:   %pattern_type.loc16_26 => constants.%pattern_type.b4b
// CHECK:STDOUT:   %u.param_patt.loc16_26.2 => constants.%u.param_patt.5c1
// CHECK:STDOUT:   %u.patt.loc16_26.2 => constants.%u.patt.d7f
// CHECK:STDOUT:   %tuple => constants.%tuple.272
// CHECK:STDOUT:   %tuple.type.loc16 => constants.%tuple.type.2cd
// CHECK:STDOUT:   %.loc16_44.1 => constants.%.5bc
// CHECK:STDOUT:   %pattern_type.loc16_44 => constants.%pattern_type.b33
// CHECK:STDOUT:   %return.param_patt.loc16_44.2 => constants.%return.param_patt.75d
// CHECK:STDOUT:   %return.patt.loc16_32.2 => constants.%return.patt.8bb
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc16_26 => constants.%complete_type.458
// CHECK:STDOUT:   %require_complete.loc16_32 => constants.%complete_type.dec
// CHECK:STDOUT:   %tuple.type.loc17 => constants.%tuple.type.2c5
// CHECK:STDOUT:   %Copy.lookup_impl_witness => constants.%Copy.impl_witness.745
// CHECK:STDOUT:   %Copy.facet => constants.%Copy.facet.674
// CHECK:STDOUT:   %Copy.WithSelf.Op.type => constants.%Copy.WithSelf.Op.type.fb6
// CHECK:STDOUT:   %.loc17_21 => constants.%.d23
// CHECK:STDOUT:   %impl.elem0.loc17_21.2 => constants.%ptr.as.Copy.impl.Op.59d
// CHECK:STDOUT:   %specific_impl_fn.loc17_21.2 => constants.%ptr.as.Copy.impl.Op.specific_fn
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @CallGeneric(constants.%T.93e) {
// CHECK:STDOUT:   %T.patt.loc26_25.2 => constants.%T.patt.bb2
// CHECK:STDOUT:   %T.loc26_25.1 => constants.%T.93e
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @A.WithSelf(constants.%X, constants.%T.93e) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %T => constants.%X
// CHECK:STDOUT:   %A.type => constants.%A.type.e9b
// CHECK:STDOUT:   %Self => constants.%T.93e
// CHECK:STDOUT:   %A.WithSelf.F.type => constants.%A.WithSelf.F.type.16e
// CHECK:STDOUT:   %A.WithSelf.F => constants.%A.WithSelf.F.a4d
// CHECK:STDOUT:   %A.assoc_type => constants.%A.assoc_type.7e3
// CHECK:STDOUT:   %assoc0.loc6_48.2 => constants.%assoc0.740
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @A.WithSelf(constants.%X, constants.%A.facet.76d) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %T => constants.%X
// CHECK:STDOUT:   %A.type => constants.%A.type.e9b
// CHECK:STDOUT:   %Self => constants.%A.facet.76d
// CHECK:STDOUT:   %A.WithSelf.F.type => constants.%A.WithSelf.F.type.251
// CHECK:STDOUT:   %A.WithSelf.F => constants.%A.WithSelf.F.276
// CHECK:STDOUT:   %A.assoc_type => constants.%A.assoc_type.7e3
// CHECK:STDOUT:   %assoc0.loc6_48.2 => constants.%assoc0.740
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @A.WithSelf.F(constants.%X, constants.%A.facet.76d, constants.%Z) {
// CHECK:STDOUT:   %U.patt.loc6_17.2 => constants.%U.patt.d13
// CHECK:STDOUT:   %U.loc6_17.1 => constants.%Z
// CHECK:STDOUT:   %ptr.loc6_29.1 => constants.%ptr.415
// CHECK:STDOUT:   %pattern_type.loc6_26 => constants.%pattern_type.b4b
// CHECK:STDOUT:   %u.param_patt.loc6_26.2 => constants.%u.param_patt.5c1
// CHECK:STDOUT:   %u.patt.loc6_26.2 => constants.%u.patt.d7f
// CHECK:STDOUT:   %T => constants.%X
// CHECK:STDOUT:   %A.type => constants.%A.type.e9b
// CHECK:STDOUT:   %Self => constants.%A.facet.76d
// CHECK:STDOUT:   %tuple.type.loc6_47.1 => constants.%tuple.type.c5f
// CHECK:STDOUT:   %tuple => constants.%tuple.bc7
// CHECK:STDOUT:   %Self.as_type.loc6_47.1 => constants.%T.as_type.802
// CHECK:STDOUT:   %tuple.type.loc6_47.2 => constants.%tuple.type.fb9
// CHECK:STDOUT:   %.loc6_47.1 => constants.%.6d0
// CHECK:STDOUT:   %pattern_type.loc6_47 => constants.%pattern_type.31b
// CHECK:STDOUT:   %return.param_patt.loc6_47.2 => constants.%return.param_patt.4c3
// CHECK:STDOUT:   %return.patt.loc6_32.2 => constants.%return.patt.a3b
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @CallGeneric(constants.%facet_value) {
// CHECK:STDOUT:   %T.patt.loc26_25.2 => constants.%T.patt.bb2
// CHECK:STDOUT:   %T.loc26_25.1 => constants.%facet_value
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %T.as_type.loc28_4.2 => constants.%Y
// CHECK:STDOUT:   %A.lookup_impl_witness => constants.%A.impl_witness
// CHECK:STDOUT:   %A.facet => constants.%A.facet.918
// CHECK:STDOUT:   %A.WithSelf.F.type => constants.%A.WithSelf.F.type.50c
// CHECK:STDOUT:   %.loc28_4.3 => constants.%.3ec
// CHECK:STDOUT:   %impl.elem0.loc28_4.2 => constants.%Y.as.A.impl.F
// CHECK:STDOUT:   %specific_impl_fn.loc28_4.2 => constants.%Y.as.A.impl.F.specific_fn
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.2cd
// CHECK:STDOUT:   %require_complete => constants.%complete_type.dec
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness => constants.%custom_witness.d60edf.5
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness => constants.%DestroyImpl.impl_witness.641
// CHECK:STDOUT:   %Destroy.facet.loc28_12.3 => constants.%Destroy.facet.8e4
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2 => constants.%SelfDestruct.specific_fn.6ed
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @A.WithSelf.F(constants.%X, constants.%A.facet.918, constants.%Z) {
// CHECK:STDOUT:   %U.patt.loc6_17.2 => constants.%U.patt.d13
// CHECK:STDOUT:   %U.loc6_17.1 => constants.%Z
// CHECK:STDOUT:   %ptr.loc6_29.1 => constants.%ptr.415
// CHECK:STDOUT:   %pattern_type.loc6_26 => constants.%pattern_type.b4b
// CHECK:STDOUT:   %u.param_patt.loc6_26.2 => constants.%u.param_patt.5c1
// CHECK:STDOUT:   %u.patt.loc6_26.2 => constants.%u.patt.d7f
// CHECK:STDOUT:   %T => constants.%X
// CHECK:STDOUT:   %A.type => constants.%A.type.e9b
// CHECK:STDOUT:   %Self => constants.%A.facet.918
// CHECK:STDOUT:   %tuple.type.loc6_47.1 => constants.%tuple.type.c5f
// CHECK:STDOUT:   %tuple => constants.%tuple.8e9
// CHECK:STDOUT:   %Self.as_type.loc6_47.1 => constants.%Y
// CHECK:STDOUT:   %tuple.type.loc6_47.2 => constants.%tuple.type.2cd
// CHECK:STDOUT:   %.loc6_47.1 => constants.%.5bc
// CHECK:STDOUT:   %pattern_type.loc6_47 => constants.%pattern_type.b33
// CHECK:STDOUT:   %return.param_patt.loc6_47.2 => constants.%return.param_patt.75d
// CHECK:STDOUT:   %return.patt.loc6_32.2 => constants.%return.patt.8bb
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- generic_method_more_params.carbon = $generic_method_more_params
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.f66: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %A.type.55a: type = generic_interface_type @A [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %A.generic: %A.type.55a = struct_value () [concrete]
// CHECK:STDOUT:   %A.type.ef8: type = facet_type <@A, @A(%T.d9f)> [symbolic]
// CHECK:STDOUT:   %Self.934: %A.type.ef8 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %U.patt.d13: %pattern_type.e48 = symbolic_binding_pattern U, 2 [symbolic]
// CHECK:STDOUT:   %U.63a: type = symbolic_binding U, 2 [symbolic]
// CHECK:STDOUT:   %pattern_type.533: type = pattern_type %U.63a [symbolic]
// CHECK:STDOUT:   %u.param_patt.e7e: %pattern_type.533 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %u.patt.487: %pattern_type.533 = wrapper_binding_pattern u, %u.param_patt.e7e [symbolic]
// CHECK:STDOUT:   %tuple.type.0a2: type = tuple_type (type, %A.type.ef8, type) [symbolic]
// CHECK:STDOUT:   %tuple.d59: %tuple.type.0a2 = tuple_value (%T.d9f, %Self.934, %U.63a) [symbolic]
// CHECK:STDOUT:   %Self.as_type.c02: type = facet_access_type %Self.934 [symbolic]
// CHECK:STDOUT:   %tuple.type.766: type = tuple_type (%T.d9f, %Self.as_type.c02, %U.63a) [symbolic]
// CHECK:STDOUT:   %.07e: Core.Form = init_form %tuple.type.766 [symbolic]
// CHECK:STDOUT:   %pattern_type.6ba: type = pattern_type %tuple.type.766 [symbolic]
// CHECK:STDOUT:   %return.param_patt.6cd: %pattern_type.6ba = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.5cf: %pattern_type.6ba = return_slot_pattern %return.param_patt.6cd, %tuple.type.766 [symbolic]
// CHECK:STDOUT:   %A.WithSelf.F.type.c7e: type = fn_type @A.WithSelf.F, @A.WithSelf(%T.d9f, %Self.934) [symbolic]
// CHECK:STDOUT:   %A.WithSelf.F.ed8: %A.WithSelf.F.type.c7e = struct_value () [symbolic]
// CHECK:STDOUT:   %A.assoc_type.493: type = assoc_entity_type @A, @A(%T.d9f) [symbolic]
// CHECK:STDOUT:   %assoc0.408: %A.assoc_type.493 = assoc_entity element0, @A.WithSelf.%A.WithSelf.F.decl [symbolic]
// CHECK:STDOUT:   %X: type = class_type @X [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type.357: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %Y1: type = class_type @Y1 [concrete]
// CHECK:STDOUT:   %Y2: type = class_type @Y2 [concrete]
// CHECK:STDOUT:   %Z: type = class_type @Z [concrete]
// CHECK:STDOUT:   %V1.patt: %pattern_type.e48 = symbolic_binding_pattern V1, 0 [symbolic]
// CHECK:STDOUT:   %V1: type = symbolic_binding V1, 0 [symbolic]
// CHECK:STDOUT:   %V2.patt: %pattern_type.e48 = symbolic_binding_pattern V2, 1 [symbolic]
// CHECK:STDOUT:   %V2: type = symbolic_binding V2, 1 [symbolic]
// CHECK:STDOUT:   %W.patt: %pattern_type.e48 = symbolic_binding_pattern W, 2 [symbolic]
// CHECK:STDOUT:   %W: type = symbolic_binding W, 2 [symbolic]
// CHECK:STDOUT:   %tuple.type.315: type = tuple_type (type, type) [concrete]
// CHECK:STDOUT:   %tuple.289: %tuple.type.315 = tuple_value (%V1, %V2) [symbolic]
// CHECK:STDOUT:   %tuple.type.d18: type = tuple_type (%V1, %V2) [symbolic]
// CHECK:STDOUT:   %A.type.72d: type = facet_type <@A, @A(%W)> [symbolic]
// CHECK:STDOUT:   %.819: <witness> = impl_self_witness %tuple.type.d18, @A, @A(%W) [symbolic]
// CHECK:STDOUT:   %A.impl_witness.221: <witness> = impl_witness @tuple.type.as.A.impl.%A.impl_witness_table, @tuple.type.as.A.impl(%V1, %V2, %W) [symbolic]
// CHECK:STDOUT:   %Self.f64: %A.type.72d = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %A.WithSelf.F.type.ef9: type = fn_type @A.WithSelf.F, @A.WithSelf(%W, %Self.934) [symbolic]
// CHECK:STDOUT:   %A.WithSelf.F.3e7: %A.WithSelf.F.type.ef9 = struct_value () [symbolic]
// CHECK:STDOUT:   %A.assoc_type.819: type = assoc_entity_type @A, @A(%W) [symbolic]
// CHECK:STDOUT:   %assoc0.529: %A.assoc_type.819 = assoc_entity element0, @A.WithSelf.%A.WithSelf.F.decl [symbolic]
// CHECK:STDOUT:   %require_complete.846: <witness> = require_complete_type %A.type.72d [symbolic]
// CHECK:STDOUT:   %U.patt.3b7: %pattern_type.e48 = symbolic_binding_pattern U, 3 [symbolic]
// CHECK:STDOUT:   %U.800: type = symbolic_binding U, 3 [symbolic]
// CHECK:STDOUT:   %pattern_type.332: type = pattern_type %U.800 [symbolic]
// CHECK:STDOUT:   %u.param_patt.b28: %pattern_type.332 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %u.patt.256: %pattern_type.332 = wrapper_binding_pattern u, %u.param_patt.b28 [symbolic]
// CHECK:STDOUT:   %tuple.type.ad5: type = tuple_type (type, %tuple.type.315, type) [concrete]
// CHECK:STDOUT:   %tuple.726: %tuple.type.ad5 = tuple_value (%W, %tuple.289, %U.800) [symbolic]
// CHECK:STDOUT:   %tuple.type.d16: type = tuple_type (%W, %tuple.type.d18, %U.800) [symbolic]
// CHECK:STDOUT:   %.c52: Core.Form = init_form %tuple.type.d16 [symbolic]
// CHECK:STDOUT:   %pattern_type.cbb: type = pattern_type %tuple.type.d16 [symbolic]
// CHECK:STDOUT:   %return.param_patt.328: %pattern_type.cbb = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.f7e: %pattern_type.cbb = return_slot_pattern %return.param_patt.328, %tuple.type.d16 [symbolic]
// CHECK:STDOUT:   %tuple.type.as.A.impl.F.type.d6a: type = fn_type @tuple.type.as.A.impl.F, @tuple.type.as.A.impl(%V1, %V2, %W) [symbolic]
// CHECK:STDOUT:   %tuple.type.as.A.impl.F.86d: %tuple.type.as.A.impl.F.type.d6a = struct_value () [symbolic]
// CHECK:STDOUT:   %A.facet.772: %A.type.72d = facet_value %tuple.type.d18, (%A.impl_witness.221) [symbolic]
// CHECK:STDOUT:   %A.WithSelf.F.type.3e6: type = fn_type @A.WithSelf.F, @A.WithSelf(%W, %A.facet.772) [symbolic]
// CHECK:STDOUT:   %A.WithSelf.F.e84: %A.WithSelf.F.type.3e6 = struct_value () [symbolic]
// CHECK:STDOUT:   %tuple.type.f80: type = tuple_type (type, %A.type.72d, type) [symbolic]
// CHECK:STDOUT:   %tuple.16c: %tuple.type.f80 = tuple_value (%W, %A.facet.772, %U.800) [symbolic]
// CHECK:STDOUT:   %require_complete.997: <witness> = require_complete_type %U.800 [symbolic]
// CHECK:STDOUT:   %require_complete.923: <witness> = require_complete_type %tuple.type.d16 [symbolic]
// CHECK:STDOUT:   %tuple.type.as.A.impl.F.specific_fn.842: <specific function> = specific_function %tuple.type.as.A.impl.F.86d, @tuple.type.as.A.impl.F(%V1, %V2, %W, %U.800) [symbolic]
// CHECK:STDOUT:   %Call.type: type = fn_type @Call [concrete]
// CHECK:STDOUT:   %Call: %Call.type = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.002: %tuple.type.315 = tuple_value (%Y1, %Y2) [concrete]
// CHECK:STDOUT:   %tuple.type.59f: type = tuple_type (%Y1, %Y2) [concrete]
// CHECK:STDOUT:   %A.type.e9b: type = facet_type <@A, @A(%X)> [concrete]
// CHECK:STDOUT:   %.5e8: <witness> = impl_self_witness %tuple.type.59f, @A, @A(%X) [symbolic_self]
// CHECK:STDOUT:   %A.impl_witness.dc7: <witness> = impl_witness @tuple.type.as.A.impl.%A.impl_witness_table, @tuple.type.as.A.impl(%Y1, %Y2, %X) [concrete]
// CHECK:STDOUT:   %A.facet.424: %A.type.e9b = facet_value %tuple.type.59f, (%A.impl_witness.dc7) [concrete]
// CHECK:STDOUT:   %Self.33e: %A.type.e9b = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %A.WithSelf.F.type.7c0: type = fn_type @A.WithSelf.F, @A.WithSelf(%X, %Self.934) [symbolic]
// CHECK:STDOUT:   %A.WithSelf.F.ca9: %A.WithSelf.F.type.7c0 = struct_value () [symbolic]
// CHECK:STDOUT:   %A.assoc_type.7e3: type = assoc_entity_type @A, @A(%X) [concrete]
// CHECK:STDOUT:   %assoc0.740: %A.assoc_type.7e3 = assoc_entity element0, @A.WithSelf.%A.WithSelf.F.decl [concrete]
// CHECK:STDOUT:   %A.WithSelf.F.type.be8: type = fn_type @A.WithSelf.F, @A.WithSelf(%X, %A.facet.424) [concrete]
// CHECK:STDOUT:   %A.WithSelf.F.0f9: %A.WithSelf.F.type.be8 = struct_value () [concrete]
// CHECK:STDOUT:   %.8bd: type = fn_type_with_self_type %A.WithSelf.F.type.be8, %A.facet.424 [concrete]
// CHECK:STDOUT:   %complete_type.981: <witness> = complete_type_witness %A.type.e9b [concrete]
// CHECK:STDOUT:   %tuple.type.as.A.impl.F.type.3b5: type = fn_type @tuple.type.as.A.impl.F, @tuple.type.as.A.impl(%Y1, %Y2, %X) [concrete]
// CHECK:STDOUT:   %tuple.type.as.A.impl.F.ed7: %tuple.type.as.A.impl.F.type.3b5 = struct_value () [concrete]
// CHECK:STDOUT:   %empty_struct: %empty_struct_type = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.34e: type = pattern_type %Z [concrete]
// CHECK:STDOUT:   %u.param_patt.a3e: %pattern_type.34e = value_param_pattern [concrete]
// CHECK:STDOUT:   %u.patt.5d3: %pattern_type.34e = wrapper_binding_pattern u, %u.param_patt.a3e [concrete]
// CHECK:STDOUT:   %tuple.37a: %tuple.type.ad5 = tuple_value (%X, %tuple.002, %Z) [concrete]
// CHECK:STDOUT:   %tuple.type.d40: type = tuple_type (%X, %tuple.type.59f, %Z) [concrete]
// CHECK:STDOUT:   %.1a9: Core.Form = init_form %tuple.type.d40 [concrete]
// CHECK:STDOUT:   %pattern_type.6a8: type = pattern_type %tuple.type.d40 [concrete]
// CHECK:STDOUT:   %return.param_patt.fb7: %pattern_type.6a8 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.bad: %pattern_type.6a8 = return_slot_pattern %return.param_patt.fb7, %tuple.type.d40 [concrete]
// CHECK:STDOUT:   %tuple.type.as.A.impl.F.specific_fn.9f5: <specific function> = specific_function %tuple.type.as.A.impl.F.ed7, @tuple.type.as.A.impl.F(%Y1, %Y2, %X, %Z) [concrete]
// CHECK:STDOUT:   %Z.val: %Z = struct_value () [concrete]
// CHECK:STDOUT:   %.7dc: ref %Z = temporary invalid, %Z.val [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.5: type = fn_type @SubobjectDestroy.WithSelf.Op.loc24_39.5 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.5: %SubobjectDestroy.WithSelf.Op.type.2cb159.5 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.5: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.5), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.299: %SubobjectDestroy.type = facet_value %tuple.type.59f, (%custom_witness.d60edf.5) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.1ef: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.299) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.7: type = fn_type @SubobjectDestroy.WithSelf.Op.loc24_39.7 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.7: %SubobjectDestroy.WithSelf.Op.type.2cb159.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.7: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.7), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.d8c: %SubobjectDestroy.type = facet_value %tuple.type.d40, (%custom_witness.d60edf.7) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.dc9: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.d8c) [concrete]
// CHECK:STDOUT:   %complete_type.8f6: <witness> = complete_type_witness %tuple.type.d40 [concrete]
// CHECK:STDOUT:   %BitAndWith.type.a06: type = generic_interface_type @BitAndWith [concrete]
// CHECK:STDOUT:   %BitAndWith.generic: %BitAndWith.type.a06 = struct_value () [concrete]
// CHECK:STDOUT:   %BitAndWith.type.968: type = facet_type <@BitAndWith, @BitAndWith(type)> [concrete]
// CHECK:STDOUT:   %BitAndWith.impl_witness: <witness> = impl_witness imports.%BitAndWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %BitAndWith.facet: %BitAndWith.type.968 = facet_value type, (%BitAndWith.impl_witness) [concrete]
// CHECK:STDOUT:   %BitAndWith.WithSelf.Op.type.cc7: type = fn_type @BitAndWith.WithSelf.Op, @BitAndWith.WithSelf(type, %BitAndWith.facet) [concrete]
// CHECK:STDOUT:   %.b2b: type = fn_type_with_self_type %BitAndWith.WithSelf.Op.type.cc7, %BitAndWith.facet [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op.type: type = fn_type @type.as.BitAndWith.impl.Op [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op: %type.as.BitAndWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op.bound: <bound method> = bound_method %A.type.e9b, %type.as.BitAndWith.impl.Op [concrete]
// CHECK:STDOUT:   %facet_type.93e: type = facet_type <@A, @A(%X) & @Destroy> [concrete]
// CHECK:STDOUT:   %pattern_type.0de: type = pattern_type %facet_type.93e [concrete]
// CHECK:STDOUT:   %T.patt.bb2: %pattern_type.0de = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.93e: %facet_type.93e = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %CallGeneric.type: type = fn_type @CallGeneric [concrete]
// CHECK:STDOUT:   %CallGeneric: %CallGeneric.type = struct_value () [concrete]
// CHECK:STDOUT:   %A.WithSelf.F.type.16e: type = fn_type @A.WithSelf.F, @A.WithSelf(%X, %T.93e) [symbolic]
// CHECK:STDOUT:   %A.WithSelf.F.a4d: %A.WithSelf.F.type.16e = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.802: type = facet_access_type %T.93e [symbolic]
// CHECK:STDOUT:   %A.lookup_impl_witness: <witness> = lookup_impl_witness %T.93e, @A, @A(%X) [symbolic]
// CHECK:STDOUT:   %A.facet.76d: %A.type.e9b = facet_value %T.as_type.802, (%A.lookup_impl_witness) [symbolic]
// CHECK:STDOUT:   %A.WithSelf.F.type.251: type = fn_type @A.WithSelf.F, @A.WithSelf(%X, %A.facet.76d) [symbolic]
// CHECK:STDOUT:   %A.WithSelf.F.276: %A.WithSelf.F.type.251 = struct_value () [symbolic]
// CHECK:STDOUT:   %.f69: type = fn_type_with_self_type %A.WithSelf.F.type.251, %A.facet.76d [symbolic]
// CHECK:STDOUT:   %impl.elem0.ca8: %.f69 = impl_witness_access %A.lookup_impl_witness, element0 [symbolic]
// CHECK:STDOUT:   %tuple.type.c5f: type = tuple_type (type, %A.type.e9b, type) [concrete]
// CHECK:STDOUT:   %tuple.d9d: %tuple.type.c5f = tuple_value (%X, %A.facet.76d, %Z) [symbolic]
// CHECK:STDOUT:   %tuple.type.60f: type = tuple_type (%X, %T.as_type.802, %Z) [symbolic]
// CHECK:STDOUT:   %.4b0: Core.Form = init_form %tuple.type.60f [symbolic]
// CHECK:STDOUT:   %pattern_type.e6a: type = pattern_type %tuple.type.60f [symbolic]
// CHECK:STDOUT:   %return.param_patt.8d9: %pattern_type.e6a = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.a96: %pattern_type.e6a = return_slot_pattern %return.param_patt.8d9, %tuple.type.60f [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.04f: <specific function> = specific_impl_function %impl.elem0.ca8, @A.WithSelf.F(%X, %A.facet.76d, %Z) [symbolic]
// CHECK:STDOUT:   %require_complete.958: <witness> = require_complete_type %tuple.type.60f [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.a44: <witness> = lookup_impl_witness %tuple.type.60f, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.dd5: <witness> = lookup_impl_witness %tuple.type.60f, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.e84: %Destroy.type = facet_value %tuple.type.60f, (%SubobjectDestroy.lookup_impl_witness.a44, %DestroyImpl.lookup_impl_witness.dd5) [symbolic]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.e7c: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.e84) [symbolic]
// CHECK:STDOUT:   %CallIndirect.type: type = fn_type @CallIndirect [concrete]
// CHECK:STDOUT:   %CallIndirect: %CallIndirect.type = struct_value () [concrete]
// CHECK:STDOUT:   %facet_value: %facet_type.93e = facet_value %tuple.type.59f, (%A.impl_witness.dc7, %custom_witness.d60edf.5, %DestroyImpl.impl_witness.1ef) [concrete]
// CHECK:STDOUT:   %CallGeneric.specific_fn: <specific function> = specific_function %CallGeneric, @CallGeneric(%facet_value) [concrete]
// CHECK:STDOUT:   %tuple.f37: %tuple.type.c5f = tuple_value (%X, %A.facet.424, %Z) [concrete]
// CHECK:STDOUT:   %Destroy.facet.538: %Destroy.type = facet_value %tuple.type.d40, (%custom_witness.d60edf.7, %DestroyImpl.impl_witness.dc9) [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.0f3: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.538) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .Destroy = %Core.Destroy
// CHECK:STDOUT:     .BitAndWith = %Core.BitAndWith
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/parts/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/parts/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.25a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.25a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.Destroy: type = import_ref Core//prelude/parts/destroy, Destroy, loaded [concrete = constants.%Destroy.type]
// CHECK:STDOUT:   %Core.BitAndWith: %BitAndWith.type.a06 = import_ref Core//prelude/parts/as, BitAndWith, loaded [concrete = constants.%BitAndWith.generic]
// CHECK:STDOUT:   %Core.import_ref.ed7: %type.as.BitAndWith.impl.Op.type = import_ref Core//prelude/parts/as, loc{{\d+_\d+}}, loaded [concrete = constants.%type.as.BitAndWith.impl.Op]
// CHECK:STDOUT:   %BitAndWith.impl_witness_table = impl_witness_table (%Core.import_ref.ed7), @type.as.BitAndWith.impl [concrete]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/parts/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   package: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .Core = imports.%Core
// CHECK:STDOUT:     .A = %A.decl
// CHECK:STDOUT:     .X = %X.decl
// CHECK:STDOUT:     .Y1 = %Y1.decl
// CHECK:STDOUT:     .Y2 = %Y2.decl
// CHECK:STDOUT:     .Z = %Z.decl
// CHECK:STDOUT:     .Call = %Call.decl
// CHECK:STDOUT:     .CallGeneric = %CallGeneric.decl
// CHECK:STDOUT:     .CallIndirect = %CallIndirect.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import = import Core
// CHECK:STDOUT:   %A.decl: %A.type.55a = interface_decl @A [concrete = constants.%A.generic] {
// CHECK:STDOUT:     %T.patt.loc5_14.1: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc5_14.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc5_16.1: type = splice_block %.loc5_16.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc5_16.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc5_14.2: type = symbolic_binding T, 0 [symbolic = %T.loc5_14.1 (constants.%T.d9f)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %X.decl: type = class_decl @X [concrete = constants.%X] {} {}
// CHECK:STDOUT:   %Y1.decl: type = class_decl @Y1 [concrete = constants.%Y1] {} {}
// CHECK:STDOUT:   %Y2.decl: type = class_decl @Y2 [concrete = constants.%Y2] {} {}
// CHECK:STDOUT:   %Z.decl: type = class_decl @Z [concrete = constants.%Z] {} {}
// CHECK:STDOUT:   impl_decl @tuple.type.as.A.impl [concrete] {
// CHECK:STDOUT:     %V1.patt.loc14_16.1: %pattern_type.e48 = symbolic_binding_pattern V1, 0 [symbolic = %V1.patt.loc14_16.2 (constants.%V1.patt)]
// CHECK:STDOUT:     %V2.patt.loc14_26.1: %pattern_type.e48 = symbolic_binding_pattern V2, 1 [symbolic = %V2.patt.loc14_26.2 (constants.%V2.patt)]
// CHECK:STDOUT:     %W.patt.loc14_35.1: %pattern_type.e48 = symbolic_binding_pattern W, 2 [symbolic = %W.patt.loc14_35.2 (constants.%W.patt)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %V1.ref: type = name_ref V1, %V1.loc14_16.2 [symbolic = %V1.loc14_16.1 (constants.%V1)]
// CHECK:STDOUT:     %V2.ref: type = name_ref V2, %V2.loc14_26.2 [symbolic = %V2.loc14_26.1 (constants.%V2)]
// CHECK:STDOUT:     %.loc14_50.1: %tuple.type.315 = tuple_literal (%V1.ref, %V2.ref) [symbolic = %tuple (constants.%tuple.289)]
// CHECK:STDOUT:     %.loc14_50.2: type = converted %.loc14_50.1, constants.%tuple.type.d18 [symbolic = %tuple.type (constants.%tuple.type.d18)]
// CHECK:STDOUT:     %A.ref: %A.type.55a = name_ref A, file.%A.decl [concrete = constants.%A.generic]
// CHECK:STDOUT:     %W.ref: type = name_ref W, %W.loc14_35.2 [symbolic = %W.loc14_35.1 (constants.%W)]
// CHECK:STDOUT:     %A.type.loc14_58.2: type = facet_type <@A, @A(constants.%W)> [symbolic = %A.type.loc14_58.1 (constants.%A.type.72d)]
// CHECK:STDOUT:     %.loc14_18.1: type = splice_block %.loc14_18.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen.loc14_16: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc14_18.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %V1.loc14_16.2: type = symbolic_binding V1, 0 [symbolic = %V1.loc14_16.1 (constants.%V1)]
// CHECK:STDOUT:     %.loc14_28.1: type = splice_block %.loc14_28.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen.loc14_26: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc14_28.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %V2.loc14_26.2: type = symbolic_binding V2, 1 [symbolic = %V2.loc14_26.1 (constants.%V2)]
// CHECK:STDOUT:     %.loc14_37.1: type = splice_block %.loc14_37.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen.loc14_35: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc14_37.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %W.loc14_35.2: type = symbolic_binding W, 2 [symbolic = %W.loc14_35.1 (constants.%W)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc14: <witness> = impl_self_witness @tuple.type.as.A.impl.%.loc14_50.2, @A, @A(constants.%W) [symbolic = @tuple.type.as.A.impl.%.loc14_60 (constants.%.819)]
// CHECK:STDOUT:   %Call.decl: %Call.type = fn_decl @Call [concrete = constants.%Call] {} {}
// CHECK:STDOUT:   %CallGeneric.decl: %CallGeneric.type = fn_decl @CallGeneric [concrete = constants.%CallGeneric] {
// CHECK:STDOUT:     %T.patt.loc27_25.1: %pattern_type.0de = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc27_25.2 (constants.%T.patt.bb2)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc27_32.1: type = splice_block %.loc27_32.3 [concrete = constants.%facet_type.93e] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %A.ref: %A.type.55a = name_ref A, file.%A.decl [concrete = constants.%A.generic]
// CHECK:STDOUT:       %X.ref: type = name_ref X, file.%X.decl [concrete = constants.%X]
// CHECK:STDOUT:       %A.type: type = facet_type <@A, @A(constants.%X)> [concrete = constants.%A.type.e9b]
// CHECK:STDOUT:       %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Destroy.ref: type = name_ref Destroy, imports.%Core.Destroy [concrete = constants.%Destroy.type]
// CHECK:STDOUT:       %impl.elem0.loc27: %.b2b = impl_witness_access constants.%BitAndWith.impl_witness, element0 [concrete = constants.%type.as.BitAndWith.impl.Op]
// CHECK:STDOUT:       %bound_method: <bound method> = bound_method %A.type, %impl.elem0.loc27 [concrete = constants.%type.as.BitAndWith.impl.Op.bound]
// CHECK:STDOUT:       %type.as.BitAndWith.impl.Op.call: init type = call %bound_method(%A.type, %Destroy.ref) [concrete = constants.%facet_type.93e]
// CHECK:STDOUT:       %.loc27_32.2: type = value_of_initializer %type.as.BitAndWith.impl.Op.call [concrete = constants.%facet_type.93e]
// CHECK:STDOUT:       %.loc27_32.3: type = converted %type.as.BitAndWith.impl.Op.call, %.loc27_32.2 [concrete = constants.%facet_type.93e]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc27_25.2: %facet_type.93e = symbolic_binding T, 0 [symbolic = %T.loc27_25.1 (constants.%T.93e)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %CallIndirect.decl: %CallIndirect.type = fn_decl @CallIndirect [concrete = constants.%CallIndirect] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic interface @A(%T.loc5_14.2: type) {
// CHECK:STDOUT:   %T.patt.loc5_14.2: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc5_14.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:   %T.loc5_14.1: type = symbolic_binding T, 0 [symbolic = %T.loc5_14.1 (constants.%T.d9f)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %A.type: type = facet_type <@A, @A(%T.loc5_14.1)> [symbolic = %A.type (constants.%A.type.ef8)]
// CHECK:STDOUT:   %Self.loc5_22.2: @A.%A.type (%A.type.ef8) = symbolic_binding Self, 1 [symbolic = %Self.loc5_22.2 (constants.%Self.934)]
// CHECK:STDOUT:
// CHECK:STDOUT:   interface {
// CHECK:STDOUT:     %Self.loc5_22.1: @A.%A.type (%A.type.ef8) = symbolic_binding Self, 1 [symbolic = %Self.loc5_22.2 (constants.%Self.934)]
// CHECK:STDOUT:     %A.WithSelf.decl = interface_with_self_decl @A [concrete]
// CHECK:STDOUT:
// CHECK:STDOUT:   !with Self:
// CHECK:STDOUT:     %A.WithSelf.F.decl: @A.WithSelf.%A.WithSelf.F.type (%A.WithSelf.F.type.c7e) = fn_decl @A.WithSelf.F [symbolic = @A.WithSelf.%A.WithSelf.F (constants.%A.WithSelf.F.ed8)] {
// CHECK:STDOUT:       %U.patt.loc6_17.1: %pattern_type.e48 = symbolic_binding_pattern U, 2 [symbolic = %U.patt.loc6_17.2 (constants.%U.patt.d13)]
// CHECK:STDOUT:       %u.param_patt.loc6_26.1: @A.WithSelf.F.%pattern_type.loc6_26 (%pattern_type.533) = value_param_pattern [symbolic = %u.param_patt.loc6_26.2 (constants.%u.param_patt.e7e)]
// CHECK:STDOUT:       %u.patt.loc6_26.1: @A.WithSelf.F.%pattern_type.loc6_26 (%pattern_type.533) = wrapper_binding_pattern u, %u.param_patt.loc6_26.1 [symbolic = %u.patt.loc6_26.2 (constants.%u.patt.487)]
// CHECK:STDOUT:       %return.param_patt.loc6_45.1: @A.WithSelf.F.%pattern_type.loc6_45 (%pattern_type.6ba) = out_param_pattern [symbolic = %return.param_patt.loc6_45.2 (constants.%return.param_patt.6cd)]
// CHECK:STDOUT:       %return.patt.loc6_31.1: @A.WithSelf.F.%pattern_type.loc6_45 (%pattern_type.6ba) = return_slot_pattern %return.param_patt.loc6_45.1, %.loc6_45.4 [symbolic = %return.patt.loc6_31.2 (constants.%return.patt.5cf)]
// CHECK:STDOUT:     } {
// CHECK:STDOUT:       %.loc6_35: type = specific_constant @A.%T.loc5_14.2, @A(constants.%T.d9f) [symbolic = %T (constants.%T.d9f)]
// CHECK:STDOUT:       %T.ref: type = name_ref T, %.loc6_35 [symbolic = %T (constants.%T.d9f)]
// CHECK:STDOUT:       %.loc6_38: @A.WithSelf.F.%A.type (%A.type.ef8) = specific_constant @A.%Self.loc5_22.1, @A(constants.%T.d9f) [symbolic = %Self (constants.%Self.934)]
// CHECK:STDOUT:       %Self.ref: @A.WithSelf.F.%A.type (%A.type.ef8) = name_ref Self, %.loc6_38 [symbolic = %Self (constants.%Self.934)]
// CHECK:STDOUT:       %U.ref.loc6_44: type = name_ref U, %U.loc6_17.2 [symbolic = %U.loc6_17.1 (constants.%U.63a)]
// CHECK:STDOUT:       %.loc6_45.2: @A.WithSelf.F.%tuple.type.loc6_45.1 (%tuple.type.0a2) = tuple_literal (%T.ref, %Self.ref, %U.ref.loc6_44) [symbolic = %tuple (constants.%tuple.d59)]
// CHECK:STDOUT:       %Self.as_type.loc6_45.2: type = facet_access_type constants.%Self.934 [symbolic = %Self.as_type.loc6_45.1 (constants.%Self.as_type.c02)]
// CHECK:STDOUT:       %.loc6_45.3: type = converted constants.%Self.934, %Self.as_type.loc6_45.2 [symbolic = %Self.as_type.loc6_45.1 (constants.%Self.as_type.c02)]
// CHECK:STDOUT:       %.loc6_45.4: type = converted %.loc6_45.2, constants.%tuple.type.766 [symbolic = %tuple.type.loc6_45.2 (constants.%tuple.type.766)]
// CHECK:STDOUT:       %.loc6_45.5: Core.Form = init_form %.loc6_45.4 [symbolic = %.loc6_45.1 (constants.%.07e)]
// CHECK:STDOUT:       %.loc6_19.1: type = splice_block %.loc6_19.2 [concrete = type] {
// CHECK:STDOUT:         %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:         %.loc6_19.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %U.loc6_17.2: type = symbolic_binding U, 2 [symbolic = %U.loc6_17.1 (constants.%U.63a)]
// CHECK:STDOUT:       %u.param: @A.WithSelf.F.%U.loc6_17.1 (%U.63a) = value_param call_param0
// CHECK:STDOUT:       %U.ref.loc6_28: type = name_ref U, %U.loc6_17.2 [symbolic = %U.loc6_17.1 (constants.%U.63a)]
// CHECK:STDOUT:       %u: @A.WithSelf.F.%U.loc6_17.1 (%U.63a) = wrapper_binding u, %u.param
// CHECK:STDOUT:       %return.param: ref @A.WithSelf.F.%tuple.type.loc6_45.2 (%tuple.type.766) = out_param call_param1
// CHECK:STDOUT:       %return: ref @A.WithSelf.F.%tuple.type.loc6_45.2 (%tuple.type.766) = return_slot %return.param
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %assoc0.loc6_46.1: @A.WithSelf.%A.assoc_type (%A.assoc_type.493) = assoc_entity element0, %A.WithSelf.F.decl [symbolic = %assoc0.loc6_46.2 (constants.%assoc0.408)]
// CHECK:STDOUT:
// CHECK:STDOUT:   !members:
// CHECK:STDOUT:     .Self = %Self.loc5_22.1
// CHECK:STDOUT:     .T = <poisoned>
// CHECK:STDOUT:     .T = <poisoned>
// CHECK:STDOUT:     .F = @A.WithSelf.%assoc0.loc6_46.1
// CHECK:STDOUT:     .W = <poisoned>
// CHECK:STDOUT:     .V1 = <poisoned>
// CHECK:STDOUT:     .V2 = <poisoned>
// CHECK:STDOUT:     witness = (@A.WithSelf.%A.WithSelf.F.decl)
// CHECK:STDOUT:
// CHECK:STDOUT:   !requires:
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic impl @tuple.type.as.A.impl(%V1.loc14_16.2: type, %V2.loc14_26.2: type, %W.loc14_35.2: type) {
// CHECK:STDOUT:   %V1.patt.loc14_16.2: %pattern_type.e48 = symbolic_binding_pattern V1, 0 [symbolic = %V1.patt.loc14_16.2 (constants.%V1.patt)]
// CHECK:STDOUT:   %V1.loc14_16.1: type = symbolic_binding V1, 0 [symbolic = %V1.loc14_16.1 (constants.%V1)]
// CHECK:STDOUT:   %V2.patt.loc14_26.2: %pattern_type.e48 = symbolic_binding_pattern V2, 1 [symbolic = %V2.patt.loc14_26.2 (constants.%V2.patt)]
// CHECK:STDOUT:   %V2.loc14_26.1: type = symbolic_binding V2, 1 [symbolic = %V2.loc14_26.1 (constants.%V2)]
// CHECK:STDOUT:   %W.patt.loc14_35.2: %pattern_type.e48 = symbolic_binding_pattern W, 2 [symbolic = %W.patt.loc14_35.2 (constants.%W.patt)]
// CHECK:STDOUT:   %W.loc14_35.1: type = symbolic_binding W, 2 [symbolic = %W.loc14_35.1 (constants.%W)]
// CHECK:STDOUT:   %tuple: %tuple.type.315 = tuple_value (%V1.loc14_16.1, %V2.loc14_26.1) [symbolic = %tuple (constants.%tuple.289)]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%V1.loc14_16.1, %V2.loc14_26.1) [symbolic = %tuple.type (constants.%tuple.type.d18)]
// CHECK:STDOUT:   %A.type.loc14_58.1: type = facet_type <@A, @A(%W.loc14_35.1)> [symbolic = %A.type.loc14_58.1 (constants.%A.type.72d)]
// CHECK:STDOUT:   %.loc14_60: <witness> = impl_self_witness %tuple.type, @A, @A(%W.loc14_35.1) [symbolic = %.loc14_60 (constants.%.819)]
// CHECK:STDOUT:   %A.impl_witness.loc14_60.2: <witness> = impl_witness %A.impl_witness_table, @tuple.type.as.A.impl(%V1.loc14_16.1, %V2.loc14_26.1, %W.loc14_35.1) [symbolic = %A.impl_witness.loc14_60.2 (constants.%A.impl_witness.221)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %A.type.loc14_58.1 [symbolic = %require_complete (constants.%require_complete.846)]
// CHECK:STDOUT:   %tuple.type.as.A.impl.F.type: type = fn_type @tuple.type.as.A.impl.F, @tuple.type.as.A.impl(%V1.loc14_16.1, %V2.loc14_26.1, %W.loc14_35.1) [symbolic = %tuple.type.as.A.impl.F.type (constants.%tuple.type.as.A.impl.F.type.d6a)]
// CHECK:STDOUT:   %tuple.type.as.A.impl.F: @tuple.type.as.A.impl.%tuple.type.as.A.impl.F.type (%tuple.type.as.A.impl.F.type.d6a) = struct_value () [symbolic = %tuple.type.as.A.impl.F (constants.%tuple.type.as.A.impl.F.86d)]
// CHECK:STDOUT:
// CHECK:STDOUT:   impl: %.loc14_50.2 as %A.type.loc14_58.2 {
// CHECK:STDOUT:     %tuple.type.as.A.impl.F.decl: @tuple.type.as.A.impl.%tuple.type.as.A.impl.F.type (%tuple.type.as.A.impl.F.type.d6a) = fn_decl @tuple.type.as.A.impl.F [symbolic = @tuple.type.as.A.impl.%tuple.type.as.A.impl.F (constants.%tuple.type.as.A.impl.F.86d)] {
// CHECK:STDOUT:       %U.patt.loc17_17.1: %pattern_type.e48 = symbolic_binding_pattern U, 3 [symbolic = %U.patt.loc17_17.2 (constants.%U.patt.3b7)]
// CHECK:STDOUT:       %u.param_patt.loc17_26.1: @tuple.type.as.A.impl.F.%pattern_type.loc17_26 (%pattern_type.332) = value_param_pattern [symbolic = %u.param_patt.loc17_26.2 (constants.%u.param_patt.b28)]
// CHECK:STDOUT:       %u.patt.loc17_26.1: @tuple.type.as.A.impl.F.%pattern_type.loc17_26 (%pattern_type.332) = wrapper_binding_pattern u, %u.param_patt.loc17_26.1 [symbolic = %u.patt.loc17_26.2 (constants.%u.patt.256)]
// CHECK:STDOUT:       %return.param_patt.loc17_49.1: @tuple.type.as.A.impl.F.%pattern_type.loc17_49 (%pattern_type.cbb) = out_param_pattern [symbolic = %return.param_patt.loc17_49.2 (constants.%return.param_patt.328)]
// CHECK:STDOUT:       %return.patt.loc17_31.1: @tuple.type.as.A.impl.F.%pattern_type.loc17_49 (%pattern_type.cbb) = return_slot_pattern %return.param_patt.loc17_49.1, %.loc17_49.5 [symbolic = %return.patt.loc17_31.2 (constants.%return.patt.f7e)]
// CHECK:STDOUT:     } {
// CHECK:STDOUT:       %.loc17_35: type = specific_constant @tuple.type.as.A.impl.%W.loc14_35.2, @tuple.type.as.A.impl(constants.%V1, constants.%V2, constants.%W) [symbolic = %W (constants.%W)]
// CHECK:STDOUT:       %W.ref: type = name_ref W, %.loc17_35 [symbolic = %W (constants.%W)]
// CHECK:STDOUT:       %.loc17_39: type = specific_constant @tuple.type.as.A.impl.%V1.loc14_16.2, @tuple.type.as.A.impl(constants.%V1, constants.%V2, constants.%W) [symbolic = %V1 (constants.%V1)]
// CHECK:STDOUT:       %V1.ref: type = name_ref V1, %.loc17_39 [symbolic = %V1 (constants.%V1)]
// CHECK:STDOUT:       %.loc17_43: type = specific_constant @tuple.type.as.A.impl.%V2.loc14_26.2, @tuple.type.as.A.impl(constants.%V1, constants.%V2, constants.%W) [symbolic = %V2 (constants.%V2)]
// CHECK:STDOUT:       %V2.ref: type = name_ref V2, %.loc17_43 [symbolic = %V2 (constants.%V2)]
// CHECK:STDOUT:       %.loc17_45: %tuple.type.315 = tuple_literal (%V1.ref, %V2.ref) [symbolic = %tuple.loc17_45 (constants.%tuple.289)]
// CHECK:STDOUT:       %U.ref.loc17_48: type = name_ref U, %U.loc17_17.2 [symbolic = %U.loc17_17.1 (constants.%U.800)]
// CHECK:STDOUT:       %.loc17_49.3: %tuple.type.ad5 = tuple_literal (%W.ref, %.loc17_45, %U.ref.loc17_48) [symbolic = %tuple.loc17_49 (constants.%tuple.726)]
// CHECK:STDOUT:       %.loc17_49.4: type = converted constants.%tuple.289, constants.%tuple.type.d18 [symbolic = %tuple.type.loc17_49.1 (constants.%tuple.type.d18)]
// CHECK:STDOUT:       %.loc17_49.5: type = converted %.loc17_49.3, constants.%tuple.type.d16 [symbolic = %tuple.type.loc17_49.2 (constants.%tuple.type.d16)]
// CHECK:STDOUT:       %.loc17_49.6: Core.Form = init_form %.loc17_49.5 [symbolic = %.loc17_49.2 (constants.%.c52)]
// CHECK:STDOUT:       %.loc17_19.1: type = splice_block %.loc17_19.2 [concrete = type] {
// CHECK:STDOUT:         %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:         %.loc17_19.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %U.loc17_17.2: type = symbolic_binding U, 3 [symbolic = %U.loc17_17.1 (constants.%U.800)]
// CHECK:STDOUT:       %u.param: @tuple.type.as.A.impl.F.%U.loc17_17.1 (%U.800) = value_param call_param0
// CHECK:STDOUT:       %U.ref.loc17_28: type = name_ref U, %U.loc17_17.2 [symbolic = %U.loc17_17.1 (constants.%U.800)]
// CHECK:STDOUT:       %u: @tuple.type.as.A.impl.F.%U.loc17_17.1 (%U.800) = wrapper_binding u, %u.param
// CHECK:STDOUT:       %return.param: ref @tuple.type.as.A.impl.F.%tuple.type.loc17_49.2 (%tuple.type.d16) = out_param call_param1
// CHECK:STDOUT:       %return: ref @tuple.type.as.A.impl.F.%tuple.type.loc17_49.2 (%tuple.type.d16) = return_slot %return.param
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %A.impl_witness_table = impl_witness_table (%tuple.type.as.A.impl.F.decl), @tuple.type.as.A.impl [concrete]
// CHECK:STDOUT:     %A.impl_witness.loc14_60.1: <witness> = impl_witness %A.impl_witness_table, @tuple.type.as.A.impl(constants.%V1, constants.%V2, constants.%W) [symbolic = %A.impl_witness.loc14_60.2 (constants.%A.impl_witness.221)]
// CHECK:STDOUT:
// CHECK:STDOUT:   !members:
// CHECK:STDOUT:     .W = <poisoned>
// CHECK:STDOUT:     .V1 = <poisoned>
// CHECK:STDOUT:     .V2 = <poisoned>
// CHECK:STDOUT:     .F = %tuple.type.as.A.impl.F.decl
// CHECK:STDOUT:     extend %A.type.loc14_58.2
// CHECK:STDOUT:     witness = %A.impl_witness.loc14_60.1
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @X {
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%empty_struct_type [concrete = constants.%complete_type.357]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%X
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Y1 {
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%empty_struct_type [concrete = constants.%complete_type.357]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Y1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Y2 {
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%empty_struct_type [concrete = constants.%complete_type.357]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Y2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Z {
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%empty_struct_type [concrete = constants.%complete_type.357]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Z
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @A.WithSelf.F(@A.%T.loc5_14.2: type, @A.%Self.loc5_22.1: @A.%A.type (%A.type.ef8), %U.loc6_17.2: type) {
// CHECK:STDOUT:   %U.patt.loc6_17.2: %pattern_type.e48 = symbolic_binding_pattern U, 2 [symbolic = %U.patt.loc6_17.2 (constants.%U.patt.d13)]
// CHECK:STDOUT:   %U.loc6_17.1: type = symbolic_binding U, 2 [symbolic = %U.loc6_17.1 (constants.%U.63a)]
// CHECK:STDOUT:   %pattern_type.loc6_26: type = pattern_type %U.loc6_17.1 [symbolic = %pattern_type.loc6_26 (constants.%pattern_type.533)]
// CHECK:STDOUT:   %u.param_patt.loc6_26.2: @A.WithSelf.F.%pattern_type.loc6_26 (%pattern_type.533) = value_param_pattern [symbolic = %u.param_patt.loc6_26.2 (constants.%u.param_patt.e7e)]
// CHECK:STDOUT:   %u.patt.loc6_26.2: @A.WithSelf.F.%pattern_type.loc6_26 (%pattern_type.533) = wrapper_binding_pattern u, %u.param_patt.loc6_26.2 [symbolic = %u.patt.loc6_26.2 (constants.%u.patt.487)]
// CHECK:STDOUT:   %T: type = symbolic_binding T, 0 [symbolic = %T (constants.%T.d9f)]
// CHECK:STDOUT:   %A.type: type = facet_type <@A, @A(%T)> [symbolic = %A.type (constants.%A.type.ef8)]
// CHECK:STDOUT:   %Self: @A.WithSelf.F.%A.type (%A.type.ef8) = symbolic_binding Self, 1 [symbolic = %Self (constants.%Self.934)]
// CHECK:STDOUT:   %tuple.type.loc6_45.1: type = tuple_type (type, %A.type, type) [symbolic = %tuple.type.loc6_45.1 (constants.%tuple.type.0a2)]
// CHECK:STDOUT:   %tuple: @A.WithSelf.F.%tuple.type.loc6_45.1 (%tuple.type.0a2) = tuple_value (%T, %Self, %U.loc6_17.1) [symbolic = %tuple (constants.%tuple.d59)]
// CHECK:STDOUT:   %Self.as_type.loc6_45.1: type = facet_access_type %Self [symbolic = %Self.as_type.loc6_45.1 (constants.%Self.as_type.c02)]
// CHECK:STDOUT:   %tuple.type.loc6_45.2: type = tuple_type (%T, %Self.as_type.loc6_45.1, %U.loc6_17.1) [symbolic = %tuple.type.loc6_45.2 (constants.%tuple.type.766)]
// CHECK:STDOUT:   %.loc6_45.1: Core.Form = init_form %tuple.type.loc6_45.2 [symbolic = %.loc6_45.1 (constants.%.07e)]
// CHECK:STDOUT:   %pattern_type.loc6_45: type = pattern_type %tuple.type.loc6_45.2 [symbolic = %pattern_type.loc6_45 (constants.%pattern_type.6ba)]
// CHECK:STDOUT:   %return.param_patt.loc6_45.2: @A.WithSelf.F.%pattern_type.loc6_45 (%pattern_type.6ba) = out_param_pattern [symbolic = %return.param_patt.loc6_45.2 (constants.%return.param_patt.6cd)]
// CHECK:STDOUT:   %return.patt.loc6_31.2: @A.WithSelf.F.%pattern_type.loc6_45 (%pattern_type.6ba) = return_slot_pattern %return.param_patt.loc6_45.2, %tuple.type.loc6_45.2 [symbolic = %return.patt.loc6_31.2 (constants.%return.patt.5cf)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%u.param: @A.WithSelf.F.%U.loc6_17.1 (%U.63a)) -> out %return.param: @A.WithSelf.F.%tuple.type.loc6_45.2 (%tuple.type.766);
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @tuple.type.as.A.impl.F(@tuple.type.as.A.impl.%V1.loc14_16.2: type, @tuple.type.as.A.impl.%V2.loc14_26.2: type, @tuple.type.as.A.impl.%W.loc14_35.2: type, %U.loc17_17.2: type) {
// CHECK:STDOUT:   %U.patt.loc17_17.2: %pattern_type.e48 = symbolic_binding_pattern U, 3 [symbolic = %U.patt.loc17_17.2 (constants.%U.patt.3b7)]
// CHECK:STDOUT:   %U.loc17_17.1: type = symbolic_binding U, 3 [symbolic = %U.loc17_17.1 (constants.%U.800)]
// CHECK:STDOUT:   %pattern_type.loc17_26: type = pattern_type %U.loc17_17.1 [symbolic = %pattern_type.loc17_26 (constants.%pattern_type.332)]
// CHECK:STDOUT:   %u.param_patt.loc17_26.2: @tuple.type.as.A.impl.F.%pattern_type.loc17_26 (%pattern_type.332) = value_param_pattern [symbolic = %u.param_patt.loc17_26.2 (constants.%u.param_patt.b28)]
// CHECK:STDOUT:   %u.patt.loc17_26.2: @tuple.type.as.A.impl.F.%pattern_type.loc17_26 (%pattern_type.332) = wrapper_binding_pattern u, %u.param_patt.loc17_26.2 [symbolic = %u.patt.loc17_26.2 (constants.%u.patt.256)]
// CHECK:STDOUT:   %W: type = symbolic_binding W, 2 [symbolic = %W (constants.%W)]
// CHECK:STDOUT:   %V1: type = symbolic_binding V1, 0 [symbolic = %V1 (constants.%V1)]
// CHECK:STDOUT:   %V2: type = symbolic_binding V2, 1 [symbolic = %V2 (constants.%V2)]
// CHECK:STDOUT:   %tuple.loc17_45: %tuple.type.315 = tuple_value (%V1, %V2) [symbolic = %tuple.loc17_45 (constants.%tuple.289)]
// CHECK:STDOUT:   %tuple.loc17_49: %tuple.type.ad5 = tuple_value (%W, %tuple.loc17_45, %U.loc17_17.1) [symbolic = %tuple.loc17_49 (constants.%tuple.726)]
// CHECK:STDOUT:   %tuple.type.loc17_49.1: type = tuple_type (%V1, %V2) [symbolic = %tuple.type.loc17_49.1 (constants.%tuple.type.d18)]
// CHECK:STDOUT:   %tuple.type.loc17_49.2: type = tuple_type (%W, %tuple.type.loc17_49.1, %U.loc17_17.1) [symbolic = %tuple.type.loc17_49.2 (constants.%tuple.type.d16)]
// CHECK:STDOUT:   %.loc17_49.2: Core.Form = init_form %tuple.type.loc17_49.2 [symbolic = %.loc17_49.2 (constants.%.c52)]
// CHECK:STDOUT:   %pattern_type.loc17_49: type = pattern_type %tuple.type.loc17_49.2 [symbolic = %pattern_type.loc17_49 (constants.%pattern_type.cbb)]
// CHECK:STDOUT:   %return.param_patt.loc17_49.2: @tuple.type.as.A.impl.F.%pattern_type.loc17_49 (%pattern_type.cbb) = out_param_pattern [symbolic = %return.param_patt.loc17_49.2 (constants.%return.param_patt.328)]
// CHECK:STDOUT:   %return.patt.loc17_31.2: @tuple.type.as.A.impl.F.%pattern_type.loc17_49 (%pattern_type.cbb) = return_slot_pattern %return.param_patt.loc17_49.2, %tuple.type.loc17_49.2 [symbolic = %return.patt.loc17_31.2 (constants.%return.patt.f7e)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc17_26: <witness> = require_complete_type %U.loc17_17.1 [symbolic = %require_complete.loc17_26 (constants.%require_complete.997)]
// CHECK:STDOUT:   %require_complete.loc17_31: <witness> = require_complete_type %tuple.type.loc17_49.2 [symbolic = %require_complete.loc17_31 (constants.%require_complete.923)]
// CHECK:STDOUT:   %tuple.type.as.A.impl.F.type: type = fn_type @tuple.type.as.A.impl.F, @tuple.type.as.A.impl(%V1, %V2, %W) [symbolic = %tuple.type.as.A.impl.F.type (constants.%tuple.type.as.A.impl.F.type.d6a)]
// CHECK:STDOUT:   %tuple.type.as.A.impl.F: @tuple.type.as.A.impl.F.%tuple.type.as.A.impl.F.type (%tuple.type.as.A.impl.F.type.d6a) = struct_value () [symbolic = %tuple.type.as.A.impl.F (constants.%tuple.type.as.A.impl.F.86d)]
// CHECK:STDOUT:   %tuple.type.as.A.impl.F.specific_fn.loc18_12.2: <specific function> = specific_function %tuple.type.as.A.impl.F, @tuple.type.as.A.impl.F(%V1, %V2, %W, %U.loc17_17.1) [symbolic = %tuple.type.as.A.impl.F.specific_fn.loc18_12.2 (constants.%tuple.type.as.A.impl.F.specific_fn.842)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%u.param: @tuple.type.as.A.impl.F.%U.loc17_17.1 (%U.800)) -> out %return.param: @tuple.type.as.A.impl.F.%tuple.type.loc17_49.2 (%tuple.type.d16) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %.loc18: @tuple.type.as.A.impl.F.%tuple.type.as.A.impl.F.type (%tuple.type.as.A.impl.F.type.d6a) = specific_constant @tuple.type.as.A.impl.%tuple.type.as.A.impl.F.decl, @tuple.type.as.A.impl(constants.%V1, constants.%V2, constants.%W) [symbolic = %tuple.type.as.A.impl.F (constants.%tuple.type.as.A.impl.F.86d)]
// CHECK:STDOUT:     %F.ref: @tuple.type.as.A.impl.F.%tuple.type.as.A.impl.F.type (%tuple.type.as.A.impl.F.type.d6a) = name_ref F, %.loc18 [symbolic = %tuple.type.as.A.impl.F (constants.%tuple.type.as.A.impl.F.86d)]
// CHECK:STDOUT:     %U.ref.loc18: type = name_ref U, %U.loc17_17.2 [symbolic = %U.loc17_17.1 (constants.%U.800)]
// CHECK:STDOUT:     %u.ref: @tuple.type.as.A.impl.F.%U.loc17_17.1 (%U.800) = name_ref u, %u
// CHECK:STDOUT:     %tuple.type.as.A.impl.F.specific_fn.loc18_12.1: <specific function> = specific_function %F.ref, @tuple.type.as.A.impl.F(constants.%V1, constants.%V2, constants.%W, constants.%U.800) [symbolic = %tuple.type.as.A.impl.F.specific_fn.loc18_12.2 (constants.%tuple.type.as.A.impl.F.specific_fn.842)]
// CHECK:STDOUT:     %.loc17_49.1: ref @tuple.type.as.A.impl.F.%tuple.type.loc17_49.2 (%tuple.type.d16) = splice_block %return.param {}
// CHECK:STDOUT:     %tuple.type.as.A.impl.F.call: init @tuple.type.as.A.impl.F.%tuple.type.loc17_49.2 (%tuple.type.d16) to %.loc17_49.1 = call %tuple.type.as.A.impl.F.specific_fn.loc18_12.1(%u.ref)
// CHECK:STDOUT:     return %tuple.type.as.A.impl.F.call to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Y1.ref: type = name_ref Y1, file.%Y1.decl [concrete = constants.%Y1]
// CHECK:STDOUT:   %Y2.ref: type = name_ref Y2, file.%Y2.decl [concrete = constants.%Y2]
// CHECK:STDOUT:   %.loc24_12: %tuple.type.315 = tuple_literal (%Y1.ref, %Y2.ref) [concrete = constants.%tuple.002]
// CHECK:STDOUT:   %.loc24_17: type = type_literal type [concrete = type]
// CHECK:STDOUT:   %.loc24_14: type = converted %.loc24_12, constants.%tuple.type.59f [concrete = constants.%tuple.type.59f]
// CHECK:STDOUT:   %A.ref: %A.type.55a = name_ref A, file.%A.decl [concrete = constants.%A.generic]
// CHECK:STDOUT:   %X.ref: type = name_ref X, file.%X.decl [concrete = constants.%X]
// CHECK:STDOUT:   %A.type: type = facet_type <@A, @A(constants.%X)> [concrete = constants.%A.type.e9b]
// CHECK:STDOUT:   %A.facet: %A.type.e9b = facet_value %.loc24_14, (constants.%A.impl_witness.dc7) [concrete = constants.%A.facet.424]
// CHECK:STDOUT:   %.loc24_23: %A.type.e9b = converted %.loc24_14, %A.facet [concrete = constants.%A.facet.424]
// CHECK:STDOUT:   %as_type: type = facet_access_type %.loc24_23 [concrete = constants.%tuple.type.59f]
// CHECK:STDOUT:   %.loc24_31.1: type = converted %.loc24_23, %as_type [concrete = constants.%tuple.type.59f]
// CHECK:STDOUT:   %.loc24_31.2: %A.assoc_type.7e3 = specific_constant @A.WithSelf.%assoc0.loc6_46.1, @A.WithSelf(constants.%X, constants.%A.facet.424) [concrete = constants.%assoc0.740]
// CHECK:STDOUT:   %F.ref: %A.assoc_type.7e3 = name_ref F, %.loc24_31.2 [concrete = constants.%assoc0.740]
// CHECK:STDOUT:   %impl.elem0: %.8bd = impl_witness_access constants.%A.impl_witness.dc7, element0 [concrete = constants.%tuple.type.as.A.impl.F.ed7]
// CHECK:STDOUT:   %Z.ref: type = name_ref Z, file.%Z.decl [concrete = constants.%Z]
// CHECK:STDOUT:   %.loc24_38.1: %empty_struct_type = struct_literal () [concrete = constants.%empty_struct]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @tuple.type.as.A.impl.F(constants.%Y1, constants.%Y2, constants.%X, constants.%Z) [concrete = constants.%tuple.type.as.A.impl.F.specific_fn.9f5]
// CHECK:STDOUT:   %.loc24_39.1: ref %tuple.type.d40 = temporary_storage
// CHECK:STDOUT:   %.loc24_38.2: ref %Z = temporary_storage
// CHECK:STDOUT:   %.loc24_38.3: init %Z to %.loc24_38.2 = class_init () [concrete = constants.%Z.val]
// CHECK:STDOUT:   %.loc24_38.4: init %Z = converted %.loc24_38.1, %.loc24_38.3 [concrete = constants.%Z.val]
// CHECK:STDOUT:   %.loc24_38.5: ref %Z = temporary %.loc24_38.2, %.loc24_38.4 [concrete = constants.%.7dc]
// CHECK:STDOUT:   %.loc24_38.6: %Z = acquire_value %.loc24_38.5 [concrete = constants.%Z.val]
// CHECK:STDOUT:   %tuple.type.as.A.impl.F.call: init %tuple.type.d40 to %.loc24_39.1 = call %specific_fn(%.loc24_38.6)
// CHECK:STDOUT:   %.loc24_39.2: ref %tuple.type.d40 = temporary %.loc24_39.1, %tuple.type.as.A.impl.F.call
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc24_39.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc24_39.2(%self.param: ref %X) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc24_39.3(%self.param: ref %Y1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc24_39.4(%self.param: ref %Y2) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc24_39.5(%self.param: ref %tuple.type.59f) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc24_39.6(%self.param: ref %Z) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc24_39.7(%self.param: ref %tuple.type.d40) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @CallGeneric(%T.loc27_25.2: %facet_type.93e) {
// CHECK:STDOUT:   %T.patt.loc27_25.2: %pattern_type.0de = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc27_25.2 (constants.%T.patt.bb2)]
// CHECK:STDOUT:   %T.loc27_25.1: %facet_type.93e = symbolic_binding T, 0 [symbolic = %T.loc27_25.1 (constants.%T.93e)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %T.as_type.loc28_4.2: type = facet_access_type %T.loc27_25.1 [symbolic = %T.as_type.loc28_4.2 (constants.%T.as_type.802)]
// CHECK:STDOUT:   %A.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc27_25.1, @A, @A(constants.%X) [symbolic = %A.lookup_impl_witness (constants.%A.lookup_impl_witness)]
// CHECK:STDOUT:   %A.facet: %A.type.e9b = facet_value %T.as_type.loc28_4.2, (%A.lookup_impl_witness) [symbolic = %A.facet (constants.%A.facet.76d)]
// CHECK:STDOUT:   %A.WithSelf.F.type: type = fn_type @A.WithSelf.F, @A.WithSelf(constants.%X, %A.facet) [symbolic = %A.WithSelf.F.type (constants.%A.WithSelf.F.type.251)]
// CHECK:STDOUT:   %.loc28_4.3: type = fn_type_with_self_type %A.WithSelf.F.type, %A.facet [symbolic = %.loc28_4.3 (constants.%.f69)]
// CHECK:STDOUT:   %impl.elem0.loc28_4.2: @CallGeneric.%.loc28_4.3 (%.f69) = impl_witness_access %A.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc28_4.2 (constants.%impl.elem0.ca8)]
// CHECK:STDOUT:   %specific_impl_fn.loc28_4.2: <specific function> = specific_impl_function %impl.elem0.loc28_4.2, @A.WithSelf.F(constants.%X, %A.facet, constants.%Z) [symbolic = %specific_impl_fn.loc28_4.2 (constants.%specific_impl_fn.04f)]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (constants.%X, %T.as_type.loc28_4.2, constants.%Z) [symbolic = %tuple.type (constants.%tuple.type.60f)]
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %tuple.type [symbolic = %require_complete (constants.%require_complete.958)]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness: <witness> = lookup_impl_witness %tuple.type, @SubobjectDestroy [symbolic = %SubobjectDestroy.lookup_impl_witness (constants.%SubobjectDestroy.lookup_impl_witness.a44)]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness: <witness> = lookup_impl_witness %tuple.type, @DestroyImpl [symbolic = %DestroyImpl.lookup_impl_witness (constants.%DestroyImpl.lookup_impl_witness.dd5)]
// CHECK:STDOUT:   %Destroy.facet.loc28_12.3: %Destroy.type = facet_value %tuple.type, (%SubobjectDestroy.lookup_impl_witness, %DestroyImpl.lookup_impl_witness) [symbolic = %Destroy.facet.loc28_12.3 (constants.%Destroy.facet.e84)]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2: <specific function> = specific_function constants.%SelfDestruct, @SelfDestruct(%Destroy.facet.loc28_12.3) [symbolic = %SelfDestruct.specific_fn.2 (constants.%SelfDestruct.specific_fn.e7c)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn() {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %T.ref: %facet_type.93e = name_ref T, %T.loc27_25.2 [symbolic = %T.loc27_25.1 (constants.%T.93e)]
// CHECK:STDOUT:     %T.as_type.loc28_4.1: type = facet_access_type %T.ref [symbolic = %T.as_type.loc28_4.2 (constants.%T.as_type.802)]
// CHECK:STDOUT:     %.loc28_4.1: type = converted %T.ref, %T.as_type.loc28_4.1 [symbolic = %T.as_type.loc28_4.2 (constants.%T.as_type.802)]
// CHECK:STDOUT:     %.loc28_4.2: %A.assoc_type.7e3 = specific_constant @A.WithSelf.%assoc0.loc6_46.1, @A.WithSelf(constants.%X, constants.%T.93e) [concrete = constants.%assoc0.740]
// CHECK:STDOUT:     %F.ref: %A.assoc_type.7e3 = name_ref F, %.loc28_4.2 [concrete = constants.%assoc0.740]
// CHECK:STDOUT:     %impl.elem0.loc28_4.1: @CallGeneric.%.loc28_4.3 (%.f69) = impl_witness_access constants.%A.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc28_4.2 (constants.%impl.elem0.ca8)]
// CHECK:STDOUT:     %Z.ref: type = name_ref Z, file.%Z.decl [concrete = constants.%Z]
// CHECK:STDOUT:     %.loc28_11.1: %empty_struct_type = struct_literal () [concrete = constants.%empty_struct]
// CHECK:STDOUT:     %specific_impl_fn.loc28_4.1: <specific function> = specific_impl_function %impl.elem0.loc28_4.1, @A.WithSelf.F(constants.%X, constants.%A.facet.76d, constants.%Z) [symbolic = %specific_impl_fn.loc28_4.2 (constants.%specific_impl_fn.04f)]
// CHECK:STDOUT:     %.loc28_12.1: ref @CallGeneric.%tuple.type (%tuple.type.60f) = temporary_storage
// CHECK:STDOUT:     %.loc28_11.2: ref %Z = temporary_storage
// CHECK:STDOUT:     %.loc28_11.3: init %Z to %.loc28_11.2 = class_init () [concrete = constants.%Z.val]
// CHECK:STDOUT:     %.loc28_11.4: init %Z = converted %.loc28_11.1, %.loc28_11.3 [concrete = constants.%Z.val]
// CHECK:STDOUT:     %.loc28_11.5: ref %Z = temporary %.loc28_11.2, %.loc28_11.4 [concrete = constants.%.7dc]
// CHECK:STDOUT:     %.loc28_11.6: %Z = acquire_value %.loc28_11.5 [concrete = constants.%Z.val]
// CHECK:STDOUT:     %A.WithSelf.F.call: init @CallGeneric.%tuple.type (%tuple.type.60f) to %.loc28_12.1 = call %specific_impl_fn.loc28_4.1(%.loc28_11.6)
// CHECK:STDOUT:     %.loc28_12.2: ref @CallGeneric.%tuple.type (%tuple.type.60f) = temporary %.loc28_12.1, %A.WithSelf.F.call
// CHECK:STDOUT:     %Destroy.facet.loc28_12.1: %Destroy.type = facet_value constants.%tuple.type.60f, (constants.%SubobjectDestroy.lookup_impl_witness.a44, constants.%DestroyImpl.lookup_impl_witness.dd5) [symbolic = %Destroy.facet.loc28_12.3 (constants.%Destroy.facet.e84)]
// CHECK:STDOUT:     %.loc28_12.3: %Destroy.type = converted constants.%tuple.type.60f, %Destroy.facet.loc28_12.1 [symbolic = %Destroy.facet.loc28_12.3 (constants.%Destroy.facet.e84)]
// CHECK:STDOUT:     %Destroy.facet.loc28_12.2: %Destroy.type = facet_value constants.%tuple.type.60f, (constants.%SubobjectDestroy.lookup_impl_witness.a44, constants.%DestroyImpl.lookup_impl_witness.dd5) [symbolic = %Destroy.facet.loc28_12.3 (constants.%Destroy.facet.e84)]
// CHECK:STDOUT:     %.loc28_12.4: %Destroy.type = converted constants.%tuple.type.60f, %Destroy.facet.loc28_12.2 [symbolic = %Destroy.facet.loc28_12.3 (constants.%Destroy.facet.e84)]
// CHECK:STDOUT:     %SelfDestruct.specific_fn.1: <specific function> = specific_function constants.%SelfDestruct, @SelfDestruct(constants.%Destroy.facet.e84) [symbolic = %SelfDestruct.specific_fn.2 (constants.%SelfDestruct.specific_fn.e7c)]
// CHECK:STDOUT:     %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc28_12.2)
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @CallIndirect() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %CallGeneric.ref: %CallGeneric.type = name_ref CallGeneric, file.%CallGeneric.decl [concrete = constants.%CallGeneric]
// CHECK:STDOUT:   %Y1.ref: type = name_ref Y1, file.%Y1.decl [concrete = constants.%Y1]
// CHECK:STDOUT:   %Y2.ref: type = name_ref Y2, file.%Y2.decl [concrete = constants.%Y2]
// CHECK:STDOUT:   %.loc33_22: %tuple.type.315 = tuple_literal (%Y1.ref, %Y2.ref) [concrete = constants.%tuple.002]
// CHECK:STDOUT:   %.loc33_27: type = type_literal type [concrete = type]
// CHECK:STDOUT:   %.loc33_24: type = converted %.loc33_22, constants.%tuple.type.59f [concrete = constants.%tuple.type.59f]
// CHECK:STDOUT:   %facet_value: %facet_type.93e = facet_value %.loc33_24, (constants.%A.impl_witness.dc7, constants.%custom_witness.d60edf.5, constants.%DestroyImpl.impl_witness.1ef) [concrete = constants.%facet_value]
// CHECK:STDOUT:   %.loc33_31: %facet_type.93e = converted %.loc33_24, %facet_value [concrete = constants.%facet_value]
// CHECK:STDOUT:   %CallGeneric.specific_fn: <specific function> = specific_function %CallGeneric.ref, @CallGeneric(constants.%facet_value) [concrete = constants.%CallGeneric.specific_fn]
// CHECK:STDOUT:   %CallGeneric.call: init %empty_tuple.type = call %CallGeneric.specific_fn()
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @A(constants.%T.d9f) {
// CHECK:STDOUT:   %T.patt.loc5_14.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc5_14.1 => constants.%T.d9f
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @A.WithSelf(constants.%T.d9f, constants.%Self.934) {}
// CHECK:STDOUT:
// CHECK:STDOUT: specific @A.WithSelf.F(constants.%T.d9f, constants.%Self.934, constants.%U.63a) {
// CHECK:STDOUT:   %U.patt.loc6_17.2 => constants.%U.patt.d13
// CHECK:STDOUT:   %U.loc6_17.1 => constants.%U.63a
// CHECK:STDOUT:   %pattern_type.loc6_26 => constants.%pattern_type.533
// CHECK:STDOUT:   %u.param_patt.loc6_26.2 => constants.%u.param_patt.e7e
// CHECK:STDOUT:   %u.patt.loc6_26.2 => constants.%u.patt.487
// CHECK:STDOUT:   %T => constants.%T.d9f
// CHECK:STDOUT:   %A.type => constants.%A.type.ef8
// CHECK:STDOUT:   %Self => constants.%Self.934
// CHECK:STDOUT:   %tuple.type.loc6_45.1 => constants.%tuple.type.0a2
// CHECK:STDOUT:   %tuple => constants.%tuple.d59
// CHECK:STDOUT:   %Self.as_type.loc6_45.1 => constants.%Self.as_type.c02
// CHECK:STDOUT:   %tuple.type.loc6_45.2 => constants.%tuple.type.766
// CHECK:STDOUT:   %.loc6_45.1 => constants.%.07e
// CHECK:STDOUT:   %pattern_type.loc6_45 => constants.%pattern_type.6ba
// CHECK:STDOUT:   %return.param_patt.loc6_45.2 => constants.%return.param_patt.6cd
// CHECK:STDOUT:   %return.patt.loc6_31.2 => constants.%return.patt.5cf
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @A(constants.%W) {
// CHECK:STDOUT:   %T.patt.loc5_14.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc5_14.1 => constants.%W
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %A.type => constants.%A.type.72d
// CHECK:STDOUT:   %Self.loc5_22.2 => constants.%Self.f64
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.A.impl(constants.%V1, constants.%V2, constants.%W) {
// CHECK:STDOUT:   %V1.patt.loc14_16.2 => constants.%V1.patt
// CHECK:STDOUT:   %V1.loc14_16.1 => constants.%V1
// CHECK:STDOUT:   %V2.patt.loc14_26.2 => constants.%V2.patt
// CHECK:STDOUT:   %V2.loc14_26.1 => constants.%V2
// CHECK:STDOUT:   %W.patt.loc14_35.2 => constants.%W.patt
// CHECK:STDOUT:   %W.loc14_35.1 => constants.%W
// CHECK:STDOUT:   %tuple => constants.%tuple.289
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.d18
// CHECK:STDOUT:   %A.type.loc14_58.1 => constants.%A.type.72d
// CHECK:STDOUT:   %.loc14_60 => constants.%.819
// CHECK:STDOUT:   %A.impl_witness.loc14_60.2 => constants.%A.impl_witness.221
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%require_complete.846
// CHECK:STDOUT:   %tuple.type.as.A.impl.F.type => constants.%tuple.type.as.A.impl.F.type.d6a
// CHECK:STDOUT:   %tuple.type.as.A.impl.F => constants.%tuple.type.as.A.impl.F.86d
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @A.WithSelf(constants.%W, constants.%Self.934) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %T => constants.%W
// CHECK:STDOUT:   %A.type => constants.%A.type.72d
// CHECK:STDOUT:   %Self => constants.%Self.934
// CHECK:STDOUT:   %A.WithSelf.F.type => constants.%A.WithSelf.F.type.ef9
// CHECK:STDOUT:   %A.WithSelf.F => constants.%A.WithSelf.F.3e7
// CHECK:STDOUT:   %A.assoc_type => constants.%A.assoc_type.819
// CHECK:STDOUT:   %assoc0.loc6_46.2 => constants.%assoc0.529
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.A.impl.F(constants.%V1, constants.%V2, constants.%W, constants.%U.800) {
// CHECK:STDOUT:   %U.patt.loc17_17.2 => constants.%U.patt.3b7
// CHECK:STDOUT:   %U.loc17_17.1 => constants.%U.800
// CHECK:STDOUT:   %pattern_type.loc17_26 => constants.%pattern_type.332
// CHECK:STDOUT:   %u.param_patt.loc17_26.2 => constants.%u.param_patt.b28
// CHECK:STDOUT:   %u.patt.loc17_26.2 => constants.%u.patt.256
// CHECK:STDOUT:   %W => constants.%W
// CHECK:STDOUT:   %V1 => constants.%V1
// CHECK:STDOUT:   %V2 => constants.%V2
// CHECK:STDOUT:   %tuple.loc17_45 => constants.%tuple.289
// CHECK:STDOUT:   %tuple.loc17_49 => constants.%tuple.726
// CHECK:STDOUT:   %tuple.type.loc17_49.1 => constants.%tuple.type.d18
// CHECK:STDOUT:   %tuple.type.loc17_49.2 => constants.%tuple.type.d16
// CHECK:STDOUT:   %.loc17_49.2 => constants.%.c52
// CHECK:STDOUT:   %pattern_type.loc17_49 => constants.%pattern_type.cbb
// CHECK:STDOUT:   %return.param_patt.loc17_49.2 => constants.%return.param_patt.328
// CHECK:STDOUT:   %return.patt.loc17_31.2 => constants.%return.patt.f7e
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc17_26 => constants.%require_complete.997
// CHECK:STDOUT:   %require_complete.loc17_31 => constants.%require_complete.923
// CHECK:STDOUT:   %tuple.type.as.A.impl.F.type => constants.%tuple.type.as.A.impl.F.type.d6a
// CHECK:STDOUT:   %tuple.type.as.A.impl.F => constants.%tuple.type.as.A.impl.F.86d
// CHECK:STDOUT:   %tuple.type.as.A.impl.F.specific_fn.loc18_12.2 => constants.%tuple.type.as.A.impl.F.specific_fn.842
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @A.WithSelf(constants.%W, constants.%A.facet.772) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %T => constants.%W
// CHECK:STDOUT:   %A.type => constants.%A.type.72d
// CHECK:STDOUT:   %Self => constants.%A.facet.772
// CHECK:STDOUT:   %A.WithSelf.F.type => constants.%A.WithSelf.F.type.3e6
// CHECK:STDOUT:   %A.WithSelf.F => constants.%A.WithSelf.F.e84
// CHECK:STDOUT:   %A.assoc_type => constants.%A.assoc_type.819
// CHECK:STDOUT:   %assoc0.loc6_46.2 => constants.%assoc0.529
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @A.WithSelf.F(constants.%W, constants.%A.facet.772, constants.%U.800) {
// CHECK:STDOUT:   %U.patt.loc6_17.2 => constants.%U.patt.d13
// CHECK:STDOUT:   %U.loc6_17.1 => constants.%U.800
// CHECK:STDOUT:   %pattern_type.loc6_26 => constants.%pattern_type.332
// CHECK:STDOUT:   %u.param_patt.loc6_26.2 => constants.%u.param_patt.b28
// CHECK:STDOUT:   %u.patt.loc6_26.2 => constants.%u.patt.256
// CHECK:STDOUT:   %T => constants.%W
// CHECK:STDOUT:   %A.type => constants.%A.type.72d
// CHECK:STDOUT:   %Self => constants.%A.facet.772
// CHECK:STDOUT:   %tuple.type.loc6_45.1 => constants.%tuple.type.f80
// CHECK:STDOUT:   %tuple => constants.%tuple.16c
// CHECK:STDOUT:   %Self.as_type.loc6_45.1 => constants.%tuple.type.d18
// CHECK:STDOUT:   %tuple.type.loc6_45.2 => constants.%tuple.type.d16
// CHECK:STDOUT:   %.loc6_45.1 => constants.%.c52
// CHECK:STDOUT:   %pattern_type.loc6_45 => constants.%pattern_type.cbb
// CHECK:STDOUT:   %return.param_patt.loc6_45.2 => constants.%return.param_patt.328
// CHECK:STDOUT:   %return.patt.loc6_31.2 => constants.%return.patt.f7e
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @A(constants.%X) {
// CHECK:STDOUT:   %T.patt.loc5_14.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc5_14.1 => constants.%X
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %A.type => constants.%A.type.e9b
// CHECK:STDOUT:   %Self.loc5_22.2 => constants.%Self.33e
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.A.impl(constants.%Y1, constants.%Y2, constants.%X) {
// CHECK:STDOUT:   %V1.patt.loc14_16.2 => constants.%V1.patt
// CHECK:STDOUT:   %V1.loc14_16.1 => constants.%Y1
// CHECK:STDOUT:   %V2.patt.loc14_26.2 => constants.%V2.patt
// CHECK:STDOUT:   %V2.loc14_26.1 => constants.%Y2
// CHECK:STDOUT:   %W.patt.loc14_35.2 => constants.%W.patt
// CHECK:STDOUT:   %W.loc14_35.1 => constants.%X
// CHECK:STDOUT:   %tuple => constants.%tuple.002
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.59f
// CHECK:STDOUT:   %A.type.loc14_58.1 => constants.%A.type.e9b
// CHECK:STDOUT:   %.loc14_60 => constants.%.5e8
// CHECK:STDOUT:   %A.impl_witness.loc14_60.2 => constants.%A.impl_witness.dc7
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.981
// CHECK:STDOUT:   %tuple.type.as.A.impl.F.type => constants.%tuple.type.as.A.impl.F.type.3b5
// CHECK:STDOUT:   %tuple.type.as.A.impl.F => constants.%tuple.type.as.A.impl.F.ed7
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @A.WithSelf(constants.%X, constants.%Self.934) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %T => constants.%X
// CHECK:STDOUT:   %A.type => constants.%A.type.e9b
// CHECK:STDOUT:   %Self => constants.%Self.934
// CHECK:STDOUT:   %A.WithSelf.F.type => constants.%A.WithSelf.F.type.7c0
// CHECK:STDOUT:   %A.WithSelf.F => constants.%A.WithSelf.F.ca9
// CHECK:STDOUT:   %A.assoc_type => constants.%A.assoc_type.7e3
// CHECK:STDOUT:   %assoc0.loc6_46.2 => constants.%assoc0.740
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @A.WithSelf(constants.%X, constants.%A.facet.424) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %T => constants.%X
// CHECK:STDOUT:   %A.type => constants.%A.type.e9b
// CHECK:STDOUT:   %Self => constants.%A.facet.424
// CHECK:STDOUT:   %A.WithSelf.F.type => constants.%A.WithSelf.F.type.be8
// CHECK:STDOUT:   %A.WithSelf.F => constants.%A.WithSelf.F.0f9
// CHECK:STDOUT:   %A.assoc_type => constants.%A.assoc_type.7e3
// CHECK:STDOUT:   %assoc0.loc6_46.2 => constants.%assoc0.740
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @tuple.type.as.A.impl.F(constants.%Y1, constants.%Y2, constants.%X, constants.%Z) {
// CHECK:STDOUT:   %U.patt.loc17_17.2 => constants.%U.patt.3b7
// CHECK:STDOUT:   %U.loc17_17.1 => constants.%Z
// CHECK:STDOUT:   %pattern_type.loc17_26 => constants.%pattern_type.34e
// CHECK:STDOUT:   %u.param_patt.loc17_26.2 => constants.%u.param_patt.a3e
// CHECK:STDOUT:   %u.patt.loc17_26.2 => constants.%u.patt.5d3
// CHECK:STDOUT:   %W => constants.%X
// CHECK:STDOUT:   %V1 => constants.%Y1
// CHECK:STDOUT:   %V2 => constants.%Y2
// CHECK:STDOUT:   %tuple.loc17_45 => constants.%tuple.002
// CHECK:STDOUT:   %tuple.loc17_49 => constants.%tuple.37a
// CHECK:STDOUT:   %tuple.type.loc17_49.1 => constants.%tuple.type.59f
// CHECK:STDOUT:   %tuple.type.loc17_49.2 => constants.%tuple.type.d40
// CHECK:STDOUT:   %.loc17_49.2 => constants.%.1a9
// CHECK:STDOUT:   %pattern_type.loc17_49 => constants.%pattern_type.6a8
// CHECK:STDOUT:   %return.param_patt.loc17_49.2 => constants.%return.param_patt.fb7
// CHECK:STDOUT:   %return.patt.loc17_31.2 => constants.%return.patt.bad
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc17_26 => constants.%complete_type.357
// CHECK:STDOUT:   %require_complete.loc17_31 => constants.%complete_type.8f6
// CHECK:STDOUT:   %tuple.type.as.A.impl.F.type => constants.%tuple.type.as.A.impl.F.type.3b5
// CHECK:STDOUT:   %tuple.type.as.A.impl.F => constants.%tuple.type.as.A.impl.F.ed7
// CHECK:STDOUT:   %tuple.type.as.A.impl.F.specific_fn.loc18_12.2 => constants.%tuple.type.as.A.impl.F.specific_fn.9f5
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @CallGeneric(constants.%T.93e) {
// CHECK:STDOUT:   %T.patt.loc27_25.2 => constants.%T.patt.bb2
// CHECK:STDOUT:   %T.loc27_25.1 => constants.%T.93e
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @A.WithSelf(constants.%X, constants.%T.93e) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %T => constants.%X
// CHECK:STDOUT:   %A.type => constants.%A.type.e9b
// CHECK:STDOUT:   %Self => constants.%T.93e
// CHECK:STDOUT:   %A.WithSelf.F.type => constants.%A.WithSelf.F.type.16e
// CHECK:STDOUT:   %A.WithSelf.F => constants.%A.WithSelf.F.a4d
// CHECK:STDOUT:   %A.assoc_type => constants.%A.assoc_type.7e3
// CHECK:STDOUT:   %assoc0.loc6_46.2 => constants.%assoc0.740
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @A.WithSelf(constants.%X, constants.%A.facet.76d) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %T => constants.%X
// CHECK:STDOUT:   %A.type => constants.%A.type.e9b
// CHECK:STDOUT:   %Self => constants.%A.facet.76d
// CHECK:STDOUT:   %A.WithSelf.F.type => constants.%A.WithSelf.F.type.251
// CHECK:STDOUT:   %A.WithSelf.F => constants.%A.WithSelf.F.276
// CHECK:STDOUT:   %A.assoc_type => constants.%A.assoc_type.7e3
// CHECK:STDOUT:   %assoc0.loc6_46.2 => constants.%assoc0.740
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @A.WithSelf.F(constants.%X, constants.%A.facet.76d, constants.%Z) {
// CHECK:STDOUT:   %U.patt.loc6_17.2 => constants.%U.patt.d13
// CHECK:STDOUT:   %U.loc6_17.1 => constants.%Z
// CHECK:STDOUT:   %pattern_type.loc6_26 => constants.%pattern_type.34e
// CHECK:STDOUT:   %u.param_patt.loc6_26.2 => constants.%u.param_patt.a3e
// CHECK:STDOUT:   %u.patt.loc6_26.2 => constants.%u.patt.5d3
// CHECK:STDOUT:   %T => constants.%X
// CHECK:STDOUT:   %A.type => constants.%A.type.e9b
// CHECK:STDOUT:   %Self => constants.%A.facet.76d
// CHECK:STDOUT:   %tuple.type.loc6_45.1 => constants.%tuple.type.c5f
// CHECK:STDOUT:   %tuple => constants.%tuple.d9d
// CHECK:STDOUT:   %Self.as_type.loc6_45.1 => constants.%T.as_type.802
// CHECK:STDOUT:   %tuple.type.loc6_45.2 => constants.%tuple.type.60f
// CHECK:STDOUT:   %.loc6_45.1 => constants.%.4b0
// CHECK:STDOUT:   %pattern_type.loc6_45 => constants.%pattern_type.e6a
// CHECK:STDOUT:   %return.param_patt.loc6_45.2 => constants.%return.param_patt.8d9
// CHECK:STDOUT:   %return.patt.loc6_31.2 => constants.%return.patt.a96
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @CallGeneric(constants.%facet_value) {
// CHECK:STDOUT:   %T.patt.loc27_25.2 => constants.%T.patt.bb2
// CHECK:STDOUT:   %T.loc27_25.1 => constants.%facet_value
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %T.as_type.loc28_4.2 => constants.%tuple.type.59f
// CHECK:STDOUT:   %A.lookup_impl_witness => constants.%A.impl_witness.dc7
// CHECK:STDOUT:   %A.facet => constants.%A.facet.424
// CHECK:STDOUT:   %A.WithSelf.F.type => constants.%A.WithSelf.F.type.be8
// CHECK:STDOUT:   %.loc28_4.3 => constants.%.8bd
// CHECK:STDOUT:   %impl.elem0.loc28_4.2 => constants.%tuple.type.as.A.impl.F.ed7
// CHECK:STDOUT:   %specific_impl_fn.loc28_4.2 => constants.%tuple.type.as.A.impl.F.specific_fn.9f5
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.d40
// CHECK:STDOUT:   %require_complete => constants.%complete_type.8f6
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness => constants.%custom_witness.d60edf.7
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness => constants.%DestroyImpl.impl_witness.dc9
// CHECK:STDOUT:   %Destroy.facet.loc28_12.3 => constants.%Destroy.facet.538
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2 => constants.%SelfDestruct.specific_fn.0f3
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @A.WithSelf.F(constants.%X, constants.%A.facet.424, constants.%Z) {
// CHECK:STDOUT:   %U.patt.loc6_17.2 => constants.%U.patt.d13
// CHECK:STDOUT:   %U.loc6_17.1 => constants.%Z
// CHECK:STDOUT:   %pattern_type.loc6_26 => constants.%pattern_type.34e
// CHECK:STDOUT:   %u.param_patt.loc6_26.2 => constants.%u.param_patt.a3e
// CHECK:STDOUT:   %u.patt.loc6_26.2 => constants.%u.patt.5d3
// CHECK:STDOUT:   %T => constants.%X
// CHECK:STDOUT:   %A.type => constants.%A.type.e9b
// CHECK:STDOUT:   %Self => constants.%A.facet.424
// CHECK:STDOUT:   %tuple.type.loc6_45.1 => constants.%tuple.type.c5f
// CHECK:STDOUT:   %tuple => constants.%tuple.f37
// CHECK:STDOUT:   %Self.as_type.loc6_45.1 => constants.%tuple.type.59f
// CHECK:STDOUT:   %tuple.type.loc6_45.2 => constants.%tuple.type.d40
// CHECK:STDOUT:   %.loc6_45.1 => constants.%.1a9
// CHECK:STDOUT:   %pattern_type.loc6_45 => constants.%pattern_type.6a8
// CHECK:STDOUT:   %return.param_patt.loc6_45.2 => constants.%return.param_patt.fb7
// CHECK:STDOUT:   %return.patt.loc6_31.2 => constants.%return.patt.bad
// CHECK:STDOUT: }
// CHECK:STDOUT:
