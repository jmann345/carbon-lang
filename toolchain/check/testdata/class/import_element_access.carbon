// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
// EXTRA-ARGS: --dump-sem-ir-ranges=if-present
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/class/import_element_access.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/class/import_element_access.carbon

// A generic function reads a field of an object whose value depends only on
// the function's parameter, so the field access is a symbolic
// `class_element_access` constant in the function's eval block. A file that
// makes a specific of the function imports that constant. The `use_dump` split
// dumps all of it, so the golden shows the imported access and the values of
// the specifics.

// --- lib.carbon

library "[[@TEST_NAME]]";

class Counter {
  var n: i32;
  var m: i32;
}

base class Base { var x: i32; }
class Derived {
  extend base: Base;
  var y: i32;
}

fn FieldOf(generic N: i32) -> i32 {
  return ({.n = N, .m = N} as Counter).m;
}

fn BaseField(generic N: i32) -> i32 {
  return ({.base = {.x = N}, .y = 1} as Derived).x;
}

// Here the object is the compile-time parameter itself.
//@dump-sem-ir-begin
fn M(generic c: Counter) -> i32 { return c.m; }
//@dump-sem-ir-end

// --- use.carbon

library "[[@TEST_NAME]]";

import library "lib";

fn F() -> i32 {
  //@dump-sem-ir-begin
  return FieldOf(3);
  //@dump-sem-ir-end
}

fn G() -> i32 {
  //@dump-sem-ir-begin
  return BaseField(4);
  //@dump-sem-ir-end
}

// --- use_dump.carbon

library "[[@TEST_NAME]]";

import library "lib";

fn H() -> i32 { return M({.n = 1, .m = 2} as Counter); }
fn K() -> i32 { return FieldOf(5); }

// CHECK:STDOUT: --- lib.carbon = $lib
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Counter: type = class_type @Counter [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N.586: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %Counter.elem: type = unbound_element_type %Counter, %i32 [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.b73: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N.586) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.40d: %Int.as.Copy.impl.Op.type.b73 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.2b9: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %i32, (%Copy.impl_witness.2b9) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.0a9: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [concrete]
// CHECK:STDOUT:   %.14c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.0a9, %Copy.facet [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.54f: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.429: %Int.as.Copy.impl.Op.type.54f = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.429, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.f85: type = pattern_type %Counter [concrete]
// CHECK:STDOUT:   %c.patt: %pattern_type.f85 = symbolic_binding_pattern c, 0 [symbolic]
// CHECK:STDOUT:   %c: %Counter = symbolic_binding c, 0 [symbolic]
// CHECK:STDOUT:   %M.type: type = fn_type @M [concrete]
// CHECK:STDOUT:   %M: %M.type = struct_value () [concrete]
// CHECK:STDOUT:   %.a05: ref %i32 = class_element_access %c, element1 [symbolic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.ffd: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffd), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %M.decl: %M.type = fn_decl @M [concrete = constants.%M] {
// CHECK:STDOUT:     %c.patt.loc25_15.1: %pattern_type.f85 = symbolic_binding_pattern c, 0 [symbolic = %c.patt.loc25_15.2 (constants.%c.patt)]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc25_29: Core.Form = init_form %i32 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %.loc25_17: type = splice_block %Counter.ref [concrete = constants.%Counter] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Counter.ref: type = name_ref Counter, file.%Counter.decl [concrete = constants.%Counter]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %c.loc25_15.2: %Counter = symbolic_binding c, 0 [symbolic = %c.loc25_15.1 (constants.%c)]
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param0
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @M(%c.loc25_15.2: %Counter) {
// CHECK:STDOUT:   %c.patt.loc25_15.2: %pattern_type.f85 = symbolic_binding_pattern c, 0 [symbolic = %c.patt.loc25_15.2 (constants.%c.patt)]
// CHECK:STDOUT:   %c.loc25_15.1: %Counter = symbolic_binding c, 0 [symbolic = %c.loc25_15.1 (constants.%c)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %.loc25_43.3: ref %i32 = class_element_access %c.loc25_15.1, element1 [symbolic = %.loc25_43.3 (constants.%.a05)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn() -> out %return.param: %i32 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %c.ref: %Counter = name_ref c, %c.loc25_15.2 [symbolic = %c.loc25_15.1 (constants.%c)]
// CHECK:STDOUT:     %m.ref: %Counter.elem = name_ref m, @Counter.%field_decl.loc6 [concrete = @Counter.%field_decl.loc6]
// CHECK:STDOUT:     %.loc25_43.1: ref %i32 = class_element_access %c.ref, element1 [symbolic = %.loc25_43.3 (constants.%.a05)]
// CHECK:STDOUT:     %.loc25_43.2: %i32 = acquire_value %.loc25_43.1
// CHECK:STDOUT:     %impl.elem0: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:     %bound_method.loc25_43.1: <bound method> = bound_method %.loc25_43.2, %impl.elem0
// CHECK:STDOUT:     %specific_fn: <specific function> = specific_function %impl.elem0, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:     %bound_method.loc25_43.2: <bound method> = bound_method %.loc25_43.2, %specific_fn
// CHECK:STDOUT:     %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc25_43.2(%.loc25_43.2)
// CHECK:STDOUT:     return %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @M(constants.%c) {
// CHECK:STDOUT:   %c.patt.loc25_15.2 => constants.%c.patt
// CHECK:STDOUT:   %c.loc25_15.1 => constants.%c
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- use.carbon = $use
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %FieldOf.type: type = fn_type @FieldOf [concrete]
// CHECK:STDOUT:   %FieldOf: %FieldOf.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_3.1ba: Core.IntLiteral = int_value 3 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.196: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.196) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.3a0: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.be9: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.3a0, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.345: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.09c: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_3.9f3: %i32 = int_value 3 [concrete]
// CHECK:STDOUT:   %FieldOf.specific_fn: <specific function> = specific_function %FieldOf, @FieldOf(%int_3.9f3) [concrete]
// CHECK:STDOUT:   %BaseField.type: type = fn_type @BaseField [concrete]
// CHECK:STDOUT:   %BaseField: %BaseField.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_4.0c1: Core.IntLiteral = int_value 4 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.98a: <bound method> = bound_method %int_4.0c1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.08e: <bound method> = bound_method %int_4.0c1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_4.6bf: %i32 = int_value 4 [concrete]
// CHECK:STDOUT:   %BaseField.specific_fn: <specific function> = specific_function %BaseField, @BaseField(%int_4.6bf) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.FieldOf: %FieldOf.type = import_ref Main//lib, FieldOf, loaded [concrete = constants.%FieldOf]
// CHECK:STDOUT:   %Main.BaseField: %BaseField.type = import_ref Main//lib, BaseField, loaded [concrete = constants.%BaseField]
// CHECK:STDOUT:   %Core.import_ref.6f5: @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5), @Core.IntLiteral.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %FieldOf.ref: %FieldOf.type = name_ref FieldOf, imports.%Main.FieldOf [concrete = constants.%FieldOf]
// CHECK:STDOUT:   %int_3: Core.IntLiteral = int_value 3 [concrete = constants.%int_3.1ba]
// CHECK:STDOUT:   %impl.elem0: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc8_19.1: <bound method> = bound_method %int_3, %impl.elem0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.345]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc8_19.2: <bound method> = bound_method %int_3, %specific_fn [concrete = constants.%bound_method.09c]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i32 = call %bound_method.loc8_19.2(%int_3) [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %.loc8_19.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %.loc8_19.2: %i32 = converted %int_3, %.loc8_19.1 [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %FieldOf.specific_fn: <specific function> = specific_function %FieldOf.ref, @FieldOf(constants.%int_3.9f3) [concrete = constants.%FieldOf.specific_fn]
// CHECK:STDOUT:   %FieldOf.call: init %i32 = call %FieldOf.specific_fn()
// CHECK:STDOUT:   return %FieldOf.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @G() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %BaseField.ref: %BaseField.type = name_ref BaseField, imports.%Main.BaseField [concrete = constants.%BaseField]
// CHECK:STDOUT:   %int_4: Core.IntLiteral = int_value 4 [concrete = constants.%int_4.0c1]
// CHECK:STDOUT:   %impl.elem0: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc14_21.1: <bound method> = bound_method %int_4, %impl.elem0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.98a]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc14_21.2: <bound method> = bound_method %int_4, %specific_fn [concrete = constants.%bound_method.08e]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i32 = call %bound_method.loc14_21.2(%int_4) [concrete = constants.%int_4.6bf]
// CHECK:STDOUT:   %.loc14_21.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_4.6bf]
// CHECK:STDOUT:   %.loc14_21.2: %i32 = converted %int_4, %.loc14_21.1 [concrete = constants.%int_4.6bf]
// CHECK:STDOUT:   %BaseField.specific_fn: <specific function> = specific_function %BaseField.ref, @BaseField(constants.%int_4.6bf) [concrete = constants.%BaseField.specific_fn]
// CHECK:STDOUT:   %BaseField.call: init %i32 = call %BaseField.specific_fn()
// CHECK:STDOUT:   return %BaseField.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- use_dump.carbon = $use_dump
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %H.type: type = fn_type @H [concrete]
// CHECK:STDOUT:   %H: %H.type = struct_value () [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %M.type: type = fn_type @M [concrete]
// CHECK:STDOUT:   %M: %M.type = struct_value () [concrete]
// CHECK:STDOUT:   %Counter: type = class_type @Counter [concrete]
// CHECK:STDOUT:   %struct_type.n.m.484: type = struct_type {.n: %i32, .m: %i32} [concrete]
// CHECK:STDOUT:   %complete_type.28b: <witness> = complete_type_witness %struct_type.n.m.484 [concrete]
// CHECK:STDOUT:   %c: %Counter = symbolic_binding c, 0 [symbolic]
// CHECK:STDOUT:   %pattern_type.f85: type = pattern_type %Counter [concrete]
// CHECK:STDOUT:   %c.patt: %pattern_type.f85 = symbolic_binding_pattern c, 0 [symbolic]
// CHECK:STDOUT:   %.a05: ref %i32 = class_element_access %c, element1 [symbolic]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %struct_type.n.m.819: type = struct_type {.n: Core.IntLiteral, .m: Core.IntLiteral} [concrete]
// CHECK:STDOUT:   %struct.fea: %struct_type.n.m.819 = struct_value (%int_1.5b8, %int_2.ecc) [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.196: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.196) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.3a0: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.be9: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.3a0, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.121: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.93f: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.7df: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_2.2e0: %i32 = int_value 2 [concrete]
// CHECK:STDOUT:   %Counter.val.e32: %Counter = struct_value (%int_1.68a, %int_2.2e0) [concrete]
// CHECK:STDOUT:   %.34a: ref %Counter = temporary invalid, %Counter.val.e32 [concrete]
// CHECK:STDOUT:   %M.specific_fn: <specific function> = specific_function %M, @M(%Counter.val.e32) [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %K.type: type = fn_type @K [concrete]
// CHECK:STDOUT:   %K: %K.type = struct_value () [concrete]
// CHECK:STDOUT:   %FieldOf.type: type = fn_type @FieldOf [concrete]
// CHECK:STDOUT:   %FieldOf: %FieldOf.type = struct_value () [concrete]
// CHECK:STDOUT:   %N.ff0: %i32 = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %N.patt.0d4: %pattern_type.d94 = symbolic_binding_pattern N, 0 [symbolic]
// CHECK:STDOUT:   %Counter.val.d3b: %Counter = struct_value (%N.ff0, %N.ff0) [symbolic]
// CHECK:STDOUT:   %.032: ref %Counter = temporary invalid, %Counter.val.d3b [symbolic]
// CHECK:STDOUT:   %.a94: ref %i32 = class_element_access %.032, element1 [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.54f: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.429: %Int.as.Copy.impl.Op.type.54f = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.429, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.317: <bound method> = bound_method %N.ff0, %Int.as.Copy.impl.Op.specific_fn [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.bound.702: <bound method> = bound_method %N.ff0, %Int.as.Copy.impl.Op.429 [symbolic]
// CHECK:STDOUT:   %struct.ae8: %struct_type.n.m.484 = struct_value (%N.ff0, %N.ff0) [symbolic]
// CHECK:STDOUT:   %int_5.64b: Core.IntLiteral = int_value 5 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.ad9: <bound method> = bound_method %int_5.64b, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.0f0: <bound method> = bound_method %int_5.64b, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_5.708: %i32 = int_value 5 [concrete]
// CHECK:STDOUT:   %FieldOf.specific_fn: <specific function> = specific_function %FieldOf, @FieldOf(%int_5.708) [concrete]
// CHECK:STDOUT:   %struct.72c: %struct_type.n.m.484 = struct_value (%int_5.708, %int_5.708) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.bound.45a: <bound method> = bound_method %int_5.708, %Int.as.Copy.impl.Op.429 [concrete]
// CHECK:STDOUT:   %bound_method.ee8: <bound method> = bound_method %int_5.708, %Int.as.Copy.impl.Op.specific_fn [concrete]
// CHECK:STDOUT:   %Counter.val.ed2: %Counter = struct_value (%int_5.708, %int_5.708) [concrete]
// CHECK:STDOUT:   %.0fb: ref %Counter = temporary invalid, %Counter.val.ed2 [concrete]
// CHECK:STDOUT:   %.627: ref %i32 = class_element_access %.0fb, element1 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.Counter: type = import_ref Main//lib, Counter, loaded [concrete = constants.%Counter]
// CHECK:STDOUT:   %Main.Base = import_ref Main//lib, Base, unloaded
// CHECK:STDOUT:   %Main.Derived = import_ref Main//lib, Derived, unloaded
// CHECK:STDOUT:   %Main.FieldOf: %FieldOf.type = import_ref Main//lib, FieldOf, loaded [concrete = constants.%FieldOf]
// CHECK:STDOUT:   %Main.BaseField = import_ref Main//lib, BaseField, unloaded
// CHECK:STDOUT:   %Main.M: %M.type = import_ref Main//lib, M, loaded [concrete = constants.%M]
// CHECK:STDOUT:   %Core.048aa3.1: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/parts/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Main.import_ref.f9a: <witness> = import_ref Main//lib, loc7_1, loaded [concrete = constants.%complete_type.28b]
// CHECK:STDOUT:   %Main.import_ref.6df = import_ref Main//lib, inst{{[0-9A-F]+}} [no loc], unloaded
// CHECK:STDOUT:   %Main.import_ref.b47 = import_ref Main//lib, loc5_8, unloaded
// CHECK:STDOUT:   %Main.import_ref.b37 = import_ref Main//lib, loc6_8, unloaded
// CHECK:STDOUT:   %Main.import_ref.93d: %Counter = import_ref Main//lib, loc25_15, loaded [symbolic = @M.%c (constants.%c)]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/parts/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.import_ref.6f5: @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5), @Core.IntLiteral.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/parts/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/parts/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Main.import_ref.acd: %i32 = import_ref Main//lib, loc15_21, loaded [symbolic = @FieldOf.%N (constants.%N.ff0)]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   package: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .Counter = imports.%Main.Counter
// CHECK:STDOUT:     .Base = imports.%Main.Base
// CHECK:STDOUT:     .Derived = imports.%Main.Derived
// CHECK:STDOUT:     .FieldOf = imports.%Main.FieldOf
// CHECK:STDOUT:     .BaseField = imports.%Main.BaseField
// CHECK:STDOUT:     .M = imports.%Main.M
// CHECK:STDOUT:     .Core = imports.%Core.048aa3.1
// CHECK:STDOUT:     .H = %H.decl
// CHECK:STDOUT:     .K = %K.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import = import Core
// CHECK:STDOUT:   %default.import = import <none>
// CHECK:STDOUT:   %H.decl: %H.type = fn_decl @H [concrete = constants.%H] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc6_11: Core.Form = init_form %i32 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param0
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %K.decl: %K.type = fn_decl @K [concrete = constants.%K] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc7_11: Core.Form = init_form %i32 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param0
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Counter [from "lib.carbon"] {
// CHECK:STDOUT:   complete_type_witness = imports.%Main.import_ref.f9a
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = imports.%Main.import_ref.6df
// CHECK:STDOUT:   .n = imports.%Main.import_ref.b47
// CHECK:STDOUT:   .m = imports.%Main.import_ref.b37
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @H() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %M.ref: %M.type = name_ref M, imports.%Main.M [concrete = constants.%M]
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %.loc6_41.1: %struct_type.n.m.819 = struct_literal (%int_1, %int_2) [concrete = constants.%struct.fea]
// CHECK:STDOUT:   %Counter.ref: type = name_ref Counter, imports.%Main.Counter [concrete = constants.%Counter]
// CHECK:STDOUT:   %impl.elem0.loc6_41.1: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc6_41.1: <bound method> = bound_method %int_1, %impl.elem0.loc6_41.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21]
// CHECK:STDOUT:   %specific_fn.loc6_41.1: <specific function> = specific_function %impl.elem0.loc6_41.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc6_41.2: <bound method> = bound_method %int_1, %specific_fn.loc6_41.1 [concrete = constants.%bound_method.121]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc6_41.1: init %i32 = call %bound_method.loc6_41.2(%int_1) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc6_41.2: init %i32 = converted %int_1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc6_41.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc6_41.3: ref %Counter = temporary_storage
// CHECK:STDOUT:   %.loc6_41.4: ref %i32 = class_element_access %.loc6_41.3, element0
// CHECK:STDOUT:   %.loc6_41.5: init %i32 to %.loc6_41.4 = in_place_init %.loc6_41.2 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %impl.elem0.loc6_41.2: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc6_41.3: <bound method> = bound_method %int_2, %impl.elem0.loc6_41.2 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.93f]
// CHECK:STDOUT:   %specific_fn.loc6_41.2: <specific function> = specific_function %impl.elem0.loc6_41.2, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc6_41.4: <bound method> = bound_method %int_2, %specific_fn.loc6_41.2 [concrete = constants.%bound_method.7df]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc6_41.2: init %i32 = call %bound_method.loc6_41.4(%int_2) [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc6_41.6: init %i32 = converted %int_2, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc6_41.2 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc6_41.7: ref %i32 = class_element_access %.loc6_41.3, element1
// CHECK:STDOUT:   %.loc6_41.8: init %i32 to %.loc6_41.7 = in_place_init %.loc6_41.6 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc6_41.9: init %Counter to %.loc6_41.3 = class_init (%.loc6_41.5, %.loc6_41.8) [concrete = constants.%Counter.val.e32]
// CHECK:STDOUT:   %.loc6_43.1: init %Counter = converted %.loc6_41.1, %.loc6_41.9 [concrete = constants.%Counter.val.e32]
// CHECK:STDOUT:   %.loc6_43.2: ref %Counter = temporary %.loc6_41.3, %.loc6_43.1 [concrete = constants.%.34a]
// CHECK:STDOUT:   %.loc6_43.3: %Counter = acquire_value %.loc6_43.2 [concrete = constants.%Counter.val.e32]
// CHECK:STDOUT:   %M.specific_fn: <specific function> = specific_function %M.ref, @M(constants.%Counter.val.e32) [concrete = constants.%M.specific_fn]
// CHECK:STDOUT:   %M.call: init %i32 = call %M.specific_fn()
// CHECK:STDOUT:   return %M.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @M(imports.%Main.import_ref.93d: %Counter) [from "lib.carbon"] {
// CHECK:STDOUT:   %c.patt: %pattern_type.f85 = symbolic_binding_pattern c, 0 [symbolic = %c.patt (constants.%c.patt)]
// CHECK:STDOUT:   %c: %Counter = symbolic_binding c, 0 [symbolic = %c (constants.%c)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %.1: ref %i32 = class_element_access %c, element1 [symbolic = %.1 (constants.%.a05)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn;
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc6_43.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc6_43.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc6_43.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc6_43.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc6_43.3(%self.param: ref %Counter) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc6_43.3(%self.param: ref %Counter) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @K() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %FieldOf.ref: %FieldOf.type = name_ref FieldOf, imports.%Main.FieldOf [concrete = constants.%FieldOf]
// CHECK:STDOUT:   %int_5: Core.IntLiteral = int_value 5 [concrete = constants.%int_5.64b]
// CHECK:STDOUT:   %impl.elem0: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc7_33.1: <bound method> = bound_method %int_5, %impl.elem0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.ad9]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc7_33.2: <bound method> = bound_method %int_5, %specific_fn [concrete = constants.%bound_method.0f0]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i32 = call %bound_method.loc7_33.2(%int_5) [concrete = constants.%int_5.708]
// CHECK:STDOUT:   %.loc7_33.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_5.708]
// CHECK:STDOUT:   %.loc7_33.2: %i32 = converted %int_5, %.loc7_33.1 [concrete = constants.%int_5.708]
// CHECK:STDOUT:   %FieldOf.specific_fn: <specific function> = specific_function %FieldOf.ref, @FieldOf(constants.%int_5.708) [concrete = constants.%FieldOf.specific_fn]
// CHECK:STDOUT:   %FieldOf.call: init %i32 = call %FieldOf.specific_fn()
// CHECK:STDOUT:   return %FieldOf.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @FieldOf(imports.%Main.import_ref.acd: %i32) [from "lib.carbon"] {
// CHECK:STDOUT:   %N.patt: %pattern_type.d94 = symbolic_binding_pattern N, 0 [symbolic = %N.patt (constants.%N.patt.0d4)]
// CHECK:STDOUT:   %N: %i32 = symbolic_binding N, 0 [symbolic = %N (constants.%N.ff0)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %struct: %struct_type.n.m.484 = struct_value (%N, %N) [symbolic = %struct (constants.%struct.ae8)]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.bound: <bound method> = bound_method %N, constants.%Int.as.Copy.impl.Op.429 [symbolic = %Int.as.Copy.impl.Op.bound (constants.%Int.as.Copy.impl.Op.bound.702)]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %N, constants.%Int.as.Copy.impl.Op.specific_fn [symbolic = %bound_method (constants.%bound_method.317)]
// CHECK:STDOUT:   %Counter.val: %Counter = struct_value (%N, %N) [symbolic = %Counter.val (constants.%Counter.val.d3b)]
// CHECK:STDOUT:   %.1: ref %Counter = temporary invalid, %Counter.val [symbolic = %.1 (constants.%.032)]
// CHECK:STDOUT:   %.2: ref %i32 = class_element_access %.1, element1 [symbolic = %.2 (constants.%.a94)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn;
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @M(constants.%c) {
// CHECK:STDOUT:   %c.patt => constants.%c.patt
// CHECK:STDOUT:   %c => constants.%c
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @M(constants.%Counter.val.e32) {
// CHECK:STDOUT:   %c.patt => constants.%c.patt
// CHECK:STDOUT:   %c => constants.%Counter.val.e32
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %.1 => constants.%int_2.2e0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @FieldOf(constants.%N.ff0) {
// CHECK:STDOUT:   %N.patt => constants.%N.patt.0d4
// CHECK:STDOUT:   %N => constants.%N.ff0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @FieldOf(constants.%int_5.708) {
// CHECK:STDOUT:   %N.patt => constants.%N.patt.0d4
// CHECK:STDOUT:   %N => constants.%int_5.708
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %struct => constants.%struct.72c
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.bound => constants.%Int.as.Copy.impl.Op.bound.45a
// CHECK:STDOUT:   %bound_method => constants.%bound_method.ee8
// CHECK:STDOUT:   %Counter.val => constants.%Counter.val.ed2
// CHECK:STDOUT:   %.1 => constants.%.0fb
// CHECK:STDOUT:   %.2 => constants.%.627
// CHECK:STDOUT: }
// CHECK:STDOUT:
