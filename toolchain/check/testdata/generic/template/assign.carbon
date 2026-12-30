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
  // CHECK:STDERR:        ╭─┤ fail_right_operand_error_on_instantiation.carbon:[[@LINE+11]]:9
  // CHECK:STDERR: ->     │   dst = T.Missing();
  // CHECK:STDERR:        ·         ━━━━┳━━━━
  // CHECK:STDERR:        ·             ┗━━┫ error: member name `Missing` not found in `Copyable`
  // CHECK:STDERR:        ·                ┃        [MemberNameNotFoundInInstScope]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │   F(ref c);
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ in monomorphization of `F(Copyable)` here [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  dst = T.Missing();
}

fn G(ref c: Copyable) {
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
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %Copyable.Make.type: type = fn_type @Copyable.Make [concrete]
// CHECK:STDOUT:   %Copyable.Make: %Copyable.Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %struct_type.n.4d4: type = struct_type {.n: %i32} [concrete]
// CHECK:STDOUT:   %complete_type.31e: <witness> = complete_type_witness %struct_type.n.4d4 [concrete]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %HolderA: type = class_type @HolderA [concrete]
// CHECK:STDOUT:   %HolderA.elem.f28: type = unbound_element_type %HolderA, %Copyable [concrete]
// CHECK:STDOUT:   %struct_type.c.pad.75d: type = struct_type {.c: %Copyable, .pad: %i32} [concrete]
// CHECK:STDOUT:   %complete_type.66a: <witness> = complete_type_witness %struct_type.c.pad.75d [concrete]
// CHECK:STDOUT:   %HolderB: type = class_type @HolderB [concrete]
// CHECK:STDOUT:   %HolderB.elem.1bf: type = unbound_element_type %HolderB, %Copyable [concrete]
// CHECK:STDOUT:   %struct_type.pad.c.485: type = struct_type {.pad: %i32, .c: %Copyable} [concrete]
// CHECK:STDOUT:   %complete_type.298: <witness> = complete_type_witness %struct_type.pad.c.485 [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %T.patt.f66dc0.2: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.d9fe7a.2: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.e6836e.3: type = pattern_type %T.d9fe7a.2 [template]
// CHECK:STDOUT:   %t.param_patt.7a7: %pattern_type.e6836e.3 = ref_param_pattern [template]
// CHECK:STDOUT:   %t.patt.275: %pattern_type.e6836e.3 = wrapper_binding_pattern t, %t.param_patt.7a7 [template]
// CHECK:STDOUT:   %SetC.type: type = fn_type @SetC [concrete]
// CHECK:STDOUT:   %SetC: %SetC.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.4b7: <witness> = require_complete_type %T.d9fe7a.2 [template]
// CHECK:STDOUT:   %.872: type = type_of_inst @SetC.%c [template]
// CHECK:STDOUT:   %.dcd: %.872 = splice_inst @SetC.%c [template]
// CHECK:STDOUT:   %.a73: type = type_of_inst @SetC.%.loc18_7.5 [template]
// CHECK:STDOUT:   %.96e: %.a73 = splice_inst @SetC.%.loc18_7.5 [template]
// CHECK:STDOUT:   %require_complete.cda: <witness> = require_complete_type %.a73 [template]
// CHECK:STDOUT:   %.eab: %.a73 = splice_inst @SetC.%.loc18_7.8 [template]
// CHECK:STDOUT:   %.bfa: %empty_tuple.type = splice_inst @SetC.%.loc18_7.10 [template]
// CHECK:STDOUT:   %pattern_type.8cd: type = pattern_type %HolderA [concrete]
// CHECK:STDOUT:   %pattern_type.092: type = pattern_type %HolderB [concrete]
// CHECK:STDOUT:   %t.param_patt.116: %pattern_type.8cd = ref_param_pattern [concrete]
// CHECK:STDOUT:   %t.patt.1d6: %pattern_type.8cd = wrapper_binding_pattern t, %t.param_patt.116 [concrete]
// CHECK:STDOUT:   %t.param_patt.f9b: %pattern_type.092 = ref_param_pattern [concrete]
// CHECK:STDOUT:   %t.patt.722: %pattern_type.092 = wrapper_binding_pattern t, %t.param_patt.f9b [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.3b4: ref %Copyable = splice_block %.bd2 {
// CHECK:STDOUT:       %.2e6: ref %HolderA = specific_inst @SetC.%t.ref, @SetC(%HolderA)
// CHECK:STDOUT:       %c.ref.e18: %HolderA.elem.f28 = name_ref c, @HolderA.%field_decl.loc11_22 [concrete = @HolderA.%field_decl.loc11_22]
// CHECK:STDOUT:       %.bd2: ref %Copyable = class_element_access %.2e6, element0
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.assign_storage.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.cca: ref %Copyable = assign_storage %.3b4
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ca2: ref %Copyable = splice_block %.3b4 {
// CHECK:STDOUT:       assign %.cca, @SetC.%Copyable.Make.call
// CHECK:STDOUT:       finish_assign %.3b4, %.cca
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.7b4: ref %Copyable = splice_block %.ca2 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.1: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.5: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.663: ref %Copyable = splice_block %.a74 {
// CHECK:STDOUT:       %.1f4: ref %HolderB = specific_inst @SetC.%t.ref, @SetC(%HolderB)
// CHECK:STDOUT:       %c.ref.1b5: %HolderB.elem.1bf = name_ref c, @HolderB.%field_decl.loc12_36 [concrete = @HolderB.%field_decl.loc12_36]
// CHECK:STDOUT:       %.a74: ref %Copyable = class_element_access %.1f4, element1
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.assign_storage.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.246: ref %Copyable = assign_storage %.663
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.6: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.db4: ref %Copyable = splice_block %.663 {
// CHECK:STDOUT:       assign %.246, @SetC.%Copyable.Make.call
// CHECK:STDOUT:       finish_assign %.663, %.246
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.7: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.66e: ref %Copyable = splice_block %.db4 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.8: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %SetC.decl: %SetC.type = fn_decl @SetC [concrete = constants.%SetC] {
// CHECK:STDOUT:     %T.patt.loc17_19.1: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc17_19.2 (constants.%T.patt.f66dc0.2)]
// CHECK:STDOUT:     %t.param_patt.loc17_32.1: @SetC.%pattern_type (%pattern_type.e6836e.3) = ref_param_pattern [template = %t.param_patt.loc17_32.2 (constants.%t.param_patt.7a7)]
// CHECK:STDOUT:     %t.patt.loc17_32.1: @SetC.%pattern_type (%pattern_type.e6836e.3) = wrapper_binding_pattern t, %t.param_patt.loc17_32.1 [template = %t.patt.loc17_32.2 (constants.%t.patt.275)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc17_21.1: type = splice_block %.loc17_21.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc17_21.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc17_19.2: type = symbolic_binding T, 0, template [template = %T.loc17_19.1 (constants.%T.d9fe7a.2)]
// CHECK:STDOUT:     %t.param: ref @SetC.%T.loc17_19.1 (%T.d9fe7a.2) = ref_param call_param0
// CHECK:STDOUT:     %T.ref: type = name_ref T, %T.loc17_19.2 [template = %T.loc17_19.1 (constants.%T.d9fe7a.2)]
// CHECK:STDOUT:     %t: ref @SetC.%T.loc17_19.1 (%T.d9fe7a.2) = wrapper_binding t, %t.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @SetC(%T.loc17_19.2: type) {
// CHECK:STDOUT:   %T.patt.loc17_19.2: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc17_19.2 (constants.%T.patt.f66dc0.2)]
// CHECK:STDOUT:   %T.loc17_19.1: type = symbolic_binding T, 0, template [template = %T.loc17_19.1 (constants.%T.d9fe7a.2)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %T.loc17_19.1 [template = %pattern_type (constants.%pattern_type.e6836e.3)]
// CHECK:STDOUT:   %t.param_patt.loc17_32.2: @SetC.%pattern_type (%pattern_type.e6836e.3) = ref_param_pattern [template = %t.param_patt.loc17_32.2 (constants.%t.param_patt.7a7)]
// CHECK:STDOUT:   %t.patt.loc17_32.2: @SetC.%pattern_type (%pattern_type.e6836e.3) = wrapper_binding_pattern t, %t.param_patt.loc17_32.2 [template = %t.patt.loc17_32.2 (constants.%t.patt.275)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc17: <witness> = require_complete_type %T.loc17_19.1 [template = %require_complete.loc17 (constants.%require_complete.4b7)]
// CHECK:STDOUT:   %c: <instruction> = access_member_action %t.ref, c [template]
// CHECK:STDOUT:   %.loc18_4.3: type = type_of_inst %c [template = %.loc18_4.3 (constants.%.872)]
// CHECK:STDOUT:   %.loc18_4.4: @SetC.%.loc18_4.3 (%.872) = splice_inst %c [template = %.loc18_4.4 (constants.%.dcd)]
// CHECK:STDOUT:   %.loc18_23.2: <instruction> = temporary_storage_action constants.%Copyable [template]
// CHECK:STDOUT:   %.loc18_7.5: <instruction> = assign_action %.loc18_4.2, %Copyable.Make.call [template]
// CHECK:STDOUT:   %.loc18_7.6: type = type_of_inst %.loc18_7.5 [template = %.loc18_7.6 (constants.%.a73)]
// CHECK:STDOUT:   %.loc18_7.7: @SetC.%.loc18_7.6 (%.a73) = splice_inst %.loc18_7.5 [template = %.loc18_7.7 (constants.%.96e)]
// CHECK:STDOUT:   %require_complete.loc18: <witness> = require_complete_type %.loc18_7.6 [template = %require_complete.loc18 (constants.%require_complete.cda)]
// CHECK:STDOUT:   %.loc18_7.8: <instruction> = convert_to_category_action %.loc18_7.2, discarded [template]
// CHECK:STDOUT:   %.loc18_7.9: @SetC.%.loc18_7.6 (%.a73) = splice_inst %.loc18_7.8 [template = %.loc18_7.9 (constants.%.eab)]
// CHECK:STDOUT:   %.loc18_7.10: <instruction> = destroy_temporaries_action (%.loc18_7.8, %c), invalid [template]
// CHECK:STDOUT:   %.loc18_7.11: %empty_tuple.type = splice_inst %.loc18_7.10 [template = %.loc18_7.11 (constants.%.bfa)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%t.param: ref @SetC.%T.loc17_19.1 (%T.d9fe7a.2)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %t.ref: ref @SetC.%T.loc17_19.1 (%T.d9fe7a.2) = name_ref t, %t
// CHECK:STDOUT:     %.loc18_4.1: type = type_of_inst %c [template = %.loc18_4.3 (constants.%.872)]
// CHECK:STDOUT:     %.loc18_4.2: @SetC.%.loc18_4.3 (%.872) = splice_inst %c [template = %.loc18_4.4 (constants.%.dcd)]
// CHECK:STDOUT:     %Copyable.ref: type = name_ref Copyable, file.%Copyable.decl [concrete = constants.%Copyable]
// CHECK:STDOUT:     %Make.ref: %Copyable.Make.type = name_ref Make, @Copyable.%Copyable.Make.decl [concrete = constants.%Copyable.Make]
// CHECK:STDOUT:     %.loc18_23.1: ref %Copyable = splice_inst %.loc18_23.2
// CHECK:STDOUT:     %Copyable.Make.call: init %Copyable to %.loc18_23.1 = call %Make.ref()
// CHECK:STDOUT:     %.loc18_7.1: type = type_of_inst %.loc18_7.5 [template = %.loc18_7.6 (constants.%.a73)]
// CHECK:STDOUT:     %.loc18_7.2: @SetC.%.loc18_7.6 (%.a73) = splice_inst %.loc18_7.5 [template = %.loc18_7.7 (constants.%.96e)]
// CHECK:STDOUT:     %.loc18_7.3: @SetC.%.loc18_7.6 (%.a73) = splice_inst %.loc18_7.8 [template = %.loc18_7.9 (constants.%.eab)]
// CHECK:STDOUT:     %.loc18_7.4: %empty_tuple.type = splice_inst %.loc18_7.10 [template = %.loc18_7.11 (constants.%.bfa)]
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc18_4.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc18_4.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc18_4.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc18_4.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc18_4.3(%self.param: ref %Copyable) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc18_4.3(%self.param: ref %Copyable) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @SetC(constants.%T.d9fe7a.2) {
// CHECK:STDOUT:   %T.patt.loc17_19.2 => constants.%T.patt.f66dc0.2
// CHECK:STDOUT:   %T.loc17_19.1 => constants.%T.d9fe7a.2
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.e6836e.3
// CHECK:STDOUT:   %t.param_patt.loc17_32.2 => constants.%t.param_patt.7a7
// CHECK:STDOUT:   %t.patt.loc17_32.2 => constants.%t.patt.275
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @SetC(constants.%HolderA) {
// CHECK:STDOUT:   %T.patt.loc17_19.2 => constants.%T.patt.f66dc0.2
// CHECK:STDOUT:   %T.loc17_19.1 => constants.%HolderA
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.8cd
// CHECK:STDOUT:   %t.param_patt.loc17_32.2 => constants.%t.param_patt.116
// CHECK:STDOUT:   %t.patt.loc17_32.2 => constants.%t.patt.1d6
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc17 => constants.%complete_type.66a
// CHECK:STDOUT:   %c => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc18_4.3 => constants.%Copyable
// CHECK:STDOUT:   %.loc18_4.4 => <not constant>
// CHECK:STDOUT:   %.loc18_23.2 => constants.%inst.assign_storage.426619.1
// CHECK:STDOUT:   %.loc18_7.5 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc18_7.6 => constants.%Copyable
// CHECK:STDOUT:   %.loc18_7.7 => <not constant>
// CHECK:STDOUT:   %require_complete.loc18 => constants.%complete_type.31e
// CHECK:STDOUT:   %.loc18_7.8 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc18_7.9 => <not constant>
// CHECK:STDOUT:   %.loc18_7.10 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc18_7.11 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @SetC(constants.%HolderB) {
// CHECK:STDOUT:   %T.patt.loc17_19.2 => constants.%T.patt.f66dc0.2
// CHECK:STDOUT:   %T.loc17_19.1 => constants.%HolderB
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.092
// CHECK:STDOUT:   %t.param_patt.loc17_32.2 => constants.%t.param_patt.f9b
// CHECK:STDOUT:   %t.patt.loc17_32.2 => constants.%t.patt.722
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc17 => constants.%complete_type.298
// CHECK:STDOUT:   %c => constants.%inst.splice_block.426619.5
// CHECK:STDOUT:   %.loc18_4.3 => constants.%Copyable
// CHECK:STDOUT:   %.loc18_4.4 => <not constant>
// CHECK:STDOUT:   %.loc18_23.2 => constants.%inst.assign_storage.426619.2
// CHECK:STDOUT:   %.loc18_7.5 => constants.%inst.splice_block.426619.6
// CHECK:STDOUT:   %.loc18_7.6 => constants.%Copyable
// CHECK:STDOUT:   %.loc18_7.7 => <not constant>
// CHECK:STDOUT:   %require_complete.loc18 => constants.%complete_type.31e
// CHECK:STDOUT:   %.loc18_7.8 => constants.%inst.splice_block.426619.7
// CHECK:STDOUT:   %.loc18_7.9 => <not constant>
// CHECK:STDOUT:   %.loc18_7.10 => constants.%inst.splice_block.426619.8
// CHECK:STDOUT:   %.loc18_7.11 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
