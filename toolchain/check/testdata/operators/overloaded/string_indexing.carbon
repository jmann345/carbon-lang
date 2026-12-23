// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/operators/overloaded/string_indexing.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/operators/overloaded/string_indexing.carbon

// --- fail_literal_negative_index.carbon
library "[[@TEST_NAME]]";

fn TestLiteralNegativeIndex() {
  // CHECK:STDERR:        ╭─┤ fail_literal_negative_index.carbon:[[@LINE+7]]:24
  // CHECK:STDERR: ->     │   let unused c: char = "Test"[-1];
  // CHECK:STDERR:        ·                        ━━━━━┳━━━━
  // CHECK:STDERR:        ·                             ┗━━┫ error: index `-1` is negative
  // CHECK:STDERR:        ·                                ┃        [StringAtIndexNegative]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let unused c: char = "Test"[-1];
}

// --- fail_literal_out_of_bounds.carbon
library "[[@TEST_NAME]]";

fn TestLiteralOutOfBounds() {
  // CHECK:STDERR:        ╭─┤ fail_literal_out_of_bounds.carbon:[[@LINE+8]]:24
  // CHECK:STDERR: ->     │   let unused c: char = "Test"[4];
  // CHECK:STDERR:        ·                        ┳━━━━━━━━
  // CHECK:STDERR:        ·                        ┗━━┫ error: string index `4` is out of bounds; string has
  // CHECK:STDERR:        ·                           ┃        length 4
  // CHECK:STDERR:        ·                           ┃        [StringAtIndexOutOfBounds]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let unused c: char = "Test"[4];
}

// --- fail_wrong_type.carbon
library "[[@TEST_NAME]]";

fn TestWrongType() {
  class C{}
  //@dump-sem-ir-begin
  // CHECK:STDERR:        ╭─┤ fail_wrong_type.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   "Test"[C];
  // CHECK:STDERR:        ·   ┳━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot access member of interface `Core.IndexWith(type)` in type
  // CHECK:STDERR:        ·      ┃        `str` that does not implement that interface
  // CHECK:STDERR:        ·      ┃        [MissingImplInMemberAccess]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  "Test"[C];
  //@dump-sem-ir-end
}

// --- fail_bad_decl.carbon
library "[[@TEST_NAME]]";

// CHECK:STDERR:        ╭─┤ fail_bad_decl.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ fn At(s: str, index: i64) -> i32 = "string.at";
// CHECK:STDERR:        · ━━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                  ┗━━┫ error: invalid signature for builtin function "string.at"
// CHECK:STDERR:        ·                     ┃        [InvalidBuiltinSignature]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn At(s: str, index: i64) -> i32 = "string.at";

// CHECK:STDERR:        ╭─┤ fail_bad_decl.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ fn At2(s: str) -> char = "string.at";
// CHECK:STDERR:        · ━━━━━━━━━━━━┳━━━━━━━━━━━
// CHECK:STDERR:        ·             ┗━━┫ error: invalid signature for builtin function "string.at"
// CHECK:STDERR:        ·                ┃        [InvalidBuiltinSignature]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn At2(s: str) -> char = "string.at";

// CHECK:STDERR:        ╭─┤ fail_bad_decl.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ fn At3(s: i32, index: i64) -> char = "string.at";
// CHECK:STDERR:        · ━━━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                   ┗━━┫ error: invalid signature for builtin function "string.at"
// CHECK:STDERR:        ·                      ┃        [InvalidBuiltinSignature]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn At3(s: i32, index: i64) -> char = "string.at";

// --- test_string_indexing.carbon
library "[[@TEST_NAME]]";

fn TestStringIndexing() {
  //@dump-sem-ir-begin
  let unused c: char = "Test"[0];
  let unused d: char = "Test"[3];
  //@dump-sem-ir-end
}

// CHECK:STDOUT: --- fail_wrong_type.carbon = $fail_wrong_type
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %str.3d4: type = class_type @String [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %char: type = class_type @Char [concrete]
// CHECK:STDOUT:   %ptr.b46: type = ptr_type %char [concrete]
// CHECK:STDOUT:   %str.4f8: %ptr.b46 = string_literal "Test" [concrete]
// CHECK:STDOUT:   %int_4: %i64 = int_value 4 [concrete]
// CHECK:STDOUT:   %String.val: %str.3d4 = struct_value (%str.4f8, %int_4) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @TestWrongType() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %str: %ptr.b46 = string_literal "Test" [concrete = constants.%str.4f8]
// CHECK:STDOUT:   %int_4: %i64 = int_value 4 [concrete = constants.%int_4]
// CHECK:STDOUT:   %String.val: %str.3d4 = struct_value (%str, %int_4) [concrete = constants.%String.val]
// CHECK:STDOUT:   %C.ref: type = name_ref C, %C.decl [concrete = constants.%C]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- test_string_indexing.carbon = $test_string_indexing
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %char: type = class_type @Char [concrete]
// CHECK:STDOUT:   %pattern_type.2ff: type = pattern_type %char [concrete]
// CHECK:STDOUT:   %c.patt: %pattern_type.2ff = value_binding_pattern c [concrete]
// CHECK:STDOUT:   %str.3d4: type = class_type @String [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %ptr.b46: type = ptr_type %char [concrete]
// CHECK:STDOUT:   %str.4f8: %ptr.b46 = string_literal "Test" [concrete]
// CHECK:STDOUT:   %int_4: %i64 = int_value 4 [concrete]
// CHECK:STDOUT:   %String.val: %str.3d4 = struct_value (%str.4f8, %int_4) [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %IndexWith.type.3bc: type = facet_type <@IndexWith, @IndexWith(Core.IntLiteral)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.5a6: type = facet_type <@ImplicitAs, @ImplicitAs(%i64)> [concrete]
// CHECK:STDOUT:   %T.f67: %ImplicitAs.type.5a6 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %str.as.IndexWith.impl.At.type.6b1aa2.1: type = fn_type @str.as.IndexWith.impl.At.1, @str.as.IndexWith.impl(%T.f67) [symbolic]
// CHECK:STDOUT:   %str.as.IndexWith.impl.At.ca5431.1: %str.as.IndexWith.impl.At.type.6b1aa2.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %str.as.IndexWith.impl.At.type.6b1aa2.2: type = fn_type @str.as.IndexWith.impl.At.2, @str.as.IndexWith.impl(%T.f67) [symbolic]
// CHECK:STDOUT:   %str.as.IndexWith.impl.At.ca5431.2: %str.as.IndexWith.impl.At.type.6b1aa2.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.402: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.2dc, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_64) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.5a6 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.402) [concrete]
// CHECK:STDOUT:   %IndexWith.impl_witness.320: <witness> = impl_witness imports.%IndexWith.impl_witness_table.fe3, @str.as.IndexWith.impl(%ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %IndexWith.facet.040: %IndexWith.type.3bc = facet_value %str.3d4, (%IndexWith.impl_witness.320) [concrete]
// CHECK:STDOUT:   %IndexWith.WithSelf.At.type.890: type = fn_type @IndexWith.WithSelf.At, @IndexWith.WithSelf(Core.IntLiteral, %IndexWith.facet.040) [concrete]
// CHECK:STDOUT:   %.4c4: type = fn_type_with_self_type %IndexWith.WithSelf.At.type.890, %IndexWith.facet.040 [concrete]
// CHECK:STDOUT:   %str.as.IndexWith.impl.At.type.a64608.1: type = fn_type @str.as.IndexWith.impl.At.2, @str.as.IndexWith.impl(%ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %str.as.IndexWith.impl.At.b9a09e.1: %str.as.IndexWith.impl.At.type.a64608.1 = struct_value () [concrete]
// CHECK:STDOUT:   %str.as.IndexWith.impl.At.type.a64608.2: type = fn_type @str.as.IndexWith.impl.At.1, @str.as.IndexWith.impl(%ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %str.as.IndexWith.impl.At.b9a09e.2: %str.as.IndexWith.impl.At.type.a64608.2 = struct_value () [concrete]
// CHECK:STDOUT:   %str.as.IndexWith.impl.At.bound.9b45fb.1: <bound method> = bound_method %String.val, %str.as.IndexWith.impl.At.b9a09e.2 [concrete]
// CHECK:STDOUT:   %str.as.IndexWith.impl.At.specific_fn.a59526.1: <specific function> = specific_function %str.as.IndexWith.impl.At.b9a09e.2, @str.as.IndexWith.impl.At.1(%ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %bound_method.32e889.1: <bound method> = bound_method %String.val, %str.as.IndexWith.impl.At.specific_fn.a59526.1 [concrete]
// CHECK:STDOUT:   %str.as.IndexWith.impl.At.bound.9b45fb.2: <bound method> = bound_method %String.val, %str.as.IndexWith.impl.At.b9a09e.1 [concrete]
// CHECK:STDOUT:   %str.as.IndexWith.impl.At.specific_fn.a59526.2: <specific function> = specific_function %str.as.IndexWith.impl.At.b9a09e.1, @str.as.IndexWith.impl.At.2(%ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %bound_method.32e889.2: <bound method> = bound_method %String.val, %str.as.IndexWith.impl.At.specific_fn.a59526.2 [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.203: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i64, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.ba3: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.203, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f65: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.605: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f65 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.cb0: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.605 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.605, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_64) [concrete]
// CHECK:STDOUT:   %bound_method.e0f: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_0.b72: %i64 = int_value 0 [concrete]
// CHECK:STDOUT:   %int_84: %char = int_value 84 [concrete]
// CHECK:STDOUT:   %d.patt: %pattern_type.2ff = value_binding_pattern d [concrete]
// CHECK:STDOUT:   %int_3.1ba: Core.IntLiteral = int_value 3 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.15a: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.605 [concrete]
// CHECK:STDOUT:   %bound_method.0fd: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_3.dc6: %i64 = int_value 3 [concrete]
// CHECK:STDOUT:   %int_116: %char = int_value 116 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.c1f = import_ref Core//prelude/types/string, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.118: @str.as.IndexWith.impl.%str.as.IndexWith.impl.At.type.2 (%str.as.IndexWith.impl.At.type.6b1aa2.1) = import_ref Core//prelude/types/string, loc{{\d+_\d+}}, loaded [symbolic = @str.as.IndexWith.impl.%str.as.IndexWith.impl.At.2 (constants.%str.as.IndexWith.impl.At.ca5431.1)]
// CHECK:STDOUT:   %IndexWith.impl_witness_table.fe3 = impl_witness_table (%Core.import_ref.c1f, %Core.import_ref.118), @str.as.IndexWith.impl [concrete]
// CHECK:STDOUT:   %Core.At.dc2: @str.as.IndexWith.impl.%str.as.IndexWith.impl.At.type.1 (%str.as.IndexWith.impl.At.type.6b1aa2.2) = import_ref Core//prelude/types/string, At, loaded [symbolic = @str.as.IndexWith.impl.%str.as.IndexWith.impl.At.1 (constants.%str.as.IndexWith.impl.At.ca5431.2)]
// CHECK:STDOUT:   %Core.import_ref.0a4: @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.2dc = impl_witness_table (%Core.import_ref.0a4), @Core.IntLiteral.as.ImplicitAs.impl.0a5 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @TestStringIndexing() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %str.loc5: %ptr.b46 = string_literal "Test" [concrete = constants.%str.4f8]
// CHECK:STDOUT:   %int_4.loc5: %i64 = int_value 4 [concrete = constants.%int_4]
// CHECK:STDOUT:   %String.val.loc5: %str.3d4 = struct_value (%str.loc5, %int_4.loc5) [concrete = constants.%String.val]
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem1.loc5: %.4c4 = impl_witness_access constants.%IndexWith.impl_witness.320, element1 [concrete = constants.%str.as.IndexWith.impl.At.b9a09e.2]
// CHECK:STDOUT:   %bound_method.loc5_32.1: <bound method> = bound_method %String.val.loc5, %impl.elem1.loc5 [concrete = constants.%str.as.IndexWith.impl.At.bound.9b45fb.1]
// CHECK:STDOUT:   %ImplicitAs.facet.loc5_32.1: %ImplicitAs.type.5a6 = facet_value Core.IntLiteral, (constants.%ImplicitAs.impl_witness.402) [concrete = constants.%ImplicitAs.facet]
// CHECK:STDOUT:   %.loc5_32.1: %ImplicitAs.type.5a6 = converted Core.IntLiteral, %ImplicitAs.facet.loc5_32.1 [concrete = constants.%ImplicitAs.facet]
// CHECK:STDOUT:   %ImplicitAs.facet.loc5_32.2: %ImplicitAs.type.5a6 = facet_value Core.IntLiteral, (constants.%ImplicitAs.impl_witness.402) [concrete = constants.%ImplicitAs.facet]
// CHECK:STDOUT:   %.loc5_32.2: %ImplicitAs.type.5a6 = converted Core.IntLiteral, %ImplicitAs.facet.loc5_32.2 [concrete = constants.%ImplicitAs.facet]
// CHECK:STDOUT:   %specific_fn.loc5_32: <specific function> = specific_function %impl.elem1.loc5, @str.as.IndexWith.impl.At.1(constants.%ImplicitAs.facet) [concrete = constants.%str.as.IndexWith.impl.At.specific_fn.a59526.1]
// CHECK:STDOUT:   %bound_method.loc5_32.2: <bound method> = bound_method %String.val.loc5, %specific_fn.loc5_32 [concrete = constants.%bound_method.32e889.1]
// CHECK:STDOUT:   %.loc5_32.3: %str.as.IndexWith.impl.At.type.a64608.1 = specific_constant imports.%Core.At.dc2, @str.as.IndexWith.impl(constants.%ImplicitAs.facet) [concrete = constants.%str.as.IndexWith.impl.At.b9a09e.1]
// CHECK:STDOUT:   %At.ref.loc5: %str.as.IndexWith.impl.At.type.a64608.1 = name_ref At, %.loc5_32.3 [concrete = constants.%str.as.IndexWith.impl.At.b9a09e.1]
// CHECK:STDOUT:   %str.as.IndexWith.impl.At.bound.loc5: <bound method> = bound_method %String.val.loc5, %At.ref.loc5 [concrete = constants.%str.as.IndexWith.impl.At.bound.9b45fb.2]
// CHECK:STDOUT:   %str.as.IndexWith.impl.At.specific_fn.loc5: <specific function> = specific_function %At.ref.loc5, @str.as.IndexWith.impl.At.2(constants.%ImplicitAs.facet) [concrete = constants.%str.as.IndexWith.impl.At.specific_fn.a59526.2]
// CHECK:STDOUT:   %bound_method.loc5_32.3: <bound method> = bound_method %String.val.loc5, %str.as.IndexWith.impl.At.specific_fn.loc5 [concrete = constants.%bound_method.32e889.2]
// CHECK:STDOUT:   %impl.elem0.loc5: %.ba3 = impl_witness_access constants.%ImplicitAs.impl_witness.402, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.605]
// CHECK:STDOUT:   %bound_method.loc5_31.1: <bound method> = bound_method %int_0, %impl.elem0.loc5 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.cb0]
// CHECK:STDOUT:   %specific_fn.loc5_31: <specific function> = specific_function %impl.elem0.loc5, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc5_31.2: <bound method> = bound_method %int_0, %specific_fn.loc5_31 [concrete = constants.%bound_method.e0f]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc5: init %i64 = call %bound_method.loc5_31.2(%int_0) [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %.loc5_31.1: %i64 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc5 [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %.loc5_31.2: %i64 = converted %int_0, %.loc5_31.1 [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %str.as.IndexWith.impl.At.call.loc5: init %char = call %bound_method.loc5_32.3(%String.val.loc5, %.loc5_31.2) [concrete = constants.%int_84]
// CHECK:STDOUT:   %.loc5_32.4: %char = value_of_initializer %str.as.IndexWith.impl.At.call.loc5 [concrete = constants.%int_84]
// CHECK:STDOUT:   %.loc5_32.5: %char = converted %str.as.IndexWith.impl.At.call.loc5, %.loc5_32.4 [concrete = constants.%int_84]
// CHECK:STDOUT:   %char.loc5: type = type_literal constants.%char [concrete = constants.%char]
// CHECK:STDOUT:   %c: %char = wrapper_binding c, %.loc5_32.5
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %c.patt: %pattern_type.2ff = value_binding_pattern c [concrete = constants.%c.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %str.loc6: %ptr.b46 = string_literal "Test" [concrete = constants.%str.4f8]
// CHECK:STDOUT:   %int_4.loc6: %i64 = int_value 4 [concrete = constants.%int_4]
// CHECK:STDOUT:   %String.val.loc6: %str.3d4 = struct_value (%str.loc6, %int_4.loc6) [concrete = constants.%String.val]
// CHECK:STDOUT:   %int_3: Core.IntLiteral = int_value 3 [concrete = constants.%int_3.1ba]
// CHECK:STDOUT:   %impl.elem1.loc6: %.4c4 = impl_witness_access constants.%IndexWith.impl_witness.320, element1 [concrete = constants.%str.as.IndexWith.impl.At.b9a09e.2]
// CHECK:STDOUT:   %bound_method.loc6_32.1: <bound method> = bound_method %String.val.loc6, %impl.elem1.loc6 [concrete = constants.%str.as.IndexWith.impl.At.bound.9b45fb.1]
// CHECK:STDOUT:   %ImplicitAs.facet.loc6_32.1: %ImplicitAs.type.5a6 = facet_value Core.IntLiteral, (constants.%ImplicitAs.impl_witness.402) [concrete = constants.%ImplicitAs.facet]
// CHECK:STDOUT:   %.loc6_32.1: %ImplicitAs.type.5a6 = converted Core.IntLiteral, %ImplicitAs.facet.loc6_32.1 [concrete = constants.%ImplicitAs.facet]
// CHECK:STDOUT:   %ImplicitAs.facet.loc6_32.2: %ImplicitAs.type.5a6 = facet_value Core.IntLiteral, (constants.%ImplicitAs.impl_witness.402) [concrete = constants.%ImplicitAs.facet]
// CHECK:STDOUT:   %.loc6_32.2: %ImplicitAs.type.5a6 = converted Core.IntLiteral, %ImplicitAs.facet.loc6_32.2 [concrete = constants.%ImplicitAs.facet]
// CHECK:STDOUT:   %specific_fn.loc6_32: <specific function> = specific_function %impl.elem1.loc6, @str.as.IndexWith.impl.At.1(constants.%ImplicitAs.facet) [concrete = constants.%str.as.IndexWith.impl.At.specific_fn.a59526.1]
// CHECK:STDOUT:   %bound_method.loc6_32.2: <bound method> = bound_method %String.val.loc6, %specific_fn.loc6_32 [concrete = constants.%bound_method.32e889.1]
// CHECK:STDOUT:   %.loc6_32.3: %str.as.IndexWith.impl.At.type.a64608.1 = specific_constant imports.%Core.At.dc2, @str.as.IndexWith.impl(constants.%ImplicitAs.facet) [concrete = constants.%str.as.IndexWith.impl.At.b9a09e.1]
// CHECK:STDOUT:   %At.ref.loc6: %str.as.IndexWith.impl.At.type.a64608.1 = name_ref At, %.loc6_32.3 [concrete = constants.%str.as.IndexWith.impl.At.b9a09e.1]
// CHECK:STDOUT:   %str.as.IndexWith.impl.At.bound.loc6: <bound method> = bound_method %String.val.loc6, %At.ref.loc6 [concrete = constants.%str.as.IndexWith.impl.At.bound.9b45fb.2]
// CHECK:STDOUT:   %str.as.IndexWith.impl.At.specific_fn.loc6: <specific function> = specific_function %At.ref.loc6, @str.as.IndexWith.impl.At.2(constants.%ImplicitAs.facet) [concrete = constants.%str.as.IndexWith.impl.At.specific_fn.a59526.2]
// CHECK:STDOUT:   %bound_method.loc6_32.3: <bound method> = bound_method %String.val.loc6, %str.as.IndexWith.impl.At.specific_fn.loc6 [concrete = constants.%bound_method.32e889.2]
// CHECK:STDOUT:   %impl.elem0.loc6: %.ba3 = impl_witness_access constants.%ImplicitAs.impl_witness.402, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.605]
// CHECK:STDOUT:   %bound_method.loc6_31.1: <bound method> = bound_method %int_3, %impl.elem0.loc6 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.15a]
// CHECK:STDOUT:   %specific_fn.loc6_31: <specific function> = specific_function %impl.elem0.loc6, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc6_31.2: <bound method> = bound_method %int_3, %specific_fn.loc6_31 [concrete = constants.%bound_method.0fd]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc6: init %i64 = call %bound_method.loc6_31.2(%int_3) [concrete = constants.%int_3.dc6]
// CHECK:STDOUT:   %.loc6_31.1: %i64 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc6 [concrete = constants.%int_3.dc6]
// CHECK:STDOUT:   %.loc6_31.2: %i64 = converted %int_3, %.loc6_31.1 [concrete = constants.%int_3.dc6]
// CHECK:STDOUT:   %str.as.IndexWith.impl.At.call.loc6: init %char = call %bound_method.loc6_32.3(%String.val.loc6, %.loc6_31.2) [concrete = constants.%int_116]
// CHECK:STDOUT:   %.loc6_32.4: %char = value_of_initializer %str.as.IndexWith.impl.At.call.loc6 [concrete = constants.%int_116]
// CHECK:STDOUT:   %.loc6_32.5: %char = converted %str.as.IndexWith.impl.At.call.loc6, %.loc6_32.4 [concrete = constants.%int_116]
// CHECK:STDOUT:   %char.loc6: type = type_literal constants.%char [concrete = constants.%char]
// CHECK:STDOUT:   %d: %char = wrapper_binding d, %.loc6_32.5
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %d.patt: %pattern_type.2ff = value_binding_pattern d [concrete = constants.%d.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
