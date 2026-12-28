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
  // CHECK:STDERR:        ╭─┤ fail_assign_const.carbon:[[@LINE+10]]:3
  // CHECK:STDERR: ->     │   t.x = 456;
  // CHECK:STDERR:        ·   ━┳━
  // CHECK:STDERR:        ·    ┗━━┫ error: expression is not assignable [AssignmentToNonAssignable]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │   F(ref c);
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ in monomorphization of `F(const C)` here [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  t.x = 456;
}

fn G() {
  var c: const C = {.x = 123};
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
  // CHECK:STDERR:        ╭─┤ fail_assign_let.carbon:[[@LINE+10]]:3
  // CHECK:STDERR: ->     │   T.x = 0;
  // CHECK:STDERR:        ·   ━┳━
  // CHECK:STDERR:        ·    ┗━━┫ error: expression is not assignable [AssignmentToNonAssignable]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │   F(B);
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ in monomorphization of `F(B)` here [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  T.x = 0;
}

class B {
  let x: i32 = 0;
}

fn G() {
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
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.a4c109.1: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.67db0b.1: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.51d1c4.1: type = pattern_type %T.67db0b.1 [template]
// CHECK:STDOUT:   %t.param_patt.d4a: %pattern_type.51d1c4.1 = ref_param_pattern [template]
// CHECK:STDOUT:   %t.patt.e90: %pattern_type.51d1c4.1 = wrapper_binding_pattern t, %t.param_patt.d4a [template]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.944: <witness> = require_complete_type %T.67db0b.1 [template]
// CHECK:STDOUT:   %.939: type = type_of_inst @F.%x [template]
// CHECK:STDOUT:   %.fa5: %.939 = splice_inst @F.%x [template]
// CHECK:STDOUT:   %int_456.010: Core.IntLiteral = int_value 456 [concrete]
// CHECK:STDOUT:   %.a73: type = type_of_inst @F.%.loc9_7.5 [template]
// CHECK:STDOUT:   %.96e: %.a73 = splice_inst @F.%.loc9_7.5 [template]
// CHECK:STDOUT:   %require_complete.cda: <witness> = require_complete_type %.a73 [template]
// CHECK:STDOUT:   %.eab: %.a73 = splice_inst @F.%.loc9_7.8 [template]
// CHECK:STDOUT:   %.4f0: %empty_tuple.type = splice_inst @F.%.loc9_7.10 [template]
// CHECK:STDOUT:   %pattern_type.98b: type = pattern_type %C [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fc6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0f1(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.998: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fc6 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.485: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.0dc, @Core.IntLiteral.as.ImplicitAs.impl.0f1(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.485) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.035: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.bdd: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.035, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.ce3: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0f1(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c2b: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.ce3 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.c2b, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %t.param_patt.df1: %pattern_type.98b = ref_param_pattern [concrete]
// CHECK:STDOUT:   %t.patt.e50: %pattern_type.98b = wrapper_binding_pattern t, %t.param_patt.df1 [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.026: ref %i32 = splice_block %.532 {
// CHECK:STDOUT:       %.d74: ref %C = specific_inst @F.%t.ref, @F(%C)
// CHECK:STDOUT:       %x.ref: %C.elem = name_ref x, @C.%field_decl [concrete = @C.%field_decl]
// CHECK:STDOUT:       %.532: ref %i32 = class_element_access %.d74, element0
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %AssignWith.type.98c: type = facet_type <@AssignWith, @AssignWith(Core.IntLiteral)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.2af437.2: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.d4bbe0.1)> [symbolic]
// CHECK:STDOUT:   %U.4e4: %ImplicitAs.type.2af437.2 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.e7620d.1: type = fn_type @Int.as.AssignWith.impl.Op.2, @Int.as.AssignWith.impl.cf5(%N, %U.4e4) [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.d996f9.1: %Int.as.AssignWith.impl.Op.type.e7620d.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.e7620d.2: type = fn_type @Int.as.AssignWith.impl.Op.3, @Int.as.AssignWith.impl.cf5(%N, %U.4e4) [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.d996f9.2: %Int.as.AssignWith.impl.Op.type.e7620d.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %AssignWith.impl_witness.d01: <witness> = impl_witness imports.%AssignWith.impl_witness_table.24f, @Int.as.AssignWith.impl.cf5(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %AssignWith.facet.219: %AssignWith.type.98c = facet_value %i32, (%AssignWith.impl_witness.d01) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.00a: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(Core.IntLiteral, %AssignWith.facet.219) [concrete]
// CHECK:STDOUT:   %.fd8: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.00a, %AssignWith.facet.219 [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.3e940a.1: type = fn_type @Int.as.AssignWith.impl.Op.3, @Int.as.AssignWith.impl.cf5(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.65452c.1: %Int.as.AssignWith.impl.Op.type.3e940a.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.3e940a.2: type = fn_type @Int.as.AssignWith.impl.Op.2, @Int.as.AssignWith.impl.cf5(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.65452c.2: %Int.as.AssignWith.impl.Op.type.3e940a.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.specific_fn.c08677.1: <specific function> = specific_function %Int.as.AssignWith.impl.Op.65452c.2, @Int.as.AssignWith.impl.Op.2(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.specific_fn.c08677.2: <specific function> = specific_function %Int.as.AssignWith.impl.Op.65452c.1, @Int.as.AssignWith.impl.Op.3(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.a9d: <bound method> = bound_method %int_456.010, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c2b [concrete]
// CHECK:STDOUT:   %bound_method.d32: <bound method> = bound_method %int_456.010, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_456.c03: %i32 = int_value 456 [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.602: init %empty_tuple.type = splice_block %Int.as.AssignWith.impl.Op.call {
// CHECK:STDOUT:       %impl.elem0.427: %.fd8 = impl_witness_access %AssignWith.impl_witness.d01, element0 [concrete = %Int.as.AssignWith.impl.Op.65452c.2]
// CHECK:STDOUT:       %bound_method.cf9: <bound method> = bound_method %.026, %impl.elem0.427
// CHECK:STDOUT:       %specific_fn.e87: <specific function> = specific_function %impl.elem0.427, @Int.as.AssignWith.impl.Op.2(%int_32, %ImplicitAs.facet) [concrete = %Int.as.AssignWith.impl.Op.specific_fn.c08677.1]
// CHECK:STDOUT:       %bound_method.391: <bound method> = bound_method %.026, %specific_fn.e87
// CHECK:STDOUT:       %.302: %Int.as.AssignWith.impl.Op.type.3e940a.1 = specific_constant imports.%Core.Op.0b4, @Int.as.AssignWith.impl.cf5(%int_32, %ImplicitAs.facet) [concrete = %Int.as.AssignWith.impl.Op.65452c.1]
// CHECK:STDOUT:       %Op.ref: %Int.as.AssignWith.impl.Op.type.3e940a.1 = name_ref Op, %.302 [concrete = %Int.as.AssignWith.impl.Op.65452c.1]
// CHECK:STDOUT:       %Int.as.AssignWith.impl.Op.bound: <bound method> = bound_method %.026, %Op.ref
// CHECK:STDOUT:       %Int.as.AssignWith.impl.Op.specific_fn.3c1: <specific function> = specific_function %Op.ref, @Int.as.AssignWith.impl.Op.3(%int_32, %ImplicitAs.facet) [concrete = %Int.as.AssignWith.impl.Op.specific_fn.c08677.2]
// CHECK:STDOUT:       %bound_method.33a: <bound method> = bound_method %.026, %Int.as.AssignWith.impl.Op.specific_fn.3c1
// CHECK:STDOUT:       %impl.elem0.134: %.bdd = impl_witness_access %ImplicitAs.impl_witness.485, element0 [concrete = %Core.IntLiteral.as.ImplicitAs.impl.Convert.c2b]
// CHECK:STDOUT:       %bound_method.6af: <bound method> = bound_method %int_456.010, %impl.elem0.134 [concrete = %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.a9d]
// CHECK:STDOUT:       %specific_fn.7a5: <specific function> = specific_function %impl.elem0.134, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete = %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:       %bound_method.be5: <bound method> = bound_method %int_456.010, %specific_fn.7a5 [concrete = %bound_method.d32]
// CHECK:STDOUT:       %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i32 = call %bound_method.be5(%int_456.010) [concrete = %int_456.c03]
// CHECK:STDOUT:       %.972: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = %int_456.c03]
// CHECK:STDOUT:       %.72c: %i32 = converted %int_456.010, %.972 [concrete = %int_456.c03]
// CHECK:STDOUT:       %Int.as.AssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method.33a(%.026, %.72c)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %complete_type.782: <witness> = complete_type_witness %empty_tuple.type [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.f4c: init %empty_tuple.type = splice_block %.602 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.c31: @Core.IntLiteral.as.ImplicitAs.impl.0f1.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fc6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0f1.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.998)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.0dc = impl_witness_table (%Core.import_ref.c31), @Core.IntLiteral.as.ImplicitAs.impl.0f1 [concrete]
// CHECK:STDOUT:   %Core.import_ref.7c4: @Int.as.AssignWith.impl.cf5.%Int.as.AssignWith.impl.Op.type.2 (%Int.as.AssignWith.impl.Op.type.e7620d.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AssignWith.impl.cf5.%Int.as.AssignWith.impl.Op.2 (constants.%Int.as.AssignWith.impl.Op.d996f9.1)]
// CHECK:STDOUT:   %AssignWith.impl_witness_table.24f = impl_witness_table (%Core.import_ref.7c4), @Int.as.AssignWith.impl.cf5 [concrete]
// CHECK:STDOUT:   %Core.Op.0b4: @Int.as.AssignWith.impl.cf5.%Int.as.AssignWith.impl.Op.type.1 (%Int.as.AssignWith.impl.Op.type.e7620d.2) = import_ref Core//prelude/types/int, Op, loaded [symbolic = @Int.as.AssignWith.impl.cf5.%Int.as.AssignWith.impl.Op.1 (constants.%Int.as.AssignWith.impl.Op.d996f9.2)]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %T.patt.loc8_16.1: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc8_16.2 (constants.%T.patt.a4c109.1)]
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
// CHECK:STDOUT:   %T.patt.loc8_16.2: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc8_16.2 (constants.%T.patt.a4c109.1)]
// CHECK:STDOUT:   %T.loc8_16.1: type = symbolic_binding T, 0, template [template = %T.loc8_16.1 (constants.%T.67db0b.1)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %T.loc8_16.1 [template = %pattern_type (constants.%pattern_type.51d1c4.1)]
// CHECK:STDOUT:   %t.param_patt.loc8_29.2: @F.%pattern_type (%pattern_type.51d1c4.1) = ref_param_pattern [template = %t.param_patt.loc8_29.2 (constants.%t.param_patt.d4a)]
// CHECK:STDOUT:   %t.patt.loc8_29.2: @F.%pattern_type (%pattern_type.51d1c4.1) = wrapper_binding_pattern t, %t.param_patt.loc8_29.2 [template = %t.patt.loc8_29.2 (constants.%t.patt.e90)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc8: <witness> = require_complete_type %T.loc8_16.1 [template = %require_complete.loc8 (constants.%require_complete.944)]
// CHECK:STDOUT:   %x: <instruction> = access_member_action %t.ref, x [template]
// CHECK:STDOUT:   %.loc9_4.3: type = type_of_inst %x [template = %.loc9_4.3 (constants.%.939)]
// CHECK:STDOUT:   %.loc9_4.4: @F.%.loc9_4.3 (%.939) = splice_inst %x [template = %.loc9_4.4 (constants.%.fa5)]
// CHECK:STDOUT:   %.loc9_7.5: <instruction> = assign_action %.loc9_4.2, %int_456 [template]
// CHECK:STDOUT:   %.loc9_7.6: type = type_of_inst %.loc9_7.5 [template = %.loc9_7.6 (constants.%.a73)]
// CHECK:STDOUT:   %.loc9_7.7: @F.%.loc9_7.6 (%.a73) = splice_inst %.loc9_7.5 [template = %.loc9_7.7 (constants.%.96e)]
// CHECK:STDOUT:   %require_complete.loc9: <witness> = require_complete_type %.loc9_7.6 [template = %require_complete.loc9 (constants.%require_complete.cda)]
// CHECK:STDOUT:   %.loc9_7.8: <instruction> = convert_to_category_action %.loc9_7.2, discarded [template]
// CHECK:STDOUT:   %.loc9_7.9: @F.%.loc9_7.6 (%.a73) = splice_inst %.loc9_7.8 [template = %.loc9_7.9 (constants.%.eab)]
// CHECK:STDOUT:   %.loc9_7.10: <instruction> = destroy_temporaries_action (%.loc9_7.8, %x), invalid [template]
// CHECK:STDOUT:   %.loc9_7.11: %empty_tuple.type = splice_inst %.loc9_7.10 [template = %.loc9_7.11 (constants.%.4f0)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%t.param: ref @F.%T.loc8_16.1 (%T.67db0b.1)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %t.ref: ref @F.%T.loc8_16.1 (%T.67db0b.1) = name_ref t, %t
// CHECK:STDOUT:     %.loc9_4.1: type = type_of_inst %x [template = %.loc9_4.3 (constants.%.939)]
// CHECK:STDOUT:     %.loc9_4.2: @F.%.loc9_4.3 (%.939) = splice_inst %x [template = %.loc9_4.4 (constants.%.fa5)]
// CHECK:STDOUT:     %int_456: Core.IntLiteral = int_value 456 [concrete = constants.%int_456.010]
// CHECK:STDOUT:     %.loc9_7.1: type = type_of_inst %.loc9_7.5 [template = %.loc9_7.6 (constants.%.a73)]
// CHECK:STDOUT:     %.loc9_7.2: @F.%.loc9_7.6 (%.a73) = splice_inst %.loc9_7.5 [template = %.loc9_7.7 (constants.%.96e)]
// CHECK:STDOUT:     %.loc9_7.3: @F.%.loc9_7.6 (%.a73) = splice_inst %.loc9_7.8 [template = %.loc9_7.9 (constants.%.eab)]
// CHECK:STDOUT:     %.loc9_7.4: %empty_tuple.type = splice_inst %.loc9_7.10 [template = %.loc9_7.11 (constants.%.4f0)]
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%T.67db0b.1) {
// CHECK:STDOUT:   %T.patt.loc8_16.2 => constants.%T.patt.a4c109.1
// CHECK:STDOUT:   %T.loc8_16.1 => constants.%T.67db0b.1
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.51d1c4.1
// CHECK:STDOUT:   %t.param_patt.loc8_29.2 => constants.%t.param_patt.d4a
// CHECK:STDOUT:   %t.patt.loc8_29.2 => constants.%t.patt.e90
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%C) {
// CHECK:STDOUT:   %T.patt.loc8_16.2 => constants.%T.patt.a4c109.1
// CHECK:STDOUT:   %T.loc8_16.1 => constants.%C
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.98b
// CHECK:STDOUT:   %t.param_patt.loc8_29.2 => constants.%t.param_patt.df1
// CHECK:STDOUT:   %t.patt.loc8_29.2 => constants.%t.patt.e50
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc8 => constants.%complete_type.c49
// CHECK:STDOUT:   %x => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc9_4.3 => constants.%i32
// CHECK:STDOUT:   %.loc9_4.4 => <not constant>
// CHECK:STDOUT:   %.loc9_7.5 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc9_7.6 => constants.%empty_tuple.type
// CHECK:STDOUT:   %.loc9_7.7 => <not constant>
// CHECK:STDOUT:   %require_complete.loc9 => constants.%complete_type.782
// CHECK:STDOUT:   %.loc9_7.8 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc9_7.9 => <not constant>
// CHECK:STDOUT:   %.loc9_7.10 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc9_7.11 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
