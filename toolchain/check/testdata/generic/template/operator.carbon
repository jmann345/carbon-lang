// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/generic/template/operator.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/generic/template/operator.carbon

// --- assign.carbon
library "[[@TEST_NAME]]";

class C {
  var x: i32;
}

//@dump-sem-ir-begin
fn F[template T: type](ref t: T) {
  t.x = 456;
}
//@dump-sem-ir-end

fn G() {
  var c: C = {.x = 123};
  F(ref c);
}

// --- fail_assign_const.carbon
library "[[@TEST_NAME]]";

class C {
  var x: i32;
}

fn F[template T: type](ref t: T) {
  t.x = 456;
}

fn G() {
  var c: const C = {.x = 123};
  // CHECK:STDERR:        ╭─┤ fail_assign_const.carbon:[[@LINE+11]]:3
  // CHECK:STDERR:        │   t.x = 456;
  // CHECK:STDERR:        ·   ─┬─
  // CHECK:STDERR:        ·    ╰──┤ expression is not assignable [AssignmentToNonAssignable]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   F(ref c);
  // CHECK:STDERR:        ·   ┳
  // CHECK:STDERR:        ·   ┗━━┫ error: unable to monomorphize specific `F(const C)`
  // CHECK:STDERR:        ·      ┃        [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  F(ref c);
}

// --- assign_static_var.carbon
library "[[@TEST_NAME]]";

fn F(template T: type) {
  T.x = 0;
}

class A {
  static var x: i32 = 0;
}

fn G() {
  F(A);
}

// --- fail_assign_let.carbon
library "[[@TEST_NAME]]";

fn F(template T: type) {
  T.x = 0;
}

class B {
  let x: i32 = 0;
}

fn G() {
  // CHECK:STDERR:        ╭─┤ fail_assign_let.carbon:[[@LINE+10]]:3
  // CHECK:STDERR:        │   T.x = 0;
  // CHECK:STDERR:        ·   ─┬─
  // CHECK:STDERR:        ·    ╰──┤ expression is not assignable [AssignmentToNonAssignable]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   F(B);
  // CHECK:STDERR:        ·   ┳
  // CHECK:STDERR:        ·   ┗━━┫ error: unable to monomorphize specific `F(B)` [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  F(B);
}

// CHECK:STDOUT: --- assign.carbon = $assign.2
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Int.d4bbe0.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %C.elem: type = unbound_element_type %C, %i32 [concrete]
// CHECK:STDOUT:   %struct_type.x.991: type = struct_type {.x: %i32} [concrete]
// CHECK:STDOUT:   %complete_type.c49: <witness> = complete_type_witness %struct_type.x.991 [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.9a587c.1: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.3a0592.1: %pattern_type.9a587c.1 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.67db0b.1: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.51d1c4.1: type = pattern_type %T.67db0b.1 [template]
// CHECK:STDOUT:   %t.param_patt.d4a: %pattern_type.51d1c4.1 = ref_param_pattern [template]
// CHECK:STDOUT:   %t.patt.e90: %pattern_type.51d1c4.1 = wrapper_binding_pattern t, %t.param_patt.d4a [template]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.944: <witness> = require_complete_type %T.67db0b.1 [template]
// CHECK:STDOUT:   %.939: type = type_of_inst @F.%.loc9_4.3 [template]
// CHECK:STDOUT:   %.fa5: %.939 = splice_inst @F.%.loc9_4.3 [template]
// CHECK:STDOUT:   %int_456.010: Core.IntLiteral = int_value 456 [concrete]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (<instruction>) [concrete]
// CHECK:STDOUT:   %.1db: type = type_of_inst @F.%tuple.elem0 [template]
// CHECK:STDOUT:   %.f42: %.1db = splice_inst @F.%tuple.elem0 [template]
// CHECK:STDOUT:   %require_complete.2fe: <witness> = require_complete_type %.1db [template]
// CHECK:STDOUT:   %.9b7: %.1db = splice_inst @F.%.loc9_7.8 [template]
// CHECK:STDOUT:   %.4f0: %empty_tuple.type = splice_inst @F.%.loc9_7.10 [template]
// CHECK:STDOUT:   %pattern_type.98b: type = pattern_type %C [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.6b0: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.d73: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.6b0 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.d73) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.58f: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.33a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.58f, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %t.param_patt.df1: %pattern_type.98b = ref_param_pattern [concrete]
// CHECK:STDOUT:   %t.patt.e50: %pattern_type.98b = wrapper_binding_pattern t, %t.param_patt.df1 [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.026: ref %i32 = splice_block %.532 {
// CHECK:STDOUT:       %.d74: ref %C = specific_inst @F.%t.ref, @F(%C)
// CHECK:STDOUT:       %x.ref: %C.elem = name_ref x, @C.%field_decl [concrete = @C.%field_decl]
// CHECK:STDOUT:       %.532: ref %i32 = class_element_access %.d74, element0
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %AssignWith.type.93f: type = facet_type <@AssignWith, @AssignWith(Core.IntLiteral)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.81c7d0.2: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.d4bbe0.1)> [symbolic]
// CHECK:STDOUT:   %U.f16: %ImplicitAs.type.81c7d0.2 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.fc5cf0.1: type = fn_type @Int.as.AssignWith.impl.Op.2, @Int.as.AssignWith.impl.43c(%N, %U.f16) [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.00da66.1: %Int.as.AssignWith.impl.Op.type.fc5cf0.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.fc5cf0.2: type = fn_type @Int.as.AssignWith.impl.Op.3, @Int.as.AssignWith.impl.43c(%N, %U.f16) [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.00da66.2: %Int.as.AssignWith.impl.Op.type.fc5cf0.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %AssignWith.impl_witness.33a: <witness> = impl_witness imports.%AssignWith.impl_witness_table.f64, @Int.as.AssignWith.impl.43c(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %AssignWith.facet.142: %AssignWith.type.93f = facet_value %i32, (%AssignWith.impl_witness.33a) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.392: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(Core.IntLiteral, %AssignWith.facet.142) [concrete]
// CHECK:STDOUT:   %.31f: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.392, %AssignWith.facet.142 [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.ad718b.1: type = fn_type @Int.as.AssignWith.impl.Op.3, @Int.as.AssignWith.impl.43c(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.c18a2a.1: %Int.as.AssignWith.impl.Op.type.ad718b.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.ad718b.2: type = fn_type @Int.as.AssignWith.impl.Op.2, @Int.as.AssignWith.impl.43c(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.c18a2a.2: %Int.as.AssignWith.impl.Op.type.ad718b.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.specific_fn.c0dc1a.1: <specific function> = specific_function %Int.as.AssignWith.impl.Op.c18a2a.2, @Int.as.AssignWith.impl.Op.2(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.specific_fn.c0dc1a.2: <specific function> = specific_function %Int.as.AssignWith.impl.Op.c18a2a.1, @Int.as.AssignWith.impl.Op.3(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.385: <bound method> = bound_method %int_456.010, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %bound_method.e51: <bound method> = bound_method %int_456.010, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_456.c03: %i32 = int_value 456 [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.f32: init %empty_tuple.type = splice_block %Int.as.AssignWith.impl.Op.call {
// CHECK:STDOUT:       %impl.elem0.62c: %.31f = impl_witness_access %AssignWith.impl_witness.33a, element0 [concrete = %Int.as.AssignWith.impl.Op.c18a2a.2]
// CHECK:STDOUT:       %bound_method.bc6: <bound method> = bound_method %.026, %impl.elem0.62c
// CHECK:STDOUT:       %specific_fn.ac3: <specific function> = specific_function %impl.elem0.62c, @Int.as.AssignWith.impl.Op.2(%int_32, %ImplicitAs.facet) [concrete = %Int.as.AssignWith.impl.Op.specific_fn.c0dc1a.1]
// CHECK:STDOUT:       %bound_method.917: <bound method> = bound_method %.026, %specific_fn.ac3
// CHECK:STDOUT:       %.974: %Int.as.AssignWith.impl.Op.type.ad718b.1 = specific_constant imports.%Core.Op.e1d, @Int.as.AssignWith.impl.43c(%int_32, %ImplicitAs.facet) [concrete = %Int.as.AssignWith.impl.Op.c18a2a.1]
// CHECK:STDOUT:       %Op.ref: %Int.as.AssignWith.impl.Op.type.ad718b.1 = name_ref Op, %.974 [concrete = %Int.as.AssignWith.impl.Op.c18a2a.1]
// CHECK:STDOUT:       %Int.as.AssignWith.impl.Op.bound: <bound method> = bound_method %.026, %Op.ref
// CHECK:STDOUT:       %Int.as.AssignWith.impl.Op.specific_fn.bc6: <specific function> = specific_function %Op.ref, @Int.as.AssignWith.impl.Op.3(%int_32, %ImplicitAs.facet) [concrete = %Int.as.AssignWith.impl.Op.specific_fn.c0dc1a.2]
// CHECK:STDOUT:       %bound_method.c7a: <bound method> = bound_method %.026, %Int.as.AssignWith.impl.Op.specific_fn.bc6
// CHECK:STDOUT:       %impl.elem0.5f5: %.33a = impl_witness_access %ImplicitAs.impl_witness.d73, element0 [concrete = %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:       %bound_method.5fd: <bound method> = bound_method %int_456.010, %impl.elem0.5f5 [concrete = %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.385]
// CHECK:STDOUT:       %specific_fn.54a: <specific function> = specific_function %impl.elem0.5f5, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete = %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:       %bound_method.1ca: <bound method> = bound_method %int_456.010, %specific_fn.54a [concrete = %bound_method.e51]
// CHECK:STDOUT:       %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i32 = call %bound_method.1ca(%int_456.010) [concrete = %int_456.c03]
// CHECK:STDOUT:       %.ccb0: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = %int_456.c03]
// CHECK:STDOUT:       %.7b4: %i32 = converted %int_456.010, %.ccb0 [concrete = %int_456.c03]
// CHECK:STDOUT:       %Int.as.AssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method.c7a(%.026, %.7b4)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %tuple: %tuple.type = tuple_value (%inst.splice_block.426619.2) [concrete]
// CHECK:STDOUT:   %complete_type.782: <witness> = complete_type_witness %empty_tuple.type [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.e02: init %empty_tuple.type = splice_block %.f32 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
// CHECK:STDOUT:   %Core.import_ref.b28: @Int.as.AssignWith.impl.43c.%Int.as.AssignWith.impl.Op.type.2 (%Int.as.AssignWith.impl.Op.type.fc5cf0.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AssignWith.impl.43c.%Int.as.AssignWith.impl.Op.2 (constants.%Int.as.AssignWith.impl.Op.00da66.1)]
// CHECK:STDOUT:   %AssignWith.impl_witness_table.f64 = impl_witness_table (%Core.import_ref.b28), @Int.as.AssignWith.impl.43c [concrete]
// CHECK:STDOUT:   %Core.Op.e1d: @Int.as.AssignWith.impl.43c.%Int.as.AssignWith.impl.Op.type.1 (%Int.as.AssignWith.impl.Op.type.fc5cf0.2) = import_ref Core//prelude/types/int, Op, loaded [symbolic = @Int.as.AssignWith.impl.43c.%Int.as.AssignWith.impl.Op.1 (constants.%Int.as.AssignWith.impl.Op.00da66.2)]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %T.patt.loc8_16.1: %pattern_type.9a587c.1 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc8_16.2 (constants.%T.patt.3a0592.1)]
// CHECK:STDOUT:     %t.param_patt.loc8_29.1: @F.%pattern_type (%pattern_type.51d1c4.1) = ref_param_pattern [template = %t.param_patt.loc8_29.2 (constants.%t.param_patt.d4a)]
// CHECK:STDOUT:     %t.patt.loc8_29.1: @F.%pattern_type (%pattern_type.51d1c4.1) = wrapper_binding_pattern t, %t.param_patt.loc8_29.1 [template = %t.patt.loc8_29.2 (constants.%t.patt.e90)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc8_18.1: type = splice_block %.loc8_18.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc8_18.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc8_16.2: type = symbolic_binding T, 0, template [template = %T.loc8_16.1 (constants.%T.67db0b.1)]
// CHECK:STDOUT:     %t.param: ref @F.%T.loc8_16.1 (%T.67db0b.1) = ref_param call_param0
// CHECK:STDOUT:     %T.ref: type = name_ref T, %T.loc8_16.2 [template = %T.loc8_16.1 (constants.%T.67db0b.1)]
// CHECK:STDOUT:     %t: ref @F.%T.loc8_16.1 (%T.67db0b.1) = wrapper_binding t, %t.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @F(%T.loc8_16.2: type) {
// CHECK:STDOUT:   %T.patt.loc8_16.2: %pattern_type.9a587c.1 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc8_16.2 (constants.%T.patt.3a0592.1)]
// CHECK:STDOUT:   %T.loc8_16.1: type = symbolic_binding T, 0, template [template = %T.loc8_16.1 (constants.%T.67db0b.1)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %T.loc8_16.1 [template = %pattern_type (constants.%pattern_type.51d1c4.1)]
// CHECK:STDOUT:   %t.param_patt.loc8_29.2: @F.%pattern_type (%pattern_type.51d1c4.1) = ref_param_pattern [template = %t.param_patt.loc8_29.2 (constants.%t.param_patt.d4a)]
// CHECK:STDOUT:   %t.patt.loc8_29.2: @F.%pattern_type (%pattern_type.51d1c4.1) = wrapper_binding_pattern t, %t.param_patt.loc8_29.2 [template = %t.patt.loc8_29.2 (constants.%t.patt.e90)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc8: <witness> = require_complete_type %T.loc8_16.1 [template = %require_complete.loc8 (constants.%require_complete.944)]
// CHECK:STDOUT:   %.loc9_4.3: <instruction> = access_member_action %t.ref, x [template]
// CHECK:STDOUT:   %.loc9_4.4: type = type_of_inst %.loc9_4.3 [template = %.loc9_4.4 (constants.%.939)]
// CHECK:STDOUT:   %.loc9_4.5: @F.%.loc9_4.4 (%.939) = splice_inst %.loc9_4.3 [template = %.loc9_4.5 (constants.%.fa5)]
// CHECK:STDOUT:   %.loc9_7.5: %tuple.type = assign_action %.loc9_4.2, %int_456 [template]
// CHECK:STDOUT:   %tuple.elem0: <instruction> = tuple_access %.loc9_7.5, element0 [template]
// CHECK:STDOUT:   %.loc9_7.6: type = type_of_inst %tuple.elem0 [template = %.loc9_7.6 (constants.%.1db)]
// CHECK:STDOUT:   %.loc9_7.7: @F.%.loc9_7.6 (%.1db) = splice_inst %tuple.elem0 [template = %.loc9_7.7 (constants.%.f42)]
// CHECK:STDOUT:   %require_complete.loc9: <witness> = require_complete_type %.loc9_7.6 [template = %require_complete.loc9 (constants.%require_complete.2fe)]
// CHECK:STDOUT:   %.loc9_7.8: <instruction> = convert_to_category_action %.loc9_7.2, element9 [template]
// CHECK:STDOUT:   %.loc9_7.9: @F.%.loc9_7.6 (%.1db) = splice_inst %.loc9_7.8 [template = %.loc9_7.9 (constants.%.9b7)]
// CHECK:STDOUT:   %.loc9_7.10: <instruction> = destroy_temporaries_action (%.loc9_7.8, %.loc9_4.3), invalid [template]
// CHECK:STDOUT:   %.loc9_7.11: %empty_tuple.type = splice_inst %.loc9_7.10 [template = %.loc9_7.11 (constants.%.4f0)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%t.param: ref @F.%T.loc8_16.1 (%T.67db0b.1)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %t.ref: ref @F.%T.loc8_16.1 (%T.67db0b.1) = name_ref t, %t
// CHECK:STDOUT:     %.loc9_4.1: type = type_of_inst %.loc9_4.3 [template = %.loc9_4.4 (constants.%.939)]
// CHECK:STDOUT:     %.loc9_4.2: @F.%.loc9_4.4 (%.939) = splice_inst %.loc9_4.3 [template = %.loc9_4.5 (constants.%.fa5)]
// CHECK:STDOUT:     %int_456: Core.IntLiteral = int_value 456 [concrete = constants.%int_456.010]
// CHECK:STDOUT:     %.loc9_7.1: type = type_of_inst %tuple.elem0 [template = %.loc9_7.6 (constants.%.1db)]
// CHECK:STDOUT:     %.loc9_7.2: @F.%.loc9_7.6 (%.1db) = splice_inst %tuple.elem0 [template = %.loc9_7.7 (constants.%.f42)]
// CHECK:STDOUT:     %.loc9_7.3: @F.%.loc9_7.6 (%.1db) = splice_inst %.loc9_7.8 [template = %.loc9_7.9 (constants.%.9b7)]
// CHECK:STDOUT:     %.loc9_7.4: %empty_tuple.type = splice_inst %.loc9_7.10 [template = %.loc9_7.11 (constants.%.4f0)]
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%T.67db0b.1) {
// CHECK:STDOUT:   %T.patt.loc8_16.2 => constants.%T.patt.3a0592.1
// CHECK:STDOUT:   %T.loc8_16.1 => constants.%T.67db0b.1
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.51d1c4.1
// CHECK:STDOUT:   %t.param_patt.loc8_29.2 => constants.%t.param_patt.d4a
// CHECK:STDOUT:   %t.patt.loc8_29.2 => constants.%t.patt.e90
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%C) {
// CHECK:STDOUT:   %T.patt.loc8_16.2 => constants.%T.patt.3a0592.1
// CHECK:STDOUT:   %T.loc8_16.1 => constants.%C
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.98b
// CHECK:STDOUT:   %t.param_patt.loc8_29.2 => constants.%t.param_patt.df1
// CHECK:STDOUT:   %t.patt.loc8_29.2 => constants.%t.patt.e50
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc8 => constants.%complete_type.c49
// CHECK:STDOUT:   %.loc9_4.3 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc9_4.4 => constants.%i32
// CHECK:STDOUT:   %.loc9_4.5 => <not constant>
// CHECK:STDOUT:   %.loc9_7.5 => constants.%tuple
// CHECK:STDOUT:   %tuple.elem0 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc9_7.6 => constants.%empty_tuple.type
// CHECK:STDOUT:   %.loc9_7.7 => <not constant>
// CHECK:STDOUT:   %require_complete.loc9 => constants.%complete_type.782
// CHECK:STDOUT:   %.loc9_7.8 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc9_7.9 => <not constant>
// CHECK:STDOUT:   %.loc9_7.10 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc9_7.11 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
