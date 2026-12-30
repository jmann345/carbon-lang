// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// TODO: Add ranges and switch to "--dump-sem-ir-ranges=only".
// EXTRA-ARGS: --dump-sem-ir-ranges=if-present
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/generic/template/unimplemented.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/generic/template/unimplemented.carbon

// --- deref_dependent_member.carbon

library "[[@TEST_NAME]]";

// A dereference of a template-dependent expression is checked when the
// template is instantiated.
fn F[template T: type](x: T) {
  *x.n;
}

// --- fail_deref_dependent_member_non_pointer.carbon

library "[[@TEST_NAME]]";

class C {
  var n: i32;
}

fn F[template T: type](x: T) {
  // CHECK:STDERR:        ╭─┤ fail_deref_dependent_member_non_pointer.carbon:[[@LINE+11]]:3
  // CHECK:STDERR: ->     │   *x.n;
  // CHECK:STDERR:        ·   ┳
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot dereference operand of non-pointer type `i32`
  // CHECK:STDERR:        ·      ┃        [DerefOfNonPointer]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │   F(c);
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ in monomorphization of `F(C)` here [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  *x.n;
}

fn G(c: C) {
  F(c);
}

// --- deref_dependent_value.carbon

library "[[@TEST_NAME]]";

class C {
  var n: i32;
}

// `c.n` uses the value of a template parameter, so a dereference of it is
// checked when the template is instantiated (proposal 2200, "Use of dependent
// value is dependent").
fn F(template c: C) {
  *c.n;
}

// CHECK:STDOUT: --- deref_dependent_member.carbon = $deref_dependent_member
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.e68: type = pattern_type %T [template]
// CHECK:STDOUT:   %x.param_patt: %pattern_type.e68 = value_param_pattern [template]
// CHECK:STDOUT:   %x.patt: %pattern_type.e68 = wrapper_binding_pattern x, %x.param_patt [template]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.4b7: <witness> = require_complete_type %T [template]
// CHECK:STDOUT:   %.237: type = type_of_inst @F.%n [template]
// CHECK:STDOUT:   %.f96: %.237 = splice_inst @F.%n [template]
// CHECK:STDOUT:   %.6c8: type = type_of_inst @F.%.loc7_3.5 [template]
// CHECK:STDOUT:   %.5d5: %.6c8 = splice_inst @F.%.loc7_3.5 [template]
// CHECK:STDOUT:   %require_complete.695: <witness> = require_complete_type %.6c8 [template]
// CHECK:STDOUT:   %.b0f: %.6c8 = splice_inst @F.%.loc7_3.8 [template]
// CHECK:STDOUT:   %.986: %empty_tuple.type = splice_inst @F.%.loc7_3.10 [template]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   package: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .Core = imports.%Core
// CHECK:STDOUT:     .F = %F.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import = import Core
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %T.patt.loc6_16.1: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc6_16.2 (constants.%T.patt)]
// CHECK:STDOUT:     %x.param_patt.loc6_25.1: @F.%pattern_type (%pattern_type.e68) = value_param_pattern [template = %x.param_patt.loc6_25.2 (constants.%x.param_patt)]
// CHECK:STDOUT:     %x.patt.loc6_25.1: @F.%pattern_type (%pattern_type.e68) = wrapper_binding_pattern x, %x.param_patt.loc6_25.1 [template = %x.patt.loc6_25.2 (constants.%x.patt)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc6_18.1: type = splice_block %.loc6_18.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc6_18.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc6_16.2: type = symbolic_binding T, 0, template [template = %T.loc6_16.1 (constants.%T)]
// CHECK:STDOUT:     %x.param: @F.%T.loc6_16.1 (%T) = value_param call_param0
// CHECK:STDOUT:     %T.ref: type = name_ref T, %T.loc6_16.2 [template = %T.loc6_16.1 (constants.%T)]
// CHECK:STDOUT:     %x: @F.%T.loc6_16.1 (%T) = wrapper_binding x, %x.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @F(%T.loc6_16.2: type) {
// CHECK:STDOUT:   %T.patt.loc6_16.2: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc6_16.2 (constants.%T.patt)]
// CHECK:STDOUT:   %T.loc6_16.1: type = symbolic_binding T, 0, template [template = %T.loc6_16.1 (constants.%T)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %T.loc6_16.1 [template = %pattern_type (constants.%pattern_type.e68)]
// CHECK:STDOUT:   %x.param_patt.loc6_25.2: @F.%pattern_type (%pattern_type.e68) = value_param_pattern [template = %x.param_patt.loc6_25.2 (constants.%x.param_patt)]
// CHECK:STDOUT:   %x.patt.loc6_25.2: @F.%pattern_type (%pattern_type.e68) = wrapper_binding_pattern x, %x.param_patt.loc6_25.2 [template = %x.patt.loc6_25.2 (constants.%x.patt)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc6: <witness> = require_complete_type %T.loc6_16.1 [template = %require_complete.loc6 (constants.%require_complete.4b7)]
// CHECK:STDOUT:   %n: <instruction> = access_member_action %x.ref, n [template]
// CHECK:STDOUT:   %.loc7_5.3: type = type_of_inst %n [template = %.loc7_5.3 (constants.%.237)]
// CHECK:STDOUT:   %.loc7_5.4: @F.%.loc7_5.3 (%.237) = splice_inst %n [template = %.loc7_5.4 (constants.%.f96)]
// CHECK:STDOUT:   %.loc7_3.5: <instruction> = pointer_dereference_action %.loc7_5.2, false [template]
// CHECK:STDOUT:   %.loc7_3.6: type = type_of_inst %.loc7_3.5 [template = %.loc7_3.6 (constants.%.6c8)]
// CHECK:STDOUT:   %.loc7_3.7: @F.%.loc7_3.6 (%.6c8) = splice_inst %.loc7_3.5 [template = %.loc7_3.7 (constants.%.5d5)]
// CHECK:STDOUT:   %require_complete.loc7: <witness> = require_complete_type %.loc7_3.6 [template = %require_complete.loc7 (constants.%require_complete.695)]
// CHECK:STDOUT:   %.loc7_3.8: <instruction> = convert_to_category_action %.loc7_3.2, discarded [template]
// CHECK:STDOUT:   %.loc7_3.9: @F.%.loc7_3.6 (%.6c8) = splice_inst %.loc7_3.8 [template = %.loc7_3.9 (constants.%.b0f)]
// CHECK:STDOUT:   %.loc7_3.10: <instruction> = destroy_temporaries_action (%.loc7_3.8, %.loc7_3.5, %n), invalid [template]
// CHECK:STDOUT:   %.loc7_3.11: %empty_tuple.type = splice_inst %.loc7_3.10 [template = %.loc7_3.11 (constants.%.986)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: @F.%T.loc6_16.1 (%T)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %x.ref: @F.%T.loc6_16.1 (%T) = name_ref x, %x
// CHECK:STDOUT:     %.loc7_5.1: type = type_of_inst %n [template = %.loc7_5.3 (constants.%.237)]
// CHECK:STDOUT:     %.loc7_5.2: @F.%.loc7_5.3 (%.237) = splice_inst %n [template = %.loc7_5.4 (constants.%.f96)]
// CHECK:STDOUT:     %.loc7_3.1: type = type_of_inst %.loc7_3.5 [template = %.loc7_3.6 (constants.%.6c8)]
// CHECK:STDOUT:     %.loc7_3.2: @F.%.loc7_3.6 (%.6c8) = splice_inst %.loc7_3.5 [template = %.loc7_3.7 (constants.%.5d5)]
// CHECK:STDOUT:     %.loc7_3.3: @F.%.loc7_3.6 (%.6c8) = splice_inst %.loc7_3.8 [template = %.loc7_3.9 (constants.%.b0f)]
// CHECK:STDOUT:     %.loc7_3.4: %empty_tuple.type = splice_inst %.loc7_3.10 [template = %.loc7_3.11 (constants.%.986)]
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%T) {
// CHECK:STDOUT:   %T.patt.loc6_16.2 => constants.%T.patt
// CHECK:STDOUT:   %T.loc6_16.1 => constants.%T
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.e68
// CHECK:STDOUT:   %x.param_patt.loc6_25.2 => constants.%x.param_patt
// CHECK:STDOUT:   %x.patt.loc6_25.2 => constants.%x.patt
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- fail_deref_dependent_member_non_pointer.carbon = $fail_deref_dependent_member_non_pointer
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %C.elem: type = unbound_element_type %C, %i32 [concrete]
// CHECK:STDOUT:   %struct_type.n: type = struct_type {.n: %i32} [concrete]
// CHECK:STDOUT:   %complete_type.31e: <witness> = complete_type_witness %struct_type.n [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.f66: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.e68: type = pattern_type %T.d9f [template]
// CHECK:STDOUT:   %x.param_patt.488: %pattern_type.e68 = value_param_pattern [template]
// CHECK:STDOUT:   %x.patt.c5e: %pattern_type.e68 = wrapper_binding_pattern x, %x.param_patt.488 [template]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.4b7: <witness> = require_complete_type %T.d9f [template]
// CHECK:STDOUT:   %.237: type = type_of_inst @F.%n [template]
// CHECK:STDOUT:   %.f96: %.237 = splice_inst @F.%n [template]
// CHECK:STDOUT:   %.6c8: type = type_of_inst @F.%.loc20_3.5 [template]
// CHECK:STDOUT:   %.5d5: %.6c8 = splice_inst @F.%.loc20_3.5 [template]
// CHECK:STDOUT:   %require_complete.695: <witness> = require_complete_type %.6c8 [template]
// CHECK:STDOUT:   %.b0f: %.6c8 = splice_inst @F.%.loc20_3.8 [template]
// CHECK:STDOUT:   %.986: %empty_tuple.type = splice_inst @F.%.loc20_3.10 [template]
// CHECK:STDOUT:   %pattern_type.98b: type = pattern_type %C [concrete]
// CHECK:STDOUT:   %c.param_patt: %pattern_type.98b = value_param_pattern [concrete]
// CHECK:STDOUT:   %c.patt: %pattern_type.98b = wrapper_binding_pattern c, %c.param_patt [concrete]
// CHECK:STDOUT:   %G.type: type = fn_type @G [concrete]
// CHECK:STDOUT:   %G: %G.type = struct_value () [concrete]
// CHECK:STDOUT:   %x.param_patt.0f9: %pattern_type.98b = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.953: %pattern_type.98b = wrapper_binding_pattern x, %x.param_patt.0f9 [concrete]
// CHECK:STDOUT:   %F.specific_fn: <specific function> = specific_function %F, @F(%C) [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.554: %i32 = splice_block %.14e {
// CHECK:STDOUT:       %.a37: %C = specific_inst @F.%x.ref, @F(%C)
// CHECK:STDOUT:       %n.ref: %C.elem = name_ref n, @C.%field_decl [concrete = @C.%field_decl]
// CHECK:STDOUT:       %.d8d: ref %i32 = class_element_access %.a37, element0
// CHECK:STDOUT:       %.14e: %i32 = acquire_value %.d8d
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.deref: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.7e5: ref <error> = deref %.554
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   package: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .Core = imports.%Core
// CHECK:STDOUT:     .C = %C.decl
// CHECK:STDOUT:     .F = %F.decl
// CHECK:STDOUT:     .G = %G.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import = import Core
// CHECK:STDOUT:   %C.decl: type = class_decl @C [concrete = constants.%C] {} {}
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %T.patt.loc8_16.1: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc8_16.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:     %x.param_patt.loc8_25.1: @F.%pattern_type (%pattern_type.e68) = value_param_pattern [template = %x.param_patt.loc8_25.2 (constants.%x.param_patt.488)]
// CHECK:STDOUT:     %x.patt.loc8_25.1: @F.%pattern_type (%pattern_type.e68) = wrapper_binding_pattern x, %x.param_patt.loc8_25.1 [template = %x.patt.loc8_25.2 (constants.%x.patt.c5e)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc8_18.1: type = splice_block %.loc8_18.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc8_18.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc8_16.2: type = symbolic_binding T, 0, template [template = %T.loc8_16.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %x.param: @F.%T.loc8_16.1 (%T.d9f) = value_param call_param0
// CHECK:STDOUT:     %T.ref: type = name_ref T, %T.loc8_16.2 [template = %T.loc8_16.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %x: @F.%T.loc8_16.1 (%T.d9f) = wrapper_binding x, %x.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %G.decl: %G.type = fn_decl @G [concrete = constants.%G] {
// CHECK:STDOUT:     %c.param_patt: %pattern_type.98b = value_param_pattern [concrete = constants.%c.param_patt]
// CHECK:STDOUT:     %c.patt: %pattern_type.98b = wrapper_binding_pattern c, %c.param_patt [concrete = constants.%c.patt]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %c.param: %C = value_param call_param0
// CHECK:STDOUT:     %C.ref: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:     %c: %C = wrapper_binding c, %c.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @C {
// CHECK:STDOUT:   %field_decl: %C.elem = field_decl n, element0, %i32 [concrete] in {
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%struct_type.n [concrete = constants.%complete_type.31e]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%C
// CHECK:STDOUT:   .n = %field_decl
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @F(%T.loc8_16.2: type) {
// CHECK:STDOUT:   %T.patt.loc8_16.2: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc8_16.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:   %T.loc8_16.1: type = symbolic_binding T, 0, template [template = %T.loc8_16.1 (constants.%T.d9f)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %T.loc8_16.1 [template = %pattern_type (constants.%pattern_type.e68)]
// CHECK:STDOUT:   %x.param_patt.loc8_25.2: @F.%pattern_type (%pattern_type.e68) = value_param_pattern [template = %x.param_patt.loc8_25.2 (constants.%x.param_patt.488)]
// CHECK:STDOUT:   %x.patt.loc8_25.2: @F.%pattern_type (%pattern_type.e68) = wrapper_binding_pattern x, %x.param_patt.loc8_25.2 [template = %x.patt.loc8_25.2 (constants.%x.patt.c5e)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc8: <witness> = require_complete_type %T.loc8_16.1 [template = %require_complete.loc8 (constants.%require_complete.4b7)]
// CHECK:STDOUT:   %n: <instruction> = access_member_action %x.ref, n [template]
// CHECK:STDOUT:   %.loc20_5.3: type = type_of_inst %n [template = %.loc20_5.3 (constants.%.237)]
// CHECK:STDOUT:   %.loc20_5.4: @F.%.loc20_5.3 (%.237) = splice_inst %n [template = %.loc20_5.4 (constants.%.f96)]
// CHECK:STDOUT:   %.loc20_3.5: <instruction> = pointer_dereference_action %.loc20_5.2, false [template]
// CHECK:STDOUT:   %.loc20_3.6: type = type_of_inst %.loc20_3.5 [template = %.loc20_3.6 (constants.%.6c8)]
// CHECK:STDOUT:   %.loc20_3.7: @F.%.loc20_3.6 (%.6c8) = splice_inst %.loc20_3.5 [template = %.loc20_3.7 (constants.%.5d5)]
// CHECK:STDOUT:   %require_complete.loc20: <witness> = require_complete_type %.loc20_3.6 [template = %require_complete.loc20 (constants.%require_complete.695)]
// CHECK:STDOUT:   %.loc20_3.8: <instruction> = convert_to_category_action %.loc20_3.2, discarded [template]
// CHECK:STDOUT:   %.loc20_3.9: @F.%.loc20_3.6 (%.6c8) = splice_inst %.loc20_3.8 [template = %.loc20_3.9 (constants.%.b0f)]
// CHECK:STDOUT:   %.loc20_3.10: <instruction> = destroy_temporaries_action (%.loc20_3.8, %.loc20_3.5, %n), invalid [template]
// CHECK:STDOUT:   %.loc20_3.11: %empty_tuple.type = splice_inst %.loc20_3.10 [template = %.loc20_3.11 (constants.%.986)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: @F.%T.loc8_16.1 (%T.d9f)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %x.ref: @F.%T.loc8_16.1 (%T.d9f) = name_ref x, %x
// CHECK:STDOUT:     %.loc20_5.1: type = type_of_inst %n [template = %.loc20_5.3 (constants.%.237)]
// CHECK:STDOUT:     %.loc20_5.2: @F.%.loc20_5.3 (%.237) = splice_inst %n [template = %.loc20_5.4 (constants.%.f96)]
// CHECK:STDOUT:     %.loc20_3.1: type = type_of_inst %.loc20_3.5 [template = %.loc20_3.6 (constants.%.6c8)]
// CHECK:STDOUT:     %.loc20_3.2: @F.%.loc20_3.6 (%.6c8) = splice_inst %.loc20_3.5 [template = %.loc20_3.7 (constants.%.5d5)]
// CHECK:STDOUT:     %.loc20_3.3: @F.%.loc20_3.6 (%.6c8) = splice_inst %.loc20_3.8 [template = %.loc20_3.9 (constants.%.b0f)]
// CHECK:STDOUT:     %.loc20_3.4: %empty_tuple.type = splice_inst %.loc20_3.10 [template = %.loc20_3.11 (constants.%.986)]
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @G(%c.param: %C) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %F.ref: %F.type = name_ref F, file.%F.decl [concrete = constants.%F]
// CHECK:STDOUT:   %c.ref: %C = name_ref c, %c
// CHECK:STDOUT:   %F.specific_fn: <specific function> = specific_function %F.ref, @F(constants.%C) [concrete = constants.%F.specific_fn]
// CHECK:STDOUT:   %F.call: init %empty_tuple.type = call %F.specific_fn(%c.ref)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc24(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%T.d9f) {
// CHECK:STDOUT:   %T.patt.loc8_16.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc8_16.1 => constants.%T.d9f
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.e68
// CHECK:STDOUT:   %x.param_patt.loc8_25.2 => constants.%x.param_patt.488
// CHECK:STDOUT:   %x.patt.loc8_25.2 => constants.%x.patt.c5e
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%C) {
// CHECK:STDOUT:   %T.patt.loc8_16.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc8_16.1 => constants.%C
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.98b
// CHECK:STDOUT:   %x.param_patt.loc8_25.2 => constants.%x.param_patt.0f9
// CHECK:STDOUT:   %x.patt.loc8_25.2 => constants.%x.patt.953
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc8 => constants.%complete_type.31e
// CHECK:STDOUT:   %n => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc20_5.3 => constants.%i32
// CHECK:STDOUT:   %.loc20_5.4 => <not constant>
// CHECK:STDOUT:   %.loc20_3.5 => constants.%inst.deref
// CHECK:STDOUT:   %.loc20_3.6 => <error>
// CHECK:STDOUT:   %.loc20_3.7 => <error>
// CHECK:STDOUT:   %require_complete.loc20 => <error>
// CHECK:STDOUT:   %.loc20_3.8 => <error>
// CHECK:STDOUT:   %.loc20_3.9 => <error>
// CHECK:STDOUT:   %.loc20_3.10 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc20_3.11 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- deref_dependent_value.carbon = $deref_dependent_value
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %C.elem: type = unbound_element_type %C, %i32 [concrete]
// CHECK:STDOUT:   %struct_type.n: type = struct_type {.n: %i32} [concrete]
// CHECK:STDOUT:   %complete_type.31e: <witness> = complete_type_witness %struct_type.n [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.98b: type = pattern_type %C [concrete]
// CHECK:STDOUT:   %c.patt: %pattern_type.98b = symbolic_binding_pattern c, 0, template [template]
// CHECK:STDOUT:   %c: %C = symbolic_binding c, 0, template [template]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %.237: type = type_of_inst @F.%n [template]
// CHECK:STDOUT:   %.f96: %.237 = splice_inst @F.%n [template]
// CHECK:STDOUT:   %.6c8: type = type_of_inst @F.%.loc12_3.5 [template]
// CHECK:STDOUT:   %.5d5: %.6c8 = splice_inst @F.%.loc12_3.5 [template]
// CHECK:STDOUT:   %require_complete.695: <witness> = require_complete_type %.6c8 [template]
// CHECK:STDOUT:   %.b0f: %.6c8 = splice_inst @F.%.loc12_3.8 [template]
// CHECK:STDOUT:   %.986: %empty_tuple.type = splice_inst @F.%.loc12_3.10 [template]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   package: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .Core = imports.%Core
// CHECK:STDOUT:     .C = %C.decl
// CHECK:STDOUT:     .F = %F.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import = import Core
// CHECK:STDOUT:   %C.decl: type = class_decl @C [concrete = constants.%C] {} {}
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %c.patt.loc11_16.1: %pattern_type.98b = symbolic_binding_pattern c, 0, template [template = %c.patt.loc11_16.2 (constants.%c.patt)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc11: type = splice_block %C.ref [concrete = constants.%C] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %C.ref: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %c.loc11_16.2: %C = symbolic_binding c, 0, template [template = %c.loc11_16.1 (constants.%c)]
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @C {
// CHECK:STDOUT:   %field_decl: %C.elem = field_decl n, element0, %i32 [concrete] in {
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%struct_type.n [concrete = constants.%complete_type.31e]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%C
// CHECK:STDOUT:   .n = %field_decl
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @F(%c.loc11_16.2: %C) {
// CHECK:STDOUT:   %c.patt.loc11_16.2: %pattern_type.98b = symbolic_binding_pattern c, 0, template [template = %c.patt.loc11_16.2 (constants.%c.patt)]
// CHECK:STDOUT:   %c.loc11_16.1: %C = symbolic_binding c, 0, template [template = %c.loc11_16.1 (constants.%c)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %n: <instruction> = access_member_action %c.ref, n [template]
// CHECK:STDOUT:   %.loc12_5.3: type = type_of_inst %n [template = %.loc12_5.3 (constants.%.237)]
// CHECK:STDOUT:   %.loc12_5.4: @F.%.loc12_5.3 (%.237) = splice_inst %n [template = %.loc12_5.4 (constants.%.f96)]
// CHECK:STDOUT:   %.loc12_3.5: <instruction> = pointer_dereference_action %.loc12_5.2, false [template]
// CHECK:STDOUT:   %.loc12_3.6: type = type_of_inst %.loc12_3.5 [template = %.loc12_3.6 (constants.%.6c8)]
// CHECK:STDOUT:   %.loc12_3.7: @F.%.loc12_3.6 (%.6c8) = splice_inst %.loc12_3.5 [template = %.loc12_3.7 (constants.%.5d5)]
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %.loc12_3.6 [template = %require_complete (constants.%require_complete.695)]
// CHECK:STDOUT:   %.loc12_3.8: <instruction> = convert_to_category_action %.loc12_3.2, discarded [template]
// CHECK:STDOUT:   %.loc12_3.9: @F.%.loc12_3.6 (%.6c8) = splice_inst %.loc12_3.8 [template = %.loc12_3.9 (constants.%.b0f)]
// CHECK:STDOUT:   %.loc12_3.10: <instruction> = destroy_temporaries_action (%.loc12_3.8, %.loc12_3.5, %n), invalid [template]
// CHECK:STDOUT:   %.loc12_3.11: %empty_tuple.type = splice_inst %.loc12_3.10 [template = %.loc12_3.11 (constants.%.986)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn() {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %c.ref: %C = name_ref c, %c.loc11_16.2 [template = %c.loc11_16.1 (constants.%c)]
// CHECK:STDOUT:     %.loc12_5.1: type = type_of_inst %n [template = %.loc12_5.3 (constants.%.237)]
// CHECK:STDOUT:     %.loc12_5.2: @F.%.loc12_5.3 (%.237) = splice_inst %n [template = %.loc12_5.4 (constants.%.f96)]
// CHECK:STDOUT:     %.loc12_3.1: type = type_of_inst %.loc12_3.5 [template = %.loc12_3.6 (constants.%.6c8)]
// CHECK:STDOUT:     %.loc12_3.2: @F.%.loc12_3.6 (%.6c8) = splice_inst %.loc12_3.5 [template = %.loc12_3.7 (constants.%.5d5)]
// CHECK:STDOUT:     %.loc12_3.3: @F.%.loc12_3.6 (%.6c8) = splice_inst %.loc12_3.8 [template = %.loc12_3.9 (constants.%.b0f)]
// CHECK:STDOUT:     %.loc12_3.4: %empty_tuple.type = splice_inst %.loc12_3.10 [template = %.loc12_3.11 (constants.%.986)]
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%c) {
// CHECK:STDOUT:   %c.patt.loc11_16.2 => constants.%c.patt
// CHECK:STDOUT:   %c.loc11_16.1 => constants.%c
// CHECK:STDOUT: }
// CHECK:STDOUT:
