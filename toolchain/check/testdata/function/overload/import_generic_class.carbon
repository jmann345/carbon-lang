// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --dump-sem-ir-ranges=only
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/function/overload/import_generic_class.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/function/overload/import_generic_class.carbon

// An `overload fn` set declared in a generic class and reached through an
// import (fork/overload/plan.md OV-2, §1.B.1 and §1.B.5): the imported set's
// type carries the class's self specific (`OverloadSetType.specific_id`,
// localized with the set), so naming the set through `Box(i64)` in the
// importing library substitutes that specific exactly as it does in the
// declaring file (generic_class_method_set.carbon), and each committed callee
// is a specific function of the selected member.
//
// Spelling per R3: `T: Core.Copy` because `Make` copies its `t: T` parameter
// into the `tag` field.

// --- lib.carbon

library "[[@TEST_NAME]]";

class Box(T: Core.Copy) {
  var tag: T;
  var total: i32;
  fn Make(x: i32, t: T) -> Box(T) { return {.tag = t, .total = x}; }
  overload fn Add(ref self, n: i32) { self.total = self.total + n; }
  overload fn Add(ref self, b: bool) { if (b) { self.total = self.total + 100; } }
  fn Get(self) -> i32 { return self.total; }
}

// --- use.carbon

library "[[@TEST_NAME]]";

import library "lib";

//@dump-sem-ir-begin
fn Use() -> i32 {
  var b: Box(i64) = Box(i64).Make(1, 0 as i64);
  b.Add(1);
  b.Add(true);
  return b.Get();
}
//@dump-sem-ir-end

// CHECK:STDOUT: --- use.carbon = $use
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %Use.type: type = fn_type @Use [concrete]
// CHECK:STDOUT:   %Use: %Use.type = struct_value () [concrete]
// CHECK:STDOUT:   %Box.type: type = parameterized_class_name_type @Box [concrete]
// CHECK:STDOUT:   %Box.generic: %Box.type = struct_value () [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %T.f84: %Copy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.c1c: type = facet_access_type %T.f84 [symbolic]
// CHECK:STDOUT:   %Box.4f2: type = class_type @Box, @Box(%T.f84) [symbolic]
// CHECK:STDOUT:   %Box.Get.type.cb6: type = fn_type @Box.Get, @Box(%T.f84) [symbolic]
// CHECK:STDOUT:   %Box.Get.cc8: %Box.Get.type.cb6 = struct_value () [symbolic]
// CHECK:STDOUT:   %Box.Add.type.d87870.1: type = fn_type @Box.Add.1, @Box(%T.f84) [symbolic]
// CHECK:STDOUT:   %Box.Add.b94c3b.1: %Box.Add.type.d87870.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Box.Add.type.d87870.2: type = fn_type @Box.Add.2, @Box(%T.f84) [symbolic]
// CHECK:STDOUT:   %Box.Add.b94c3b.2: %Box.Add.type.d87870.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %Box.Add.overload_set.type.f42: type = overload_set_type @Box.Add.overload_set, @Box(%T.f84) [symbolic]
// CHECK:STDOUT:   %Box.Add.overload_set.value.42b: %Box.Add.overload_set.type.f42 = overload_set_value @Box.Add.overload_set [symbolic]
// CHECK:STDOUT:   %Box.Make.type.398: type = fn_type @Box.Make, @Box(%T.f84) [symbolic]
// CHECK:STDOUT:   %Box.Make.38e: %Box.Make.type.398 = struct_value () [symbolic]
// CHECK:STDOUT:   %Box.elem.72c: type = unbound_element_type %Box.4f2, %i32 [symbolic]
// CHECK:STDOUT:   %Box.elem.2e7: type = unbound_element_type %Box.4f2, %T.as_type.c1c [symbolic]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.a1d: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.3c1: %Int.as.Copy.impl.Op.type.a1d = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.ecc: <witness> = impl_witness imports.%Copy.impl_witness_table.f44, @Int.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Copy.facet.85f: %Copy.type = facet_value %i64, (%Copy.impl_witness.ecc) [concrete]
// CHECK:STDOUT:   %Box.4de: type = class_type @Box, @Box(%Copy.facet.85f) [concrete]
// CHECK:STDOUT:   %Box.elem.a94: type = unbound_element_type %Box.4de, %i64 [concrete]
// CHECK:STDOUT:   %Box.elem.26a: type = unbound_element_type %Box.4de, %i32 [concrete]
// CHECK:STDOUT:   %Box.Make.type.b45: type = fn_type @Box.Make, @Box(%Copy.facet.85f) [concrete]
// CHECK:STDOUT:   %Box.Make.372: %Box.Make.type.b45 = struct_value () [concrete]
// CHECK:STDOUT:   %Box.Add.type.dd5da6.1: type = fn_type @Box.Add.2, @Box(%Copy.facet.85f) [concrete]
// CHECK:STDOUT:   %Box.Add.cf0d6c.1: %Box.Add.type.dd5da6.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Box.Add.overload_set.type.723: type = overload_set_type @Box.Add.overload_set, @Box(%Copy.facet.85f) [concrete]
// CHECK:STDOUT:   %Box.Add.overload_set.value.379: %Box.Add.overload_set.type.723 = overload_set_value @Box.Add.overload_set [concrete]
// CHECK:STDOUT:   %Box.Add.type.dd5da6.2: type = fn_type @Box.Add.1, @Box(%Copy.facet.85f) [concrete]
// CHECK:STDOUT:   %Box.Add.cf0d6c.2: %Box.Add.type.dd5da6.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Box.Get.type.610: type = fn_type @Box.Get, @Box(%Copy.facet.85f) [concrete]
// CHECK:STDOUT:   %Box.Get.be2: %Box.Get.type.610 = struct_value () [concrete]
// CHECK:STDOUT:   %struct_type.tag.total.f41: type = struct_type {.tag: %i64, .total: %i32} [concrete]
// CHECK:STDOUT:   %pattern_type.c37: type = pattern_type %Box.4de [concrete]
// CHECK:STDOUT:   %b.patt.0e1: %pattern_type.c37 = ref_binding_pattern b [concrete]
// CHECK:STDOUT:   %b.var_patt: %pattern_type.c37 = var_pattern %b.patt.0e1 [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %As.type.074: type = facet_type <@As, @As(%i64)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.type.396: type = fn_type @Core.IntLiteral.as.As.impl.Convert, @Core.IntLiteral.as.As.impl.753(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.84a: %Core.IntLiteral.as.As.impl.Convert.type.396 = struct_value () [symbolic]
// CHECK:STDOUT:   %As.impl_witness.c26: <witness> = impl_witness imports.%As.impl_witness_table.1c2, @Core.IntLiteral.as.As.impl.753(%int_64) [concrete]
// CHECK:STDOUT:   %As.facet: %As.type.074 = facet_value Core.IntLiteral, (%As.impl_witness.c26) [concrete]
// CHECK:STDOUT:   %As.WithSelf.Convert.type.851: type = fn_type @As.WithSelf.Convert, @As.WithSelf(%i64, %As.facet) [concrete]
// CHECK:STDOUT:   %.0d9: type = fn_type_with_self_type %As.WithSelf.Convert.type.851, %As.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.type.3e7: type = fn_type @Core.IntLiteral.as.As.impl.Convert, @Core.IntLiteral.as.As.impl.753(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.4dc: %Core.IntLiteral.as.As.impl.Convert.type.3e7 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.bound: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.As.impl.Convert.4dc [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.As.impl.Convert.4dc, @Core.IntLiteral.as.As.impl.Convert(%int_64) [concrete]
// CHECK:STDOUT:   %bound_method.0df: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.As.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_0.b72: %i64 = int_value 0 [concrete]
// CHECK:STDOUT:   %Box.Make.specific_fn: <specific function> = specific_function %Box.Make.372, @Box.Make(%Copy.facet.85f) [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.6b0: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.d73: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.6b0 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.d73) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.58f: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.33a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.58f, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.3bd: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %Box.Add.specific_fn.838f55.1: <specific function> = specific_function %Box.Add.cf0d6c.1, @Box.Add.2(%Copy.facet.85f) [concrete]
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete]
// CHECK:STDOUT:   %Box.Add.specific_fn.838f55.2: <specific function> = specific_function %Box.Add.cf0d6c.2, @Box.Add.1(%Copy.facet.85f) [concrete]
// CHECK:STDOUT:   %Box.Get.specific_fn: <specific function> = specific_function %Box.Get.be2, @Box.Get(%Copy.facet.85f) [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc8_3.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc8_3.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c2b: %Destroy.type = facet_value %i32, (%DestroyImpl.impl_witness.077, %custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.0fb: %SubobjectDestroy.type = facet_value %i64, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.92e: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.0fb) [concrete]
// CHECK:STDOUT:   %Destroy.facet.7f9: %Destroy.type = facet_value %i64, (%DestroyImpl.impl_witness.92e, %custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc8_3.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.4: %SubobjectDestroy.WithSelf.Op.type.6870fd.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.590: %SubobjectDestroy.type = facet_value %Box.4de, (%custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.659: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.590) [concrete]
// CHECK:STDOUT:   %Destroy.facet.2e6: %Destroy.type = facet_value %Box.4de, (%DestroyImpl.impl_witness.659, %custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.Box: %Box.type = import_ref Main//lib, Box, loaded [concrete = constants.%Box.generic]
// CHECK:STDOUT:   %Box.Add.decl.8ab98e.1: %Box.Add.type.d87870.1 = fn_decl @Box.Add.1 [symbolic = @Box.%Box.Add.2 (constants.%Box.Add.b94c3b.1)] {} {}
// CHECK:STDOUT:   %Box.Add.decl.8ab98e.2: %Box.Add.type.d87870.2 = fn_decl @Box.Add.2 [symbolic = @Box.%Box.Add.1 (constants.%Box.Add.b94c3b.2)] {} {}
// CHECK:STDOUT:   %Main.import_ref.e44: @Box.%Box.elem.1 (%Box.elem.2e7) = import_ref Main//lib, loc5_10, loaded [concrete = %field_decl.be5]
// CHECK:STDOUT:   %Main.import_ref.e1e: @Box.%Box.elem.2 (%Box.elem.72c) = import_ref Main//lib, loc6_12, loaded [concrete = %field_decl.f96]
// CHECK:STDOUT:   %Main.import_ref.eac: @Box.%Box.Make.type (%Box.Make.type.398) = import_ref Main//lib, loc7_35, loaded [symbolic = @Box.%Box.Make (constants.%Box.Make.38e)]
// CHECK:STDOUT:   %Main.import_ref.710: @Box.%Box.Add.overload_set.type (%Box.Add.overload_set.type.f42) = import_ref Main//lib, loc8_37, loaded [symbolic = @Box.%Box.Add.overload_set.value (constants.%Box.Add.overload_set.value.42b)]
// CHECK:STDOUT:   %Main.import_ref.de4: @Box.%Box.Get.type (%Box.Get.type.cb6) = import_ref Main//lib, loc10_23, loaded [symbolic = @Box.%Box.Get (constants.%Box.Get.cc8)]
// CHECK:STDOUT:   %Core.import_ref.72f: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.a1d) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.3c1)]
// CHECK:STDOUT:   %Copy.impl_witness_table.f44 = impl_witness_table (%Core.import_ref.72f), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.9e0: @Core.IntLiteral.as.As.impl.753.%Core.IntLiteral.as.As.impl.Convert.type (%Core.IntLiteral.as.As.impl.Convert.type.396) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.As.impl.753.%Core.IntLiteral.as.As.impl.Convert (constants.%Core.IntLiteral.as.As.impl.Convert.84a)]
// CHECK:STDOUT:   %As.impl_witness_table.1c2 = impl_witness_table (%Core.import_ref.9e0), @Core.IntLiteral.as.As.impl.753 [concrete]
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Main.import_ref.736 = import_ref Main//lib, loc6_14, unloaded
// CHECK:STDOUT:   %field_decl.f96: @Box.%Box.elem.2 (%Box.elem.72c) = field_decl total, element1, %Main.import_ref.736 in [concrete] {}
// CHECK:STDOUT:   %Main.import_ref.127 = import_ref Main//lib, loc5_12, unloaded
// CHECK:STDOUT:   %field_decl.be5: @Box.%Box.elem.1 (%Box.elem.2e7) = field_decl tag, element0, %Main.import_ref.127 in [concrete] {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Use.decl: %Use.type = fn_decl @Use [concrete = constants.%Use] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc7: Core.Form = init_form %i32 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param0
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Use() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %b.var: ref %Box.4de = var_storage %b.var_patt
// CHECK:STDOUT:   %Box.ref.loc8_21: %Box.type = name_ref Box, imports.%Main.Box [concrete = constants.%Box.generic]
// CHECK:STDOUT:   %i64.loc8_25: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:   %Copy.facet.loc8_28: %Copy.type = facet_value %i64.loc8_25, (constants.%Copy.impl_witness.ecc) [concrete = constants.%Copy.facet.85f]
// CHECK:STDOUT:   %.loc8_28: %Copy.type = converted %i64.loc8_25, %Copy.facet.loc8_28 [concrete = constants.%Copy.facet.85f]
// CHECK:STDOUT:   %Box.loc8_28: type = class_type @Box, @Box(constants.%Copy.facet.85f) [concrete = constants.%Box.4de]
// CHECK:STDOUT:   %.loc8_29: %Box.Make.type.b45 = specific_constant imports.%Main.import_ref.eac, @Box(constants.%Copy.facet.85f) [concrete = constants.%Box.Make.372]
// CHECK:STDOUT:   %Make.ref: %Box.Make.type.b45 = name_ref Make, %.loc8_29 [concrete = constants.%Box.Make.372]
// CHECK:STDOUT:   %int_1.loc8: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %i64.loc8_43: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:   %impl.elem0.loc8_40: %.0d9 = impl_witness_access constants.%As.impl_witness.c26, element0 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.4dc]
// CHECK:STDOUT:   %bound_method.loc8_40.1: <bound method> = bound_method %int_0, %impl.elem0.loc8_40 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn.loc8_40: <specific function> = specific_function %impl.elem0.loc8_40, @Core.IntLiteral.as.As.impl.Convert(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc8_40.2: <bound method> = bound_method %int_0, %specific_fn.loc8_40 [concrete = constants.%bound_method.0df]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.call: init %i64 = call %bound_method.loc8_40.2(%int_0) [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %.loc8_40.1: %i64 = value_of_initializer %Core.IntLiteral.as.As.impl.Convert.call [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %.loc8_40.2: %i64 = converted %int_0, %.loc8_40.1 [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %Copy.facet.loc8_46.1: %Copy.type = facet_value constants.%i64, (constants.%Copy.impl_witness.ecc) [concrete = constants.%Copy.facet.85f]
// CHECK:STDOUT:   %.loc8_46.1: %Copy.type = converted constants.%i64, %Copy.facet.loc8_46.1 [concrete = constants.%Copy.facet.85f]
// CHECK:STDOUT:   %Copy.facet.loc8_46.2: %Copy.type = facet_value constants.%i64, (constants.%Copy.impl_witness.ecc) [concrete = constants.%Copy.facet.85f]
// CHECK:STDOUT:   %.loc8_46.2: %Copy.type = converted constants.%i64, %Copy.facet.loc8_46.2 [concrete = constants.%Copy.facet.85f]
// CHECK:STDOUT:   %Box.Make.specific_fn: <specific function> = specific_function %Make.ref, @Box.Make(constants.%Copy.facet.85f) [concrete = constants.%Box.Make.specific_fn]
// CHECK:STDOUT:   %.loc8_3.1: ref %Box.4de = splice_block %b.var {}
// CHECK:STDOUT:   %impl.elem0.loc8_35: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc8_35.1: <bound method> = bound_method %int_1.loc8, %impl.elem0.loc8_35 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn.loc8_35: <specific function> = specific_function %impl.elem0.loc8_35, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc8_35.2: <bound method> = bound_method %int_1.loc8, %specific_fn.loc8_35 [concrete = constants.%bound_method.3bd]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc8: init %i32 = call %bound_method.loc8_35.2(%int_1.loc8) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc8_35.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc8 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc8_35.2: %i32 = converted %int_1.loc8, %.loc8_35.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %Box.Make.call: init %Box.4de to %.loc8_3.1 = call %Box.Make.specific_fn(%.loc8_35.2, %.loc8_40.2)
// CHECK:STDOUT:   assign %b.var, %Box.Make.call
// CHECK:STDOUT:   %.loc8_17.1: type = splice_block %Box.loc8_17 [concrete = constants.%Box.4de] {
// CHECK:STDOUT:     %Box.ref.loc8_10: %Box.type = name_ref Box, imports.%Main.Box [concrete = constants.%Box.generic]
// CHECK:STDOUT:     %i64.loc8_14: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:     %Copy.facet.loc8_17: %Copy.type = facet_value %i64.loc8_14, (constants.%Copy.impl_witness.ecc) [concrete = constants.%Copy.facet.85f]
// CHECK:STDOUT:     %.loc8_17.2: %Copy.type = converted %i64.loc8_14, %Copy.facet.loc8_17 [concrete = constants.%Copy.facet.85f]
// CHECK:STDOUT:     %Box.loc8_17: type = class_type @Box, @Box(constants.%Copy.facet.85f) [concrete = constants.%Box.4de]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %b: ref %Box.4de = wrapper_binding b, %b.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %b.patt: %pattern_type.c37 = ref_binding_pattern b [concrete = constants.%b.patt.0e1]
// CHECK:STDOUT:     %b.var_patt: %pattern_type.c37 = var_pattern %b.patt [concrete = constants.%b.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %b.ref.loc9: ref %Box.4de = name_ref b, %b
// CHECK:STDOUT:   %.loc9_4: %Box.Add.overload_set.type.723 = specific_constant imports.%Main.import_ref.710, @Box(constants.%Copy.facet.85f) [concrete = constants.%Box.Add.overload_set.value.379]
// CHECK:STDOUT:   %Add.ref.loc9_4: %Box.Add.overload_set.type.723 = name_ref Add, %.loc9_4 [concrete = constants.%Box.Add.overload_set.value.379]
// CHECK:STDOUT:   %bound_method.loc9_4: <bound method> = bound_method %b.ref.loc9, %Add.ref.loc9_4
// CHECK:STDOUT:   %int_1.loc9: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %.loc9_10: %Box.Add.type.d87870.2 = specific_constant imports.%Box.Add.decl.8ab98e.2, @Box(constants.%Copy.facet.85f) [concrete = constants.%Box.Add.cf0d6c.1]
// CHECK:STDOUT:   %Add.ref.loc9_10: %Box.Add.type.d87870.2 = name_ref Add, %.loc9_10 [concrete = constants.%Box.Add.cf0d6c.1]
// CHECK:STDOUT:   %Box.Add.bound.loc9: <bound method> = bound_method %b.ref.loc9, %Add.ref.loc9_10
// CHECK:STDOUT:   %Box.Add.specific_fn.loc9: <specific function> = specific_function %Add.ref.loc9_10, @Box.Add.2(constants.%Copy.facet.85f) [concrete = constants.%Box.Add.specific_fn.838f55.1]
// CHECK:STDOUT:   %bound_method.loc9_10: <bound method> = bound_method %b.ref.loc9, %Box.Add.specific_fn.loc9
// CHECK:STDOUT:   %impl.elem0.loc9: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc9_9.1: <bound method> = bound_method %int_1.loc9, %impl.elem0.loc9 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn.loc9: <specific function> = specific_function %impl.elem0.loc9, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc9_9.2: <bound method> = bound_method %int_1.loc9, %specific_fn.loc9 [concrete = constants.%bound_method.3bd]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc9: init %i32 = call %bound_method.loc9_9.2(%int_1.loc9) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc9_9.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc9 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc9_9.2: %i32 = converted %int_1.loc9, %.loc9_9.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %Box.Add.call.loc9: init %empty_tuple.type = call %bound_method.loc9_10(%b.ref.loc9, %.loc9_9.2)
// CHECK:STDOUT:   %b.ref.loc10: ref %Box.4de = name_ref b, %b
// CHECK:STDOUT:   %.loc10_4: %Box.Add.overload_set.type.723 = specific_constant imports.%Main.import_ref.710, @Box(constants.%Copy.facet.85f) [concrete = constants.%Box.Add.overload_set.value.379]
// CHECK:STDOUT:   %Add.ref.loc10_4: %Box.Add.overload_set.type.723 = name_ref Add, %.loc10_4 [concrete = constants.%Box.Add.overload_set.value.379]
// CHECK:STDOUT:   %bound_method.loc10_4: <bound method> = bound_method %b.ref.loc10, %Add.ref.loc10_4
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:   %.loc10_13: %Box.Add.type.d87870.1 = specific_constant imports.%Box.Add.decl.8ab98e.1, @Box(constants.%Copy.facet.85f) [concrete = constants.%Box.Add.cf0d6c.2]
// CHECK:STDOUT:   %Add.ref.loc10_13: %Box.Add.type.d87870.1 = name_ref Add, %.loc10_13 [concrete = constants.%Box.Add.cf0d6c.2]
// CHECK:STDOUT:   %Box.Add.bound.loc10: <bound method> = bound_method %b.ref.loc10, %Add.ref.loc10_13
// CHECK:STDOUT:   %Box.Add.specific_fn.loc10: <specific function> = specific_function %Add.ref.loc10_13, @Box.Add.1(constants.%Copy.facet.85f) [concrete = constants.%Box.Add.specific_fn.838f55.2]
// CHECK:STDOUT:   %bound_method.loc10_13: <bound method> = bound_method %b.ref.loc10, %Box.Add.specific_fn.loc10
// CHECK:STDOUT:   %Box.Add.call.loc10: init %empty_tuple.type = call %bound_method.loc10_13(%b.ref.loc10, %true)
// CHECK:STDOUT:   %b.ref.loc11: ref %Box.4de = name_ref b, %b
// CHECK:STDOUT:   %.loc11_11: %Box.Get.type.610 = specific_constant imports.%Main.import_ref.de4, @Box(constants.%Copy.facet.85f) [concrete = constants.%Box.Get.be2]
// CHECK:STDOUT:   %Get.ref: %Box.Get.type.610 = name_ref Get, %.loc11_11 [concrete = constants.%Box.Get.be2]
// CHECK:STDOUT:   %Box.Get.bound: <bound method> = bound_method %b.ref.loc11, %Get.ref
// CHECK:STDOUT:   %Box.Get.specific_fn: <specific function> = specific_function %Get.ref, @Box.Get(constants.%Copy.facet.85f) [concrete = constants.%Box.Get.specific_fn]
// CHECK:STDOUT:   %bound_method.loc11: <bound method> = bound_method %b.ref.loc11, %Box.Get.specific_fn
// CHECK:STDOUT:   %.loc11_10: %Box.4de = acquire_value %b.ref.loc11
// CHECK:STDOUT:   %Box.Get.call: init %i32 = call %bound_method.loc11(%.loc11_10)
// CHECK:STDOUT:   %Destroy.facet.loc8_3.1: %Destroy.type = facet_value constants.%Box.4de, (constants.%DestroyImpl.impl_witness.659, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.2e6]
// CHECK:STDOUT:   %.loc8_3.2: %Destroy.type = converted constants.%Box.4de, %Destroy.facet.loc8_3.1 [concrete = constants.%Destroy.facet.2e6]
// CHECK:STDOUT:   %Destroy.facet.loc8_3.2: %Destroy.type = facet_value constants.%Box.4de, (constants.%DestroyImpl.impl_witness.659, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.2e6]
// CHECK:STDOUT:   %.loc8_3.3: %Destroy.type = converted constants.%Box.4de, %Destroy.facet.loc8_3.2 [concrete = constants.%Destroy.facet.2e6]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%b.var)
// CHECK:STDOUT:   return %Box.Get.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc8_3.1(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc8_3.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc8_3.3(%self.param: ref %struct_type.tag.total.f41) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc8_3.1: ref %i32 = struct_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc8_3.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc8_3.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc8_3.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc8_3.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc8_3.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc8_3.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc8_3.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc8_3.1)
// CHECK:STDOUT:   %.loc8_3.4: ref %i64 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc8_3.3: %Destroy.type = facet_value constants.%i64, (constants.%DestroyImpl.impl_witness.92e, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   %.loc8_3.5: %Destroy.type = converted constants.%i64, %Destroy.facet.loc8_3.3 [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   %Destroy.facet.loc8_3.4: %Destroy.type = facet_value constants.%i64, (constants.%DestroyImpl.impl_witness.92e, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   %.loc8_3.6: %Destroy.type = converted constants.%i64, %Destroy.facet.loc8_3.4 [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc8_3.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc8_3.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc8_3.4(%self.param: ref %Box.4de) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %total.ref: %Box.elem.26a = name_ref total, imports.%Main.import_ref.e1e [concrete = imports.%field_decl.f96]
// CHECK:STDOUT:   %.loc8_3.1: ref %i32 = class_element_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc8_3.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc8_3.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc8_3.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc8_3.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc8_3.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc8_3.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc8_3.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc8_3.1)
// CHECK:STDOUT:   %tag.ref: %Box.elem.a94 = name_ref tag, imports.%Main.import_ref.e44 [concrete = imports.%field_decl.be5]
// CHECK:STDOUT:   %.loc8_3.4: ref %i64 = class_element_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc8_3.3: %Destroy.type = facet_value constants.%i64, (constants.%DestroyImpl.impl_witness.92e, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   %.loc8_3.5: %Destroy.type = converted constants.%i64, %Destroy.facet.loc8_3.3 [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   %Destroy.facet.loc8_3.4: %Destroy.type = facet_value constants.%i64, (constants.%DestroyImpl.impl_witness.92e, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   %.loc8_3.6: %Destroy.type = converted constants.%i64, %Destroy.facet.loc8_3.4 [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc8_3.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc8_3.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
