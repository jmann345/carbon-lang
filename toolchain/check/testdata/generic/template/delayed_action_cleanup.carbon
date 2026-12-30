// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/generic/template/delayed_action_cleanup.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/generic/template/delayed_action_cleanup.carbon

// --- deduced_return_formed_in_caller.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  ~C();
  auto Get() const -> int;
  static auto Make() -> C;
};
''';

// The specific is formed while `F`'s call is checked, because its return type
// is deduced. The temporary that `T.Make()` makes must not be cleaned up by
// `F`'s statement.
fn Deduced[template T: type](ref a: T) -> auto {
  //@dump-sem-ir-begin
  T.Make().Get();
  //@dump-sem-ir-end
  return a.Get();
}

fn F(ref c: Cpp.C) -> i32 {
  //@dump-sem-ir-begin
  let n: i32 = Deduced(ref c);
  //@dump-sem-ir-end
  return n;
}

// --- deduced_return_formed_in_condition.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  ~C();
  auto Get() const -> int;
  static auto Make() -> C;
};
''';

fn Deduced[template T: type](ref a: T) -> auto {
  T.Make().Get();
  return a.Get();
}

fn F(ref c: Cpp.C) -> i32 {
  //@dump-sem-ir-begin
  if (Deduced(ref c) == 1) {
    return 1;
  }
  //@dump-sem-ir-end
  return 0;
}

// --- nested_deduced_return.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  ~C();
  auto Get() const -> int;
  static auto Make() -> C;
};
''';

fn Inner[template T: type](ref a: T) -> auto {
  T.Make().Get();
  return a.Get();
}

// Forming `Outer`'s specific forms `Inner`'s specific too.
fn Outer[template T: type](ref a: T) -> auto {
  T.Make().Get();
  return Inner(ref a);
}

fn F(ref c: Cpp.C) -> i32 {
  //@dump-sem-ir-begin
  let n: i32 = Outer(ref c);
  //@dump-sem-ir-end
  return n;
}

// --- deduced_return_with_assignment.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  ~C();
  auto Get() const -> int;
  static auto Make() -> C;
};
''';

// The assignment destroys its own temporary inside the specific.
fn AssignDeduced[template T: type](ref a: T) -> auto {
  //@dump-sem-ir-begin
  a = T.Make();
  //@dump-sem-ir-end
  return a.Get();
}

fn F(ref c: Cpp.C) -> i32 {
  //@dump-sem-ir-begin
  let n: i32 = AssignDeduced(ref c);
  //@dump-sem-ir-end
  return n;
}

// --- caller_temporary_in_same_statement.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  ~C();
  auto Get() const -> int;
  static auto Make() -> C;
};
''';

fn Deduced[template T: type](ref a: T) -> auto {
  T.Make().Get();
  return a.Get();
}

// `F`'s statement makes a temporary of its own before it forms the specific,
// and still destroys it.
fn F(ref c: Cpp.C) -> i32 {
  //@dump-sem-ir-begin
  let n: i32 = Cpp.C.Make().Get() + Deduced(ref c);
  //@dump-sem-ir-end
  return n;
}

// --- deduced_return_with_temporary_in_return.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  ~C();
  auto Get() const -> int;
  static auto Make() -> C;
};
''';

fn Deduced[template T: type](unused ref a: T) -> auto {
  //@dump-sem-ir-begin
  return T.Make().Get();
  //@dump-sem-ir-end
}

fn F(ref c: Cpp.C) -> i32 {
  //@dump-sem-ir-begin
  let n: i32 = Deduced(ref c);
  //@dump-sem-ir-end
  return n;
}

// --- discarded_temporary_destroyed.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  ~C();
  auto Get() const -> int;
  static auto Make() -> C;
};
''';

fn Concrete() {
  //@dump-sem-ir-begin
  Cpp.C.Make();
  //@dump-sem-ir-end
}

fn Discard[template T: type](unused ref a: T) {
  //@dump-sem-ir-begin
  T.Make();
  //@dump-sem-ir-end
}

fn MemberOfTemporary[template T: type](unused ref a: T) {
  //@dump-sem-ir-begin
  T.Make().Get();
  //@dump-sem-ir-end
}

fn F(ref c: Cpp.C) {
  Discard(ref c);
  MemberOfTemporary(ref c);
}

// CHECK:STDOUT: --- deduced_return_formed_in_caller.carbon = $deduced_return_formed_in_caller
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.f66dc0.1: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.d9fe7a.1: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.e68: type = pattern_type %T.d9fe7a.1 [template]
// CHECK:STDOUT:   %a.param_patt.54b: %pattern_type.e68 = ref_param_pattern [template]
// CHECK:STDOUT:   %a.patt.32f: %pattern_type.e68 = wrapper_binding_pattern a, %a.param_patt.54b [template]
// CHECK:STDOUT:   %Deduced.type: type = fn_type @Deduced [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Deduced: %Deduced.type = struct_value () [concrete]
// CHECK:STDOUT:   %.695: type = type_of_inst @Deduced.%Make [template]
// CHECK:STDOUT:   %.e6b: %.695 = splice_inst @Deduced.%Make [template]
// CHECK:STDOUT:   %.5e1: type = type_of_inst @Deduced.%.loc18_10.3 [template]
// CHECK:STDOUT:   %.03f: %.5e1 = splice_inst @Deduced.%.loc18_10.3 [template]
// CHECK:STDOUT:   %.1c31c2.1: type = type_of_inst @Deduced.%Get.loc18 [template]
// CHECK:STDOUT:   %.3a7b25.1: %.1c31c2.1 = splice_inst @Deduced.%Get.loc18 [template]
// CHECK:STDOUT:   %.c54775.1: type = type_of_inst @Deduced.%.loc18_16.5 [template]
// CHECK:STDOUT:   %.4247b2.1: %.c54775.1 = splice_inst @Deduced.%.loc18_16.5 [template]
// CHECK:STDOUT:   %require_complete.804eef.1: <witness> = require_complete_type %.c54775.1 [template]
// CHECK:STDOUT:   %.a6e: %.c54775.1 = splice_inst @Deduced.%.loc18_16.8 [template]
// CHECK:STDOUT:   %.f45: %empty_tuple.type = splice_inst @Deduced.%.loc18_16.10 [template]
// CHECK:STDOUT:   %.c54775.2: type = type_of_inst @Deduced.%.loc20_16.4 [template]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %pattern_type.bbc: type = pattern_type %C [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %.265: type = custom_layout_type {size=1, align=1} [concrete]
// CHECK:STDOUT:   %complete_type.d47: <witness> = complete_type_witness %.265 [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %n.patt: %pattern_type.d94 = value_binding_pattern n [concrete]
// CHECK:STDOUT:   %a.param_patt.500: %pattern_type.bbc = ref_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.80b: %pattern_type.bbc = wrapper_binding_pattern a, %a.param_patt.500 [concrete]
// CHECK:STDOUT:   %Deduced.specific_fn: <specific function> = specific_function %Deduced, @Deduced(%C) [concrete]
// CHECK:STDOUT:   %C.Make.cpp_overload_set.type: type = cpp_overload_set_type @C.Make.cpp_overload_set [concrete]
// CHECK:STDOUT:   %C.Make.cpp_overload_set.value: %C.Make.cpp_overload_set.type = cpp_overload_set_value @C.Make.cpp_overload_set [concrete]
// CHECK:STDOUT:   %inst.name_ref: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %Make.ref: %C.Make.cpp_overload_set.type = name_ref Make, imports.%C.Make.cpp_overload_set.value [concrete = %C.Make.cpp_overload_set.value]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ptr.0a2: type = ptr_type %C [concrete]
// CHECK:STDOUT:   %Make__carbon_thunk.type: type = fn_type @Make__carbon_thunk [concrete]
// CHECK:STDOUT:   %Make__carbon_thunk: %Make__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.f75: init %C = splice_block %.9a2 {
// CHECK:STDOUT:       %.126: ref %C = temporary_storage
// CHECK:STDOUT:       %addr: %ptr.0a2 = addr_of %.126
// CHECK:STDOUT:       %Make__carbon_thunk.call: init %empty_tuple.type = call imports.%Make__carbon_thunk.decl(%addr)
// CHECK:STDOUT:       %.9a2: init %C to %.126 = mark_in_place_init %Make__carbon_thunk.call
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %C.Get.cpp_overload_set.type: type = cpp_overload_set_type @C.Get.cpp_overload_set [concrete]
// CHECK:STDOUT:   %C.Get.cpp_overload_set.value: %C.Get.cpp_overload_set.type = cpp_overload_set_value @C.Get.cpp_overload_set [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.f06: <bound method> = splice_block %bound_method.b90 {
// CHECK:STDOUT:       %Get.ref.612232.2: %C.Get.cpp_overload_set.type = name_ref Get, imports.%C.Get.cpp_overload_set.value [concrete = %C.Get.cpp_overload_set.value]
// CHECK:STDOUT:       %.d6b: ref %C = temporary %.126, %.f75
// CHECK:STDOUT:       %bound_method.b90: <bound method> = bound_method %.d6b, %Get.ref.612232.2
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Get__carbon_thunk.type: type = fn_type @Get__carbon_thunk [concrete]
// CHECK:STDOUT:   %Get__carbon_thunk: %Get__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.238: init %i32 = splice_block %Get__carbon_thunk.call.693 {
// CHECK:STDOUT:       %.0e5: %C = acquire_value %.d6b
// CHECK:STDOUT:       %Get__carbon_thunk.call.693: init %i32 = call imports.%Get__carbon_thunk.decl(%.0e5)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.01e: init %i32 = splice_block %.238 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %C.cpp_destructor.type: type = fn_type @C.cpp_destructor [concrete]
// CHECK:STDOUT:   %C.cpp_destructor: %C.cpp_destructor.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.62e: <witness> = custom_witness (%C.cpp_destructor), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.b17: %SubobjectDestroy.type = facet_value %C, (%custom_witness.62e) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.dc9: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.b17) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c15dbc.1: %Destroy.type = facet_value %C, (%custom_witness.62e, %DestroyImpl.impl_witness.dc9) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.5: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.17d: init %empty_tuple.type = splice_block %SelfDestruct.call {
// CHECK:STDOUT:       %Destroy.facet.c15dbc.2: %Destroy.type = facet_value %C, (%custom_witness.62e, %DestroyImpl.impl_witness.dc9) [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       %.1467f8.1: %Destroy.type = converted %C, %Destroy.facet.c15dbc.2 [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       %Destroy.facet.c15dbc.3: %Destroy.type = facet_value %C, (%custom_witness.62e, %DestroyImpl.impl_witness.dc9) [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       %.1467f8.2: %Destroy.type = converted %C, %Destroy.facet.c15dbc.3 [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn.682aee.2(%.d6b)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.6: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ef3: <bound method> = splice_block %bound_method.e19 {
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.7: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.150: init %i32 = splice_block %Get__carbon_thunk.call.410 {
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.8: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.1: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.9: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.57e: init %i32 = splice_block %.150 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.10: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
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
// CHECK:STDOUT:   %Core.import_ref.25a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.25a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Deduced(%T.loc16_22.2: type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Make: <instruction> = access_member_action %T.ref.loc18, Make [template]
// CHECK:STDOUT:   %.loc18_4.3: type = type_of_inst %Make [template = %.loc18_4.3 (constants.%.695)]
// CHECK:STDOUT:   %.loc18_4.4: @Deduced.%.loc18_4.3 (%.695) = splice_inst %Make [template = %.loc18_4.4 (constants.%.e6b)]
// CHECK:STDOUT:   %.loc18_10.3: <instruction> = call_action (%.loc18_4.2), false [template]
// CHECK:STDOUT:   %.loc18_10.4: type = type_of_inst %.loc18_10.3 [template = %.loc18_10.4 (constants.%.5e1)]
// CHECK:STDOUT:   %.loc18_10.5: @Deduced.%.loc18_10.4 (%.5e1) = splice_inst %.loc18_10.3 [template = %.loc18_10.5 (constants.%.03f)]
// CHECK:STDOUT:   %Get.loc18: <instruction> = access_member_action %.loc18_10.2, Get [template]
// CHECK:STDOUT:   %.loc18_11.3: type = type_of_inst %Get.loc18 [template = %.loc18_11.3 (constants.%.1c31c2.1)]
// CHECK:STDOUT:   %.loc18_11.4: @Deduced.%.loc18_11.3 (%.1c31c2.1) = splice_inst %Get.loc18 [template = %.loc18_11.4 (constants.%.3a7b25.1)]
// CHECK:STDOUT:   %.loc18_16.5: <instruction> = call_action (%.loc18_11.2), false [template]
// CHECK:STDOUT:   %.loc18_16.6: type = type_of_inst %.loc18_16.5 [template = %.loc18_16.6 (constants.%.c54775.1)]
// CHECK:STDOUT:   %.loc18_16.7: @Deduced.%.loc18_16.6 (%.c54775.1) = splice_inst %.loc18_16.5 [template = %.loc18_16.7 (constants.%.4247b2.1)]
// CHECK:STDOUT:   %require_complete.loc18: <witness> = require_complete_type %.loc18_16.6 [template = %require_complete.loc18 (constants.%require_complete.804eef.1)]
// CHECK:STDOUT:   %.loc18_16.8: <instruction> = convert_to_category_action %.loc18_16.2, discarded [template]
// CHECK:STDOUT:   %.loc18_16.9: @Deduced.%.loc18_16.6 (%.c54775.1) = splice_inst %.loc18_16.8 [template = %.loc18_16.9 (constants.%.a6e)]
// CHECK:STDOUT:   %.loc18_16.10: <instruction> = destroy_temporaries_action (%.loc18_16.8, %.loc18_16.5, %Get.loc18, %.loc18_10.3, %Make), invalid [template]
// CHECK:STDOUT:   %.loc18_16.11: %empty_tuple.type = splice_inst %.loc18_16.10 [template = %.loc18_16.11 (constants.%.f45)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: ref @Deduced.%T.loc16_22.1 (%T.d9fe7a.1)) -> out %return.param: @Deduced.%.loc20_16.5 (%.c54775.2) [deduced] {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %T.ref.loc18: type = name_ref T, %T.loc16_22.2 [template = %T.loc16_22.1 (constants.%T.d9fe7a.1)]
// CHECK:STDOUT:     %.loc18_4.1: type = type_of_inst %Make [template = %.loc18_4.3 (constants.%.695)]
// CHECK:STDOUT:     %.loc18_4.2: @Deduced.%.loc18_4.3 (%.695) = splice_inst %Make [template = %.loc18_4.4 (constants.%.e6b)]
// CHECK:STDOUT:     %.loc18_10.1: type = type_of_inst %.loc18_10.3 [template = %.loc18_10.4 (constants.%.5e1)]
// CHECK:STDOUT:     %.loc18_10.2: @Deduced.%.loc18_10.4 (%.5e1) = splice_inst %.loc18_10.3 [template = %.loc18_10.5 (constants.%.03f)]
// CHECK:STDOUT:     %.loc18_11.1: type = type_of_inst %Get.loc18 [template = %.loc18_11.3 (constants.%.1c31c2.1)]
// CHECK:STDOUT:     %.loc18_11.2: @Deduced.%.loc18_11.3 (%.1c31c2.1) = splice_inst %Get.loc18 [template = %.loc18_11.4 (constants.%.3a7b25.1)]
// CHECK:STDOUT:     %.loc18_16.1: type = type_of_inst %.loc18_16.5 [template = %.loc18_16.6 (constants.%.c54775.1)]
// CHECK:STDOUT:     %.loc18_16.2: @Deduced.%.loc18_16.6 (%.c54775.1) = splice_inst %.loc18_16.5 [template = %.loc18_16.7 (constants.%.4247b2.1)]
// CHECK:STDOUT:     %.loc18_16.3: @Deduced.%.loc18_16.6 (%.c54775.1) = splice_inst %.loc18_16.8 [template = %.loc18_16.9 (constants.%.a6e)]
// CHECK:STDOUT:     %.loc18_16.4: %empty_tuple.type = splice_inst %.loc18_16.10 [template = %.loc18_16.11 (constants.%.f45)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%c.param: ref %C) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Deduced.ref: %Deduced.type = name_ref Deduced, file.%Deduced.decl [concrete = constants.%Deduced]
// CHECK:STDOUT:   %c.ref: ref %C = name_ref c, %c
// CHECK:STDOUT:   %.loc25_24: %C = ref_tag %c.ref
// CHECK:STDOUT:   %Deduced.specific_fn: <specific function> = specific_function %Deduced.ref, @Deduced(constants.%C) [concrete = constants.%Deduced.specific_fn]
// CHECK:STDOUT:   %Deduced.call: init %i32 = call %Deduced.specific_fn(%c.ref)
// CHECK:STDOUT:   %.loc25_29.1: %i32 = value_of_initializer %Deduced.call
// CHECK:STDOUT:   %.loc25_29.2: %i32 = converted %Deduced.call, %.loc25_29.1
// CHECK:STDOUT:   %i32.loc25: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %n: %i32 = wrapper_binding n, %.loc25_29.2
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %n.patt: %pattern_type.d94 = value_binding_pattern n [concrete = constants.%n.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc18_16.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc18_16.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Deduced(constants.%T.d9fe7a.1) {
// CHECK:STDOUT:   %T.patt.loc16_22.2 => constants.%T.patt.f66dc0.1
// CHECK:STDOUT:   %T.loc16_22.1 => constants.%T.d9fe7a.1
// CHECK:STDOUT:   %pattern_type.loc16 => constants.%pattern_type.e68
// CHECK:STDOUT:   %a.param_patt.loc16_35.2 => constants.%a.param_patt.54b
// CHECK:STDOUT:   %a.patt.loc16_35.2 => constants.%a.patt.32f
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Deduced(constants.%C) {
// CHECK:STDOUT:   %T.patt.loc16_22.2 => constants.%T.patt.f66dc0.1
// CHECK:STDOUT:   %T.loc16_22.1 => constants.%C
// CHECK:STDOUT:   %pattern_type.loc16 => constants.%pattern_type.bbc
// CHECK:STDOUT:   %a.param_patt.loc16_35.2 => constants.%a.param_patt.500
// CHECK:STDOUT:   %a.patt.loc16_35.2 => constants.%a.patt.80b
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc16 => constants.%complete_type.d47
// CHECK:STDOUT:   %Make => constants.%inst.name_ref
// CHECK:STDOUT:   %.loc18_4.3 => constants.%C.Make.cpp_overload_set.type
// CHECK:STDOUT:   %.loc18_4.4 => constants.%C.Make.cpp_overload_set.value
// CHECK:STDOUT:   %.loc18_10.3 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc18_10.4 => constants.%C
// CHECK:STDOUT:   %.loc18_10.5 => <not constant>
// CHECK:STDOUT:   %Get.loc18 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc18_11.3 => <bound method>
// CHECK:STDOUT:   %.loc18_11.4 => <not constant>
// CHECK:STDOUT:   %.loc18_16.5 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc18_16.6 => constants.%i32
// CHECK:STDOUT:   %.loc18_16.7 => <not constant>
// CHECK:STDOUT:   %require_complete.loc18 => constants.%complete_type.f8a
// CHECK:STDOUT:   %.loc18_16.8 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc18_16.9 => <not constant>
// CHECK:STDOUT:   %.loc18_16.10 => constants.%inst.splice_block.426619.5
// CHECK:STDOUT:   %.loc18_16.11 => <not constant>
// CHECK:STDOUT:   %Get.loc20 => constants.%inst.splice_block.426619.6
// CHECK:STDOUT:   %.loc20_11.3 => <bound method>
// CHECK:STDOUT:   %.loc20_11.4 => <not constant>
// CHECK:STDOUT:   %.loc20_16.4 => constants.%inst.splice_block.426619.7
// CHECK:STDOUT:   %.loc20_16.5 => constants.%i32
// CHECK:STDOUT:   %.loc20_16.6 => <not constant>
// CHECK:STDOUT:   %.loc20_16.7 => constants.%inst.splice_block.426619.8
// CHECK:STDOUT:   %.loc20_16.8 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc20_16.9 => constants.%.0b3
// CHECK:STDOUT:   %pattern_type.loc20 => constants.%pattern_type.d94
// CHECK:STDOUT:   %return.param_patt.loc20_16.2 => constants.%return.param_patt.299
// CHECK:STDOUT:   %return.patt.loc20_16.2 => constants.%return.patt.6fa
// CHECK:STDOUT:   %require_complete.loc20 => constants.%complete_type.f8a
// CHECK:STDOUT:   %.loc20_17.4 => constants.%inst.splice_block.426619.9
// CHECK:STDOUT:   %.loc20_17.5 => <not constant>
// CHECK:STDOUT:   %.loc20_17.6 => constants.%inst.splice_block.426619.10
// CHECK:STDOUT:   %.loc20_17.7 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- deduced_return_formed_in_condition.carbon = $deduced_return_formed_in_condition
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Deduced.type: type = fn_type @Deduced [concrete]
// CHECK:STDOUT:   %Deduced: %Deduced.type = struct_value () [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Int.f670f2.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Deduced.specific_fn: <specific function> = specific_function %Deduced, @Deduced(%C) [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %EqWith.type.a25: type = facet_type <@EqWith, @EqWith(Core.IntLiteral)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.7163d0.1: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.f670f2.1)> [symbolic]
// CHECK:STDOUT:   %T.51d: %ImplicitAs.type.7163d0.1 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.b7a36e.1: type = fn_type @Int.as.EqWith.impl.Equal.2, @Int.as.EqWith.impl.959(%N, %T.51d) [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.7347e8.1: %Int.as.EqWith.impl.Equal.type.b7a36e.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.b7a36e.2: type = fn_type @Int.as.EqWith.impl.Equal.3, @Int.as.EqWith.impl.959(%N, %T.51d) [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.7347e8.2: %Int.as.EqWith.impl.Equal.type.b7a36e.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0da(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.196: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.196) [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.413: <witness> = impl_witness imports.%EqWith.impl_witness_table.8be, @Int.as.EqWith.impl.959(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %EqWith.facet.2fa: %EqWith.type.a25 = facet_value %i32, (%EqWith.impl_witness.413) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.2b5: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(Core.IntLiteral, %EqWith.facet.2fa) [concrete]
// CHECK:STDOUT:   %.9eb: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.2b5, %EqWith.facet.2fa [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.b50576.1: type = fn_type @Int.as.EqWith.impl.Equal.3, @Int.as.EqWith.impl.959(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.f0d628.1: %Int.as.EqWith.impl.Equal.type.b50576.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.b50576.2: type = fn_type @Int.as.EqWith.impl.Equal.2, @Int.as.EqWith.impl.959(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.f0d628.2: %Int.as.EqWith.impl.Equal.type.b50576.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.specific_fn.998a4a.1: <specific function> = specific_function %Int.as.EqWith.impl.Equal.f0d628.2, @Int.as.EqWith.impl.Equal.2(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.specific_fn.998a4a.2: <specific function> = specific_function %Int.as.EqWith.impl.Equal.f0d628.1, @Int.as.EqWith.impl.Equal.3(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.3a0: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.be9: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.3a0, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.121: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.d74: @Int.as.EqWith.impl.959.%Int.as.EqWith.impl.Equal.type.2 (%Int.as.EqWith.impl.Equal.type.b7a36e.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.EqWith.impl.959.%Int.as.EqWith.impl.Equal.2 (constants.%Int.as.EqWith.impl.Equal.7347e8.1)]
// CHECK:STDOUT:   %Core.import_ref.c33 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.8be = impl_witness_table (%Core.import_ref.d74, %Core.import_ref.c33), @Int.as.EqWith.impl.959 [concrete]
// CHECK:STDOUT:   %Core.Equal.f30: @Int.as.EqWith.impl.959.%Int.as.EqWith.impl.Equal.type.1 (%Int.as.EqWith.impl.Equal.type.b7a36e.2) = import_ref Core//prelude/types/int, Equal, loaded [symbolic = @Int.as.EqWith.impl.959.%Int.as.EqWith.impl.Equal.1 (constants.%Int.as.EqWith.impl.Equal.7347e8.2)]
// CHECK:STDOUT:   %Core.import_ref.6f5: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%c.param: ref %C) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Deduced.ref: %Deduced.type = name_ref Deduced, file.%Deduced.decl [concrete = constants.%Deduced]
// CHECK:STDOUT:   %c.ref: ref %C = name_ref c, %c
// CHECK:STDOUT:   %.loc20_15: %C = ref_tag %c.ref
// CHECK:STDOUT:   %Deduced.specific_fn: <specific function> = specific_function %Deduced.ref, @Deduced(constants.%C) [concrete = constants.%Deduced.specific_fn]
// CHECK:STDOUT:   %Deduced.call: init %i32 = call %Deduced.specific_fn(%c.ref)
// CHECK:STDOUT:   %int_1.loc20: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc20_22: %.9eb = impl_witness_access constants.%EqWith.impl_witness.413, element0 [concrete = constants.%Int.as.EqWith.impl.Equal.f0d628.2]
// CHECK:STDOUT:   %bound_method.loc20_22.1: <bound method> = bound_method %Deduced.call, %impl.elem0.loc20_22
// CHECK:STDOUT:   %specific_fn.loc20_22: <specific function> = specific_function %impl.elem0.loc20_22, @Int.as.EqWith.impl.Equal.2(constants.%int_32, constants.%ImplicitAs.facet) [concrete = constants.%Int.as.EqWith.impl.Equal.specific_fn.998a4a.1]
// CHECK:STDOUT:   %bound_method.loc20_22.2: <bound method> = bound_method %Deduced.call, %specific_fn.loc20_22
// CHECK:STDOUT:   %.loc20_20.1: %i32 = value_of_initializer %Deduced.call
// CHECK:STDOUT:   %.loc20_20.2: %i32 = converted %Deduced.call, %.loc20_20.1
// CHECK:STDOUT:   %.loc20_22: %Int.as.EqWith.impl.Equal.type.b50576.1 = specific_constant imports.%Core.Equal.f30, @Int.as.EqWith.impl.959(constants.%int_32, constants.%ImplicitAs.facet) [concrete = constants.%Int.as.EqWith.impl.Equal.f0d628.1]
// CHECK:STDOUT:   %Equal.ref: %Int.as.EqWith.impl.Equal.type.b50576.1 = name_ref Equal, %.loc20_22 [concrete = constants.%Int.as.EqWith.impl.Equal.f0d628.1]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.bound: <bound method> = bound_method %.loc20_20.2, %Equal.ref
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.specific_fn: <specific function> = specific_function %Equal.ref, @Int.as.EqWith.impl.Equal.3(constants.%int_32, constants.%ImplicitAs.facet) [concrete = constants.%Int.as.EqWith.impl.Equal.specific_fn.998a4a.2]
// CHECK:STDOUT:   %bound_method.loc20_22.3: <bound method> = bound_method %.loc20_20.2, %Int.as.EqWith.impl.Equal.specific_fn
// CHECK:STDOUT:   %impl.elem0.loc20_25: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc20_25.1: <bound method> = bound_method %int_1.loc20, %impl.elem0.loc20_25 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21]
// CHECK:STDOUT:   %specific_fn.loc20_25: <specific function> = specific_function %impl.elem0.loc20_25, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc20_25.2: <bound method> = bound_method %int_1.loc20, %specific_fn.loc20_25 [concrete = constants.%bound_method.121]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc20: init %i32 = call %bound_method.loc20_25.2(%int_1.loc20) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc20_25.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc20 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc20_25.2: %i32 = converted %int_1.loc20, %.loc20_25.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc20_22.3(%.loc20_20.2, %.loc20_25.2)
// CHECK:STDOUT:   %.loc20_26.1: bool = value_of_initializer %Int.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc20_26.2: bool = converted %Int.as.EqWith.impl.Equal.call, %.loc20_26.1
// CHECK:STDOUT:   if %.loc20_26.2 br !if.then else br !if.else
// CHECK:STDOUT:
// CHECK:STDOUT: !if.then:
// CHECK:STDOUT:   %int_1.loc21: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc21: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc21_13.1: <bound method> = bound_method %int_1.loc21, %impl.elem0.loc21 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21]
// CHECK:STDOUT:   %specific_fn.loc21: <specific function> = specific_function %impl.elem0.loc21, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc21_13.2: <bound method> = bound_method %int_1.loc21, %specific_fn.loc21 [concrete = constants.%bound_method.121]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc21: init %i32 = call %bound_method.loc21_13.2(%int_1.loc21) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc21: init %i32 = converted %int_1.loc21, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc21 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   return %.loc21
// CHECK:STDOUT:
// CHECK:STDOUT: !if.else:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc20(%self.param: ref bool) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- nested_deduced_return.carbon = $nested_deduced_return
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Outer.type: type = fn_type @Outer [concrete]
// CHECK:STDOUT:   %Outer: %Outer.type = struct_value () [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %n.patt: %pattern_type.d94 = value_binding_pattern n [concrete]
// CHECK:STDOUT:   %Outer.specific_fn: <specific function> = specific_function %Outer, @Outer(%C) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%c.param: ref %C) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Outer.ref: %Outer.type = name_ref Outer, file.%Outer.decl [concrete = constants.%Outer]
// CHECK:STDOUT:   %c.ref: ref %C = name_ref c, %c
// CHECK:STDOUT:   %.loc26_22: %C = ref_tag %c.ref
// CHECK:STDOUT:   %Outer.specific_fn: <specific function> = specific_function %Outer.ref, @Outer(constants.%C) [concrete = constants.%Outer.specific_fn]
// CHECK:STDOUT:   %Outer.call: init %i32 = call %Outer.specific_fn(%c.ref)
// CHECK:STDOUT:   %.loc26_27.1: %i32 = value_of_initializer %Outer.call
// CHECK:STDOUT:   %.loc26_27.2: %i32 = converted %Outer.call, %.loc26_27.1
// CHECK:STDOUT:   %i32.loc26: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %n: %i32 = wrapper_binding n, %.loc26_27.2
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %n.patt: %pattern_type.d94 = value_binding_pattern n [concrete = constants.%n.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- deduced_return_with_assignment.carbon = $deduced_return_with_assignment
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.f66dc0.1: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.d9fe7a.1: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.e68: type = pattern_type %T.d9fe7a.1 [template]
// CHECK:STDOUT:   %a.param_patt.54b: %pattern_type.e68 = ref_param_pattern [template]
// CHECK:STDOUT:   %a.patt.32f: %pattern_type.e68 = wrapper_binding_pattern a, %a.param_patt.54b [template]
// CHECK:STDOUT:   %AssignDeduced.type: type = fn_type @AssignDeduced [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %AssignDeduced: %AssignDeduced.type = struct_value () [concrete]
// CHECK:STDOUT:   %.695: type = type_of_inst @AssignDeduced.%Make [template]
// CHECK:STDOUT:   %.e6b: %.695 = splice_inst @AssignDeduced.%Make [template]
// CHECK:STDOUT:   %.5e1: type = type_of_inst @AssignDeduced.%.loc16_14.3 [template]
// CHECK:STDOUT:   %.03f: %.5e1 = splice_inst @AssignDeduced.%.loc16_14.3 [template]
// CHECK:STDOUT:   %.a73: type = type_of_inst @AssignDeduced.%.loc16_5.5 [template]
// CHECK:STDOUT:   %.96e: %.a73 = splice_inst @AssignDeduced.%.loc16_5.5 [template]
// CHECK:STDOUT:   %require_complete.cda: <witness> = require_complete_type %.a73 [template]
// CHECK:STDOUT:   %.eab: %.a73 = splice_inst @AssignDeduced.%.loc16_5.8 [template]
// CHECK:STDOUT:   %.586: %empty_tuple.type = splice_inst @AssignDeduced.%.loc16_5.10 [template]
// CHECK:STDOUT:   %.c54: type = type_of_inst @AssignDeduced.%.loc18_16.4 [template]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %pattern_type.bbc: type = pattern_type %C [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %.265: type = custom_layout_type {size=1, align=1} [concrete]
// CHECK:STDOUT:   %complete_type.d47: <witness> = complete_type_witness %.265 [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %n.patt: %pattern_type.d94 = value_binding_pattern n [concrete]
// CHECK:STDOUT:   %a.param_patt.500: %pattern_type.bbc = ref_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.80b: %pattern_type.bbc = wrapper_binding_pattern a, %a.param_patt.500 [concrete]
// CHECK:STDOUT:   %AssignDeduced.specific_fn: <specific function> = specific_function %AssignDeduced, @AssignDeduced(%C) [concrete]
// CHECK:STDOUT:   %C.Make.cpp_overload_set.type: type = cpp_overload_set_type @C.Make.cpp_overload_set [concrete]
// CHECK:STDOUT:   %C.Make.cpp_overload_set.value: %C.Make.cpp_overload_set.type = cpp_overload_set_value @C.Make.cpp_overload_set [concrete]
// CHECK:STDOUT:   %inst.name_ref: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %Make.ref: %C.Make.cpp_overload_set.type = name_ref Make, imports.%C.Make.cpp_overload_set.value [concrete = %C.Make.cpp_overload_set.value]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ptr.0a2: type = ptr_type %C [concrete]
// CHECK:STDOUT:   %Make__carbon_thunk.type: type = fn_type @Make__carbon_thunk [concrete]
// CHECK:STDOUT:   %Make__carbon_thunk: %Make__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.f75: init %C = splice_block %.9a2 {
// CHECK:STDOUT:       %.126: ref %C = temporary_storage
// CHECK:STDOUT:       %addr.e15: %ptr.0a2 = addr_of %.126
// CHECK:STDOUT:       %Make__carbon_thunk.call: init %empty_tuple.type = call imports.%Make__carbon_thunk.decl(%addr.e15)
// CHECK:STDOUT:       %.9a2: init %C to %.126 = mark_in_place_init %Make__carbon_thunk.call
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %const.a57: type = const_type %C [concrete]
// CHECK:STDOUT:   %ptr.0d3: type = ptr_type %const.a57 [concrete]
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.type: type = fn_type @operator_Equal__carbon_thunk [concrete]
// CHECK:STDOUT:   %operator_Equal__carbon_thunk: %operator_Equal__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %C.cpp_destructor.type: type = fn_type @C.cpp_destructor [concrete]
// CHECK:STDOUT:   %C.cpp_destructor: %C.cpp_destructor.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.62e: <witness> = custom_witness (%C.cpp_destructor), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.b17: %SubobjectDestroy.type = facet_value %C, (%custom_witness.62e) [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.dc9: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.b17) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c15dbc.1: %Destroy.type = facet_value %C, (%custom_witness.62e, %DestroyImpl.impl_witness.dc9) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.78f: ref %C = splice_block %operator_Equal__carbon_thunk.call {
// CHECK:STDOUT:       %.b64d49.2: ref %C = specific_inst @AssignDeduced.%a.ref.loc16, @AssignDeduced(%C)
// CHECK:STDOUT:       %.d6b: ref %C = temporary %.126, %.f75
// CHECK:STDOUT:       %.0e5: %C = acquire_value %.d6b
// CHECK:STDOUT:       %.6d1: ref %C = value_as_ref %.0e5
// CHECK:STDOUT:       %addr.280: %ptr.0a2 = addr_of %.6d1
// CHECK:STDOUT:       %.c8b: %ptr.0d3 = as_compatible %addr.280
// CHECK:STDOUT:       %.d4d: %ptr.0d3 = converted %addr.280, %.c8b
// CHECK:STDOUT:       %operator_Equal__carbon_thunk.call: ref %C = call imports.%operator_Equal__carbon_thunk.decl(%.b64d49.2, %.d4d)
// CHECK:STDOUT:       %Destroy.facet.c15dbc.2: %Destroy.type = facet_value %C, (%custom_witness.62e, %DestroyImpl.impl_witness.dc9) [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       %.1467f8.1: %Destroy.type = converted %C, %Destroy.facet.c15dbc.2 [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       %Destroy.facet.c15dbc.3: %Destroy.type = facet_value %C, (%custom_witness.62e, %DestroyImpl.impl_witness.dc9) [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       %.1467f8.2: %Destroy.type = converted %C, %Destroy.facet.c15dbc.3 [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn.682aee.2(%.d6b)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.59f: ref %C = splice_block %.78f {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.1: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.5: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.41c: <bound method> = splice_block %bound_method {
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.6: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.894: init %i32 = splice_block %Get__carbon_thunk.call {
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.7: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.8: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.92b: init %i32 = splice_block %.894 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.9: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.3: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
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
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.decl: %operator_Equal__carbon_thunk.type = fn_decl @operator_Equal__carbon_thunk [concrete = constants.%operator_Equal__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.25a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.25a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @AssignDeduced(%T.loc14_28.2: type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Make: <instruction> = access_member_action %T.ref.loc16, Make [template]
// CHECK:STDOUT:   %.loc16_8.3: type = type_of_inst %Make [template = %.loc16_8.3 (constants.%.695)]
// CHECK:STDOUT:   %.loc16_8.4: @AssignDeduced.%.loc16_8.3 (%.695) = splice_inst %Make [template = %.loc16_8.4 (constants.%.e6b)]
// CHECK:STDOUT:   %.loc16_14.3: <instruction> = call_action (%.loc16_8.2), false [template]
// CHECK:STDOUT:   %.loc16_14.4: type = type_of_inst %.loc16_14.3 [template = %.loc16_14.4 (constants.%.5e1)]
// CHECK:STDOUT:   %.loc16_14.5: @AssignDeduced.%.loc16_14.4 (%.5e1) = splice_inst %.loc16_14.3 [template = %.loc16_14.5 (constants.%.03f)]
// CHECK:STDOUT:   %.loc16_5.5: <instruction> = assign_action %a.ref.loc16, %.loc16_14.2 [template]
// CHECK:STDOUT:   %.loc16_5.6: type = type_of_inst %.loc16_5.5 [template = %.loc16_5.6 (constants.%.a73)]
// CHECK:STDOUT:   %.loc16_5.7: @AssignDeduced.%.loc16_5.6 (%.a73) = splice_inst %.loc16_5.5 [template = %.loc16_5.7 (constants.%.96e)]
// CHECK:STDOUT:   %require_complete.loc16: <witness> = require_complete_type %.loc16_5.6 [template = %require_complete.loc16 (constants.%require_complete.cda)]
// CHECK:STDOUT:   %.loc16_5.8: <instruction> = convert_to_category_action %.loc16_5.2, discarded [template]
// CHECK:STDOUT:   %.loc16_5.9: @AssignDeduced.%.loc16_5.6 (%.a73) = splice_inst %.loc16_5.8 [template = %.loc16_5.9 (constants.%.eab)]
// CHECK:STDOUT:   %.loc16_5.10: <instruction> = destroy_temporaries_action (%.loc16_5.8, %.loc16_14.3, %Make), invalid [template]
// CHECK:STDOUT:   %.loc16_5.11: %empty_tuple.type = splice_inst %.loc16_5.10 [template = %.loc16_5.11 (constants.%.586)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: ref @AssignDeduced.%T.loc14_28.1 (%T.d9fe7a.1)) -> out %return.param: @AssignDeduced.%.loc18_16.5 (%.c54) [deduced] {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %a.ref.loc16: ref @AssignDeduced.%T.loc14_28.1 (%T.d9fe7a.1) = name_ref a, %a
// CHECK:STDOUT:     %T.ref.loc16: type = name_ref T, %T.loc14_28.2 [template = %T.loc14_28.1 (constants.%T.d9fe7a.1)]
// CHECK:STDOUT:     %.loc16_8.1: type = type_of_inst %Make [template = %.loc16_8.3 (constants.%.695)]
// CHECK:STDOUT:     %.loc16_8.2: @AssignDeduced.%.loc16_8.3 (%.695) = splice_inst %Make [template = %.loc16_8.4 (constants.%.e6b)]
// CHECK:STDOUT:     %.loc16_14.1: type = type_of_inst %.loc16_14.3 [template = %.loc16_14.4 (constants.%.5e1)]
// CHECK:STDOUT:     %.loc16_14.2: @AssignDeduced.%.loc16_14.4 (%.5e1) = splice_inst %.loc16_14.3 [template = %.loc16_14.5 (constants.%.03f)]
// CHECK:STDOUT:     %.loc16_5.1: type = type_of_inst %.loc16_5.5 [template = %.loc16_5.6 (constants.%.a73)]
// CHECK:STDOUT:     %.loc16_5.2: @AssignDeduced.%.loc16_5.6 (%.a73) = splice_inst %.loc16_5.5 [template = %.loc16_5.7 (constants.%.96e)]
// CHECK:STDOUT:     %.loc16_5.3: @AssignDeduced.%.loc16_5.6 (%.a73) = splice_inst %.loc16_5.8 [template = %.loc16_5.9 (constants.%.eab)]
// CHECK:STDOUT:     %.loc16_5.4: %empty_tuple.type = splice_inst %.loc16_5.10 [template = %.loc16_5.11 (constants.%.586)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%c.param: ref %C) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %AssignDeduced.ref: %AssignDeduced.type = name_ref AssignDeduced, file.%AssignDeduced.decl [concrete = constants.%AssignDeduced]
// CHECK:STDOUT:   %c.ref: ref %C = name_ref c, %c
// CHECK:STDOUT:   %.loc23_30: %C = ref_tag %c.ref
// CHECK:STDOUT:   %AssignDeduced.specific_fn: <specific function> = specific_function %AssignDeduced.ref, @AssignDeduced(constants.%C) [concrete = constants.%AssignDeduced.specific_fn]
// CHECK:STDOUT:   %AssignDeduced.call: init %i32 = call %AssignDeduced.specific_fn(%c.ref)
// CHECK:STDOUT:   %.loc23_35.1: %i32 = value_of_initializer %AssignDeduced.call
// CHECK:STDOUT:   %.loc23_35.2: %i32 = converted %AssignDeduced.call, %.loc23_35.1
// CHECK:STDOUT:   %i32.loc23: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %n: %i32 = wrapper_binding n, %.loc23_35.2
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %n.patt: %pattern_type.d94 = value_binding_pattern n [concrete = constants.%n.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc23_35.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc23_35.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AssignDeduced(constants.%T.d9fe7a.1) {
// CHECK:STDOUT:   %T.patt.loc14_28.2 => constants.%T.patt.f66dc0.1
// CHECK:STDOUT:   %T.loc14_28.1 => constants.%T.d9fe7a.1
// CHECK:STDOUT:   %pattern_type.loc14 => constants.%pattern_type.e68
// CHECK:STDOUT:   %a.param_patt.loc14_41.2 => constants.%a.param_patt.54b
// CHECK:STDOUT:   %a.patt.loc14_41.2 => constants.%a.patt.32f
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AssignDeduced(constants.%C) {
// CHECK:STDOUT:   %T.patt.loc14_28.2 => constants.%T.patt.f66dc0.1
// CHECK:STDOUT:   %T.loc14_28.1 => constants.%C
// CHECK:STDOUT:   %pattern_type.loc14 => constants.%pattern_type.bbc
// CHECK:STDOUT:   %a.param_patt.loc14_41.2 => constants.%a.param_patt.500
// CHECK:STDOUT:   %a.patt.loc14_41.2 => constants.%a.patt.80b
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc14 => constants.%complete_type.d47
// CHECK:STDOUT:   %Make => constants.%inst.name_ref
// CHECK:STDOUT:   %.loc16_8.3 => constants.%C.Make.cpp_overload_set.type
// CHECK:STDOUT:   %.loc16_8.4 => constants.%C.Make.cpp_overload_set.value
// CHECK:STDOUT:   %.loc16_14.3 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc16_14.4 => constants.%C
// CHECK:STDOUT:   %.loc16_14.5 => <not constant>
// CHECK:STDOUT:   %.loc16_5.5 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc16_5.6 => constants.%C
// CHECK:STDOUT:   %.loc16_5.7 => <not constant>
// CHECK:STDOUT:   %require_complete.loc16 => constants.%complete_type.d47
// CHECK:STDOUT:   %.loc16_5.8 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc16_5.9 => <not constant>
// CHECK:STDOUT:   %.loc16_5.10 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc16_5.11 => constants.%empty_tuple
// CHECK:STDOUT:   %Get => constants.%inst.splice_block.426619.5
// CHECK:STDOUT:   %.loc18_11.3 => <bound method>
// CHECK:STDOUT:   %.loc18_11.4 => <not constant>
// CHECK:STDOUT:   %.loc18_16.4 => constants.%inst.splice_block.426619.6
// CHECK:STDOUT:   %.loc18_16.5 => constants.%i32
// CHECK:STDOUT:   %.loc18_16.6 => <not constant>
// CHECK:STDOUT:   %.loc18_16.7 => constants.%inst.splice_block.426619.7
// CHECK:STDOUT:   %.loc18_16.8 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc18_16.9 => constants.%.0b3
// CHECK:STDOUT:   %pattern_type.loc18 => constants.%pattern_type.d94
// CHECK:STDOUT:   %return.param_patt.loc18_16.2 => constants.%return.param_patt.299
// CHECK:STDOUT:   %return.patt.loc18_16.2 => constants.%return.patt.6fa
// CHECK:STDOUT:   %require_complete.loc18 => constants.%complete_type.f8a
// CHECK:STDOUT:   %.loc18_17.4 => constants.%inst.splice_block.426619.8
// CHECK:STDOUT:   %.loc18_17.5 => <not constant>
// CHECK:STDOUT:   %.loc18_17.6 => constants.%inst.splice_block.426619.9
// CHECK:STDOUT:   %.loc18_17.7 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- caller_temporary_in_same_statement.carbon = $caller_temporary_in_same_statement
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Deduced.type: type = fn_type @Deduced [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Deduced: %Deduced.type = struct_value () [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %n.patt: %pattern_type.d94 = value_binding_pattern n [concrete]
// CHECK:STDOUT:   %C.Make.cpp_overload_set.type: type = cpp_overload_set_type @C.Make.cpp_overload_set [concrete]
// CHECK:STDOUT:   %C.Make.cpp_overload_set.value: %C.Make.cpp_overload_set.type = cpp_overload_set_value @C.Make.cpp_overload_set [concrete]
// CHECK:STDOUT:   %ptr.0a2: type = ptr_type %C [concrete]
// CHECK:STDOUT:   %Make__carbon_thunk.type: type = fn_type @Make__carbon_thunk [concrete]
// CHECK:STDOUT:   %Make__carbon_thunk: %Make__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %C.Get.cpp_overload_set.type: type = cpp_overload_set_type @C.Get.cpp_overload_set [concrete]
// CHECK:STDOUT:   %C.Get.cpp_overload_set.value: %C.Get.cpp_overload_set.type = cpp_overload_set_value @C.Get.cpp_overload_set [concrete]
// CHECK:STDOUT:   %Get__carbon_thunk.type: type = fn_type @Get__carbon_thunk [concrete]
// CHECK:STDOUT:   %Get__carbon_thunk: %Get__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %Deduced.specific_fn: <specific function> = specific_function %Deduced, @Deduced(%C) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %C.cpp_destructor.type: type = fn_type @C.cpp_destructor [concrete]
// CHECK:STDOUT:   %C.cpp_destructor: %C.cpp_destructor.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.62e: <witness> = custom_witness (%C.cpp_destructor), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.b17: %SubobjectDestroy.type = facet_value %C, (%custom_witness.62e) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.dc9: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.b17) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c15dbc.1: %Destroy.type = facet_value %C, (%custom_witness.62e, %DestroyImpl.impl_witness.dc9) [concrete]
// CHECK:STDOUT:   %AddWith.type.5d6: type = facet_type <@AddWith, @AddWith(%i32)> [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.bd5: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.05a(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.339: %Int.as.AddWith.impl.Op.type.bd5 = struct_value () [symbolic]
// CHECK:STDOUT:   %AddWith.impl_witness.abf: <witness> = impl_witness imports.%AddWith.impl_witness_table.f9e, @Int.as.AddWith.impl.05a(%int_32) [concrete]
// CHECK:STDOUT:   %AddWith.facet.c42: %AddWith.type.5d6 = facet_value %i32, (%AddWith.impl_witness.abf) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.471: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%i32, %AddWith.facet.c42) [concrete]
// CHECK:STDOUT:   %.1f1: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.471, %AddWith.facet.c42 [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.85f: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.05a(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.e4c: %Int.as.AddWith.impl.Op.type.85f = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.453: <specific function> = specific_function %Int.as.AddWith.impl.Op.e4c, @Int.as.AddWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .C = %C.decl
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %C.decl: type = class_decl @C [concrete = constants.%C] {} {}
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
// CHECK:STDOUT:   %Core.import_ref.25a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.25a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.770450.1 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.622: @Int.as.AddWith.impl.05a.%Int.as.AddWith.impl.Op.type (%Int.as.AddWith.impl.Op.type.bd5) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.05a.%Int.as.AddWith.impl.Op (constants.%Int.as.AddWith.impl.Op.339)]
// CHECK:STDOUT:   %AddWith.impl_witness_table.f9e = impl_witness_table (%Core.import_ref.770450.1, %Core.import_ref.622), @Int.as.AddWith.impl.05a [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%c.param: ref %C) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Cpp.ref.loc22: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %C.ref.loc22: type = name_ref C, imports.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:   %Make.ref: %C.Make.cpp_overload_set.type = name_ref Make, imports.%C.Make.cpp_overload_set.value [concrete = constants.%C.Make.cpp_overload_set.value]
// CHECK:STDOUT:   %.loc22_27.1: ref %C = temporary_storage
// CHECK:STDOUT:   %addr: %ptr.0a2 = addr_of %.loc22_27.1
// CHECK:STDOUT:   %Make__carbon_thunk.call: init %empty_tuple.type = call imports.%Make__carbon_thunk.decl(%addr)
// CHECK:STDOUT:   %.loc22_27.2: init %C to %.loc22_27.1 = mark_in_place_init %Make__carbon_thunk.call
// CHECK:STDOUT:   %Get.ref: %C.Get.cpp_overload_set.type = name_ref Get, imports.%C.Get.cpp_overload_set.value [concrete = constants.%C.Get.cpp_overload_set.value]
// CHECK:STDOUT:   %.loc22_27.3: ref %C = temporary %.loc22_27.1, %.loc22_27.2
// CHECK:STDOUT:   %bound_method.loc22_28: <bound method> = bound_method %.loc22_27.3, %Get.ref
// CHECK:STDOUT:   %.loc22_27.4: %C = acquire_value %.loc22_27.3
// CHECK:STDOUT:   %Get__carbon_thunk.call: init %i32 = call imports.%Get__carbon_thunk.decl(%.loc22_27.4)
// CHECK:STDOUT:   %Deduced.ref: %Deduced.type = name_ref Deduced, file.%Deduced.decl [concrete = constants.%Deduced]
// CHECK:STDOUT:   %c.ref: ref %C = name_ref c, %c
// CHECK:STDOUT:   %.loc22_45: %C = ref_tag %c.ref
// CHECK:STDOUT:   %Deduced.specific_fn: <specific function> = specific_function %Deduced.ref, @Deduced(constants.%C) [concrete = constants.%Deduced.specific_fn]
// CHECK:STDOUT:   %Deduced.call: init %i32 = call %Deduced.specific_fn(%c.ref)
// CHECK:STDOUT:   %impl.elem1: %.1f1 = impl_witness_access constants.%AddWith.impl_witness.abf, element1 [concrete = constants.%Int.as.AddWith.impl.Op.e4c]
// CHECK:STDOUT:   %bound_method.loc22_35.1: <bound method> = bound_method %Get__carbon_thunk.call, %impl.elem1
// CHECK:STDOUT:   %specific_fn.loc22: <specific function> = specific_function %impl.elem1, @Int.as.AddWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.453]
// CHECK:STDOUT:   %bound_method.loc22_35.2: <bound method> = bound_method %Get__carbon_thunk.call, %specific_fn.loc22
// CHECK:STDOUT:   %.loc22_33.1: %i32 = value_of_initializer %Get__carbon_thunk.call
// CHECK:STDOUT:   %.loc22_33.2: %i32 = converted %Get__carbon_thunk.call, %.loc22_33.1
// CHECK:STDOUT:   %.loc22_50.1: %i32 = value_of_initializer %Deduced.call
// CHECK:STDOUT:   %.loc22_50.2: %i32 = converted %Deduced.call, %.loc22_50.1
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call: init %i32 = call %bound_method.loc22_35.2(%.loc22_33.2, %.loc22_50.2)
// CHECK:STDOUT:   %.loc22_35.1: %i32 = value_of_initializer %Int.as.AddWith.impl.Op.call
// CHECK:STDOUT:   %.loc22_35.2: %i32 = converted %Int.as.AddWith.impl.Op.call, %.loc22_35.1
// CHECK:STDOUT:   %i32.loc22: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %n: %i32 = wrapper_binding n, %.loc22_35.2
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %n.patt: %pattern_type.d94 = value_binding_pattern n [concrete = constants.%n.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Destroy.facet.loc22_27.1: %Destroy.type = facet_value constants.%C, (constants.%custom_witness.62e, constants.%DestroyImpl.impl_witness.dc9) [concrete = constants.%Destroy.facet.c15dbc.1]
// CHECK:STDOUT:   %.loc22_27.5: %Destroy.type = converted constants.%C, %Destroy.facet.loc22_27.1 [concrete = constants.%Destroy.facet.c15dbc.1]
// CHECK:STDOUT:   %Destroy.facet.loc22_27.2: %Destroy.type = facet_value constants.%C, (constants.%custom_witness.62e, constants.%DestroyImpl.impl_witness.dc9) [concrete = constants.%Destroy.facet.c15dbc.1]
// CHECK:STDOUT:   %.loc22_27.6: %Destroy.type = converted constants.%C, %Destroy.facet.loc22_27.2 [concrete = constants.%Destroy.facet.c15dbc.1]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc22_27.3)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- deduced_return_with_temporary_in_return.carbon = $deduced_return_with_temporary_in_return
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.f66dc0.1: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.d9fe7a.1: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.e68: type = pattern_type %T.d9fe7a.1 [template]
// CHECK:STDOUT:   %a.param_patt.54b: %pattern_type.e68 = ref_param_pattern [template]
// CHECK:STDOUT:   %a.patt.32f: %pattern_type.e68 = wrapper_binding_pattern a, %a.param_patt.54b [template]
// CHECK:STDOUT:   %Deduced.type: type = fn_type @Deduced [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Deduced: %Deduced.type = struct_value () [concrete]
// CHECK:STDOUT:   %.695: type = type_of_inst @Deduced.%Make [template]
// CHECK:STDOUT:   %.e6b: %.695 = splice_inst @Deduced.%Make [template]
// CHECK:STDOUT:   %.5e1: type = type_of_inst @Deduced.%.loc15_17.3 [template]
// CHECK:STDOUT:   %.03f: %.5e1 = splice_inst @Deduced.%.loc15_17.3 [template]
// CHECK:STDOUT:   %.1c3: type = type_of_inst @Deduced.%Get [template]
// CHECK:STDOUT:   %.3a7: %.1c3 = splice_inst @Deduced.%Get [template]
// CHECK:STDOUT:   %.c54: type = type_of_inst @Deduced.%.loc15_23.4 [template]
// CHECK:STDOUT:   %.424: %.c54 = splice_inst @Deduced.%.loc15_23.4 [template]
// CHECK:STDOUT:   %.dbd: %empty_tuple.type = splice_inst @Deduced.%.loc15_23.7 [template]
// CHECK:STDOUT:   %.8f9: Core.Form = init_form %.c54 [template]
// CHECK:STDOUT:   %pattern_type.f15: type = pattern_type %.c54 [template]
// CHECK:STDOUT:   %return.param_patt.ad4: %pattern_type.f15 = out_param_pattern [template]
// CHECK:STDOUT:   %return.patt.2b9: %pattern_type.f15 = return_slot_pattern %return.param_patt.ad4, %.c54 [template]
// CHECK:STDOUT:   %require_complete.804: <witness> = require_complete_type %.c54 [template]
// CHECK:STDOUT:   %.e07: %.c54 = splice_inst @Deduced.%.loc15_24.4 [template]
// CHECK:STDOUT:   %.688: %empty_tuple.type = splice_inst @Deduced.%.loc15_24.6 [template]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %pattern_type.bbc: type = pattern_type %C [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %.265: type = custom_layout_type {size=1, align=1} [concrete]
// CHECK:STDOUT:   %complete_type.d47: <witness> = complete_type_witness %.265 [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %n.patt: %pattern_type.d94 = value_binding_pattern n [concrete]
// CHECK:STDOUT:   %a.param_patt.500: %pattern_type.bbc = ref_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.80b: %pattern_type.bbc = wrapper_binding_pattern a, %a.param_patt.500 [concrete]
// CHECK:STDOUT:   %Deduced.specific_fn: <specific function> = specific_function %Deduced, @Deduced(%C) [concrete]
// CHECK:STDOUT:   %C.Make.cpp_overload_set.type: type = cpp_overload_set_type @C.Make.cpp_overload_set [concrete]
// CHECK:STDOUT:   %C.Make.cpp_overload_set.value: %C.Make.cpp_overload_set.type = cpp_overload_set_value @C.Make.cpp_overload_set [concrete]
// CHECK:STDOUT:   %inst.name_ref: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %Make.ref: %C.Make.cpp_overload_set.type = name_ref Make, imports.%C.Make.cpp_overload_set.value [concrete = %C.Make.cpp_overload_set.value]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ptr.0a2: type = ptr_type %C [concrete]
// CHECK:STDOUT:   %Make__carbon_thunk.type: type = fn_type @Make__carbon_thunk [concrete]
// CHECK:STDOUT:   %Make__carbon_thunk: %Make__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.f75: init %C = splice_block %.9a2 {
// CHECK:STDOUT:       %.126: ref %C = temporary_storage
// CHECK:STDOUT:       %addr: %ptr.0a2 = addr_of %.126
// CHECK:STDOUT:       %Make__carbon_thunk.call: init %empty_tuple.type = call imports.%Make__carbon_thunk.decl(%addr)
// CHECK:STDOUT:       %.9a2: init %C to %.126 = mark_in_place_init %Make__carbon_thunk.call
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %C.Get.cpp_overload_set.type: type = cpp_overload_set_type @C.Get.cpp_overload_set [concrete]
// CHECK:STDOUT:   %C.Get.cpp_overload_set.value: %C.Get.cpp_overload_set.type = cpp_overload_set_value @C.Get.cpp_overload_set [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.f06: <bound method> = splice_block %bound_method {
// CHECK:STDOUT:       %Get.ref: %C.Get.cpp_overload_set.type = name_ref Get, imports.%C.Get.cpp_overload_set.value [concrete = %C.Get.cpp_overload_set.value]
// CHECK:STDOUT:       %.d6b: ref %C = temporary %.126, %.f75
// CHECK:STDOUT:       %bound_method: <bound method> = bound_method %.d6b, %Get.ref
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Get__carbon_thunk.type: type = fn_type @Get__carbon_thunk [concrete]
// CHECK:STDOUT:   %Get__carbon_thunk: %Get__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.238: init %i32 = splice_block %Get__carbon_thunk.call {
// CHECK:STDOUT:       %.0e5: %C = acquire_value %.d6b
// CHECK:STDOUT:       %Get__carbon_thunk.call: init %i32 = call imports.%Get__carbon_thunk.decl(%.0e5)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %C.cpp_destructor.type: type = fn_type @C.cpp_destructor [concrete]
// CHECK:STDOUT:   %C.cpp_destructor: %C.cpp_destructor.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.62e: <witness> = custom_witness (%C.cpp_destructor), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.b17: %SubobjectDestroy.type = facet_value %C, (%custom_witness.62e) [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.dc9: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.b17) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c15dbc.1: %Destroy.type = facet_value %C, (%custom_witness.62e, %DestroyImpl.impl_witness.dc9) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.17d: init %empty_tuple.type = splice_block %SelfDestruct.call {
// CHECK:STDOUT:       %Destroy.facet.c15dbc.2: %Destroy.type = facet_value %C, (%custom_witness.62e, %DestroyImpl.impl_witness.dc9) [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       %.1467f8.1: %Destroy.type = converted %C, %Destroy.facet.c15dbc.2 [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       %Destroy.facet.c15dbc.3: %Destroy.type = facet_value %C, (%custom_witness.62e, %DestroyImpl.impl_witness.dc9) [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       %.1467f8.2: %Destroy.type = converted %C, %Destroy.facet.c15dbc.3 [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn.682aee.2(%.d6b)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.5: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.01e: init %i32 = splice_block %.238 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.6: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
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
// CHECK:STDOUT:   %Core.import_ref.25a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.25a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Deduced(%T.loc13_22.2: type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Make: <instruction> = access_member_action %T.ref.loc15, Make [template]
// CHECK:STDOUT:   %.loc15_11.3: type = type_of_inst %Make [template = %.loc15_11.3 (constants.%.695)]
// CHECK:STDOUT:   %.loc15_11.4: @Deduced.%.loc15_11.3 (%.695) = splice_inst %Make [template = %.loc15_11.4 (constants.%.e6b)]
// CHECK:STDOUT:   %.loc15_17.3: <instruction> = call_action (%.loc15_11.2), false [template]
// CHECK:STDOUT:   %.loc15_17.4: type = type_of_inst %.loc15_17.3 [template = %.loc15_17.4 (constants.%.5e1)]
// CHECK:STDOUT:   %.loc15_17.5: @Deduced.%.loc15_17.4 (%.5e1) = splice_inst %.loc15_17.3 [template = %.loc15_17.5 (constants.%.03f)]
// CHECK:STDOUT:   %Get: <instruction> = access_member_action %.loc15_17.2, Get [template]
// CHECK:STDOUT:   %.loc15_18.3: type = type_of_inst %Get [template = %.loc15_18.3 (constants.%.1c3)]
// CHECK:STDOUT:   %.loc15_18.4: @Deduced.%.loc15_18.3 (%.1c3) = splice_inst %Get [template = %.loc15_18.4 (constants.%.3a7)]
// CHECK:STDOUT:   %.loc15_23.4: <instruction> = call_action (%.loc15_18.2), false [template]
// CHECK:STDOUT:   %.loc15_23.5: type = type_of_inst %.loc15_23.4 [template = %.loc15_23.5 (constants.%.c54)]
// CHECK:STDOUT:   %.loc15_23.6: @Deduced.%.loc15_23.5 (%.c54) = splice_inst %.loc15_23.4 [template = %.loc15_23.6 (constants.%.424)]
// CHECK:STDOUT:   %.loc15_23.7: <instruction> = destroy_temporaries_action (%.loc15_23.4, %Get, %.loc15_17.3, %Make), invalid [template]
// CHECK:STDOUT:   %.loc15_23.8: %empty_tuple.type = splice_inst %.loc15_23.7 [template = %.loc15_23.8 (constants.%.dbd)]
// CHECK:STDOUT:   %.loc15_23.9: Core.Form = init_form %.loc15_23.5 [template = %.loc15_23.9 (constants.%.8f9)]
// CHECK:STDOUT:   %pattern_type.loc15: type = pattern_type %.loc15_23.5 [template = %pattern_type.loc15 (constants.%pattern_type.f15)]
// CHECK:STDOUT:   %return.param_patt.loc15_23.2: @Deduced.%pattern_type.loc15 (%pattern_type.f15) = out_param_pattern [template = %return.param_patt.loc15_23.2 (constants.%return.param_patt.ad4)]
// CHECK:STDOUT:   %return.patt.loc15_23.2: @Deduced.%pattern_type.loc15 (%pattern_type.f15) = return_slot_pattern %return.param_patt.loc15_23.2, %.loc15_23.5 [template = %return.patt.loc15_23.2 (constants.%return.patt.2b9)]
// CHECK:STDOUT:   %require_complete.loc15: <witness> = require_complete_type %.loc15_23.5 [template = %require_complete.loc15 (constants.%require_complete.804)]
// CHECK:STDOUT:   %.loc15_24.4: <instruction> = initialize_action %.loc15_23.2, %.loc15_23.5, %return.param, none, false [template]
// CHECK:STDOUT:   %.loc15_24.5: @Deduced.%.loc15_23.5 (%.c54) = splice_inst %.loc15_24.4 [template = %.loc15_24.5 (constants.%.e07)]
// CHECK:STDOUT:   %.loc15_24.6: <instruction> = destroy_temporaries_action (%.loc15_24.4), invalid [template]
// CHECK:STDOUT:   %.loc15_24.7: %empty_tuple.type = splice_inst %.loc15_24.6 [template = %.loc15_24.7 (constants.%.688)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: ref @Deduced.%T.loc13_22.1 (%T.d9fe7a.1)) -> out %return.param: @Deduced.%.loc15_23.5 (%.c54) [deduced] {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %T.ref.loc15: type = name_ref T, %T.loc13_22.2 [template = %T.loc13_22.1 (constants.%T.d9fe7a.1)]
// CHECK:STDOUT:     %.loc15_11.1: type = type_of_inst %Make [template = %.loc15_11.3 (constants.%.695)]
// CHECK:STDOUT:     %.loc15_11.2: @Deduced.%.loc15_11.3 (%.695) = splice_inst %Make [template = %.loc15_11.4 (constants.%.e6b)]
// CHECK:STDOUT:     %.loc15_17.1: type = type_of_inst %.loc15_17.3 [template = %.loc15_17.4 (constants.%.5e1)]
// CHECK:STDOUT:     %.loc15_17.2: @Deduced.%.loc15_17.4 (%.5e1) = splice_inst %.loc15_17.3 [template = %.loc15_17.5 (constants.%.03f)]
// CHECK:STDOUT:     %.loc15_18.1: type = type_of_inst %Get [template = %.loc15_18.3 (constants.%.1c3)]
// CHECK:STDOUT:     %.loc15_18.2: @Deduced.%.loc15_18.3 (%.1c3) = splice_inst %Get [template = %.loc15_18.4 (constants.%.3a7)]
// CHECK:STDOUT:     %.loc15_23.1: type = type_of_inst %.loc15_23.4 [template = %.loc15_23.5 (constants.%.c54)]
// CHECK:STDOUT:     %.loc15_23.2: @Deduced.%.loc15_23.5 (%.c54) = splice_inst %.loc15_23.4 [template = %.loc15_23.6 (constants.%.424)]
// CHECK:STDOUT:     %.loc15_24.1: @Deduced.%.loc15_23.5 (%.c54) = splice_block %.loc15_24.2 [template = %.loc15_24.5 (constants.%.e07)] {
// CHECK:STDOUT:       %.loc15_24.2: @Deduced.%.loc15_23.5 (%.c54) = splice_inst %.loc15_24.4 [template = %.loc15_24.5 (constants.%.e07)]
// CHECK:STDOUT:       %.loc15_24.3: %empty_tuple.type = splice_inst %.loc15_24.6 [template = %.loc15_24.7 (constants.%.688)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %.loc15_23.3: %empty_tuple.type = splice_inst %.loc15_23.7 [template = %.loc15_23.8 (constants.%.dbd)]
// CHECK:STDOUT:     return %.loc15_24.1 to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%c.param: ref %C) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Deduced.ref: %Deduced.type = name_ref Deduced, file.%Deduced.decl [concrete = constants.%Deduced]
// CHECK:STDOUT:   %c.ref: ref %C = name_ref c, %c
// CHECK:STDOUT:   %.loc21_24: %C = ref_tag %c.ref
// CHECK:STDOUT:   %Deduced.specific_fn: <specific function> = specific_function %Deduced.ref, @Deduced(constants.%C) [concrete = constants.%Deduced.specific_fn]
// CHECK:STDOUT:   %Deduced.call: init %i32 = call %Deduced.specific_fn(%c.ref)
// CHECK:STDOUT:   %.loc21_29.1: %i32 = value_of_initializer %Deduced.call
// CHECK:STDOUT:   %.loc21_29.2: %i32 = converted %Deduced.call, %.loc21_29.1
// CHECK:STDOUT:   %i32.loc21: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %n: %i32 = wrapper_binding n, %.loc21_29.2
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %n.patt: %pattern_type.d94 = value_binding_pattern n [concrete = constants.%n.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_29.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_29.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Deduced(constants.%T.d9fe7a.1) {
// CHECK:STDOUT:   %T.patt.loc13_22.2 => constants.%T.patt.f66dc0.1
// CHECK:STDOUT:   %T.loc13_22.1 => constants.%T.d9fe7a.1
// CHECK:STDOUT:   %pattern_type.loc13 => constants.%pattern_type.e68
// CHECK:STDOUT:   %a.param_patt.loc13_42.2 => constants.%a.param_patt.54b
// CHECK:STDOUT:   %a.patt.loc13_42.2 => constants.%a.patt.32f
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Deduced(constants.%C) {
// CHECK:STDOUT:   %T.patt.loc13_22.2 => constants.%T.patt.f66dc0.1
// CHECK:STDOUT:   %T.loc13_22.1 => constants.%C
// CHECK:STDOUT:   %pattern_type.loc13 => constants.%pattern_type.bbc
// CHECK:STDOUT:   %a.param_patt.loc13_42.2 => constants.%a.param_patt.500
// CHECK:STDOUT:   %a.patt.loc13_42.2 => constants.%a.patt.80b
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc13 => constants.%complete_type.d47
// CHECK:STDOUT:   %Make => constants.%inst.name_ref
// CHECK:STDOUT:   %.loc15_11.3 => constants.%C.Make.cpp_overload_set.type
// CHECK:STDOUT:   %.loc15_11.4 => constants.%C.Make.cpp_overload_set.value
// CHECK:STDOUT:   %.loc15_17.3 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc15_17.4 => constants.%C
// CHECK:STDOUT:   %.loc15_17.5 => <not constant>
// CHECK:STDOUT:   %Get => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc15_18.3 => <bound method>
// CHECK:STDOUT:   %.loc15_18.4 => <not constant>
// CHECK:STDOUT:   %.loc15_23.4 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc15_23.5 => constants.%i32
// CHECK:STDOUT:   %.loc15_23.6 => <not constant>
// CHECK:STDOUT:   %.loc15_23.7 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc15_23.8 => <not constant>
// CHECK:STDOUT:   %.loc15_23.9 => constants.%.0b3
// CHECK:STDOUT:   %pattern_type.loc15 => constants.%pattern_type.d94
// CHECK:STDOUT:   %return.param_patt.loc15_23.2 => constants.%return.param_patt.299
// CHECK:STDOUT:   %return.patt.loc15_23.2 => constants.%return.patt.6fa
// CHECK:STDOUT:   %require_complete.loc15 => constants.%complete_type.f8a
// CHECK:STDOUT:   %.loc15_24.4 => constants.%inst.splice_block.426619.5
// CHECK:STDOUT:   %.loc15_24.5 => <not constant>
// CHECK:STDOUT:   %.loc15_24.6 => constants.%inst.splice_block.426619.6
// CHECK:STDOUT:   %.loc15_24.7 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- discarded_temporary_destroyed.carbon = $discarded_temporary_destroyed
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %.265: type = custom_layout_type {size=1, align=1} [concrete]
// CHECK:STDOUT:   %complete_type.d47: <witness> = complete_type_witness %.265 [concrete]
// CHECK:STDOUT:   %C.Make.cpp_overload_set.type: type = cpp_overload_set_type @C.Make.cpp_overload_set [concrete]
// CHECK:STDOUT:   %C.Make.cpp_overload_set.value: %C.Make.cpp_overload_set.type = cpp_overload_set_value @C.Make.cpp_overload_set [concrete]
// CHECK:STDOUT:   %pattern_type.bbc: type = pattern_type %C [concrete]
// CHECK:STDOUT:   %ptr.0a2: type = ptr_type %C [concrete]
// CHECK:STDOUT:   %Make__carbon_thunk.type: type = fn_type @Make__carbon_thunk [concrete]
// CHECK:STDOUT:   %Make__carbon_thunk: %Make__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %C.cpp_destructor.type: type = fn_type @C.cpp_destructor [concrete]
// CHECK:STDOUT:   %C.cpp_destructor: %C.cpp_destructor.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.62e: <witness> = custom_witness (%C.cpp_destructor), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.b17: %SubobjectDestroy.type = facet_value %C, (%custom_witness.62e) [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.dc9: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.b17) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c15dbc.1: %Destroy.type = facet_value %C, (%custom_witness.62e, %DestroyImpl.impl_witness.dc9) [concrete]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.f66: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.e68: type = pattern_type %T.d9f [template]
// CHECK:STDOUT:   %a.param_patt.54b: %pattern_type.e68 = ref_param_pattern [template]
// CHECK:STDOUT:   %a.patt.32fa8f.1: %pattern_type.e68 = wrapper_binding_pattern a, %a.param_patt.54b [template]
// CHECK:STDOUT:   %.6951bd.1: type = type_of_inst @Discard.%Make [template]
// CHECK:STDOUT:   %.e6bb03.1: %.6951bd.1 = splice_inst @Discard.%Make [template]
// CHECK:STDOUT:   %.5e1a30.1: type = type_of_inst @Discard.%.loc21_10.5 [template]
// CHECK:STDOUT:   %.03fafa.1: %.5e1a30.1 = splice_inst @Discard.%.loc21_10.5 [template]
// CHECK:STDOUT:   %require_complete.ee8: <witness> = require_complete_type %.5e1a30.1 [template]
// CHECK:STDOUT:   %.8ec: %.5e1a30.1 = splice_inst @Discard.%.loc21_10.8 [template]
// CHECK:STDOUT:   %.586: %empty_tuple.type = splice_inst @Discard.%.loc21_10.10 [template]
// CHECK:STDOUT:   %.6951bd.2: type = type_of_inst @MemberOfTemporary.%Make [template]
// CHECK:STDOUT:   %.e6bb03.2: %.6951bd.2 = splice_inst @MemberOfTemporary.%Make [template]
// CHECK:STDOUT:   %.5e1a30.2: type = type_of_inst @MemberOfTemporary.%.loc27_10.3 [template]
// CHECK:STDOUT:   %.03fafa.2: %.5e1a30.2 = splice_inst @MemberOfTemporary.%.loc27_10.3 [template]
// CHECK:STDOUT:   %.1c3: type = type_of_inst @MemberOfTemporary.%Get [template]
// CHECK:STDOUT:   %.3a7: %.1c3 = splice_inst @MemberOfTemporary.%Get [template]
// CHECK:STDOUT:   %.c54: type = type_of_inst @MemberOfTemporary.%.loc27_16.5 [template]
// CHECK:STDOUT:   %.424: %.c54 = splice_inst @MemberOfTemporary.%.loc27_16.5 [template]
// CHECK:STDOUT:   %require_complete.804: <witness> = require_complete_type %.c54 [template]
// CHECK:STDOUT:   %.a6e: %.c54 = splice_inst @MemberOfTemporary.%.loc27_16.8 [template]
// CHECK:STDOUT:   %.f45: %empty_tuple.type = splice_inst @MemberOfTemporary.%.loc27_16.10 [template]
// CHECK:STDOUT:   %a.param_patt.500: %pattern_type.bbc = ref_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.80b: %pattern_type.bbc = wrapper_binding_pattern a, %a.param_patt.500 [concrete]
// CHECK:STDOUT:   %inst.name_ref.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %Make.ref.5a5fb5.1: %C.Make.cpp_overload_set.type = name_ref Make, imports.%C.Make.cpp_overload_set.value [concrete = %C.Make.cpp_overload_set.value]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.f75c64.1: init %C = splice_block %.9a2bc4.2 {
// CHECK:STDOUT:       %.1260e6.2: ref %C = temporary_storage
// CHECK:STDOUT:       %addr.e15872.2: %ptr.0a2 = addr_of %.1260e6.2
// CHECK:STDOUT:       %Make__carbon_thunk.call.6bd9fb.2: init %empty_tuple.type = call imports.%Make__carbon_thunk.decl(%addr.e15872.2)
// CHECK:STDOUT:       %.9a2bc4.2: init %C to %.1260e6.2 = mark_in_place_init %Make__carbon_thunk.call.6bd9fb.2
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.4c4: init %C = splice_block %.f75c64.1 {
// CHECK:STDOUT:       %.d6b7d5.2: ref %C = temporary %.1260e6.2, %.f75c64.1
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.17de74.1: init %empty_tuple.type = splice_block %SelfDestruct.call.a39fc8.2 {
// CHECK:STDOUT:       %Destroy.facet.c15dbc.4: %Destroy.type = facet_value %C, (%custom_witness.62e, %DestroyImpl.impl_witness.dc9) [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       %.1467f8.3: %Destroy.type = converted %C, %Destroy.facet.c15dbc.4 [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       %Destroy.facet.c15dbc.5: %Destroy.type = facet_value %C, (%custom_witness.62e, %DestroyImpl.impl_witness.dc9) [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       %.1467f8.4: %Destroy.type = converted %C, %Destroy.facet.c15dbc.5 [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call.a39fc8.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.682aee.3(%.d6b7d5.2)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.name_ref.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %Make.ref.5a5fb5.2: %C.Make.cpp_overload_set.type = name_ref Make, imports.%C.Make.cpp_overload_set.value [concrete = %C.Make.cpp_overload_set.value]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.f75c64.2: init %C = splice_block %.9a2bc4.1 {
// CHECK:STDOUT:       %.1260e6.1: ref %C = temporary_storage
// CHECK:STDOUT:       %addr.e15872.1: %ptr.0a2 = addr_of %.1260e6.1
// CHECK:STDOUT:       %Make__carbon_thunk.call.6bd9fb.1: init %empty_tuple.type = call imports.%Make__carbon_thunk.decl(%addr.e15872.1)
// CHECK:STDOUT:       %.9a2bc4.1: init %C to %.1260e6.1 = mark_in_place_init %Make__carbon_thunk.call.6bd9fb.1
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %C.Get.cpp_overload_set.type: type = cpp_overload_set_type @C.Get.cpp_overload_set [concrete]
// CHECK:STDOUT:   %C.Get.cpp_overload_set.value: %C.Get.cpp_overload_set.type = cpp_overload_set_value @C.Get.cpp_overload_set [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.5: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.f06: <bound method> = splice_block %bound_method {
// CHECK:STDOUT:       %Get.ref: %C.Get.cpp_overload_set.type = name_ref Get, imports.%C.Get.cpp_overload_set.value [concrete = %C.Get.cpp_overload_set.value]
// CHECK:STDOUT:       %.d6b7d5.1: ref %C = temporary %.1260e6.1, %.f75c64.2
// CHECK:STDOUT:       %bound_method: <bound method> = bound_method %.d6b7d5.1, %Get.ref
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %Get__carbon_thunk.type: type = fn_type @Get__carbon_thunk [concrete]
// CHECK:STDOUT:   %Get__carbon_thunk: %Get__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.6: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.238: init %i32 = splice_block %Get__carbon_thunk.call {
// CHECK:STDOUT:       %.0e5: %C = acquire_value %.d6b7d5.1
// CHECK:STDOUT:       %Get__carbon_thunk.call: init %i32 = call imports.%Get__carbon_thunk.decl(%.0e5)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.7: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.01e: init %i32 = splice_block %.238 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.8: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.17de74.2: init %empty_tuple.type = splice_block %SelfDestruct.call.a39fc8.1 {
// CHECK:STDOUT:       %Destroy.facet.c15dbc.2: %Destroy.type = facet_value %C, (%custom_witness.62e, %DestroyImpl.impl_witness.dc9) [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       %.1467f8.1: %Destroy.type = converted %C, %Destroy.facet.c15dbc.2 [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       %Destroy.facet.c15dbc.3: %Destroy.type = facet_value %C, (%custom_witness.62e, %DestroyImpl.impl_witness.dc9) [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       %.1467f8.2: %Destroy.type = converted %C, %Destroy.facet.c15dbc.3 [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call.a39fc8.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.682aee.2(%.d6b7d5.1)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .C = %C.decl
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %C.decl: type = class_decl @C [concrete = constants.%C] {} {}
// CHECK:STDOUT:   %C.Make.cpp_overload_set.value: %C.Make.cpp_overload_set.type = cpp_overload_set_value @C.Make.cpp_overload_set [concrete = constants.%C.Make.cpp_overload_set.value]
// CHECK:STDOUT:   %Make__carbon_thunk.decl: %Make__carbon_thunk.type = fn_decl @Make__carbon_thunk [concrete = constants.%Make__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.25a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.25a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %C.Get.cpp_overload_set.value: %C.Get.cpp_overload_set.type = cpp_overload_set_value @C.Get.cpp_overload_set [concrete = constants.%C.Get.cpp_overload_set.value]
// CHECK:STDOUT:   %Get__carbon_thunk.decl: %Get__carbon_thunk.type = fn_decl @Get__carbon_thunk [concrete = constants.%Get__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Concrete() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Cpp.ref: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %C.ref: type = name_ref C, imports.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:   %Make.ref: %C.Make.cpp_overload_set.type = name_ref Make, imports.%C.Make.cpp_overload_set.value [concrete = constants.%C.Make.cpp_overload_set.value]
// CHECK:STDOUT:   %.loc15_14.1: ref %C = temporary_storage
// CHECK:STDOUT:   %addr: %ptr.0a2 = addr_of %.loc15_14.1
// CHECK:STDOUT:   %Make__carbon_thunk.call: init %empty_tuple.type = call imports.%Make__carbon_thunk.decl(%addr)
// CHECK:STDOUT:   %.loc15_14.2: init %C to %.loc15_14.1 = mark_in_place_init %Make__carbon_thunk.call
// CHECK:STDOUT:   %.loc15_14.3: ref %C = temporary %.loc15_14.1, %.loc15_14.2
// CHECK:STDOUT:   %Destroy.facet.loc15_14.1: %Destroy.type = facet_value constants.%C, (constants.%custom_witness.62e, constants.%DestroyImpl.impl_witness.dc9) [concrete = constants.%Destroy.facet.c15dbc.1]
// CHECK:STDOUT:   %.loc15_14.4: %Destroy.type = converted constants.%C, %Destroy.facet.loc15_14.1 [concrete = constants.%Destroy.facet.c15dbc.1]
// CHECK:STDOUT:   %Destroy.facet.loc15_14.2: %Destroy.type = facet_value constants.%C, (constants.%custom_witness.62e, constants.%DestroyImpl.impl_witness.dc9) [concrete = constants.%Destroy.facet.c15dbc.1]
// CHECK:STDOUT:   %.loc15_14.5: %Destroy.type = converted constants.%C, %Destroy.facet.loc15_14.2 [concrete = constants.%Destroy.facet.c15dbc.1]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc15_14.3)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Discard(%T.loc19_22.2: type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Make: <instruction> = access_member_action %T.ref.loc21, Make [template]
// CHECK:STDOUT:   %.loc21_4.3: type = type_of_inst %Make [template = %.loc21_4.3 (constants.%.6951bd.1)]
// CHECK:STDOUT:   %.loc21_4.4: @Discard.%.loc21_4.3 (%.6951bd.1) = splice_inst %Make [template = %.loc21_4.4 (constants.%.e6bb03.1)]
// CHECK:STDOUT:   %.loc21_10.5: <instruction> = call_action (%.loc21_4.2), false [template]
// CHECK:STDOUT:   %.loc21_10.6: type = type_of_inst %.loc21_10.5 [template = %.loc21_10.6 (constants.%.5e1a30.1)]
// CHECK:STDOUT:   %.loc21_10.7: @Discard.%.loc21_10.6 (%.5e1a30.1) = splice_inst %.loc21_10.5 [template = %.loc21_10.7 (constants.%.03fafa.1)]
// CHECK:STDOUT:   %require_complete.loc21: <witness> = require_complete_type %.loc21_10.6 [template = %require_complete.loc21 (constants.%require_complete.ee8)]
// CHECK:STDOUT:   %.loc21_10.8: <instruction> = convert_to_category_action %.loc21_10.2, discarded [template]
// CHECK:STDOUT:   %.loc21_10.9: @Discard.%.loc21_10.6 (%.5e1a30.1) = splice_inst %.loc21_10.8 [template = %.loc21_10.9 (constants.%.8ec)]
// CHECK:STDOUT:   %.loc21_10.10: <instruction> = destroy_temporaries_action (%.loc21_10.8, %.loc21_10.5, %Make), invalid [template]
// CHECK:STDOUT:   %.loc21_10.11: %empty_tuple.type = splice_inst %.loc21_10.10 [template = %.loc21_10.11 (constants.%.586)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: ref @Discard.%T.loc19_22.1 (%T.d9f)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %T.ref.loc21: type = name_ref T, %T.loc19_22.2 [template = %T.loc19_22.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %.loc21_4.1: type = type_of_inst %Make [template = %.loc21_4.3 (constants.%.6951bd.1)]
// CHECK:STDOUT:     %.loc21_4.2: @Discard.%.loc21_4.3 (%.6951bd.1) = splice_inst %Make [template = %.loc21_4.4 (constants.%.e6bb03.1)]
// CHECK:STDOUT:     %.loc21_10.1: type = type_of_inst %.loc21_10.5 [template = %.loc21_10.6 (constants.%.5e1a30.1)]
// CHECK:STDOUT:     %.loc21_10.2: @Discard.%.loc21_10.6 (%.5e1a30.1) = splice_inst %.loc21_10.5 [template = %.loc21_10.7 (constants.%.03fafa.1)]
// CHECK:STDOUT:     %.loc21_10.3: @Discard.%.loc21_10.6 (%.5e1a30.1) = splice_inst %.loc21_10.8 [template = %.loc21_10.9 (constants.%.8ec)]
// CHECK:STDOUT:     %.loc21_10.4: %empty_tuple.type = splice_inst %.loc21_10.10 [template = %.loc21_10.11 (constants.%.586)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @MemberOfTemporary(%T.loc25_32.2: type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Make: <instruction> = access_member_action %T.ref.loc27, Make [template]
// CHECK:STDOUT:   %.loc27_4.3: type = type_of_inst %Make [template = %.loc27_4.3 (constants.%.6951bd.2)]
// CHECK:STDOUT:   %.loc27_4.4: @MemberOfTemporary.%.loc27_4.3 (%.6951bd.2) = splice_inst %Make [template = %.loc27_4.4 (constants.%.e6bb03.2)]
// CHECK:STDOUT:   %.loc27_10.3: <instruction> = call_action (%.loc27_4.2), false [template]
// CHECK:STDOUT:   %.loc27_10.4: type = type_of_inst %.loc27_10.3 [template = %.loc27_10.4 (constants.%.5e1a30.2)]
// CHECK:STDOUT:   %.loc27_10.5: @MemberOfTemporary.%.loc27_10.4 (%.5e1a30.2) = splice_inst %.loc27_10.3 [template = %.loc27_10.5 (constants.%.03fafa.2)]
// CHECK:STDOUT:   %Get: <instruction> = access_member_action %.loc27_10.2, Get [template]
// CHECK:STDOUT:   %.loc27_11.3: type = type_of_inst %Get [template = %.loc27_11.3 (constants.%.1c3)]
// CHECK:STDOUT:   %.loc27_11.4: @MemberOfTemporary.%.loc27_11.3 (%.1c3) = splice_inst %Get [template = %.loc27_11.4 (constants.%.3a7)]
// CHECK:STDOUT:   %.loc27_16.5: <instruction> = call_action (%.loc27_11.2), false [template]
// CHECK:STDOUT:   %.loc27_16.6: type = type_of_inst %.loc27_16.5 [template = %.loc27_16.6 (constants.%.c54)]
// CHECK:STDOUT:   %.loc27_16.7: @MemberOfTemporary.%.loc27_16.6 (%.c54) = splice_inst %.loc27_16.5 [template = %.loc27_16.7 (constants.%.424)]
// CHECK:STDOUT:   %require_complete.loc27: <witness> = require_complete_type %.loc27_16.6 [template = %require_complete.loc27 (constants.%require_complete.804)]
// CHECK:STDOUT:   %.loc27_16.8: <instruction> = convert_to_category_action %.loc27_16.2, discarded [template]
// CHECK:STDOUT:   %.loc27_16.9: @MemberOfTemporary.%.loc27_16.6 (%.c54) = splice_inst %.loc27_16.8 [template = %.loc27_16.9 (constants.%.a6e)]
// CHECK:STDOUT:   %.loc27_16.10: <instruction> = destroy_temporaries_action (%.loc27_16.8, %.loc27_16.5, %Get, %.loc27_10.3, %Make), invalid [template]
// CHECK:STDOUT:   %.loc27_16.11: %empty_tuple.type = splice_inst %.loc27_16.10 [template = %.loc27_16.11 (constants.%.f45)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: ref @MemberOfTemporary.%T.loc25_32.1 (%T.d9f)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %T.ref.loc27: type = name_ref T, %T.loc25_32.2 [template = %T.loc25_32.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %.loc27_4.1: type = type_of_inst %Make [template = %.loc27_4.3 (constants.%.6951bd.2)]
// CHECK:STDOUT:     %.loc27_4.2: @MemberOfTemporary.%.loc27_4.3 (%.6951bd.2) = splice_inst %Make [template = %.loc27_4.4 (constants.%.e6bb03.2)]
// CHECK:STDOUT:     %.loc27_10.1: type = type_of_inst %.loc27_10.3 [template = %.loc27_10.4 (constants.%.5e1a30.2)]
// CHECK:STDOUT:     %.loc27_10.2: @MemberOfTemporary.%.loc27_10.4 (%.5e1a30.2) = splice_inst %.loc27_10.3 [template = %.loc27_10.5 (constants.%.03fafa.2)]
// CHECK:STDOUT:     %.loc27_11.1: type = type_of_inst %Get [template = %.loc27_11.3 (constants.%.1c3)]
// CHECK:STDOUT:     %.loc27_11.2: @MemberOfTemporary.%.loc27_11.3 (%.1c3) = splice_inst %Get [template = %.loc27_11.4 (constants.%.3a7)]
// CHECK:STDOUT:     %.loc27_16.1: type = type_of_inst %.loc27_16.5 [template = %.loc27_16.6 (constants.%.c54)]
// CHECK:STDOUT:     %.loc27_16.2: @MemberOfTemporary.%.loc27_16.6 (%.c54) = splice_inst %.loc27_16.5 [template = %.loc27_16.7 (constants.%.424)]
// CHECK:STDOUT:     %.loc27_16.3: @MemberOfTemporary.%.loc27_16.6 (%.c54) = splice_inst %.loc27_16.8 [template = %.loc27_16.9 (constants.%.a6e)]
// CHECK:STDOUT:     %.loc27_16.4: %empty_tuple.type = splice_inst %.loc27_16.10 [template = %.loc27_16.11 (constants.%.f45)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27_16.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27_16.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Discard(constants.%T.d9f) {
// CHECK:STDOUT:   %T.patt.loc19_22.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc19_22.1 => constants.%T.d9f
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.e68
// CHECK:STDOUT:   %a.param_patt.loc19_42.2 => constants.%a.param_patt.54b
// CHECK:STDOUT:   %a.patt.loc19_42.2 => constants.%a.patt.32fa8f.1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @MemberOfTemporary(constants.%T.d9f) {
// CHECK:STDOUT:   %T.patt.loc25_32.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc25_32.1 => constants.%T.d9f
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.e68
// CHECK:STDOUT:   %a.param_patt.loc25_52.2 => constants.%a.param_patt.54b
// CHECK:STDOUT:   %a.patt.loc25_52.2 => constants.%a.patt.32fa8f.1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Discard(constants.%C) {
// CHECK:STDOUT:   %T.patt.loc19_22.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc19_22.1 => constants.%C
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.bbc
// CHECK:STDOUT:   %a.param_patt.loc19_42.2 => constants.%a.param_patt.500
// CHECK:STDOUT:   %a.patt.loc19_42.2 => constants.%a.patt.80b
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc19 => constants.%complete_type.d47
// CHECK:STDOUT:   %Make => constants.%inst.name_ref.426619.1
// CHECK:STDOUT:   %.loc21_4.3 => constants.%C.Make.cpp_overload_set.type
// CHECK:STDOUT:   %.loc21_4.4 => constants.%C.Make.cpp_overload_set.value
// CHECK:STDOUT:   %.loc21_10.5 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc21_10.6 => constants.%C
// CHECK:STDOUT:   %.loc21_10.7 => <not constant>
// CHECK:STDOUT:   %require_complete.loc21 => constants.%complete_type.d47
// CHECK:STDOUT:   %.loc21_10.8 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc21_10.9 => <not constant>
// CHECK:STDOUT:   %.loc21_10.10 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc21_10.11 => <not constant>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @MemberOfTemporary(constants.%C) {
// CHECK:STDOUT:   %T.patt.loc25_32.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc25_32.1 => constants.%C
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.bbc
// CHECK:STDOUT:   %a.param_patt.loc25_52.2 => constants.%a.param_patt.500
// CHECK:STDOUT:   %a.patt.loc25_52.2 => constants.%a.patt.80b
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc25 => constants.%complete_type.d47
// CHECK:STDOUT:   %Make => constants.%inst.name_ref.426619.2
// CHECK:STDOUT:   %.loc27_4.3 => constants.%C.Make.cpp_overload_set.type
// CHECK:STDOUT:   %.loc27_4.4 => constants.%C.Make.cpp_overload_set.value
// CHECK:STDOUT:   %.loc27_10.3 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc27_10.4 => constants.%C
// CHECK:STDOUT:   %.loc27_10.5 => <not constant>
// CHECK:STDOUT:   %Get => constants.%inst.splice_block.426619.5
// CHECK:STDOUT:   %.loc27_11.3 => <bound method>
// CHECK:STDOUT:   %.loc27_11.4 => <not constant>
// CHECK:STDOUT:   %.loc27_16.5 => constants.%inst.splice_block.426619.6
// CHECK:STDOUT:   %.loc27_16.6 => constants.%i32
// CHECK:STDOUT:   %.loc27_16.7 => <not constant>
// CHECK:STDOUT:   %require_complete.loc27 => constants.%complete_type.f8a
// CHECK:STDOUT:   %.loc27_16.8 => constants.%inst.splice_block.426619.7
// CHECK:STDOUT:   %.loc27_16.9 => <not constant>
// CHECK:STDOUT:   %.loc27_16.10 => constants.%inst.splice_block.426619.8
// CHECK:STDOUT:   %.loc27_16.11 => <not constant>
// CHECK:STDOUT: }
// CHECK:STDOUT:
