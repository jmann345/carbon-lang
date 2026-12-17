// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/generic/template/assign.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/generic/template/assign.carbon

// --- non_dependent_initializer_two_specifics.carbon
library "[[@TEST_NAME]]";

class Copyable {
  var n: i32;
  fn Make() -> Self { return {.n = 7}; }
  impl as Core.Copy {
    fn Op(self) -> Self { return {.n = self.n}; }
  }
}

class HolderA { var c: Copyable; var pad: i32; }
class HolderB { var pad: i32; var c: Copyable; }

// `Make`'s return slot is an instruction of the template's body. Each specific
// passes its own `t.c` there, and the body is not changed.
//@dump-sem-ir-begin
fn SetC[template T: type](ref t: T) {
  t.c = Copyable.Make();
}
//@dump-sem-ir-end

fn Use(ref a: HolderA, ref b: HolderB) {
  SetC(ref a);
  SetC(ref b);
}

// --- fail_right_operand_error_on_instantiation.carbon
library "[[@TEST_NAME]]";

class Copyable {
  var n: i32;
  impl as Core.Copy {
    fn Op(self) -> Self { return {.n = self.n}; }
  }
}

// The failed lookup of `Missing` is the only error; the assignment adds none.
fn F[template T: type](ref dst: T) {
  dst = T.Missing();
}

fn G(ref c: Copyable) {
  // CHECK:STDERR:        ╭─┤ fail_right_operand_error_on_instantiation.carbon:[[@LINE+12]]:3
  // CHECK:STDERR:        │   dst = T.Missing();
  // CHECK:STDERR:        ·         ────┬────
  // CHECK:STDERR:        ·             ╰──┤ member name `Missing` not found in `Copyable`
  // CHECK:STDERR:        ·                │ [MemberNameNotFoundInInstScope]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   F(ref c);
  // CHECK:STDERR:        ·   ┳
  // CHECK:STDERR:        ·   ┗━━┫ error: unable to monomorphize specific `F(Copyable)`
  // CHECK:STDERR:        ·      ┃        [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  F(ref c);
}

// CHECK:STDOUT: --- non_dependent_initializer_two_specifics.carbon = $non_dependent_initializer_two_specifics
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Copyable: type = class_type @Copyable [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Copyable.Make.type: type = fn_type @Copyable.Make [concrete]
// CHECK:STDOUT:   %Copyable.Make: %Copyable.Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %struct_type.n.4d4: type = struct_type {.n: %i32} [concrete]
// CHECK:STDOUT:   %complete_type.31e: <witness> = complete_type_witness %struct_type.n.4d4 [concrete]
// CHECK:STDOUT:   %pattern_type.9a5: type = pattern_type type [concrete]
// CHECK:STDOUT:   %HolderA: type = class_type @HolderA [concrete]
// CHECK:STDOUT:   %HolderA.elem.f28: type = unbound_element_type %HolderA, %Copyable [concrete]
// CHECK:STDOUT:   %struct_type.c.pad.75d: type = struct_type {.c: %Copyable, .pad: %i32} [concrete]
// CHECK:STDOUT:   %complete_type.66a: <witness> = complete_type_witness %struct_type.c.pad.75d [concrete]
// CHECK:STDOUT:   %HolderB: type = class_type @HolderB [concrete]
// CHECK:STDOUT:   %HolderB.elem.1bf: type = unbound_element_type %HolderB, %Copyable [concrete]
// CHECK:STDOUT:   %struct_type.pad.c.485: type = struct_type {.pad: %i32, .c: %Copyable} [concrete]
// CHECK:STDOUT:   %complete_type.298: <witness> = complete_type_witness %struct_type.pad.c.485 [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %T.patt.3a0592.2: %pattern_type.9a5 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.67db0b.2: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.51d1c4.3: type = pattern_type %T.67db0b.2 [template]
// CHECK:STDOUT:   %t.param_patt.d4a: %pattern_type.51d1c4.3 = ref_param_pattern [template]
// CHECK:STDOUT:   %t.patt.e90: %pattern_type.51d1c4.3 = wrapper_binding_pattern t, %t.param_patt.d4a [template]
// CHECK:STDOUT:   %SetC.type: type = fn_type @SetC [concrete]
// CHECK:STDOUT:   %SetC: %SetC.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.944: <witness> = require_complete_type %T.67db0b.2 [template]
// CHECK:STDOUT:   %.872: type = type_of_inst @SetC.%.loc18_4.3 [template]
// CHECK:STDOUT:   %.dcd: %.872 = splice_inst @SetC.%.loc18_4.3 [template]
// CHECK:STDOUT:   %tuple.type.413: type = tuple_type (<instruction>, <instruction>) [concrete]
// CHECK:STDOUT:   %.b4a: %Copyable = splice_inst @SetC.%tuple.elem1 [template]
// CHECK:STDOUT:   %.5aa: type = type_of_inst @SetC.%tuple.elem0 [template]
// CHECK:STDOUT:   %.e0d: %.5aa = splice_inst @SetC.%tuple.elem0 [template]
// CHECK:STDOUT:   %require_complete.13c: <witness> = require_complete_type %.5aa [template]
// CHECK:STDOUT:   %.1a0: %.5aa = splice_inst @SetC.%.loc18_7.10 [template]
// CHECK:STDOUT:   %.bfa: %empty_tuple.type = splice_inst @SetC.%.loc18_7.12 [template]
// CHECK:STDOUT:   %pattern_type.8cd: type = pattern_type %HolderA [concrete]
// CHECK:STDOUT:   %pattern_type.092: type = pattern_type %HolderB [concrete]
// CHECK:STDOUT:   %t.param_patt.116: %pattern_type.8cd = ref_param_pattern [concrete]
// CHECK:STDOUT:   %t.patt.1d6: %pattern_type.8cd = wrapper_binding_pattern t, %t.param_patt.116 [concrete]
// CHECK:STDOUT:   %t.param_patt.f9b: %pattern_type.092 = ref_param_pattern [concrete]
// CHECK:STDOUT:   %t.patt.722: %pattern_type.092 = wrapper_binding_pattern t, %t.param_patt.f9b [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.328: ref %Copyable = splice_block %.f7d8 {
// CHECK:STDOUT:       %.a4c: ref %HolderA = specific_inst @SetC.%t.ref, @SetC(%HolderA)
// CHECK:STDOUT:       %c.ref.e18: %HolderA.elem.f28 = name_ref c, @HolderA.%field_decl.loc11_22 [concrete = @HolderA.%field_decl.loc11_22]
// CHECK:STDOUT:       %.f7d8: ref %Copyable = class_element_access %.a4c, element0
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.061: ref %Copyable = splice_block %.328 {
// CHECK:STDOUT:       assign @SetC.%.loc18_7.1, @SetC.%Copyable.Make.call
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.e74: ref %Copyable = splice_block %.328 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %tuple.37beae.1: %tuple.type.413 = tuple_value (%inst.splice_block.426619.2, %inst.splice_block.426619.3) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.f43: ref %Copyable = splice_block %.061 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.5: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.1: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.6: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.3d4: ref %Copyable = splice_block %.40b {
// CHECK:STDOUT:       %.23c: ref %HolderB = specific_inst @SetC.%t.ref, @SetC(%HolderB)
// CHECK:STDOUT:       %c.ref.1b5: %HolderB.elem.1bf = name_ref c, @HolderB.%field_decl.loc12_36 [concrete = @HolderB.%field_decl.loc12_36]
// CHECK:STDOUT:       %.40b: ref %Copyable = class_element_access %.23c, element1
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.7: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.3b6: ref %Copyable = splice_block %.3d4 {
// CHECK:STDOUT:       assign @SetC.%.loc18_7.1, @SetC.%Copyable.Make.call
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.8: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.a0c: ref %Copyable = splice_block %.3d4 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %tuple.37beae.2: %tuple.type.413 = tuple_value (%inst.splice_block.426619.7, %inst.splice_block.426619.8) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.9: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.3ab: ref %Copyable = splice_block %.3b6 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.10: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %SetC.decl: %SetC.type = fn_decl @SetC [concrete = constants.%SetC] {
// CHECK:STDOUT:     %T.patt.loc17_19.1: %pattern_type.9a5 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc17_19.2 (constants.%T.patt.3a0592.2)]
// CHECK:STDOUT:     %t.param_patt.loc17_32.1: @SetC.%pattern_type (%pattern_type.51d1c4.3) = ref_param_pattern [template = %t.param_patt.loc17_32.2 (constants.%t.param_patt.d4a)]
// CHECK:STDOUT:     %t.patt.loc17_32.1: @SetC.%pattern_type (%pattern_type.51d1c4.3) = wrapper_binding_pattern t, %t.param_patt.loc17_32.1 [template = %t.patt.loc17_32.2 (constants.%t.patt.e90)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc17_21.1: type = splice_block %.loc17_21.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc17_21.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc17_19.2: type = symbolic_binding T, 0, template [template = %T.loc17_19.1 (constants.%T.67db0b.2)]
// CHECK:STDOUT:     %t.param: ref @SetC.%T.loc17_19.1 (%T.67db0b.2) = ref_param call_param0
// CHECK:STDOUT:     %T.ref: type = name_ref T, %T.loc17_19.2 [template = %T.loc17_19.1 (constants.%T.67db0b.2)]
// CHECK:STDOUT:     %t: ref @SetC.%T.loc17_19.1 (%T.67db0b.2) = wrapper_binding t, %t.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @SetC(%T.loc17_19.2: type) {
// CHECK:STDOUT:   %T.patt.loc17_19.2: %pattern_type.9a5 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc17_19.2 (constants.%T.patt.3a0592.2)]
// CHECK:STDOUT:   %T.loc17_19.1: type = symbolic_binding T, 0, template [template = %T.loc17_19.1 (constants.%T.67db0b.2)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %T.loc17_19.1 [template = %pattern_type (constants.%pattern_type.51d1c4.3)]
// CHECK:STDOUT:   %t.param_patt.loc17_32.2: @SetC.%pattern_type (%pattern_type.51d1c4.3) = ref_param_pattern [template = %t.param_patt.loc17_32.2 (constants.%t.param_patt.d4a)]
// CHECK:STDOUT:   %t.patt.loc17_32.2: @SetC.%pattern_type (%pattern_type.51d1c4.3) = wrapper_binding_pattern t, %t.param_patt.loc17_32.2 [template = %t.patt.loc17_32.2 (constants.%t.patt.e90)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc17: <witness> = require_complete_type %T.loc17_19.1 [template = %require_complete.loc17 (constants.%require_complete.944)]
// CHECK:STDOUT:   %.loc18_4.3: <instruction> = access_member_action %t.ref, c [template]
// CHECK:STDOUT:   %.loc18_4.4: type = type_of_inst %.loc18_4.3 [template = %.loc18_4.4 (constants.%.872)]
// CHECK:STDOUT:   %.loc18_4.5: @SetC.%.loc18_4.4 (%.872) = splice_inst %.loc18_4.3 [template = %.loc18_4.5 (constants.%.dcd)]
// CHECK:STDOUT:   %.loc18_7.6: %tuple.type.413 = assign_action %.loc18_4.2, %Copyable.Make.call [template]
// CHECK:STDOUT:   %tuple.elem0: <instruction> = tuple_access %.loc18_7.6, element0 [template]
// CHECK:STDOUT:   %tuple.elem1: <instruction> = tuple_access %.loc18_7.6, element1 [template]
// CHECK:STDOUT:   %.loc18_7.7: %Copyable = splice_inst %tuple.elem1 [template = %.loc18_7.7 (constants.%.b4a)]
// CHECK:STDOUT:   %.loc18_7.8: type = type_of_inst %tuple.elem0 [template = %.loc18_7.8 (constants.%.5aa)]
// CHECK:STDOUT:   %.loc18_7.9: @SetC.%.loc18_7.8 (%.5aa) = splice_inst %tuple.elem0 [template = %.loc18_7.9 (constants.%.e0d)]
// CHECK:STDOUT:   %require_complete.loc18: <witness> = require_complete_type %.loc18_7.8 [template = %require_complete.loc18 (constants.%require_complete.13c)]
// CHECK:STDOUT:   %.loc18_7.10: <instruction> = convert_to_category_action %.loc18_7.3, element9 [template]
// CHECK:STDOUT:   %.loc18_7.11: @SetC.%.loc18_7.8 (%.5aa) = splice_inst %.loc18_7.10 [template = %.loc18_7.11 (constants.%.1a0)]
// CHECK:STDOUT:   %.loc18_7.12: <instruction> = destroy_temporaries_action (%.loc18_7.10, %.loc18_4.3), invalid [template]
// CHECK:STDOUT:   %.loc18_7.13: %empty_tuple.type = splice_inst %.loc18_7.12 [template = %.loc18_7.13 (constants.%.bfa)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%t.param: ref @SetC.%T.loc17_19.1 (%T.67db0b.2)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %t.ref: ref @SetC.%T.loc17_19.1 (%T.67db0b.2) = name_ref t, %t
// CHECK:STDOUT:     %.loc18_4.1: type = type_of_inst %.loc18_4.3 [template = %.loc18_4.4 (constants.%.872)]
// CHECK:STDOUT:     %.loc18_4.2: @SetC.%.loc18_4.4 (%.872) = splice_inst %.loc18_4.3 [template = %.loc18_4.5 (constants.%.dcd)]
// CHECK:STDOUT:     %Copyable.ref: type = name_ref Copyable, file.%Copyable.decl [concrete = constants.%Copyable]
// CHECK:STDOUT:     %Make.ref: %Copyable.Make.type = name_ref Make, @Copyable.%Copyable.Make.decl [concrete = constants.%Copyable.Make]
// CHECK:STDOUT:     %.loc18_7.1: %Copyable = splice_inst %tuple.elem1 [template = %.loc18_7.7 (constants.%.b4a)]
// CHECK:STDOUT:     %Copyable.Make.call: init %Copyable to %.loc18_7.1 = call %Make.ref()
// CHECK:STDOUT:     %.loc18_7.2: type = type_of_inst %tuple.elem0 [template = %.loc18_7.8 (constants.%.5aa)]
// CHECK:STDOUT:     %.loc18_7.3: @SetC.%.loc18_7.8 (%.5aa) = splice_inst %tuple.elem0 [template = %.loc18_7.9 (constants.%.e0d)]
// CHECK:STDOUT:     %.loc18_7.4: @SetC.%.loc18_7.8 (%.5aa) = splice_inst %.loc18_7.10 [template = %.loc18_7.11 (constants.%.1a0)]
// CHECK:STDOUT:     %.loc18_7.5: %empty_tuple.type = splice_inst %.loc18_7.12 [template = %.loc18_7.13 (constants.%.bfa)]
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @SetC(constants.%T.67db0b.2) {
// CHECK:STDOUT:   %T.patt.loc17_19.2 => constants.%T.patt.3a0592.2
// CHECK:STDOUT:   %T.loc17_19.1 => constants.%T.67db0b.2
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.51d1c4.3
// CHECK:STDOUT:   %t.param_patt.loc17_32.2 => constants.%t.param_patt.d4a
// CHECK:STDOUT:   %t.patt.loc17_32.2 => constants.%t.patt.e90
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @SetC(constants.%HolderA) {
// CHECK:STDOUT:   %T.patt.loc17_19.2 => constants.%T.patt.3a0592.2
// CHECK:STDOUT:   %T.loc17_19.1 => constants.%HolderA
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.8cd
// CHECK:STDOUT:   %t.param_patt.loc17_32.2 => constants.%t.param_patt.116
// CHECK:STDOUT:   %t.patt.loc17_32.2 => constants.%t.patt.1d6
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc17 => constants.%complete_type.66a
// CHECK:STDOUT:   %.loc18_4.3 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc18_4.4 => constants.%Copyable
// CHECK:STDOUT:   %.loc18_4.5 => <not constant>
// CHECK:STDOUT:   %.loc18_7.6 => constants.%tuple.37beae.1
// CHECK:STDOUT:   %tuple.elem0 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %tuple.elem1 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc18_7.7 => <not constant>
// CHECK:STDOUT:   %.loc18_7.8 => constants.%Copyable
// CHECK:STDOUT:   %.loc18_7.9 => <not constant>
// CHECK:STDOUT:   %require_complete.loc18 => constants.%complete_type.31e
// CHECK:STDOUT:   %.loc18_7.10 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc18_7.11 => <not constant>
// CHECK:STDOUT:   %.loc18_7.12 => constants.%inst.splice_block.426619.5
// CHECK:STDOUT:   %.loc18_7.13 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @SetC(constants.%HolderB) {
// CHECK:STDOUT:   %T.patt.loc17_19.2 => constants.%T.patt.3a0592.2
// CHECK:STDOUT:   %T.loc17_19.1 => constants.%HolderB
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.092
// CHECK:STDOUT:   %t.param_patt.loc17_32.2 => constants.%t.param_patt.f9b
// CHECK:STDOUT:   %t.patt.loc17_32.2 => constants.%t.patt.722
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc17 => constants.%complete_type.298
// CHECK:STDOUT:   %.loc18_4.3 => constants.%inst.splice_block.426619.6
// CHECK:STDOUT:   %.loc18_4.4 => constants.%Copyable
// CHECK:STDOUT:   %.loc18_4.5 => <not constant>
// CHECK:STDOUT:   %.loc18_7.6 => constants.%tuple.37beae.2
// CHECK:STDOUT:   %tuple.elem0 => constants.%inst.splice_block.426619.7
// CHECK:STDOUT:   %tuple.elem1 => constants.%inst.splice_block.426619.8
// CHECK:STDOUT:   %.loc18_7.7 => <not constant>
// CHECK:STDOUT:   %.loc18_7.8 => constants.%Copyable
// CHECK:STDOUT:   %.loc18_7.9 => <not constant>
// CHECK:STDOUT:   %require_complete.loc18 => constants.%complete_type.31e
// CHECK:STDOUT:   %.loc18_7.10 => constants.%inst.splice_block.426619.9
// CHECK:STDOUT:   %.loc18_7.11 => <not constant>
// CHECK:STDOUT:   %.loc18_7.12 => constants.%inst.splice_block.426619.10
// CHECK:STDOUT:   %.loc18_7.13 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
