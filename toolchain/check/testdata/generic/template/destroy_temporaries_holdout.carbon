// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/generic/template/destroy_temporaries_holdout.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/generic/template/destroy_temporaries_holdout.carbon

// --- fail_named_action_fails_in_specific.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  ~C();
  auto Get() const -> int;
  static auto Make() -> C;
};
''';

fn Template[template T: type](unused ref a: T) -> i32 {
  //@dump-sem-ir-begin
  return T.Make().Get() + T.Make().Missing();
  //@dump-sem-ir-end
}

fn F(ref c: Cpp.C) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_named_action_fails_in_specific.carbon:[[@LINE+12]]:10
  // CHECK:STDERR:        │   return T.Make().Get() + T.Make().Missing();
  // CHECK:STDERR:        ·                           ───────┬────────
  // CHECK:STDERR:        ·                                  ╰──┤ member name `Missing` not found in `Cpp.C`
  // CHECK:STDERR:        ·                                     │ [MemberNameNotFoundInInstScope]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return Template(ref c);
  // CHECK:STDERR:        ·          ━━━━┳━━━
  // CHECK:STDERR:        ·              ┗━━┫ error: unable to monomorphize specific `Template(Cpp.C)`
  // CHECK:STDERR:        ·                 ┃        [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Template(ref c);
}

// CHECK:STDOUT: --- fail_named_action_fails_in_specific.carbon = $fail_named_action_fails_in_specific
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %pattern_type.9a587c.1: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.3a0592.1: %pattern_type.9a587c.1 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.51d1c4.1: type = pattern_type %T.67d [template]
// CHECK:STDOUT:   %a.param_patt.c99: %pattern_type.51d1c4.1 = ref_param_pattern [template]
// CHECK:STDOUT:   %a.patt.989: %pattern_type.51d1c4.1 = wrapper_binding_pattern a, %a.param_patt.c99 [template]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %.6951bd.1: type = type_of_inst @Template.%.loc15_11.3 [template]
// CHECK:STDOUT:   %.e6bb03.1: %.6951bd.1 = splice_inst @Template.%.loc15_11.3 [template]
// CHECK:STDOUT:   %.5e1a30.1: type = type_of_inst @Template.%.loc15_17.3 [template]
// CHECK:STDOUT:   %.03fafa.1: %.5e1a30.1 = splice_inst @Template.%.loc15_17.3 [template]
// CHECK:STDOUT:   %.1c3: type = type_of_inst @Template.%.loc15_18.3 [template]
// CHECK:STDOUT:   %.3a7: %.1c3 = splice_inst @Template.%.loc15_18.3 [template]
// CHECK:STDOUT:   %.c54: type = type_of_inst @Template.%.loc15_23.3 [template]
// CHECK:STDOUT:   %.424: %.c54 = splice_inst @Template.%.loc15_23.3 [template]
// CHECK:STDOUT:   %.6951bd.2: type = type_of_inst @Template.%.loc15_28.3 [template]
// CHECK:STDOUT:   %.e6bb03.2: %.6951bd.2 = splice_inst @Template.%.loc15_28.3 [template]
// CHECK:STDOUT:   %.5e1a30.2: type = type_of_inst @Template.%.loc15_34.3 [template]
// CHECK:STDOUT:   %.03fafa.2: %.5e1a30.2 = splice_inst @Template.%.loc15_34.3 [template]
// CHECK:STDOUT:   %.f98: type = type_of_inst @Template.%.loc15_35.3 [template]
// CHECK:STDOUT:   %.d44: %.f98 = splice_inst @Template.%.loc15_35.3 [template]
// CHECK:STDOUT:   %.4e6: type = type_of_inst @Template.%.loc15_44.3 [template]
// CHECK:STDOUT:   %.936: %.4e6 = splice_inst @Template.%.loc15_44.3 [template]
// CHECK:STDOUT:   %AddWith.type.2ef: type = generic_interface_type @AddWith [concrete]
// CHECK:STDOUT:   %AddWith.generic: %AddWith.type.2ef = struct_value () [concrete]
// CHECK:STDOUT:   %.a04: type = type_of_inst @Template.%.loc15_25.9 [template]
// CHECK:STDOUT:   %.6c4: %.a04 = splice_inst @Template.%.loc15_25.9 [template]
// CHECK:STDOUT:   %.77d: type = type_of_inst @Template.%.loc15_25.12 [template]
// CHECK:STDOUT:   %.984: %.77d = splice_inst @Template.%.loc15_25.12 [template]
// CHECK:STDOUT:   %.8cb: type = type_of_inst @Template.%.loc15_25.15 [template]
// CHECK:STDOUT:   %.c23: %.8cb = splice_inst @Template.%.loc15_25.15 [template]
// CHECK:STDOUT:   %.816: type = type_of_inst @Template.%.loc15_25.18 [template]
// CHECK:STDOUT:   %.597: %.816 = splice_inst @Template.%.loc15_25.18 [template]
// CHECK:STDOUT:   %.25d: %i32 = splice_inst @Template.%.loc15_45.3 [template]
// CHECK:STDOUT:   %.029: %empty_tuple.type = splice_inst @Template.%.loc15_45.5 [template]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %pattern_type.bbc: type = pattern_type %C [concrete]
// CHECK:STDOUT:   %.265: type = custom_layout_type {size=1, align=1} [concrete]
// CHECK:STDOUT:   %complete_type.d47: <witness> = complete_type_witness %.265 [concrete]
// CHECK:STDOUT:   %a.param_patt.500: %pattern_type.bbc = ref_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.80b: %pattern_type.bbc = wrapper_binding_pattern a, %a.param_patt.500 [concrete]
// CHECK:STDOUT:   %C.Make.cpp_overload_set.type: type = cpp_overload_set_type @C.Make.cpp_overload_set [concrete]
// CHECK:STDOUT:   %C.Make.cpp_overload_set.value: %C.Make.cpp_overload_set.type = cpp_overload_set_value @C.Make.cpp_overload_set [concrete]
// CHECK:STDOUT:   %inst.name_ref.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %Make.ref.3618b0.1: %C.Make.cpp_overload_set.type = name_ref Make, imports.%C.Make.cpp_overload_set.value [concrete = %C.Make.cpp_overload_set.value]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ptr.0a2: type = ptr_type %C [concrete]
// CHECK:STDOUT:   %Make__carbon_thunk.type: type = fn_type @Make__carbon_thunk [concrete]
// CHECK:STDOUT:   %Make__carbon_thunk: %Make__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.f75c64.1: init %C = splice_block %.9a2bc4.2 {
// CHECK:STDOUT:       %.1260e6.2: ref %C = temporary_storage
// CHECK:STDOUT:       %addr.e15872.2: %ptr.0a2 = addr_of %.1260e6.2
// CHECK:STDOUT:       %Make__carbon_thunk.call.6bd9fb.2: init %empty_tuple.type = call imports.%Make__carbon_thunk.decl(%addr.e15872.2)
// CHECK:STDOUT:       %.9a2bc4.2: init %C to %.1260e6.2 = mark_in_place_init %Make__carbon_thunk.call.6bd9fb.2
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %C.Get.cpp_overload_set.type: type = cpp_overload_set_type @C.Get.cpp_overload_set [concrete]
// CHECK:STDOUT:   %C.Get.cpp_overload_set.value: %C.Get.cpp_overload_set.type = cpp_overload_set_value @C.Get.cpp_overload_set [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.6dd: <bound method> = splice_block %bound_method {
// CHECK:STDOUT:       %.d6b7d5.2: ref %C = temporary %.1260e6.2, %.f75c64.1
// CHECK:STDOUT:       %Get.ref: %C.Get.cpp_overload_set.type = name_ref Get, imports.%C.Get.cpp_overload_set.value [concrete = %C.Get.cpp_overload_set.value]
// CHECK:STDOUT:       %bound_method: <bound method> = bound_method %.d6b7d5.2, %Get.ref
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Get__carbon_thunk.type: type = fn_type @Get__carbon_thunk [concrete]
// CHECK:STDOUT:   %Get__carbon_thunk: %Get__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.238: init %i32 = splice_block %Get__carbon_thunk.call {
// CHECK:STDOUT:       %.0e5: %C = acquire_value %.d6b7d5.2
// CHECK:STDOUT:       %Get__carbon_thunk.call: init %i32 = call imports.%Get__carbon_thunk.decl(%.0e5)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.name_ref.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %Make.ref.3618b0.2: %C.Make.cpp_overload_set.type = name_ref Make, imports.%C.Make.cpp_overload_set.value [concrete = %C.Make.cpp_overload_set.value]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.f75c64.2: init %C = splice_block %.9a2bc4.1 {
// CHECK:STDOUT:       %.1260e6.1: ref %C = temporary_storage
// CHECK:STDOUT:       %addr.e15872.1: %ptr.0a2 = addr_of %.1260e6.1
// CHECK:STDOUT:       %Make__carbon_thunk.call.6bd9fb.1: init %empty_tuple.type = call imports.%Make__carbon_thunk.decl(%addr.e15872.1)
// CHECK:STDOUT:       %.9a2bc4.1: init %C to %.1260e6.1 = mark_in_place_init %Make__carbon_thunk.call.6bd9fb.1
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.5: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.14f: <error> = splice_block %Missing.ref [concrete = <error>] {
// CHECK:STDOUT:       %.d6b7d5.1: ref %C = temporary %.1260e6.1, %.f75c64.2
// CHECK:STDOUT:       %Missing.ref: <error> = name_ref Missing, <error> [concrete = <error>]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %C.cpp_destructor.type: type = fn_type @C.cpp_destructor [concrete]
// CHECK:STDOUT:   %C.cpp_destructor: %C.cpp_destructor.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.fe1: <witness> = custom_witness (%C.cpp_destructor), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.e40: %SubobjectDestroy.type = facet_value %C, (%custom_witness.fe1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.eb3: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.e40) [concrete]
// CHECK:STDOUT:   %Destroy.facet.4e04ce.1: %Destroy.type = facet_value %C, (%DestroyImpl.impl_witness.eb3, %custom_witness.fe1) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.6: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.64a: init %empty_tuple.type = splice_block %SelfDestruct.call.910373.2 {
// CHECK:STDOUT:       %Destroy.facet.4e04ce.2: %Destroy.type = facet_value %C, (%DestroyImpl.impl_witness.eb3, %custom_witness.fe1) [concrete = %Destroy.facet.4e04ce.1]
// CHECK:STDOUT:       %.ccb9cc.1: %Destroy.type = converted %C, %Destroy.facet.4e04ce.2 [concrete = %Destroy.facet.4e04ce.1]
// CHECK:STDOUT:       %Destroy.facet.4e04ce.3: %Destroy.type = facet_value %C, (%DestroyImpl.impl_witness.eb3, %custom_witness.fe1) [concrete = %Destroy.facet.4e04ce.1]
// CHECK:STDOUT:       %.ccb9cc.2: %Destroy.type = converted %C, %Destroy.facet.4e04ce.3 [concrete = %Destroy.facet.4e04ce.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call.910373.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.c6046d.2(%.d6b7d5.1)
// CHECK:STDOUT:       %Destroy.facet.4e04ce.4: %Destroy.type = facet_value %C, (%DestroyImpl.impl_witness.eb3, %custom_witness.fe1) [concrete = %Destroy.facet.4e04ce.1]
// CHECK:STDOUT:       %.ccb9cc.3: %Destroy.type = converted %C, %Destroy.facet.4e04ce.4 [concrete = %Destroy.facet.4e04ce.1]
// CHECK:STDOUT:       %Destroy.facet.4e04ce.5: %Destroy.type = facet_value %C, (%DestroyImpl.impl_witness.eb3, %custom_witness.fe1) [concrete = %Destroy.facet.4e04ce.1]
// CHECK:STDOUT:       %.ccb9cc.4: %Destroy.type = converted %C, %Destroy.facet.4e04ce.5 [concrete = %Destroy.facet.4e04ce.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call.910373.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.c6046d.3(%.d6b7d5.2)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %C.Make.cpp_overload_set.value: %C.Make.cpp_overload_set.type = cpp_overload_set_value @C.Make.cpp_overload_set [concrete = constants.%C.Make.cpp_overload_set.value]
// CHECK:STDOUT:   %Make__carbon_thunk.decl: %Make__carbon_thunk.type = fn_decl @Make__carbon_thunk [concrete = constants.%Make__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %C.Get.cpp_overload_set.value: %C.Get.cpp_overload_set.type = cpp_overload_set_value @C.Get.cpp_overload_set [concrete = constants.%C.Get.cpp_overload_set.value]
// CHECK:STDOUT:   %Get__carbon_thunk.decl: %Get__carbon_thunk.type = fn_decl @Get__carbon_thunk [concrete = constants.%Get__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Template(%T.loc13_23.2: type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %.loc15_11.3: <instruction> = access_member_action %T.ref.loc15_10, Make [template]
// CHECK:STDOUT:   %.loc15_11.4: type = type_of_inst %.loc15_11.3 [template = %.loc15_11.4 (constants.%.6951bd.1)]
// CHECK:STDOUT:   %.loc15_11.5: @Template.%.loc15_11.4 (%.6951bd.1) = splice_inst %.loc15_11.3 [template = %.loc15_11.5 (constants.%.e6bb03.1)]
// CHECK:STDOUT:   %.loc15_17.3: <instruction> = call_action (%.loc15_11.2), false [template]
// CHECK:STDOUT:   %.loc15_17.4: type = type_of_inst %.loc15_17.3 [template = %.loc15_17.4 (constants.%.5e1a30.1)]
// CHECK:STDOUT:   %.loc15_17.5: @Template.%.loc15_17.4 (%.5e1a30.1) = splice_inst %.loc15_17.3 [template = %.loc15_17.5 (constants.%.03fafa.1)]
// CHECK:STDOUT:   %.loc15_18.3: <instruction> = access_member_action %.loc15_17.2, Get [template]
// CHECK:STDOUT:   %.loc15_18.4: type = type_of_inst %.loc15_18.3 [template = %.loc15_18.4 (constants.%.1c3)]
// CHECK:STDOUT:   %.loc15_18.5: @Template.%.loc15_18.4 (%.1c3) = splice_inst %.loc15_18.3 [template = %.loc15_18.5 (constants.%.3a7)]
// CHECK:STDOUT:   %.loc15_23.3: <instruction> = call_action (%.loc15_18.2), false [template]
// CHECK:STDOUT:   %.loc15_23.4: type = type_of_inst %.loc15_23.3 [template = %.loc15_23.4 (constants.%.c54)]
// CHECK:STDOUT:   %.loc15_23.5: @Template.%.loc15_23.4 (%.c54) = splice_inst %.loc15_23.3 [template = %.loc15_23.5 (constants.%.424)]
// CHECK:STDOUT:   %.loc15_28.3: <instruction> = access_member_action %T.ref.loc15_27, Make [template]
// CHECK:STDOUT:   %.loc15_28.4: type = type_of_inst %.loc15_28.3 [template = %.loc15_28.4 (constants.%.6951bd.2)]
// CHECK:STDOUT:   %.loc15_28.5: @Template.%.loc15_28.4 (%.6951bd.2) = splice_inst %.loc15_28.3 [template = %.loc15_28.5 (constants.%.e6bb03.2)]
// CHECK:STDOUT:   %.loc15_34.3: <instruction> = call_action (%.loc15_28.2), false [template]
// CHECK:STDOUT:   %.loc15_34.4: type = type_of_inst %.loc15_34.3 [template = %.loc15_34.4 (constants.%.5e1a30.2)]
// CHECK:STDOUT:   %.loc15_34.5: @Template.%.loc15_34.4 (%.5e1a30.2) = splice_inst %.loc15_34.3 [template = %.loc15_34.5 (constants.%.03fafa.2)]
// CHECK:STDOUT:   %.loc15_35.3: <instruction> = access_member_action %.loc15_34.2, Missing [template]
// CHECK:STDOUT:   %.loc15_35.4: type = type_of_inst %.loc15_35.3 [template = %.loc15_35.4 (constants.%.f98)]
// CHECK:STDOUT:   %.loc15_35.5: @Template.%.loc15_35.4 (%.f98) = splice_inst %.loc15_35.3 [template = %.loc15_35.5 (constants.%.d44)]
// CHECK:STDOUT:   %.loc15_44.3: <instruction> = call_action (%.loc15_35.2), false [template]
// CHECK:STDOUT:   %.loc15_44.4: type = type_of_inst %.loc15_44.3 [template = %.loc15_44.4 (constants.%.4e6)]
// CHECK:STDOUT:   %.loc15_44.5: @Template.%.loc15_44.4 (%.4e6) = splice_inst %.loc15_44.3 [template = %.loc15_44.5 (constants.%.936)]
// CHECK:STDOUT:   %.loc15_25.9: <instruction> = call_action (constants.%AddWith.generic, %.loc15_44.4), false [template]
// CHECK:STDOUT:   %.loc15_25.10: type = type_of_inst %.loc15_25.9 [template = %.loc15_25.10 (constants.%.a04)]
// CHECK:STDOUT:   %.loc15_25.11: @Template.%.loc15_25.10 (%.a04) = splice_inst %.loc15_25.9 [template = %.loc15_25.11 (constants.%.6c4)]
// CHECK:STDOUT:   %.loc15_25.12: <instruction> = access_member_action %.loc15_25.2, Op [template]
// CHECK:STDOUT:   %.loc15_25.13: type = type_of_inst %.loc15_25.12 [template = %.loc15_25.13 (constants.%.77d)]
// CHECK:STDOUT:   %.loc15_25.14: @Template.%.loc15_25.13 (%.77d) = splice_inst %.loc15_25.12 [template = %.loc15_25.14 (constants.%.984)]
// CHECK:STDOUT:   %.loc15_25.15: <instruction> = compound_member_access_action %.loc15_23.2, %.loc15_25.4 [template]
// CHECK:STDOUT:   %.loc15_25.16: type = type_of_inst %.loc15_25.15 [template = %.loc15_25.16 (constants.%.8cb)]
// CHECK:STDOUT:   %.loc15_25.17: @Template.%.loc15_25.16 (%.8cb) = splice_inst %.loc15_25.15 [template = %.loc15_25.17 (constants.%.c23)]
// CHECK:STDOUT:   %.loc15_25.18: <instruction> = call_action (%.loc15_25.6, %.loc15_44.2), true [template]
// CHECK:STDOUT:   %.loc15_25.19: type = type_of_inst %.loc15_25.18 [template = %.loc15_25.19 (constants.%.816)]
// CHECK:STDOUT:   %.loc15_25.20: @Template.%.loc15_25.19 (%.816) = splice_inst %.loc15_25.18 [template = %.loc15_25.20 (constants.%.597)]
// CHECK:STDOUT:   %.loc15_45.3: <instruction> = convert_action %.loc15_25.8, constants.%i32, element10 [template]
// CHECK:STDOUT:   %.loc15_45.4: %i32 = splice_inst %.loc15_45.3 [template = %.loc15_45.4 (constants.%.25d)]
// CHECK:STDOUT:   %.loc15_45.5: <instruction> = destroy_temporaries_action (%.loc15_45.3, %.loc15_25.18, %.loc15_25.15, %.loc15_25.12, %.loc15_25.9, %.loc15_44.3, %.loc15_35.3, %.loc15_34.3, %.loc15_28.3, %.loc15_23.3, %.loc15_18.3, %.loc15_17.3, %.loc15_11.3), invalid [template]
// CHECK:STDOUT:   %.loc15_45.6: %empty_tuple.type = splice_inst %.loc15_45.5 [template = %.loc15_45.6 (constants.%.029)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: ref @Template.%T.loc13_23.1 (%T.67d)) -> out %return.param: %i32 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %T.ref.loc15_10: type = name_ref T, %T.loc13_23.2 [template = %T.loc13_23.1 (constants.%T.67d)]
// CHECK:STDOUT:     %.loc15_11.1: type = type_of_inst %.loc15_11.3 [template = %.loc15_11.4 (constants.%.6951bd.1)]
// CHECK:STDOUT:     %.loc15_11.2: @Template.%.loc15_11.4 (%.6951bd.1) = splice_inst %.loc15_11.3 [template = %.loc15_11.5 (constants.%.e6bb03.1)]
// CHECK:STDOUT:     %.loc15_17.1: type = type_of_inst %.loc15_17.3 [template = %.loc15_17.4 (constants.%.5e1a30.1)]
// CHECK:STDOUT:     %.loc15_17.2: @Template.%.loc15_17.4 (%.5e1a30.1) = splice_inst %.loc15_17.3 [template = %.loc15_17.5 (constants.%.03fafa.1)]
// CHECK:STDOUT:     %.loc15_18.1: type = type_of_inst %.loc15_18.3 [template = %.loc15_18.4 (constants.%.1c3)]
// CHECK:STDOUT:     %.loc15_18.2: @Template.%.loc15_18.4 (%.1c3) = splice_inst %.loc15_18.3 [template = %.loc15_18.5 (constants.%.3a7)]
// CHECK:STDOUT:     %.loc15_23.1: type = type_of_inst %.loc15_23.3 [template = %.loc15_23.4 (constants.%.c54)]
// CHECK:STDOUT:     %.loc15_23.2: @Template.%.loc15_23.4 (%.c54) = splice_inst %.loc15_23.3 [template = %.loc15_23.5 (constants.%.424)]
// CHECK:STDOUT:     %T.ref.loc15_27: type = name_ref T, %T.loc13_23.2 [template = %T.loc13_23.1 (constants.%T.67d)]
// CHECK:STDOUT:     %.loc15_28.1: type = type_of_inst %.loc15_28.3 [template = %.loc15_28.4 (constants.%.6951bd.2)]
// CHECK:STDOUT:     %.loc15_28.2: @Template.%.loc15_28.4 (%.6951bd.2) = splice_inst %.loc15_28.3 [template = %.loc15_28.5 (constants.%.e6bb03.2)]
// CHECK:STDOUT:     %.loc15_34.1: type = type_of_inst %.loc15_34.3 [template = %.loc15_34.4 (constants.%.5e1a30.2)]
// CHECK:STDOUT:     %.loc15_34.2: @Template.%.loc15_34.4 (%.5e1a30.2) = splice_inst %.loc15_34.3 [template = %.loc15_34.5 (constants.%.03fafa.2)]
// CHECK:STDOUT:     %.loc15_35.1: type = type_of_inst %.loc15_35.3 [template = %.loc15_35.4 (constants.%.f98)]
// CHECK:STDOUT:     %.loc15_35.2: @Template.%.loc15_35.4 (%.f98) = splice_inst %.loc15_35.3 [template = %.loc15_35.5 (constants.%.d44)]
// CHECK:STDOUT:     %.loc15_44.1: type = type_of_inst %.loc15_44.3 [template = %.loc15_44.4 (constants.%.4e6)]
// CHECK:STDOUT:     %.loc15_44.2: @Template.%.loc15_44.4 (%.4e6) = splice_inst %.loc15_44.3 [template = %.loc15_44.5 (constants.%.936)]
// CHECK:STDOUT:     %.loc15_25.1: type = type_of_inst %.loc15_25.9 [template = %.loc15_25.10 (constants.%.a04)]
// CHECK:STDOUT:     %.loc15_25.2: @Template.%.loc15_25.10 (%.a04) = splice_inst %.loc15_25.9 [template = %.loc15_25.11 (constants.%.6c4)]
// CHECK:STDOUT:     %.loc15_25.3: type = type_of_inst %.loc15_25.12 [template = %.loc15_25.13 (constants.%.77d)]
// CHECK:STDOUT:     %.loc15_25.4: @Template.%.loc15_25.13 (%.77d) = splice_inst %.loc15_25.12 [template = %.loc15_25.14 (constants.%.984)]
// CHECK:STDOUT:     %.loc15_25.5: type = type_of_inst %.loc15_25.15 [template = %.loc15_25.16 (constants.%.8cb)]
// CHECK:STDOUT:     %.loc15_25.6: @Template.%.loc15_25.16 (%.8cb) = splice_inst %.loc15_25.15 [template = %.loc15_25.17 (constants.%.c23)]
// CHECK:STDOUT:     %.loc15_25.7: type = type_of_inst %.loc15_25.18 [template = %.loc15_25.19 (constants.%.816)]
// CHECK:STDOUT:     %.loc15_25.8: @Template.%.loc15_25.19 (%.816) = splice_inst %.loc15_25.18 [template = %.loc15_25.20 (constants.%.597)]
// CHECK:STDOUT:     %.loc15_45.1: %i32 = splice_inst %.loc15_45.3 [template = %.loc15_45.4 (constants.%.25d)]
// CHECK:STDOUT:     %.loc15_45.2: %empty_tuple.type = splice_inst %.loc15_45.5 [template = %.loc15_45.6 (constants.%.029)]
// CHECK:STDOUT:     return %.loc15_45.1
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Template(constants.%T.67d) {
// CHECK:STDOUT:   %T.patt.loc13_23.2 => constants.%T.patt.3a0592.1
// CHECK:STDOUT:   %T.loc13_23.1 => constants.%T.67d
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.51d1c4.1
// CHECK:STDOUT:   %a.param_patt.loc13_43.2 => constants.%a.param_patt.c99
// CHECK:STDOUT:   %a.patt.loc13_43.2 => constants.%a.patt.989
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Template(constants.%C) {
// CHECK:STDOUT:   %T.patt.loc13_23.2 => constants.%T.patt.3a0592.1
// CHECK:STDOUT:   %T.loc13_23.1 => constants.%C
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.bbc
// CHECK:STDOUT:   %a.param_patt.loc13_43.2 => constants.%a.param_patt.500
// CHECK:STDOUT:   %a.patt.loc13_43.2 => constants.%a.patt.80b
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.d47
// CHECK:STDOUT:   %.loc15_11.3 => constants.%inst.name_ref.426619.1
// CHECK:STDOUT:   %.loc15_11.4 => constants.%C.Make.cpp_overload_set.type
// CHECK:STDOUT:   %.loc15_11.5 => constants.%C.Make.cpp_overload_set.value
// CHECK:STDOUT:   %.loc15_17.3 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc15_17.4 => constants.%C
// CHECK:STDOUT:   %.loc15_17.5 => <not constant>
// CHECK:STDOUT:   %.loc15_18.3 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc15_18.4 => <bound method>
// CHECK:STDOUT:   %.loc15_18.5 => <not constant>
// CHECK:STDOUT:   %.loc15_23.3 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc15_23.4 => constants.%i32
// CHECK:STDOUT:   %.loc15_23.5 => <not constant>
// CHECK:STDOUT:   %.loc15_28.3 => constants.%inst.name_ref.426619.2
// CHECK:STDOUT:   %.loc15_28.4 => constants.%C.Make.cpp_overload_set.type
// CHECK:STDOUT:   %.loc15_28.5 => constants.%C.Make.cpp_overload_set.value
// CHECK:STDOUT:   %.loc15_34.3 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc15_34.4 => constants.%C
// CHECK:STDOUT:   %.loc15_34.5 => <not constant>
// CHECK:STDOUT:   %.loc15_35.3 => constants.%inst.splice_block.426619.5
// CHECK:STDOUT:   %.loc15_35.4 => <error>
// CHECK:STDOUT:   %.loc15_35.5 => <error>
// CHECK:STDOUT:   %.loc15_44.3 => <error>
// CHECK:STDOUT:   %.loc15_44.4 => <error>
// CHECK:STDOUT:   %.loc15_44.5 => <error>
// CHECK:STDOUT:   %.loc15_25.9 => <error>
// CHECK:STDOUT:   %.loc15_25.10 => <error>
// CHECK:STDOUT:   %.loc15_25.11 => <error>
// CHECK:STDOUT:   %.loc15_25.12 => <error>
// CHECK:STDOUT:   %.loc15_25.13 => <error>
// CHECK:STDOUT:   %.loc15_25.14 => <error>
// CHECK:STDOUT:   %.loc15_25.15 => <error>
// CHECK:STDOUT:   %.loc15_25.16 => <error>
// CHECK:STDOUT:   %.loc15_25.17 => <error>
// CHECK:STDOUT:   %.loc15_25.18 => <error>
// CHECK:STDOUT:   %.loc15_25.19 => <error>
// CHECK:STDOUT:   %.loc15_25.20 => <error>
// CHECK:STDOUT:   %.loc15_45.3 => <error>
// CHECK:STDOUT:   %.loc15_45.4 => <error>
// CHECK:STDOUT:   %.loc15_45.5 => constants.%inst.splice_block.426619.6
// CHECK:STDOUT:   %.loc15_45.6 => <not constant>
// CHECK:STDOUT: }
// CHECK:STDOUT:
