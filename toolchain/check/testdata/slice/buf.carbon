// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/slice/buf.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/slice/buf.carbon

// Fork (SL-1, fork/slices/plan.md §4.A): `Core.Buf(T)` (D-SL-6).

// --- make_get_set.carbon

library "[[@TEST_NAME]]";

// Predicted: `Make`/`Set`/`IndexWith.At`/`Get` calls and, at the end of `F`,
// the `Destroy` witness call on `b` from the user impl inside the generic
// class (`@Buf.as.Destroy.impl`) — the arbiter of risk R-12.
//@dump-sem-ir-begin
fn F(n: i64) -> i32 {
  var b: Core.Buf(i32) = Core.Buf(i32).Make(n, 7);
  b.Set(0, 9);
  return b[0] + b.Get(1);
}
//@dump-sem-ir-end

// --- as_slice.carbon

library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
fn S(b: Core.Buf(i32)) -> Core.Slice(i32) {
  return b.AsSlice();
}
//@dump-sem-ir-end

// CHECK:STDOUT: --- make_get_set.carbon = $make_get_set
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %N.fe9: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %pattern_type.c0e: type = pattern_type %i64 [concrete]
// CHECK:STDOUT:   %n.param_patt: %pattern_type.c0e = value_param_pattern [concrete]
// CHECK:STDOUT:   %n.patt: %pattern_type.c0e = wrapper_binding_pattern n, %n.param_patt [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %Buf.type: type = parameterized_class_name_type @Buf [concrete]
// CHECK:STDOUT:   %Buf.generic: %Buf.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %facet_type.bd0: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %T.f84392.1: %facet_type.bd0 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.c1cc3e.1: type = facet_access_type %T.f84392.1 [symbolic]
// CHECK:STDOUT:   %ptr.215: type = ptr_type %T.as_type.c1cc3e.1 [symbolic]
// CHECK:STDOUT:   %Buf.5c4: type = class_type @Buf, @Buf(%T.f84392.1) [symbolic]
// CHECK:STDOUT:   %Buf.elem.8d4: type = unbound_element_type %Buf.5c4, %i64 [symbolic]
// CHECK:STDOUT:   %Buf.elem.09a: type = unbound_element_type %Buf.5c4, %ptr.215 [symbolic]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.e56: type = facet_type <@ImplicitAs, @ImplicitAs(%i64)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.b1b: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.8f5: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.dcd: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.8f5 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.099: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.dcd, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_64) [concrete]
// CHECK:STDOUT:   %Buf.Set.type.58c: type = fn_type @Buf.Set, @Buf(%T.f84392.1) [symbolic]
// CHECK:STDOUT:   %Buf.Set.6f9: %Buf.Set.type.58c = struct_value () [symbolic]
// CHECK:STDOUT:   %Buf.Get.type.ba3: type = fn_type @Buf.Get, @Buf(%T.f84392.1) [symbolic]
// CHECK:STDOUT:   %Buf.Get.5c2: %Buf.Get.type.ba3 = struct_value () [symbolic]
// CHECK:STDOUT:   %Buf.Make.type.e77: type = fn_type @Buf.Make, @Buf(%T.f84392.1) [symbolic]
// CHECK:STDOUT:   %Buf.Make.230: %Buf.Make.type.e77 = struct_value () [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc9_22 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a5e, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.a1d: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N.fe9) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.3c1: %Int.as.Copy.impl.Op.type.a1d = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.8af: <witness> = impl_witness imports.%Copy.impl_witness_table.f44, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value.b56: %facet_type.bd0 = facet_value %i32, (%DestroyImpl.impl_witness.077, %custom_witness.b80ef6.1, %Copy.impl_witness.8af) [concrete]
// CHECK:STDOUT:   %Buf.e30: type = class_type @Buf, @Buf(%facet_value.b56) [concrete]
// CHECK:STDOUT:   %Buf.Make.type.731: type = fn_type @Buf.Make, @Buf(%facet_value.b56) [concrete]
// CHECK:STDOUT:   %Buf.Make.086: %Buf.Make.type.731 = struct_value () [concrete]
// CHECK:STDOUT:   %Buf.Get.type.8ca: type = fn_type @Buf.Get, @Buf(%facet_value.b56) [concrete]
// CHECK:STDOUT:   %Buf.Get.ef2: %Buf.Get.type.8ca = struct_value () [concrete]
// CHECK:STDOUT:   %Buf.Set.type.974: type = fn_type @Buf.Set, @Buf(%facet_value.b56) [concrete]
// CHECK:STDOUT:   %Buf.Set.e48: %Buf.Set.type.974 = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %Buf.elem.302: type = unbound_element_type %Buf.e30, %ptr.a17 [concrete]
// CHECK:STDOUT:   %Buf.elem.8ce: type = unbound_element_type %Buf.e30, %i64 [concrete]
// CHECK:STDOUT:   %struct_type.ptr.size.0f7: type = struct_type {.ptr: %ptr.a17, .size: %i64} [concrete]
// CHECK:STDOUT:   %pattern_type.a9a: type = pattern_type %Buf.e30 [concrete]
// CHECK:STDOUT:   %b.patt: %pattern_type.a9a = ref_binding_pattern b [concrete]
// CHECK:STDOUT:   %b.var_patt: %pattern_type.a9a = var_pattern %b.patt [concrete]
// CHECK:STDOUT:   %int_7.29f: Core.IntLiteral = int_value 7 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc9_49 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.659: %SubobjectDestroy.type = facet_value Core.IntLiteral, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.9b4: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a5e, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.659) [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.0b3: <witness> = impl_witness imports.%Copy.impl_witness_table.ee5 [concrete]
// CHECK:STDOUT:   %facet_value.89e: %facet_type.bd0 = facet_value Core.IntLiteral, (%DestroyImpl.impl_witness.9b4, %custom_witness.b80ef6.2, %Copy.impl_witness.0b3) [concrete]
// CHECK:STDOUT:   %Buf.Make.specific_fn: <specific function> = specific_function %Buf.Make.086, @Buf.Make(%facet_value.b56) [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.6b0: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.d73: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.fc6: %ImplicitAs.type.6b0 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.d73) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.58f: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %.33a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.58f, %ImplicitAs.facet.fc6 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.5f1: <bound method> = bound_method %int_7.29f, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.a5e: <bound method> = bound_method %int_7.29f, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8 [concrete]
// CHECK:STDOUT:   %int_7.a13: %i32 = int_value 7 [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %int_9.988: Core.IntLiteral = int_value 9 [concrete]
// CHECK:STDOUT:   %Buf.Set.specific_fn: <specific function> = specific_function %Buf.Set.e48, @Buf.Set(%facet_value.b56) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.246: %ImplicitAs.type.e56 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.b1b) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.4cd: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i64, %ImplicitAs.facet.246) [concrete]
// CHECK:STDOUT:   %.7ee: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.4cd, %ImplicitAs.facet.246 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.6b5: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.dcd [concrete]
// CHECK:STDOUT:   %bound_method.d5b: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.099 [concrete]
// CHECK:STDOUT:   %int_0.b72: %i64 = int_value 0 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.cf2: <bound method> = bound_method %int_9.988, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %bound_method.015: <bound method> = bound_method %int_9.988, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8 [concrete]
// CHECK:STDOUT:   %int_9.607: %i32 = int_value 9 [concrete]
// CHECK:STDOUT:   %IndexWith.type.df6: type = generic_interface_type @IndexWith [concrete]
// CHECK:STDOUT:   %IndexWith.generic: %IndexWith.type.df6 = struct_value () [concrete]
// CHECK:STDOUT:   %IndirectIndexWith.type.841: type = generic_interface_type @IndirectIndexWith [concrete]
// CHECK:STDOUT:   %IndirectIndexWith.generic: %IndirectIndexWith.type.841 = struct_value () [concrete]
// CHECK:STDOUT:   %IndirectIndexWith.type.e60: type = facet_type <@IndirectIndexWith, @IndirectIndexWith(%i64)> [concrete]
// CHECK:STDOUT:   %Buf.as.IndirectIndexWith.impl.Ref.type.eb5: type = fn_type @Buf.as.IndirectIndexWith.impl.Ref, @Buf.as.IndirectIndexWith.impl(%T.f84392.1) [symbolic]
// CHECK:STDOUT:   %Buf.as.IndirectIndexWith.impl.Ref.796: %Buf.as.IndirectIndexWith.impl.Ref.type.eb5 = struct_value () [symbolic]
// CHECK:STDOUT:   %IndirectIndexWith.impl_witness.aba: <witness> = impl_witness imports.%IndirectIndexWith.impl_witness_table, @Buf.as.IndirectIndexWith.impl(%facet_value.b56) [concrete]
// CHECK:STDOUT:   %IndirectIndexWith.facet.857: %IndirectIndexWith.type.e60 = facet_value %Buf.e30, (%IndirectIndexWith.impl_witness.aba) [concrete]
// CHECK:STDOUT:   %IndirectIndexWith.WithSelf.Ref.type.194: type = fn_type @IndirectIndexWith.WithSelf.Ref, @IndirectIndexWith.WithSelf(%i64, %IndirectIndexWith.facet.857) [concrete]
// CHECK:STDOUT:   %.14e: type = fn_type_with_self_type %IndirectIndexWith.WithSelf.Ref.type.194, %IndirectIndexWith.facet.857 [concrete]
// CHECK:STDOUT:   %Buf.as.IndirectIndexWith.impl.Ref.type.e74: type = fn_type @Buf.as.IndirectIndexWith.impl.Ref, @Buf.as.IndirectIndexWith.impl(%facet_value.b56) [concrete]
// CHECK:STDOUT:   %Buf.as.IndirectIndexWith.impl.Ref.1f0: %Buf.as.IndirectIndexWith.impl.Ref.type.e74 = struct_value () [concrete]
// CHECK:STDOUT:   %Buf.as.IndirectIndexWith.impl.Ref.specific_fn: <specific function> = specific_function %Buf.as.IndirectIndexWith.impl.Ref.1f0, @Buf.as.IndirectIndexWith.impl.Ref(%facet_value.b56) [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %Buf.Get.specific_fn: <specific function> = specific_function %Buf.Get.ef2, @Buf.Get(%facet_value.b56) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.8b9: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.dcd [concrete]
// CHECK:STDOUT:   %bound_method.2f8: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.099 [concrete]
// CHECK:STDOUT:   %int_1.836: %i64 = int_value 1 [concrete]
// CHECK:STDOUT:   %AddWith.type.2ef: type = generic_interface_type @AddWith [concrete]
// CHECK:STDOUT:   %AddWith.generic: %AddWith.type.2ef = struct_value () [concrete]
// CHECK:STDOUT:   %AddWith.type.ff2: type = facet_type <@AddWith, @AddWith(%i32)> [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.543: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.d0c(%N.fe9) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.9b8: %Int.as.AddWith.impl.Op.type.543 = struct_value () [symbolic]
// CHECK:STDOUT:   %AddWith.impl_witness.d3a: <witness> = impl_witness imports.%AddWith.impl_witness_table.174, @Int.as.AddWith.impl.d0c(%int_32) [concrete]
// CHECK:STDOUT:   %AddWith.facet.06d: %AddWith.type.ff2 = facet_value %i32, (%AddWith.impl_witness.d3a) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.590: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%i32, %AddWith.facet.06d) [concrete]
// CHECK:STDOUT:   %.abe: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.590, %AddWith.facet.06d [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.e40: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.d0c(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.f9e: %Int.as.AddWith.impl.Op.type.e40 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.3df: <specific function> = specific_function %Int.as.AddWith.impl.Op.f9e, @Int.as.AddWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT:   %Buf.as.DestroyImpl.impl.Op.type.b40: type = fn_type @Buf.as.DestroyImpl.impl.Op, @Buf.as.DestroyImpl.impl(%T.f84392.1) [symbolic]
// CHECK:STDOUT:   %Buf.as.DestroyImpl.impl.Op.bda: %Buf.as.DestroyImpl.impl.Op.type.b40 = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.209: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.90a, @Buf.as.DestroyImpl.impl(%facet_value.b56) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc9_3.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.3: %SubobjectDestroy.WithSelf.Op.type.6870fd.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc9_3.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.4: %SubobjectDestroy.WithSelf.Op.type.6870fd.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.0fb: %SubobjectDestroy.type = facet_value %i64, (%custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.92e: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a5e, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.0fb) [concrete]
// CHECK:STDOUT:   %Destroy.facet.7f9: %Destroy.type = facet_value %i64, (%DestroyImpl.impl_witness.92e, %custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.d4d: %SubobjectDestroy.type = facet_value %ptr.a17, (%custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.b8f: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a5e, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.d4d) [concrete]
// CHECK:STDOUT:   %Destroy.facet.abb: %Destroy.type = facet_value %ptr.a17, (%DestroyImpl.impl_witness.b8f, %custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.6: type = fn_type @SubobjectDestroy.WithSelf.Op.loc9_3.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.6: %SubobjectDestroy.WithSelf.Op.type.6870fd.6 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.6: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.6), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.3b4: %Destroy.type = facet_value %Buf.e30, (%DestroyImpl.impl_witness.209, %custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .Buf = %Core.Buf
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     .IndexWith = %Core.IndexWith
// CHECK:STDOUT:     .IndirectIndexWith = %Core.IndirectIndexWith
// CHECK:STDOUT:     .AddWith = %Core.AddWith
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.Buf: %Buf.type = import_ref Core//prelude/types/buf, Buf, loaded [concrete = constants.%Buf.generic]
// CHECK:STDOUT:   %Core.import_ref.4a1: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/buf, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.4a1), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a5e = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.94a: @Buf.%Buf.Make.type (%Buf.Make.type.e77) = import_ref Core//prelude/types/buf, loc{{\d+_\d+}}, loaded [symbolic = @Buf.%Buf.Make (constants.%Buf.Make.230)]
// CHECK:STDOUT:   %Core.import_ref.38e: @Buf.%Buf.Get.type (%Buf.Get.type.ba3) = import_ref Core//prelude/types/buf, loc{{\d+_\d+}}, loaded [symbolic = @Buf.%Buf.Get (constants.%Buf.Get.5c2)]
// CHECK:STDOUT:   %Core.import_ref.102: @Buf.%Buf.Set.type (%Buf.Set.type.58c) = import_ref Core//prelude/types/buf, loc{{\d+_\d+}}, loaded [symbolic = @Buf.%Buf.Set (constants.%Buf.Set.6f9)]
// CHECK:STDOUT:   %Core.import_ref.6c3: @Buf.%Buf.elem.1 (%Buf.elem.09a) = import_ref Core//prelude/types/buf, loc{{\d+_\d+}}, loaded [concrete = %field_decl.fc0]
// CHECK:STDOUT:   %Core.import_ref.752: @Buf.%Buf.elem.2 (%Buf.elem.8d4) = import_ref Core//prelude/types/buf, loc{{\d+_\d+}}, loaded [concrete = %field_decl.936]
// CHECK:STDOUT:   %Core.import_ref.72f: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.a1d) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.3c1)]
// CHECK:STDOUT:   %Copy.impl_witness_table.f44 = impl_witness_table (%Core.import_ref.72f), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.bbf = import_ref Core//prelude/copy, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Copy.impl_witness_table.ee5 = impl_witness_table (%Core.import_ref.bbf), @Core.IntLiteral.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.IndexWith: %IndexWith.type.df6 = import_ref Core//prelude/operators/index, IndexWith, loaded [concrete = constants.%IndexWith.generic]
// CHECK:STDOUT:   %Core.import_ref.294 = import_ref Core//prelude/types/buf, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.b39: @Buf.as.IndirectIndexWith.impl.%Buf.as.IndirectIndexWith.impl.Ref.type (%Buf.as.IndirectIndexWith.impl.Ref.type.eb5) = import_ref Core//prelude/types/buf, loc{{\d+_\d+}}, loaded [symbolic = @Buf.as.IndirectIndexWith.impl.%Buf.as.IndirectIndexWith.impl.Ref (constants.%Buf.as.IndirectIndexWith.impl.Ref.796)]
// CHECK:STDOUT:   %IndirectIndexWith.impl_witness_table = impl_witness_table (%Core.import_ref.294, %Core.import_ref.b39), @Buf.as.IndirectIndexWith.impl [concrete]
// CHECK:STDOUT:   %Core.IndirectIndexWith: %IndirectIndexWith.type.841 = import_ref Core//prelude/operators/index, IndirectIndexWith, loaded [concrete = constants.%IndirectIndexWith.generic]
// CHECK:STDOUT:   %Core.AddWith: %AddWith.type.2ef = import_ref Core//prelude/operators/arithmetic, AddWith, loaded [concrete = constants.%AddWith.generic]
// CHECK:STDOUT:   %Core.import_ref.dcfa65.1 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.7d7: @Int.as.AddWith.impl.d0c.%Int.as.AddWith.impl.Op.type (%Int.as.AddWith.impl.Op.type.543) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.d0c.%Int.as.AddWith.impl.Op (constants.%Int.as.AddWith.impl.Op.9b8)]
// CHECK:STDOUT:   %AddWith.impl_witness_table.174 = impl_witness_table (%Core.import_ref.dcfa65.1, %Core.import_ref.7d7), @Int.as.AddWith.impl.d0c [concrete]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Core.import_ref.cb7: @Buf.as.DestroyImpl.impl.%Buf.as.DestroyImpl.impl.Op.type (%Buf.as.DestroyImpl.impl.Op.type.b40) = import_ref Core//prelude/types/buf, loc{{\d+_\d+}}, loaded [symbolic = @Buf.as.DestroyImpl.impl.%Buf.as.DestroyImpl.impl.Op (constants.%Buf.as.DestroyImpl.impl.Op.bda)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.90a = impl_witness_table (%Core.import_ref.cb7), @Buf.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.6abfd0.1 = import_ref Core//prelude/types/buf, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %field_decl.936: @Buf.%Buf.elem.2 (%Buf.elem.8d4) = field_decl size, element1, %Core.import_ref.6abfd0.1 in [concrete] {}
// CHECK:STDOUT:   %Core.import_ref.c86ea4.1 = import_ref Core//prelude/types/buf, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %field_decl.fc0: @Buf.%Buf.elem.1 (%Buf.elem.09a) = field_decl ptr, element0, %Core.import_ref.c86ea4.1 in [concrete] {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %n.param_patt: %pattern_type.c0e = value_param_pattern [concrete = constants.%n.param_patt]
// CHECK:STDOUT:     %n.patt: %pattern_type.c0e = wrapper_binding_pattern n, %n.param_patt [concrete = constants.%n.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc8 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc8: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc8: Core.Form = init_form %i32.loc8 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %n.param: %i64 = value_param call_param0
// CHECK:STDOUT:     %i64: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:     %n: %i64 = wrapper_binding n, %n.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%n.param: %i64) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %b.var: ref %Buf.e30 = var_storage %b.var_patt
// CHECK:STDOUT:   %Core.ref.loc9_26: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %Buf.ref.loc9_30: %Buf.type = name_ref Buf, imports.%Core.Buf [concrete = constants.%Buf.generic]
// CHECK:STDOUT:   %i32.loc9_35: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %facet_value.loc9_38: %facet_type.bd0 = facet_value %i32.loc9_35, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1, constants.%Copy.impl_witness.8af) [concrete = constants.%facet_value.b56]
// CHECK:STDOUT:   %.loc9_38: %facet_type.bd0 = converted %i32.loc9_35, %facet_value.loc9_38 [concrete = constants.%facet_value.b56]
// CHECK:STDOUT:   %Buf.loc9_38: type = class_type @Buf, @Buf(constants.%facet_value.b56) [concrete = constants.%Buf.e30]
// CHECK:STDOUT:   %.loc9_39: %Buf.Make.type.731 = specific_constant imports.%Core.import_ref.94a, @Buf(constants.%facet_value.b56) [concrete = constants.%Buf.Make.086]
// CHECK:STDOUT:   %Make.ref: %Buf.Make.type.731 = name_ref Make, %.loc9_39 [concrete = constants.%Buf.Make.086]
// CHECK:STDOUT:   %n.ref: %i64 = name_ref n, %n
// CHECK:STDOUT:   %int_7: Core.IntLiteral = int_value 7 [concrete = constants.%int_7.29f]
// CHECK:STDOUT:   %facet_value.loc9_49.1: %facet_type.bd0 = facet_value Core.IntLiteral, (constants.%DestroyImpl.impl_witness.9b4, constants.%custom_witness.b80ef6.2, constants.%Copy.impl_witness.0b3) [concrete = constants.%facet_value.89e]
// CHECK:STDOUT:   %.loc9_49.1: %facet_type.bd0 = converted Core.IntLiteral, %facet_value.loc9_49.1 [concrete = constants.%facet_value.89e]
// CHECK:STDOUT:   %facet_value.loc9_49.2: %facet_type.bd0 = facet_value Core.IntLiteral, (constants.%DestroyImpl.impl_witness.9b4, constants.%custom_witness.b80ef6.2, constants.%Copy.impl_witness.0b3) [concrete = constants.%facet_value.89e]
// CHECK:STDOUT:   %.loc9_49.2: %facet_type.bd0 = converted Core.IntLiteral, %facet_value.loc9_49.2 [concrete = constants.%facet_value.89e]
// CHECK:STDOUT:   %Buf.Make.specific_fn: <specific function> = specific_function %Make.ref, @Buf.Make(constants.%facet_value.b56) [concrete = constants.%Buf.Make.specific_fn]
// CHECK:STDOUT:   %.loc9_3.1: ref %Buf.e30 = splice_block %b.var {}
// CHECK:STDOUT:   %impl.elem0.loc9: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc9_48.1: <bound method> = bound_method %int_7, %impl.elem0.loc9 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.5f1]
// CHECK:STDOUT:   %specific_fn.loc9: <specific function> = specific_function %impl.elem0.loc9, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc9_48.2: <bound method> = bound_method %int_7, %specific_fn.loc9 [concrete = constants.%bound_method.a5e]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc9: init %i32 = call %bound_method.loc9_48.2(%int_7) [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %.loc9_48.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc9 [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %.loc9_48.2: %i32 = converted %int_7, %.loc9_48.1 [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %Buf.Make.call: init %Buf.e30 to %.loc9_3.1 = call %Buf.Make.specific_fn(%n.ref, %.loc9_48.2)
// CHECK:STDOUT:   assign %b.var, %Buf.Make.call
// CHECK:STDOUT:   %.loc9_22.1: type = splice_block %Buf.loc9_22 [concrete = constants.%Buf.e30] {
// CHECK:STDOUT:     %Core.ref.loc9_10: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Buf.ref.loc9_14: %Buf.type = name_ref Buf, imports.%Core.Buf [concrete = constants.%Buf.generic]
// CHECK:STDOUT:     %i32.loc9_19: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %facet_value.loc9_22: %facet_type.bd0 = facet_value %i32.loc9_19, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1, constants.%Copy.impl_witness.8af) [concrete = constants.%facet_value.b56]
// CHECK:STDOUT:     %.loc9_22.2: %facet_type.bd0 = converted %i32.loc9_19, %facet_value.loc9_22 [concrete = constants.%facet_value.b56]
// CHECK:STDOUT:     %Buf.loc9_22: type = class_type @Buf, @Buf(constants.%facet_value.b56) [concrete = constants.%Buf.e30]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %b: ref %Buf.e30 = wrapper_binding b, %b.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %b.patt: %pattern_type.a9a = ref_binding_pattern b [concrete = constants.%b.patt]
// CHECK:STDOUT:     %b.var_patt: %pattern_type.a9a = var_pattern %b.patt [concrete = constants.%b.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %b.ref.loc10: ref %Buf.e30 = name_ref b, %b
// CHECK:STDOUT:   %.loc10_4: %Buf.Set.type.974 = specific_constant imports.%Core.import_ref.102, @Buf(constants.%facet_value.b56) [concrete = constants.%Buf.Set.e48]
// CHECK:STDOUT:   %Set.ref: %Buf.Set.type.974 = name_ref Set, %.loc10_4 [concrete = constants.%Buf.Set.e48]
// CHECK:STDOUT:   %Buf.Set.bound: <bound method> = bound_method %b.ref.loc10, %Set.ref
// CHECK:STDOUT:   %int_0.loc10: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %int_9: Core.IntLiteral = int_value 9 [concrete = constants.%int_9.988]
// CHECK:STDOUT:   %facet_value.loc10_13.1: %facet_type.bd0 = facet_value Core.IntLiteral, (constants.%DestroyImpl.impl_witness.9b4, constants.%custom_witness.b80ef6.2, constants.%Copy.impl_witness.0b3) [concrete = constants.%facet_value.89e]
// CHECK:STDOUT:   %.loc10_13.1: %facet_type.bd0 = converted Core.IntLiteral, %facet_value.loc10_13.1 [concrete = constants.%facet_value.89e]
// CHECK:STDOUT:   %facet_value.loc10_13.2: %facet_type.bd0 = facet_value Core.IntLiteral, (constants.%DestroyImpl.impl_witness.9b4, constants.%custom_witness.b80ef6.2, constants.%Copy.impl_witness.0b3) [concrete = constants.%facet_value.89e]
// CHECK:STDOUT:   %.loc10_13.2: %facet_type.bd0 = converted Core.IntLiteral, %facet_value.loc10_13.2 [concrete = constants.%facet_value.89e]
// CHECK:STDOUT:   %Buf.Set.specific_fn: <specific function> = specific_function %Set.ref, @Buf.Set(constants.%facet_value.b56) [concrete = constants.%Buf.Set.specific_fn]
// CHECK:STDOUT:   %bound_method.loc10_13: <bound method> = bound_method %b.ref.loc10, %Buf.Set.specific_fn
// CHECK:STDOUT:   %.loc10_3: %Buf.e30 = acquire_value %b.ref.loc10
// CHECK:STDOUT:   %impl.elem0.loc10_9: %.7ee = impl_witness_access constants.%ImplicitAs.impl_witness.b1b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.dcd]
// CHECK:STDOUT:   %bound_method.loc10_9.1: <bound method> = bound_method %int_0.loc10, %impl.elem0.loc10_9 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.6b5]
// CHECK:STDOUT:   %specific_fn.loc10_9: <specific function> = specific_function %impl.elem0.loc10_9, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.099]
// CHECK:STDOUT:   %bound_method.loc10_9.2: <bound method> = bound_method %int_0.loc10, %specific_fn.loc10_9 [concrete = constants.%bound_method.d5b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc10_9: init %i64 = call %bound_method.loc10_9.2(%int_0.loc10) [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %.loc10_9.1: %i64 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc10_9 [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %.loc10_9.2: %i64 = converted %int_0.loc10, %.loc10_9.1 [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %impl.elem0.loc10_12: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc10_12.1: <bound method> = bound_method %int_9, %impl.elem0.loc10_12 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.cf2]
// CHECK:STDOUT:   %specific_fn.loc10_12: <specific function> = specific_function %impl.elem0.loc10_12, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc10_12.2: <bound method> = bound_method %int_9, %specific_fn.loc10_12 [concrete = constants.%bound_method.015]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc10_12: init %i32 = call %bound_method.loc10_12.2(%int_9) [concrete = constants.%int_9.607]
// CHECK:STDOUT:   %.loc10_12.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc10_12 [concrete = constants.%int_9.607]
// CHECK:STDOUT:   %.loc10_12.2: %i32 = converted %int_9, %.loc10_12.1 [concrete = constants.%int_9.607]
// CHECK:STDOUT:   %Buf.Set.call: init %empty_tuple.type = call %bound_method.loc10_13(%.loc10_3, %.loc10_9.2, %.loc10_12.2)
// CHECK:STDOUT:   %b.ref.loc11_10: ref %Buf.e30 = name_ref b, %b
// CHECK:STDOUT:   %int_0.loc11: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc11_12: %.7ee = impl_witness_access constants.%ImplicitAs.impl_witness.b1b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.dcd]
// CHECK:STDOUT:   %bound_method.loc11_12.1: <bound method> = bound_method %int_0.loc11, %impl.elem0.loc11_12 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.6b5]
// CHECK:STDOUT:   %specific_fn.loc11_12: <specific function> = specific_function %impl.elem0.loc11_12, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.099]
// CHECK:STDOUT:   %bound_method.loc11_12.2: <bound method> = bound_method %int_0.loc11, %specific_fn.loc11_12 [concrete = constants.%bound_method.d5b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc11_12: init %i64 = call %bound_method.loc11_12.2(%int_0.loc11) [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %.loc11_12.1: %i64 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc11_12 [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %.loc11_12.2: %i64 = converted %int_0.loc11, %.loc11_12.1 [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %impl.elem1.loc11_13: %.14e = impl_witness_access constants.%IndirectIndexWith.impl_witness.aba, element1 [concrete = constants.%Buf.as.IndirectIndexWith.impl.Ref.1f0]
// CHECK:STDOUT:   %bound_method.loc11_13.1: <bound method> = bound_method %b.ref.loc11_10, %impl.elem1.loc11_13
// CHECK:STDOUT:   %specific_fn.loc11_13: <specific function> = specific_function %impl.elem1.loc11_13, @Buf.as.IndirectIndexWith.impl.Ref(constants.%facet_value.b56) [concrete = constants.%Buf.as.IndirectIndexWith.impl.Ref.specific_fn]
// CHECK:STDOUT:   %bound_method.loc11_13.2: <bound method> = bound_method %b.ref.loc11_10, %specific_fn.loc11_13
// CHECK:STDOUT:   %.loc11_10: %Buf.e30 = acquire_value %b.ref.loc11_10
// CHECK:STDOUT:   %Buf.as.IndirectIndexWith.impl.Ref.call: ref %i32 = call %bound_method.loc11_13.2(%.loc11_10, %.loc11_12.2)
// CHECK:STDOUT:   %b.ref.loc11_17: ref %Buf.e30 = name_ref b, %b
// CHECK:STDOUT:   %.loc11_18: %Buf.Get.type.8ca = specific_constant imports.%Core.import_ref.38e, @Buf(constants.%facet_value.b56) [concrete = constants.%Buf.Get.ef2]
// CHECK:STDOUT:   %Get.ref: %Buf.Get.type.8ca = name_ref Get, %.loc11_18 [concrete = constants.%Buf.Get.ef2]
// CHECK:STDOUT:   %Buf.Get.bound: <bound method> = bound_method %b.ref.loc11_17, %Get.ref
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %Buf.Get.specific_fn: <specific function> = specific_function %Get.ref, @Buf.Get(constants.%facet_value.b56) [concrete = constants.%Buf.Get.specific_fn]
// CHECK:STDOUT:   %bound_method.loc11_24: <bound method> = bound_method %b.ref.loc11_17, %Buf.Get.specific_fn
// CHECK:STDOUT:   %.loc11_17: %Buf.e30 = acquire_value %b.ref.loc11_17
// CHECK:STDOUT:   %impl.elem0.loc11_23: %.7ee = impl_witness_access constants.%ImplicitAs.impl_witness.b1b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.dcd]
// CHECK:STDOUT:   %bound_method.loc11_23.1: <bound method> = bound_method %int_1, %impl.elem0.loc11_23 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.8b9]
// CHECK:STDOUT:   %specific_fn.loc11_23: <specific function> = specific_function %impl.elem0.loc11_23, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.099]
// CHECK:STDOUT:   %bound_method.loc11_23.2: <bound method> = bound_method %int_1, %specific_fn.loc11_23 [concrete = constants.%bound_method.2f8]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc11_23: init %i64 = call %bound_method.loc11_23.2(%int_1) [concrete = constants.%int_1.836]
// CHECK:STDOUT:   %.loc11_23.1: %i64 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc11_23 [concrete = constants.%int_1.836]
// CHECK:STDOUT:   %.loc11_23.2: %i64 = converted %int_1, %.loc11_23.1 [concrete = constants.%int_1.836]
// CHECK:STDOUT:   %Buf.Get.call: init %i32 = call %bound_method.loc11_24(%.loc11_17, %.loc11_23.2)
// CHECK:STDOUT:   %impl.elem1.loc11_15: %.abe = impl_witness_access constants.%AddWith.impl_witness.d3a, element1 [concrete = constants.%Int.as.AddWith.impl.Op.f9e]
// CHECK:STDOUT:   %bound_method.loc11_15.1: <bound method> = bound_method %Buf.as.IndirectIndexWith.impl.Ref.call, %impl.elem1.loc11_15
// CHECK:STDOUT:   %specific_fn.loc11_15: <specific function> = specific_function %impl.elem1.loc11_15, @Int.as.AddWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.3df]
// CHECK:STDOUT:   %bound_method.loc11_15.2: <bound method> = bound_method %Buf.as.IndirectIndexWith.impl.Ref.call, %specific_fn.loc11_15
// CHECK:STDOUT:   %.loc11_13: %i32 = acquire_value %Buf.as.IndirectIndexWith.impl.Ref.call
// CHECK:STDOUT:   %.loc11_24.1: %i32 = value_of_initializer %Buf.Get.call
// CHECK:STDOUT:   %.loc11_24.2: %i32 = converted %Buf.Get.call, %.loc11_24.1
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call: init %i32 = call %bound_method.loc11_15.2(%.loc11_13, %.loc11_24.2)
// CHECK:STDOUT:   %Destroy.facet.loc9_3.1: %Destroy.type = facet_value constants.%Buf.e30, (constants.%DestroyImpl.impl_witness.209, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.3b4]
// CHECK:STDOUT:   %.loc9_3.2: %Destroy.type = converted constants.%Buf.e30, %Destroy.facet.loc9_3.1 [concrete = constants.%Destroy.facet.3b4]
// CHECK:STDOUT:   %Destroy.facet.loc9_3.2: %Destroy.type = facet_value constants.%Buf.e30, (constants.%DestroyImpl.impl_witness.209, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.3b4]
// CHECK:STDOUT:   %.loc9_3.3: %Destroy.type = converted constants.%Buf.e30, %Destroy.facet.loc9_3.2 [concrete = constants.%Destroy.facet.3b4]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%b.var)
// CHECK:STDOUT:   return %Int.as.AddWith.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_22(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_49(%self.param: ref Core.IntLiteral) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_3.1(%self.param: ref %ptr.a17) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_3.2(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_3.3(%self.param: ref %struct_type.ptr.size.0f7) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc9_3.1: ref %i64 = struct_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc9_3.1: %Destroy.type = facet_value constants.%i64, (constants.%DestroyImpl.impl_witness.92e, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   %.loc9_3.2: %Destroy.type = converted constants.%i64, %Destroy.facet.loc9_3.1 [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   %Destroy.facet.loc9_3.2: %Destroy.type = facet_value constants.%i64, (constants.%DestroyImpl.impl_witness.92e, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   %.loc9_3.3: %Destroy.type = converted constants.%i64, %Destroy.facet.loc9_3.2 [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc9_3.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc9_3.1)
// CHECK:STDOUT:   %.loc9_3.4: ref %ptr.a17 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc9_3.3: %Destroy.type = facet_value constants.%ptr.a17, (constants.%DestroyImpl.impl_witness.b8f, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.abb]
// CHECK:STDOUT:   %.loc9_3.5: %Destroy.type = converted constants.%ptr.a17, %Destroy.facet.loc9_3.3 [concrete = constants.%Destroy.facet.abb]
// CHECK:STDOUT:   %Destroy.facet.loc9_3.4: %Destroy.type = facet_value constants.%ptr.a17, (constants.%DestroyImpl.impl_witness.b8f, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.abb]
// CHECK:STDOUT:   %.loc9_3.6: %Destroy.type = converted constants.%ptr.a17, %Destroy.facet.loc9_3.4 [concrete = constants.%Destroy.facet.abb]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc9_3.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc9_3.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_3.4(%self.param: ref %Buf.e30) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %size.ref: %Buf.elem.8ce = name_ref size, imports.%Core.import_ref.752 [concrete = imports.%field_decl.936]
// CHECK:STDOUT:   %.loc9_3.1: ref %i64 = class_element_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc9_3.1: %Destroy.type = facet_value constants.%i64, (constants.%DestroyImpl.impl_witness.92e, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   %.loc9_3.2: %Destroy.type = converted constants.%i64, %Destroy.facet.loc9_3.1 [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   %Destroy.facet.loc9_3.2: %Destroy.type = facet_value constants.%i64, (constants.%DestroyImpl.impl_witness.92e, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   %.loc9_3.3: %Destroy.type = converted constants.%i64, %Destroy.facet.loc9_3.2 [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc9_3.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc9_3.1)
// CHECK:STDOUT:   %ptr.ref: %Buf.elem.302 = name_ref ptr, imports.%Core.import_ref.6c3 [concrete = imports.%field_decl.fc0]
// CHECK:STDOUT:   %.loc9_3.4: ref %ptr.a17 = class_element_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc9_3.3: %Destroy.type = facet_value constants.%ptr.a17, (constants.%DestroyImpl.impl_witness.b8f, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.abb]
// CHECK:STDOUT:   %.loc9_3.5: %Destroy.type = converted constants.%ptr.a17, %Destroy.facet.loc9_3.3 [concrete = constants.%Destroy.facet.abb]
// CHECK:STDOUT:   %Destroy.facet.loc9_3.4: %Destroy.type = facet_value constants.%ptr.a17, (constants.%DestroyImpl.impl_witness.b8f, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.abb]
// CHECK:STDOUT:   %.loc9_3.6: %Destroy.type = converted constants.%ptr.a17, %Destroy.facet.loc9_3.4 [concrete = constants.%Destroy.facet.abb]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc9_3.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc9_3.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- as_slice.carbon = $as_slice
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Buf.type: type = parameterized_class_name_type @Buf [concrete]
// CHECK:STDOUT:   %Buf.generic: %Buf.type = struct_value () [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %facet_type.bd0: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %T.f84392.1: %facet_type.bd0 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Buf.AsSlice.type.374: type = fn_type @Buf.AsSlice, @Buf(%T.f84392.1) [symbolic]
// CHECK:STDOUT:   %Buf.AsSlice.7c3: %Buf.AsSlice.type.374 = struct_value () [symbolic]
// CHECK:STDOUT:   %Slice.type: type = parameterized_class_name_type @Slice [concrete]
// CHECK:STDOUT:   %Slice.generic: %Slice.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.687: type = fn_type @SubobjectDestroy.WithSelf.Op.loc5 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f: %SubobjectDestroy.WithSelf.Op.type.687 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.8af: <witness> = impl_witness imports.%Copy.impl_witness_table.f44, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value: %facet_type.bd0 = facet_value %i32, (%DestroyImpl.impl_witness.077, %custom_witness.b80, %Copy.impl_witness.8af) [concrete]
// CHECK:STDOUT:   %Buf.e30: type = class_type @Buf, @Buf(%facet_value) [concrete]
// CHECK:STDOUT:   %pattern_type.a9a: type = pattern_type %Buf.e30 [concrete]
// CHECK:STDOUT:   %b.param_patt: %pattern_type.a9a = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt: %pattern_type.a9a = wrapper_binding_pattern b, %b.param_patt [concrete]
// CHECK:STDOUT:   %Slice.7b0: type = class_type @Slice, @Slice(%facet_value) [concrete]
// CHECK:STDOUT:   %.073: Core.Form = init_form %Slice.7b0 [concrete]
// CHECK:STDOUT:   %pattern_type.747: type = pattern_type %Slice.7b0 [concrete]
// CHECK:STDOUT:   %return.param_patt.fc5: %pattern_type.747 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.3ff: %pattern_type.747 = return_slot_pattern %return.param_patt.fc5, %Slice.7b0 [concrete]
// CHECK:STDOUT:   %S.type: type = fn_type @S [concrete]
// CHECK:STDOUT:   %S: %S.type = struct_value () [concrete]
// CHECK:STDOUT:   %Buf.AsSlice.type.330: type = fn_type @Buf.AsSlice, @Buf(%facet_value) [concrete]
// CHECK:STDOUT:   %Buf.AsSlice.06a: %Buf.AsSlice.type.330 = struct_value () [concrete]
// CHECK:STDOUT:   %Buf.AsSlice.specific_fn.d91: <specific function> = specific_function %Buf.AsSlice.06a, @Buf.AsSlice(%facet_value) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Buf = %Core.Buf
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .Slice = %Core.Slice
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Buf: %Buf.type = import_ref Core//prelude/types/buf, Buf, loaded [concrete = constants.%Buf.generic]
// CHECK:STDOUT:   %Core.import_ref.9fa = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.9fa), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.d3c: @Buf.%Buf.AsSlice.type (%Buf.AsSlice.type.374) = import_ref Core//prelude/types/buf, loc{{\d+_\d+}}, loaded [symbolic = @Buf.%Buf.AsSlice (constants.%Buf.AsSlice.7c3)]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.import_ref.6e2 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Copy.impl_witness_table.f44 = impl_witness_table (%Core.import_ref.6e2), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.Slice: %Slice.type = import_ref Core//prelude/types/slice, Slice, loaded [concrete = constants.%Slice.generic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %S.decl: %S.type = fn_decl @S [concrete = constants.%S] {
// CHECK:STDOUT:     %b.param_patt: %pattern_type.a9a = value_param_pattern [concrete = constants.%b.param_patt]
// CHECK:STDOUT:     %b.patt: %pattern_type.a9a = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.747 = out_param_pattern [concrete = constants.%return.param_patt.fc5]
// CHECK:STDOUT:     %return.patt: %pattern_type.747 = return_slot_pattern %return.param_patt, %Slice [concrete = constants.%return.patt.3ff]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Core.ref.loc5_27: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Slice.ref: %Slice.type = name_ref Slice, imports.%Core.Slice [concrete = constants.%Slice.generic]
// CHECK:STDOUT:     %i32.loc5_38: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %facet_value.loc5_41: %facet_type.bd0 = facet_value %i32.loc5_38, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80, constants.%Copy.impl_witness.8af) [concrete = constants.%facet_value]
// CHECK:STDOUT:     %.loc5_41.2: %facet_type.bd0 = converted %i32.loc5_38, %facet_value.loc5_41 [concrete = constants.%facet_value]
// CHECK:STDOUT:     %Slice: type = class_type @Slice, @Slice(constants.%facet_value) [concrete = constants.%Slice.7b0]
// CHECK:STDOUT:     %.loc5_41.3: Core.Form = init_form %Slice [concrete = constants.%.073]
// CHECK:STDOUT:     %b.param: %Buf.e30 = value_param call_param0
// CHECK:STDOUT:     %.loc5_21.1: type = splice_block %Buf [concrete = constants.%Buf.e30] {
// CHECK:STDOUT:       %Core.ref.loc5_9: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Buf.ref: %Buf.type = name_ref Buf, imports.%Core.Buf [concrete = constants.%Buf.generic]
// CHECK:STDOUT:       %i32.loc5_18: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %facet_value.loc5_21: %facet_type.bd0 = facet_value %i32.loc5_18, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80, constants.%Copy.impl_witness.8af) [concrete = constants.%facet_value]
// CHECK:STDOUT:       %.loc5_21.2: %facet_type.bd0 = converted %i32.loc5_18, %facet_value.loc5_21 [concrete = constants.%facet_value]
// CHECK:STDOUT:       %Buf: type = class_type @Buf, @Buf(constants.%facet_value) [concrete = constants.%Buf.e30]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: %Buf.e30 = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref %Slice.7b0 = out_param call_param1
// CHECK:STDOUT:     %return: ref %Slice.7b0 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc5(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @S(%b.param: %Buf.e30) -> out %return.param: %Slice.7b0 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %b.ref: %Buf.e30 = name_ref b, %b
// CHECK:STDOUT:   %.loc6: %Buf.AsSlice.type.330 = specific_constant imports.%Core.import_ref.d3c, @Buf(constants.%facet_value) [concrete = constants.%Buf.AsSlice.06a]
// CHECK:STDOUT:   %AsSlice.ref: %Buf.AsSlice.type.330 = name_ref AsSlice, %.loc6 [concrete = constants.%Buf.AsSlice.06a]
// CHECK:STDOUT:   %Buf.AsSlice.bound: <bound method> = bound_method %b.ref, %AsSlice.ref
// CHECK:STDOUT:   %Buf.AsSlice.specific_fn: <specific function> = specific_function %AsSlice.ref, @Buf.AsSlice(constants.%facet_value) [concrete = constants.%Buf.AsSlice.specific_fn.d91]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %b.ref, %Buf.AsSlice.specific_fn
// CHECK:STDOUT:   %.loc5_41.1: ref %Slice.7b0 = splice_block %return.param {}
// CHECK:STDOUT:   %Buf.AsSlice.call: init %Slice.7b0 to %.loc5_41.1 = call %bound_method(%b.ref)
// CHECK:STDOUT:   return %Buf.AsSlice.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
