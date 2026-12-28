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
// CHECK:STDOUT:   %N.586: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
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
// CHECK:STDOUT:   %i64.builtin: type = int_type signed, %int_64 [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %Buf.type: type = parameterized_class_name_type @Buf [concrete]
// CHECK:STDOUT:   %Buf.generic: %Buf.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %T.745: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0da(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.5a6: type = facet_type <@ImplicitAs, @ImplicitAs(%i64)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.352: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.125: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.44e: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.125 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.c87: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.44e, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_64) [concrete]
// CHECK:STDOUT:   %Buf.Set.type.11e: type = fn_type @Buf.Set, @Buf(%T.745) [symbolic]
// CHECK:STDOUT:   %Buf.Set.554: %Buf.Set.type.11e = struct_value () [symbolic]
// CHECK:STDOUT:   %Buf.Get.type.771: type = fn_type @Buf.Get, @Buf(%T.745) [symbolic]
// CHECK:STDOUT:   %Buf.Get.e03: %Buf.Get.type.771 = struct_value () [symbolic]
// CHECK:STDOUT:   %Buf.Make.type.b84: type = fn_type @Buf.Make, @Buf(%T.745) [symbolic]
// CHECK:STDOUT:   %Buf.Make.05d: %Buf.Make.type.b84 = struct_value () [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc9_22.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.6ec: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.d60edf.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.ac2: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.6ec) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.b73: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N.586) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.40d: %Int.as.Copy.impl.Op.type.b73 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.2b9: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value: %facet_type.130 = facet_value %i32, (%DestroyImpl.impl_witness.ac2, %custom_witness.d60edf.2, %Copy.impl_witness.2b9) [concrete]
// CHECK:STDOUT:   %Buf.455: type = class_type @Buf, @Buf(%facet_value) [concrete]
// CHECK:STDOUT:   %Buf.Make.type.b5b: type = fn_type @Buf.Make, @Buf(%facet_value) [concrete]
// CHECK:STDOUT:   %Buf.Make.d0a: %Buf.Make.type.b5b = struct_value () [concrete]
// CHECK:STDOUT:   %Buf.Get.type.c77: type = fn_type @Buf.Get, @Buf(%facet_value) [concrete]
// CHECK:STDOUT:   %Buf.Get.43b: %Buf.Get.type.c77 = struct_value () [concrete]
// CHECK:STDOUT:   %Buf.Set.type.2e9: type = fn_type @Buf.Set, @Buf(%facet_value) [concrete]
// CHECK:STDOUT:   %Buf.Set.db6: %Buf.Set.type.2e9 = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %struct_type.ptr.size.0f7: type = struct_type {.ptr: %ptr.a17, .size: %i64} [concrete]
// CHECK:STDOUT:   %pattern_type.11f: type = pattern_type %Buf.455 [concrete]
// CHECK:STDOUT:   %b.patt: %pattern_type.11f = ref_binding_pattern b [concrete]
// CHECK:STDOUT:   %b.var_patt: %pattern_type.11f = var_pattern %b.patt [concrete]
// CHECK:STDOUT:   %int_7.29f: Core.IntLiteral = int_value 7 [concrete]
// CHECK:STDOUT:   %Buf.Make.specific_fn: <specific function> = specific_function %Buf.Make.d0a, @Buf.Make(%facet_value) [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.196: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d40: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.196) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.3a0: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %.be9: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.3a0, %ImplicitAs.facet.d40 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.981: <bound method> = bound_method %int_7.29f, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.4f6: <bound method> = bound_method %int_7.29f, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_7.a13: %i32 = int_value 7 [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %int_9.988: Core.IntLiteral = int_value 9 [concrete]
// CHECK:STDOUT:   %Buf.Set.specific_fn: <specific function> = specific_function %Buf.Set.db6, @Buf.Set(%facet_value) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.864: %ImplicitAs.type.5a6 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.352) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.6b9: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i64, %ImplicitAs.facet.864) [concrete]
// CHECK:STDOUT:   %.b6d: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.6b9, %ImplicitAs.facet.864 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.491: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.44e [concrete]
// CHECK:STDOUT:   %bound_method.b36: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.c87 [concrete]
// CHECK:STDOUT:   %int_0.b72: %i64 = int_value 0 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.e26: <bound method> = bound_method %int_9.988, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.9e5: <bound method> = bound_method %int_9.988, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_9.607: %i32 = int_value 9 [concrete]
// CHECK:STDOUT:   %IndexWith.type.df6: type = generic_interface_type @IndexWith [concrete]
// CHECK:STDOUT:   %IndexWith.generic: %IndexWith.type.df6 = struct_value () [concrete]
// CHECK:STDOUT:   %IndirectIndexWith.type.841: type = generic_interface_type @IndirectIndexWith [concrete]
// CHECK:STDOUT:   %IndirectIndexWith.generic: %IndirectIndexWith.type.841 = struct_value () [concrete]
// CHECK:STDOUT:   %IndirectIndexWith.type.da4: type = facet_type <@IndirectIndexWith, @IndirectIndexWith(%i64)> [concrete]
// CHECK:STDOUT:   %Buf.as.IndirectIndexWith.impl.Ref.type.169: type = fn_type @Buf.as.IndirectIndexWith.impl.Ref, @Buf.as.IndirectIndexWith.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %Buf.as.IndirectIndexWith.impl.Ref.d0e: %Buf.as.IndirectIndexWith.impl.Ref.type.169 = struct_value () [symbolic]
// CHECK:STDOUT:   %IndirectIndexWith.impl_witness.9b5: <witness> = impl_witness imports.%IndirectIndexWith.impl_witness_table, @Buf.as.IndirectIndexWith.impl(%facet_value) [concrete]
// CHECK:STDOUT:   %IndirectIndexWith.facet.e58: %IndirectIndexWith.type.da4 = facet_value %Buf.455, (%IndirectIndexWith.impl_witness.9b5) [concrete]
// CHECK:STDOUT:   %IndirectIndexWith.WithSelf.Ref.type.8dc: type = fn_type @IndirectIndexWith.WithSelf.Ref, @IndirectIndexWith.WithSelf(%i64, %IndirectIndexWith.facet.e58) [concrete]
// CHECK:STDOUT:   %.654: type = fn_type_with_self_type %IndirectIndexWith.WithSelf.Ref.type.8dc, %IndirectIndexWith.facet.e58 [concrete]
// CHECK:STDOUT:   %Buf.as.IndirectIndexWith.impl.Ref.type.5fd: type = fn_type @Buf.as.IndirectIndexWith.impl.Ref, @Buf.as.IndirectIndexWith.impl(%facet_value) [concrete]
// CHECK:STDOUT:   %Buf.as.IndirectIndexWith.impl.Ref.4f2: %Buf.as.IndirectIndexWith.impl.Ref.type.5fd = struct_value () [concrete]
// CHECK:STDOUT:   %Buf.as.IndirectIndexWith.impl.Ref.specific_fn: <specific function> = specific_function %Buf.as.IndirectIndexWith.impl.Ref.4f2, @Buf.as.IndirectIndexWith.impl.Ref(%facet_value) [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %Buf.Get.specific_fn: <specific function> = specific_function %Buf.Get.43b, @Buf.Get(%facet_value) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.b34: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.44e [concrete]
// CHECK:STDOUT:   %bound_method.4d5: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.c87 [concrete]
// CHECK:STDOUT:   %int_1.836: %i64 = int_value 1 [concrete]
// CHECK:STDOUT:   %AddWith.type.2ef: type = generic_interface_type @AddWith [concrete]
// CHECK:STDOUT:   %AddWith.generic: %AddWith.type.2ef = struct_value () [concrete]
// CHECK:STDOUT:   %AddWith.type.5d6: type = facet_type <@AddWith, @AddWith(%i32)> [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.bd5: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.05a(%N.586) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.339: %Int.as.AddWith.impl.Op.type.bd5 = struct_value () [symbolic]
// CHECK:STDOUT:   %AddWith.impl_witness.abf: <witness> = impl_witness imports.%AddWith.impl_witness_table.f9e, @Int.as.AddWith.impl.05a(%int_32) [concrete]
// CHECK:STDOUT:   %AddWith.facet.c42: %AddWith.type.5d6 = facet_value %i32, (%AddWith.impl_witness.abf) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.471: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%i32, %AddWith.facet.c42) [concrete]
// CHECK:STDOUT:   %.1f1: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.471, %AddWith.facet.c42 [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.85f: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.05a(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.e4c: %Int.as.AddWith.impl.Op.type.85f = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.453: <specific function> = specific_function %Int.as.AddWith.impl.Op.e4c, @Int.as.AddWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.7: type = fn_type @SubobjectDestroy.WithSelf.Op.loc9_3.5 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.7: %SubobjectDestroy.WithSelf.Op.type.2cb159.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.7: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.7), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Buf.as.DestroyImpl.impl.Op.type.9b2: type = fn_type @Buf.as.DestroyImpl.impl.Op, @Buf.as.DestroyImpl.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %Buf.as.DestroyImpl.impl.Op.ce7: %Buf.as.DestroyImpl.impl.Op.type.9b2 = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.282: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.6da, @Buf.as.DestroyImpl.impl(%facet_value) [concrete]
// CHECK:STDOUT:   %Destroy.facet.407: %Destroy.type = facet_value %Buf.455, (%DestroyImpl.impl_witness.282, %custom_witness.d60edf.7) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .Buf = %Core.Buf
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     .IndexWith = %Core.IndexWith
// CHECK:STDOUT:     .IndirectIndexWith = %Core.IndirectIndexWith
// CHECK:STDOUT:     .AddWith = %Core.AddWith
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.Buf: %Buf.type = import_ref Core//prelude/types/buf, Buf, loaded [concrete = constants.%Buf.generic]
// CHECK:STDOUT:   %Core.import_ref.ad1: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/buf, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.ad1), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
// CHECK:STDOUT:   %Core.import_ref.25a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.25a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.e84f: @Buf.%Buf.Make.type (%Buf.Make.type.b84) = import_ref Core//prelude/types/buf, loc{{\d+_\d+}}, loaded [symbolic = @Buf.%Buf.Make (constants.%Buf.Make.05d)]
// CHECK:STDOUT:   %Core.import_ref.4f9: @Buf.%Buf.Get.type (%Buf.Get.type.771) = import_ref Core//prelude/types/buf, loc{{\d+_\d+}}, loaded [symbolic = @Buf.%Buf.Get (constants.%Buf.Get.e03)]
// CHECK:STDOUT:   %Core.import_ref.2f5: @Buf.%Buf.Set.type (%Buf.Set.type.11e) = import_ref Core//prelude/types/buf, loc{{\d+_\d+}}, loaded [symbolic = @Buf.%Buf.Set (constants.%Buf.Set.554)]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.ffd: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffd), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.IndexWith: %IndexWith.type.df6 = import_ref Core//prelude/operators/index, IndexWith, loaded [concrete = constants.%IndexWith.generic]
// CHECK:STDOUT:   %Core.import_ref.bdd = import_ref Core//prelude/types/buf, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.6fc6: @Buf.as.IndirectIndexWith.impl.%Buf.as.IndirectIndexWith.impl.Ref.type (%Buf.as.IndirectIndexWith.impl.Ref.type.169) = import_ref Core//prelude/types/buf, loc{{\d+_\d+}}, loaded [symbolic = @Buf.as.IndirectIndexWith.impl.%Buf.as.IndirectIndexWith.impl.Ref (constants.%Buf.as.IndirectIndexWith.impl.Ref.d0e)]
// CHECK:STDOUT:   %IndirectIndexWith.impl_witness_table = impl_witness_table (%Core.import_ref.bdd, %Core.import_ref.6fc6), @Buf.as.IndirectIndexWith.impl [concrete]
// CHECK:STDOUT:   %Core.IndirectIndexWith: %IndirectIndexWith.type.841 = import_ref Core//prelude/operators/index, IndirectIndexWith, loaded [concrete = constants.%IndirectIndexWith.generic]
// CHECK:STDOUT:   %Core.AddWith: %AddWith.type.2ef = import_ref Core//prelude/operators/arithmetic, AddWith, loaded [concrete = constants.%AddWith.generic]
// CHECK:STDOUT:   %Core.import_ref.770450.1 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.622: @Int.as.AddWith.impl.05a.%Int.as.AddWith.impl.Op.type (%Int.as.AddWith.impl.Op.type.bd5) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.05a.%Int.as.AddWith.impl.Op (constants.%Int.as.AddWith.impl.Op.339)]
// CHECK:STDOUT:   %AddWith.impl_witness_table.f9e = impl_witness_table (%Core.import_ref.770450.1, %Core.import_ref.622), @Int.as.AddWith.impl.05a [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.f3d: @Buf.as.DestroyImpl.impl.%Buf.as.DestroyImpl.impl.Op.type (%Buf.as.DestroyImpl.impl.Op.type.9b2) = import_ref Core//prelude/types/buf, loc{{\d+_\d+}}, loaded [symbolic = @Buf.as.DestroyImpl.impl.%Buf.as.DestroyImpl.impl.Op (constants.%Buf.as.DestroyImpl.impl.Op.ce7)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.6da = impl_witness_table (%Core.import_ref.f3d), @Buf.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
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
// CHECK:STDOUT:   %b.var: ref %Buf.455 = var_storage %b.var_patt
// CHECK:STDOUT:   %Core.ref.loc9_26: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %Buf.ref.loc9_30: %Buf.type = name_ref Buf, imports.%Core.Buf [concrete = constants.%Buf.generic]
// CHECK:STDOUT:   %i32.loc9_35: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %facet_value.loc9_38: %facet_type.130 = facet_value %i32.loc9_35, (constants.%DestroyImpl.impl_witness.ac2, constants.%custom_witness.d60edf.2, constants.%Copy.impl_witness.2b9) [concrete = constants.%facet_value]
// CHECK:STDOUT:   %.loc9_38: %facet_type.130 = converted %i32.loc9_35, %facet_value.loc9_38 [concrete = constants.%facet_value]
// CHECK:STDOUT:   %Buf.loc9_38: type = class_type @Buf, @Buf(constants.%facet_value) [concrete = constants.%Buf.455]
// CHECK:STDOUT:   %.loc9_39: %Buf.Make.type.b5b = specific_constant imports.%Core.import_ref.e84f, @Buf(constants.%facet_value) [concrete = constants.%Buf.Make.d0a]
// CHECK:STDOUT:   %Make.ref: %Buf.Make.type.b5b = name_ref Make, %.loc9_39 [concrete = constants.%Buf.Make.d0a]
// CHECK:STDOUT:   %n.ref: %i64 = name_ref n, %n
// CHECK:STDOUT:   %int_7: Core.IntLiteral = int_value 7 [concrete = constants.%int_7.29f]
// CHECK:STDOUT:   %Buf.Make.specific_fn: <specific function> = specific_function %Make.ref, @Buf.Make(constants.%facet_value) [concrete = constants.%Buf.Make.specific_fn]
// CHECK:STDOUT:   %.loc9_3.1: ref %Buf.455 = splice_block %b.var {}
// CHECK:STDOUT:   %impl.elem0.loc9: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc9_48.1: <bound method> = bound_method %int_7, %impl.elem0.loc9 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.981]
// CHECK:STDOUT:   %specific_fn.loc9: <specific function> = specific_function %impl.elem0.loc9, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc9_48.2: <bound method> = bound_method %int_7, %specific_fn.loc9 [concrete = constants.%bound_method.4f6]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc9: init %i32 = call %bound_method.loc9_48.2(%int_7) [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %.loc9_48.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc9 [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %.loc9_48.2: %i32 = converted %int_7, %.loc9_48.1 [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %Buf.Make.call: init %Buf.455 to %.loc9_3.1 = call %Buf.Make.specific_fn(%n.ref, %.loc9_48.2)
// CHECK:STDOUT:   assign %b.var, %Buf.Make.call
// CHECK:STDOUT:   %.loc9_22.1: type = splice_block %Buf.loc9_22 [concrete = constants.%Buf.455] {
// CHECK:STDOUT:     %Core.ref.loc9_10: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Buf.ref.loc9_14: %Buf.type = name_ref Buf, imports.%Core.Buf [concrete = constants.%Buf.generic]
// CHECK:STDOUT:     %i32.loc9_19: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %facet_value.loc9_22: %facet_type.130 = facet_value %i32.loc9_19, (constants.%DestroyImpl.impl_witness.ac2, constants.%custom_witness.d60edf.2, constants.%Copy.impl_witness.2b9) [concrete = constants.%facet_value]
// CHECK:STDOUT:     %.loc9_22.2: %facet_type.130 = converted %i32.loc9_19, %facet_value.loc9_22 [concrete = constants.%facet_value]
// CHECK:STDOUT:     %Buf.loc9_22: type = class_type @Buf, @Buf(constants.%facet_value) [concrete = constants.%Buf.455]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %b: ref %Buf.455 = wrapper_binding b, %b.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %b.patt: %pattern_type.11f = ref_binding_pattern b [concrete = constants.%b.patt]
// CHECK:STDOUT:     %b.var_patt: %pattern_type.11f = var_pattern %b.patt [concrete = constants.%b.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %b.ref.loc10: ref %Buf.455 = name_ref b, %b
// CHECK:STDOUT:   %.loc10_4: %Buf.Set.type.2e9 = specific_constant imports.%Core.import_ref.2f5, @Buf(constants.%facet_value) [concrete = constants.%Buf.Set.db6]
// CHECK:STDOUT:   %Set.ref: %Buf.Set.type.2e9 = name_ref Set, %.loc10_4 [concrete = constants.%Buf.Set.db6]
// CHECK:STDOUT:   %Buf.Set.bound: <bound method> = bound_method %b.ref.loc10, %Set.ref
// CHECK:STDOUT:   %int_0.loc10: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %int_9: Core.IntLiteral = int_value 9 [concrete = constants.%int_9.988]
// CHECK:STDOUT:   %Buf.Set.specific_fn: <specific function> = specific_function %Set.ref, @Buf.Set(constants.%facet_value) [concrete = constants.%Buf.Set.specific_fn]
// CHECK:STDOUT:   %bound_method.loc10_13: <bound method> = bound_method %b.ref.loc10, %Buf.Set.specific_fn
// CHECK:STDOUT:   %.loc10_3: %Buf.455 = acquire_value %b.ref.loc10
// CHECK:STDOUT:   %impl.elem0.loc10_9: %.b6d = impl_witness_access constants.%ImplicitAs.impl_witness.352, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.44e]
// CHECK:STDOUT:   %bound_method.loc10_9.1: <bound method> = bound_method %int_0.loc10, %impl.elem0.loc10_9 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.491]
// CHECK:STDOUT:   %specific_fn.loc10_9: <specific function> = specific_function %impl.elem0.loc10_9, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.c87]
// CHECK:STDOUT:   %bound_method.loc10_9.2: <bound method> = bound_method %int_0.loc10, %specific_fn.loc10_9 [concrete = constants.%bound_method.b36]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc10_9: init %i64 = call %bound_method.loc10_9.2(%int_0.loc10) [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %.loc10_9.1: %i64 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc10_9 [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %.loc10_9.2: %i64 = converted %int_0.loc10, %.loc10_9.1 [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %impl.elem0.loc10_12: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc10_12.1: <bound method> = bound_method %int_9, %impl.elem0.loc10_12 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.e26]
// CHECK:STDOUT:   %specific_fn.loc10_12: <specific function> = specific_function %impl.elem0.loc10_12, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc10_12.2: <bound method> = bound_method %int_9, %specific_fn.loc10_12 [concrete = constants.%bound_method.9e5]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc10_12: init %i32 = call %bound_method.loc10_12.2(%int_9) [concrete = constants.%int_9.607]
// CHECK:STDOUT:   %.loc10_12.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc10_12 [concrete = constants.%int_9.607]
// CHECK:STDOUT:   %.loc10_12.2: %i32 = converted %int_9, %.loc10_12.1 [concrete = constants.%int_9.607]
// CHECK:STDOUT:   %Buf.Set.call: init %empty_tuple.type = call %bound_method.loc10_13(%.loc10_3, %.loc10_9.2, %.loc10_12.2)
// CHECK:STDOUT:   %b.ref.loc11_10: ref %Buf.455 = name_ref b, %b
// CHECK:STDOUT:   %int_0.loc11: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc11_12: %.b6d = impl_witness_access constants.%ImplicitAs.impl_witness.352, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.44e]
// CHECK:STDOUT:   %bound_method.loc11_12.1: <bound method> = bound_method %int_0.loc11, %impl.elem0.loc11_12 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.491]
// CHECK:STDOUT:   %specific_fn.loc11_12: <specific function> = specific_function %impl.elem0.loc11_12, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.c87]
// CHECK:STDOUT:   %bound_method.loc11_12.2: <bound method> = bound_method %int_0.loc11, %specific_fn.loc11_12 [concrete = constants.%bound_method.b36]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc11_12: init %i64 = call %bound_method.loc11_12.2(%int_0.loc11) [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %.loc11_12.1: %i64 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc11_12 [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %.loc11_12.2: %i64 = converted %int_0.loc11, %.loc11_12.1 [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %impl.elem1.loc11_13: %.654 = impl_witness_access constants.%IndirectIndexWith.impl_witness.9b5, element1 [concrete = constants.%Buf.as.IndirectIndexWith.impl.Ref.4f2]
// CHECK:STDOUT:   %bound_method.loc11_13.1: <bound method> = bound_method %b.ref.loc11_10, %impl.elem1.loc11_13
// CHECK:STDOUT:   %specific_fn.loc11_13: <specific function> = specific_function %impl.elem1.loc11_13, @Buf.as.IndirectIndexWith.impl.Ref(constants.%facet_value) [concrete = constants.%Buf.as.IndirectIndexWith.impl.Ref.specific_fn]
// CHECK:STDOUT:   %bound_method.loc11_13.2: <bound method> = bound_method %b.ref.loc11_10, %specific_fn.loc11_13
// CHECK:STDOUT:   %.loc11_10: %Buf.455 = acquire_value %b.ref.loc11_10
// CHECK:STDOUT:   %Buf.as.IndirectIndexWith.impl.Ref.call: ref %i32 = call %bound_method.loc11_13.2(%.loc11_10, %.loc11_12.2)
// CHECK:STDOUT:   %b.ref.loc11_17: ref %Buf.455 = name_ref b, %b
// CHECK:STDOUT:   %.loc11_18: %Buf.Get.type.c77 = specific_constant imports.%Core.import_ref.4f9, @Buf(constants.%facet_value) [concrete = constants.%Buf.Get.43b]
// CHECK:STDOUT:   %Get.ref: %Buf.Get.type.c77 = name_ref Get, %.loc11_18 [concrete = constants.%Buf.Get.43b]
// CHECK:STDOUT:   %Buf.Get.bound: <bound method> = bound_method %b.ref.loc11_17, %Get.ref
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %Buf.Get.specific_fn: <specific function> = specific_function %Get.ref, @Buf.Get(constants.%facet_value) [concrete = constants.%Buf.Get.specific_fn]
// CHECK:STDOUT:   %bound_method.loc11_24: <bound method> = bound_method %b.ref.loc11_17, %Buf.Get.specific_fn
// CHECK:STDOUT:   %.loc11_17: %Buf.455 = acquire_value %b.ref.loc11_17
// CHECK:STDOUT:   %impl.elem0.loc11_23: %.b6d = impl_witness_access constants.%ImplicitAs.impl_witness.352, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.44e]
// CHECK:STDOUT:   %bound_method.loc11_23.1: <bound method> = bound_method %int_1, %impl.elem0.loc11_23 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.b34]
// CHECK:STDOUT:   %specific_fn.loc11_23: <specific function> = specific_function %impl.elem0.loc11_23, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.c87]
// CHECK:STDOUT:   %bound_method.loc11_23.2: <bound method> = bound_method %int_1, %specific_fn.loc11_23 [concrete = constants.%bound_method.4d5]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc11_23: init %i64 = call %bound_method.loc11_23.2(%int_1) [concrete = constants.%int_1.836]
// CHECK:STDOUT:   %.loc11_23.1: %i64 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc11_23 [concrete = constants.%int_1.836]
// CHECK:STDOUT:   %.loc11_23.2: %i64 = converted %int_1, %.loc11_23.1 [concrete = constants.%int_1.836]
// CHECK:STDOUT:   %Buf.Get.call: init %i32 = call %bound_method.loc11_24(%.loc11_17, %.loc11_23.2)
// CHECK:STDOUT:   %impl.elem1.loc11_15: %.1f1 = impl_witness_access constants.%AddWith.impl_witness.abf, element1 [concrete = constants.%Int.as.AddWith.impl.Op.e4c]
// CHECK:STDOUT:   %bound_method.loc11_15.1: <bound method> = bound_method %Buf.as.IndirectIndexWith.impl.Ref.call, %impl.elem1.loc11_15
// CHECK:STDOUT:   %specific_fn.loc11_15: <specific function> = specific_function %impl.elem1.loc11_15, @Int.as.AddWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.453]
// CHECK:STDOUT:   %bound_method.loc11_15.2: <bound method> = bound_method %Buf.as.IndirectIndexWith.impl.Ref.call, %specific_fn.loc11_15
// CHECK:STDOUT:   %.loc11_13: %i32 = acquire_value %Buf.as.IndirectIndexWith.impl.Ref.call
// CHECK:STDOUT:   %.loc11_24.1: %i32 = value_of_initializer %Buf.Get.call
// CHECK:STDOUT:   %.loc11_24.2: %i32 = converted %Buf.Get.call, %.loc11_24.1
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call: init %i32 = call %bound_method.loc11_15.2(%.loc11_13, %.loc11_24.2)
// CHECK:STDOUT:   %Destroy.facet.loc9_3.1: %Destroy.type = facet_value constants.%Buf.455, (constants.%DestroyImpl.impl_witness.282, constants.%custom_witness.d60edf.7) [concrete = constants.%Destroy.facet.407]
// CHECK:STDOUT:   %.loc9_3.2: %Destroy.type = converted constants.%Buf.455, %Destroy.facet.loc9_3.1 [concrete = constants.%Destroy.facet.407]
// CHECK:STDOUT:   %Destroy.facet.loc9_3.2: %Destroy.type = facet_value constants.%Buf.455, (constants.%DestroyImpl.impl_witness.282, constants.%custom_witness.d60edf.7) [concrete = constants.%Destroy.facet.407]
// CHECK:STDOUT:   %.loc9_3.3: %Destroy.type = converted constants.%Buf.455, %Destroy.facet.loc9_3.2 [concrete = constants.%Destroy.facet.407]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%b.var)
// CHECK:STDOUT:   return %Int.as.AddWith.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_22.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_22.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_3.1(%self.param: ref %ptr.a17) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_3.2(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_3.3(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_3.4(%self.param: ref %struct_type.ptr.size.0f7) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_3.5(%self.param: ref %Buf.455) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- as_slice.carbon = $as_slice
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Buf.type: type = parameterized_class_name_type @Buf [concrete]
// CHECK:STDOUT:   %Buf.generic: %Buf.type = struct_value () [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %T.745: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Buf.AsSlice.type.848: type = fn_type @Buf.AsSlice, @Buf(%T.745) [symbolic]
// CHECK:STDOUT:   %Buf.AsSlice.f82: %Buf.AsSlice.type.848 = struct_value () [symbolic]
// CHECK:STDOUT:   %Slice.type: type = parameterized_class_name_type @Slice [concrete]
// CHECK:STDOUT:   %Slice.generic: %Slice.type = struct_value () [concrete]
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc5_21.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.6ec: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.d60edf.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.ac2: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.6ec) [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.2b9: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value: %facet_type.130 = facet_value %i32, (%DestroyImpl.impl_witness.ac2, %custom_witness.d60edf.2, %Copy.impl_witness.2b9) [concrete]
// CHECK:STDOUT:   %Buf.455: type = class_type @Buf, @Buf(%facet_value) [concrete]
// CHECK:STDOUT:   %pattern_type.11f: type = pattern_type %Buf.455 [concrete]
// CHECK:STDOUT:   %b.param_patt: %pattern_type.11f = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt: %pattern_type.11f = wrapper_binding_pattern b, %b.param_patt [concrete]
// CHECK:STDOUT:   %Slice.4c7: type = class_type @Slice, @Slice(%facet_value) [concrete]
// CHECK:STDOUT:   %.4b8: Core.Form = init_form %Slice.4c7 [concrete]
// CHECK:STDOUT:   %pattern_type.930: type = pattern_type %Slice.4c7 [concrete]
// CHECK:STDOUT:   %return.param_patt.75a: %pattern_type.930 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.eb3: %pattern_type.930 = return_slot_pattern %return.param_patt.75a, %Slice.4c7 [concrete]
// CHECK:STDOUT:   %S.type: type = fn_type @S [concrete]
// CHECK:STDOUT:   %S: %S.type = struct_value () [concrete]
// CHECK:STDOUT:   %Buf.AsSlice.type.9a2: type = fn_type @Buf.AsSlice, @Buf(%facet_value) [concrete]
// CHECK:STDOUT:   %Buf.AsSlice.933: %Buf.AsSlice.type.9a2 = struct_value () [concrete]
// CHECK:STDOUT:   %Buf.AsSlice.specific_fn.5b1: <specific function> = specific_function %Buf.AsSlice.933, @Buf.AsSlice(%facet_value) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Buf = %Core.Buf
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .Slice = %Core.Slice
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Buf: %Buf.type = import_ref Core//prelude/types/buf, Buf, loaded [concrete = constants.%Buf.generic]
// CHECK:STDOUT:   %Core.import_ref.25a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.25a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.105: @Buf.%Buf.AsSlice.type (%Buf.AsSlice.type.848) = import_ref Core//prelude/types/buf, loc{{\d+_\d+}}, loaded [symbolic = @Buf.%Buf.AsSlice (constants.%Buf.AsSlice.f82)]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.240 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.240), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.Slice: %Slice.type = import_ref Core//prelude/types/slice, Slice, loaded [concrete = constants.%Slice.generic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %S.decl: %S.type = fn_decl @S [concrete = constants.%S] {
// CHECK:STDOUT:     %b.param_patt: %pattern_type.11f = value_param_pattern [concrete = constants.%b.param_patt]
// CHECK:STDOUT:     %b.patt: %pattern_type.11f = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.930 = out_param_pattern [concrete = constants.%return.param_patt.75a]
// CHECK:STDOUT:     %return.patt: %pattern_type.930 = return_slot_pattern %return.param_patt, %Slice [concrete = constants.%return.patt.eb3]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Core.ref.loc5_27: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Slice.ref: %Slice.type = name_ref Slice, imports.%Core.Slice [concrete = constants.%Slice.generic]
// CHECK:STDOUT:     %i32.loc5_38: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %facet_value.loc5_41: %facet_type.130 = facet_value %i32.loc5_38, (constants.%DestroyImpl.impl_witness.ac2, constants.%custom_witness.d60edf.2, constants.%Copy.impl_witness.2b9) [concrete = constants.%facet_value]
// CHECK:STDOUT:     %.loc5_41.2: %facet_type.130 = converted %i32.loc5_38, %facet_value.loc5_41 [concrete = constants.%facet_value]
// CHECK:STDOUT:     %Slice: type = class_type @Slice, @Slice(constants.%facet_value) [concrete = constants.%Slice.4c7]
// CHECK:STDOUT:     %.loc5_41.3: Core.Form = init_form %Slice [concrete = constants.%.4b8]
// CHECK:STDOUT:     %b.param: %Buf.455 = value_param call_param0
// CHECK:STDOUT:     %.loc5_21.1: type = splice_block %Buf [concrete = constants.%Buf.455] {
// CHECK:STDOUT:       %Core.ref.loc5_9: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Buf.ref: %Buf.type = name_ref Buf, imports.%Core.Buf [concrete = constants.%Buf.generic]
// CHECK:STDOUT:       %i32.loc5_18: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %facet_value.loc5_21: %facet_type.130 = facet_value %i32.loc5_18, (constants.%DestroyImpl.impl_witness.ac2, constants.%custom_witness.d60edf.2, constants.%Copy.impl_witness.2b9) [concrete = constants.%facet_value]
// CHECK:STDOUT:       %.loc5_21.2: %facet_type.130 = converted %i32.loc5_18, %facet_value.loc5_21 [concrete = constants.%facet_value]
// CHECK:STDOUT:       %Buf: type = class_type @Buf, @Buf(constants.%facet_value) [concrete = constants.%Buf.455]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: %Buf.455 = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref %Slice.4c7 = out_param call_param1
// CHECK:STDOUT:     %return: ref %Slice.4c7 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc5_21.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc5_21.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @S(%b.param: %Buf.455) -> out %return.param: %Slice.4c7 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %b.ref: %Buf.455 = name_ref b, %b
// CHECK:STDOUT:   %.loc6: %Buf.AsSlice.type.9a2 = specific_constant imports.%Core.import_ref.105, @Buf(constants.%facet_value) [concrete = constants.%Buf.AsSlice.933]
// CHECK:STDOUT:   %AsSlice.ref: %Buf.AsSlice.type.9a2 = name_ref AsSlice, %.loc6 [concrete = constants.%Buf.AsSlice.933]
// CHECK:STDOUT:   %Buf.AsSlice.bound: <bound method> = bound_method %b.ref, %AsSlice.ref
// CHECK:STDOUT:   %Buf.AsSlice.specific_fn: <specific function> = specific_function %AsSlice.ref, @Buf.AsSlice(constants.%facet_value) [concrete = constants.%Buf.AsSlice.specific_fn.5b1]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %b.ref, %Buf.AsSlice.specific_fn
// CHECK:STDOUT:   %.loc5_41.1: ref %Slice.4c7 = splice_block %return.param {}
// CHECK:STDOUT:   %Buf.AsSlice.call: init %Slice.4c7 to %.loc5_41.1 = call %bound_method(%b.ref)
// CHECK:STDOUT:   return %Buf.AsSlice.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
