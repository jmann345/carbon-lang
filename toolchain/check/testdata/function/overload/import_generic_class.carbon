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
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %Box.type: type = parameterized_class_name_type @Box [concrete]
// CHECK:STDOUT:   %Box.generic: %Box.type = struct_value () [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %T.ceb: %Copy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Box.Get.type.aac: type = fn_type @Box.Get, @Box(%T.ceb) [symbolic]
// CHECK:STDOUT:   %Box.Get.e4e: %Box.Get.type.aac = struct_value () [symbolic]
// CHECK:STDOUT:   %Box.Add.type.6420b3.1: type = fn_type @Box.Add.1, @Box(%T.ceb) [symbolic]
// CHECK:STDOUT:   %Box.Add.4d6735.1: %Box.Add.type.6420b3.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Box.Add.type.6420b3.2: type = fn_type @Box.Add.2, @Box(%T.ceb) [symbolic]
// CHECK:STDOUT:   %Box.Add.4d6735.2: %Box.Add.type.6420b3.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %Box.Add.overload_set.type.5b8: type = overload_set_type @Box.Add.overload_set, @Box(%T.ceb) [symbolic]
// CHECK:STDOUT:   %Box.Add.overload_set.value.12c: %Box.Add.overload_set.type.5b8 = overload_set_value @Box.Add.overload_set [symbolic]
// CHECK:STDOUT:   %Box.Make.type.f75: type = fn_type @Box.Make, @Box(%T.ceb) [symbolic]
// CHECK:STDOUT:   %Box.Make.a40: %Box.Make.type.f75 = struct_value () [symbolic]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.b73: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.40d: %Int.as.Copy.impl.Op.type.b73 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.705: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Copy.facet.46e: %Copy.type = facet_value %i64, (%Copy.impl_witness.705) [concrete]
// CHECK:STDOUT:   %Box.a7f: type = class_type @Box, @Box(%Copy.facet.46e) [concrete]
// CHECK:STDOUT:   %i64.builtin: type = int_type signed, %int_64 [concrete]
// CHECK:STDOUT:   %Box.Make.type.f63: type = fn_type @Box.Make, @Box(%Copy.facet.46e) [concrete]
// CHECK:STDOUT:   %Box.Make.e76: %Box.Make.type.f63 = struct_value () [concrete]
// CHECK:STDOUT:   %Box.Add.type.780ce2.1: type = fn_type @Box.Add.2, @Box(%Copy.facet.46e) [concrete]
// CHECK:STDOUT:   %Box.Add.4c613a.1: %Box.Add.type.780ce2.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Box.Add.overload_set.type.e49: type = overload_set_type @Box.Add.overload_set, @Box(%Copy.facet.46e) [concrete]
// CHECK:STDOUT:   %Box.Add.overload_set.value.900: %Box.Add.overload_set.type.e49 = overload_set_value @Box.Add.overload_set [concrete]
// CHECK:STDOUT:   %Box.Add.type.780ce2.2: type = fn_type @Box.Add.1, @Box(%Copy.facet.46e) [concrete]
// CHECK:STDOUT:   %Box.Add.4c613a.2: %Box.Add.type.780ce2.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Box.Get.type.1bc: type = fn_type @Box.Get, @Box(%Copy.facet.46e) [concrete]
// CHECK:STDOUT:   %Box.Get.1ba: %Box.Get.type.1bc = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.a7f: type = pattern_type %Box.a7f [concrete]
// CHECK:STDOUT:   %b.patt.c65: %pattern_type.a7f = ref_binding_pattern b [concrete]
// CHECK:STDOUT:   %b.var_patt: %pattern_type.a7f = var_pattern %b.patt.c65 [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %As.type.19e: type = facet_type <@As, @As(%i64)> [concrete]
// CHECK:STDOUT:   %To.586: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.type.465: type = fn_type @Core.IntLiteral.as.As.impl.Convert, @Core.IntLiteral.as.As.impl.22c(%To.586) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.34c: %Core.IntLiteral.as.As.impl.Convert.type.465 = struct_value () [symbolic]
// CHECK:STDOUT:   %As.impl_witness.332: <witness> = impl_witness imports.%As.impl_witness_table.8db, @Core.IntLiteral.as.As.impl.22c(%int_64) [concrete]
// CHECK:STDOUT:   %As.facet: %As.type.19e = facet_value Core.IntLiteral, (%As.impl_witness.332) [concrete]
// CHECK:STDOUT:   %As.WithSelf.Convert.type.3f5: type = fn_type @As.WithSelf.Convert, @As.WithSelf(%i64, %As.facet) [concrete]
// CHECK:STDOUT:   %.d0c: type = fn_type_with_self_type %As.WithSelf.Convert.type.3f5, %As.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.type.d9d: type = fn_type @Core.IntLiteral.as.As.impl.Convert, @Core.IntLiteral.as.As.impl.22c(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.861: %Core.IntLiteral.as.As.impl.Convert.type.d9d = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.bound: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.As.impl.Convert.861 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.As.impl.Convert.861, @Core.IntLiteral.as.As.impl.Convert(%int_64) [concrete]
// CHECK:STDOUT:   %bound_method.c05: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.As.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_0.b72: %i64 = int_value 0 [concrete]
// CHECK:STDOUT:   %Box.Make.specific_fn: <specific function> = specific_function %Box.Make.e76, @Box.Make(%Copy.facet.46e) [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0da(%To.586) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.196: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.196) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.3a0: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.be9: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.3a0, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.121: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %Box.Add.specific_fn.ace344.1: <specific function> = specific_function %Box.Add.4c613a.1, @Box.Add.2(%Copy.facet.46e) [concrete]
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete]
// CHECK:STDOUT:   %Box.Add.specific_fn.ace344.2: <specific function> = specific_function %Box.Add.4c613a.2, @Box.Add.1(%Copy.facet.46e) [concrete]
// CHECK:STDOUT:   %Box.Get.specific_fn: <specific function> = specific_function %Box.Get.1ba, @Box.Get(%Copy.facet.46e) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.Box: %Box.type = import_ref Main//lib, Box, loaded [concrete = constants.%Box.generic]
// CHECK:STDOUT:   %Box.Add.decl.e1d925.1: @Box.%Box.Add.type.2 (%Box.Add.type.6420b3.1) = fn_decl @Box.Add.1 [symbolic = @Box.%Box.Add.2 (constants.%Box.Add.4d6735.1)] {} {}
// CHECK:STDOUT:   %Box.Add.decl.e1d925.2: @Box.%Box.Add.type.1 (%Box.Add.type.6420b3.2) = fn_decl @Box.Add.2 [symbolic = @Box.%Box.Add.1 (constants.%Box.Add.4d6735.2)] {} {}
// CHECK:STDOUT:   %Main.import_ref.afd: @Box.%Box.Make.type (%Box.Make.type.f75) = import_ref Main//lib, loc7_35, loaded [symbolic = @Box.%Box.Make (constants.%Box.Make.a40)]
// CHECK:STDOUT:   %Main.import_ref.a48: @Box.%Box.Add.overload_set.type (%Box.Add.overload_set.type.5b8) = import_ref Main//lib, loc8_37, loaded [symbolic = @Box.%Box.Add.overload_set.value (constants.%Box.Add.overload_set.value.12c)]
// CHECK:STDOUT:   %Main.import_ref.df8: @Box.%Box.Get.type (%Box.Get.type.aac) = import_ref Main//lib, loc10_23, loaded [symbolic = @Box.%Box.Get (constants.%Box.Get.e4e)]
// CHECK:STDOUT:   %Core.import_ref.ffd: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffd), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.b99: @Core.IntLiteral.as.As.impl.22c.%Core.IntLiteral.as.As.impl.Convert.type (%Core.IntLiteral.as.As.impl.Convert.type.465) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.As.impl.22c.%Core.IntLiteral.as.As.impl.Convert (constants.%Core.IntLiteral.as.As.impl.Convert.34c)]
// CHECK:STDOUT:   %As.impl_witness_table.8db = impl_witness_table (%Core.import_ref.b99), @Core.IntLiteral.as.As.impl.22c [concrete]
// CHECK:STDOUT:   %Core.import_ref.6f5: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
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
// CHECK:STDOUT:   %b.var: ref %Box.a7f = var_storage %b.var_patt
// CHECK:STDOUT:   %Box.ref.loc8_21: %Box.type = name_ref Box, imports.%Main.Box [concrete = constants.%Box.generic]
// CHECK:STDOUT:   %i64.loc8_25: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:   %Copy.facet.loc8_28: %Copy.type = facet_value %i64.loc8_25, (constants.%Copy.impl_witness.705) [concrete = constants.%Copy.facet.46e]
// CHECK:STDOUT:   %.loc8_28: %Copy.type = converted %i64.loc8_25, %Copy.facet.loc8_28 [concrete = constants.%Copy.facet.46e]
// CHECK:STDOUT:   %Box.loc8_28: type = class_type @Box, @Box(constants.%Copy.facet.46e) [concrete = constants.%Box.a7f]
// CHECK:STDOUT:   %.loc8_29: %Box.Make.type.f63 = specific_constant imports.%Main.import_ref.afd, @Box(constants.%Copy.facet.46e) [concrete = constants.%Box.Make.e76]
// CHECK:STDOUT:   %Make.ref: %Box.Make.type.f63 = name_ref Make, %.loc8_29 [concrete = constants.%Box.Make.e76]
// CHECK:STDOUT:   %int_1.loc8: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc8_35: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc8_35.1: <bound method> = bound_method %int_1.loc8, %impl.elem0.loc8_35 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn.loc8_35: <specific function> = specific_function %impl.elem0.loc8_35, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc8_35.2: <bound method> = bound_method %int_1.loc8, %specific_fn.loc8_35 [concrete = constants.%bound_method.121]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc8: init %i32 = call %bound_method.loc8_35.2(%int_1.loc8) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc8_35.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc8 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc8_35.2: %i32 = converted %int_1.loc8, %.loc8_35.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %i64.loc8_43: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:   %impl.elem0.loc8_40: %.d0c = impl_witness_access constants.%As.impl_witness.332, element0 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.861]
// CHECK:STDOUT:   %bound_method.loc8_40.1: <bound method> = bound_method %int_0, %impl.elem0.loc8_40 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn.loc8_40: <specific function> = specific_function %impl.elem0.loc8_40, @Core.IntLiteral.as.As.impl.Convert(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc8_40.2: <bound method> = bound_method %int_0, %specific_fn.loc8_40 [concrete = constants.%bound_method.c05]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.call: init %i64 = call %bound_method.loc8_40.2(%int_0) [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %.loc8_40.1: %i64 = value_of_initializer %Core.IntLiteral.as.As.impl.Convert.call [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %.loc8_40.2: %i64 = converted %int_0, %.loc8_40.1 [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %Box.Make.specific_fn: <specific function> = specific_function %Make.ref, @Box.Make(constants.%Copy.facet.46e) [concrete = constants.%Box.Make.specific_fn]
// CHECK:STDOUT:   %.loc8_3: ref %Box.a7f = splice_block %b.var {}
// CHECK:STDOUT:   %Box.Make.call: init %Box.a7f to %.loc8_3 = call %Box.Make.specific_fn(%.loc8_35.2, %.loc8_40.2)
// CHECK:STDOUT:   assign %b.var, %Box.Make.call
// CHECK:STDOUT:   %.loc8_17.1: type = splice_block %Box.loc8_17 [concrete = constants.%Box.a7f] {
// CHECK:STDOUT:     %Box.ref.loc8_10: %Box.type = name_ref Box, imports.%Main.Box [concrete = constants.%Box.generic]
// CHECK:STDOUT:     %i64.loc8_14: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:     %Copy.facet.loc8_17: %Copy.type = facet_value %i64.loc8_14, (constants.%Copy.impl_witness.705) [concrete = constants.%Copy.facet.46e]
// CHECK:STDOUT:     %.loc8_17.2: %Copy.type = converted %i64.loc8_14, %Copy.facet.loc8_17 [concrete = constants.%Copy.facet.46e]
// CHECK:STDOUT:     %Box.loc8_17: type = class_type @Box, @Box(constants.%Copy.facet.46e) [concrete = constants.%Box.a7f]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %b: ref %Box.a7f = wrapper_binding b, %b.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %b.patt: %pattern_type.a7f = ref_binding_pattern b [concrete = constants.%b.patt.c65]
// CHECK:STDOUT:     %b.var_patt: %pattern_type.a7f = var_pattern %b.patt [concrete = constants.%b.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %b.ref.loc9: ref %Box.a7f = name_ref b, %b
// CHECK:STDOUT:   %.loc9_4: %Box.Add.overload_set.type.e49 = specific_constant imports.%Main.import_ref.a48, @Box(constants.%Copy.facet.46e) [concrete = constants.%Box.Add.overload_set.value.900]
// CHECK:STDOUT:   %Add.ref.loc9_4: %Box.Add.overload_set.type.e49 = name_ref Add, %.loc9_4 [concrete = constants.%Box.Add.overload_set.value.900]
// CHECK:STDOUT:   %bound_method.loc9_4: <bound method> = bound_method %b.ref.loc9, %Add.ref.loc9_4
// CHECK:STDOUT:   %int_1.loc9: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %.loc9_10: %Box.Add.type.780ce2.1 = specific_constant imports.%Box.Add.decl.e1d925.2, @Box(constants.%Copy.facet.46e) [concrete = constants.%Box.Add.4c613a.1]
// CHECK:STDOUT:   %Add.ref.loc9_10: %Box.Add.type.780ce2.1 = name_ref Add, %.loc9_10 [concrete = constants.%Box.Add.4c613a.1]
// CHECK:STDOUT:   %Box.Add.bound.loc9: <bound method> = bound_method %b.ref.loc9, %Add.ref.loc9_10
// CHECK:STDOUT:   %Box.Add.specific_fn.loc9: <specific function> = specific_function %Add.ref.loc9_10, @Box.Add.2(constants.%Copy.facet.46e) [concrete = constants.%Box.Add.specific_fn.ace344.1]
// CHECK:STDOUT:   %bound_method.loc9_10: <bound method> = bound_method %b.ref.loc9, %Box.Add.specific_fn.loc9
// CHECK:STDOUT:   %impl.elem0.loc9: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc9_9.1: <bound method> = bound_method %int_1.loc9, %impl.elem0.loc9 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn.loc9: <specific function> = specific_function %impl.elem0.loc9, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc9_9.2: <bound method> = bound_method %int_1.loc9, %specific_fn.loc9 [concrete = constants.%bound_method.121]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc9: init %i32 = call %bound_method.loc9_9.2(%int_1.loc9) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc9_9.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc9 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc9_9.2: %i32 = converted %int_1.loc9, %.loc9_9.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %Box.Add.call.loc9: init %empty_tuple.type = call %bound_method.loc9_10(%b.ref.loc9, %.loc9_9.2)
// CHECK:STDOUT:   %b.ref.loc10: ref %Box.a7f = name_ref b, %b
// CHECK:STDOUT:   %.loc10_4: %Box.Add.overload_set.type.e49 = specific_constant imports.%Main.import_ref.a48, @Box(constants.%Copy.facet.46e) [concrete = constants.%Box.Add.overload_set.value.900]
// CHECK:STDOUT:   %Add.ref.loc10_4: %Box.Add.overload_set.type.e49 = name_ref Add, %.loc10_4 [concrete = constants.%Box.Add.overload_set.value.900]
// CHECK:STDOUT:   %bound_method.loc10_4: <bound method> = bound_method %b.ref.loc10, %Add.ref.loc10_4
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:   %.loc10_13: %Box.Add.type.780ce2.2 = specific_constant imports.%Box.Add.decl.e1d925.1, @Box(constants.%Copy.facet.46e) [concrete = constants.%Box.Add.4c613a.2]
// CHECK:STDOUT:   %Add.ref.loc10_13: %Box.Add.type.780ce2.2 = name_ref Add, %.loc10_13 [concrete = constants.%Box.Add.4c613a.2]
// CHECK:STDOUT:   %Box.Add.bound.loc10: <bound method> = bound_method %b.ref.loc10, %Add.ref.loc10_13
// CHECK:STDOUT:   %Box.Add.specific_fn.loc10: <specific function> = specific_function %Add.ref.loc10_13, @Box.Add.1(constants.%Copy.facet.46e) [concrete = constants.%Box.Add.specific_fn.ace344.2]
// CHECK:STDOUT:   %bound_method.loc10_13: <bound method> = bound_method %b.ref.loc10, %Box.Add.specific_fn.loc10
// CHECK:STDOUT:   %Box.Add.call.loc10: init %empty_tuple.type = call %bound_method.loc10_13(%b.ref.loc10, %true)
// CHECK:STDOUT:   %b.ref.loc11: ref %Box.a7f = name_ref b, %b
// CHECK:STDOUT:   %.loc11_11: %Box.Get.type.1bc = specific_constant imports.%Main.import_ref.df8, @Box(constants.%Copy.facet.46e) [concrete = constants.%Box.Get.1ba]
// CHECK:STDOUT:   %Get.ref: %Box.Get.type.1bc = name_ref Get, %.loc11_11 [concrete = constants.%Box.Get.1ba]
// CHECK:STDOUT:   %Box.Get.bound: <bound method> = bound_method %b.ref.loc11, %Get.ref
// CHECK:STDOUT:   %Box.Get.specific_fn: <specific function> = specific_function %Get.ref, @Box.Get(constants.%Copy.facet.46e) [concrete = constants.%Box.Get.specific_fn]
// CHECK:STDOUT:   %bound_method.loc11: <bound method> = bound_method %b.ref.loc11, %Box.Get.specific_fn
// CHECK:STDOUT:   %.loc11_10: %Box.a7f = acquire_value %b.ref.loc11
// CHECK:STDOUT:   %Box.Get.call: init %i32 = call %bound_method.loc11(%.loc11_10)
// CHECK:STDOUT:   return %Box.Get.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc8_3.1(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc8_3.1(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc8_3.2(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc8_3.2(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc8_3.3(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc8_3.3(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc8_3.4(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc8_3.4(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc8_3.5(%self.param: ref %Box.a7f) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc8_3.5(%self.param: ref %Box.a7f) = "no_op";
// CHECK:STDOUT:
