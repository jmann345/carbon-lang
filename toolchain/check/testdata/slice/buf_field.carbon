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
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.5a6: type = facet_type <@ImplicitAs, @ImplicitAs(%i64)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.402: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.2dc, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f65: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.605: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f65 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.a9e: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.605, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_64) [concrete]
// CHECK:STDOUT:   %n.param_patt: %pattern_type.c0e = value_param_pattern [concrete]
// CHECK:STDOUT:   %n.patt: %pattern_type.c0e = wrapper_binding_pattern n, %n.param_patt [concrete]
// CHECK:STDOUT:   %Buf.Get.type.e6e: type = fn_type @Buf.Get, @Buf(%T.ee8) [symbolic]
// CHECK:STDOUT:   %Buf.Get.a7d: %Buf.Get.type.e6e = struct_value () [symbolic]
// CHECK:STDOUT:   %Buf.Make.type.2d2: type = fn_type @Buf.Make, @Buf(%T.ee8) [symbolic]
// CHECK:STDOUT:   %Buf.Make.e18: %Buf.Make.type.2d2 = struct_value () [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.37b: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.ccd: %T.as_type.as.DestroyImpl.impl.Op.type.37b = struct_value () [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc12_22.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.825: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.6dc: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.825) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.032: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N.fe9) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.9dc: %Int.as.Copy.impl.Op.type.032 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.a09: <witness> = impl_witness imports.%Copy.impl_witness_table.d7c, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value.134: %facet_type.130 = facet_value %i32, (%DestroyImpl.impl_witness.6dc, %custom_witness.b80ef6.2, %Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %Buf.b7f: type = class_type @Buf, @Buf(%facet_value.134) [concrete]
// CHECK:STDOUT:   %Buf.Make.type.597: type = fn_type @Buf.Make, @Buf(%facet_value.134) [concrete]
// CHECK:STDOUT:   %Buf.Make.2dc: %Buf.Make.type.597 = struct_value () [concrete]
// CHECK:STDOUT:   %Buf.Get.type.3de: type = fn_type @Buf.Get, @Buf(%facet_value.134) [concrete]
// CHECK:STDOUT:   %Buf.Get.38e: %Buf.Get.type.3de = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %struct_type.ptr.size.0f7: type = struct_type {.ptr: %ptr.a17, .size: %i64} [concrete]
// CHECK:STDOUT:   %Owner.elem: type = unbound_element_type %Owner, %Buf.b7f [concrete]
// CHECK:STDOUT:   %struct_type.b.f8e: type = struct_type {.b: %Buf.b7f} [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.287: type = pattern_type %Owner [concrete]
// CHECK:STDOUT:   %o.patt: %pattern_type.287 = ref_binding_pattern o [concrete]
// CHECK:STDOUT:   %o.var_patt: %pattern_type.287 = var_pattern %o.patt [concrete]
// CHECK:STDOUT:   %int_7.29f: Core.IntLiteral = int_value 7 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc17_47 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.3: %SubobjectDestroy.WithSelf.Op.type.6870fd.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.e84: %SubobjectDestroy.type = facet_value Core.IntLiteral, (%custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.923: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.e84) [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.113: <witness> = impl_witness imports.%Copy.impl_witness_table.d6f [concrete]
// CHECK:STDOUT:   %facet_value.42b: %facet_type.130 = facet_value Core.IntLiteral, (%DestroyImpl.impl_witness.923, %custom_witness.b80ef6.3, %Copy.impl_witness.113) [concrete]
// CHECK:STDOUT:   %Buf.Make.specific_fn: <specific function> = specific_function %Buf.Make.2dc, @Buf.Make(%facet_value.134) [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.c2c: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.2dc, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.972: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.c2c) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.c2b: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.972) [concrete]
// CHECK:STDOUT:   %.8f2: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.c2b, %ImplicitAs.facet.972 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.c23: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.c23 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.97b: <bound method> = bound_method %int_7.29f, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.1b7: <bound method> = bound_method %int_7.29f, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1 [concrete]
// CHECK:STDOUT:   %int_7.a13: %i32 = int_value 7 [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %Buf.Get.specific_fn: <specific function> = specific_function %Buf.Get.38e, @Buf.Get(%facet_value.134) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.a29: %ImplicitAs.type.5a6 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.402) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.203: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i64, %ImplicitAs.facet.a29) [concrete]
// CHECK:STDOUT:   %.ba3: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.203, %ImplicitAs.facet.a29 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.cb0: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.605 [concrete]
// CHECK:STDOUT:   %bound_method.e0f: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.a9e [concrete]
// CHECK:STDOUT:   %int_0.b72: %i64 = int_value 0 [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.8: type = fn_type @SubobjectDestroy.WithSelf.Op.loc17_3.5 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.8: %SubobjectDestroy.WithSelf.Op.type.6870fd.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Buf.as.DestroyImpl.impl.Op.type.fbc: type = fn_type @Buf.as.DestroyImpl.impl.Op, @Buf.as.DestroyImpl.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %Buf.as.DestroyImpl.impl.Op.bfe: %Buf.as.DestroyImpl.impl.Op.type.fbc = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.205: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.928, @Buf.as.DestroyImpl.impl(%facet_value.134) [concrete]
// CHECK:STDOUT:   %Destroy.facet.0d3: %Destroy.type = facet_value %Buf.b7f, (%DestroyImpl.impl_witness.205, %custom_witness.b80ef6.8) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.10: type = fn_type @SubobjectDestroy.WithSelf.Op.loc17_3.7 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.10: %SubobjectDestroy.WithSelf.Op.type.6870fd.10 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.10: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.10), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.fc5: %SubobjectDestroy.type = facet_value %Owner, (%custom_witness.b80ef6.10) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.063: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.fc5) [concrete]
// CHECK:STDOUT:   %Destroy.facet.f21: %Destroy.type = facet_value %Owner, (%DestroyImpl.impl_witness.063, %custom_witness.b80ef6.10) [concrete]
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
// CHECK:STDOUT:   %Core.import_ref.31d: @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846) = import_ref Core//prelude/types/buf, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.2dc = impl_witness_table (%Core.import_ref.31d), @Core.IntLiteral.as.ImplicitAs.impl.0a5 [concrete]
// CHECK:STDOUT:   %Core.import_ref.d14: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.37b) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.ccd)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.d14), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.673: @Buf.%Buf.Make.type (%Buf.Make.type.2d2) = import_ref Core//prelude/types/buf, loc{{\d+_\d+}}, loaded [symbolic = @Buf.%Buf.Make (constants.%Buf.Make.e18)]
// CHECK:STDOUT:   %Core.import_ref.c54: @Buf.%Buf.Get.type (%Buf.Get.type.e6e) = import_ref Core//prelude/types/buf, loc{{\d+_\d+}}, loaded [symbolic = @Buf.%Buf.Get (constants.%Buf.Get.a7d)]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.69b: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.032) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.9dc)]
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.69b), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.bbf = import_ref Core//prelude/copy, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Copy.impl_witness_table.d6f = impl_witness_table (%Core.import_ref.bbf), @Core.IntLiteral.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.d45: @Buf.as.DestroyImpl.impl.%Buf.as.DestroyImpl.impl.Op.type (%Buf.as.DestroyImpl.impl.Op.type.fbc) = import_ref Core//prelude/types/buf, loc{{\d+_\d+}}, loaded [symbolic = @Buf.as.DestroyImpl.impl.%Buf.as.DestroyImpl.impl.Op (constants.%Buf.as.DestroyImpl.impl.Op.bfe)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.928 = impl_witness_table (%Core.import_ref.d45), @Buf.as.DestroyImpl.impl [concrete]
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
// CHECK:STDOUT:   %facet_value.loc17_36: %facet_type.130 = facet_value %i32.loc17, (constants.%DestroyImpl.impl_witness.6dc, constants.%custom_witness.b80ef6.2, constants.%Copy.impl_witness.a09) [concrete = constants.%facet_value.134]
// CHECK:STDOUT:   %.loc17_36: %facet_type.130 = converted %i32.loc17, %facet_value.loc17_36 [concrete = constants.%facet_value.134]
// CHECK:STDOUT:   %Buf: type = class_type @Buf, @Buf(constants.%facet_value.134) [concrete = constants.%Buf.b7f]
// CHECK:STDOUT:   %.loc17_37: %Buf.Make.type.597 = specific_constant imports.%Core.import_ref.673, @Buf(constants.%facet_value.134) [concrete = constants.%Buf.Make.2dc]
// CHECK:STDOUT:   %Make.ref: %Buf.Make.type.597 = name_ref Make, %.loc17_37 [concrete = constants.%Buf.Make.2dc]
// CHECK:STDOUT:   %n.ref: %i64 = name_ref n, %n
// CHECK:STDOUT:   %int_7: Core.IntLiteral = int_value 7 [concrete = constants.%int_7.29f]
// CHECK:STDOUT:   %facet_value.loc17_47.1: %facet_type.130 = facet_value Core.IntLiteral, (constants.%DestroyImpl.impl_witness.923, constants.%custom_witness.b80ef6.3, constants.%Copy.impl_witness.113) [concrete = constants.%facet_value.42b]
// CHECK:STDOUT:   %.loc17_47.1: %facet_type.130 = converted Core.IntLiteral, %facet_value.loc17_47.1 [concrete = constants.%facet_value.42b]
// CHECK:STDOUT:   %facet_value.loc17_47.2: %facet_type.130 = facet_value Core.IntLiteral, (constants.%DestroyImpl.impl_witness.923, constants.%custom_witness.b80ef6.3, constants.%Copy.impl_witness.113) [concrete = constants.%facet_value.42b]
// CHECK:STDOUT:   %.loc17_47.2: %facet_type.130 = converted Core.IntLiteral, %facet_value.loc17_47.2 [concrete = constants.%facet_value.42b]
// CHECK:STDOUT:   %Buf.Make.specific_fn: <specific function> = specific_function %Make.ref, @Buf.Make(constants.%facet_value.134) [concrete = constants.%Buf.Make.specific_fn]
// CHECK:STDOUT:   %.loc17_48.1: ref %Buf.b7f = class_element_access %o.var, element0
// CHECK:STDOUT:   %impl.elem0.loc17: %.8f2 = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c66]
// CHECK:STDOUT:   %bound_method.loc17_46.1: <bound method> = bound_method %int_7, %impl.elem0.loc17 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.97b]
// CHECK:STDOUT:   %specific_fn.loc17: <specific function> = specific_function %impl.elem0.loc17, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1]
// CHECK:STDOUT:   %bound_method.loc17_46.2: <bound method> = bound_method %int_7, %specific_fn.loc17 [concrete = constants.%bound_method.1b7]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc17: init %i32 = call %bound_method.loc17_46.2(%int_7) [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %.loc17_46.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc17 [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %.loc17_46.2: %i32 = converted %int_7, %.loc17_46.1 [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %Buf.Make.call: init %Buf.b7f to %.loc17_48.1 = call %Buf.Make.specific_fn(%n.ref, %.loc17_46.2)
// CHECK:STDOUT:   %.loc17_48.2: %struct_type.b.f8e = struct_literal (%Buf.Make.call)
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
// CHECK:STDOUT:   %.loc18_11.1: ref %Buf.b7f = class_element_access %o.ref, element0
// CHECK:STDOUT:   %.loc18_13: %Buf.Get.type.3de = specific_constant imports.%Core.import_ref.c54, @Buf(constants.%facet_value.134) [concrete = constants.%Buf.Get.38e]
// CHECK:STDOUT:   %Get.ref: %Buf.Get.type.3de = name_ref Get, %.loc18_13 [concrete = constants.%Buf.Get.38e]
// CHECK:STDOUT:   %Buf.Get.bound: <bound method> = bound_method %.loc18_11.1, %Get.ref
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %Buf.Get.specific_fn: <specific function> = specific_function %Get.ref, @Buf.Get(constants.%facet_value.134) [concrete = constants.%Buf.Get.specific_fn]
// CHECK:STDOUT:   %bound_method.loc18_19: <bound method> = bound_method %.loc18_11.1, %Buf.Get.specific_fn
// CHECK:STDOUT:   %.loc18_11.2: %Buf.b7f = acquire_value %.loc18_11.1
// CHECK:STDOUT:   %impl.elem0.loc18: %.ba3 = impl_witness_access constants.%ImplicitAs.impl_witness.402, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.605]
// CHECK:STDOUT:   %bound_method.loc18_18.1: <bound method> = bound_method %int_0, %impl.elem0.loc18 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.cb0]
// CHECK:STDOUT:   %specific_fn.loc18: <specific function> = specific_function %impl.elem0.loc18, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.a9e]
// CHECK:STDOUT:   %bound_method.loc18_18.2: <bound method> = bound_method %int_0, %specific_fn.loc18 [concrete = constants.%bound_method.e0f]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc18: init %i64 = call %bound_method.loc18_18.2(%int_0) [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %.loc18_18.1: %i64 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc18 [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %.loc18_18.2: %i64 = converted %int_0, %.loc18_18.1 [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %Buf.Get.call: init %i32 = call %bound_method.loc18_19(%.loc18_11.2, %.loc18_18.2)
// CHECK:STDOUT:   %Destroy.facet.loc17_3.1: %Destroy.type = facet_value constants.%Owner, (constants.%DestroyImpl.impl_witness.063, constants.%custom_witness.b80ef6.10) [concrete = constants.%Destroy.facet.f21]
// CHECK:STDOUT:   %.loc17_3.2: %Destroy.type = converted constants.%Owner, %Destroy.facet.loc17_3.1 [concrete = constants.%Destroy.facet.f21]
// CHECK:STDOUT:   %Destroy.facet.loc17_3.2: %Destroy.type = facet_value constants.%Owner, (constants.%DestroyImpl.impl_witness.063, constants.%custom_witness.b80ef6.10) [concrete = constants.%Destroy.facet.f21]
// CHECK:STDOUT:   %.loc17_3.3: %Destroy.type = converted constants.%Owner, %Destroy.facet.loc17_3.2 [concrete = constants.%Destroy.facet.f21]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%o.var)
// CHECK:STDOUT:   return %Buf.Get.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_47(%self.param: ref Core.IntLiteral) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_3.1(%self.param: ref %ptr.a17) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_3.2(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_3.3(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_3.4(%self.param: ref %struct_type.ptr.size.0f7) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_3.5(%self.param: ref %Buf.b7f) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_3.6(%self.param: ref %struct_type.b.f8e) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc17_3.1: ref %Buf.b7f = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc17_3.1: %Destroy.type = facet_value constants.%Buf.b7f, (constants.%DestroyImpl.impl_witness.205, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.0d3]
// CHECK:STDOUT:   %.loc17_3.2: %Destroy.type = converted constants.%Buf.b7f, %Destroy.facet.loc17_3.1 [concrete = constants.%Destroy.facet.0d3]
// CHECK:STDOUT:   %Destroy.facet.loc17_3.2: %Destroy.type = facet_value constants.%Buf.b7f, (constants.%DestroyImpl.impl_witness.205, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.0d3]
// CHECK:STDOUT:   %.loc17_3.3: %Destroy.type = converted constants.%Buf.b7f, %Destroy.facet.loc17_3.2 [concrete = constants.%Destroy.facet.0d3]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc17_3.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_3.7(%self.param: ref %Owner) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %b.ref: %Owner.elem = name_ref b, @Owner.%field_decl [concrete = @Owner.%field_decl]
// CHECK:STDOUT:   %.loc17_3.1: ref %Buf.b7f = class_element_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc17_3.1: %Destroy.type = facet_value constants.%Buf.b7f, (constants.%DestroyImpl.impl_witness.205, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.0d3]
// CHECK:STDOUT:   %.loc17_3.2: %Destroy.type = converted constants.%Buf.b7f, %Destroy.facet.loc17_3.1 [concrete = constants.%Destroy.facet.0d3]
// CHECK:STDOUT:   %Destroy.facet.loc17_3.2: %Destroy.type = facet_value constants.%Buf.b7f, (constants.%DestroyImpl.impl_witness.205, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.0d3]
// CHECK:STDOUT:   %.loc17_3.3: %Destroy.type = converted constants.%Buf.b7f, %Destroy.facet.loc17_3.2 [concrete = constants.%Destroy.facet.0d3]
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
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.5a6: type = facet_type <@ImplicitAs, @ImplicitAs(%i64)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.402: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.2dc, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f65: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.605: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f65 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.a9e: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.605, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_64) [concrete]
// CHECK:STDOUT:   %n.param_patt: %pattern_type.c0e = value_param_pattern [concrete]
// CHECK:STDOUT:   %n.patt: %pattern_type.c0e = wrapper_binding_pattern n, %n.param_patt [concrete]
// CHECK:STDOUT:   %Buf.Get.type.e6e: type = fn_type @Buf.Get, @Buf(%T.ee8) [symbolic]
// CHECK:STDOUT:   %Buf.Get.a7d: %Buf.Get.type.e6e = struct_value () [symbolic]
// CHECK:STDOUT:   %Buf.Make.type.2d2: type = fn_type @Buf.Make, @Buf(%T.ee8) [symbolic]
// CHECK:STDOUT:   %Buf.Make.e18: %Buf.Make.type.2d2 = struct_value () [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.37b: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.ccd: %T.as_type.as.DestroyImpl.impl.Op.type.37b = struct_value () [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc12_22.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.825: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.6dc: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.825) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.032: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N.fe9) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.9dc: %Int.as.Copy.impl.Op.type.032 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.a09: <witness> = impl_witness imports.%Copy.impl_witness_table.d7c, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value.134: %facet_type.130 = facet_value %i32, (%DestroyImpl.impl_witness.6dc, %custom_witness.b80ef6.2, %Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %Buf.b7f: type = class_type @Buf, @Buf(%facet_value.134) [concrete]
// CHECK:STDOUT:   %Buf.Make.type.597: type = fn_type @Buf.Make, @Buf(%facet_value.134) [concrete]
// CHECK:STDOUT:   %Buf.Make.2dc: %Buf.Make.type.597 = struct_value () [concrete]
// CHECK:STDOUT:   %Buf.Get.type.3de: type = fn_type @Buf.Get, @Buf(%facet_value.134) [concrete]
// CHECK:STDOUT:   %Buf.Get.38e: %Buf.Get.type.3de = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %struct_type.ptr.size.0f7: type = struct_type {.ptr: %ptr.a17, .size: %i64} [concrete]
// CHECK:STDOUT:   %OwnerWithOp.elem: type = unbound_element_type %OwnerWithOp, %Buf.b7f [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.b18: <witness> = impl_witness @OwnerWithOp.as.DestroyImpl.impl.%DestroyImpl.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.566: type = pattern_type %OwnerWithOp [concrete]
// CHECK:STDOUT:   %struct_type.b.f8e: type = struct_type {.b: %Buf.b7f} [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %G.type: type = fn_type @G [concrete]
// CHECK:STDOUT:   %G: %G.type = struct_value () [concrete]
// CHECK:STDOUT:   %o.patt: %pattern_type.566 = ref_binding_pattern o [concrete]
// CHECK:STDOUT:   %o.var_patt: %pattern_type.566 = var_pattern %o.patt [concrete]
// CHECK:STDOUT:   %int_7.29f: Core.IntLiteral = int_value 7 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc21_53 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.3: %SubobjectDestroy.WithSelf.Op.type.6870fd.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.e84: %SubobjectDestroy.type = facet_value Core.IntLiteral, (%custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.923: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.e84) [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.113: <witness> = impl_witness imports.%Copy.impl_witness_table.d6f [concrete]
// CHECK:STDOUT:   %facet_value.42b: %facet_type.130 = facet_value Core.IntLiteral, (%DestroyImpl.impl_witness.923, %custom_witness.b80ef6.3, %Copy.impl_witness.113) [concrete]
// CHECK:STDOUT:   %Buf.Make.specific_fn: <specific function> = specific_function %Buf.Make.2dc, @Buf.Make(%facet_value.134) [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.c2c: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.2dc, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.972: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.c2c) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.c2b: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.972) [concrete]
// CHECK:STDOUT:   %.8f2: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.c2b, %ImplicitAs.facet.972 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.c23: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.c23 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.97b: <bound method> = bound_method %int_7.29f, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.1b7: <bound method> = bound_method %int_7.29f, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1 [concrete]
// CHECK:STDOUT:   %int_7.a13: %i32 = int_value 7 [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %Buf.Get.specific_fn: <specific function> = specific_function %Buf.Get.38e, @Buf.Get(%facet_value.134) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.a29: %ImplicitAs.type.5a6 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.402) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.203: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i64, %ImplicitAs.facet.a29) [concrete]
// CHECK:STDOUT:   %.ba3: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.203, %ImplicitAs.facet.a29 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.cb0: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.605 [concrete]
// CHECK:STDOUT:   %bound_method.e0f: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.a9e [concrete]
// CHECK:STDOUT:   %int_0.b72: %i64 = int_value 0 [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.8: type = fn_type @SubobjectDestroy.WithSelf.Op.loc21_3.5 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.8: %SubobjectDestroy.WithSelf.Op.type.6870fd.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Buf.as.DestroyImpl.impl.Op.type.fbc: type = fn_type @Buf.as.DestroyImpl.impl.Op, @Buf.as.DestroyImpl.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %Buf.as.DestroyImpl.impl.Op.bfe: %Buf.as.DestroyImpl.impl.Op.type.fbc = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.205: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.928, @Buf.as.DestroyImpl.impl(%facet_value.134) [concrete]
// CHECK:STDOUT:   %Destroy.facet.0d3: %Destroy.type = facet_value %Buf.b7f, (%DestroyImpl.impl_witness.205, %custom_witness.b80ef6.8) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.10: type = fn_type @SubobjectDestroy.WithSelf.Op.loc21_3.7 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.10: %SubobjectDestroy.WithSelf.Op.type.6870fd.10 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.10: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.10), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.349: %Destroy.type = facet_value %OwnerWithOp, (%DestroyImpl.impl_witness.b18, %custom_witness.b80ef6.10) [concrete]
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
// CHECK:STDOUT:   %Core.import_ref.31d: @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846) = import_ref Core//prelude/types/buf, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.2dc = impl_witness_table (%Core.import_ref.31d), @Core.IntLiteral.as.ImplicitAs.impl.0a5 [concrete]
// CHECK:STDOUT:   %Core.import_ref.d14: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.37b) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.ccd)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.d14), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.673: @Buf.%Buf.Make.type (%Buf.Make.type.2d2) = import_ref Core//prelude/types/buf, loc{{\d+_\d+}}, loaded [symbolic = @Buf.%Buf.Make (constants.%Buf.Make.e18)]
// CHECK:STDOUT:   %Core.import_ref.c54: @Buf.%Buf.Get.type (%Buf.Get.type.e6e) = import_ref Core//prelude/types/buf, loc{{\d+_\d+}}, loaded [symbolic = @Buf.%Buf.Get (constants.%Buf.Get.a7d)]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.69b: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.032) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.9dc)]
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.69b), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.bbf = import_ref Core//prelude/copy, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Copy.impl_witness_table.d6f = impl_witness_table (%Core.import_ref.bbf), @Core.IntLiteral.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.d45: @Buf.as.DestroyImpl.impl.%Buf.as.DestroyImpl.impl.Op.type (%Buf.as.DestroyImpl.impl.Op.type.fbc) = import_ref Core//prelude/types/buf, loc{{\d+_\d+}}, loaded [symbolic = @Buf.as.DestroyImpl.impl.%Buf.as.DestroyImpl.impl.Op (constants.%Buf.as.DestroyImpl.impl.Op.bfe)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.928 = impl_witness_table (%Core.import_ref.d45), @Buf.as.DestroyImpl.impl [concrete]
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
// CHECK:STDOUT:   %facet_value.loc21_42: %facet_type.130 = facet_value %i32.loc21, (constants.%DestroyImpl.impl_witness.6dc, constants.%custom_witness.b80ef6.2, constants.%Copy.impl_witness.a09) [concrete = constants.%facet_value.134]
// CHECK:STDOUT:   %.loc21_42: %facet_type.130 = converted %i32.loc21, %facet_value.loc21_42 [concrete = constants.%facet_value.134]
// CHECK:STDOUT:   %Buf: type = class_type @Buf, @Buf(constants.%facet_value.134) [concrete = constants.%Buf.b7f]
// CHECK:STDOUT:   %.loc21_43: %Buf.Make.type.597 = specific_constant imports.%Core.import_ref.673, @Buf(constants.%facet_value.134) [concrete = constants.%Buf.Make.2dc]
// CHECK:STDOUT:   %Make.ref: %Buf.Make.type.597 = name_ref Make, %.loc21_43 [concrete = constants.%Buf.Make.2dc]
// CHECK:STDOUT:   %n.ref: %i64 = name_ref n, %n
// CHECK:STDOUT:   %int_7: Core.IntLiteral = int_value 7 [concrete = constants.%int_7.29f]
// CHECK:STDOUT:   %facet_value.loc21_53.1: %facet_type.130 = facet_value Core.IntLiteral, (constants.%DestroyImpl.impl_witness.923, constants.%custom_witness.b80ef6.3, constants.%Copy.impl_witness.113) [concrete = constants.%facet_value.42b]
// CHECK:STDOUT:   %.loc21_53.1: %facet_type.130 = converted Core.IntLiteral, %facet_value.loc21_53.1 [concrete = constants.%facet_value.42b]
// CHECK:STDOUT:   %facet_value.loc21_53.2: %facet_type.130 = facet_value Core.IntLiteral, (constants.%DestroyImpl.impl_witness.923, constants.%custom_witness.b80ef6.3, constants.%Copy.impl_witness.113) [concrete = constants.%facet_value.42b]
// CHECK:STDOUT:   %.loc21_53.2: %facet_type.130 = converted Core.IntLiteral, %facet_value.loc21_53.2 [concrete = constants.%facet_value.42b]
// CHECK:STDOUT:   %Buf.Make.specific_fn: <specific function> = specific_function %Make.ref, @Buf.Make(constants.%facet_value.134) [concrete = constants.%Buf.Make.specific_fn]
// CHECK:STDOUT:   %.loc21_54.1: ref %Buf.b7f = class_element_access %o.var, element0
// CHECK:STDOUT:   %impl.elem0.loc21: %.8f2 = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c66]
// CHECK:STDOUT:   %bound_method.loc21_52.1: <bound method> = bound_method %int_7, %impl.elem0.loc21 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.97b]
// CHECK:STDOUT:   %specific_fn.loc21: <specific function> = specific_function %impl.elem0.loc21, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1]
// CHECK:STDOUT:   %bound_method.loc21_52.2: <bound method> = bound_method %int_7, %specific_fn.loc21 [concrete = constants.%bound_method.1b7]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc21: init %i32 = call %bound_method.loc21_52.2(%int_7) [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %.loc21_52.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc21 [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %.loc21_52.2: %i32 = converted %int_7, %.loc21_52.1 [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %Buf.Make.call: init %Buf.b7f to %.loc21_54.1 = call %Buf.Make.specific_fn(%n.ref, %.loc21_52.2)
// CHECK:STDOUT:   %.loc21_54.2: %struct_type.b.f8e = struct_literal (%Buf.Make.call)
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
// CHECK:STDOUT:   %.loc22_11.1: ref %Buf.b7f = class_element_access %o.ref, element0
// CHECK:STDOUT:   %.loc22_13: %Buf.Get.type.3de = specific_constant imports.%Core.import_ref.c54, @Buf(constants.%facet_value.134) [concrete = constants.%Buf.Get.38e]
// CHECK:STDOUT:   %Get.ref: %Buf.Get.type.3de = name_ref Get, %.loc22_13 [concrete = constants.%Buf.Get.38e]
// CHECK:STDOUT:   %Buf.Get.bound: <bound method> = bound_method %.loc22_11.1, %Get.ref
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %Buf.Get.specific_fn: <specific function> = specific_function %Get.ref, @Buf.Get(constants.%facet_value.134) [concrete = constants.%Buf.Get.specific_fn]
// CHECK:STDOUT:   %bound_method.loc22_19: <bound method> = bound_method %.loc22_11.1, %Buf.Get.specific_fn
// CHECK:STDOUT:   %.loc22_11.2: %Buf.b7f = acquire_value %.loc22_11.1
// CHECK:STDOUT:   %impl.elem0.loc22: %.ba3 = impl_witness_access constants.%ImplicitAs.impl_witness.402, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.605]
// CHECK:STDOUT:   %bound_method.loc22_18.1: <bound method> = bound_method %int_0, %impl.elem0.loc22 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.cb0]
// CHECK:STDOUT:   %specific_fn.loc22: <specific function> = specific_function %impl.elem0.loc22, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.a9e]
// CHECK:STDOUT:   %bound_method.loc22_18.2: <bound method> = bound_method %int_0, %specific_fn.loc22 [concrete = constants.%bound_method.e0f]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc22: init %i64 = call %bound_method.loc22_18.2(%int_0) [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %.loc22_18.1: %i64 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc22 [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %.loc22_18.2: %i64 = converted %int_0, %.loc22_18.1 [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %Buf.Get.call: init %i32 = call %bound_method.loc22_19(%.loc22_11.2, %.loc22_18.2)
// CHECK:STDOUT:   %Destroy.facet.loc21_3.1: %Destroy.type = facet_value constants.%OwnerWithOp, (constants.%DestroyImpl.impl_witness.b18, constants.%custom_witness.b80ef6.10) [concrete = constants.%Destroy.facet.349]
// CHECK:STDOUT:   %.loc21_3.2: %Destroy.type = converted constants.%OwnerWithOp, %Destroy.facet.loc21_3.1 [concrete = constants.%Destroy.facet.349]
// CHECK:STDOUT:   %Destroy.facet.loc21_3.2: %Destroy.type = facet_value constants.%OwnerWithOp, (constants.%DestroyImpl.impl_witness.b18, constants.%custom_witness.b80ef6.10) [concrete = constants.%Destroy.facet.349]
// CHECK:STDOUT:   %.loc21_3.3: %Destroy.type = converted constants.%OwnerWithOp, %Destroy.facet.loc21_3.2 [concrete = constants.%Destroy.facet.349]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%o.var)
// CHECK:STDOUT:   return %Buf.Get.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_53(%self.param: ref Core.IntLiteral) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_3.1(%self.param: ref %ptr.a17) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_3.2(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_3.3(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_3.4(%self.param: ref %struct_type.ptr.size.0f7) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_3.5(%self.param: ref %Buf.b7f) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_3.6(%self.param: ref %struct_type.b.f8e) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc21_3.1: ref %Buf.b7f = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc21_3.1: %Destroy.type = facet_value constants.%Buf.b7f, (constants.%DestroyImpl.impl_witness.205, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.0d3]
// CHECK:STDOUT:   %.loc21_3.2: %Destroy.type = converted constants.%Buf.b7f, %Destroy.facet.loc21_3.1 [concrete = constants.%Destroy.facet.0d3]
// CHECK:STDOUT:   %Destroy.facet.loc21_3.2: %Destroy.type = facet_value constants.%Buf.b7f, (constants.%DestroyImpl.impl_witness.205, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.0d3]
// CHECK:STDOUT:   %.loc21_3.3: %Destroy.type = converted constants.%Buf.b7f, %Destroy.facet.loc21_3.2 [concrete = constants.%Destroy.facet.0d3]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc21_3.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_3.7(%self.param: ref %OwnerWithOp) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %b.ref: %OwnerWithOp.elem = name_ref b, @OwnerWithOp.%field_decl [concrete = @OwnerWithOp.%field_decl]
// CHECK:STDOUT:   %.loc21_3.1: ref %Buf.b7f = class_element_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc21_3.1: %Destroy.type = facet_value constants.%Buf.b7f, (constants.%DestroyImpl.impl_witness.205, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.0d3]
// CHECK:STDOUT:   %.loc21_3.2: %Destroy.type = converted constants.%Buf.b7f, %Destroy.facet.loc21_3.1 [concrete = constants.%Destroy.facet.0d3]
// CHECK:STDOUT:   %Destroy.facet.loc21_3.2: %Destroy.type = facet_value constants.%Buf.b7f, (constants.%DestroyImpl.impl_witness.205, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.0d3]
// CHECK:STDOUT:   %.loc21_3.3: %Destroy.type = converted constants.%Buf.b7f, %Destroy.facet.loc21_3.2 [concrete = constants.%Destroy.facet.0d3]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc21_3.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
