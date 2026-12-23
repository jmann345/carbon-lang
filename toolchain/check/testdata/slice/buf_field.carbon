// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/slice/buf_field.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/slice/buf_field.carbon

// Fork (UA-2, fork/upstream/plan.md §0.6 W-108 row): a `Core.Buf(i32)` held
// in a class FIELD, destroyed through the owner's `Destroy` witness at scope
// end — the pin for W-108 ("A `Core.Buf` stored in a field is not freed",
// docs/design/slices.md, 0.1 limits). The lower twin
// (lower/testdata/slice/buf_field.carbon) decides whether `free` is reached
// (R-3); this file pins the check-level shape. Dump ranges only around the
// function bodies, as buf.carbon does (W-121).

// --- synthesized_owner.carbon

library "[[@TEST_NAME]]";

// `Owner` declares no `DestroyImpl` impl, so destroy lookup builds the
// synthesized `SubobjectDestroy` witness: `GetClassDestroyFormat` answers
// `NonTrivial` (the field walk finds `Buf(i32)`'s declared witness) and
// upstream's `MakeSubobjectDestroyOpBody` (PR 7840) calls `SelfDestruct` on
// the field. At the end of `F`: the `Core.SelfDestruct` call on `o`; in
// `generated`, `Owner`'s `SubobjectDestroy` body with a `class_element_access`
// of `b` and a `SelfDestruct` call bound to it.
class Owner {
  var b: Core.Buf(i32);
}

//@dump-sem-ir-begin
fn F(n: i64) -> i32 {
  var o: Owner = {.b = Core.Buf(i32).Make(n, 7)};
  return o.b.Get(0);
}
//@dump-sem-ir-end

// --- declared_owner.carbon

library "[[@TEST_NAME]]";

// `OwnerWithOp` declares its own `DestroyImpl` impl. Since upstream 05a7ecbd3
// (taken at UA-3) `Core.Destroy` is `SubobjectDestroy & DestroyImpl` and
// `Core.SelfDestruct` calls the declared `DestroyImpl.Op` and then the
// synthesized `SubobjectDestroy.Op`. At the end of `G`: the `Core.SelfDestruct`
// call on `o`; in `generated`, `OwnerWithOp`'s `SubobjectDestroy` body with
// the field walk and a `SelfDestruct` call on `b` (W-126 discharged; before
// UA-3 the declared impl was selected whole, D-SL-16, and no field was walked).
class OwnerWithOp {
  var b: Core.Buf(i32);

  impl as Core.DestroyImpl {
    fn Op(unused ref self) {}
  }
}

//@dump-sem-ir-begin
fn G(n: i64) -> i32 {
  var o: OwnerWithOp = {.b = Core.Buf(i32).Make(n, 7)};
  return o.b.Get(0);
}
//@dump-sem-ir-end

// CHECK:STDOUT: --- synthesized_owner.carbon = $synthesized_owner
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Owner: type = class_type @Owner [concrete]
// CHECK:STDOUT:   %Buf.type: type = parameterized_class_name_type @Buf [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Buf.generic: %Buf.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %N.fe9: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %i64.builtin: type = int_type signed, %int_64 [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %T.ee8: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %pattern_type.c0e: type = pattern_type %i64 [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.71e: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.4a8: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.71e = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.5a6: type = facet_type <@ImplicitAs, @ImplicitAs(%i64)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.402: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.2dc, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.934: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.cdf: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.934 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.df3: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.cdf, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_64) [concrete]
// CHECK:STDOUT:   %n.param_patt: %pattern_type.c0e = value_param_pattern [concrete]
// CHECK:STDOUT:   %n.patt: %pattern_type.c0e = wrapper_binding_pattern n, %n.param_patt [concrete]
// CHECK:STDOUT:   %Buf.Get.type.39a: type = fn_type @Buf.Get, @Buf(%T.ee8) [symbolic]
// CHECK:STDOUT:   %Buf.Get.c7e: %Buf.Get.type.39a = struct_value () [symbolic]
// CHECK:STDOUT:   %Buf.Make.type.9b1: type = fn_type @Buf.Make, @Buf(%T.ee8) [symbolic]
// CHECK:STDOUT:   %Buf.Make.fa4: %Buf.Make.type.9b1 = struct_value () [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.6f4: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dc5: %T.as_type.as.DestroyImpl.impl.Op.type.6f4 = struct_value () [symbolic]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc12_22.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.6ec: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.d60edf.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.064: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.6ec) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.ce0: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N.fe9) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.21d: %Int.as.Copy.impl.Op.type.ce0 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.a09: <witness> = impl_witness imports.%Copy.impl_witness_table.d7c, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value: %facet_type.130 = facet_value %i32, (%DestroyImpl.impl_witness.064, %custom_witness.d60edf.2, %Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %Buf.ae9: type = class_type @Buf, @Buf(%facet_value) [concrete]
// CHECK:STDOUT:   %Buf.Make.type.4b1: type = fn_type @Buf.Make, @Buf(%facet_value) [concrete]
// CHECK:STDOUT:   %Buf.Make.362: %Buf.Make.type.4b1 = struct_value () [concrete]
// CHECK:STDOUT:   %Buf.Get.type.f43: type = fn_type @Buf.Get, @Buf(%facet_value) [concrete]
// CHECK:STDOUT:   %Buf.Get.964: %Buf.Get.type.f43 = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %struct_type.ptr.size.0f7: type = struct_type {.ptr: %ptr.a17, .size: %i64} [concrete]
// CHECK:STDOUT:   %Owner.elem: type = unbound_element_type %Owner, %Buf.ae9 [concrete]
// CHECK:STDOUT:   %struct_type.b.ef8: type = struct_type {.b: %Buf.ae9} [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.287: type = pattern_type %Owner [concrete]
// CHECK:STDOUT:   %o.patt: %pattern_type.287 = ref_binding_pattern o [concrete]
// CHECK:STDOUT:   %o.var_patt: %pattern_type.287 = var_pattern %o.patt [concrete]
// CHECK:STDOUT:   %int_7.29f: Core.IntLiteral = int_value 7 [concrete]
// CHECK:STDOUT:   %Buf.Make.specific_fn: <specific function> = specific_function %Buf.Make.362, @Buf.Make(%facet_value) [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.c2c: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.2dc, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.972: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.c2c) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.778: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.972) [concrete]
// CHECK:STDOUT:   %.8ee: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.778, %ImplicitAs.facet.972 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.e85: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c73: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.e85 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.7e1: <bound method> = bound_method %int_7.29f, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c73 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.54a: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.c73, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.003: <bound method> = bound_method %int_7.29f, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.54a [concrete]
// CHECK:STDOUT:   %int_7.a13: %i32 = int_value 7 [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %Buf.Get.specific_fn: <specific function> = specific_function %Buf.Get.964, @Buf.Get(%facet_value) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.a29: %ImplicitAs.type.5a6 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.402) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.ac2: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i64, %ImplicitAs.facet.a29) [concrete]
// CHECK:STDOUT:   %.752: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.ac2, %ImplicitAs.facet.a29 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.97f: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.cdf [concrete]
// CHECK:STDOUT:   %bound_method.3a4: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.df3 [concrete]
// CHECK:STDOUT:   %int_0.b72: %i64 = int_value 0 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.7: type = fn_type @SubobjectDestroy.WithSelf.Op.loc17_3.5 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.7: %SubobjectDestroy.WithSelf.Op.type.2cb159.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.7: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.7), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Buf.as.DestroyImpl.impl.Op.type.126: type = fn_type @Buf.as.DestroyImpl.impl.Op, @Buf.as.DestroyImpl.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %Buf.as.DestroyImpl.impl.Op.6e8: %Buf.as.DestroyImpl.impl.Op.type.126 = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.5f1: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.928, @Buf.as.DestroyImpl.impl(%facet_value) [concrete]
// CHECK:STDOUT:   %Destroy.facet.e04: %Destroy.type = facet_value %Buf.ae9, (%DestroyImpl.impl_witness.5f1, %custom_witness.d60edf.7) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.9: type = fn_type @SubobjectDestroy.WithSelf.Op.loc17_3.7 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.9: %SubobjectDestroy.WithSelf.Op.type.2cb159.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.d0e: %SubobjectDestroy.type = facet_value %Owner, (%custom_witness.d60edf.9) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.752: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.d0e) [concrete]
// CHECK:STDOUT:   %Destroy.facet.bfe: %Destroy.type = facet_value %Owner, (%DestroyImpl.impl_witness.752, %custom_witness.d60edf.9) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Buf = %Core.Buf
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Buf: %Buf.type = import_ref Core//prelude/types/buf, Buf, loaded [concrete = constants.%Buf.generic]
// CHECK:STDOUT:   %Core.import_ref.902: @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.71e) = import_ref Core//prelude/types/buf, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.4a8)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.2dc = impl_witness_table (%Core.import_ref.902), @Core.IntLiteral.as.ImplicitAs.impl.0a5 [concrete]
// CHECK:STDOUT:   %Core.import_ref.9f8: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.6f4) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dc5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.9f8), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.41c: @Buf.%Buf.Make.type (%Buf.Make.type.9b1) = import_ref Core//prelude/types/buf, loc{{\d+_\d+}}, loaded [symbolic = @Buf.%Buf.Make (constants.%Buf.Make.fa4)]
// CHECK:STDOUT:   %Core.import_ref.d0a9: @Buf.%Buf.Get.type (%Buf.Get.type.39a) = import_ref Core//prelude/types/buf, loc{{\d+_\d+}}, loaded [symbolic = @Buf.%Buf.Get (constants.%Buf.Get.c7e)]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.857: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.ce0) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.21d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.857), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.3d4: @Buf.as.DestroyImpl.impl.%Buf.as.DestroyImpl.impl.Op.type (%Buf.as.DestroyImpl.impl.Op.type.126) = import_ref Core//prelude/types/buf, loc{{\d+_\d+}}, loaded [symbolic = @Buf.as.DestroyImpl.impl.%Buf.as.DestroyImpl.impl.Op (constants.%Buf.as.DestroyImpl.impl.Op.6e8)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.928 = impl_witness_table (%Core.import_ref.3d4), @Buf.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %n.param_patt: %pattern_type.c0e = value_param_pattern [concrete = constants.%n.param_patt]
// CHECK:STDOUT:     %n.patt: %pattern_type.c0e = wrapper_binding_pattern n, %n.param_patt [concrete = constants.%n.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc16 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc16: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc16: Core.Form = init_form %i32.loc16 [concrete = constants.%.0b3]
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
// CHECK:STDOUT:   %o.var: ref %Owner = var_storage %o.var_patt
// CHECK:STDOUT:   %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %Buf.ref: %Buf.type = name_ref Buf, imports.%Core.Buf [concrete = constants.%Buf.generic]
// CHECK:STDOUT:   %i32.loc17: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %facet_value: %facet_type.130 = facet_value %i32.loc17, (constants.%DestroyImpl.impl_witness.064, constants.%custom_witness.d60edf.2, constants.%Copy.impl_witness.a09) [concrete = constants.%facet_value]
// CHECK:STDOUT:   %.loc17_36: %facet_type.130 = converted %i32.loc17, %facet_value [concrete = constants.%facet_value]
// CHECK:STDOUT:   %Buf: type = class_type @Buf, @Buf(constants.%facet_value) [concrete = constants.%Buf.ae9]
// CHECK:STDOUT:   %.loc17_37: %Buf.Make.type.4b1 = specific_constant imports.%Core.import_ref.41c, @Buf(constants.%facet_value) [concrete = constants.%Buf.Make.362]
// CHECK:STDOUT:   %Make.ref: %Buf.Make.type.4b1 = name_ref Make, %.loc17_37 [concrete = constants.%Buf.Make.362]
// CHECK:STDOUT:   %n.ref: %i64 = name_ref n, %n
// CHECK:STDOUT:   %int_7: Core.IntLiteral = int_value 7 [concrete = constants.%int_7.29f]
// CHECK:STDOUT:   %Buf.Make.specific_fn: <specific function> = specific_function %Make.ref, @Buf.Make(constants.%facet_value) [concrete = constants.%Buf.Make.specific_fn]
// CHECK:STDOUT:   %.loc17_48.1: ref %Buf.ae9 = class_element_access %o.var, element0
// CHECK:STDOUT:   %impl.elem0.loc17: %.8ee = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c73]
// CHECK:STDOUT:   %bound_method.loc17_46.1: <bound method> = bound_method %int_7, %impl.elem0.loc17 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.7e1]
// CHECK:STDOUT:   %specific_fn.loc17: <specific function> = specific_function %impl.elem0.loc17, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.54a]
// CHECK:STDOUT:   %bound_method.loc17_46.2: <bound method> = bound_method %int_7, %specific_fn.loc17 [concrete = constants.%bound_method.003]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc17: init %i32 = call %bound_method.loc17_46.2(%int_7) [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %.loc17_46.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc17 [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %.loc17_46.2: %i32 = converted %int_7, %.loc17_46.1 [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %Buf.Make.call: init %Buf.ae9 to %.loc17_48.1 = call %Buf.Make.specific_fn(%n.ref, %.loc17_46.2)
// CHECK:STDOUT:   %.loc17_48.2: %struct_type.b.ef8 = struct_literal (%Buf.Make.call)
// CHECK:STDOUT:   %.loc17_48.3: init %Owner to %o.var = class_init (%Buf.Make.call)
// CHECK:STDOUT:   %.loc17_3.1: init %Owner = converted %.loc17_48.2, %.loc17_48.3
// CHECK:STDOUT:   assign %o.var, %.loc17_3.1
// CHECK:STDOUT:   %Owner.ref: type = name_ref Owner, file.%Owner.decl [concrete = constants.%Owner]
// CHECK:STDOUT:   %o: ref %Owner = wrapper_binding o, %o.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %o.patt: %pattern_type.287 = ref_binding_pattern o [concrete = constants.%o.patt]
// CHECK:STDOUT:     %o.var_patt: %pattern_type.287 = var_pattern %o.patt [concrete = constants.%o.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %o.ref: ref %Owner = name_ref o, %o
// CHECK:STDOUT:   %b.ref: %Owner.elem = name_ref b, @Owner.%field_decl [concrete = @Owner.%field_decl]
// CHECK:STDOUT:   %.loc18_11.1: ref %Buf.ae9 = class_element_access %o.ref, element0
// CHECK:STDOUT:   %.loc18_13: %Buf.Get.type.f43 = specific_constant imports.%Core.import_ref.d0a9, @Buf(constants.%facet_value) [concrete = constants.%Buf.Get.964]
// CHECK:STDOUT:   %Get.ref: %Buf.Get.type.f43 = name_ref Get, %.loc18_13 [concrete = constants.%Buf.Get.964]
// CHECK:STDOUT:   %Buf.Get.bound: <bound method> = bound_method %.loc18_11.1, %Get.ref
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %Buf.Get.specific_fn: <specific function> = specific_function %Get.ref, @Buf.Get(constants.%facet_value) [concrete = constants.%Buf.Get.specific_fn]
// CHECK:STDOUT:   %bound_method.loc18_19: <bound method> = bound_method %.loc18_11.1, %Buf.Get.specific_fn
// CHECK:STDOUT:   %.loc18_11.2: %Buf.ae9 = acquire_value %.loc18_11.1
// CHECK:STDOUT:   %impl.elem0.loc18: %.752 = impl_witness_access constants.%ImplicitAs.impl_witness.402, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.cdf]
// CHECK:STDOUT:   %bound_method.loc18_18.1: <bound method> = bound_method %int_0, %impl.elem0.loc18 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.97f]
// CHECK:STDOUT:   %specific_fn.loc18: <specific function> = specific_function %impl.elem0.loc18, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.df3]
// CHECK:STDOUT:   %bound_method.loc18_18.2: <bound method> = bound_method %int_0, %specific_fn.loc18 [concrete = constants.%bound_method.3a4]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc18: init %i64 = call %bound_method.loc18_18.2(%int_0) [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %.loc18_18.1: %i64 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc18 [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %.loc18_18.2: %i64 = converted %int_0, %.loc18_18.1 [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %Buf.Get.call: init %i32 = call %bound_method.loc18_19(%.loc18_11.2, %.loc18_18.2)
// CHECK:STDOUT:   %Destroy.facet.loc17_3.1: %Destroy.type = facet_value constants.%Owner, (constants.%DestroyImpl.impl_witness.752, constants.%custom_witness.d60edf.9) [concrete = constants.%Destroy.facet.bfe]
// CHECK:STDOUT:   %.loc17_3.2: %Destroy.type = converted constants.%Owner, %Destroy.facet.loc17_3.1 [concrete = constants.%Destroy.facet.bfe]
// CHECK:STDOUT:   %Destroy.facet.loc17_3.2: %Destroy.type = facet_value constants.%Owner, (constants.%DestroyImpl.impl_witness.752, constants.%custom_witness.d60edf.9) [concrete = constants.%Destroy.facet.bfe]
// CHECK:STDOUT:   %.loc17_3.3: %Destroy.type = converted constants.%Owner, %Destroy.facet.loc17_3.2 [concrete = constants.%Destroy.facet.bfe]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%o.var)
// CHECK:STDOUT:   return %Buf.Get.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_3.1(%self.param: ref %ptr.a17) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_3.2(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_3.3(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_3.4(%self.param: ref %struct_type.ptr.size.0f7) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_3.5(%self.param: ref %Buf.ae9) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_3.6(%self.param: ref %struct_type.b.ef8) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc17_3.1: ref %Buf.ae9 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc17_3.1: %Destroy.type = facet_value constants.%Buf.ae9, (constants.%DestroyImpl.impl_witness.5f1, constants.%custom_witness.d60edf.7) [concrete = constants.%Destroy.facet.e04]
// CHECK:STDOUT:   %.loc17_3.2: %Destroy.type = converted constants.%Buf.ae9, %Destroy.facet.loc17_3.1 [concrete = constants.%Destroy.facet.e04]
// CHECK:STDOUT:   %Destroy.facet.loc17_3.2: %Destroy.type = facet_value constants.%Buf.ae9, (constants.%DestroyImpl.impl_witness.5f1, constants.%custom_witness.d60edf.7) [concrete = constants.%Destroy.facet.e04]
// CHECK:STDOUT:   %.loc17_3.3: %Destroy.type = converted constants.%Buf.ae9, %Destroy.facet.loc17_3.2 [concrete = constants.%Destroy.facet.e04]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc17_3.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_3.7(%self.param: ref %Owner) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %b.ref: %Owner.elem = name_ref b, @Owner.%field_decl [concrete = @Owner.%field_decl]
// CHECK:STDOUT:   %.loc17_3.1: ref %Buf.ae9 = class_element_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc17_3.1: %Destroy.type = facet_value constants.%Buf.ae9, (constants.%DestroyImpl.impl_witness.5f1, constants.%custom_witness.d60edf.7) [concrete = constants.%Destroy.facet.e04]
// CHECK:STDOUT:   %.loc17_3.2: %Destroy.type = converted constants.%Buf.ae9, %Destroy.facet.loc17_3.1 [concrete = constants.%Destroy.facet.e04]
// CHECK:STDOUT:   %Destroy.facet.loc17_3.2: %Destroy.type = facet_value constants.%Buf.ae9, (constants.%DestroyImpl.impl_witness.5f1, constants.%custom_witness.d60edf.7) [concrete = constants.%Destroy.facet.e04]
// CHECK:STDOUT:   %.loc17_3.3: %Destroy.type = converted constants.%Buf.ae9, %Destroy.facet.loc17_3.2 [concrete = constants.%Destroy.facet.e04]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc17_3.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- declared_owner.carbon = $declared_owner
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %OwnerWithOp: type = class_type @OwnerWithOp [concrete]
// CHECK:STDOUT:   %Buf.type: type = parameterized_class_name_type @Buf [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Buf.generic: %Buf.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %N.fe9: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %i64.builtin: type = int_type signed, %int_64 [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %T.ee8: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %pattern_type.c0e: type = pattern_type %i64 [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.71e: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.4a8: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.71e = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.5a6: type = facet_type <@ImplicitAs, @ImplicitAs(%i64)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.402: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.2dc, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.934: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.cdf: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.934 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.df3: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.cdf, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_64) [concrete]
// CHECK:STDOUT:   %n.param_patt: %pattern_type.c0e = value_param_pattern [concrete]
// CHECK:STDOUT:   %n.patt: %pattern_type.c0e = wrapper_binding_pattern n, %n.param_patt [concrete]
// CHECK:STDOUT:   %Buf.Get.type.39a: type = fn_type @Buf.Get, @Buf(%T.ee8) [symbolic]
// CHECK:STDOUT:   %Buf.Get.c7e: %Buf.Get.type.39a = struct_value () [symbolic]
// CHECK:STDOUT:   %Buf.Make.type.9b1: type = fn_type @Buf.Make, @Buf(%T.ee8) [symbolic]
// CHECK:STDOUT:   %Buf.Make.fa4: %Buf.Make.type.9b1 = struct_value () [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.6f4: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dc5: %T.as_type.as.DestroyImpl.impl.Op.type.6f4 = struct_value () [symbolic]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc12_22.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.6ec: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.d60edf.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.064: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.6ec) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.ce0: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N.fe9) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.21d: %Int.as.Copy.impl.Op.type.ce0 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.a09: <witness> = impl_witness imports.%Copy.impl_witness_table.d7c, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value: %facet_type.130 = facet_value %i32, (%DestroyImpl.impl_witness.064, %custom_witness.d60edf.2, %Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %Buf.ae9: type = class_type @Buf, @Buf(%facet_value) [concrete]
// CHECK:STDOUT:   %Buf.Make.type.4b1: type = fn_type @Buf.Make, @Buf(%facet_value) [concrete]
// CHECK:STDOUT:   %Buf.Make.362: %Buf.Make.type.4b1 = struct_value () [concrete]
// CHECK:STDOUT:   %Buf.Get.type.f43: type = fn_type @Buf.Get, @Buf(%facet_value) [concrete]
// CHECK:STDOUT:   %Buf.Get.964: %Buf.Get.type.f43 = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %struct_type.ptr.size.0f7: type = struct_type {.ptr: %ptr.a17, .size: %i64} [concrete]
// CHECK:STDOUT:   %OwnerWithOp.elem: type = unbound_element_type %OwnerWithOp, %Buf.ae9 [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.a7b: <witness> = impl_witness @OwnerWithOp.as.DestroyImpl.impl.%DestroyImpl.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.566: type = pattern_type %OwnerWithOp [concrete]
// CHECK:STDOUT:   %struct_type.b.ef8: type = struct_type {.b: %Buf.ae9} [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %G.type: type = fn_type @G [concrete]
// CHECK:STDOUT:   %G: %G.type = struct_value () [concrete]
// CHECK:STDOUT:   %o.patt: %pattern_type.566 = ref_binding_pattern o [concrete]
// CHECK:STDOUT:   %o.var_patt: %pattern_type.566 = var_pattern %o.patt [concrete]
// CHECK:STDOUT:   %int_7.29f: Core.IntLiteral = int_value 7 [concrete]
// CHECK:STDOUT:   %Buf.Make.specific_fn: <specific function> = specific_function %Buf.Make.362, @Buf.Make(%facet_value) [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.c2c: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.2dc, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.972: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.c2c) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.778: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.972) [concrete]
// CHECK:STDOUT:   %.8ee: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.778, %ImplicitAs.facet.972 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.e85: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c73: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.e85 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.7e1: <bound method> = bound_method %int_7.29f, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c73 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.54a: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.c73, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.003: <bound method> = bound_method %int_7.29f, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.54a [concrete]
// CHECK:STDOUT:   %int_7.a13: %i32 = int_value 7 [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %Buf.Get.specific_fn: <specific function> = specific_function %Buf.Get.964, @Buf.Get(%facet_value) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.a29: %ImplicitAs.type.5a6 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.402) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.ac2: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i64, %ImplicitAs.facet.a29) [concrete]
// CHECK:STDOUT:   %.752: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.ac2, %ImplicitAs.facet.a29 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.97f: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.cdf [concrete]
// CHECK:STDOUT:   %bound_method.3a4: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.df3 [concrete]
// CHECK:STDOUT:   %int_0.b72: %i64 = int_value 0 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.7: type = fn_type @SubobjectDestroy.WithSelf.Op.loc21_3.5 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.7: %SubobjectDestroy.WithSelf.Op.type.2cb159.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.7: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.7), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Buf.as.DestroyImpl.impl.Op.type.126: type = fn_type @Buf.as.DestroyImpl.impl.Op, @Buf.as.DestroyImpl.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %Buf.as.DestroyImpl.impl.Op.6e8: %Buf.as.DestroyImpl.impl.Op.type.126 = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.5f1: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.928, @Buf.as.DestroyImpl.impl(%facet_value) [concrete]
// CHECK:STDOUT:   %Destroy.facet.e04: %Destroy.type = facet_value %Buf.ae9, (%DestroyImpl.impl_witness.5f1, %custom_witness.d60edf.7) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.9: type = fn_type @SubobjectDestroy.WithSelf.Op.loc21_3.7 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.9: %SubobjectDestroy.WithSelf.Op.type.2cb159.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.dc0: %Destroy.type = facet_value %OwnerWithOp, (%DestroyImpl.impl_witness.a7b, %custom_witness.d60edf.9) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Buf = %Core.Buf
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Buf: %Buf.type = import_ref Core//prelude/types/buf, Buf, loaded [concrete = constants.%Buf.generic]
// CHECK:STDOUT:   %Core.import_ref.902: @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.71e) = import_ref Core//prelude/types/buf, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.4a8)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.2dc = impl_witness_table (%Core.import_ref.902), @Core.IntLiteral.as.ImplicitAs.impl.0a5 [concrete]
// CHECK:STDOUT:   %Core.import_ref.9f8: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.6f4) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dc5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.9f8), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.41c: @Buf.%Buf.Make.type (%Buf.Make.type.9b1) = import_ref Core//prelude/types/buf, loc{{\d+_\d+}}, loaded [symbolic = @Buf.%Buf.Make (constants.%Buf.Make.fa4)]
// CHECK:STDOUT:   %Core.import_ref.d0a9: @Buf.%Buf.Get.type (%Buf.Get.type.39a) = import_ref Core//prelude/types/buf, loc{{\d+_\d+}}, loaded [symbolic = @Buf.%Buf.Get (constants.%Buf.Get.c7e)]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.857: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.ce0) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.21d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.857), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.3d4: @Buf.as.DestroyImpl.impl.%Buf.as.DestroyImpl.impl.Op.type (%Buf.as.DestroyImpl.impl.Op.type.126) = import_ref Core//prelude/types/buf, loc{{\d+_\d+}}, loaded [symbolic = @Buf.as.DestroyImpl.impl.%Buf.as.DestroyImpl.impl.Op (constants.%Buf.as.DestroyImpl.impl.Op.6e8)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.928 = impl_witness_table (%Core.import_ref.3d4), @Buf.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %G.decl: %G.type = fn_decl @G [concrete = constants.%G] {
// CHECK:STDOUT:     %n.param_patt: %pattern_type.c0e = value_param_pattern [concrete = constants.%n.param_patt]
// CHECK:STDOUT:     %n.patt: %pattern_type.c0e = wrapper_binding_pattern n, %n.param_patt [concrete = constants.%n.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc20 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc20: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc20: Core.Form = init_form %i32.loc20 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %n.param: %i64 = value_param call_param0
// CHECK:STDOUT:     %i64: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:     %n: %i64 = wrapper_binding n, %n.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @G(%n.param: %i64) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %o.var: ref %OwnerWithOp = var_storage %o.var_patt
// CHECK:STDOUT:   %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %Buf.ref: %Buf.type = name_ref Buf, imports.%Core.Buf [concrete = constants.%Buf.generic]
// CHECK:STDOUT:   %i32.loc21: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %facet_value: %facet_type.130 = facet_value %i32.loc21, (constants.%DestroyImpl.impl_witness.064, constants.%custom_witness.d60edf.2, constants.%Copy.impl_witness.a09) [concrete = constants.%facet_value]
// CHECK:STDOUT:   %.loc21_42: %facet_type.130 = converted %i32.loc21, %facet_value [concrete = constants.%facet_value]
// CHECK:STDOUT:   %Buf: type = class_type @Buf, @Buf(constants.%facet_value) [concrete = constants.%Buf.ae9]
// CHECK:STDOUT:   %.loc21_43: %Buf.Make.type.4b1 = specific_constant imports.%Core.import_ref.41c, @Buf(constants.%facet_value) [concrete = constants.%Buf.Make.362]
// CHECK:STDOUT:   %Make.ref: %Buf.Make.type.4b1 = name_ref Make, %.loc21_43 [concrete = constants.%Buf.Make.362]
// CHECK:STDOUT:   %n.ref: %i64 = name_ref n, %n
// CHECK:STDOUT:   %int_7: Core.IntLiteral = int_value 7 [concrete = constants.%int_7.29f]
// CHECK:STDOUT:   %Buf.Make.specific_fn: <specific function> = specific_function %Make.ref, @Buf.Make(constants.%facet_value) [concrete = constants.%Buf.Make.specific_fn]
// CHECK:STDOUT:   %.loc21_54.1: ref %Buf.ae9 = class_element_access %o.var, element0
// CHECK:STDOUT:   %impl.elem0.loc21: %.8ee = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c73]
// CHECK:STDOUT:   %bound_method.loc21_52.1: <bound method> = bound_method %int_7, %impl.elem0.loc21 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.7e1]
// CHECK:STDOUT:   %specific_fn.loc21: <specific function> = specific_function %impl.elem0.loc21, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.54a]
// CHECK:STDOUT:   %bound_method.loc21_52.2: <bound method> = bound_method %int_7, %specific_fn.loc21 [concrete = constants.%bound_method.003]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc21: init %i32 = call %bound_method.loc21_52.2(%int_7) [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %.loc21_52.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc21 [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %.loc21_52.2: %i32 = converted %int_7, %.loc21_52.1 [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %Buf.Make.call: init %Buf.ae9 to %.loc21_54.1 = call %Buf.Make.specific_fn(%n.ref, %.loc21_52.2)
// CHECK:STDOUT:   %.loc21_54.2: %struct_type.b.ef8 = struct_literal (%Buf.Make.call)
// CHECK:STDOUT:   %.loc21_54.3: init %OwnerWithOp to %o.var = class_init (%Buf.Make.call)
// CHECK:STDOUT:   %.loc21_3.1: init %OwnerWithOp = converted %.loc21_54.2, %.loc21_54.3
// CHECK:STDOUT:   assign %o.var, %.loc21_3.1
// CHECK:STDOUT:   %OwnerWithOp.ref: type = name_ref OwnerWithOp, file.%OwnerWithOp.decl [concrete = constants.%OwnerWithOp]
// CHECK:STDOUT:   %o: ref %OwnerWithOp = wrapper_binding o, %o.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %o.patt: %pattern_type.566 = ref_binding_pattern o [concrete = constants.%o.patt]
// CHECK:STDOUT:     %o.var_patt: %pattern_type.566 = var_pattern %o.patt [concrete = constants.%o.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %o.ref: ref %OwnerWithOp = name_ref o, %o
// CHECK:STDOUT:   %b.ref: %OwnerWithOp.elem = name_ref b, @OwnerWithOp.%field_decl [concrete = @OwnerWithOp.%field_decl]
// CHECK:STDOUT:   %.loc22_11.1: ref %Buf.ae9 = class_element_access %o.ref, element0
// CHECK:STDOUT:   %.loc22_13: %Buf.Get.type.f43 = specific_constant imports.%Core.import_ref.d0a9, @Buf(constants.%facet_value) [concrete = constants.%Buf.Get.964]
// CHECK:STDOUT:   %Get.ref: %Buf.Get.type.f43 = name_ref Get, %.loc22_13 [concrete = constants.%Buf.Get.964]
// CHECK:STDOUT:   %Buf.Get.bound: <bound method> = bound_method %.loc22_11.1, %Get.ref
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %Buf.Get.specific_fn: <specific function> = specific_function %Get.ref, @Buf.Get(constants.%facet_value) [concrete = constants.%Buf.Get.specific_fn]
// CHECK:STDOUT:   %bound_method.loc22_19: <bound method> = bound_method %.loc22_11.1, %Buf.Get.specific_fn
// CHECK:STDOUT:   %.loc22_11.2: %Buf.ae9 = acquire_value %.loc22_11.1
// CHECK:STDOUT:   %impl.elem0.loc22: %.752 = impl_witness_access constants.%ImplicitAs.impl_witness.402, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.cdf]
// CHECK:STDOUT:   %bound_method.loc22_18.1: <bound method> = bound_method %int_0, %impl.elem0.loc22 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.97f]
// CHECK:STDOUT:   %specific_fn.loc22: <specific function> = specific_function %impl.elem0.loc22, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.df3]
// CHECK:STDOUT:   %bound_method.loc22_18.2: <bound method> = bound_method %int_0, %specific_fn.loc22 [concrete = constants.%bound_method.3a4]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc22: init %i64 = call %bound_method.loc22_18.2(%int_0) [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %.loc22_18.1: %i64 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc22 [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %.loc22_18.2: %i64 = converted %int_0, %.loc22_18.1 [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %Buf.Get.call: init %i32 = call %bound_method.loc22_19(%.loc22_11.2, %.loc22_18.2)
// CHECK:STDOUT:   %Destroy.facet.loc21_3.1: %Destroy.type = facet_value constants.%OwnerWithOp, (constants.%DestroyImpl.impl_witness.a7b, constants.%custom_witness.d60edf.9) [concrete = constants.%Destroy.facet.dc0]
// CHECK:STDOUT:   %.loc21_3.2: %Destroy.type = converted constants.%OwnerWithOp, %Destroy.facet.loc21_3.1 [concrete = constants.%Destroy.facet.dc0]
// CHECK:STDOUT:   %Destroy.facet.loc21_3.2: %Destroy.type = facet_value constants.%OwnerWithOp, (constants.%DestroyImpl.impl_witness.a7b, constants.%custom_witness.d60edf.9) [concrete = constants.%Destroy.facet.dc0]
// CHECK:STDOUT:   %.loc21_3.3: %Destroy.type = converted constants.%OwnerWithOp, %Destroy.facet.loc21_3.2 [concrete = constants.%Destroy.facet.dc0]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%o.var)
// CHECK:STDOUT:   return %Buf.Get.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_3.1(%self.param: ref %ptr.a17) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_3.2(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_3.3(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_3.4(%self.param: ref %struct_type.ptr.size.0f7) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_3.5(%self.param: ref %Buf.ae9) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_3.6(%self.param: ref %struct_type.b.ef8) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc21_3.1: ref %Buf.ae9 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc21_3.1: %Destroy.type = facet_value constants.%Buf.ae9, (constants.%DestroyImpl.impl_witness.5f1, constants.%custom_witness.d60edf.7) [concrete = constants.%Destroy.facet.e04]
// CHECK:STDOUT:   %.loc21_3.2: %Destroy.type = converted constants.%Buf.ae9, %Destroy.facet.loc21_3.1 [concrete = constants.%Destroy.facet.e04]
// CHECK:STDOUT:   %Destroy.facet.loc21_3.2: %Destroy.type = facet_value constants.%Buf.ae9, (constants.%DestroyImpl.impl_witness.5f1, constants.%custom_witness.d60edf.7) [concrete = constants.%Destroy.facet.e04]
// CHECK:STDOUT:   %.loc21_3.3: %Destroy.type = converted constants.%Buf.ae9, %Destroy.facet.loc21_3.2 [concrete = constants.%Destroy.facet.e04]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc21_3.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_3.7(%self.param: ref %OwnerWithOp) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %b.ref: %OwnerWithOp.elem = name_ref b, @OwnerWithOp.%field_decl [concrete = @OwnerWithOp.%field_decl]
// CHECK:STDOUT:   %.loc21_3.1: ref %Buf.ae9 = class_element_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc21_3.1: %Destroy.type = facet_value constants.%Buf.ae9, (constants.%DestroyImpl.impl_witness.5f1, constants.%custom_witness.d60edf.7) [concrete = constants.%Destroy.facet.e04]
// CHECK:STDOUT:   %.loc21_3.2: %Destroy.type = converted constants.%Buf.ae9, %Destroy.facet.loc21_3.1 [concrete = constants.%Destroy.facet.e04]
// CHECK:STDOUT:   %Destroy.facet.loc21_3.2: %Destroy.type = facet_value constants.%Buf.ae9, (constants.%DestroyImpl.impl_witness.5f1, constants.%custom_witness.d60edf.7) [concrete = constants.%Destroy.facet.e04]
// CHECK:STDOUT:   %.loc21_3.3: %Destroy.type = converted constants.%Buf.ae9, %Destroy.facet.loc21_3.2 [concrete = constants.%Destroy.facet.e04]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc21_3.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
