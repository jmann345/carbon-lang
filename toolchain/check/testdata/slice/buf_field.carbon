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
// synthesized `SubobjectDestroy` witness: `CanDestroyClass` answers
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
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %facet_type.bd0: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %T.f84392.1: %facet_type.bd0 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.c1cc3e.1: type = facet_access_type %T.f84392.1 [symbolic]
// CHECK:STDOUT:   %ptr.215: type = ptr_type %T.as_type.c1cc3e.1 [symbolic]
// CHECK:STDOUT:   %Buf.5c4: type = class_type @Buf, @Buf(%T.f84392.1) [symbolic]
// CHECK:STDOUT:   %Buf.elem.8d4: type = unbound_element_type %Buf.5c4, %i64 [symbolic]
// CHECK:STDOUT:   %Buf.elem.09a: type = unbound_element_type %Buf.5c4, %ptr.215 [symbolic]
// CHECK:STDOUT:   %pattern_type.c0e: type = pattern_type %i64 [concrete]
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
// CHECK:STDOUT:   %n.param_patt: %pattern_type.c0e = value_param_pattern [concrete]
// CHECK:STDOUT:   %n.patt: %pattern_type.c0e = wrapper_binding_pattern n, %n.param_patt [concrete]
// CHECK:STDOUT:   %Buf.Get.type.ba3: type = fn_type @Buf.Get, @Buf(%T.f84392.1) [symbolic]
// CHECK:STDOUT:   %Buf.Get.5c2: %Buf.Get.type.ba3 = struct_value () [symbolic]
// CHECK:STDOUT:   %Buf.Make.type.e77: type = fn_type @Buf.Make, @Buf(%T.f84392.1) [symbolic]
// CHECK:STDOUT:   %Buf.Make.230: %Buf.Make.type.e77 = struct_value () [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc12 [concrete]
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
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %Buf.elem.302: type = unbound_element_type %Buf.e30, %ptr.a17 [concrete]
// CHECK:STDOUT:   %Buf.elem.8ce: type = unbound_element_type %Buf.e30, %i64 [concrete]
// CHECK:STDOUT:   %struct_type.ptr.size.0f7: type = struct_type {.ptr: %ptr.a17, .size: %i64} [concrete]
// CHECK:STDOUT:   %Owner.elem: type = unbound_element_type %Owner, %Buf.e30 [concrete]
// CHECK:STDOUT:   %struct_type.b.5b1: type = struct_type {.b: %Buf.e30} [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.287: type = pattern_type %Owner [concrete]
// CHECK:STDOUT:   %o.patt: %pattern_type.287 = ref_binding_pattern o [concrete]
// CHECK:STDOUT:   %o.var_patt: %pattern_type.287 = var_pattern %o.patt [concrete]
// CHECK:STDOUT:   %int_7.29f: Core.IntLiteral = int_value 7 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc17_47 [concrete]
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
// CHECK:STDOUT:   %Buf.Get.specific_fn: <specific function> = specific_function %Buf.Get.ef2, @Buf.Get(%facet_value.b56) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.246: %ImplicitAs.type.e56 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.b1b) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.4cd: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i64, %ImplicitAs.facet.246) [concrete]
// CHECK:STDOUT:   %.7ee: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.4cd, %ImplicitAs.facet.246 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.6b5: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.dcd [concrete]
// CHECK:STDOUT:   %bound_method.d5b: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.099 [concrete]
// CHECK:STDOUT:   %int_0.b72: %i64 = int_value 0 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc17_3.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.3: %SubobjectDestroy.WithSelf.Op.type.6870fd.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc17_3.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.4: %SubobjectDestroy.WithSelf.Op.type.6870fd.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.0fb: %SubobjectDestroy.type = facet_value %i64, (%custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.92e: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a5e, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.0fb) [concrete]
// CHECK:STDOUT:   %Destroy.facet.7f9: %Destroy.type = facet_value %i64, (%DestroyImpl.impl_witness.92e, %custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.d4d: %SubobjectDestroy.type = facet_value %ptr.a17, (%custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.b8f: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a5e, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.d4d) [concrete]
// CHECK:STDOUT:   %Destroy.facet.abb: %Destroy.type = facet_value %ptr.a17, (%DestroyImpl.impl_witness.b8f, %custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.6: type = fn_type @SubobjectDestroy.WithSelf.Op.loc17_3.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.6: %SubobjectDestroy.WithSelf.Op.type.6870fd.6 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.6: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.6), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Buf.as.DestroyImpl.impl.Op.type.b40: type = fn_type @Buf.as.DestroyImpl.impl.Op, @Buf.as.DestroyImpl.impl(%T.f84392.1) [symbolic]
// CHECK:STDOUT:   %Buf.as.DestroyImpl.impl.Op.bda: %Buf.as.DestroyImpl.impl.Op.type.b40 = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.209: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.90a, @Buf.as.DestroyImpl.impl(%facet_value.b56) [concrete]
// CHECK:STDOUT:   %Destroy.facet.3b4: %Destroy.type = facet_value %Buf.e30, (%DestroyImpl.impl_witness.209, %custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.8: type = fn_type @SubobjectDestroy.WithSelf.Op.loc17_3.6 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.8: %SubobjectDestroy.WithSelf.Op.type.6870fd.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.1df: %SubobjectDestroy.type = facet_value %Owner, (%custom_witness.b80ef6.8) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.00e: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a5e, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.1df) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c19: %Destroy.type = facet_value %Owner, (%DestroyImpl.impl_witness.00e, %custom_witness.b80ef6.8) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Buf = %Core.Buf
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Buf: %Buf.type = import_ref Core//prelude/types/buf, Buf, loaded [concrete = constants.%Buf.generic]
// CHECK:STDOUT:   %Core.import_ref.4a1: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/buf, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.4a1), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a5e = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.94a: @Buf.%Buf.Make.type (%Buf.Make.type.e77) = import_ref Core//prelude/types/buf, loc{{\d+_\d+}}, loaded [symbolic = @Buf.%Buf.Make (constants.%Buf.Make.230)]
// CHECK:STDOUT:   %Core.import_ref.38e: @Buf.%Buf.Get.type (%Buf.Get.type.ba3) = import_ref Core//prelude/types/buf, loc{{\d+_\d+}}, loaded [symbolic = @Buf.%Buf.Get (constants.%Buf.Get.5c2)]
// CHECK:STDOUT:   %Core.import_ref.6c3: @Buf.%Buf.elem.1 (%Buf.elem.09a) = import_ref Core//prelude/types/buf, loc{{\d+_\d+}}, loaded [concrete = %field_decl.fc0]
// CHECK:STDOUT:   %Core.import_ref.752: @Buf.%Buf.elem.2 (%Buf.elem.8d4) = import_ref Core//prelude/types/buf, loc{{\d+_\d+}}, loaded [concrete = %field_decl.936]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.import_ref.72f: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.a1d) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.3c1)]
// CHECK:STDOUT:   %Copy.impl_witness_table.f44 = impl_witness_table (%Core.import_ref.72f), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.bbf = import_ref Core//prelude/copy, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Copy.impl_witness_table.ee5 = impl_witness_table (%Core.import_ref.bbf), @Core.IntLiteral.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Core.import_ref.6abfd0.1 = import_ref Core//prelude/types/buf, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %field_decl.936: @Buf.%Buf.elem.2 (%Buf.elem.8d4) = field_decl size, element1, %Core.import_ref.6abfd0.1 in [concrete] {}
// CHECK:STDOUT:   %Core.import_ref.c86ea4.1 = import_ref Core//prelude/types/buf, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %field_decl.fc0: @Buf.%Buf.elem.1 (%Buf.elem.09a) = field_decl ptr, element0, %Core.import_ref.c86ea4.1 in [concrete] {}
// CHECK:STDOUT:   %Core.import_ref.cb7: @Buf.as.DestroyImpl.impl.%Buf.as.DestroyImpl.impl.Op.type (%Buf.as.DestroyImpl.impl.Op.type.b40) = import_ref Core//prelude/types/buf, loc{{\d+_\d+}}, loaded [symbolic = @Buf.as.DestroyImpl.impl.%Buf.as.DestroyImpl.impl.Op (constants.%Buf.as.DestroyImpl.impl.Op.bda)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.90a = impl_witness_table (%Core.import_ref.cb7), @Buf.as.DestroyImpl.impl [concrete]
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
// CHECK:STDOUT:   %facet_value.loc17_36: %facet_type.bd0 = facet_value %i32.loc17, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1, constants.%Copy.impl_witness.8af) [concrete = constants.%facet_value.b56]
// CHECK:STDOUT:   %.loc17_36: %facet_type.bd0 = converted %i32.loc17, %facet_value.loc17_36 [concrete = constants.%facet_value.b56]
// CHECK:STDOUT:   %Buf: type = class_type @Buf, @Buf(constants.%facet_value.b56) [concrete = constants.%Buf.e30]
// CHECK:STDOUT:   %.loc17_37: %Buf.Make.type.731 = specific_constant imports.%Core.import_ref.94a, @Buf(constants.%facet_value.b56) [concrete = constants.%Buf.Make.086]
// CHECK:STDOUT:   %Make.ref: %Buf.Make.type.731 = name_ref Make, %.loc17_37 [concrete = constants.%Buf.Make.086]
// CHECK:STDOUT:   %n.ref: %i64 = name_ref n, %n
// CHECK:STDOUT:   %int_7: Core.IntLiteral = int_value 7 [concrete = constants.%int_7.29f]
// CHECK:STDOUT:   %facet_value.loc17_47.1: %facet_type.bd0 = facet_value Core.IntLiteral, (constants.%DestroyImpl.impl_witness.9b4, constants.%custom_witness.b80ef6.2, constants.%Copy.impl_witness.0b3) [concrete = constants.%facet_value.89e]
// CHECK:STDOUT:   %.loc17_47.1: %facet_type.bd0 = converted Core.IntLiteral, %facet_value.loc17_47.1 [concrete = constants.%facet_value.89e]
// CHECK:STDOUT:   %facet_value.loc17_47.2: %facet_type.bd0 = facet_value Core.IntLiteral, (constants.%DestroyImpl.impl_witness.9b4, constants.%custom_witness.b80ef6.2, constants.%Copy.impl_witness.0b3) [concrete = constants.%facet_value.89e]
// CHECK:STDOUT:   %.loc17_47.2: %facet_type.bd0 = converted Core.IntLiteral, %facet_value.loc17_47.2 [concrete = constants.%facet_value.89e]
// CHECK:STDOUT:   %Buf.Make.specific_fn: <specific function> = specific_function %Make.ref, @Buf.Make(constants.%facet_value.b56) [concrete = constants.%Buf.Make.specific_fn]
// CHECK:STDOUT:   %.loc17_48.1: ref %Buf.e30 = class_element_access %o.var, element0
// CHECK:STDOUT:   %impl.elem0.loc17: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc17_46.1: <bound method> = bound_method %int_7, %impl.elem0.loc17 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.5f1]
// CHECK:STDOUT:   %specific_fn.loc17: <specific function> = specific_function %impl.elem0.loc17, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc17_46.2: <bound method> = bound_method %int_7, %specific_fn.loc17 [concrete = constants.%bound_method.a5e]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc17: init %i32 = call %bound_method.loc17_46.2(%int_7) [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %.loc17_46.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc17 [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %.loc17_46.2: %i32 = converted %int_7, %.loc17_46.1 [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %Buf.Make.call: init %Buf.e30 to %.loc17_48.1 = call %Buf.Make.specific_fn(%n.ref, %.loc17_46.2)
// CHECK:STDOUT:   %.loc17_48.2: %struct_type.b.5b1 = struct_literal (%Buf.Make.call)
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
// CHECK:STDOUT:   %.loc18_11.1: ref %Buf.e30 = class_element_access %o.ref, element0
// CHECK:STDOUT:   %.loc18_13: %Buf.Get.type.8ca = specific_constant imports.%Core.import_ref.38e, @Buf(constants.%facet_value.b56) [concrete = constants.%Buf.Get.ef2]
// CHECK:STDOUT:   %Get.ref: %Buf.Get.type.8ca = name_ref Get, %.loc18_13 [concrete = constants.%Buf.Get.ef2]
// CHECK:STDOUT:   %Buf.Get.bound: <bound method> = bound_method %.loc18_11.1, %Get.ref
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %Buf.Get.specific_fn: <specific function> = specific_function %Get.ref, @Buf.Get(constants.%facet_value.b56) [concrete = constants.%Buf.Get.specific_fn]
// CHECK:STDOUT:   %bound_method.loc18_19: <bound method> = bound_method %.loc18_11.1, %Buf.Get.specific_fn
// CHECK:STDOUT:   %.loc18_11.2: %Buf.e30 = acquire_value %.loc18_11.1
// CHECK:STDOUT:   %impl.elem0.loc18: %.7ee = impl_witness_access constants.%ImplicitAs.impl_witness.b1b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.dcd]
// CHECK:STDOUT:   %bound_method.loc18_18.1: <bound method> = bound_method %int_0, %impl.elem0.loc18 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.6b5]
// CHECK:STDOUT:   %specific_fn.loc18: <specific function> = specific_function %impl.elem0.loc18, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.099]
// CHECK:STDOUT:   %bound_method.loc18_18.2: <bound method> = bound_method %int_0, %specific_fn.loc18 [concrete = constants.%bound_method.d5b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc18: init %i64 = call %bound_method.loc18_18.2(%int_0) [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %.loc18_18.1: %i64 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc18 [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %.loc18_18.2: %i64 = converted %int_0, %.loc18_18.1 [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %Buf.Get.call: init %i32 = call %bound_method.loc18_19(%.loc18_11.2, %.loc18_18.2)
// CHECK:STDOUT:   %Destroy.facet.loc17_3.1: %Destroy.type = facet_value constants.%Owner, (constants.%DestroyImpl.impl_witness.00e, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.c19]
// CHECK:STDOUT:   %.loc17_3.2: %Destroy.type = converted constants.%Owner, %Destroy.facet.loc17_3.1 [concrete = constants.%Destroy.facet.c19]
// CHECK:STDOUT:   %Destroy.facet.loc17_3.2: %Destroy.type = facet_value constants.%Owner, (constants.%DestroyImpl.impl_witness.00e, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.c19]
// CHECK:STDOUT:   %.loc17_3.3: %Destroy.type = converted constants.%Owner, %Destroy.facet.loc17_3.2 [concrete = constants.%Destroy.facet.c19]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%o.var)
// CHECK:STDOUT:   return %Buf.Get.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_47(%self.param: ref Core.IntLiteral) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_3.1(%self.param: ref %ptr.a17) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_3.2(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_3.3(%self.param: ref %struct_type.ptr.size.0f7) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc17_3.1: ref %i64 = struct_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc17_3.1: %Destroy.type = facet_value constants.%i64, (constants.%DestroyImpl.impl_witness.92e, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   %.loc17_3.2: %Destroy.type = converted constants.%i64, %Destroy.facet.loc17_3.1 [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   %Destroy.facet.loc17_3.2: %Destroy.type = facet_value constants.%i64, (constants.%DestroyImpl.impl_witness.92e, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   %.loc17_3.3: %Destroy.type = converted constants.%i64, %Destroy.facet.loc17_3.2 [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc17_3.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc17_3.1)
// CHECK:STDOUT:   %.loc17_3.4: ref %ptr.a17 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc17_3.3: %Destroy.type = facet_value constants.%ptr.a17, (constants.%DestroyImpl.impl_witness.b8f, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.abb]
// CHECK:STDOUT:   %.loc17_3.5: %Destroy.type = converted constants.%ptr.a17, %Destroy.facet.loc17_3.3 [concrete = constants.%Destroy.facet.abb]
// CHECK:STDOUT:   %Destroy.facet.loc17_3.4: %Destroy.type = facet_value constants.%ptr.a17, (constants.%DestroyImpl.impl_witness.b8f, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.abb]
// CHECK:STDOUT:   %.loc17_3.6: %Destroy.type = converted constants.%ptr.a17, %Destroy.facet.loc17_3.4 [concrete = constants.%Destroy.facet.abb]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc17_3.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc17_3.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_3.4(%self.param: ref %Buf.e30) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %size.ref: %Buf.elem.8ce = name_ref size, imports.%Core.import_ref.752 [concrete = imports.%field_decl.936]
// CHECK:STDOUT:   %.loc17_3.1: ref %i64 = class_element_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc17_3.1: %Destroy.type = facet_value constants.%i64, (constants.%DestroyImpl.impl_witness.92e, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   %.loc17_3.2: %Destroy.type = converted constants.%i64, %Destroy.facet.loc17_3.1 [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   %Destroy.facet.loc17_3.2: %Destroy.type = facet_value constants.%i64, (constants.%DestroyImpl.impl_witness.92e, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   %.loc17_3.3: %Destroy.type = converted constants.%i64, %Destroy.facet.loc17_3.2 [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc17_3.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc17_3.1)
// CHECK:STDOUT:   %ptr.ref: %Buf.elem.302 = name_ref ptr, imports.%Core.import_ref.6c3 [concrete = imports.%field_decl.fc0]
// CHECK:STDOUT:   %.loc17_3.4: ref %ptr.a17 = class_element_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc17_3.3: %Destroy.type = facet_value constants.%ptr.a17, (constants.%DestroyImpl.impl_witness.b8f, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.abb]
// CHECK:STDOUT:   %.loc17_3.5: %Destroy.type = converted constants.%ptr.a17, %Destroy.facet.loc17_3.3 [concrete = constants.%Destroy.facet.abb]
// CHECK:STDOUT:   %Destroy.facet.loc17_3.4: %Destroy.type = facet_value constants.%ptr.a17, (constants.%DestroyImpl.impl_witness.b8f, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.abb]
// CHECK:STDOUT:   %.loc17_3.6: %Destroy.type = converted constants.%ptr.a17, %Destroy.facet.loc17_3.4 [concrete = constants.%Destroy.facet.abb]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc17_3.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc17_3.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_3.5(%self.param: ref %struct_type.b.5b1) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc17_3.1: ref %Buf.e30 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc17_3.1: %Destroy.type = facet_value constants.%Buf.e30, (constants.%DestroyImpl.impl_witness.209, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.3b4]
// CHECK:STDOUT:   %.loc17_3.2: %Destroy.type = converted constants.%Buf.e30, %Destroy.facet.loc17_3.1 [concrete = constants.%Destroy.facet.3b4]
// CHECK:STDOUT:   %Destroy.facet.loc17_3.2: %Destroy.type = facet_value constants.%Buf.e30, (constants.%DestroyImpl.impl_witness.209, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.3b4]
// CHECK:STDOUT:   %.loc17_3.3: %Destroy.type = converted constants.%Buf.e30, %Destroy.facet.loc17_3.2 [concrete = constants.%Destroy.facet.3b4]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc17_3.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_3.6(%self.param: ref %Owner) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %b.ref: %Owner.elem = name_ref b, @Owner.%field_decl [concrete = @Owner.%field_decl]
// CHECK:STDOUT:   %.loc17_3.1: ref %Buf.e30 = class_element_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc17_3.1: %Destroy.type = facet_value constants.%Buf.e30, (constants.%DestroyImpl.impl_witness.209, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.3b4]
// CHECK:STDOUT:   %.loc17_3.2: %Destroy.type = converted constants.%Buf.e30, %Destroy.facet.loc17_3.1 [concrete = constants.%Destroy.facet.3b4]
// CHECK:STDOUT:   %Destroy.facet.loc17_3.2: %Destroy.type = facet_value constants.%Buf.e30, (constants.%DestroyImpl.impl_witness.209, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.3b4]
// CHECK:STDOUT:   %.loc17_3.3: %Destroy.type = converted constants.%Buf.e30, %Destroy.facet.loc17_3.2 [concrete = constants.%Destroy.facet.3b4]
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
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %facet_type.bd0: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %T.f84392.1: %facet_type.bd0 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.c1cc3e.1: type = facet_access_type %T.f84392.1 [symbolic]
// CHECK:STDOUT:   %ptr.215: type = ptr_type %T.as_type.c1cc3e.1 [symbolic]
// CHECK:STDOUT:   %Buf.5c4: type = class_type @Buf, @Buf(%T.f84392.1) [symbolic]
// CHECK:STDOUT:   %Buf.elem.8d4: type = unbound_element_type %Buf.5c4, %i64 [symbolic]
// CHECK:STDOUT:   %Buf.elem.09a: type = unbound_element_type %Buf.5c4, %ptr.215 [symbolic]
// CHECK:STDOUT:   %pattern_type.c0e: type = pattern_type %i64 [concrete]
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
// CHECK:STDOUT:   %n.param_patt: %pattern_type.c0e = value_param_pattern [concrete]
// CHECK:STDOUT:   %n.patt: %pattern_type.c0e = wrapper_binding_pattern n, %n.param_patt [concrete]
// CHECK:STDOUT:   %Buf.Get.type.ba3: type = fn_type @Buf.Get, @Buf(%T.f84392.1) [symbolic]
// CHECK:STDOUT:   %Buf.Get.5c2: %Buf.Get.type.ba3 = struct_value () [symbolic]
// CHECK:STDOUT:   %Buf.Make.type.e77: type = fn_type @Buf.Make, @Buf(%T.f84392.1) [symbolic]
// CHECK:STDOUT:   %Buf.Make.230: %Buf.Make.type.e77 = struct_value () [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc12 [concrete]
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
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %Buf.elem.302: type = unbound_element_type %Buf.e30, %ptr.a17 [concrete]
// CHECK:STDOUT:   %Buf.elem.8ce: type = unbound_element_type %Buf.e30, %i64 [concrete]
// CHECK:STDOUT:   %struct_type.ptr.size.0f7: type = struct_type {.ptr: %ptr.a17, .size: %i64} [concrete]
// CHECK:STDOUT:   %OwnerWithOp.elem: type = unbound_element_type %OwnerWithOp, %Buf.e30 [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.118: <witness> = impl_witness @OwnerWithOp.as.DestroyImpl.impl.%DestroyImpl.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.566: type = pattern_type %OwnerWithOp [concrete]
// CHECK:STDOUT:   %struct_type.b.5b1: type = struct_type {.b: %Buf.e30} [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %G.type: type = fn_type @G [concrete]
// CHECK:STDOUT:   %G: %G.type = struct_value () [concrete]
// CHECK:STDOUT:   %o.patt: %pattern_type.566 = ref_binding_pattern o [concrete]
// CHECK:STDOUT:   %o.var_patt: %pattern_type.566 = var_pattern %o.patt [concrete]
// CHECK:STDOUT:   %int_7.29f: Core.IntLiteral = int_value 7 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc21_53 [concrete]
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
// CHECK:STDOUT:   %Buf.Get.specific_fn: <specific function> = specific_function %Buf.Get.ef2, @Buf.Get(%facet_value.b56) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.246: %ImplicitAs.type.e56 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.b1b) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.4cd: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i64, %ImplicitAs.facet.246) [concrete]
// CHECK:STDOUT:   %.7ee: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.4cd, %ImplicitAs.facet.246 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.6b5: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.dcd [concrete]
// CHECK:STDOUT:   %bound_method.d5b: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.099 [concrete]
// CHECK:STDOUT:   %int_0.b72: %i64 = int_value 0 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc21_3.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.3: %SubobjectDestroy.WithSelf.Op.type.6870fd.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc21_3.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.4: %SubobjectDestroy.WithSelf.Op.type.6870fd.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.0fb: %SubobjectDestroy.type = facet_value %i64, (%custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.92e: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a5e, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.0fb) [concrete]
// CHECK:STDOUT:   %Destroy.facet.7f9: %Destroy.type = facet_value %i64, (%DestroyImpl.impl_witness.92e, %custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.d4d: %SubobjectDestroy.type = facet_value %ptr.a17, (%custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.b8f: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a5e, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.d4d) [concrete]
// CHECK:STDOUT:   %Destroy.facet.abb: %Destroy.type = facet_value %ptr.a17, (%DestroyImpl.impl_witness.b8f, %custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.6: type = fn_type @SubobjectDestroy.WithSelf.Op.loc21_3.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.6: %SubobjectDestroy.WithSelf.Op.type.6870fd.6 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.6: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.6), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Buf.as.DestroyImpl.impl.Op.type.b40: type = fn_type @Buf.as.DestroyImpl.impl.Op, @Buf.as.DestroyImpl.impl(%T.f84392.1) [symbolic]
// CHECK:STDOUT:   %Buf.as.DestroyImpl.impl.Op.bda: %Buf.as.DestroyImpl.impl.Op.type.b40 = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.209: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.90a, @Buf.as.DestroyImpl.impl(%facet_value.b56) [concrete]
// CHECK:STDOUT:   %Destroy.facet.3b4: %Destroy.type = facet_value %Buf.e30, (%DestroyImpl.impl_witness.209, %custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.8: type = fn_type @SubobjectDestroy.WithSelf.Op.loc21_3.6 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.8: %SubobjectDestroy.WithSelf.Op.type.6870fd.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.614: %Destroy.type = facet_value %OwnerWithOp, (%DestroyImpl.impl_witness.118, %custom_witness.b80ef6.8) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Buf = %Core.Buf
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Buf: %Buf.type = import_ref Core//prelude/types/buf, Buf, loaded [concrete = constants.%Buf.generic]
// CHECK:STDOUT:   %Core.import_ref.4a1: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/buf, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.4a1), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a5e = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.94a: @Buf.%Buf.Make.type (%Buf.Make.type.e77) = import_ref Core//prelude/types/buf, loc{{\d+_\d+}}, loaded [symbolic = @Buf.%Buf.Make (constants.%Buf.Make.230)]
// CHECK:STDOUT:   %Core.import_ref.38e: @Buf.%Buf.Get.type (%Buf.Get.type.ba3) = import_ref Core//prelude/types/buf, loc{{\d+_\d+}}, loaded [symbolic = @Buf.%Buf.Get (constants.%Buf.Get.5c2)]
// CHECK:STDOUT:   %Core.import_ref.6c3: @Buf.%Buf.elem.1 (%Buf.elem.09a) = import_ref Core//prelude/types/buf, loc{{\d+_\d+}}, loaded [concrete = %field_decl.fc0]
// CHECK:STDOUT:   %Core.import_ref.752: @Buf.%Buf.elem.2 (%Buf.elem.8d4) = import_ref Core//prelude/types/buf, loc{{\d+_\d+}}, loaded [concrete = %field_decl.936]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.import_ref.72f: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.a1d) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.3c1)]
// CHECK:STDOUT:   %Copy.impl_witness_table.f44 = impl_witness_table (%Core.import_ref.72f), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.bbf = import_ref Core//prelude/copy, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Copy.impl_witness_table.ee5 = impl_witness_table (%Core.import_ref.bbf), @Core.IntLiteral.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Core.import_ref.6abfd0.1 = import_ref Core//prelude/types/buf, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %field_decl.936: @Buf.%Buf.elem.2 (%Buf.elem.8d4) = field_decl size, element1, %Core.import_ref.6abfd0.1 in [concrete] {}
// CHECK:STDOUT:   %Core.import_ref.c86ea4.1 = import_ref Core//prelude/types/buf, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %field_decl.fc0: @Buf.%Buf.elem.1 (%Buf.elem.09a) = field_decl ptr, element0, %Core.import_ref.c86ea4.1 in [concrete] {}
// CHECK:STDOUT:   %Core.import_ref.cb7: @Buf.as.DestroyImpl.impl.%Buf.as.DestroyImpl.impl.Op.type (%Buf.as.DestroyImpl.impl.Op.type.b40) = import_ref Core//prelude/types/buf, loc{{\d+_\d+}}, loaded [symbolic = @Buf.as.DestroyImpl.impl.%Buf.as.DestroyImpl.impl.Op (constants.%Buf.as.DestroyImpl.impl.Op.bda)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.90a = impl_witness_table (%Core.import_ref.cb7), @Buf.as.DestroyImpl.impl [concrete]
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
// CHECK:STDOUT:   %facet_value.loc21_42: %facet_type.bd0 = facet_value %i32.loc21, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1, constants.%Copy.impl_witness.8af) [concrete = constants.%facet_value.b56]
// CHECK:STDOUT:   %.loc21_42: %facet_type.bd0 = converted %i32.loc21, %facet_value.loc21_42 [concrete = constants.%facet_value.b56]
// CHECK:STDOUT:   %Buf: type = class_type @Buf, @Buf(constants.%facet_value.b56) [concrete = constants.%Buf.e30]
// CHECK:STDOUT:   %.loc21_43: %Buf.Make.type.731 = specific_constant imports.%Core.import_ref.94a, @Buf(constants.%facet_value.b56) [concrete = constants.%Buf.Make.086]
// CHECK:STDOUT:   %Make.ref: %Buf.Make.type.731 = name_ref Make, %.loc21_43 [concrete = constants.%Buf.Make.086]
// CHECK:STDOUT:   %n.ref: %i64 = name_ref n, %n
// CHECK:STDOUT:   %int_7: Core.IntLiteral = int_value 7 [concrete = constants.%int_7.29f]
// CHECK:STDOUT:   %facet_value.loc21_53.1: %facet_type.bd0 = facet_value Core.IntLiteral, (constants.%DestroyImpl.impl_witness.9b4, constants.%custom_witness.b80ef6.2, constants.%Copy.impl_witness.0b3) [concrete = constants.%facet_value.89e]
// CHECK:STDOUT:   %.loc21_53.1: %facet_type.bd0 = converted Core.IntLiteral, %facet_value.loc21_53.1 [concrete = constants.%facet_value.89e]
// CHECK:STDOUT:   %facet_value.loc21_53.2: %facet_type.bd0 = facet_value Core.IntLiteral, (constants.%DestroyImpl.impl_witness.9b4, constants.%custom_witness.b80ef6.2, constants.%Copy.impl_witness.0b3) [concrete = constants.%facet_value.89e]
// CHECK:STDOUT:   %.loc21_53.2: %facet_type.bd0 = converted Core.IntLiteral, %facet_value.loc21_53.2 [concrete = constants.%facet_value.89e]
// CHECK:STDOUT:   %Buf.Make.specific_fn: <specific function> = specific_function %Make.ref, @Buf.Make(constants.%facet_value.b56) [concrete = constants.%Buf.Make.specific_fn]
// CHECK:STDOUT:   %.loc21_54.1: ref %Buf.e30 = class_element_access %o.var, element0
// CHECK:STDOUT:   %impl.elem0.loc21: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc21_52.1: <bound method> = bound_method %int_7, %impl.elem0.loc21 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.5f1]
// CHECK:STDOUT:   %specific_fn.loc21: <specific function> = specific_function %impl.elem0.loc21, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc21_52.2: <bound method> = bound_method %int_7, %specific_fn.loc21 [concrete = constants.%bound_method.a5e]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc21: init %i32 = call %bound_method.loc21_52.2(%int_7) [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %.loc21_52.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc21 [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %.loc21_52.2: %i32 = converted %int_7, %.loc21_52.1 [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %Buf.Make.call: init %Buf.e30 to %.loc21_54.1 = call %Buf.Make.specific_fn(%n.ref, %.loc21_52.2)
// CHECK:STDOUT:   %.loc21_54.2: %struct_type.b.5b1 = struct_literal (%Buf.Make.call)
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
// CHECK:STDOUT:   %.loc22_11.1: ref %Buf.e30 = class_element_access %o.ref, element0
// CHECK:STDOUT:   %.loc22_13: %Buf.Get.type.8ca = specific_constant imports.%Core.import_ref.38e, @Buf(constants.%facet_value.b56) [concrete = constants.%Buf.Get.ef2]
// CHECK:STDOUT:   %Get.ref: %Buf.Get.type.8ca = name_ref Get, %.loc22_13 [concrete = constants.%Buf.Get.ef2]
// CHECK:STDOUT:   %Buf.Get.bound: <bound method> = bound_method %.loc22_11.1, %Get.ref
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %Buf.Get.specific_fn: <specific function> = specific_function %Get.ref, @Buf.Get(constants.%facet_value.b56) [concrete = constants.%Buf.Get.specific_fn]
// CHECK:STDOUT:   %bound_method.loc22_19: <bound method> = bound_method %.loc22_11.1, %Buf.Get.specific_fn
// CHECK:STDOUT:   %.loc22_11.2: %Buf.e30 = acquire_value %.loc22_11.1
// CHECK:STDOUT:   %impl.elem0.loc22: %.7ee = impl_witness_access constants.%ImplicitAs.impl_witness.b1b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.dcd]
// CHECK:STDOUT:   %bound_method.loc22_18.1: <bound method> = bound_method %int_0, %impl.elem0.loc22 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.6b5]
// CHECK:STDOUT:   %specific_fn.loc22: <specific function> = specific_function %impl.elem0.loc22, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.099]
// CHECK:STDOUT:   %bound_method.loc22_18.2: <bound method> = bound_method %int_0, %specific_fn.loc22 [concrete = constants.%bound_method.d5b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc22: init %i64 = call %bound_method.loc22_18.2(%int_0) [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %.loc22_18.1: %i64 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc22 [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %.loc22_18.2: %i64 = converted %int_0, %.loc22_18.1 [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %Buf.Get.call: init %i32 = call %bound_method.loc22_19(%.loc22_11.2, %.loc22_18.2)
// CHECK:STDOUT:   %Destroy.facet.loc21_3.1: %Destroy.type = facet_value constants.%OwnerWithOp, (constants.%DestroyImpl.impl_witness.118, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.614]
// CHECK:STDOUT:   %.loc21_3.2: %Destroy.type = converted constants.%OwnerWithOp, %Destroy.facet.loc21_3.1 [concrete = constants.%Destroy.facet.614]
// CHECK:STDOUT:   %Destroy.facet.loc21_3.2: %Destroy.type = facet_value constants.%OwnerWithOp, (constants.%DestroyImpl.impl_witness.118, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.614]
// CHECK:STDOUT:   %.loc21_3.3: %Destroy.type = converted constants.%OwnerWithOp, %Destroy.facet.loc21_3.2 [concrete = constants.%Destroy.facet.614]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%o.var)
// CHECK:STDOUT:   return %Buf.Get.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_53(%self.param: ref Core.IntLiteral) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_3.1(%self.param: ref %ptr.a17) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_3.2(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_3.3(%self.param: ref %struct_type.ptr.size.0f7) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc21_3.1: ref %i64 = struct_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc21_3.1: %Destroy.type = facet_value constants.%i64, (constants.%DestroyImpl.impl_witness.92e, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   %.loc21_3.2: %Destroy.type = converted constants.%i64, %Destroy.facet.loc21_3.1 [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   %Destroy.facet.loc21_3.2: %Destroy.type = facet_value constants.%i64, (constants.%DestroyImpl.impl_witness.92e, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   %.loc21_3.3: %Destroy.type = converted constants.%i64, %Destroy.facet.loc21_3.2 [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc21_3.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc21_3.1)
// CHECK:STDOUT:   %.loc21_3.4: ref %ptr.a17 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc21_3.3: %Destroy.type = facet_value constants.%ptr.a17, (constants.%DestroyImpl.impl_witness.b8f, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.abb]
// CHECK:STDOUT:   %.loc21_3.5: %Destroy.type = converted constants.%ptr.a17, %Destroy.facet.loc21_3.3 [concrete = constants.%Destroy.facet.abb]
// CHECK:STDOUT:   %Destroy.facet.loc21_3.4: %Destroy.type = facet_value constants.%ptr.a17, (constants.%DestroyImpl.impl_witness.b8f, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.abb]
// CHECK:STDOUT:   %.loc21_3.6: %Destroy.type = converted constants.%ptr.a17, %Destroy.facet.loc21_3.4 [concrete = constants.%Destroy.facet.abb]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc21_3.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc21_3.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_3.4(%self.param: ref %Buf.e30) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %size.ref: %Buf.elem.8ce = name_ref size, imports.%Core.import_ref.752 [concrete = imports.%field_decl.936]
// CHECK:STDOUT:   %.loc21_3.1: ref %i64 = class_element_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc21_3.1: %Destroy.type = facet_value constants.%i64, (constants.%DestroyImpl.impl_witness.92e, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   %.loc21_3.2: %Destroy.type = converted constants.%i64, %Destroy.facet.loc21_3.1 [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   %Destroy.facet.loc21_3.2: %Destroy.type = facet_value constants.%i64, (constants.%DestroyImpl.impl_witness.92e, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   %.loc21_3.3: %Destroy.type = converted constants.%i64, %Destroy.facet.loc21_3.2 [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc21_3.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc21_3.1)
// CHECK:STDOUT:   %ptr.ref: %Buf.elem.302 = name_ref ptr, imports.%Core.import_ref.6c3 [concrete = imports.%field_decl.fc0]
// CHECK:STDOUT:   %.loc21_3.4: ref %ptr.a17 = class_element_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc21_3.3: %Destroy.type = facet_value constants.%ptr.a17, (constants.%DestroyImpl.impl_witness.b8f, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.abb]
// CHECK:STDOUT:   %.loc21_3.5: %Destroy.type = converted constants.%ptr.a17, %Destroy.facet.loc21_3.3 [concrete = constants.%Destroy.facet.abb]
// CHECK:STDOUT:   %Destroy.facet.loc21_3.4: %Destroy.type = facet_value constants.%ptr.a17, (constants.%DestroyImpl.impl_witness.b8f, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.abb]
// CHECK:STDOUT:   %.loc21_3.6: %Destroy.type = converted constants.%ptr.a17, %Destroy.facet.loc21_3.4 [concrete = constants.%Destroy.facet.abb]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc21_3.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc21_3.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_3.5(%self.param: ref %struct_type.b.5b1) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc21_3.1: ref %Buf.e30 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc21_3.1: %Destroy.type = facet_value constants.%Buf.e30, (constants.%DestroyImpl.impl_witness.209, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.3b4]
// CHECK:STDOUT:   %.loc21_3.2: %Destroy.type = converted constants.%Buf.e30, %Destroy.facet.loc21_3.1 [concrete = constants.%Destroy.facet.3b4]
// CHECK:STDOUT:   %Destroy.facet.loc21_3.2: %Destroy.type = facet_value constants.%Buf.e30, (constants.%DestroyImpl.impl_witness.209, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.3b4]
// CHECK:STDOUT:   %.loc21_3.3: %Destroy.type = converted constants.%Buf.e30, %Destroy.facet.loc21_3.2 [concrete = constants.%Destroy.facet.3b4]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc21_3.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_3.6(%self.param: ref %OwnerWithOp) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %b.ref: %OwnerWithOp.elem = name_ref b, @OwnerWithOp.%field_decl [concrete = @OwnerWithOp.%field_decl]
// CHECK:STDOUT:   %.loc21_3.1: ref %Buf.e30 = class_element_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc21_3.1: %Destroy.type = facet_value constants.%Buf.e30, (constants.%DestroyImpl.impl_witness.209, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.3b4]
// CHECK:STDOUT:   %.loc21_3.2: %Destroy.type = converted constants.%Buf.e30, %Destroy.facet.loc21_3.1 [concrete = constants.%Destroy.facet.3b4]
// CHECK:STDOUT:   %Destroy.facet.loc21_3.2: %Destroy.type = facet_value constants.%Buf.e30, (constants.%DestroyImpl.impl_witness.209, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.3b4]
// CHECK:STDOUT:   %.loc21_3.3: %Destroy.type = converted constants.%Buf.e30, %Destroy.facet.loc21_3.2 [concrete = constants.%Destroy.facet.3b4]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc21_3.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
