// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/generic/template/destroy_temporaries.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/generic/template/destroy_temporaries.carbon

// --- in_return.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  ~C();
  auto Get() const -> int;
  auto Ok() const -> bool;
  static auto Make() -> C;
};
''';

fn Template[template T: type](unused ref a: T) -> i32 {
  //@dump-sem-ir-begin
  return T.Make().Get();
  //@dump-sem-ir-end
}

fn F(ref c: Cpp.C) -> i32 {
  return Template(ref c);
}

// --- let_extended.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  ~C();
  auto Get() const -> int;
  auto Ok() const -> bool;
  static auto Make() -> C;
};
''';

fn Template[template T: type](unused ref a: T, b: bool) -> bool {
  //@dump-sem-ir-begin
  let x: T = T.Make();
  if (b) {
    return x.Ok();
  }
  return false;
  //@dump-sem-ir-end
}

fn F(ref c: Cpp.C, b: bool) -> bool {
  return Template(ref c, b);
}

// --- and_operand.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  ~C();
  auto Get() const -> int;
  auto Ok() const -> bool;
  static auto Make() -> C;
};
''';

fn Template[template T: type](unused ref a: T, b: bool) -> bool {
  //@dump-sem-ir-begin
  return b and T.Make().Ok();
  //@dump-sem-ir-end
}

fn F(ref c: Cpp.C, b: bool) -> bool {
  return Template(ref c, b);
}

// --- if_expr_operand.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  ~C();
  auto Get() const -> int;
  auto Ok() const -> bool;
  static auto Make() -> C;
};
''';

fn Template[template T: type](unused ref a: T, b: bool) -> i32 {
  //@dump-sem-ir-begin
  return if b then T.Make().Get() else 0;
  //@dump-sem-ir-end
}

fn F(ref c: Cpp.C, b: bool) -> i32 {
  return Template(ref c, b);
}

// --- loop_with_break.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  ~C();
  auto Get() const -> int;
  auto Ok() const -> bool;
  static auto Make() -> C;
};
''';

fn Template[template T: type](unused ref a: T) {
  //@dump-sem-ir-begin
  while (T.Make().Ok()) {
    if (T.Make().Ok()) {
      break;
    }
  }
  //@dump-sem-ir-end
}

fn F(ref c: Cpp.C) {
  Template(ref c);
}

// --- check_action_not_named.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  ~C();
  auto Get() const -> int;
  auto Ok() const -> bool;
  static auto Make() -> C;
};
''';

template constraint HasGet {
  fn Get(self) -> i32;
}

fn CallGet[template V: HasGet](unused x: V) -> i32 { return 0; }

// Passing `u`, whose type is the checked parameter `U`, to the `template`
// binding of `CallGet` adds an action that only checks `U` against `HasGet` in
// each specific. It has no splice in the body, so the statement's destroy does
// not name it, though it names the actions of `T.Make().Get()`.
fn Template[template T: type, U: type](unused ref a: T, u: U) -> i32 {
  //@dump-sem-ir-begin
  return CallGet(u) + T.Make().Get();
  //@dump-sem-ir-end
}

fn F(ref c: Cpp.C) -> i32 {
  return Template(ref c, c);
}

// --- conditional_arm_not_copied.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  ~C();
  auto Get() const -> int;
  auto Ok() const -> bool;
  static auto Make() -> C;
};
''';

// T.Make() creates an object in the selected arm. In the Cpp.C specific,
// the result is passed by address. Only the selected object is destroyed,
// and its address remains valid through the call to Ok.
fn Template[template T: type](unused ref a: T, b: bool) -> bool {
  //@dump-sem-ir-begin
  return (if b then T.Make() else T.Make()).Ok();
  //@dump-sem-ir-end
}

fn F(ref c: Cpp.C, b: bool) -> bool {
  return Template(ref c, b);
}

// --- destroy_after_each_expanded_statement.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  ~C();
  auto Get() const -> int;
  auto Ok() const -> bool;
  static auto Make() -> C;
};
''';

interface HasV {
  fn V(self) -> i32;
}

impl i32 as HasV {
  fn V(self) -> i32 { return self; }
}

fn Consume(n: i32, v: i32);

// The delayed call to `U.Make()` constructs one temporary per element.
// Each statement destroys its temporary after `Consume` returns.
fn Pack[template U: type, ... each T: HasV](ref u: U, ... each x: each T) -> auto {
  //@dump-sem-ir-begin
  ... Consume(U.Make().Get(), each x.V());
  return u.Get();
  //@dump-sem-ir-end
}

fn F(ref c: Cpp.C) -> i32 {
  let n: i32 = Pack(ref c, 1 as i32, 2 as i32);
  return n;
}

// CHECK:STDOUT: --- in_return.carbon = $in_return
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.f66: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.e68: type = pattern_type %T.d9f [template]
// CHECK:STDOUT:   %a.param_patt.54b: %pattern_type.e68 = ref_param_pattern [template]
// CHECK:STDOUT:   %a.patt.32f: %pattern_type.e68 = wrapper_binding_pattern a, %a.param_patt.54b [template]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %.695: type = type_of_inst @Template.%Make [template]
// CHECK:STDOUT:   %.e6b: %.695 = splice_inst @Template.%Make [template]
// CHECK:STDOUT:   %.5e1: type = type_of_inst @Template.%.loc16_17.3 [template]
// CHECK:STDOUT:   %.03f: %.5e1 = splice_inst @Template.%.loc16_17.3 [template]
// CHECK:STDOUT:   %.1c3: type = type_of_inst @Template.%Get [template]
// CHECK:STDOUT:   %.3a7: %.1c3 = splice_inst @Template.%Get [template]
// CHECK:STDOUT:   %.c54: type = type_of_inst @Template.%.loc16_23.3 [template]
// CHECK:STDOUT:   %.424: %.c54 = splice_inst @Template.%.loc16_23.3 [template]
// CHECK:STDOUT:   %.25d: %i32 = splice_inst @Template.%.loc16_24.3 [template]
// CHECK:STDOUT:   %.8bd: %empty_tuple.type = splice_inst @Template.%.loc16_24.5 [template]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %pattern_type.bbc: type = pattern_type %C [concrete]
// CHECK:STDOUT:   %.265: type = custom_layout_type {size=1, align=1} [concrete]
// CHECK:STDOUT:   %complete_type.d47: <witness> = complete_type_witness %.265 [concrete]
// CHECK:STDOUT:   %a.param_patt.500: %pattern_type.bbc = ref_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.80b: %pattern_type.bbc = wrapper_binding_pattern a, %a.param_patt.500 [concrete]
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
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.01e: init %i32 = splice_block %.238 {}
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
// CHECK:STDOUT: generic fn @Template(%T.loc14_23.2: type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Make: <instruction> = access_member_action %T.ref.loc16, Make [template]
// CHECK:STDOUT:   %.loc16_11.3: type = type_of_inst %Make [template = %.loc16_11.3 (constants.%.695)]
// CHECK:STDOUT:   %.loc16_11.4: @Template.%.loc16_11.3 (%.695) = splice_inst %Make [template = %.loc16_11.4 (constants.%.e6b)]
// CHECK:STDOUT:   %.loc16_17.3: <instruction> = call_action (%.loc16_11.2), false [template]
// CHECK:STDOUT:   %.loc16_17.4: type = type_of_inst %.loc16_17.3 [template = %.loc16_17.4 (constants.%.5e1)]
// CHECK:STDOUT:   %.loc16_17.5: @Template.%.loc16_17.4 (%.5e1) = splice_inst %.loc16_17.3 [template = %.loc16_17.5 (constants.%.03f)]
// CHECK:STDOUT:   %Get: <instruction> = access_member_action %.loc16_17.2, Get [template]
// CHECK:STDOUT:   %.loc16_18.3: type = type_of_inst %Get [template = %.loc16_18.3 (constants.%.1c3)]
// CHECK:STDOUT:   %.loc16_18.4: @Template.%.loc16_18.3 (%.1c3) = splice_inst %Get [template = %.loc16_18.4 (constants.%.3a7)]
// CHECK:STDOUT:   %.loc16_23.3: <instruction> = call_action (%.loc16_18.2), false [template]
// CHECK:STDOUT:   %.loc16_23.4: type = type_of_inst %.loc16_23.3 [template = %.loc16_23.4 (constants.%.c54)]
// CHECK:STDOUT:   %.loc16_23.5: @Template.%.loc16_23.4 (%.c54) = splice_inst %.loc16_23.3 [template = %.loc16_23.5 (constants.%.424)]
// CHECK:STDOUT:   %.loc16_24.3: <instruction> = convert_action %.loc16_23.2, constants.%i32, initializing [template]
// CHECK:STDOUT:   %.loc16_24.4: %i32 = splice_inst %.loc16_24.3 [template = %.loc16_24.4 (constants.%.25d)]
// CHECK:STDOUT:   %.loc16_24.5: <instruction> = destroy_temporaries_action (%.loc16_24.3, %.loc16_23.3, %Get, %.loc16_17.3, %Make) [template]
// CHECK:STDOUT:   %.loc16_24.6: %empty_tuple.type = splice_inst %.loc16_24.5 [template = %.loc16_24.6 (constants.%.8bd)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: ref @Template.%T.loc14_23.1 (%T.d9f)) -> out %return.param: %i32 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %T.ref.loc16: type = name_ref T, %T.loc14_23.2 [template = %T.loc14_23.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %.loc16_11.1: type = type_of_inst %Make [template = %.loc16_11.3 (constants.%.695)]
// CHECK:STDOUT:     %.loc16_11.2: @Template.%.loc16_11.3 (%.695) = splice_inst %Make [template = %.loc16_11.4 (constants.%.e6b)]
// CHECK:STDOUT:     %.loc16_17.1: type = type_of_inst %.loc16_17.3 [template = %.loc16_17.4 (constants.%.5e1)]
// CHECK:STDOUT:     %.loc16_17.2: @Template.%.loc16_17.4 (%.5e1) = splice_inst %.loc16_17.3 [template = %.loc16_17.5 (constants.%.03f)]
// CHECK:STDOUT:     %.loc16_18.1: type = type_of_inst %Get [template = %.loc16_18.3 (constants.%.1c3)]
// CHECK:STDOUT:     %.loc16_18.2: @Template.%.loc16_18.3 (%.1c3) = splice_inst %Get [template = %.loc16_18.4 (constants.%.3a7)]
// CHECK:STDOUT:     %.loc16_23.1: type = type_of_inst %.loc16_23.3 [template = %.loc16_23.4 (constants.%.c54)]
// CHECK:STDOUT:     %.loc16_23.2: @Template.%.loc16_23.4 (%.c54) = splice_inst %.loc16_23.3 [template = %.loc16_23.5 (constants.%.424)]
// CHECK:STDOUT:     %.loc16_24.1: %i32 = splice_inst %.loc16_24.3 [template = %.loc16_24.4 (constants.%.25d)]
// CHECK:STDOUT:     %.loc16_24.2: %empty_tuple.type = splice_inst %.loc16_24.5 [template = %.loc16_24.6 (constants.%.8bd)]
// CHECK:STDOUT:     return %.loc16_24.1
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Template(constants.%T.d9f) {
// CHECK:STDOUT:   %T.patt.loc14_23.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc14_23.1 => constants.%T.d9f
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.e68
// CHECK:STDOUT:   %a.param_patt.loc14_43.2 => constants.%a.param_patt.54b
// CHECK:STDOUT:   %a.patt.loc14_43.2 => constants.%a.patt.32f
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Template(constants.%C) {
// CHECK:STDOUT:   %T.patt.loc14_23.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc14_23.1 => constants.%C
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.bbc
// CHECK:STDOUT:   %a.param_patt.loc14_43.2 => constants.%a.param_patt.500
// CHECK:STDOUT:   %a.patt.loc14_43.2 => constants.%a.patt.80b
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.d47
// CHECK:STDOUT:   %Make => constants.%inst.name_ref
// CHECK:STDOUT:   %.loc16_11.3 => constants.%C.Make.cpp_overload_set.type
// CHECK:STDOUT:   %.loc16_11.4 => constants.%C.Make.cpp_overload_set.value
// CHECK:STDOUT:   %.loc16_17.3 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc16_17.4 => constants.%C
// CHECK:STDOUT:   %.loc16_17.5 => <not constant>
// CHECK:STDOUT:   %Get => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc16_18.3 => <bound method>
// CHECK:STDOUT:   %.loc16_18.4 => <not constant>
// CHECK:STDOUT:   %.loc16_23.3 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc16_23.4 => constants.%i32
// CHECK:STDOUT:   %.loc16_23.5 => <not constant>
// CHECK:STDOUT:   %.loc16_24.3 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc16_24.4 => <not constant>
// CHECK:STDOUT:   %.loc16_24.5 => constants.%inst.splice_block.426619.5
// CHECK:STDOUT:   %.loc16_24.6 => <not constant>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- let_extended.carbon = $let_extended
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.f66dc0.1: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.d9fe7a.1: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.e68: type = pattern_type %T.d9fe7a.1 [template]
// CHECK:STDOUT:   %a.param_patt.54b: %pattern_type.e68 = ref_param_pattern [template]
// CHECK:STDOUT:   %a.patt.32f: %pattern_type.e68 = wrapper_binding_pattern a, %a.param_patt.54b [template]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %x.patt.920: %pattern_type.e68 = value_binding_pattern x [template]
// CHECK:STDOUT:   %.695: type = type_of_inst @Template.%Make [template]
// CHECK:STDOUT:   %.e6b: %.695 = splice_inst @Template.%Make [template]
// CHECK:STDOUT:   %.5e1: type = type_of_inst @Template.%.loc16_21.5 [template]
// CHECK:STDOUT:   %.03f: %.5e1 = splice_inst @Template.%.loc16_21.5 [template]
// CHECK:STDOUT:   %.ea7: %T.d9fe7a.1 = splice_inst @Template.%.loc16_21.8 [template]
// CHECK:STDOUT:   %.3a2: type = type_of_inst @Template.%Ok [template]
// CHECK:STDOUT:   %.662: %.3a2 = splice_inst @Template.%Ok [template]
// CHECK:STDOUT:   %.b33: type = type_of_inst @Template.%.loc18_17.3 [template]
// CHECK:STDOUT:   %.124: %.b33 = splice_inst @Template.%.loc18_17.3 [template]
// CHECK:STDOUT:   %.ac3: bool = splice_inst @Template.%.loc18_18.3 [template]
// CHECK:STDOUT:   %.c67: %empty_tuple.type = splice_inst @Template.%.loc18_18.5 [template]
// CHECK:STDOUT:   %false: bool = bool_literal false [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.d17: <witness> = impl_witness imports.%Copy.impl_witness_table.99c [concrete]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value bool, (%Copy.impl_witness.d17) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.8ad: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [concrete]
// CHECK:STDOUT:   %.690: type = fn_type_with_self_type %Copy.WithSelf.Op.type.8ad, %Copy.facet [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.type: type = fn_type @bool.as.Copy.impl.Op [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op: %bool.as.Copy.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.bound: <bound method> = bound_method %false, %bool.as.Copy.impl.Op [concrete]
// CHECK:STDOUT:   %.34e: %empty_tuple.type = splice_inst @Template.%.loc16_21.10 [template]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %pattern_type.bbc: type = pattern_type %C [concrete]
// CHECK:STDOUT:   %.265: type = custom_layout_type {size=1, align=1} [concrete]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness %.265 [concrete]
// CHECK:STDOUT:   %a.param_patt.500: %pattern_type.bbc = ref_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.80b: %pattern_type.bbc = wrapper_binding_pattern a, %a.param_patt.500 [concrete]
// CHECK:STDOUT:   %x.patt.809: %pattern_type.bbc = value_binding_pattern x [concrete]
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
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.5de: %C = splice_block %.0e5 {
// CHECK:STDOUT:       %.d6b: ref %C = temporary %.126, %.f75
// CHECK:STDOUT:       %.0e5: %C = acquire_value %.d6b
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %C.Ok.cpp_overload_set.type: type = cpp_overload_set_type @C.Ok.cpp_overload_set [concrete]
// CHECK:STDOUT:   %C.Ok.cpp_overload_set.value: %C.Ok.cpp_overload_set.type = cpp_overload_set_value @C.Ok.cpp_overload_set [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.be1: <bound method> = splice_block %bound_method {
// CHECK:STDOUT:       %.826: %C = specific_inst @Template.%x.ref, @Template(%C)
// CHECK:STDOUT:       %Ok.ref: %C.Ok.cpp_overload_set.type = name_ref Ok, imports.%C.Ok.cpp_overload_set.value [concrete = %C.Ok.cpp_overload_set.value]
// CHECK:STDOUT:       %bound_method: <bound method> = bound_method %.826, %Ok.ref
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ptr.bb2: type = ptr_type bool [concrete]
// CHECK:STDOUT:   %Ok__carbon_thunk.type: type = fn_type @Ok__carbon_thunk [concrete]
// CHECK:STDOUT:   %Ok__carbon_thunk: %Ok__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.08b: init bool = splice_block %.259 {
// CHECK:STDOUT:       %.eed: ref bool = temporary_storage
// CHECK:STDOUT:       %addr.478: %ptr.bb2 = addr_of %.eed
// CHECK:STDOUT:       %Ok__carbon_thunk.call: init %empty_tuple.type = call imports.%Ok__carbon_thunk.decl(%.826, %addr.478)
// CHECK:STDOUT:       %.259: init bool to %.eed = mark_in_place_init %Ok__carbon_thunk.call
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.5: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.6ae: init bool = splice_block %.08b {}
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
// CHECK:STDOUT:   %inst.splice_block.426619.6: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.17de74.1: init %empty_tuple.type = splice_block %SelfDestruct.call.a39fc8.2 {
// CHECK:STDOUT:       %Destroy.facet.c15dbc.4: %Destroy.type = facet_value %C, (%custom_witness.62e, %DestroyImpl.impl_witness.dc9) [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       %.1467f8.3: %Destroy.type = converted %C, %Destroy.facet.c15dbc.4 [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       %Destroy.facet.c15dbc.5: %Destroy.type = facet_value %C, (%custom_witness.62e, %DestroyImpl.impl_witness.dc9) [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       %.1467f8.4: %Destroy.type = converted %C, %Destroy.facet.c15dbc.5 [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call.a39fc8.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.682aee.3(%.d6b)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.7: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.17de74.2: init %empty_tuple.type = splice_block %SelfDestruct.call.a39fc8.1 {
// CHECK:STDOUT:       %Destroy.facet.c15dbc.2: %Destroy.type = facet_value %C, (%custom_witness.62e, %DestroyImpl.impl_witness.dc9) [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       %.1467f8.1: %Destroy.type = converted %C, %Destroy.facet.c15dbc.2 [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       %Destroy.facet.c15dbc.3: %Destroy.type = facet_value %C, (%custom_witness.62e, %DestroyImpl.impl_witness.dc9) [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       %.1467f8.2: %Destroy.type = converted %C, %Destroy.facet.c15dbc.3 [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call.a39fc8.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.682aee.2(%.d6b)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.613: %bool.as.Copy.impl.Op.type = import_ref Core//prelude/copy, loc{{\d+_\d+}}, loaded [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %Copy.impl_witness_table.99c = impl_witness_table (%Core.import_ref.613), @bool.as.Copy.impl [concrete]
// CHECK:STDOUT:   %C.Make.cpp_overload_set.value: %C.Make.cpp_overload_set.type = cpp_overload_set_value @C.Make.cpp_overload_set [concrete = constants.%C.Make.cpp_overload_set.value]
// CHECK:STDOUT:   %Make__carbon_thunk.decl: %Make__carbon_thunk.type = fn_decl @Make__carbon_thunk [concrete = constants.%Make__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %C.Ok.cpp_overload_set.value: %C.Ok.cpp_overload_set.type = cpp_overload_set_value @C.Ok.cpp_overload_set [concrete = constants.%C.Ok.cpp_overload_set.value]
// CHECK:STDOUT:   %Ok__carbon_thunk.decl: %Ok__carbon_thunk.type = fn_decl @Ok__carbon_thunk [concrete = constants.%Ok__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.25a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.25a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Template(%T.loc14_23.2: type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %x.patt.loc16_8.2: @Template.%pattern_type (%pattern_type.e68) = value_binding_pattern x [template = %x.patt.loc16_8.2 (constants.%x.patt.920)]
// CHECK:STDOUT:   %Make: <instruction> = access_member_action %T.ref.loc16_14, Make [template]
// CHECK:STDOUT:   %.loc16_15.3: type = type_of_inst %Make [template = %.loc16_15.3 (constants.%.695)]
// CHECK:STDOUT:   %.loc16_15.4: @Template.%.loc16_15.3 (%.695) = splice_inst %Make [template = %.loc16_15.4 (constants.%.e6b)]
// CHECK:STDOUT:   %.loc16_21.5: <instruction> = call_action (%.loc16_15.2), false [template]
// CHECK:STDOUT:   %.loc16_21.6: type = type_of_inst %.loc16_21.5 [template = %.loc16_21.6 (constants.%.5e1)]
// CHECK:STDOUT:   %.loc16_21.7: @Template.%.loc16_21.6 (%.5e1) = splice_inst %.loc16_21.5 [template = %.loc16_21.7 (constants.%.03f)]
// CHECK:STDOUT:   %.loc16_21.8: <instruction> = convert_to_value_action %.loc16_21.2, %T.loc14_23.1 [template]
// CHECK:STDOUT:   %.loc16_21.9: @Template.%T.loc14_23.1 (%T.d9fe7a.1) = splice_inst %.loc16_21.8 [template = %.loc16_21.9 (constants.%.ea7)]
// CHECK:STDOUT:   %Ok: <instruction> = access_member_action %x.ref, Ok [template]
// CHECK:STDOUT:   %.loc18_13.3: type = type_of_inst %Ok [template = %.loc18_13.3 (constants.%.3a2)]
// CHECK:STDOUT:   %.loc18_13.4: @Template.%.loc18_13.3 (%.3a2) = splice_inst %Ok [template = %.loc18_13.4 (constants.%.662)]
// CHECK:STDOUT:   %.loc18_17.3: <instruction> = call_action (%.loc18_13.2), false [template]
// CHECK:STDOUT:   %.loc18_17.4: type = type_of_inst %.loc18_17.3 [template = %.loc18_17.4 (constants.%.b33)]
// CHECK:STDOUT:   %.loc18_17.5: @Template.%.loc18_17.4 (%.b33) = splice_inst %.loc18_17.3 [template = %.loc18_17.5 (constants.%.124)]
// CHECK:STDOUT:   %.loc18_18.3: <instruction> = convert_action %.loc18_17.2, bool, initializing [template]
// CHECK:STDOUT:   %.loc18_18.4: bool = splice_inst %.loc18_18.3 [template = %.loc18_18.4 (constants.%.ac3)]
// CHECK:STDOUT:   %.loc18_18.5: <instruction> = destroy_temporaries_action (%.loc18_18.3, %.loc18_17.3, %Ok, %.loc16_21.8, %.loc16_21.5, %Make) [template]
// CHECK:STDOUT:   %.loc18_18.6: %empty_tuple.type = splice_inst %.loc18_18.5 [template = %.loc18_18.6 (constants.%.c67)]
// CHECK:STDOUT:   %.loc16_21.10: <instruction> = destroy_temporaries_action (%.loc16_21.8, %.loc16_21.5, %Make) [template]
// CHECK:STDOUT:   %.loc16_21.11: %empty_tuple.type = splice_inst %.loc16_21.10 [template = %.loc16_21.11 (constants.%.34e)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: ref @Template.%T.loc14_23.1 (%T.d9fe7a.1), %b.param: bool) -> out %return.param: bool {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %T.ref.loc16_14: type = name_ref T, %T.loc14_23.2 [template = %T.loc14_23.1 (constants.%T.d9fe7a.1)]
// CHECK:STDOUT:     %.loc16_15.1: type = type_of_inst %Make [template = %.loc16_15.3 (constants.%.695)]
// CHECK:STDOUT:     %.loc16_15.2: @Template.%.loc16_15.3 (%.695) = splice_inst %Make [template = %.loc16_15.4 (constants.%.e6b)]
// CHECK:STDOUT:     %.loc16_21.1: type = type_of_inst %.loc16_21.5 [template = %.loc16_21.6 (constants.%.5e1)]
// CHECK:STDOUT:     %.loc16_21.2: @Template.%.loc16_21.6 (%.5e1) = splice_inst %.loc16_21.5 [template = %.loc16_21.7 (constants.%.03f)]
// CHECK:STDOUT:     %.loc16_21.3: @Template.%T.loc14_23.1 (%T.d9fe7a.1) = splice_inst %.loc16_21.8 [template = %.loc16_21.9 (constants.%.ea7)]
// CHECK:STDOUT:     %T.ref.loc16_10: type = name_ref T, %T.loc14_23.2 [template = %T.loc14_23.1 (constants.%T.d9fe7a.1)]
// CHECK:STDOUT:     %x: @Template.%T.loc14_23.1 (%T.d9fe7a.1) = wrapper_binding x, %.loc16_21.3
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %x.patt.loc16_8.1: @Template.%pattern_type (%pattern_type.e68) = value_binding_pattern x [template = %x.patt.loc16_8.2 (constants.%x.patt.920)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b.ref: bool = name_ref b, %b
// CHECK:STDOUT:     if %b.ref br !if.then else br !if.else
// CHECK:STDOUT:
// CHECK:STDOUT:   !if.then:
// CHECK:STDOUT:     %x.ref: @Template.%T.loc14_23.1 (%T.d9fe7a.1) = name_ref x, %x
// CHECK:STDOUT:     %.loc18_13.1: type = type_of_inst %Ok [template = %.loc18_13.3 (constants.%.3a2)]
// CHECK:STDOUT:     %.loc18_13.2: @Template.%.loc18_13.3 (%.3a2) = splice_inst %Ok [template = %.loc18_13.4 (constants.%.662)]
// CHECK:STDOUT:     %.loc18_17.1: type = type_of_inst %.loc18_17.3 [template = %.loc18_17.4 (constants.%.b33)]
// CHECK:STDOUT:     %.loc18_17.2: @Template.%.loc18_17.4 (%.b33) = splice_inst %.loc18_17.3 [template = %.loc18_17.5 (constants.%.124)]
// CHECK:STDOUT:     %.loc18_18.1: bool = splice_inst %.loc18_18.3 [template = %.loc18_18.4 (constants.%.ac3)]
// CHECK:STDOUT:     %.loc18_18.2: %empty_tuple.type = splice_inst %.loc18_18.5 [template = %.loc18_18.6 (constants.%.c67)]
// CHECK:STDOUT:     return %.loc18_18.1
// CHECK:STDOUT:
// CHECK:STDOUT:   !if.else:
// CHECK:STDOUT:     %false: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:     %impl.elem0: %.690 = impl_witness_access constants.%Copy.impl_witness.d17, element0 [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:     %bound_method: <bound method> = bound_method %false, %impl.elem0 [concrete = constants.%bool.as.Copy.impl.Op.bound]
// CHECK:STDOUT:     %bool.as.Copy.impl.Op.call: init bool = call %bound_method(%false) [concrete = constants.%false]
// CHECK:STDOUT:     %.loc16_21.4: %empty_tuple.type = splice_inst %.loc16_21.10 [template = %.loc16_21.11 (constants.%.34e)]
// CHECK:STDOUT:     return %bool.as.Copy.impl.Op.call
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Template(constants.%T.d9fe7a.1) {
// CHECK:STDOUT:   %T.patt.loc14_23.2 => constants.%T.patt.f66dc0.1
// CHECK:STDOUT:   %T.loc14_23.1 => constants.%T.d9fe7a.1
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.e68
// CHECK:STDOUT:   %a.param_patt.loc14_43.2 => constants.%a.param_patt.54b
// CHECK:STDOUT:   %a.patt.loc14_43.2 => constants.%a.patt.32f
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Template(constants.%C) {
// CHECK:STDOUT:   %T.patt.loc14_23.2 => constants.%T.patt.f66dc0.1
// CHECK:STDOUT:   %T.loc14_23.1 => constants.%C
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.bbc
// CHECK:STDOUT:   %a.param_patt.loc14_43.2 => constants.%a.param_patt.500
// CHECK:STDOUT:   %a.patt.loc14_43.2 => constants.%a.patt.80b
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type
// CHECK:STDOUT:   %x.patt.loc16_8.2 => constants.%x.patt.809
// CHECK:STDOUT:   %Make => constants.%inst.name_ref
// CHECK:STDOUT:   %.loc16_15.3 => constants.%C.Make.cpp_overload_set.type
// CHECK:STDOUT:   %.loc16_15.4 => constants.%C.Make.cpp_overload_set.value
// CHECK:STDOUT:   %.loc16_21.5 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc16_21.6 => constants.%C
// CHECK:STDOUT:   %.loc16_21.7 => <not constant>
// CHECK:STDOUT:   %.loc16_21.8 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc16_21.9 => <not constant>
// CHECK:STDOUT:   %Ok => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc18_13.3 => <bound method>
// CHECK:STDOUT:   %.loc18_13.4 => <not constant>
// CHECK:STDOUT:   %.loc18_17.3 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc18_17.4 => bool
// CHECK:STDOUT:   %.loc18_17.5 => <not constant>
// CHECK:STDOUT:   %.loc18_18.3 => constants.%inst.splice_block.426619.5
// CHECK:STDOUT:   %.loc18_18.4 => <not constant>
// CHECK:STDOUT:   %.loc18_18.5 => constants.%inst.splice_block.426619.6
// CHECK:STDOUT:   %.loc18_18.6 => <not constant>
// CHECK:STDOUT:   %.loc16_21.10 => constants.%inst.splice_block.426619.7
// CHECK:STDOUT:   %.loc16_21.11 => <not constant>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- and_operand.carbon = $and_operand
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.f66dc0.1: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.d9fe7a.1: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.e68: type = pattern_type %T.d9fe7a.1 [template]
// CHECK:STDOUT:   %a.param_patt.54b: %pattern_type.e68 = ref_param_pattern [template]
// CHECK:STDOUT:   %a.patt.32f: %pattern_type.e68 = wrapper_binding_pattern a, %a.param_patt.54b [template]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %false: bool = bool_literal false [concrete]
// CHECK:STDOUT:   %.695: type = type_of_inst @Template.%Make [template]
// CHECK:STDOUT:   %.e6b: %.695 = splice_inst @Template.%Make [template]
// CHECK:STDOUT:   %.5e1: type = type_of_inst @Template.%.loc16_23.6 [template]
// CHECK:STDOUT:   %.03f: %.5e1 = splice_inst @Template.%.loc16_23.6 [template]
// CHECK:STDOUT:   %.3a2: type = type_of_inst @Template.%Ok [template]
// CHECK:STDOUT:   %.662: %.3a2 = splice_inst @Template.%Ok [template]
// CHECK:STDOUT:   %.b33: type = type_of_inst @Template.%.loc16_28.6 [template]
// CHECK:STDOUT:   %.124: %.b33 = splice_inst @Template.%.loc16_28.6 [template]
// CHECK:STDOUT:   %.498: bool = splice_inst @Template.%.loc16_12.16 [template]
// CHECK:STDOUT:   %.5a2: %empty_tuple.type = splice_inst @Template.%.loc16_17.8 [template]
// CHECK:STDOUT:   %.3ef: %empty_tuple.type = splice_inst @Template.%.loc16_17.9 [template]
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete]
// CHECK:STDOUT:   %.c3f: %empty_tuple.type = splice_inst @Template.%.loc16_23.9 [template]
// CHECK:STDOUT:   %.0db: %empty_tuple.type = splice_inst @Template.%.loc16_23.10 [template]
// CHECK:STDOUT:   %.6bb: %empty_tuple.type = splice_inst @Template.%.loc16_24.8 [template]
// CHECK:STDOUT:   %.e82: %empty_tuple.type = splice_inst @Template.%.loc16_24.9 [template]
// CHECK:STDOUT:   %.b6d: %empty_tuple.type = splice_inst @Template.%.loc16_28.9 [template]
// CHECK:STDOUT:   %.3ae: %empty_tuple.type = splice_inst @Template.%.loc16_28.10 [template]
// CHECK:STDOUT:   %.b54: %empty_tuple.type = splice_inst @Template.%.loc16_12.18 [template]
// CHECK:STDOUT:   %.1c7: %empty_tuple.type = splice_inst @Template.%.loc16_12.19 [template]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.d17: <witness> = impl_witness imports.%Copy.impl_witness_table.99c [concrete]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value bool, (%Copy.impl_witness.d17) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.8ad: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [concrete]
// CHECK:STDOUT:   %.690: type = fn_type_with_self_type %Copy.WithSelf.Op.type.8ad, %Copy.facet [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.type: type = fn_type @bool.as.Copy.impl.Op [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op: %bool.as.Copy.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %.64a: %empty_tuple.type = splice_inst @Template.%.loc16_12.22 [template]
// CHECK:STDOUT:   %.9a5: %empty_tuple.type = splice_inst @Template.%.loc16_12.24 [template]
// CHECK:STDOUT:   %.729: %empty_tuple.type = splice_inst @Template.%.loc16_12.26 [template]
// CHECK:STDOUT:   %.7a5: %empty_tuple.type = splice_inst @Template.%.loc16_12.28 [template]
// CHECK:STDOUT:   %.9d6: %empty_tuple.type = splice_inst @Template.%.loc16_12.30 [template]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %pattern_type.bbc: type = pattern_type %C [concrete]
// CHECK:STDOUT:   %.265: type = custom_layout_type {size=1, align=1} [concrete]
// CHECK:STDOUT:   %complete_type.d47: <witness> = complete_type_witness %.265 [concrete]
// CHECK:STDOUT:   %a.param_patt.500: %pattern_type.bbc = ref_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.80b: %pattern_type.bbc = wrapper_binding_pattern a, %a.param_patt.500 [concrete]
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
// CHECK:STDOUT:   %C.Ok.cpp_overload_set.type: type = cpp_overload_set_type @C.Ok.cpp_overload_set [concrete]
// CHECK:STDOUT:   %C.Ok.cpp_overload_set.value: %C.Ok.cpp_overload_set.type = cpp_overload_set_value @C.Ok.cpp_overload_set [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.6d9: <bound method> = splice_block %bound_method {
// CHECK:STDOUT:       %Ok.ref: %C.Ok.cpp_overload_set.type = name_ref Ok, imports.%C.Ok.cpp_overload_set.value [concrete = %C.Ok.cpp_overload_set.value]
// CHECK:STDOUT:       %.d6b: ref %C = temporary %.126, %.f75
// CHECK:STDOUT:       %bound_method: <bound method> = bound_method %.d6b, %Ok.ref
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ptr.bb2: type = ptr_type bool [concrete]
// CHECK:STDOUT:   %Ok__carbon_thunk.type: type = fn_type @Ok__carbon_thunk [concrete]
// CHECK:STDOUT:   %Ok__carbon_thunk: %Ok__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.3fd: init bool = splice_block %.93f {
// CHECK:STDOUT:       %.0e5: %C = acquire_value %.d6b
// CHECK:STDOUT:       %.eed: ref bool = temporary_storage
// CHECK:STDOUT:       %addr.478: %ptr.bb2 = addr_of %.eed
// CHECK:STDOUT:       %Ok__carbon_thunk.call: init %empty_tuple.type = call imports.%Ok__carbon_thunk.decl(%.0e5, %addr.478)
// CHECK:STDOUT:       %.93f: init bool to %.eed = mark_in_place_init %Ok__carbon_thunk.call
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.b3d: bool = splice_block %.6c0 {
// CHECK:STDOUT:       %.c1e: ref bool = temporary %.eed, %.3fd
// CHECK:STDOUT:       %.6c0: bool = acquire_value %.c1e
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.5: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.1: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.6: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.7: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.3: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.8: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.4: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %C.cpp_destructor.type: type = fn_type @C.cpp_destructor [concrete]
// CHECK:STDOUT:   %C.cpp_destructor: %C.cpp_destructor.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.62e: <witness> = custom_witness (%C.cpp_destructor), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.b17: %SubobjectDestroy.type = facet_value %C, (%custom_witness.62e) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.9: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.835: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {
// CHECK:STDOUT:       %.da7: ref %ptr.0a2 = temporary_storage
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.10: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.dc9: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {
// CHECK:STDOUT:       %addr.3bd: %ptr.0a2 = addr_of %.d6b
// CHECK:STDOUT:       assign %.da7, %addr.3bd
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.11: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.5: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.12: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.6: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.13: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.7: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.14: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.8: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.15: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.9: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.16: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.10: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %DestroyImpl.impl_witness.dc9: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.b17) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c15dbc.1: %Destroy.type = facet_value %C, (%custom_witness.62e, %DestroyImpl.impl_witness.dc9) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.17: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.087: init %empty_tuple.type = splice_block %SelfDestruct.call {
// CHECK:STDOUT:       %.989: %ptr.0a2 = acquire_value %.da7
// CHECK:STDOUT:       %.130: ref %C = deref %.989
// CHECK:STDOUT:       %Destroy.facet.c15dbc.2: %Destroy.type = facet_value %C, (%custom_witness.62e, %DestroyImpl.impl_witness.dc9) [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       %.1467f8.1: %Destroy.type = converted %C, %Destroy.facet.c15dbc.2 [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       %Destroy.facet.c15dbc.3: %Destroy.type = facet_value %C, (%custom_witness.62e, %DestroyImpl.impl_witness.dc9) [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       %.1467f8.2: %Destroy.type = converted %C, %Destroy.facet.c15dbc.3 [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn.682aee.2(%.130)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.18: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.11: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.19: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.12: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.613: %bool.as.Copy.impl.Op.type = import_ref Core//prelude/copy, loc{{\d+_\d+}}, loaded [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %Copy.impl_witness_table.99c = impl_witness_table (%Core.import_ref.613), @bool.as.Copy.impl [concrete]
// CHECK:STDOUT:   %C.Make.cpp_overload_set.value: %C.Make.cpp_overload_set.type = cpp_overload_set_value @C.Make.cpp_overload_set [concrete = constants.%C.Make.cpp_overload_set.value]
// CHECK:STDOUT:   %Make__carbon_thunk.decl: %Make__carbon_thunk.type = fn_decl @Make__carbon_thunk [concrete = constants.%Make__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %C.Ok.cpp_overload_set.value: %C.Ok.cpp_overload_set.type = cpp_overload_set_value @C.Ok.cpp_overload_set [concrete = constants.%C.Ok.cpp_overload_set.value]
// CHECK:STDOUT:   %Ok__carbon_thunk.decl: %Ok__carbon_thunk.type = fn_decl @Ok__carbon_thunk [concrete = constants.%Ok__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.25a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.25a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Template(%T.loc14_23.2: type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Make: <instruction> = access_member_action %T.ref.loc16, Make [template]
// CHECK:STDOUT:   %.loc16_17.6: type = type_of_inst %Make [template = %.loc16_17.6 (constants.%.695)]
// CHECK:STDOUT:   %.loc16_17.7: @Template.%.loc16_17.6 (%.695) = splice_inst %Make [template = %.loc16_17.7 (constants.%.e6b)]
// CHECK:STDOUT:   %.loc16_23.6: <instruction> = call_action (%.loc16_17.4), false [template]
// CHECK:STDOUT:   %.loc16_23.7: type = type_of_inst %.loc16_23.6 [template = %.loc16_23.7 (constants.%.5e1)]
// CHECK:STDOUT:   %.loc16_23.8: @Template.%.loc16_23.7 (%.5e1) = splice_inst %.loc16_23.6 [template = %.loc16_23.8 (constants.%.03f)]
// CHECK:STDOUT:   %Ok: <instruction> = access_member_action %.loc16_23.4, Ok [template]
// CHECK:STDOUT:   %.loc16_24.6: type = type_of_inst %Ok [template = %.loc16_24.6 (constants.%.3a2)]
// CHECK:STDOUT:   %.loc16_24.7: @Template.%.loc16_24.6 (%.3a2) = splice_inst %Ok [template = %.loc16_24.7 (constants.%.662)]
// CHECK:STDOUT:   %.loc16_28.6: <instruction> = call_action (%.loc16_24.4), false [template]
// CHECK:STDOUT:   %.loc16_28.7: type = type_of_inst %.loc16_28.6 [template = %.loc16_28.7 (constants.%.b33)]
// CHECK:STDOUT:   %.loc16_28.8: @Template.%.loc16_28.7 (%.b33) = splice_inst %.loc16_28.6 [template = %.loc16_28.8 (constants.%.124)]
// CHECK:STDOUT:   %.loc16_12.16: <instruction> = convert_to_value_action %.loc16_28.4, bool [template]
// CHECK:STDOUT:   %.loc16_12.17: bool = splice_inst %.loc16_12.16 [template = %.loc16_12.17 (constants.%.498)]
// CHECK:STDOUT:   %.loc16_17.8: <instruction> = guard_temporaries_action %Make, false [template]
// CHECK:STDOUT:   %.loc16_17.9: <instruction> = guard_temporaries_action %Make, true [template]
// CHECK:STDOUT:   %.loc16_17.10: %empty_tuple.type = splice_inst %.loc16_17.8 [template = %.loc16_17.10 (constants.%.5a2)]
// CHECK:STDOUT:   %.loc16_17.11: %empty_tuple.type = splice_inst %.loc16_17.9 [template = %.loc16_17.11 (constants.%.3ef)]
// CHECK:STDOUT:   %.loc16_23.9: <instruction> = guard_temporaries_action %.loc16_23.6, false [template]
// CHECK:STDOUT:   %.loc16_23.10: <instruction> = guard_temporaries_action %.loc16_23.6, true [template]
// CHECK:STDOUT:   %.loc16_23.11: %empty_tuple.type = splice_inst %.loc16_23.9 [template = %.loc16_23.11 (constants.%.c3f)]
// CHECK:STDOUT:   %.loc16_23.12: %empty_tuple.type = splice_inst %.loc16_23.10 [template = %.loc16_23.12 (constants.%.0db)]
// CHECK:STDOUT:   %.loc16_24.8: <instruction> = guard_temporaries_action %Ok, false [template]
// CHECK:STDOUT:   %.loc16_24.9: <instruction> = guard_temporaries_action %Ok, true [template]
// CHECK:STDOUT:   %.loc16_24.10: %empty_tuple.type = splice_inst %.loc16_24.8 [template = %.loc16_24.10 (constants.%.6bb)]
// CHECK:STDOUT:   %.loc16_24.11: %empty_tuple.type = splice_inst %.loc16_24.9 [template = %.loc16_24.11 (constants.%.e82)]
// CHECK:STDOUT:   %.loc16_28.9: <instruction> = guard_temporaries_action %.loc16_28.6, false [template]
// CHECK:STDOUT:   %.loc16_28.10: <instruction> = guard_temporaries_action %.loc16_28.6, true [template]
// CHECK:STDOUT:   %.loc16_28.11: %empty_tuple.type = splice_inst %.loc16_28.9 [template = %.loc16_28.11 (constants.%.b6d)]
// CHECK:STDOUT:   %.loc16_28.12: %empty_tuple.type = splice_inst %.loc16_28.10 [template = %.loc16_28.12 (constants.%.3ae)]
// CHECK:STDOUT:   %.loc16_12.18: <instruction> = guard_temporaries_action %.loc16_12.16, false [template]
// CHECK:STDOUT:   %.loc16_12.19: <instruction> = guard_temporaries_action %.loc16_12.16, true [template]
// CHECK:STDOUT:   %.loc16_12.20: %empty_tuple.type = splice_inst %.loc16_12.18 [template = %.loc16_12.20 (constants.%.b54)]
// CHECK:STDOUT:   %.loc16_12.21: %empty_tuple.type = splice_inst %.loc16_12.19 [template = %.loc16_12.21 (constants.%.1c7)]
// CHECK:STDOUT:   %.loc16_12.22: <instruction> = destroy_temporaries_action (%.loc16_12.16) [template]
// CHECK:STDOUT:   %.loc16_12.23: %empty_tuple.type = splice_inst %.loc16_12.22 [template = %.loc16_12.23 (constants.%.64a)]
// CHECK:STDOUT:   %.loc16_12.24: <instruction> = destroy_temporaries_action (%.loc16_28.6) [template]
// CHECK:STDOUT:   %.loc16_12.25: %empty_tuple.type = splice_inst %.loc16_12.24 [template = %.loc16_12.25 (constants.%.9a5)]
// CHECK:STDOUT:   %.loc16_12.26: <instruction> = destroy_temporaries_action (%Ok) [template]
// CHECK:STDOUT:   %.loc16_12.27: %empty_tuple.type = splice_inst %.loc16_12.26 [template = %.loc16_12.27 (constants.%.729)]
// CHECK:STDOUT:   %.loc16_12.28: <instruction> = destroy_temporaries_action (%.loc16_23.6) [template]
// CHECK:STDOUT:   %.loc16_12.29: %empty_tuple.type = splice_inst %.loc16_12.28 [template = %.loc16_12.29 (constants.%.7a5)]
// CHECK:STDOUT:   %.loc16_12.30: <instruction> = destroy_temporaries_action (%Make) [template]
// CHECK:STDOUT:   %.loc16_12.31: %empty_tuple.type = splice_inst %.loc16_12.30 [template = %.loc16_12.31 (constants.%.9d6)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: ref @Template.%T.loc14_23.1 (%T.d9fe7a.1), %b.param: bool) -> out %return.param: bool {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %b.ref: bool = name_ref b, %b
// CHECK:STDOUT:     %false.loc16_12.1: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:     %.loc16_17.1: ref bool = temporary_storage
// CHECK:STDOUT:     %false.loc16_17: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:     assign %.loc16_17.1, %false.loc16_17
// CHECK:STDOUT:     %.loc16_17.2: %empty_tuple.type = splice_inst %.loc16_17.8 [template = %.loc16_17.10 (constants.%.5a2)]
// CHECK:STDOUT:     %.loc16_23.1: ref bool = temporary_storage
// CHECK:STDOUT:     %false.loc16_23: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:     assign %.loc16_23.1, %false.loc16_23
// CHECK:STDOUT:     %.loc16_23.2: %empty_tuple.type = splice_inst %.loc16_23.9 [template = %.loc16_23.11 (constants.%.c3f)]
// CHECK:STDOUT:     %.loc16_24.1: ref bool = temporary_storage
// CHECK:STDOUT:     %false.loc16_24: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:     assign %.loc16_24.1, %false.loc16_24
// CHECK:STDOUT:     %.loc16_24.2: %empty_tuple.type = splice_inst %.loc16_24.8 [template = %.loc16_24.10 (constants.%.6bb)]
// CHECK:STDOUT:     %.loc16_28.1: ref bool = temporary_storage
// CHECK:STDOUT:     %false.loc16_28: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:     assign %.loc16_28.1, %false.loc16_28
// CHECK:STDOUT:     %.loc16_28.2: %empty_tuple.type = splice_inst %.loc16_28.9 [template = %.loc16_28.11 (constants.%.b6d)]
// CHECK:STDOUT:     %.loc16_12.1: ref bool = temporary_storage
// CHECK:STDOUT:     %false.loc16_12.2: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:     assign %.loc16_12.1, %false.loc16_12.2
// CHECK:STDOUT:     %.loc16_12.2: %empty_tuple.type = splice_inst %.loc16_12.18 [template = %.loc16_12.20 (constants.%.b54)]
// CHECK:STDOUT:     if %b.ref br !and.rhs else br !and.result(%false.loc16_12.1)
// CHECK:STDOUT:
// CHECK:STDOUT:   !and.rhs:
// CHECK:STDOUT:     %T.ref.loc16: type = name_ref T, %T.loc14_23.2 [template = %T.loc14_23.1 (constants.%T.d9fe7a.1)]
// CHECK:STDOUT:     %.loc16_17.3: type = type_of_inst %Make [template = %.loc16_17.6 (constants.%.695)]
// CHECK:STDOUT:     %.loc16_17.4: @Template.%.loc16_17.6 (%.695) = splice_inst %Make [template = %.loc16_17.7 (constants.%.e6b)]
// CHECK:STDOUT:     %.loc16_23.3: type = type_of_inst %.loc16_23.6 [template = %.loc16_23.7 (constants.%.5e1)]
// CHECK:STDOUT:     %.loc16_23.4: @Template.%.loc16_23.7 (%.5e1) = splice_inst %.loc16_23.6 [template = %.loc16_23.8 (constants.%.03f)]
// CHECK:STDOUT:     %.loc16_24.3: type = type_of_inst %Ok [template = %.loc16_24.6 (constants.%.3a2)]
// CHECK:STDOUT:     %.loc16_24.4: @Template.%.loc16_24.6 (%.3a2) = splice_inst %Ok [template = %.loc16_24.7 (constants.%.662)]
// CHECK:STDOUT:     %.loc16_28.3: type = type_of_inst %.loc16_28.6 [template = %.loc16_28.7 (constants.%.b33)]
// CHECK:STDOUT:     %.loc16_28.4: @Template.%.loc16_28.7 (%.b33) = splice_inst %.loc16_28.6 [template = %.loc16_28.8 (constants.%.124)]
// CHECK:STDOUT:     %.loc16_12.3: bool = splice_inst %.loc16_12.16 [template = %.loc16_12.17 (constants.%.498)]
// CHECK:STDOUT:     %.loc16_17.5: %empty_tuple.type = splice_inst %.loc16_17.9 [template = %.loc16_17.11 (constants.%.3ef)]
// CHECK:STDOUT:     %true.loc16_17: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:     assign %.loc16_17.1, %true.loc16_17
// CHECK:STDOUT:     %.loc16_23.5: %empty_tuple.type = splice_inst %.loc16_23.10 [template = %.loc16_23.12 (constants.%.0db)]
// CHECK:STDOUT:     %true.loc16_23: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:     assign %.loc16_23.1, %true.loc16_23
// CHECK:STDOUT:     %.loc16_24.5: %empty_tuple.type = splice_inst %.loc16_24.9 [template = %.loc16_24.11 (constants.%.e82)]
// CHECK:STDOUT:     %true.loc16_24: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:     assign %.loc16_24.1, %true.loc16_24
// CHECK:STDOUT:     %.loc16_28.5: %empty_tuple.type = splice_inst %.loc16_28.10 [template = %.loc16_28.12 (constants.%.3ae)]
// CHECK:STDOUT:     %true.loc16_28: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:     assign %.loc16_28.1, %true.loc16_28
// CHECK:STDOUT:     %.loc16_12.4: %empty_tuple.type = splice_inst %.loc16_12.19 [template = %.loc16_12.21 (constants.%.1c7)]
// CHECK:STDOUT:     %true.loc16_12: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:     assign %.loc16_12.1, %true.loc16_12
// CHECK:STDOUT:     br !and.result(%.loc16_12.3)
// CHECK:STDOUT:
// CHECK:STDOUT:   !and.result:
// CHECK:STDOUT:     %.loc16_12.5: bool = block_arg !and.result
// CHECK:STDOUT:     %impl.elem0: %.690 = impl_witness_access constants.%Copy.impl_witness.d17, element0 [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:     %bound_method: <bound method> = bound_method %.loc16_12.5, %impl.elem0
// CHECK:STDOUT:     %bool.as.Copy.impl.Op.call: init bool = call %bound_method(%.loc16_12.5)
// CHECK:STDOUT:     %.loc16_12.6: bool = acquire_value %.loc16_12.1
// CHECK:STDOUT:     if %.loc16_12.6 br !.loc16_12.1 else br !.loc16_12.2
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc16_12.1:
// CHECK:STDOUT:     %.loc16_12.7: %empty_tuple.type = splice_inst %.loc16_12.22 [template = %.loc16_12.23 (constants.%.64a)]
// CHECK:STDOUT:     br !.loc16_12.2
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc16_12.2:
// CHECK:STDOUT:     %.loc16_12.8: bool = acquire_value %.loc16_28.1
// CHECK:STDOUT:     if %.loc16_12.8 br !.loc16_12.3 else br !.loc16_12.4
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc16_12.3:
// CHECK:STDOUT:     %.loc16_12.9: %empty_tuple.type = splice_inst %.loc16_12.24 [template = %.loc16_12.25 (constants.%.9a5)]
// CHECK:STDOUT:     br !.loc16_12.4
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc16_12.4:
// CHECK:STDOUT:     %.loc16_12.10: bool = acquire_value %.loc16_24.1
// CHECK:STDOUT:     if %.loc16_12.10 br !.loc16_12.5 else br !.loc16_12.6
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc16_12.5:
// CHECK:STDOUT:     %.loc16_12.11: %empty_tuple.type = splice_inst %.loc16_12.26 [template = %.loc16_12.27 (constants.%.729)]
// CHECK:STDOUT:     br !.loc16_12.6
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc16_12.6:
// CHECK:STDOUT:     %.loc16_12.12: bool = acquire_value %.loc16_23.1
// CHECK:STDOUT:     if %.loc16_12.12 br !.loc16_12.7 else br !.loc16_12.8
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc16_12.7:
// CHECK:STDOUT:     %.loc16_12.13: %empty_tuple.type = splice_inst %.loc16_12.28 [template = %.loc16_12.29 (constants.%.7a5)]
// CHECK:STDOUT:     br !.loc16_12.8
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc16_12.8:
// CHECK:STDOUT:     %.loc16_12.14: bool = acquire_value %.loc16_17.1
// CHECK:STDOUT:     if %.loc16_12.14 br !.loc16_12.9 else br !.loc16_12.10
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc16_12.9:
// CHECK:STDOUT:     %.loc16_12.15: %empty_tuple.type = splice_inst %.loc16_12.30 [template = %.loc16_12.31 (constants.%.9d6)]
// CHECK:STDOUT:     br !.loc16_12.10
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc16_12.10:
// CHECK:STDOUT:     return %bool.as.Copy.impl.Op.call
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16(%self.param: ref bool) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Template(constants.%T.d9fe7a.1) {
// CHECK:STDOUT:   %T.patt.loc14_23.2 => constants.%T.patt.f66dc0.1
// CHECK:STDOUT:   %T.loc14_23.1 => constants.%T.d9fe7a.1
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.e68
// CHECK:STDOUT:   %a.param_patt.loc14_43.2 => constants.%a.param_patt.54b
// CHECK:STDOUT:   %a.patt.loc14_43.2 => constants.%a.patt.32f
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Template(constants.%C) {
// CHECK:STDOUT:   %T.patt.loc14_23.2 => constants.%T.patt.f66dc0.1
// CHECK:STDOUT:   %T.loc14_23.1 => constants.%C
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.bbc
// CHECK:STDOUT:   %a.param_patt.loc14_43.2 => constants.%a.param_patt.500
// CHECK:STDOUT:   %a.patt.loc14_43.2 => constants.%a.patt.80b
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.d47
// CHECK:STDOUT:   %Make => constants.%inst.name_ref
// CHECK:STDOUT:   %.loc16_17.6 => constants.%C.Make.cpp_overload_set.type
// CHECK:STDOUT:   %.loc16_17.7 => constants.%C.Make.cpp_overload_set.value
// CHECK:STDOUT:   %.loc16_23.6 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc16_23.7 => constants.%C
// CHECK:STDOUT:   %.loc16_23.8 => <not constant>
// CHECK:STDOUT:   %Ok => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc16_24.6 => <bound method>
// CHECK:STDOUT:   %.loc16_24.7 => <not constant>
// CHECK:STDOUT:   %.loc16_28.6 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc16_28.7 => bool
// CHECK:STDOUT:   %.loc16_28.8 => <not constant>
// CHECK:STDOUT:   %.loc16_12.16 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc16_12.17 => <not constant>
// CHECK:STDOUT:   %.loc16_17.8 => constants.%inst.splice_block.426619.5
// CHECK:STDOUT:   %.loc16_17.9 => constants.%inst.splice_block.426619.6
// CHECK:STDOUT:   %.loc16_17.10 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc16_17.11 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc16_23.9 => constants.%inst.splice_block.426619.7
// CHECK:STDOUT:   %.loc16_23.10 => constants.%inst.splice_block.426619.8
// CHECK:STDOUT:   %.loc16_23.11 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc16_23.12 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc16_24.8 => constants.%inst.splice_block.426619.9
// CHECK:STDOUT:   %.loc16_24.9 => constants.%inst.splice_block.426619.10
// CHECK:STDOUT:   %.loc16_24.10 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc16_24.11 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc16_28.9 => constants.%inst.splice_block.426619.11
// CHECK:STDOUT:   %.loc16_28.10 => constants.%inst.splice_block.426619.12
// CHECK:STDOUT:   %.loc16_28.11 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc16_28.12 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc16_12.18 => constants.%inst.splice_block.426619.13
// CHECK:STDOUT:   %.loc16_12.19 => constants.%inst.splice_block.426619.14
// CHECK:STDOUT:   %.loc16_12.20 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc16_12.21 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc16_12.22 => constants.%inst.splice_block.426619.15
// CHECK:STDOUT:   %.loc16_12.23 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc16_12.24 => constants.%inst.splice_block.426619.16
// CHECK:STDOUT:   %.loc16_12.25 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc16_12.26 => constants.%inst.splice_block.426619.17
// CHECK:STDOUT:   %.loc16_12.27 => <not constant>
// CHECK:STDOUT:   %.loc16_12.28 => constants.%inst.splice_block.426619.18
// CHECK:STDOUT:   %.loc16_12.29 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc16_12.30 => constants.%inst.splice_block.426619.19
// CHECK:STDOUT:   %.loc16_12.31 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- if_expr_operand.carbon = $if_expr_operand
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.f66dc0.1: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.d9fe7a.1: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.e6836e.1: type = pattern_type %T.d9fe7a.1 [template]
// CHECK:STDOUT:   %a.param_patt.54b: %pattern_type.e6836e.1 = ref_param_pattern [template]
// CHECK:STDOUT:   %a.patt.32f: %pattern_type.e6836e.1 = wrapper_binding_pattern a, %a.param_patt.54b [template]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %.695: type = type_of_inst @Template.%Make [template]
// CHECK:STDOUT:   %.e6b: %.695 = splice_inst @Template.%Make [template]
// CHECK:STDOUT:   %.5e1: type = type_of_inst @Template.%.loc16_27.6 [template]
// CHECK:STDOUT:   %.03f: %.5e1 = splice_inst @Template.%.loc16_27.6 [template]
// CHECK:STDOUT:   %.1c3: type = type_of_inst @Template.%Get [template]
// CHECK:STDOUT:   %.3a7: %.1c3 = splice_inst @Template.%Get [template]
// CHECK:STDOUT:   %.c54: type = type_of_inst @Template.%.loc16_33.10 [template]
// CHECK:STDOUT:   %.424: %.c54 = splice_inst @Template.%.loc16_33.10 [template]
// CHECK:STDOUT:   %require_complete.804: <witness> = require_complete_type %.c54 [template]
// CHECK:STDOUT:   %.78d903.1: %.c54 = splice_inst @Template.%.loc16_33.13 [template]
// CHECK:STDOUT:   %false: bool = bool_literal false [concrete]
// CHECK:STDOUT:   %.5a2: %empty_tuple.type = splice_inst @Template.%.loc16_21.8 [template]
// CHECK:STDOUT:   %.3ef: %empty_tuple.type = splice_inst @Template.%.loc16_21.9 [template]
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete]
// CHECK:STDOUT:   %.c3f: %empty_tuple.type = splice_inst @Template.%.loc16_27.9 [template]
// CHECK:STDOUT:   %.0db: %empty_tuple.type = splice_inst @Template.%.loc16_27.10 [template]
// CHECK:STDOUT:   %.922: %empty_tuple.type = splice_inst @Template.%.loc16_28.8 [template]
// CHECK:STDOUT:   %.e1f: %empty_tuple.type = splice_inst @Template.%.loc16_28.9 [template]
// CHECK:STDOUT:   %.fc0: %empty_tuple.type = splice_inst @Template.%.loc16_33.15 [template]
// CHECK:STDOUT:   %.028: %empty_tuple.type = splice_inst @Template.%.loc16_33.16 [template]
// CHECK:STDOUT:   %.8a32a2.1: %empty_tuple.type = splice_inst @Template.%.loc16_33.19 [template]
// CHECK:STDOUT:   %.4b6743.1: %empty_tuple.type = splice_inst @Template.%.loc16_33.20 [template]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %.78d903.2: %.c54 = splice_inst @Template.%.loc16_35.7 [template]
// CHECK:STDOUT:   %.8a32a2.2: %empty_tuple.type = splice_inst @Template.%.loc16_35.9 [template]
// CHECK:STDOUT:   %.4b6743.2: %empty_tuple.type = splice_inst @Template.%.loc16_35.10 [template]
// CHECK:STDOUT:   %.25d: %i32 = splice_inst @Template.%.loc16_41.3 [template]
// CHECK:STDOUT:   %.629: %empty_tuple.type = splice_inst @Template.%.loc16_41.5 [template]
// CHECK:STDOUT:   %.4add2a.1: %empty_tuple.type = splice_inst @Template.%.loc16_35.13 [template]
// CHECK:STDOUT:   %.4add2a.2: %empty_tuple.type = splice_inst @Template.%.loc16_15.11 [template]
// CHECK:STDOUT:   %.2e7: %empty_tuple.type = splice_inst @Template.%.loc16_15.13 [template]
// CHECK:STDOUT:   %.e79: %empty_tuple.type = splice_inst @Template.%.loc16_15.15 [template]
// CHECK:STDOUT:   %.7a5: %empty_tuple.type = splice_inst @Template.%.loc16_15.17 [template]
// CHECK:STDOUT:   %.9d6: %empty_tuple.type = splice_inst @Template.%.loc16_15.19 [template]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %pattern_type.bbc: type = pattern_type %C [concrete]
// CHECK:STDOUT:   %.265: type = custom_layout_type {size=1, align=1} [concrete]
// CHECK:STDOUT:   %complete_type.d47: <witness> = complete_type_witness %.265 [concrete]
// CHECK:STDOUT:   %a.param_patt.500: %pattern_type.bbc = ref_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.80b: %pattern_type.bbc = wrapper_binding_pattern a, %a.param_patt.500 [concrete]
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
// CHECK:STDOUT:   %C.Get.cpp_overload_set.type: type = cpp_overload_set_type @C.Get.cpp_overload_set [concrete]
// CHECK:STDOUT:   %C.Get.cpp_overload_set.value: %C.Get.cpp_overload_set.type = cpp_overload_set_value @C.Get.cpp_overload_set [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.f06: <bound method> = splice_block %bound_method.b90 {
// CHECK:STDOUT:       %Get.ref: %C.Get.cpp_overload_set.type = name_ref Get, imports.%C.Get.cpp_overload_set.value [concrete = %C.Get.cpp_overload_set.value]
// CHECK:STDOUT:       %.d6b: ref %C = temporary %.126, %.f75
// CHECK:STDOUT:       %bound_method.b90: <bound method> = bound_method %.d6b, %Get.ref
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
// CHECK:STDOUT:   %inst.value_of_initializer: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.c4f: %i32 = value_of_initializer %.238
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.1: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.5: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.6: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.3: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.7: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.4: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %C.cpp_destructor.type: type = fn_type @C.cpp_destructor [concrete]
// CHECK:STDOUT:   %C.cpp_destructor: %C.cpp_destructor.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.62e: <witness> = custom_witness (%C.cpp_destructor), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.b17: %SubobjectDestroy.type = facet_value %C, (%custom_witness.62e) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.8: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.835: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {
// CHECK:STDOUT:       %.da7: ref %ptr.0a2 = temporary_storage
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.9: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.dc9: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {
// CHECK:STDOUT:       %addr.3bd: %ptr.0a2 = addr_of %.d6b
// CHECK:STDOUT:       assign %.da7, %addr.3bd
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.10: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.5: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.11: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.6: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.12: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.7: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.13: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.8: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0da(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.196: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.196) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.3a0: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.be9: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.3a0, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.98b: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.14: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.b67: %i32 = splice_block %.24f [concrete = %int_0.753] {
// CHECK:STDOUT:       %impl.elem0.2a0: %.be9 = impl_witness_access %ImplicitAs.impl_witness.196, element0 [concrete = %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:       %bound_method.1bf: <bound method> = bound_method %int_0.5c6, %impl.elem0.2a0 [concrete = %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:       %specific_fn.c6b: <specific function> = specific_function %impl.elem0.2a0, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete = %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:       %bound_method.f0c: <bound method> = bound_method %int_0.5c6, %specific_fn.c6b [concrete = %bound_method.98b]
// CHECK:STDOUT:       %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i32 = call %bound_method.f0c(%int_0.5c6) [concrete = %int_0.753]
// CHECK:STDOUT:       %.24f: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = %int_0.753]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.15: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.9: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.16: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.10: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.b73: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.40d: %Int.as.Copy.impl.Op.type.b73 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.2b9: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.35a: %Copy.type = facet_value %i32, (%Copy.impl_witness.2b9) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.0a9: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.35a) [concrete]
// CHECK:STDOUT:   %.14c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.0a9, %Copy.facet.35a [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.54f: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.429: %Int.as.Copy.impl.Op.type.54f = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.429, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.17: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.f94: init %i32 = splice_block %Int.as.Copy.impl.Op.call {
// CHECK:STDOUT:       %.1e4: %i32 = specific_inst @Template.%.loc16_10, @Template(%C)
// CHECK:STDOUT:       %impl.elem0.d40: %.14c = impl_witness_access %Copy.impl_witness.2b9, element0 [concrete = %Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:       %bound_method.5bf: <bound method> = bound_method %.1e4, %impl.elem0.d40
// CHECK:STDOUT:       %specific_fn.edd: <specific function> = specific_function %impl.elem0.d40, @Int.as.Copy.impl.Op(%int_32) [concrete = %Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:       %bound_method.d07: <bound method> = bound_method %.1e4, %specific_fn.edd
// CHECK:STDOUT:       %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.d07(%.1e4)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.18: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.11: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.19: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.12: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.20: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.13: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.21: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.14: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.dc9: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.b17) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c15dbc.1: %Destroy.type = facet_value %C, (%custom_witness.62e, %DestroyImpl.impl_witness.dc9) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.22: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.087: init %empty_tuple.type = splice_block %SelfDestruct.call {
// CHECK:STDOUT:       %.989: %ptr.0a2 = acquire_value %.da7
// CHECK:STDOUT:       %.130: ref %C = deref %.989
// CHECK:STDOUT:       %Destroy.facet.c15dbc.2: %Destroy.type = facet_value %C, (%custom_witness.62e, %DestroyImpl.impl_witness.dc9) [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       %.1467f8.1: %Destroy.type = converted %C, %Destroy.facet.c15dbc.2 [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       %Destroy.facet.c15dbc.3: %Destroy.type = facet_value %C, (%custom_witness.62e, %DestroyImpl.impl_witness.dc9) [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       %.1467f8.2: %Destroy.type = converted %C, %Destroy.facet.c15dbc.3 [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn.682aee.2(%.130)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.23: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.15: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.24: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.16: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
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
// CHECK:STDOUT:   %Core.import_ref.6f5: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
// CHECK:STDOUT:   %Core.import_ref.ffd: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffd), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.25a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.25a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Template(%T.loc14_23.2: type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Make: <instruction> = access_member_action %T.ref.loc16, Make [template]
// CHECK:STDOUT:   %.loc16_21.6: type = type_of_inst %Make [template = %.loc16_21.6 (constants.%.695)]
// CHECK:STDOUT:   %.loc16_21.7: @Template.%.loc16_21.6 (%.695) = splice_inst %Make [template = %.loc16_21.7 (constants.%.e6b)]
// CHECK:STDOUT:   %.loc16_27.6: <instruction> = call_action (%.loc16_21.4), false [template]
// CHECK:STDOUT:   %.loc16_27.7: type = type_of_inst %.loc16_27.6 [template = %.loc16_27.7 (constants.%.5e1)]
// CHECK:STDOUT:   %.loc16_27.8: @Template.%.loc16_27.7 (%.5e1) = splice_inst %.loc16_27.6 [template = %.loc16_27.8 (constants.%.03f)]
// CHECK:STDOUT:   %Get: <instruction> = access_member_action %.loc16_27.4, Get [template]
// CHECK:STDOUT:   %.loc16_28.6: type = type_of_inst %Get [template = %.loc16_28.6 (constants.%.1c3)]
// CHECK:STDOUT:   %.loc16_28.7: @Template.%.loc16_28.6 (%.1c3) = splice_inst %Get [template = %.loc16_28.7 (constants.%.3a7)]
// CHECK:STDOUT:   %.loc16_33.10: <instruction> = call_action (%.loc16_28.4), false [template]
// CHECK:STDOUT:   %.loc16_33.11: type = type_of_inst %.loc16_33.10 [template = %.loc16_33.11 (constants.%.c54)]
// CHECK:STDOUT:   %.loc16_33.12: @Template.%.loc16_33.11 (%.c54) = splice_inst %.loc16_33.10 [template = %.loc16_33.12 (constants.%.424)]
// CHECK:STDOUT:   %require_complete.loc16: <witness> = require_complete_type %.loc16_33.11 [template = %require_complete.loc16 (constants.%require_complete.804)]
// CHECK:STDOUT:   %.loc16_33.13: <instruction> = convert_to_value_action %.loc16_33.6, %.loc16_33.11 [template]
// CHECK:STDOUT:   %.loc16_33.14: @Template.%.loc16_33.11 (%.c54) = splice_inst %.loc16_33.13 [template = %.loc16_33.14 (constants.%.78d903.1)]
// CHECK:STDOUT:   %.loc16_21.8: <instruction> = guard_temporaries_action %Make, false [template]
// CHECK:STDOUT:   %.loc16_21.9: <instruction> = guard_temporaries_action %Make, true [template]
// CHECK:STDOUT:   %.loc16_21.10: %empty_tuple.type = splice_inst %.loc16_21.8 [template = %.loc16_21.10 (constants.%.5a2)]
// CHECK:STDOUT:   %.loc16_21.11: %empty_tuple.type = splice_inst %.loc16_21.9 [template = %.loc16_21.11 (constants.%.3ef)]
// CHECK:STDOUT:   %.loc16_27.9: <instruction> = guard_temporaries_action %.loc16_27.6, false [template]
// CHECK:STDOUT:   %.loc16_27.10: <instruction> = guard_temporaries_action %.loc16_27.6, true [template]
// CHECK:STDOUT:   %.loc16_27.11: %empty_tuple.type = splice_inst %.loc16_27.9 [template = %.loc16_27.11 (constants.%.c3f)]
// CHECK:STDOUT:   %.loc16_27.12: %empty_tuple.type = splice_inst %.loc16_27.10 [template = %.loc16_27.12 (constants.%.0db)]
// CHECK:STDOUT:   %.loc16_28.8: <instruction> = guard_temporaries_action %Get, false [template]
// CHECK:STDOUT:   %.loc16_28.9: <instruction> = guard_temporaries_action %Get, true [template]
// CHECK:STDOUT:   %.loc16_28.10: %empty_tuple.type = splice_inst %.loc16_28.8 [template = %.loc16_28.10 (constants.%.922)]
// CHECK:STDOUT:   %.loc16_28.11: %empty_tuple.type = splice_inst %.loc16_28.9 [template = %.loc16_28.11 (constants.%.e1f)]
// CHECK:STDOUT:   %.loc16_33.15: <instruction> = guard_temporaries_action %.loc16_33.10, false [template]
// CHECK:STDOUT:   %.loc16_33.16: <instruction> = guard_temporaries_action %.loc16_33.10, true [template]
// CHECK:STDOUT:   %.loc16_33.17: %empty_tuple.type = splice_inst %.loc16_33.15 [template = %.loc16_33.17 (constants.%.fc0)]
// CHECK:STDOUT:   %.loc16_33.18: %empty_tuple.type = splice_inst %.loc16_33.16 [template = %.loc16_33.18 (constants.%.028)]
// CHECK:STDOUT:   %.loc16_33.19: <instruction> = guard_temporaries_action %.loc16_33.13, false [template]
// CHECK:STDOUT:   %.loc16_33.20: <instruction> = guard_temporaries_action %.loc16_33.13, true [template]
// CHECK:STDOUT:   %.loc16_33.21: %empty_tuple.type = splice_inst %.loc16_33.19 [template = %.loc16_33.21 (constants.%.8a32a2.1)]
// CHECK:STDOUT:   %.loc16_33.22: %empty_tuple.type = splice_inst %.loc16_33.20 [template = %.loc16_33.22 (constants.%.4b6743.1)]
// CHECK:STDOUT:   %.loc16_35.7: <instruction> = convert_to_value_action %int_0, %.loc16_33.11 [template]
// CHECK:STDOUT:   %.loc16_35.8: @Template.%.loc16_33.11 (%.c54) = splice_inst %.loc16_35.7 [template = %.loc16_35.8 (constants.%.78d903.2)]
// CHECK:STDOUT:   %.loc16_35.9: <instruction> = guard_temporaries_action %.loc16_35.7, false [template]
// CHECK:STDOUT:   %.loc16_35.10: <instruction> = guard_temporaries_action %.loc16_35.7, true [template]
// CHECK:STDOUT:   %.loc16_35.11: %empty_tuple.type = splice_inst %.loc16_35.9 [template = %.loc16_35.11 (constants.%.8a32a2.2)]
// CHECK:STDOUT:   %.loc16_35.12: %empty_tuple.type = splice_inst %.loc16_35.10 [template = %.loc16_35.12 (constants.%.4b6743.2)]
// CHECK:STDOUT:   %.loc16_41.3: <instruction> = convert_action %.loc16_10, constants.%i32, initializing [template]
// CHECK:STDOUT:   %.loc16_41.4: %i32 = splice_inst %.loc16_41.3 [template = %.loc16_41.4 (constants.%.25d)]
// CHECK:STDOUT:   %.loc16_41.5: <instruction> = destroy_temporaries_action (%.loc16_41.3) [template]
// CHECK:STDOUT:   %.loc16_41.6: %empty_tuple.type = splice_inst %.loc16_41.5 [template = %.loc16_41.6 (constants.%.629)]
// CHECK:STDOUT:   %.loc16_35.13: <instruction> = destroy_temporaries_action (%.loc16_35.7) [template]
// CHECK:STDOUT:   %.loc16_35.14: %empty_tuple.type = splice_inst %.loc16_35.13 [template = %.loc16_35.14 (constants.%.4add2a.1)]
// CHECK:STDOUT:   %.loc16_15.11: <instruction> = destroy_temporaries_action (%.loc16_33.13) [template]
// CHECK:STDOUT:   %.loc16_15.12: %empty_tuple.type = splice_inst %.loc16_15.11 [template = %.loc16_15.12 (constants.%.4add2a.2)]
// CHECK:STDOUT:   %.loc16_15.13: <instruction> = destroy_temporaries_action (%.loc16_33.10) [template]
// CHECK:STDOUT:   %.loc16_15.14: %empty_tuple.type = splice_inst %.loc16_15.13 [template = %.loc16_15.14 (constants.%.2e7)]
// CHECK:STDOUT:   %.loc16_15.15: <instruction> = destroy_temporaries_action (%Get) [template]
// CHECK:STDOUT:   %.loc16_15.16: %empty_tuple.type = splice_inst %.loc16_15.15 [template = %.loc16_15.16 (constants.%.e79)]
// CHECK:STDOUT:   %.loc16_15.17: <instruction> = destroy_temporaries_action (%.loc16_27.6) [template]
// CHECK:STDOUT:   %.loc16_15.18: %empty_tuple.type = splice_inst %.loc16_15.17 [template = %.loc16_15.18 (constants.%.7a5)]
// CHECK:STDOUT:   %.loc16_15.19: <instruction> = destroy_temporaries_action (%Make) [template]
// CHECK:STDOUT:   %.loc16_15.20: %empty_tuple.type = splice_inst %.loc16_15.19 [template = %.loc16_15.20 (constants.%.9d6)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: ref @Template.%T.loc14_23.1 (%T.d9fe7a.1), %b.param: bool) -> out %return.param: %i32 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %b.ref: bool = name_ref b, %b
// CHECK:STDOUT:     %.loc16_21.1: ref bool = temporary_storage
// CHECK:STDOUT:     %false.loc16_21: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:     assign %.loc16_21.1, %false.loc16_21
// CHECK:STDOUT:     %.loc16_21.2: %empty_tuple.type = splice_inst %.loc16_21.8 [template = %.loc16_21.10 (constants.%.5a2)]
// CHECK:STDOUT:     %.loc16_27.1: ref bool = temporary_storage
// CHECK:STDOUT:     %false.loc16_27: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:     assign %.loc16_27.1, %false.loc16_27
// CHECK:STDOUT:     %.loc16_27.2: %empty_tuple.type = splice_inst %.loc16_27.9 [template = %.loc16_27.11 (constants.%.c3f)]
// CHECK:STDOUT:     %.loc16_28.1: ref bool = temporary_storage
// CHECK:STDOUT:     %false.loc16_28: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:     assign %.loc16_28.1, %false.loc16_28
// CHECK:STDOUT:     %.loc16_28.2: %empty_tuple.type = splice_inst %.loc16_28.8 [template = %.loc16_28.10 (constants.%.922)]
// CHECK:STDOUT:     %.loc16_33.1: ref bool = temporary_storage
// CHECK:STDOUT:     %false.loc16_33.1: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:     assign %.loc16_33.1, %false.loc16_33.1
// CHECK:STDOUT:     %.loc16_33.2: %empty_tuple.type = splice_inst %.loc16_33.15 [template = %.loc16_33.17 (constants.%.fc0)]
// CHECK:STDOUT:     %.loc16_33.3: ref bool = temporary_storage
// CHECK:STDOUT:     %false.loc16_33.2: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:     assign %.loc16_33.3, %false.loc16_33.2
// CHECK:STDOUT:     %.loc16_33.4: %empty_tuple.type = splice_inst %.loc16_33.19 [template = %.loc16_33.21 (constants.%.8a32a2.1)]
// CHECK:STDOUT:     %.loc16_35.1: ref bool = temporary_storage
// CHECK:STDOUT:     %false.loc16_35: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:     assign %.loc16_35.1, %false.loc16_35
// CHECK:STDOUT:     %.loc16_35.2: %empty_tuple.type = splice_inst %.loc16_35.9 [template = %.loc16_35.11 (constants.%.8a32a2.2)]
// CHECK:STDOUT:     if %b.ref br !if.expr.then else br !if.expr.else
// CHECK:STDOUT:
// CHECK:STDOUT:   !if.expr.then:
// CHECK:STDOUT:     %T.ref.loc16: type = name_ref T, %T.loc14_23.2 [template = %T.loc14_23.1 (constants.%T.d9fe7a.1)]
// CHECK:STDOUT:     %.loc16_21.3: type = type_of_inst %Make [template = %.loc16_21.6 (constants.%.695)]
// CHECK:STDOUT:     %.loc16_21.4: @Template.%.loc16_21.6 (%.695) = splice_inst %Make [template = %.loc16_21.7 (constants.%.e6b)]
// CHECK:STDOUT:     %.loc16_27.3: type = type_of_inst %.loc16_27.6 [template = %.loc16_27.7 (constants.%.5e1)]
// CHECK:STDOUT:     %.loc16_27.4: @Template.%.loc16_27.7 (%.5e1) = splice_inst %.loc16_27.6 [template = %.loc16_27.8 (constants.%.03f)]
// CHECK:STDOUT:     %.loc16_28.3: type = type_of_inst %Get [template = %.loc16_28.6 (constants.%.1c3)]
// CHECK:STDOUT:     %.loc16_28.4: @Template.%.loc16_28.6 (%.1c3) = splice_inst %Get [template = %.loc16_28.7 (constants.%.3a7)]
// CHECK:STDOUT:     %.loc16_33.5: type = type_of_inst %.loc16_33.10 [template = %.loc16_33.11 (constants.%.c54)]
// CHECK:STDOUT:     %.loc16_33.6: @Template.%.loc16_33.11 (%.c54) = splice_inst %.loc16_33.10 [template = %.loc16_33.12 (constants.%.424)]
// CHECK:STDOUT:     %.loc16_33.7: @Template.%.loc16_33.11 (%.c54) = splice_inst %.loc16_33.13 [template = %.loc16_33.14 (constants.%.78d903.1)]
// CHECK:STDOUT:     %.loc16_21.5: %empty_tuple.type = splice_inst %.loc16_21.9 [template = %.loc16_21.11 (constants.%.3ef)]
// CHECK:STDOUT:     %true.loc16_21: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:     assign %.loc16_21.1, %true.loc16_21
// CHECK:STDOUT:     %.loc16_27.5: %empty_tuple.type = splice_inst %.loc16_27.10 [template = %.loc16_27.12 (constants.%.0db)]
// CHECK:STDOUT:     %true.loc16_27: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:     assign %.loc16_27.1, %true.loc16_27
// CHECK:STDOUT:     %.loc16_28.5: %empty_tuple.type = splice_inst %.loc16_28.9 [template = %.loc16_28.11 (constants.%.e1f)]
// CHECK:STDOUT:     %true.loc16_28: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:     assign %.loc16_28.1, %true.loc16_28
// CHECK:STDOUT:     %.loc16_33.8: %empty_tuple.type = splice_inst %.loc16_33.16 [template = %.loc16_33.18 (constants.%.028)]
// CHECK:STDOUT:     %true.loc16_33.1: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:     assign %.loc16_33.1, %true.loc16_33.1
// CHECK:STDOUT:     %.loc16_33.9: %empty_tuple.type = splice_inst %.loc16_33.20 [template = %.loc16_33.22 (constants.%.4b6743.1)]
// CHECK:STDOUT:     %true.loc16_33.2: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:     assign %.loc16_33.3, %true.loc16_33.2
// CHECK:STDOUT:     br !if.expr.result(%.loc16_33.7)
// CHECK:STDOUT:
// CHECK:STDOUT:   !if.expr.else:
// CHECK:STDOUT:     %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:     %.loc16_35.3: @Template.%.loc16_33.11 (%.c54) = splice_inst %.loc16_35.7 [template = %.loc16_35.8 (constants.%.78d903.2)]
// CHECK:STDOUT:     %.loc16_35.4: %empty_tuple.type = splice_inst %.loc16_35.10 [template = %.loc16_35.12 (constants.%.4b6743.2)]
// CHECK:STDOUT:     %true.loc16_35: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:     assign %.loc16_35.1, %true.loc16_35
// CHECK:STDOUT:     br !if.expr.result(%.loc16_35.3)
// CHECK:STDOUT:
// CHECK:STDOUT:   !if.expr.result:
// CHECK:STDOUT:     %.loc16_10: @Template.%.loc16_33.11 (%.c54) = block_arg !if.expr.result
// CHECK:STDOUT:     %.loc16_41.1: %i32 = splice_inst %.loc16_41.3 [template = %.loc16_41.4 (constants.%.25d)]
// CHECK:STDOUT:     %.loc16_41.2: %empty_tuple.type = splice_inst %.loc16_41.5 [template = %.loc16_41.6 (constants.%.629)]
// CHECK:STDOUT:     %.loc16_35.5: bool = acquire_value %.loc16_35.1
// CHECK:STDOUT:     if %.loc16_35.5 br !.loc16_35.1 else br !.loc16_35.2
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc16_35.1:
// CHECK:STDOUT:     %.loc16_35.6: %empty_tuple.type = splice_inst %.loc16_35.13 [template = %.loc16_35.14 (constants.%.4add2a.1)]
// CHECK:STDOUT:     br !.loc16_35.2
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc16_35.2:
// CHECK:STDOUT:     %.loc16_15.1: bool = acquire_value %.loc16_33.3
// CHECK:STDOUT:     if %.loc16_15.1 br !.loc16_15.1 else br !.loc16_15.2
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc16_15.1:
// CHECK:STDOUT:     %.loc16_15.2: %empty_tuple.type = splice_inst %.loc16_15.11 [template = %.loc16_15.12 (constants.%.4add2a.2)]
// CHECK:STDOUT:     br !.loc16_15.2
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc16_15.2:
// CHECK:STDOUT:     %.loc16_15.3: bool = acquire_value %.loc16_33.1
// CHECK:STDOUT:     if %.loc16_15.3 br !.loc16_15.3 else br !.loc16_15.4
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc16_15.3:
// CHECK:STDOUT:     %.loc16_15.4: %empty_tuple.type = splice_inst %.loc16_15.13 [template = %.loc16_15.14 (constants.%.2e7)]
// CHECK:STDOUT:     br !.loc16_15.4
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc16_15.4:
// CHECK:STDOUT:     %.loc16_15.5: bool = acquire_value %.loc16_28.1
// CHECK:STDOUT:     if %.loc16_15.5 br !.loc16_15.5 else br !.loc16_15.6
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc16_15.5:
// CHECK:STDOUT:     %.loc16_15.6: %empty_tuple.type = splice_inst %.loc16_15.15 [template = %.loc16_15.16 (constants.%.e79)]
// CHECK:STDOUT:     br !.loc16_15.6
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc16_15.6:
// CHECK:STDOUT:     %.loc16_15.7: bool = acquire_value %.loc16_27.1
// CHECK:STDOUT:     if %.loc16_15.7 br !.loc16_15.7 else br !.loc16_15.8
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc16_15.7:
// CHECK:STDOUT:     %.loc16_15.8: %empty_tuple.type = splice_inst %.loc16_15.17 [template = %.loc16_15.18 (constants.%.7a5)]
// CHECK:STDOUT:     br !.loc16_15.8
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc16_15.8:
// CHECK:STDOUT:     %.loc16_15.9: bool = acquire_value %.loc16_21.1
// CHECK:STDOUT:     if %.loc16_15.9 br !.loc16_15.9 else br !.loc16_15.10
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc16_15.9:
// CHECK:STDOUT:     %.loc16_15.10: %empty_tuple.type = splice_inst %.loc16_15.19 [template = %.loc16_15.20 (constants.%.9d6)]
// CHECK:STDOUT:     br !.loc16_15.10
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc16_15.10:
// CHECK:STDOUT:     return %.loc16_41.1
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Template(constants.%T.d9fe7a.1) {
// CHECK:STDOUT:   %T.patt.loc14_23.2 => constants.%T.patt.f66dc0.1
// CHECK:STDOUT:   %T.loc14_23.1 => constants.%T.d9fe7a.1
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.e6836e.1
// CHECK:STDOUT:   %a.param_patt.loc14_43.2 => constants.%a.param_patt.54b
// CHECK:STDOUT:   %a.patt.loc14_43.2 => constants.%a.patt.32f
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Template(constants.%C) {
// CHECK:STDOUT:   %T.patt.loc14_23.2 => constants.%T.patt.f66dc0.1
// CHECK:STDOUT:   %T.loc14_23.1 => constants.%C
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.bbc
// CHECK:STDOUT:   %a.param_patt.loc14_43.2 => constants.%a.param_patt.500
// CHECK:STDOUT:   %a.patt.loc14_43.2 => constants.%a.patt.80b
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc14 => constants.%complete_type.d47
// CHECK:STDOUT:   %Make => constants.%inst.name_ref
// CHECK:STDOUT:   %.loc16_21.6 => constants.%C.Make.cpp_overload_set.type
// CHECK:STDOUT:   %.loc16_21.7 => constants.%C.Make.cpp_overload_set.value
// CHECK:STDOUT:   %.loc16_27.6 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc16_27.7 => constants.%C
// CHECK:STDOUT:   %.loc16_27.8 => <not constant>
// CHECK:STDOUT:   %Get => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc16_28.6 => <bound method>
// CHECK:STDOUT:   %.loc16_28.7 => <not constant>
// CHECK:STDOUT:   %.loc16_33.10 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc16_33.11 => constants.%i32
// CHECK:STDOUT:   %.loc16_33.12 => <not constant>
// CHECK:STDOUT:   %require_complete.loc16 => constants.%complete_type.f8a
// CHECK:STDOUT:   %.loc16_33.13 => constants.%inst.value_of_initializer
// CHECK:STDOUT:   %.loc16_33.14 => <not constant>
// CHECK:STDOUT:   %.loc16_21.8 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc16_21.9 => constants.%inst.splice_block.426619.5
// CHECK:STDOUT:   %.loc16_21.10 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc16_21.11 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc16_27.9 => constants.%inst.splice_block.426619.6
// CHECK:STDOUT:   %.loc16_27.10 => constants.%inst.splice_block.426619.7
// CHECK:STDOUT:   %.loc16_27.11 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc16_27.12 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc16_28.8 => constants.%inst.splice_block.426619.8
// CHECK:STDOUT:   %.loc16_28.9 => constants.%inst.splice_block.426619.9
// CHECK:STDOUT:   %.loc16_28.10 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc16_28.11 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc16_33.15 => constants.%inst.splice_block.426619.10
// CHECK:STDOUT:   %.loc16_33.16 => constants.%inst.splice_block.426619.11
// CHECK:STDOUT:   %.loc16_33.17 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc16_33.18 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc16_33.19 => constants.%inst.splice_block.426619.12
// CHECK:STDOUT:   %.loc16_33.20 => constants.%inst.splice_block.426619.13
// CHECK:STDOUT:   %.loc16_33.21 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc16_33.22 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc16_35.7 => constants.%inst.splice_block.426619.14
// CHECK:STDOUT:   %.loc16_35.8 => constants.%int_0.753
// CHECK:STDOUT:   %.loc16_35.9 => constants.%inst.splice_block.426619.15
// CHECK:STDOUT:   %.loc16_35.10 => constants.%inst.splice_block.426619.16
// CHECK:STDOUT:   %.loc16_35.11 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc16_35.12 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc16_41.3 => constants.%inst.splice_block.426619.17
// CHECK:STDOUT:   %.loc16_41.4 => <not constant>
// CHECK:STDOUT:   %.loc16_41.5 => constants.%inst.splice_block.426619.18
// CHECK:STDOUT:   %.loc16_41.6 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc16_35.13 => constants.%inst.splice_block.426619.19
// CHECK:STDOUT:   %.loc16_35.14 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc16_15.11 => constants.%inst.splice_block.426619.20
// CHECK:STDOUT:   %.loc16_15.12 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc16_15.13 => constants.%inst.splice_block.426619.21
// CHECK:STDOUT:   %.loc16_15.14 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc16_15.15 => constants.%inst.splice_block.426619.22
// CHECK:STDOUT:   %.loc16_15.16 => <not constant>
// CHECK:STDOUT:   %.loc16_15.17 => constants.%inst.splice_block.426619.23
// CHECK:STDOUT:   %.loc16_15.18 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc16_15.19 => constants.%inst.splice_block.426619.24
// CHECK:STDOUT:   %.loc16_15.20 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- loop_with_break.carbon = $loop_with_break
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.f66: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.e68: type = pattern_type %T.d9f [template]
// CHECK:STDOUT:   %a.param_patt.54b: %pattern_type.e68 = ref_param_pattern [template]
// CHECK:STDOUT:   %a.patt.32f: %pattern_type.e68 = wrapper_binding_pattern a, %a.param_patt.54b [template]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %.6951bd.1: type = type_of_inst @Template.%Make.loc16 [template]
// CHECK:STDOUT:   %.e6bb03.1: %.6951bd.1 = splice_inst @Template.%Make.loc16 [template]
// CHECK:STDOUT:   %.5e1a30.1: type = type_of_inst @Template.%.loc16_17.3 [template]
// CHECK:STDOUT:   %.03fafa.1: %.5e1a30.1 = splice_inst @Template.%.loc16_17.3 [template]
// CHECK:STDOUT:   %.3a2cbb.1: type = type_of_inst @Template.%Ok.loc16 [template]
// CHECK:STDOUT:   %.662a7c.1: %.3a2cbb.1 = splice_inst @Template.%Ok.loc16 [template]
// CHECK:STDOUT:   %.b33928.1: type = type_of_inst @Template.%.loc16_22.3 [template]
// CHECK:STDOUT:   %.12401f.1: %.b33928.1 = splice_inst @Template.%.loc16_22.3 [template]
// CHECK:STDOUT:   %.498001.1: bool = splice_inst @Template.%.loc16_23.3 [template]
// CHECK:STDOUT:   %.33e4b7.1: %empty_tuple.type = splice_inst @Template.%.loc16_23.5 [template]
// CHECK:STDOUT:   %.6951bd.2: type = type_of_inst @Template.%Make.loc17 [template]
// CHECK:STDOUT:   %.e6bb03.2: %.6951bd.2 = splice_inst @Template.%Make.loc17 [template]
// CHECK:STDOUT:   %.5e1a30.2: type = type_of_inst @Template.%.loc17_16.3 [template]
// CHECK:STDOUT:   %.03fafa.2: %.5e1a30.2 = splice_inst @Template.%.loc17_16.3 [template]
// CHECK:STDOUT:   %.3a2cbb.2: type = type_of_inst @Template.%Ok.loc17 [template]
// CHECK:STDOUT:   %.662a7c.2: %.3a2cbb.2 = splice_inst @Template.%Ok.loc17 [template]
// CHECK:STDOUT:   %.b33928.2: type = type_of_inst @Template.%.loc17_21.3 [template]
// CHECK:STDOUT:   %.12401f.2: %.b33928.2 = splice_inst @Template.%.loc17_21.3 [template]
// CHECK:STDOUT:   %.498001.2: bool = splice_inst @Template.%.loc17_22.3 [template]
// CHECK:STDOUT:   %.33e4b7.2: %empty_tuple.type = splice_inst @Template.%.loc17_22.5 [template]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %pattern_type.bbc: type = pattern_type %C [concrete]
// CHECK:STDOUT:   %.265: type = custom_layout_type {size=1, align=1} [concrete]
// CHECK:STDOUT:   %complete_type.d47: <witness> = complete_type_witness %.265 [concrete]
// CHECK:STDOUT:   %a.param_patt.500: %pattern_type.bbc = ref_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.80b: %pattern_type.bbc = wrapper_binding_pattern a, %a.param_patt.500 [concrete]
// CHECK:STDOUT:   %C.Make.cpp_overload_set.type: type = cpp_overload_set_type @C.Make.cpp_overload_set [concrete]
// CHECK:STDOUT:   %C.Make.cpp_overload_set.value: %C.Make.cpp_overload_set.type = cpp_overload_set_value @C.Make.cpp_overload_set [concrete]
// CHECK:STDOUT:   %inst.name_ref.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %Make.ref.5a5fb5.1: %C.Make.cpp_overload_set.type = name_ref Make, imports.%C.Make.cpp_overload_set.value [concrete = %C.Make.cpp_overload_set.value]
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
// CHECK:STDOUT:   %C.Ok.cpp_overload_set.type: type = cpp_overload_set_type @C.Ok.cpp_overload_set [concrete]
// CHECK:STDOUT:   %C.Ok.cpp_overload_set.value: %C.Ok.cpp_overload_set.type = cpp_overload_set_value @C.Ok.cpp_overload_set [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.6d962b.1: <bound method> = splice_block %bound_method.ec15a7.2 {
// CHECK:STDOUT:       %Ok.ref.9d0235.2: %C.Ok.cpp_overload_set.type = name_ref Ok, imports.%C.Ok.cpp_overload_set.value [concrete = %C.Ok.cpp_overload_set.value]
// CHECK:STDOUT:       %.d6b7d5.2: ref %C = temporary %.1260e6.2, %.f75c64.1
// CHECK:STDOUT:       %bound_method.ec15a7.2: <bound method> = bound_method %.d6b7d5.2, %Ok.ref.9d0235.2
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ptr.bb2: type = ptr_type bool [concrete]
// CHECK:STDOUT:   %Ok__carbon_thunk.type: type = fn_type @Ok__carbon_thunk [concrete]
// CHECK:STDOUT:   %Ok__carbon_thunk: %Ok__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.3fd50e.1: init bool = splice_block %.93f7c1.2 {
// CHECK:STDOUT:       %.0e52d5.2: %C = acquire_value %.d6b7d5.2
// CHECK:STDOUT:       %.eed0ba.2: ref bool = temporary_storage
// CHECK:STDOUT:       %addr.478c1a.2: %ptr.bb2 = addr_of %.eed0ba.2
// CHECK:STDOUT:       %Ok__carbon_thunk.call.893ecd.2: init %empty_tuple.type = call imports.%Ok__carbon_thunk.decl(%.0e52d5.2, %addr.478c1a.2)
// CHECK:STDOUT:       %.93f7c1.2: init bool to %.eed0ba.2 = mark_in_place_init %Ok__carbon_thunk.call.893ecd.2
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.b3ddf8.1: bool = splice_block %.6c0844.2 {
// CHECK:STDOUT:       %.c1ec8b.2: ref bool = temporary %.eed0ba.2, %.3fd50e.1
// CHECK:STDOUT:       %.6c0844.2: bool = acquire_value %.c1ec8b.2
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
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
// CHECK:STDOUT:   %inst.splice_block.426619.5: <instruction> = inst_value [concrete] {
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
// CHECK:STDOUT:   %inst.splice_block.426619.6: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.f75c64.2: init %C = splice_block %.9a2bc4.1 {
// CHECK:STDOUT:       %.1260e6.1: ref %C = temporary_storage
// CHECK:STDOUT:       %addr.e15872.1: %ptr.0a2 = addr_of %.1260e6.1
// CHECK:STDOUT:       %Make__carbon_thunk.call.6bd9fb.1: init %empty_tuple.type = call imports.%Make__carbon_thunk.decl(%addr.e15872.1)
// CHECK:STDOUT:       %.9a2bc4.1: init %C to %.1260e6.1 = mark_in_place_init %Make__carbon_thunk.call.6bd9fb.1
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.7: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.6d962b.2: <bound method> = splice_block %bound_method.ec15a7.1 {
// CHECK:STDOUT:       %Ok.ref.9d0235.1: %C.Ok.cpp_overload_set.type = name_ref Ok, imports.%C.Ok.cpp_overload_set.value [concrete = %C.Ok.cpp_overload_set.value]
// CHECK:STDOUT:       %.d6b7d5.1: ref %C = temporary %.1260e6.1, %.f75c64.2
// CHECK:STDOUT:       %bound_method.ec15a7.1: <bound method> = bound_method %.d6b7d5.1, %Ok.ref.9d0235.1
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.8: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.3fd50e.2: init bool = splice_block %.93f7c1.1 {
// CHECK:STDOUT:       %.0e52d5.1: %C = acquire_value %.d6b7d5.1
// CHECK:STDOUT:       %.eed0ba.1: ref bool = temporary_storage
// CHECK:STDOUT:       %addr.478c1a.1: %ptr.bb2 = addr_of %.eed0ba.1
// CHECK:STDOUT:       %Ok__carbon_thunk.call.893ecd.1: init %empty_tuple.type = call imports.%Ok__carbon_thunk.decl(%.0e52d5.1, %addr.478c1a.1)
// CHECK:STDOUT:       %.93f7c1.1: init bool to %.eed0ba.1 = mark_in_place_init %Ok__carbon_thunk.call.893ecd.1
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.9: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.b3ddf8.2: bool = splice_block %.6c0844.1 {
// CHECK:STDOUT:       %.c1ec8b.1: ref bool = temporary %.eed0ba.1, %.3fd50e.2
// CHECK:STDOUT:       %.6c0844.1: bool = acquire_value %.c1ec8b.1
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.10: <instruction> = inst_value [concrete] {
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
// CHECK:STDOUT:   %C.Make.cpp_overload_set.value: %C.Make.cpp_overload_set.type = cpp_overload_set_value @C.Make.cpp_overload_set [concrete = constants.%C.Make.cpp_overload_set.value]
// CHECK:STDOUT:   %Make__carbon_thunk.decl: %Make__carbon_thunk.type = fn_decl @Make__carbon_thunk [concrete = constants.%Make__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %C.Ok.cpp_overload_set.value: %C.Ok.cpp_overload_set.type = cpp_overload_set_value @C.Ok.cpp_overload_set [concrete = constants.%C.Ok.cpp_overload_set.value]
// CHECK:STDOUT:   %Ok__carbon_thunk.decl: %Ok__carbon_thunk.type = fn_decl @Ok__carbon_thunk [concrete = constants.%Ok__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.25a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.25a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Template(%T.loc14_23.2: type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Make.loc16: <instruction> = access_member_action %T.ref.loc16, Make [template]
// CHECK:STDOUT:   %.loc16_11.3: type = type_of_inst %Make.loc16 [template = %.loc16_11.3 (constants.%.6951bd.1)]
// CHECK:STDOUT:   %.loc16_11.4: @Template.%.loc16_11.3 (%.6951bd.1) = splice_inst %Make.loc16 [template = %.loc16_11.4 (constants.%.e6bb03.1)]
// CHECK:STDOUT:   %.loc16_17.3: <instruction> = call_action (%.loc16_11.2), false [template]
// CHECK:STDOUT:   %.loc16_17.4: type = type_of_inst %.loc16_17.3 [template = %.loc16_17.4 (constants.%.5e1a30.1)]
// CHECK:STDOUT:   %.loc16_17.5: @Template.%.loc16_17.4 (%.5e1a30.1) = splice_inst %.loc16_17.3 [template = %.loc16_17.5 (constants.%.03fafa.1)]
// CHECK:STDOUT:   %Ok.loc16: <instruction> = access_member_action %.loc16_17.2, Ok [template]
// CHECK:STDOUT:   %.loc16_18.3: type = type_of_inst %Ok.loc16 [template = %.loc16_18.3 (constants.%.3a2cbb.1)]
// CHECK:STDOUT:   %.loc16_18.4: @Template.%.loc16_18.3 (%.3a2cbb.1) = splice_inst %Ok.loc16 [template = %.loc16_18.4 (constants.%.662a7c.1)]
// CHECK:STDOUT:   %.loc16_22.3: <instruction> = call_action (%.loc16_18.2), false [template]
// CHECK:STDOUT:   %.loc16_22.4: type = type_of_inst %.loc16_22.3 [template = %.loc16_22.4 (constants.%.b33928.1)]
// CHECK:STDOUT:   %.loc16_22.5: @Template.%.loc16_22.4 (%.b33928.1) = splice_inst %.loc16_22.3 [template = %.loc16_22.5 (constants.%.12401f.1)]
// CHECK:STDOUT:   %.loc16_23.3: <instruction> = convert_to_value_action %.loc16_22.2, bool [template]
// CHECK:STDOUT:   %.loc16_23.4: bool = splice_inst %.loc16_23.3 [template = %.loc16_23.4 (constants.%.498001.1)]
// CHECK:STDOUT:   %.loc16_23.5: <instruction> = destroy_temporaries_action (%.loc16_23.3, %.loc16_22.3, %Ok.loc16, %.loc16_17.3, %Make.loc16) [template]
// CHECK:STDOUT:   %.loc16_23.6: %empty_tuple.type = splice_inst %.loc16_23.5 [template = %.loc16_23.6 (constants.%.33e4b7.1)]
// CHECK:STDOUT:   %Make.loc17: <instruction> = access_member_action %T.ref.loc17, Make [template]
// CHECK:STDOUT:   %.loc17_10.3: type = type_of_inst %Make.loc17 [template = %.loc17_10.3 (constants.%.6951bd.2)]
// CHECK:STDOUT:   %.loc17_10.4: @Template.%.loc17_10.3 (%.6951bd.2) = splice_inst %Make.loc17 [template = %.loc17_10.4 (constants.%.e6bb03.2)]
// CHECK:STDOUT:   %.loc17_16.3: <instruction> = call_action (%.loc17_10.2), false [template]
// CHECK:STDOUT:   %.loc17_16.4: type = type_of_inst %.loc17_16.3 [template = %.loc17_16.4 (constants.%.5e1a30.2)]
// CHECK:STDOUT:   %.loc17_16.5: @Template.%.loc17_16.4 (%.5e1a30.2) = splice_inst %.loc17_16.3 [template = %.loc17_16.5 (constants.%.03fafa.2)]
// CHECK:STDOUT:   %Ok.loc17: <instruction> = access_member_action %.loc17_16.2, Ok [template]
// CHECK:STDOUT:   %.loc17_17.3: type = type_of_inst %Ok.loc17 [template = %.loc17_17.3 (constants.%.3a2cbb.2)]
// CHECK:STDOUT:   %.loc17_17.4: @Template.%.loc17_17.3 (%.3a2cbb.2) = splice_inst %Ok.loc17 [template = %.loc17_17.4 (constants.%.662a7c.2)]
// CHECK:STDOUT:   %.loc17_21.3: <instruction> = call_action (%.loc17_17.2), false [template]
// CHECK:STDOUT:   %.loc17_21.4: type = type_of_inst %.loc17_21.3 [template = %.loc17_21.4 (constants.%.b33928.2)]
// CHECK:STDOUT:   %.loc17_21.5: @Template.%.loc17_21.4 (%.b33928.2) = splice_inst %.loc17_21.3 [template = %.loc17_21.5 (constants.%.12401f.2)]
// CHECK:STDOUT:   %.loc17_22.3: <instruction> = convert_to_value_action %.loc17_21.2, bool [template]
// CHECK:STDOUT:   %.loc17_22.4: bool = splice_inst %.loc17_22.3 [template = %.loc17_22.4 (constants.%.498001.2)]
// CHECK:STDOUT:   %.loc17_22.5: <instruction> = destroy_temporaries_action (%.loc17_22.3, %.loc17_21.3, %Ok.loc17, %.loc17_16.3, %Make.loc17) [template]
// CHECK:STDOUT:   %.loc17_22.6: %empty_tuple.type = splice_inst %.loc17_22.5 [template = %.loc17_22.6 (constants.%.33e4b7.2)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: ref @Template.%T.loc14_23.1 (%T.d9f)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     br !while.cond
// CHECK:STDOUT:
// CHECK:STDOUT:   !while.cond:
// CHECK:STDOUT:     %T.ref.loc16: type = name_ref T, %T.loc14_23.2 [template = %T.loc14_23.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %.loc16_11.1: type = type_of_inst %Make.loc16 [template = %.loc16_11.3 (constants.%.6951bd.1)]
// CHECK:STDOUT:     %.loc16_11.2: @Template.%.loc16_11.3 (%.6951bd.1) = splice_inst %Make.loc16 [template = %.loc16_11.4 (constants.%.e6bb03.1)]
// CHECK:STDOUT:     %.loc16_17.1: type = type_of_inst %.loc16_17.3 [template = %.loc16_17.4 (constants.%.5e1a30.1)]
// CHECK:STDOUT:     %.loc16_17.2: @Template.%.loc16_17.4 (%.5e1a30.1) = splice_inst %.loc16_17.3 [template = %.loc16_17.5 (constants.%.03fafa.1)]
// CHECK:STDOUT:     %.loc16_18.1: type = type_of_inst %Ok.loc16 [template = %.loc16_18.3 (constants.%.3a2cbb.1)]
// CHECK:STDOUT:     %.loc16_18.2: @Template.%.loc16_18.3 (%.3a2cbb.1) = splice_inst %Ok.loc16 [template = %.loc16_18.4 (constants.%.662a7c.1)]
// CHECK:STDOUT:     %.loc16_22.1: type = type_of_inst %.loc16_22.3 [template = %.loc16_22.4 (constants.%.b33928.1)]
// CHECK:STDOUT:     %.loc16_22.2: @Template.%.loc16_22.4 (%.b33928.1) = splice_inst %.loc16_22.3 [template = %.loc16_22.5 (constants.%.12401f.1)]
// CHECK:STDOUT:     %.loc16_23.1: bool = splice_inst %.loc16_23.3 [template = %.loc16_23.4 (constants.%.498001.1)]
// CHECK:STDOUT:     %.loc16_23.2: %empty_tuple.type = splice_inst %.loc16_23.5 [template = %.loc16_23.6 (constants.%.33e4b7.1)]
// CHECK:STDOUT:     if %.loc16_23.1 br !while.body else br !while.done
// CHECK:STDOUT:
// CHECK:STDOUT:   !while.body:
// CHECK:STDOUT:     %T.ref.loc17: type = name_ref T, %T.loc14_23.2 [template = %T.loc14_23.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %.loc17_10.1: type = type_of_inst %Make.loc17 [template = %.loc17_10.3 (constants.%.6951bd.2)]
// CHECK:STDOUT:     %.loc17_10.2: @Template.%.loc17_10.3 (%.6951bd.2) = splice_inst %Make.loc17 [template = %.loc17_10.4 (constants.%.e6bb03.2)]
// CHECK:STDOUT:     %.loc17_16.1: type = type_of_inst %.loc17_16.3 [template = %.loc17_16.4 (constants.%.5e1a30.2)]
// CHECK:STDOUT:     %.loc17_16.2: @Template.%.loc17_16.4 (%.5e1a30.2) = splice_inst %.loc17_16.3 [template = %.loc17_16.5 (constants.%.03fafa.2)]
// CHECK:STDOUT:     %.loc17_17.1: type = type_of_inst %Ok.loc17 [template = %.loc17_17.3 (constants.%.3a2cbb.2)]
// CHECK:STDOUT:     %.loc17_17.2: @Template.%.loc17_17.3 (%.3a2cbb.2) = splice_inst %Ok.loc17 [template = %.loc17_17.4 (constants.%.662a7c.2)]
// CHECK:STDOUT:     %.loc17_21.1: type = type_of_inst %.loc17_21.3 [template = %.loc17_21.4 (constants.%.b33928.2)]
// CHECK:STDOUT:     %.loc17_21.2: @Template.%.loc17_21.4 (%.b33928.2) = splice_inst %.loc17_21.3 [template = %.loc17_21.5 (constants.%.12401f.2)]
// CHECK:STDOUT:     %.loc17_22.1: bool = splice_inst %.loc17_22.3 [template = %.loc17_22.4 (constants.%.498001.2)]
// CHECK:STDOUT:     %.loc17_22.2: %empty_tuple.type = splice_inst %.loc17_22.5 [template = %.loc17_22.6 (constants.%.33e4b7.2)]
// CHECK:STDOUT:     if %.loc17_22.1 br !if.then else br !if.else
// CHECK:STDOUT:
// CHECK:STDOUT:   !if.then:
// CHECK:STDOUT:     br !while.done
// CHECK:STDOUT:
// CHECK:STDOUT:   !if.else:
// CHECK:STDOUT:     br !while.cond
// CHECK:STDOUT:
// CHECK:STDOUT:   !while.done:
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16(%self.param: ref bool) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Template(constants.%T.d9f) {
// CHECK:STDOUT:   %T.patt.loc14_23.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc14_23.1 => constants.%T.d9f
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.e68
// CHECK:STDOUT:   %a.param_patt.loc14_43.2 => constants.%a.param_patt.54b
// CHECK:STDOUT:   %a.patt.loc14_43.2 => constants.%a.patt.32f
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Template(constants.%C) {
// CHECK:STDOUT:   %T.patt.loc14_23.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc14_23.1 => constants.%C
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.bbc
// CHECK:STDOUT:   %a.param_patt.loc14_43.2 => constants.%a.param_patt.500
// CHECK:STDOUT:   %a.patt.loc14_43.2 => constants.%a.patt.80b
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.d47
// CHECK:STDOUT:   %Make.loc16 => constants.%inst.name_ref.426619.1
// CHECK:STDOUT:   %.loc16_11.3 => constants.%C.Make.cpp_overload_set.type
// CHECK:STDOUT:   %.loc16_11.4 => constants.%C.Make.cpp_overload_set.value
// CHECK:STDOUT:   %.loc16_17.3 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc16_17.4 => constants.%C
// CHECK:STDOUT:   %.loc16_17.5 => <not constant>
// CHECK:STDOUT:   %Ok.loc16 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc16_18.3 => <bound method>
// CHECK:STDOUT:   %.loc16_18.4 => <not constant>
// CHECK:STDOUT:   %.loc16_22.3 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc16_22.4 => bool
// CHECK:STDOUT:   %.loc16_22.5 => <not constant>
// CHECK:STDOUT:   %.loc16_23.3 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc16_23.4 => <not constant>
// CHECK:STDOUT:   %.loc16_23.5 => constants.%inst.splice_block.426619.5
// CHECK:STDOUT:   %.loc16_23.6 => <not constant>
// CHECK:STDOUT:   %Make.loc17 => constants.%inst.name_ref.426619.2
// CHECK:STDOUT:   %.loc17_10.3 => constants.%C.Make.cpp_overload_set.type
// CHECK:STDOUT:   %.loc17_10.4 => constants.%C.Make.cpp_overload_set.value
// CHECK:STDOUT:   %.loc17_16.3 => constants.%inst.splice_block.426619.6
// CHECK:STDOUT:   %.loc17_16.4 => constants.%C
// CHECK:STDOUT:   %.loc17_16.5 => <not constant>
// CHECK:STDOUT:   %Ok.loc17 => constants.%inst.splice_block.426619.7
// CHECK:STDOUT:   %.loc17_17.3 => <bound method>
// CHECK:STDOUT:   %.loc17_17.4 => <not constant>
// CHECK:STDOUT:   %.loc17_21.3 => constants.%inst.splice_block.426619.8
// CHECK:STDOUT:   %.loc17_21.4 => bool
// CHECK:STDOUT:   %.loc17_21.5 => <not constant>
// CHECK:STDOUT:   %.loc17_22.3 => constants.%inst.splice_block.426619.9
// CHECK:STDOUT:   %.loc17_22.4 => <not constant>
// CHECK:STDOUT:   %.loc17_22.5 => constants.%inst.splice_block.426619.10
// CHECK:STDOUT:   %.loc17_22.6 => <not constant>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- check_action_not_named.carbon = $check_action_not_named
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %HasGet.type: type = facet_type <@HasGet> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %CallGet.type: type = fn_type @CallGet [concrete]
// CHECK:STDOUT:   %CallGet: %CallGet.type = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.f66dc0.2: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.d9fe7a.2: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %U.patt.b31: %pattern_type.e48 = symbolic_binding_pattern U, 1 [symbolic]
// CHECK:STDOUT:   %U.b88: type = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %pattern_type.e6836e.3: type = pattern_type %T.d9fe7a.2 [template]
// CHECK:STDOUT:   %a.param_patt.54b: %pattern_type.e6836e.3 = ref_param_pattern [template]
// CHECK:STDOUT:   %a.patt.32f: %pattern_type.e6836e.3 = wrapper_binding_pattern a, %a.param_patt.54b [template]
// CHECK:STDOUT:   %pattern_type.984: type = pattern_type %U.b88 [symbolic]
// CHECK:STDOUT:   %u.param_patt.032: %pattern_type.984 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %u.patt.067: %pattern_type.984 = wrapper_binding_pattern u, %u.param_patt.032 [symbolic]
// CHECK:STDOUT:   %HasGet.facet.97b: %HasGet.type = facet_value %U.b88, () [symbolic]
// CHECK:STDOUT:   %.002: type = template_inst %U.b88 [template]
// CHECK:STDOUT:   %CallGet.specific_fn.8e4: <specific function> = specific_function %CallGet, @CallGet(%HasGet.facet.97b) [symbolic]
// CHECK:STDOUT:   %.695: type = type_of_inst @Template.%Make [template]
// CHECK:STDOUT:   %.e6b: %.695 = splice_inst @Template.%Make [template]
// CHECK:STDOUT:   %.5e1: type = type_of_inst @Template.%.loc26_30.3 [template]
// CHECK:STDOUT:   %.03f: %.5e1 = splice_inst @Template.%.loc26_30.3 [template]
// CHECK:STDOUT:   %.1c3: type = type_of_inst @Template.%Get [template]
// CHECK:STDOUT:   %.3a7: %.1c3 = splice_inst @Template.%Get [template]
// CHECK:STDOUT:   %.c54: type = type_of_inst @Template.%.loc26_36.3 [template]
// CHECK:STDOUT:   %.424: %.c54 = splice_inst @Template.%.loc26_36.3 [template]
// CHECK:STDOUT:   %AddWith.type.2ef: type = generic_interface_type @AddWith [concrete]
// CHECK:STDOUT:   %AddWith.generic: %AddWith.type.2ef = struct_value () [concrete]
// CHECK:STDOUT:   %Other: type = symbolic_binding Other, 0 [symbolic]
// CHECK:STDOUT:   %AddWith.type.222: type = facet_type <@AddWith, @AddWith(%Other)> [symbolic]
// CHECK:STDOUT:   %Self.fa2: %AddWith.type.222 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %AddWith.assoc_type.ee8: type = assoc_entity_type @AddWith, @AddWith(%Other) [symbolic]
// CHECK:STDOUT:   %assoc1.247: %AddWith.assoc_type.ee8 = assoc_entity element1, imports.%Core.Op.e04 [symbolic]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.ce5: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%Other, %Self.fa2) [symbolic]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.675: %AddWith.WithSelf.Op.type.ce5 = struct_value () [symbolic]
// CHECK:STDOUT:   %.751: type = type_of_inst @Template.%.loc26_21.9 [template]
// CHECK:STDOUT:   %.22c: %.751 = splice_inst @Template.%.loc26_21.9 [template]
// CHECK:STDOUT:   %.77d: type = type_of_inst @Template.%Op [template]
// CHECK:STDOUT:   %.984: %.77d = splice_inst @Template.%Op [template]
// CHECK:STDOUT:   %.8cb: type = type_of_inst @Template.%.loc26_21.14 [template]
// CHECK:STDOUT:   %.c23: %.8cb = splice_inst @Template.%.loc26_21.14 [template]
// CHECK:STDOUT:   %.8c8: type = type_of_inst @Template.%.loc26_21.17 [template]
// CHECK:STDOUT:   %.f6f: %.8c8 = splice_inst @Template.%.loc26_21.17 [template]
// CHECK:STDOUT:   %.25d: %i32 = splice_inst @Template.%.loc26_37.3 [template]
// CHECK:STDOUT:   %.eaf: %empty_tuple.type = splice_inst @Template.%.loc26_37.5 [template]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %pattern_type.bbc: type = pattern_type %C [concrete]
// CHECK:STDOUT:   %.265: type = custom_layout_type {size=1, align=1} [concrete]
// CHECK:STDOUT:   %complete_type.d47: <witness> = complete_type_witness %.265 [concrete]
// CHECK:STDOUT:   %a.param_patt.500: %pattern_type.bbc = ref_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.80b: %pattern_type.bbc = wrapper_binding_pattern a, %a.param_patt.500 [concrete]
// CHECK:STDOUT:   %u.param_patt.175: %pattern_type.bbc = value_param_pattern [concrete]
// CHECK:STDOUT:   %u.patt.f35: %pattern_type.bbc = wrapper_binding_pattern u, %u.param_patt.175 [concrete]
// CHECK:STDOUT:   %HasGet.facet.3efa05.1: %HasGet.type = facet_value %C, () [concrete]
// CHECK:STDOUT:   %C.Get.cpp_overload_set.type: type = cpp_overload_set_type @C.Get.cpp_overload_set [concrete]
// CHECK:STDOUT:   %C.Get.cpp_overload_set.value: %C.Get.cpp_overload_set.type = cpp_overload_set_value @C.Get.cpp_overload_set [concrete]
// CHECK:STDOUT:   %Get__carbon_thunk.type: type = fn_type @Get__carbon_thunk [concrete]
// CHECK:STDOUT:   %Get__carbon_thunk: %Get__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %inst.facet_value: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %HasGet.facet.3efa05.2: %HasGet.type = facet_value %C, () [concrete = %HasGet.facet.3efa05.1]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %CallGet.specific_fn.525: <specific function> = specific_function %CallGet, @CallGet(%HasGet.facet.3efa05.1) [concrete]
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
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.f06: <bound method> = splice_block %bound_method.b90 {
// CHECK:STDOUT:       %Get.ref: %C.Get.cpp_overload_set.type = name_ref Get, imports.%C.Get.cpp_overload_set.value [concrete = %C.Get.cpp_overload_set.value]
// CHECK:STDOUT:       %.d6b: ref %C = temporary %.126, %.f75
// CHECK:STDOUT:       %bound_method.b90: <bound method> = bound_method %.d6b, %Get.ref
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.238: init %i32 = splice_block %Get__carbon_thunk.call {
// CHECK:STDOUT:       %.0e5: %C = acquire_value %.d6b
// CHECK:STDOUT:       %Get__carbon_thunk.call: init %i32 = call imports.%Get__carbon_thunk.decl(%.0e5)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %AddWith.type.5d6951.1: type = facet_type <@AddWith, @AddWith(%i32)> [concrete]
// CHECK:STDOUT:   %inst.facet_type: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %AddWith.type.5d6951.2: type = facet_type <@AddWith, @AddWith(%i32)> [concrete = %AddWith.type.5d6951.1]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %AddWith.assoc_type.ddd: type = assoc_entity_type @AddWith, @AddWith(%i32) [concrete]
// CHECK:STDOUT:   %assoc1.d5c: %AddWith.assoc_type.ddd = assoc_entity element1, imports.%Core.Op.e04 [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ece: %AddWith.assoc_type.ddd = splice_block %Op.ref [concrete = %assoc1.d5c] {
// CHECK:STDOUT:       %.774: %AddWith.assoc_type.ddd = specific_constant imports.%Core.import_ref.380, @AddWith.WithSelf(%i32, %Self.fa2) [concrete = %assoc1.d5c]
// CHECK:STDOUT:       %Op.ref: %AddWith.assoc_type.ddd = name_ref Op, %.774 [concrete = %assoc1.d5c]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.bd5: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.05a(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.339: %Int.as.AddWith.impl.Op.type.bd5 = struct_value () [symbolic]
// CHECK:STDOUT:   %AddWith.impl_witness.abf: <witness> = impl_witness imports.%AddWith.impl_witness_table.f9e, @Int.as.AddWith.impl.05a(%int_32) [concrete]
// CHECK:STDOUT:   %AddWith.facet.c42: %AddWith.type.5d6951.1 = facet_value %i32, (%AddWith.impl_witness.abf) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.471: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%i32, %AddWith.facet.c42) [concrete]
// CHECK:STDOUT:   %.1f1: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.471, %AddWith.facet.c42 [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.85f: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.05a(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.e4c: %Int.as.AddWith.impl.Op.type.85f = struct_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.5: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.8b0: <bound method> = splice_block %bound_method.90a {
// CHECK:STDOUT:       %impl.elem1.80a: %.1f1 = impl_witness_access %AddWith.impl_witness.abf, element1 [concrete = %Int.as.AddWith.impl.Op.e4c]
// CHECK:STDOUT:       %bound_method.90a: <bound method> = bound_method @Template.%CallGet.call, %impl.elem1.80a
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.453: <specific function> = specific_function %Int.as.AddWith.impl.Op.e4c, @Int.as.AddWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.6: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.d82: init %i32 = splice_block %Int.as.AddWith.impl.Op.call {
// CHECK:STDOUT:       %specific_fn: <specific function> = specific_function %impl.elem1.80a, @Int.as.AddWith.impl.Op.1(%int_32) [concrete = %Int.as.AddWith.impl.Op.specific_fn.453]
// CHECK:STDOUT:       %bound_method.2c4: <bound method> = bound_method @Template.%CallGet.call, %specific_fn
// CHECK:STDOUT:       %.e67: %i32 = value_of_initializer @Template.%CallGet.call
// CHECK:STDOUT:       %.621: %i32 = converted @Template.%CallGet.call, %.e67
// CHECK:STDOUT:       %.c4f: %i32 = value_of_initializer %.238
// CHECK:STDOUT:       %.f3b: %i32 = converted %.238, %.c4f
// CHECK:STDOUT:       %Int.as.AddWith.impl.Op.call: init %i32 = call %bound_method.2c4(%.621, %.f3b)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.7: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.b67: init %i32 = splice_block %.d82 {}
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
// CHECK:STDOUT:   %inst.splice_block.426619.8: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.17d: init %empty_tuple.type = splice_block %SelfDestruct.call {
// CHECK:STDOUT:       %Destroy.facet.c15dbc.2: %Destroy.type = facet_value %C, (%custom_witness.62e, %DestroyImpl.impl_witness.dc9) [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       %.1467f8.1: %Destroy.type = converted %C, %Destroy.facet.c15dbc.2 [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       %Destroy.facet.c15dbc.3: %Destroy.type = facet_value %C, (%custom_witness.62e, %DestroyImpl.impl_witness.dc9) [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       %.1467f8.2: %Destroy.type = converted %C, %Destroy.facet.c15dbc.3 [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn.682aee.2(%.d6b)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.380: @AddWith.WithSelf.%AddWith.assoc_type (%AddWith.assoc_type.ee8) = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, loaded [symbolic = @AddWith.WithSelf.%assoc1 (constants.%assoc1.247)]
// CHECK:STDOUT:   %Core.Op.e04: @AddWith.WithSelf.%AddWith.WithSelf.Op.type (%AddWith.WithSelf.Op.type.ce5) = import_ref Core//prelude/operators/arithmetic, Op, loaded [symbolic = @AddWith.WithSelf.%AddWith.WithSelf.Op (constants.%AddWith.WithSelf.Op.675)]
// CHECK:STDOUT:   %C.Get.cpp_overload_set.value: %C.Get.cpp_overload_set.type = cpp_overload_set_value @C.Get.cpp_overload_set [concrete = constants.%C.Get.cpp_overload_set.value]
// CHECK:STDOUT:   %Get__carbon_thunk.decl: %Get__carbon_thunk.type = fn_decl @Get__carbon_thunk [concrete = constants.%Get__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %C.Make.cpp_overload_set.value: %C.Make.cpp_overload_set.type = cpp_overload_set_value @C.Make.cpp_overload_set [concrete = constants.%C.Make.cpp_overload_set.value]
// CHECK:STDOUT:   %Make__carbon_thunk.decl: %Make__carbon_thunk.type = fn_decl @Make__carbon_thunk [concrete = constants.%Make__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.770450.1 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.622: @Int.as.AddWith.impl.05a.%Int.as.AddWith.impl.Op.type (%Int.as.AddWith.impl.Op.type.bd5) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.05a.%Int.as.AddWith.impl.Op (constants.%Int.as.AddWith.impl.Op.339)]
// CHECK:STDOUT:   %AddWith.impl_witness_table.f9e = impl_witness_table (%Core.import_ref.770450.1, %Core.import_ref.622), @Int.as.AddWith.impl.05a [concrete]
// CHECK:STDOUT:   %Core.import_ref.25a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.25a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Template(%T.loc24_23.2: type, %U.loc24_32.2: type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %HasGet.facet.loc26_19.3: %HasGet.type = facet_value %U.loc24_32.1, () [symbolic = %HasGet.facet.loc26_19.3 (constants.%HasGet.facet.97b)]
// CHECK:STDOUT:   %.loc26_19.3: type = template_inst %U.loc24_32.1 [template = %.loc26_19.3 (constants.%.002)]
// CHECK:STDOUT:   %.loc26_19.4: <instruction> = convert_to_value_action <unexpected>.inst{{[0-9A-F]+}}.loc26_19, constants.%HasGet.type [template]
// CHECK:STDOUT:   %CallGet.specific_fn.loc26_10.2: <specific function> = specific_function constants.%CallGet, @CallGet(%HasGet.facet.loc26_19.3) [symbolic = %CallGet.specific_fn.loc26_10.2 (constants.%CallGet.specific_fn.8e4)]
// CHECK:STDOUT:   %Make: <instruction> = access_member_action %T.ref.loc26, Make [template]
// CHECK:STDOUT:   %.loc26_24.3: type = type_of_inst %Make [template = %.loc26_24.3 (constants.%.695)]
// CHECK:STDOUT:   %.loc26_24.4: @Template.%.loc26_24.3 (%.695) = splice_inst %Make [template = %.loc26_24.4 (constants.%.e6b)]
// CHECK:STDOUT:   %.loc26_30.3: <instruction> = call_action (%.loc26_24.2), false [template]
// CHECK:STDOUT:   %.loc26_30.4: type = type_of_inst %.loc26_30.3 [template = %.loc26_30.4 (constants.%.5e1)]
// CHECK:STDOUT:   %.loc26_30.5: @Template.%.loc26_30.4 (%.5e1) = splice_inst %.loc26_30.3 [template = %.loc26_30.5 (constants.%.03f)]
// CHECK:STDOUT:   %Get: <instruction> = access_member_action %.loc26_30.2, Get [template]
// CHECK:STDOUT:   %.loc26_31.3: type = type_of_inst %Get [template = %.loc26_31.3 (constants.%.1c3)]
// CHECK:STDOUT:   %.loc26_31.4: @Template.%.loc26_31.3 (%.1c3) = splice_inst %Get [template = %.loc26_31.4 (constants.%.3a7)]
// CHECK:STDOUT:   %.loc26_36.3: <instruction> = call_action (%.loc26_31.2), false [template]
// CHECK:STDOUT:   %.loc26_36.4: type = type_of_inst %.loc26_36.3 [template = %.loc26_36.4 (constants.%.c54)]
// CHECK:STDOUT:   %.loc26_36.5: @Template.%.loc26_36.4 (%.c54) = splice_inst %.loc26_36.3 [template = %.loc26_36.5 (constants.%.424)]
// CHECK:STDOUT:   %.loc26_21.9: <instruction> = call_action (constants.%AddWith.generic, %.loc26_36.4), false [template]
// CHECK:STDOUT:   %.loc26_21.10: type = type_of_inst %.loc26_21.9 [template = %.loc26_21.10 (constants.%.751)]
// CHECK:STDOUT:   %.loc26_21.11: @Template.%.loc26_21.10 (%.751) = splice_inst %.loc26_21.9 [template = %.loc26_21.11 (constants.%.22c)]
// CHECK:STDOUT:   %Op: <instruction> = access_member_action %.loc26_21.2, Op [template]
// CHECK:STDOUT:   %.loc26_21.12: type = type_of_inst %Op [template = %.loc26_21.12 (constants.%.77d)]
// CHECK:STDOUT:   %.loc26_21.13: @Template.%.loc26_21.12 (%.77d) = splice_inst %Op [template = %.loc26_21.13 (constants.%.984)]
// CHECK:STDOUT:   %.loc26_21.14: <instruction> = compound_member_access_action %CallGet.call, %.loc26_21.4 [template]
// CHECK:STDOUT:   %.loc26_21.15: type = type_of_inst %.loc26_21.14 [template = %.loc26_21.15 (constants.%.8cb)]
// CHECK:STDOUT:   %.loc26_21.16: @Template.%.loc26_21.15 (%.8cb) = splice_inst %.loc26_21.14 [template = %.loc26_21.16 (constants.%.c23)]
// CHECK:STDOUT:   %.loc26_21.17: <instruction> = call_action (%.loc26_21.6, %.loc26_36.2), true [template]
// CHECK:STDOUT:   %.loc26_21.18: type = type_of_inst %.loc26_21.17 [template = %.loc26_21.18 (constants.%.8c8)]
// CHECK:STDOUT:   %.loc26_21.19: @Template.%.loc26_21.18 (%.8c8) = splice_inst %.loc26_21.17 [template = %.loc26_21.19 (constants.%.f6f)]
// CHECK:STDOUT:   %.loc26_37.3: <instruction> = convert_action %.loc26_21.8, constants.%i32, initializing [template]
// CHECK:STDOUT:   %.loc26_37.4: %i32 = splice_inst %.loc26_37.3 [template = %.loc26_37.4 (constants.%.25d)]
// CHECK:STDOUT:   %.loc26_37.5: <instruction> = destroy_temporaries_action (%.loc26_37.3, %.loc26_21.17, %.loc26_21.14, %Op, %.loc26_21.9, %.loc26_36.3, %Get, %.loc26_30.3, %Make) [template]
// CHECK:STDOUT:   %.loc26_37.6: %empty_tuple.type = splice_inst %.loc26_37.5 [template = %.loc26_37.6 (constants.%.eaf)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: ref @Template.%T.loc24_23.1 (%T.d9fe7a.2), %u.param: @Template.%U.loc24_32.1 (%U.b88)) -> out %return.param: %i32 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %CallGet.ref: %CallGet.type = name_ref CallGet, file.%CallGet.decl [concrete = constants.%CallGet]
// CHECK:STDOUT:     %u.ref: @Template.%U.loc24_32.1 (%U.b88) = name_ref u, %u
// CHECK:STDOUT:     %HasGet.facet.loc26_19.1: %HasGet.type = facet_value constants.%U.b88, () [symbolic = %HasGet.facet.loc26_19.3 (constants.%HasGet.facet.97b)]
// CHECK:STDOUT:     %.loc26_19.1: %HasGet.type = converted constants.%U.b88, %HasGet.facet.loc26_19.1 [symbolic = %HasGet.facet.loc26_19.3 (constants.%HasGet.facet.97b)]
// CHECK:STDOUT:     %HasGet.facet.loc26_19.2: %HasGet.type = facet_value constants.%U.b88, () [symbolic = %HasGet.facet.loc26_19.3 (constants.%HasGet.facet.97b)]
// CHECK:STDOUT:     %.loc26_19.2: %HasGet.type = converted constants.%U.b88, %HasGet.facet.loc26_19.2 [symbolic = %HasGet.facet.loc26_19.3 (constants.%HasGet.facet.97b)]
// CHECK:STDOUT:     %CallGet.specific_fn.loc26_10.1: <specific function> = specific_function %CallGet.ref, @CallGet(constants.%HasGet.facet.97b) [symbolic = %CallGet.specific_fn.loc26_10.2 (constants.%CallGet.specific_fn.8e4)]
// CHECK:STDOUT:     %CallGet.call: init %i32 = call %CallGet.specific_fn.loc26_10.1(%u.ref)
// CHECK:STDOUT:     %T.ref.loc26: type = name_ref T, %T.loc24_23.2 [template = %T.loc24_23.1 (constants.%T.d9fe7a.2)]
// CHECK:STDOUT:     %.loc26_24.1: type = type_of_inst %Make [template = %.loc26_24.3 (constants.%.695)]
// CHECK:STDOUT:     %.loc26_24.2: @Template.%.loc26_24.3 (%.695) = splice_inst %Make [template = %.loc26_24.4 (constants.%.e6b)]
// CHECK:STDOUT:     %.loc26_30.1: type = type_of_inst %.loc26_30.3 [template = %.loc26_30.4 (constants.%.5e1)]
// CHECK:STDOUT:     %.loc26_30.2: @Template.%.loc26_30.4 (%.5e1) = splice_inst %.loc26_30.3 [template = %.loc26_30.5 (constants.%.03f)]
// CHECK:STDOUT:     %.loc26_31.1: type = type_of_inst %Get [template = %.loc26_31.3 (constants.%.1c3)]
// CHECK:STDOUT:     %.loc26_31.2: @Template.%.loc26_31.3 (%.1c3) = splice_inst %Get [template = %.loc26_31.4 (constants.%.3a7)]
// CHECK:STDOUT:     %.loc26_36.1: type = type_of_inst %.loc26_36.3 [template = %.loc26_36.4 (constants.%.c54)]
// CHECK:STDOUT:     %.loc26_36.2: @Template.%.loc26_36.4 (%.c54) = splice_inst %.loc26_36.3 [template = %.loc26_36.5 (constants.%.424)]
// CHECK:STDOUT:     %.loc26_21.1: type = type_of_inst %.loc26_21.9 [template = %.loc26_21.10 (constants.%.751)]
// CHECK:STDOUT:     %.loc26_21.2: @Template.%.loc26_21.10 (%.751) = splice_inst %.loc26_21.9 [template = %.loc26_21.11 (constants.%.22c)]
// CHECK:STDOUT:     %.loc26_21.3: type = type_of_inst %Op [template = %.loc26_21.12 (constants.%.77d)]
// CHECK:STDOUT:     %.loc26_21.4: @Template.%.loc26_21.12 (%.77d) = splice_inst %Op [template = %.loc26_21.13 (constants.%.984)]
// CHECK:STDOUT:     %.loc26_21.5: type = type_of_inst %.loc26_21.14 [template = %.loc26_21.15 (constants.%.8cb)]
// CHECK:STDOUT:     %.loc26_21.6: @Template.%.loc26_21.15 (%.8cb) = splice_inst %.loc26_21.14 [template = %.loc26_21.16 (constants.%.c23)]
// CHECK:STDOUT:     %.loc26_21.7: type = type_of_inst %.loc26_21.17 [template = %.loc26_21.18 (constants.%.8c8)]
// CHECK:STDOUT:     %.loc26_21.8: @Template.%.loc26_21.18 (%.8c8) = splice_inst %.loc26_21.17 [template = %.loc26_21.19 (constants.%.f6f)]
// CHECK:STDOUT:     %.loc26_37.1: %i32 = splice_inst %.loc26_37.3 [template = %.loc26_37.4 (constants.%.25d)]
// CHECK:STDOUT:     %.loc26_37.2: %empty_tuple.type = splice_inst %.loc26_37.5 [template = %.loc26_37.6 (constants.%.eaf)]
// CHECK:STDOUT:     return %.loc26_37.1
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Template(constants.%T.d9fe7a.2, constants.%U.b88) {
// CHECK:STDOUT:   %T.patt.loc24_23.2 => constants.%T.patt.f66dc0.2
// CHECK:STDOUT:   %T.loc24_23.1 => constants.%T.d9fe7a.2
// CHECK:STDOUT:   %U.patt.loc24_32.2 => constants.%U.patt.b31
// CHECK:STDOUT:   %U.loc24_32.1 => constants.%U.b88
// CHECK:STDOUT:   %pattern_type.loc24_52 => constants.%pattern_type.e6836e.3
// CHECK:STDOUT:   %a.param_patt.loc24_52.2 => constants.%a.param_patt.54b
// CHECK:STDOUT:   %a.patt.loc24_52.2 => constants.%a.patt.32f
// CHECK:STDOUT:   %pattern_type.loc24_58 => constants.%pattern_type.984
// CHECK:STDOUT:   %u.param_patt.loc24_58.2 => constants.%u.param_patt.032
// CHECK:STDOUT:   %u.patt.loc24_58.2 => constants.%u.patt.067
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Template(constants.%C, constants.%C) {
// CHECK:STDOUT:   %T.patt.loc24_23.2 => constants.%T.patt.f66dc0.2
// CHECK:STDOUT:   %T.loc24_23.1 => constants.%C
// CHECK:STDOUT:   %U.patt.loc24_32.2 => constants.%U.patt.b31
// CHECK:STDOUT:   %U.loc24_32.1 => constants.%C
// CHECK:STDOUT:   %pattern_type.loc24_52 => constants.%pattern_type.bbc
// CHECK:STDOUT:   %a.param_patt.loc24_52.2 => constants.%a.param_patt.500
// CHECK:STDOUT:   %a.patt.loc24_52.2 => constants.%a.patt.80b
// CHECK:STDOUT:   %pattern_type.loc24_58 => constants.%pattern_type.bbc
// CHECK:STDOUT:   %u.param_patt.loc24_58.2 => constants.%u.param_patt.175
// CHECK:STDOUT:   %u.patt.loc24_58.2 => constants.%u.patt.f35
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc24_52 => constants.%complete_type.d47
// CHECK:STDOUT:   %require_complete.loc24_58 => constants.%complete_type.d47
// CHECK:STDOUT:   %HasGet.facet.loc26_19.3 => constants.%HasGet.facet.3efa05.1
// CHECK:STDOUT:   %.loc26_19.3 => constants.%C
// CHECK:STDOUT:   %.loc26_19.4 => constants.%inst.facet_value
// CHECK:STDOUT:   %CallGet.specific_fn.loc26_10.2 => constants.%CallGet.specific_fn.525
// CHECK:STDOUT:   %Make => constants.%inst.name_ref
// CHECK:STDOUT:   %.loc26_24.3 => constants.%C.Make.cpp_overload_set.type
// CHECK:STDOUT:   %.loc26_24.4 => constants.%C.Make.cpp_overload_set.value
// CHECK:STDOUT:   %.loc26_30.3 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc26_30.4 => constants.%C
// CHECK:STDOUT:   %.loc26_30.5 => <not constant>
// CHECK:STDOUT:   %Get => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc26_31.3 => <bound method>
// CHECK:STDOUT:   %.loc26_31.4 => <not constant>
// CHECK:STDOUT:   %.loc26_36.3 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc26_36.4 => constants.%i32
// CHECK:STDOUT:   %.loc26_36.5 => <not constant>
// CHECK:STDOUT:   %.loc26_21.9 => constants.%inst.facet_type
// CHECK:STDOUT:   %.loc26_21.10 => type
// CHECK:STDOUT:   %.loc26_21.11 => constants.%AddWith.type.5d6951.1
// CHECK:STDOUT:   %Op => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc26_21.12 => constants.%AddWith.assoc_type.ddd
// CHECK:STDOUT:   %.loc26_21.13 => constants.%assoc1.d5c
// CHECK:STDOUT:   %.loc26_21.14 => constants.%inst.splice_block.426619.5
// CHECK:STDOUT:   %.loc26_21.15 => <bound method>
// CHECK:STDOUT:   %.loc26_21.16 => <not constant>
// CHECK:STDOUT:   %.loc26_21.17 => constants.%inst.splice_block.426619.6
// CHECK:STDOUT:   %.loc26_21.18 => constants.%i32
// CHECK:STDOUT:   %.loc26_21.19 => <not constant>
// CHECK:STDOUT:   %.loc26_37.3 => constants.%inst.splice_block.426619.7
// CHECK:STDOUT:   %.loc26_37.4 => <not constant>
// CHECK:STDOUT:   %.loc26_37.5 => constants.%inst.splice_block.426619.8
// CHECK:STDOUT:   %.loc26_37.6 => <not constant>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- conditional_arm_not_copied.carbon = $conditional_arm_not_copied
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.f66: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.e68: type = pattern_type %T.d9f [template]
// CHECK:STDOUT:   %a.param_patt.54b: %pattern_type.e68 = ref_param_pattern [template]
// CHECK:STDOUT:   %a.patt.32f: %pattern_type.e68 = wrapper_binding_pattern a, %a.param_patt.54b [template]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %.6951bd.1: type = type_of_inst @Template.%Make.loc19_22 [template]
// CHECK:STDOUT:   %.e6bb03.1: %.6951bd.1 = splice_inst @Template.%Make.loc19_22 [template]
// CHECK:STDOUT:   %.5e1a30.1: type = type_of_inst @Template.%.loc19_28.10 [template]
// CHECK:STDOUT:   %.03fafa.1: %.5e1a30.1 = splice_inst @Template.%.loc19_28.10 [template]
// CHECK:STDOUT:   %require_complete.ee8: <witness> = require_complete_type %.5e1a30.1 [template]
// CHECK:STDOUT:   %.70372d.1: %.5e1a30.1 = splice_inst @Template.%.loc19_28.13 [template]
// CHECK:STDOUT:   %false: bool = bool_literal false [concrete]
// CHECK:STDOUT:   %.5a28a3.1: %empty_tuple.type = splice_inst @Template.%.loc19_22.8 [template]
// CHECK:STDOUT:   %.3ef013.1: %empty_tuple.type = splice_inst @Template.%.loc19_22.9 [template]
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete]
// CHECK:STDOUT:   %.c3f2d7.1: %empty_tuple.type = splice_inst @Template.%.loc19_28.15 [template]
// CHECK:STDOUT:   %.0dbec3.1: %empty_tuple.type = splice_inst @Template.%.loc19_28.16 [template]
// CHECK:STDOUT:   %.be313e.1: %empty_tuple.type = splice_inst @Template.%.loc19_28.19 [template]
// CHECK:STDOUT:   %.99651f.1: %empty_tuple.type = splice_inst @Template.%.loc19_28.20 [template]
// CHECK:STDOUT:   %.6951bd.2: type = type_of_inst @Template.%Make.loc19_36 [template]
// CHECK:STDOUT:   %.e6bb03.2: %.6951bd.2 = splice_inst @Template.%Make.loc19_36 [template]
// CHECK:STDOUT:   %.5e1a30.2: type = type_of_inst @Template.%.loc19_42.6 [template]
// CHECK:STDOUT:   %.03fafa.2: %.5e1a30.2 = splice_inst @Template.%.loc19_42.6 [template]
// CHECK:STDOUT:   %.70372d.2: %.5e1a30.1 = splice_inst @Template.%.loc19_30.11 [template]
// CHECK:STDOUT:   %.5a28a3.2: %empty_tuple.type = splice_inst @Template.%.loc19_36.8 [template]
// CHECK:STDOUT:   %.3ef013.2: %empty_tuple.type = splice_inst @Template.%.loc19_36.9 [template]
// CHECK:STDOUT:   %.c3f2d7.2: %empty_tuple.type = splice_inst @Template.%.loc19_42.9 [template]
// CHECK:STDOUT:   %.0dbec3.2: %empty_tuple.type = splice_inst @Template.%.loc19_42.10 [template]
// CHECK:STDOUT:   %.be313e.2: %empty_tuple.type = splice_inst @Template.%.loc19_30.13 [template]
// CHECK:STDOUT:   %.99651f.2: %empty_tuple.type = splice_inst @Template.%.loc19_30.14 [template]
// CHECK:STDOUT:   %.3a2: type = type_of_inst @Template.%Ok [template]
// CHECK:STDOUT:   %.662: %.3a2 = splice_inst @Template.%Ok [template]
// CHECK:STDOUT:   %.b33: type = type_of_inst @Template.%.loc19_48.3 [template]
// CHECK:STDOUT:   %.124: %.b33 = splice_inst @Template.%.loc19_48.3 [template]
// CHECK:STDOUT:   %.ac3: bool = splice_inst @Template.%.loc19_49.3 [template]
// CHECK:STDOUT:   %.ba9: %empty_tuple.type = splice_inst @Template.%.loc19_49.5 [template]
// CHECK:STDOUT:   %.fb622d.1: %empty_tuple.type = splice_inst @Template.%.loc19_30.17 [template]
// CHECK:STDOUT:   %.7a5795.1: %empty_tuple.type = splice_inst @Template.%.loc19_30.19 [template]
// CHECK:STDOUT:   %.9d6377.1: %empty_tuple.type = splice_inst @Template.%.loc19_30.21 [template]
// CHECK:STDOUT:   %.fb622d.2: %empty_tuple.type = splice_inst @Template.%.loc19_16.7 [template]
// CHECK:STDOUT:   %.7a5795.2: %empty_tuple.type = splice_inst @Template.%.loc19_16.9 [template]
// CHECK:STDOUT:   %.9d6377.2: %empty_tuple.type = splice_inst @Template.%.loc19_16.11 [template]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %pattern_type.bbc: type = pattern_type %C [concrete]
// CHECK:STDOUT:   %.265: type = custom_layout_type {size=1, align=1} [concrete]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness %.265 [concrete]
// CHECK:STDOUT:   %a.param_patt.500: %pattern_type.bbc = ref_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.80b: %pattern_type.bbc = wrapper_binding_pattern a, %a.param_patt.500 [concrete]
// CHECK:STDOUT:   %C.Make.cpp_overload_set.type: type = cpp_overload_set_type @C.Make.cpp_overload_set [concrete]
// CHECK:STDOUT:   %C.Make.cpp_overload_set.value: %C.Make.cpp_overload_set.type = cpp_overload_set_value @C.Make.cpp_overload_set [concrete]
// CHECK:STDOUT:   %inst.name_ref.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %Make.ref.5a5fb5.1: %C.Make.cpp_overload_set.type = name_ref Make, imports.%C.Make.cpp_overload_set.value [concrete = %C.Make.cpp_overload_set.value]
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
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.5de772.1: %C = splice_block %.0e52d5.2 {
// CHECK:STDOUT:       %.d6b7d5.2: ref %C = temporary %.1260e6.2, %.f75c64.1
// CHECK:STDOUT:       %.0e52d5.2: %C = acquire_value %.d6b7d5.2
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.1: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.5: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.3: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.6: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.4: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %C.cpp_destructor.type: type = fn_type @C.cpp_destructor [concrete]
// CHECK:STDOUT:   %C.cpp_destructor: %C.cpp_destructor.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.62e: <witness> = custom_witness (%C.cpp_destructor), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.b17: %SubobjectDestroy.type = facet_value %C, (%custom_witness.62e) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.7: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.835355.1: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {
// CHECK:STDOUT:       %.da7699.2: ref %ptr.0a2 = temporary_storage
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.8: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.dc9989.1: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {
// CHECK:STDOUT:       %addr.3bd156.2: %ptr.0a2 = addr_of %.d6b7d5.2
// CHECK:STDOUT:       assign %.da7699.2, %addr.3bd156.2
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.name_ref.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %Make.ref.5a5fb5.2: %C.Make.cpp_overload_set.type = name_ref Make, imports.%C.Make.cpp_overload_set.value [concrete = %C.Make.cpp_overload_set.value]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.9: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.f75c64.2: init %C = splice_block %.9a2bc4.1 {
// CHECK:STDOUT:       %.1260e6.1: ref %C = temporary_storage
// CHECK:STDOUT:       %addr.e15872.1: %ptr.0a2 = addr_of %.1260e6.1
// CHECK:STDOUT:       %Make__carbon_thunk.call.6bd9fb.1: init %empty_tuple.type = call imports.%Make__carbon_thunk.decl(%addr.e15872.1)
// CHECK:STDOUT:       %.9a2bc4.1: init %C to %.1260e6.1 = mark_in_place_init %Make__carbon_thunk.call.6bd9fb.1
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.10: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.5de772.2: %C = splice_block %.0e52d5.1 {
// CHECK:STDOUT:       %.d6b7d5.1: ref %C = temporary %.1260e6.1, %.f75c64.2
// CHECK:STDOUT:       %.0e52d5.1: %C = acquire_value %.d6b7d5.1
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.11: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.5: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.12: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.6: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.13: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.7: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.14: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.8: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.15: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.835355.2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {
// CHECK:STDOUT:       %.da7699.1: ref %ptr.0a2 = temporary_storage
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.16: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.dc9989.2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {
// CHECK:STDOUT:       %addr.3bd156.1: %ptr.0a2 = addr_of %.d6b7d5.1
// CHECK:STDOUT:       assign %.da7699.1, %addr.3bd156.1
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %C.Ok.cpp_overload_set.type: type = cpp_overload_set_type @C.Ok.cpp_overload_set [concrete]
// CHECK:STDOUT:   %C.Ok.cpp_overload_set.value: %C.Ok.cpp_overload_set.type = cpp_overload_set_value @C.Ok.cpp_overload_set [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.17: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.4e6: <bound method> = splice_block %bound_method {
// CHECK:STDOUT:       %.dce: %C = specific_inst @Template.%.loc19_11, @Template(%C)
// CHECK:STDOUT:       %Ok.ref: %C.Ok.cpp_overload_set.type = name_ref Ok, imports.%C.Ok.cpp_overload_set.value [concrete = %C.Ok.cpp_overload_set.value]
// CHECK:STDOUT:       %bound_method: <bound method> = bound_method %.dce, %Ok.ref
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ptr.bb2: type = ptr_type bool [concrete]
// CHECK:STDOUT:   %Ok__carbon_thunk.type: type = fn_type @Ok__carbon_thunk [concrete]
// CHECK:STDOUT:   %Ok__carbon_thunk: %Ok__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.18: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.1f6: init bool = splice_block %.b80 {
// CHECK:STDOUT:       %.eed: ref bool = temporary_storage
// CHECK:STDOUT:       %addr.478: %ptr.bb2 = addr_of %.eed
// CHECK:STDOUT:       %Ok__carbon_thunk.call: init %empty_tuple.type = call imports.%Ok__carbon_thunk.decl(%.dce, %addr.478)
// CHECK:STDOUT:       %.b80: init bool to %.eed = mark_in_place_init %Ok__carbon_thunk.call
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.19: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.82a: init bool = splice_block %.1f6 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.20: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.9: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.dc9: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.b17) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c15dbc.1: %Destroy.type = facet_value %C, (%custom_witness.62e, %DestroyImpl.impl_witness.dc9) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.21: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.087b61.1: init %empty_tuple.type = splice_block %SelfDestruct.call.041793.2 {
// CHECK:STDOUT:       %.989b2d.2: %ptr.0a2 = acquire_value %.da7699.1
// CHECK:STDOUT:       %.1303bf.2: ref %C = deref %.989b2d.2
// CHECK:STDOUT:       %Destroy.facet.c15dbc.4: %Destroy.type = facet_value %C, (%custom_witness.62e, %DestroyImpl.impl_witness.dc9) [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       %.1467f8.3: %Destroy.type = converted %C, %Destroy.facet.c15dbc.4 [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       %Destroy.facet.c15dbc.5: %Destroy.type = facet_value %C, (%custom_witness.62e, %DestroyImpl.impl_witness.dc9) [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       %.1467f8.4: %Destroy.type = converted %C, %Destroy.facet.c15dbc.5 [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call.041793.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.682aee.3(%.1303bf.2)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.22: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.10: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.23: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.11: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.24: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.087b61.2: init %empty_tuple.type = splice_block %SelfDestruct.call.041793.1 {
// CHECK:STDOUT:       %.989b2d.1: %ptr.0a2 = acquire_value %.da7699.2
// CHECK:STDOUT:       %.1303bf.1: ref %C = deref %.989b2d.1
// CHECK:STDOUT:       %Destroy.facet.c15dbc.2: %Destroy.type = facet_value %C, (%custom_witness.62e, %DestroyImpl.impl_witness.dc9) [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       %.1467f8.1: %Destroy.type = converted %C, %Destroy.facet.c15dbc.2 [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       %Destroy.facet.c15dbc.3: %Destroy.type = facet_value %C, (%custom_witness.62e, %DestroyImpl.impl_witness.dc9) [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       %.1467f8.2: %Destroy.type = converted %C, %Destroy.facet.c15dbc.3 [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call.041793.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.682aee.2(%.1303bf.1)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.25: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.12: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.26: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.13: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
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
// CHECK:STDOUT:   %C.Ok.cpp_overload_set.value: %C.Ok.cpp_overload_set.type = cpp_overload_set_value @C.Ok.cpp_overload_set [concrete = constants.%C.Ok.cpp_overload_set.value]
// CHECK:STDOUT:   %Ok__carbon_thunk.decl: %Ok__carbon_thunk.type = fn_decl @Ok__carbon_thunk [concrete = constants.%Ok__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.25a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.25a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Template(%T.loc17_23.2: type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Make.loc19_22: <instruction> = access_member_action %T.ref.loc19_21, Make [template]
// CHECK:STDOUT:   %.loc19_22.6: type = type_of_inst %Make.loc19_22 [template = %.loc19_22.6 (constants.%.6951bd.1)]
// CHECK:STDOUT:   %.loc19_22.7: @Template.%.loc19_22.6 (%.6951bd.1) = splice_inst %Make.loc19_22 [template = %.loc19_22.7 (constants.%.e6bb03.1)]
// CHECK:STDOUT:   %.loc19_28.10: <instruction> = call_action (%.loc19_22.4), false [template]
// CHECK:STDOUT:   %.loc19_28.11: type = type_of_inst %.loc19_28.10 [template = %.loc19_28.11 (constants.%.5e1a30.1)]
// CHECK:STDOUT:   %.loc19_28.12: @Template.%.loc19_28.11 (%.5e1a30.1) = splice_inst %.loc19_28.10 [template = %.loc19_28.12 (constants.%.03fafa.1)]
// CHECK:STDOUT:   %require_complete.loc19: <witness> = require_complete_type %.loc19_28.11 [template = %require_complete.loc19 (constants.%require_complete.ee8)]
// CHECK:STDOUT:   %.loc19_28.13: <instruction> = convert_to_value_action %.loc19_28.6, %.loc19_28.11 [template]
// CHECK:STDOUT:   %.loc19_28.14: @Template.%.loc19_28.11 (%.5e1a30.1) = splice_inst %.loc19_28.13 [template = %.loc19_28.14 (constants.%.70372d.1)]
// CHECK:STDOUT:   %.loc19_22.8: <instruction> = guard_temporaries_action %Make.loc19_22, false [template]
// CHECK:STDOUT:   %.loc19_22.9: <instruction> = guard_temporaries_action %Make.loc19_22, true [template]
// CHECK:STDOUT:   %.loc19_22.10: %empty_tuple.type = splice_inst %.loc19_22.8 [template = %.loc19_22.10 (constants.%.5a28a3.1)]
// CHECK:STDOUT:   %.loc19_22.11: %empty_tuple.type = splice_inst %.loc19_22.9 [template = %.loc19_22.11 (constants.%.3ef013.1)]
// CHECK:STDOUT:   %.loc19_28.15: <instruction> = guard_temporaries_action %.loc19_28.10, false [template]
// CHECK:STDOUT:   %.loc19_28.16: <instruction> = guard_temporaries_action %.loc19_28.10, true [template]
// CHECK:STDOUT:   %.loc19_28.17: %empty_tuple.type = splice_inst %.loc19_28.15 [template = %.loc19_28.17 (constants.%.c3f2d7.1)]
// CHECK:STDOUT:   %.loc19_28.18: %empty_tuple.type = splice_inst %.loc19_28.16 [template = %.loc19_28.18 (constants.%.0dbec3.1)]
// CHECK:STDOUT:   %.loc19_28.19: <instruction> = guard_temporaries_action %.loc19_28.13, false [template]
// CHECK:STDOUT:   %.loc19_28.20: <instruction> = guard_temporaries_action %.loc19_28.13, true [template]
// CHECK:STDOUT:   %.loc19_28.21: %empty_tuple.type = splice_inst %.loc19_28.19 [template = %.loc19_28.21 (constants.%.be313e.1)]
// CHECK:STDOUT:   %.loc19_28.22: %empty_tuple.type = splice_inst %.loc19_28.20 [template = %.loc19_28.22 (constants.%.99651f.1)]
// CHECK:STDOUT:   %Make.loc19_36: <instruction> = access_member_action %T.ref.loc19_35, Make [template]
// CHECK:STDOUT:   %.loc19_36.6: type = type_of_inst %Make.loc19_36 [template = %.loc19_36.6 (constants.%.6951bd.2)]
// CHECK:STDOUT:   %.loc19_36.7: @Template.%.loc19_36.6 (%.6951bd.2) = splice_inst %Make.loc19_36 [template = %.loc19_36.7 (constants.%.e6bb03.2)]
// CHECK:STDOUT:   %.loc19_42.6: <instruction> = call_action (%.loc19_36.4), false [template]
// CHECK:STDOUT:   %.loc19_42.7: type = type_of_inst %.loc19_42.6 [template = %.loc19_42.7 (constants.%.5e1a30.2)]
// CHECK:STDOUT:   %.loc19_42.8: @Template.%.loc19_42.7 (%.5e1a30.2) = splice_inst %.loc19_42.6 [template = %.loc19_42.8 (constants.%.03fafa.2)]
// CHECK:STDOUT:   %.loc19_30.11: <instruction> = convert_to_value_action %.loc19_42.4, %.loc19_28.11 [template]
// CHECK:STDOUT:   %.loc19_30.12: @Template.%.loc19_28.11 (%.5e1a30.1) = splice_inst %.loc19_30.11 [template = %.loc19_30.12 (constants.%.70372d.2)]
// CHECK:STDOUT:   %.loc19_36.8: <instruction> = guard_temporaries_action %Make.loc19_36, false [template]
// CHECK:STDOUT:   %.loc19_36.9: <instruction> = guard_temporaries_action %Make.loc19_36, true [template]
// CHECK:STDOUT:   %.loc19_36.10: %empty_tuple.type = splice_inst %.loc19_36.8 [template = %.loc19_36.10 (constants.%.5a28a3.2)]
// CHECK:STDOUT:   %.loc19_36.11: %empty_tuple.type = splice_inst %.loc19_36.9 [template = %.loc19_36.11 (constants.%.3ef013.2)]
// CHECK:STDOUT:   %.loc19_42.9: <instruction> = guard_temporaries_action %.loc19_42.6, false [template]
// CHECK:STDOUT:   %.loc19_42.10: <instruction> = guard_temporaries_action %.loc19_42.6, true [template]
// CHECK:STDOUT:   %.loc19_42.11: %empty_tuple.type = splice_inst %.loc19_42.9 [template = %.loc19_42.11 (constants.%.c3f2d7.2)]
// CHECK:STDOUT:   %.loc19_42.12: %empty_tuple.type = splice_inst %.loc19_42.10 [template = %.loc19_42.12 (constants.%.0dbec3.2)]
// CHECK:STDOUT:   %.loc19_30.13: <instruction> = guard_temporaries_action %.loc19_30.11, false [template]
// CHECK:STDOUT:   %.loc19_30.14: <instruction> = guard_temporaries_action %.loc19_30.11, true [template]
// CHECK:STDOUT:   %.loc19_30.15: %empty_tuple.type = splice_inst %.loc19_30.13 [template = %.loc19_30.15 (constants.%.be313e.2)]
// CHECK:STDOUT:   %.loc19_30.16: %empty_tuple.type = splice_inst %.loc19_30.14 [template = %.loc19_30.16 (constants.%.99651f.2)]
// CHECK:STDOUT:   %Ok: <instruction> = access_member_action %.loc19_11, Ok [template]
// CHECK:STDOUT:   %.loc19_44.3: type = type_of_inst %Ok [template = %.loc19_44.3 (constants.%.3a2)]
// CHECK:STDOUT:   %.loc19_44.4: @Template.%.loc19_44.3 (%.3a2) = splice_inst %Ok [template = %.loc19_44.4 (constants.%.662)]
// CHECK:STDOUT:   %.loc19_48.3: <instruction> = call_action (%.loc19_44.2), false [template]
// CHECK:STDOUT:   %.loc19_48.4: type = type_of_inst %.loc19_48.3 [template = %.loc19_48.4 (constants.%.b33)]
// CHECK:STDOUT:   %.loc19_48.5: @Template.%.loc19_48.4 (%.b33) = splice_inst %.loc19_48.3 [template = %.loc19_48.5 (constants.%.124)]
// CHECK:STDOUT:   %.loc19_49.3: <instruction> = convert_action %.loc19_48.2, bool, initializing [template]
// CHECK:STDOUT:   %.loc19_49.4: bool = splice_inst %.loc19_49.3 [template = %.loc19_49.4 (constants.%.ac3)]
// CHECK:STDOUT:   %.loc19_49.5: <instruction> = destroy_temporaries_action (%.loc19_49.3, %.loc19_48.3, %Ok) [template]
// CHECK:STDOUT:   %.loc19_49.6: %empty_tuple.type = splice_inst %.loc19_49.5 [template = %.loc19_49.6 (constants.%.ba9)]
// CHECK:STDOUT:   %.loc19_30.17: <instruction> = destroy_temporaries_action (%.loc19_30.11) [template]
// CHECK:STDOUT:   %.loc19_30.18: %empty_tuple.type = splice_inst %.loc19_30.17 [template = %.loc19_30.18 (constants.%.fb622d.1)]
// CHECK:STDOUT:   %.loc19_30.19: <instruction> = destroy_temporaries_action (%.loc19_42.6) [template]
// CHECK:STDOUT:   %.loc19_30.20: %empty_tuple.type = splice_inst %.loc19_30.19 [template = %.loc19_30.20 (constants.%.7a5795.1)]
// CHECK:STDOUT:   %.loc19_30.21: <instruction> = destroy_temporaries_action (%Make.loc19_36) [template]
// CHECK:STDOUT:   %.loc19_30.22: %empty_tuple.type = splice_inst %.loc19_30.21 [template = %.loc19_30.22 (constants.%.9d6377.1)]
// CHECK:STDOUT:   %.loc19_16.7: <instruction> = destroy_temporaries_action (%.loc19_28.13) [template]
// CHECK:STDOUT:   %.loc19_16.8: %empty_tuple.type = splice_inst %.loc19_16.7 [template = %.loc19_16.8 (constants.%.fb622d.2)]
// CHECK:STDOUT:   %.loc19_16.9: <instruction> = destroy_temporaries_action (%.loc19_28.10) [template]
// CHECK:STDOUT:   %.loc19_16.10: %empty_tuple.type = splice_inst %.loc19_16.9 [template = %.loc19_16.10 (constants.%.7a5795.2)]
// CHECK:STDOUT:   %.loc19_16.11: <instruction> = destroy_temporaries_action (%Make.loc19_22) [template]
// CHECK:STDOUT:   %.loc19_16.12: %empty_tuple.type = splice_inst %.loc19_16.11 [template = %.loc19_16.12 (constants.%.9d6377.2)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: ref @Template.%T.loc17_23.1 (%T.d9f), %b.param: bool) -> out %return.param: bool {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %b.ref: bool = name_ref b, %b
// CHECK:STDOUT:     %.loc19_22.1: ref bool = temporary_storage
// CHECK:STDOUT:     %false.loc19_22: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:     assign %.loc19_22.1, %false.loc19_22
// CHECK:STDOUT:     %.loc19_22.2: %empty_tuple.type = splice_inst %.loc19_22.8 [template = %.loc19_22.10 (constants.%.5a28a3.1)]
// CHECK:STDOUT:     %.loc19_28.1: ref bool = temporary_storage
// CHECK:STDOUT:     %false.loc19_28.1: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:     assign %.loc19_28.1, %false.loc19_28.1
// CHECK:STDOUT:     %.loc19_28.2: %empty_tuple.type = splice_inst %.loc19_28.15 [template = %.loc19_28.17 (constants.%.c3f2d7.1)]
// CHECK:STDOUT:     %.loc19_28.3: ref bool = temporary_storage
// CHECK:STDOUT:     %false.loc19_28.2: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:     assign %.loc19_28.3, %false.loc19_28.2
// CHECK:STDOUT:     %.loc19_28.4: %empty_tuple.type = splice_inst %.loc19_28.19 [template = %.loc19_28.21 (constants.%.be313e.1)]
// CHECK:STDOUT:     %.loc19_36.1: ref bool = temporary_storage
// CHECK:STDOUT:     %false.loc19_36: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:     assign %.loc19_36.1, %false.loc19_36
// CHECK:STDOUT:     %.loc19_36.2: %empty_tuple.type = splice_inst %.loc19_36.8 [template = %.loc19_36.10 (constants.%.5a28a3.2)]
// CHECK:STDOUT:     %.loc19_42.1: ref bool = temporary_storage
// CHECK:STDOUT:     %false.loc19_42: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:     assign %.loc19_42.1, %false.loc19_42
// CHECK:STDOUT:     %.loc19_42.2: %empty_tuple.type = splice_inst %.loc19_42.9 [template = %.loc19_42.11 (constants.%.c3f2d7.2)]
// CHECK:STDOUT:     %.loc19_30.1: ref bool = temporary_storage
// CHECK:STDOUT:     %false.loc19_30: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:     assign %.loc19_30.1, %false.loc19_30
// CHECK:STDOUT:     %.loc19_30.2: %empty_tuple.type = splice_inst %.loc19_30.13 [template = %.loc19_30.15 (constants.%.be313e.2)]
// CHECK:STDOUT:     if %b.ref br !if.expr.then else br !if.expr.else
// CHECK:STDOUT:
// CHECK:STDOUT:   !if.expr.then:
// CHECK:STDOUT:     %T.ref.loc19_21: type = name_ref T, %T.loc17_23.2 [template = %T.loc17_23.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %.loc19_22.3: type = type_of_inst %Make.loc19_22 [template = %.loc19_22.6 (constants.%.6951bd.1)]
// CHECK:STDOUT:     %.loc19_22.4: @Template.%.loc19_22.6 (%.6951bd.1) = splice_inst %Make.loc19_22 [template = %.loc19_22.7 (constants.%.e6bb03.1)]
// CHECK:STDOUT:     %.loc19_28.5: type = type_of_inst %.loc19_28.10 [template = %.loc19_28.11 (constants.%.5e1a30.1)]
// CHECK:STDOUT:     %.loc19_28.6: @Template.%.loc19_28.11 (%.5e1a30.1) = splice_inst %.loc19_28.10 [template = %.loc19_28.12 (constants.%.03fafa.1)]
// CHECK:STDOUT:     %.loc19_28.7: @Template.%.loc19_28.11 (%.5e1a30.1) = splice_inst %.loc19_28.13 [template = %.loc19_28.14 (constants.%.70372d.1)]
// CHECK:STDOUT:     %.loc19_22.5: %empty_tuple.type = splice_inst %.loc19_22.9 [template = %.loc19_22.11 (constants.%.3ef013.1)]
// CHECK:STDOUT:     %true.loc19_22: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:     assign %.loc19_22.1, %true.loc19_22
// CHECK:STDOUT:     %.loc19_28.8: %empty_tuple.type = splice_inst %.loc19_28.16 [template = %.loc19_28.18 (constants.%.0dbec3.1)]
// CHECK:STDOUT:     %true.loc19_28.1: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:     assign %.loc19_28.1, %true.loc19_28.1
// CHECK:STDOUT:     %.loc19_28.9: %empty_tuple.type = splice_inst %.loc19_28.20 [template = %.loc19_28.22 (constants.%.99651f.1)]
// CHECK:STDOUT:     %true.loc19_28.2: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:     assign %.loc19_28.3, %true.loc19_28.2
// CHECK:STDOUT:     br !if.expr.result(%.loc19_28.7)
// CHECK:STDOUT:
// CHECK:STDOUT:   !if.expr.else:
// CHECK:STDOUT:     %T.ref.loc19_35: type = name_ref T, %T.loc17_23.2 [template = %T.loc17_23.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %.loc19_36.3: type = type_of_inst %Make.loc19_36 [template = %.loc19_36.6 (constants.%.6951bd.2)]
// CHECK:STDOUT:     %.loc19_36.4: @Template.%.loc19_36.6 (%.6951bd.2) = splice_inst %Make.loc19_36 [template = %.loc19_36.7 (constants.%.e6bb03.2)]
// CHECK:STDOUT:     %.loc19_42.3: type = type_of_inst %.loc19_42.6 [template = %.loc19_42.7 (constants.%.5e1a30.2)]
// CHECK:STDOUT:     %.loc19_42.4: @Template.%.loc19_42.7 (%.5e1a30.2) = splice_inst %.loc19_42.6 [template = %.loc19_42.8 (constants.%.03fafa.2)]
// CHECK:STDOUT:     %.loc19_30.3: @Template.%.loc19_28.11 (%.5e1a30.1) = splice_inst %.loc19_30.11 [template = %.loc19_30.12 (constants.%.70372d.2)]
// CHECK:STDOUT:     %.loc19_36.5: %empty_tuple.type = splice_inst %.loc19_36.9 [template = %.loc19_36.11 (constants.%.3ef013.2)]
// CHECK:STDOUT:     %true.loc19_36: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:     assign %.loc19_36.1, %true.loc19_36
// CHECK:STDOUT:     %.loc19_42.5: %empty_tuple.type = splice_inst %.loc19_42.10 [template = %.loc19_42.12 (constants.%.0dbec3.2)]
// CHECK:STDOUT:     %true.loc19_42: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:     assign %.loc19_42.1, %true.loc19_42
// CHECK:STDOUT:     %.loc19_30.4: %empty_tuple.type = splice_inst %.loc19_30.14 [template = %.loc19_30.16 (constants.%.99651f.2)]
// CHECK:STDOUT:     %true.loc19_30: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:     assign %.loc19_30.1, %true.loc19_30
// CHECK:STDOUT:     br !if.expr.result(%.loc19_30.3)
// CHECK:STDOUT:
// CHECK:STDOUT:   !if.expr.result:
// CHECK:STDOUT:     %.loc19_11: @Template.%.loc19_28.11 (%.5e1a30.1) = block_arg !if.expr.result
// CHECK:STDOUT:     %.loc19_44.1: type = type_of_inst %Ok [template = %.loc19_44.3 (constants.%.3a2)]
// CHECK:STDOUT:     %.loc19_44.2: @Template.%.loc19_44.3 (%.3a2) = splice_inst %Ok [template = %.loc19_44.4 (constants.%.662)]
// CHECK:STDOUT:     %.loc19_48.1: type = type_of_inst %.loc19_48.3 [template = %.loc19_48.4 (constants.%.b33)]
// CHECK:STDOUT:     %.loc19_48.2: @Template.%.loc19_48.4 (%.b33) = splice_inst %.loc19_48.3 [template = %.loc19_48.5 (constants.%.124)]
// CHECK:STDOUT:     %.loc19_49.1: bool = splice_inst %.loc19_49.3 [template = %.loc19_49.4 (constants.%.ac3)]
// CHECK:STDOUT:     %.loc19_49.2: %empty_tuple.type = splice_inst %.loc19_49.5 [template = %.loc19_49.6 (constants.%.ba9)]
// CHECK:STDOUT:     %.loc19_30.5: bool = acquire_value %.loc19_30.1
// CHECK:STDOUT:     if %.loc19_30.5 br !.loc19_30.1 else br !.loc19_30.2
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc19_30.1:
// CHECK:STDOUT:     %.loc19_30.6: %empty_tuple.type = splice_inst %.loc19_30.17 [template = %.loc19_30.18 (constants.%.fb622d.1)]
// CHECK:STDOUT:     br !.loc19_30.2
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc19_30.2:
// CHECK:STDOUT:     %.loc19_30.7: bool = acquire_value %.loc19_42.1
// CHECK:STDOUT:     if %.loc19_30.7 br !.loc19_30.3 else br !.loc19_30.4
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc19_30.3:
// CHECK:STDOUT:     %.loc19_30.8: %empty_tuple.type = splice_inst %.loc19_30.19 [template = %.loc19_30.20 (constants.%.7a5795.1)]
// CHECK:STDOUT:     br !.loc19_30.4
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc19_30.4:
// CHECK:STDOUT:     %.loc19_30.9: bool = acquire_value %.loc19_36.1
// CHECK:STDOUT:     if %.loc19_30.9 br !.loc19_30.5 else br !.loc19_30.6
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc19_30.5:
// CHECK:STDOUT:     %.loc19_30.10: %empty_tuple.type = splice_inst %.loc19_30.21 [template = %.loc19_30.22 (constants.%.9d6377.1)]
// CHECK:STDOUT:     br !.loc19_30.6
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc19_30.6:
// CHECK:STDOUT:     %.loc19_16.1: bool = acquire_value %.loc19_28.3
// CHECK:STDOUT:     if %.loc19_16.1 br !.loc19_16.1 else br !.loc19_16.2
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc19_16.1:
// CHECK:STDOUT:     %.loc19_16.2: %empty_tuple.type = splice_inst %.loc19_16.7 [template = %.loc19_16.8 (constants.%.fb622d.2)]
// CHECK:STDOUT:     br !.loc19_16.2
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc19_16.2:
// CHECK:STDOUT:     %.loc19_16.3: bool = acquire_value %.loc19_28.1
// CHECK:STDOUT:     if %.loc19_16.3 br !.loc19_16.3 else br !.loc19_16.4
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc19_16.3:
// CHECK:STDOUT:     %.loc19_16.4: %empty_tuple.type = splice_inst %.loc19_16.9 [template = %.loc19_16.10 (constants.%.7a5795.2)]
// CHECK:STDOUT:     br !.loc19_16.4
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc19_16.4:
// CHECK:STDOUT:     %.loc19_16.5: bool = acquire_value %.loc19_22.1
// CHECK:STDOUT:     if %.loc19_16.5 br !.loc19_16.5 else br !.loc19_16.6
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc19_16.5:
// CHECK:STDOUT:     %.loc19_16.6: %empty_tuple.type = splice_inst %.loc19_16.11 [template = %.loc19_16.12 (constants.%.9d6377.2)]
// CHECK:STDOUT:     br !.loc19_16.6
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc19_16.6:
// CHECK:STDOUT:     return %.loc19_49.1
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Template(constants.%T.d9f) {
// CHECK:STDOUT:   %T.patt.loc17_23.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc17_23.1 => constants.%T.d9f
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.e68
// CHECK:STDOUT:   %a.param_patt.loc17_43.2 => constants.%a.param_patt.54b
// CHECK:STDOUT:   %a.patt.loc17_43.2 => constants.%a.patt.32f
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Template(constants.%C) {
// CHECK:STDOUT:   %T.patt.loc17_23.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc17_23.1 => constants.%C
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.bbc
// CHECK:STDOUT:   %a.param_patt.loc17_43.2 => constants.%a.param_patt.500
// CHECK:STDOUT:   %a.patt.loc17_43.2 => constants.%a.patt.80b
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc17 => constants.%complete_type
// CHECK:STDOUT:   %Make.loc19_22 => constants.%inst.name_ref.426619.1
// CHECK:STDOUT:   %.loc19_22.6 => constants.%C.Make.cpp_overload_set.type
// CHECK:STDOUT:   %.loc19_22.7 => constants.%C.Make.cpp_overload_set.value
// CHECK:STDOUT:   %.loc19_28.10 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc19_28.11 => constants.%C
// CHECK:STDOUT:   %.loc19_28.12 => <not constant>
// CHECK:STDOUT:   %require_complete.loc19 => constants.%complete_type
// CHECK:STDOUT:   %.loc19_28.13 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc19_28.14 => <not constant>
// CHECK:STDOUT:   %.loc19_22.8 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc19_22.9 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc19_22.10 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc19_22.11 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc19_28.15 => constants.%inst.splice_block.426619.5
// CHECK:STDOUT:   %.loc19_28.16 => constants.%inst.splice_block.426619.6
// CHECK:STDOUT:   %.loc19_28.17 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc19_28.18 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc19_28.19 => constants.%inst.splice_block.426619.7
// CHECK:STDOUT:   %.loc19_28.20 => constants.%inst.splice_block.426619.8
// CHECK:STDOUT:   %.loc19_28.21 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc19_28.22 => constants.%empty_tuple
// CHECK:STDOUT:   %Make.loc19_36 => constants.%inst.name_ref.426619.2
// CHECK:STDOUT:   %.loc19_36.6 => constants.%C.Make.cpp_overload_set.type
// CHECK:STDOUT:   %.loc19_36.7 => constants.%C.Make.cpp_overload_set.value
// CHECK:STDOUT:   %.loc19_42.6 => constants.%inst.splice_block.426619.9
// CHECK:STDOUT:   %.loc19_42.7 => constants.%C
// CHECK:STDOUT:   %.loc19_42.8 => <not constant>
// CHECK:STDOUT:   %.loc19_30.11 => constants.%inst.splice_block.426619.10
// CHECK:STDOUT:   %.loc19_30.12 => <not constant>
// CHECK:STDOUT:   %.loc19_36.8 => constants.%inst.splice_block.426619.11
// CHECK:STDOUT:   %.loc19_36.9 => constants.%inst.splice_block.426619.12
// CHECK:STDOUT:   %.loc19_36.10 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc19_36.11 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc19_42.9 => constants.%inst.splice_block.426619.13
// CHECK:STDOUT:   %.loc19_42.10 => constants.%inst.splice_block.426619.14
// CHECK:STDOUT:   %.loc19_42.11 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc19_42.12 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc19_30.13 => constants.%inst.splice_block.426619.15
// CHECK:STDOUT:   %.loc19_30.14 => constants.%inst.splice_block.426619.16
// CHECK:STDOUT:   %.loc19_30.15 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc19_30.16 => constants.%empty_tuple
// CHECK:STDOUT:   %Ok => constants.%inst.splice_block.426619.17
// CHECK:STDOUT:   %.loc19_44.3 => <bound method>
// CHECK:STDOUT:   %.loc19_44.4 => <not constant>
// CHECK:STDOUT:   %.loc19_48.3 => constants.%inst.splice_block.426619.18
// CHECK:STDOUT:   %.loc19_48.4 => bool
// CHECK:STDOUT:   %.loc19_48.5 => <not constant>
// CHECK:STDOUT:   %.loc19_49.3 => constants.%inst.splice_block.426619.19
// CHECK:STDOUT:   %.loc19_49.4 => <not constant>
// CHECK:STDOUT:   %.loc19_49.5 => constants.%inst.splice_block.426619.20
// CHECK:STDOUT:   %.loc19_49.6 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc19_30.17 => constants.%inst.splice_block.426619.21
// CHECK:STDOUT:   %.loc19_30.18 => <not constant>
// CHECK:STDOUT:   %.loc19_30.19 => constants.%inst.splice_block.426619.22
// CHECK:STDOUT:   %.loc19_30.20 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc19_30.21 => constants.%inst.splice_block.426619.23
// CHECK:STDOUT:   %.loc19_30.22 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc19_16.7 => constants.%inst.splice_block.426619.24
// CHECK:STDOUT:   %.loc19_16.8 => <not constant>
// CHECK:STDOUT:   %.loc19_16.9 => constants.%inst.splice_block.426619.25
// CHECK:STDOUT:   %.loc19_16.10 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc19_16.11 => constants.%inst.splice_block.426619.26
// CHECK:STDOUT:   %.loc19_16.12 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- destroy_after_each_expanded_statement.carbon = $destroy_after_each_expanded_statement
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %HasV.type: type = facet_type <@HasV> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %pattern_type.dc0: type = pattern_type Core.IntLiteral [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %HasV.assoc_type: type = assoc_entity_type @HasV [concrete]
// CHECK:STDOUT:   %assoc0.26e: %HasV.assoc_type = assoc_entity element0, @HasV.WithSelf.%HasV.WithSelf.V.decl [concrete]
// CHECK:STDOUT:   %HasV.impl_witness: <witness> = impl_witness @i32.as.HasV.impl.%HasV.impl_witness_table [concrete]
// CHECK:STDOUT:   %HasV.facet: %HasV.type = facet_value %i32, (%HasV.impl_witness) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %.4ee: Core.IntLiteral = pack_index [symbolic]
// CHECK:STDOUT:   %Consume.type: type = fn_type @Consume [concrete]
// CHECK:STDOUT:   %Consume: %Consume.type = struct_value () [concrete]
// CHECK:STDOUT:   %U.patt.f66dc0.1: %pattern_type.e48 = symbolic_binding_pattern U, 0, template [template]
// CHECK:STDOUT:   %U.d9fe7a.1: type = symbolic_binding U, 0, template [template]
// CHECK:STDOUT:   %arity.patt.e09: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 1 [symbolic]
// CHECK:STDOUT:   %arity.5b4: Core.IntLiteral = symbolic_binding <pack arity>, 1 [symbolic]
// CHECK:STDOUT:   %pack_type.b93: type = pack_type %HasV.type, %arity.5b4 [symbolic]
// CHECK:STDOUT:   %pattern_type.863: type = pattern_type %pack_type.b93 [symbolic]
// CHECK:STDOUT:   %T.patt.643: %pattern_type.863 = symbolic_binding_pattern T, 2 [symbolic]
// CHECK:STDOUT:   %T.b08: %pack_type.b93 = symbolic_binding T, 2 [symbolic]
// CHECK:STDOUT:   %.e00: %pattern_type.863 = pack_expansion_pattern %T.patt.643, %arity.patt.e09 [symbolic]
// CHECK:STDOUT:   %pattern_type.e6836e.1: type = pattern_type %U.d9fe7a.1 [template]
// CHECK:STDOUT:   %u.param_patt.403: %pattern_type.e6836e.1 = ref_param_pattern [template]
// CHECK:STDOUT:   %u.patt.8d8: %pattern_type.e6836e.1 = wrapper_binding_pattern u, %u.param_patt.403 [template]
// CHECK:STDOUT:   %.a2f: %HasV.type = pack_element %T.b08, %.4ee [symbolic]
// CHECK:STDOUT:   %as_type.20c: type = facet_access_type %.a2f [symbolic]
// CHECK:STDOUT:   %pack_type.263: type = pack_type %T.b08, %arity.5b4 [symbolic]
// CHECK:STDOUT:   %pattern_type.9a4: type = pattern_type %pack_type.263 [symbolic]
// CHECK:STDOUT:   %x.param_patt.52b: %pattern_type.9a4 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %x.patt.fac: %pattern_type.9a4 = wrapper_binding_pattern x, %x.param_patt.52b [symbolic]
// CHECK:STDOUT:   %.dcf: %pattern_type.9a4 = pack_expansion_pattern %x.patt.fac, invalid [symbolic]
// CHECK:STDOUT:   %.695: type = type_of_inst @Pack.%Make [template]
// CHECK:STDOUT:   %.e6b: %.695 = splice_inst @Pack.%Make [template]
// CHECK:STDOUT:   %.5e1: type = type_of_inst @Pack.%.loc28_22.3 [template]
// CHECK:STDOUT:   %.03f: %.5e1 = splice_inst @Pack.%.loc28_22.3 [template]
// CHECK:STDOUT:   %.1c31c2.1: type = type_of_inst @Pack.%Get.loc28 [template]
// CHECK:STDOUT:   %.3a7b25.1: %.1c31c2.1 = splice_inst @Pack.%Get.loc28 [template]
// CHECK:STDOUT:   %.c54775.1: type = type_of_inst @Pack.%.loc28_28.3 [template]
// CHECK:STDOUT:   %.4247b2.1: %.c54775.1 = splice_inst @Pack.%.loc28_28.3 [template]
// CHECK:STDOUT:   %require_complete.181: <witness> = require_complete_type %as_type.20c [symbolic]
// CHECK:STDOUT:   %HasV.WithSelf.V.type.5c5: type = fn_type @HasV.WithSelf.V, @HasV.WithSelf(%.a2f) [symbolic]
// CHECK:STDOUT:   %HasV.lookup_impl_witness.d76: <witness> = lookup_impl_witness %.a2f, @HasV [symbolic]
// CHECK:STDOUT:   %.c84: type = fn_type_with_self_type %HasV.WithSelf.V.type.5c5, %.a2f [symbolic]
// CHECK:STDOUT:   %impl.elem0.199: %.c84 = impl_witness_access %HasV.lookup_impl_witness.d76, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.1ef: <specific function> = specific_impl_function %impl.elem0.199, @HasV.WithSelf.V(%.a2f) [symbolic]
// CHECK:STDOUT:   %.76c: type = type_of_inst @Pack.%.loc28_41.5 [template]
// CHECK:STDOUT:   %.fd1: %.76c = splice_inst @Pack.%.loc28_41.5 [template]
// CHECK:STDOUT:   %require_complete.ab4: <witness> = require_complete_type %.76c [template]
// CHECK:STDOUT:   %.1a5: %.76c = splice_inst @Pack.%.loc28_41.8 [template]
// CHECK:STDOUT:   %.04f: %empty_tuple.type = splice_inst @Pack.%.loc28_41.10 [template]
// CHECK:STDOUT:   %.1c31c2.2: type = type_of_inst @Pack.%Get.loc29 [template]
// CHECK:STDOUT:   %.3a7b25.2: %.1c31c2.2 = splice_inst @Pack.%Get.loc29 [template]
// CHECK:STDOUT:   %.c54775.2: type = type_of_inst @Pack.%.loc29_16.4 [template]
// CHECK:STDOUT:   %.4247b2.2: %.c54775.2 = splice_inst @Pack.%.loc29_16.4 [template]
// CHECK:STDOUT:   %.8d2: %empty_tuple.type = splice_inst @Pack.%.loc29_16.7 [template]
// CHECK:STDOUT:   %.8f9: Core.Form = init_form %.c54775.2 [template]
// CHECK:STDOUT:   %pattern_type.f15: type = pattern_type %.c54775.2 [template]
// CHECK:STDOUT:   %return.param_patt.ad4: %pattern_type.f15 = out_param_pattern [template]
// CHECK:STDOUT:   %return.patt.2b9: %pattern_type.f15 = return_slot_pattern %return.param_patt.ad4, %.c54775.2 [template]
// CHECK:STDOUT:   %require_complete.804: <witness> = require_complete_type %.c54775.2 [template]
// CHECK:STDOUT:   %.e07: %.c54775.2 = splice_inst @Pack.%.loc29_17.4 [template]
// CHECK:STDOUT:   %.d1b: %empty_tuple.type = splice_inst @Pack.%.loc29_17.6 [template]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %pattern_type.bbc: type = pattern_type %C [concrete]
// CHECK:STDOUT:   %.265: type = custom_layout_type {size=1, align=1} [concrete]
// CHECK:STDOUT:   %complete_type.d47: <witness> = complete_type_witness %.265 [concrete]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %pack_type.ac9: type = pack_type %HasV.type, %int_2.ecc [concrete]
// CHECK:STDOUT:   %.1fe: %pack_type.ac9 = pack_value (%HasV.facet, %HasV.facet) [concrete]
// CHECK:STDOUT:   %pattern_type.c1e: type = pattern_type %pack_type.ac9 [concrete]
// CHECK:STDOUT:   %T.patt.4d5: %pattern_type.c1e = symbolic_binding_pattern T, 2 [symbolic]
// CHECK:STDOUT:   %.acc: %pattern_type.c1e = pack_expansion_pattern %T.patt.4d5, %arity.patt.e09 [symbolic]
// CHECK:STDOUT:   %u.param_patt.123: %pattern_type.bbc = ref_param_pattern [concrete]
// CHECK:STDOUT:   %u.patt.cc7: %pattern_type.bbc = wrapper_binding_pattern u, %u.param_patt.123 [concrete]
// CHECK:STDOUT:   %.2a9: %HasV.type = pack_element %.1fe, %.4ee [symbolic]
// CHECK:STDOUT:   %as_type.1bb: type = facet_access_type %.2a9 [symbolic]
// CHECK:STDOUT:   %pack_type.d7e: type = pack_type %.1fe, %int_2.ecc [concrete]
// CHECK:STDOUT:   %pattern_type.b39: type = pattern_type %pack_type.d7e [concrete]
// CHECK:STDOUT:   %x.param_patt.231: %pattern_type.b39 = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.f2f: %pattern_type.b39 = wrapper_binding_pattern x, %x.param_patt.231 [concrete]
// CHECK:STDOUT:   %.a15: %pattern_type.b39 = pack_expansion_pattern %x.patt.f2f, invalid [concrete]
// CHECK:STDOUT:   %complete_type.b1a: <witness> = complete_type_witness %pack_type.d7e [concrete]
// CHECK:STDOUT:   %C.Make.cpp_overload_set.type: type = cpp_overload_set_type @C.Make.cpp_overload_set [concrete]
// CHECK:STDOUT:   %C.Make.cpp_overload_set.value: %C.Make.cpp_overload_set.type = cpp_overload_set_value @C.Make.cpp_overload_set [concrete]
// CHECK:STDOUT:   %inst.name_ref.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %Make.ref.5a5fb5.1: %C.Make.cpp_overload_set.type = name_ref Make, imports.%C.Make.cpp_overload_set.value [concrete = %C.Make.cpp_overload_set.value]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ptr.0a2: type = ptr_type %C [concrete]
// CHECK:STDOUT:   %Make__carbon_thunk.type: type = fn_type @Make__carbon_thunk [concrete]
// CHECK:STDOUT:   %Make__carbon_thunk: %Make__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.f75c64.1: init %C = splice_block %.9a2bc4.3 {
// CHECK:STDOUT:       %.1260e6.3: ref %C = temporary_storage
// CHECK:STDOUT:       %addr.e15872.3: %ptr.0a2 = addr_of %.1260e6.3
// CHECK:STDOUT:       %Make__carbon_thunk.call.6bd9fb.3: init %empty_tuple.type = call imports.%Make__carbon_thunk.decl(%addr.e15872.3)
// CHECK:STDOUT:       %.9a2bc4.3: init %C to %.1260e6.3 = mark_in_place_init %Make__carbon_thunk.call.6bd9fb.3
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %C.Get.cpp_overload_set.type: type = cpp_overload_set_type @C.Get.cpp_overload_set [concrete]
// CHECK:STDOUT:   %C.Get.cpp_overload_set.value: %C.Get.cpp_overload_set.type = cpp_overload_set_value @C.Get.cpp_overload_set [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.f06cc8.1: <bound method> = splice_block %bound_method.b9000d.3 {
// CHECK:STDOUT:       %Get.ref.612232.6: %C.Get.cpp_overload_set.type = name_ref Get, imports.%C.Get.cpp_overload_set.value [concrete = %C.Get.cpp_overload_set.value]
// CHECK:STDOUT:       %.d6b7d5.3: ref %C = temporary %.1260e6.3, %.f75c64.1
// CHECK:STDOUT:       %bound_method.b9000d.3: <bound method> = bound_method %.d6b7d5.3, %Get.ref.612232.6
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Get__carbon_thunk.type: type = fn_type @Get__carbon_thunk [concrete]
// CHECK:STDOUT:   %Get__carbon_thunk: %Get__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.238159.1: init %i32 = splice_block %Get__carbon_thunk.call.6931e2.3 {
// CHECK:STDOUT:       %.0e52d5.3: %C = acquire_value %.d6b7d5.3
// CHECK:STDOUT:       %Get__carbon_thunk.call.6931e2.3: init %i32 = call imports.%Get__carbon_thunk.decl(%.0e52d5.3)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %require_complete.523: <witness> = require_complete_type %as_type.1bb [symbolic]
// CHECK:STDOUT:   %HasV.WithSelf.V.type.ecf: type = fn_type @HasV.WithSelf.V, @HasV.WithSelf(%.2a9) [symbolic]
// CHECK:STDOUT:   %.c7a: type = fn_type_with_self_type %HasV.WithSelf.V.type.ecf, %.2a9 [symbolic]
// CHECK:STDOUT:   %HasV.lookup_impl_witness.541: <witness> = lookup_impl_witness %.2a9, @HasV [symbolic]
// CHECK:STDOUT:   %impl.elem0.d4f: %.c7a = impl_witness_access %HasV.lookup_impl_witness.541, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.f3a: <specific function> = specific_impl_function %impl.elem0.d4f, @HasV.WithSelf.V(%.2a9) [symbolic]
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.fd6152.1: init %empty_tuple.type = splice_block %Consume.call.a90010.3 {
// CHECK:STDOUT:       %.c4f23f.3: %i32 = value_of_initializer %.238159.1
// CHECK:STDOUT:       %.f3b754.3: %i32 = converted %.238159.1, %.c4f23f.3
// CHECK:STDOUT:       %.0a2bab.3: %i32 = value_of_initializer @Pack.%HasV.WithSelf.V.call
// CHECK:STDOUT:       %.ab6ed7.3: %i32 = converted @Pack.%HasV.WithSelf.V.call, %.0a2bab.3
// CHECK:STDOUT:       %Consume.call.a90010.3: init %empty_tuple.type = call %Consume(%.f3b754.3, %.ab6ed7.3)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %complete_type.782: <witness> = complete_type_witness %empty_tuple.type [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.5: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.146b38.1: init %empty_tuple.type = splice_block %.fd6152.1 {}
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
// CHECK:STDOUT:   %inst.splice_block.426619.6: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.17de74.1: init %empty_tuple.type = splice_block %SelfDestruct.call.a39fc8.3 {
// CHECK:STDOUT:       %Destroy.facet.c15dbc.6: %Destroy.type = facet_value %C, (%custom_witness.62e, %DestroyImpl.impl_witness.dc9) [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       %.1467f8.5: %Destroy.type = converted %C, %Destroy.facet.c15dbc.6 [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       %Destroy.facet.c15dbc.7: %Destroy.type = facet_value %C, (%custom_witness.62e, %DestroyImpl.impl_witness.dc9) [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       %.1467f8.6: %Destroy.type = converted %C, %Destroy.facet.c15dbc.7 [concrete = %Destroy.facet.c15dbc.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call.a39fc8.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.682aee.4(%.d6b7d5.3)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.7: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.3adb16.1: <bound method> = splice_block %bound_method.a94f4f.3 {
// CHECK:STDOUT:       %.d227f3.3: ref %C = specific_inst @Pack.%u.ref, @Pack(%C, %int_2.ecc, %.1fe)
// CHECK:STDOUT:       %Get.ref.612232.5: %C.Get.cpp_overload_set.type = name_ref Get, imports.%C.Get.cpp_overload_set.value [concrete = %C.Get.cpp_overload_set.value]
// CHECK:STDOUT:       %bound_method.a94f4f.3: <bound method> = bound_method %.d227f3.3, %Get.ref.612232.5
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.8: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.f52de6.1: init %i32 = splice_block %Get__carbon_thunk.call.2229cc.3 {
// CHECK:STDOUT:       %.18a2bf.3: %C = acquire_value %.d227f3.3
// CHECK:STDOUT:       %Get__carbon_thunk.call.2229cc.3: init %i32 = call imports.%Get__carbon_thunk.decl(%.18a2bf.3)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.9: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.1: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.10: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.24aa06.1: init %i32 = splice_block %.f52de6.1 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.11: <instruction> = inst_value [concrete] {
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
// CHECK:STDOUT: generic fn @Pack(%U.loc26_19.2: type, %arity.loc26_27.2: Core.IntLiteral, %T.loc26_37.2: @Pack.%pack_type.loc26_37 (%pack_type.b93)) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Make: <instruction> = access_member_action %U.ref.loc28, Make [template]
// CHECK:STDOUT:   %.loc28_16.3: type = type_of_inst %Make [template = %.loc28_16.3 (constants.%.695)]
// CHECK:STDOUT:   %.loc28_16.4: @Pack.%.loc28_16.3 (%.695) = splice_inst %Make [template = %.loc28_16.4 (constants.%.e6b)]
// CHECK:STDOUT:   %.loc28_22.3: <instruction> = call_action (%.loc28_16.2), false [template]
// CHECK:STDOUT:   %.loc28_22.4: type = type_of_inst %.loc28_22.3 [template = %.loc28_22.4 (constants.%.5e1)]
// CHECK:STDOUT:   %.loc28_22.5: @Pack.%.loc28_22.4 (%.5e1) = splice_inst %.loc28_22.3 [template = %.loc28_22.5 (constants.%.03f)]
// CHECK:STDOUT:   %Get.loc28: <instruction> = access_member_action %.loc28_22.2, Get [template]
// CHECK:STDOUT:   %.loc28_23.3: type = type_of_inst %Get.loc28 [template = %.loc28_23.3 (constants.%.1c31c2.1)]
// CHECK:STDOUT:   %.loc28_23.4: @Pack.%.loc28_23.3 (%.1c31c2.1) = splice_inst %Get.loc28 [template = %.loc28_23.4 (constants.%.3a7b25.1)]
// CHECK:STDOUT:   %.loc28_28.3: <instruction> = call_action (%.loc28_23.2), false [template]
// CHECK:STDOUT:   %.loc28_28.4: type = type_of_inst %.loc28_28.3 [template = %.loc28_28.4 (constants.%.c54775.1)]
// CHECK:STDOUT:   %.loc28_28.5: @Pack.%.loc28_28.4 (%.c54775.1) = splice_inst %.loc28_28.3 [template = %.loc28_28.5 (constants.%.4247b2.1)]
// CHECK:STDOUT:   %require_complete.loc28_31: <witness> = require_complete_type %as_type.loc26_67.1 [symbolic = %require_complete.loc28_31 (constants.%require_complete.181)]
// CHECK:STDOUT:   %HasV.WithSelf.V.type: type = fn_type @HasV.WithSelf.V, @HasV.WithSelf(%.loc26_67.2) [symbolic = %HasV.WithSelf.V.type (constants.%HasV.WithSelf.V.type.5c5)]
// CHECK:STDOUT:   %.loc28_37: type = fn_type_with_self_type %HasV.WithSelf.V.type, %.loc26_67.2 [symbolic = %.loc28_37 (constants.%.c84)]
// CHECK:STDOUT:   %HasV.lookup_impl_witness: <witness> = lookup_impl_witness %.loc26_67.2, @HasV [symbolic = %HasV.lookup_impl_witness (constants.%HasV.lookup_impl_witness.d76)]
// CHECK:STDOUT:   %impl.elem0.loc28_37.2: @Pack.%.loc28_37 (%.c84) = impl_witness_access %HasV.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc28_37.2 (constants.%impl.elem0.199)]
// CHECK:STDOUT:   %specific_impl_fn.loc28_37.2: <specific function> = specific_impl_function %impl.elem0.loc28_37.2, @HasV.WithSelf.V(%.loc26_67.2) [symbolic = %specific_impl_fn.loc28_37.2 (constants.%specific_impl_fn.1ef)]
// CHECK:STDOUT:   %.loc28_41.5: <instruction> = call_action (%Consume.ref, %.loc28_28.2, %HasV.WithSelf.V.call), false [template]
// CHECK:STDOUT:   %.loc28_41.6: type = type_of_inst %.loc28_41.5 [template = %.loc28_41.6 (constants.%.76c)]
// CHECK:STDOUT:   %.loc28_41.7: @Pack.%.loc28_41.6 (%.76c) = splice_inst %.loc28_41.5 [template = %.loc28_41.7 (constants.%.fd1)]
// CHECK:STDOUT:   %require_complete.loc28_41: <witness> = require_complete_type %.loc28_41.6 [template = %require_complete.loc28_41 (constants.%require_complete.ab4)]
// CHECK:STDOUT:   %.loc28_41.8: <instruction> = convert_to_category_action %.loc28_41.2, discarded [template]
// CHECK:STDOUT:   %.loc28_41.9: @Pack.%.loc28_41.6 (%.76c) = splice_inst %.loc28_41.8 [template = %.loc28_41.9 (constants.%.1a5)]
// CHECK:STDOUT:   %.loc28_41.10: <instruction> = destroy_temporaries_action (%.loc28_41.8, %.loc28_41.5, %.loc28_28.3, %Get.loc28, %.loc28_22.3, %Make) [template]
// CHECK:STDOUT:   %.loc28_41.11: %empty_tuple.type = splice_inst %.loc28_41.10 [template = %.loc28_41.11 (constants.%.04f)]
// CHECK:STDOUT:   %Get.loc29: <instruction> = access_member_action %u.ref, Get [template]
// CHECK:STDOUT:   %.loc29_11.3: type = type_of_inst %Get.loc29 [template = %.loc29_11.3 (constants.%.1c31c2.2)]
// CHECK:STDOUT:   %.loc29_11.4: @Pack.%.loc29_11.3 (%.1c31c2.2) = splice_inst %Get.loc29 [template = %.loc29_11.4 (constants.%.3a7b25.2)]
// CHECK:STDOUT:   %.loc29_16.4: <instruction> = call_action (%.loc29_11.2), false [template]
// CHECK:STDOUT:   %.loc29_16.5: type = type_of_inst %.loc29_16.4 [template = %.loc29_16.5 (constants.%.c54775.2)]
// CHECK:STDOUT:   %.loc29_16.6: @Pack.%.loc29_16.5 (%.c54775.2) = splice_inst %.loc29_16.4 [template = %.loc29_16.6 (constants.%.4247b2.2)]
// CHECK:STDOUT:   %.loc29_16.7: <instruction> = destroy_temporaries_action (%.loc29_16.4, %Get.loc29) [template]
// CHECK:STDOUT:   %.loc29_16.8: %empty_tuple.type = splice_inst %.loc29_16.7 [template = %.loc29_16.8 (constants.%.8d2)]
// CHECK:STDOUT:   %.loc29_16.9: Core.Form = init_form %.loc29_16.5 [template = %.loc29_16.9 (constants.%.8f9)]
// CHECK:STDOUT:   %pattern_type.loc29: type = pattern_type %.loc29_16.5 [template = %pattern_type.loc29 (constants.%pattern_type.f15)]
// CHECK:STDOUT:   %return.param_patt.loc29_16.2: @Pack.%pattern_type.loc29 (%pattern_type.f15) = out_param_pattern [template = %return.param_patt.loc29_16.2 (constants.%return.param_patt.ad4)]
// CHECK:STDOUT:   %return.patt.loc29_16.2: @Pack.%pattern_type.loc29 (%pattern_type.f15) = return_slot_pattern %return.param_patt.loc29_16.2, %.loc29_16.5 [template = %return.patt.loc29_16.2 (constants.%return.patt.2b9)]
// CHECK:STDOUT:   %require_complete.loc29: <witness> = require_complete_type %.loc29_16.5 [template = %require_complete.loc29 (constants.%require_complete.804)]
// CHECK:STDOUT:   %.loc29_17.4: <instruction> = initialize_action %.loc29_16.2, %.loc29_16.5, %return.param, none, false [template]
// CHECK:STDOUT:   %.loc29_17.5: @Pack.%.loc29_16.5 (%.c54775.2) = splice_inst %.loc29_17.4 [template = %.loc29_17.5 (constants.%.e07)]
// CHECK:STDOUT:   %.loc29_17.6: <instruction> = destroy_temporaries_action (%.loc29_17.4) [template]
// CHECK:STDOUT:   %.loc29_17.7: %empty_tuple.type = splice_inst %.loc29_17.6 [template = %.loc29_17.7 (constants.%.d1b)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%u.param: ref @Pack.%U.loc26_19.1 (%U.d9fe7a.1), %x.param: @Pack.%pack_type.loc26_65 (%pack_type.263)) -> out %return.param: @Pack.%.loc29_16.5 (%.c54775.2) [deduced] {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     pack_expansion_statement %arity.loc26_27.2 {
// CHECK:STDOUT:       %Consume.ref: %Consume.type = name_ref Consume, file.%Consume.decl [concrete = constants.%Consume]
// CHECK:STDOUT:       %U.ref.loc28: type = name_ref U, %U.loc26_19.2 [template = %U.loc26_19.1 (constants.%U.d9fe7a.1)]
// CHECK:STDOUT:       %.loc28_16.1: type = type_of_inst %Make [template = %.loc28_16.3 (constants.%.695)]
// CHECK:STDOUT:       %.loc28_16.2: @Pack.%.loc28_16.3 (%.695) = splice_inst %Make [template = %.loc28_16.4 (constants.%.e6b)]
// CHECK:STDOUT:       %.loc28_22.1: type = type_of_inst %.loc28_22.3 [template = %.loc28_22.4 (constants.%.5e1)]
// CHECK:STDOUT:       %.loc28_22.2: @Pack.%.loc28_22.4 (%.5e1) = splice_inst %.loc28_22.3 [template = %.loc28_22.5 (constants.%.03f)]
// CHECK:STDOUT:       %.loc28_23.1: type = type_of_inst %Get.loc28 [template = %.loc28_23.3 (constants.%.1c31c2.1)]
// CHECK:STDOUT:       %.loc28_23.2: @Pack.%.loc28_23.3 (%.1c31c2.1) = splice_inst %Get.loc28 [template = %.loc28_23.4 (constants.%.3a7b25.1)]
// CHECK:STDOUT:       %.loc28_28.1: type = type_of_inst %.loc28_28.3 [template = %.loc28_28.4 (constants.%.c54775.1)]
// CHECK:STDOUT:       %.loc28_28.2: @Pack.%.loc28_28.4 (%.c54775.1) = splice_inst %.loc28_28.3 [template = %.loc28_28.5 (constants.%.4247b2.1)]
// CHECK:STDOUT:       %x.ref: @Pack.%pack_type.loc26_65 (%pack_type.263) = name_ref x, %x
// CHECK:STDOUT:       %.loc28_31.1: Core.IntLiteral = pack_index [symbolic = %.loc26_67.1 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc28_31.2: Core.IntLiteral = pack_index [symbolic = %.loc26_67.1 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc28_31.3: %HasV.type = pack_element constants.%T.b08, %.loc28_31.2 [symbolic = %.loc26_67.2 (constants.%.a2f)]
// CHECK:STDOUT:       %as_type.loc28: type = facet_access_type %.loc28_31.3 [symbolic = %as_type.loc26_67.1 (constants.%as_type.20c)]
// CHECK:STDOUT:       %.loc28_31.4: type = converted %.loc28_31.3, %as_type.loc28 [symbolic = %as_type.loc26_67.1 (constants.%as_type.20c)]
// CHECK:STDOUT:       %.loc28_31.5: @Pack.%as_type.loc26_67.1 (%as_type.20c) = pack_element %x.ref, %.loc28_31.1
// CHECK:STDOUT:       %V.ref: %HasV.assoc_type = name_ref V, @HasV.WithSelf.%assoc0 [concrete = constants.%assoc0.26e]
// CHECK:STDOUT:       %impl.elem0.loc28_37.1: @Pack.%.loc28_37 (%.c84) = impl_witness_access constants.%HasV.lookup_impl_witness.d76, element0 [symbolic = %impl.elem0.loc28_37.2 (constants.%impl.elem0.199)]
// CHECK:STDOUT:       %bound_method.loc28_37: <bound method> = bound_method %.loc28_31.5, %impl.elem0.loc28_37.1
// CHECK:STDOUT:       %specific_impl_fn.loc28_37.1: <specific function> = specific_impl_function %impl.elem0.loc28_37.1, @HasV.WithSelf.V(constants.%.a2f) [symbolic = %specific_impl_fn.loc28_37.2 (constants.%specific_impl_fn.1ef)]
// CHECK:STDOUT:       %bound_method.loc28_40: <bound method> = bound_method %.loc28_31.5, %specific_impl_fn.loc28_37.1
// CHECK:STDOUT:       %HasV.WithSelf.V.call: init %i32 = call %bound_method.loc28_40(%.loc28_31.5)
// CHECK:STDOUT:       %.loc28_41.1: type = type_of_inst %.loc28_41.5 [template = %.loc28_41.6 (constants.%.76c)]
// CHECK:STDOUT:       %.loc28_41.2: @Pack.%.loc28_41.6 (%.76c) = splice_inst %.loc28_41.5 [template = %.loc28_41.7 (constants.%.fd1)]
// CHECK:STDOUT:       %.loc28_41.3: @Pack.%.loc28_41.6 (%.76c) = splice_inst %.loc28_41.8 [template = %.loc28_41.9 (constants.%.1a5)]
// CHECK:STDOUT:       %.loc28_41.4: %empty_tuple.type = splice_inst %.loc28_41.10 [template = %.loc28_41.11 (constants.%.04f)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %u.ref: ref @Pack.%U.loc26_19.1 (%U.d9fe7a.1) = name_ref u, %u
// CHECK:STDOUT:     %.loc29_11.1: type = type_of_inst %Get.loc29 [template = %.loc29_11.3 (constants.%.1c31c2.2)]
// CHECK:STDOUT:     %.loc29_11.2: @Pack.%.loc29_11.3 (%.1c31c2.2) = splice_inst %Get.loc29 [template = %.loc29_11.4 (constants.%.3a7b25.2)]
// CHECK:STDOUT:     %.loc29_16.1: type = type_of_inst %.loc29_16.4 [template = %.loc29_16.5 (constants.%.c54775.2)]
// CHECK:STDOUT:     %.loc29_16.2: @Pack.%.loc29_16.5 (%.c54775.2) = splice_inst %.loc29_16.4 [template = %.loc29_16.6 (constants.%.4247b2.2)]
// CHECK:STDOUT:     %.loc29_17.1: @Pack.%.loc29_16.5 (%.c54775.2) = splice_block %.loc29_17.2 [template = %.loc29_17.5 (constants.%.e07)] {
// CHECK:STDOUT:       %.loc29_17.2: @Pack.%.loc29_16.5 (%.c54775.2) = splice_inst %.loc29_17.4 [template = %.loc29_17.5 (constants.%.e07)]
// CHECK:STDOUT:       %.loc29_17.3: %empty_tuple.type = splice_inst %.loc29_17.6 [template = %.loc29_17.7 (constants.%.d1b)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %.loc29_16.3: %empty_tuple.type = splice_inst %.loc29_16.7 [template = %.loc29_16.8 (constants.%.8d2)]
// CHECK:STDOUT:     return %.loc29_17.1 to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Pack(constants.%U.d9fe7a.1, constants.%arity.5b4, constants.%T.b08) {
// CHECK:STDOUT:   %U.patt.loc26_19.2 => constants.%U.patt.f66dc0.1
// CHECK:STDOUT:   %U.loc26_19.1 => constants.%U.d9fe7a.1
// CHECK:STDOUT:   %arity.patt.loc26_27.2 => constants.%arity.patt.e09
// CHECK:STDOUT:   %arity.loc26_27.1 => constants.%arity.5b4
// CHECK:STDOUT:   %pack_type.loc26_37 => constants.%pack_type.b93
// CHECK:STDOUT:   %pattern_type.loc26_37 => constants.%pattern_type.863
// CHECK:STDOUT:   %T.patt.loc26_37.2 => constants.%T.patt.643
// CHECK:STDOUT:   %T.loc26_37.1 => constants.%T.b08
// CHECK:STDOUT:   %.loc26_27.2 => constants.%.e00
// CHECK:STDOUT:   %pattern_type.loc26_50 => constants.%pattern_type.e6836e.1
// CHECK:STDOUT:   %u.param_patt.loc26_50.2 => constants.%u.param_patt.403
// CHECK:STDOUT:   %u.patt.loc26_50.2 => constants.%u.patt.8d8
// CHECK:STDOUT:   %.loc26_67.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc26_67.2 => constants.%.a2f
// CHECK:STDOUT:   %as_type.loc26_67.1 => constants.%as_type.20c
// CHECK:STDOUT:   %pack_type.loc26_65 => constants.%pack_type.263
// CHECK:STDOUT:   %pattern_type.loc26_65 => constants.%pattern_type.9a4
// CHECK:STDOUT:   %x.param_patt.loc26_65.2 => constants.%x.param_patt.52b
// CHECK:STDOUT:   %x.patt.loc26_65.2 => constants.%x.patt.fac
// CHECK:STDOUT:   %.loc26_55.2 => constants.%.dcf
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Pack(constants.%C, constants.%int_2.ecc, constants.%.1fe) {
// CHECK:STDOUT:   %U.patt.loc26_19.2 => constants.%U.patt.f66dc0.1
// CHECK:STDOUT:   %U.loc26_19.1 => constants.%C
// CHECK:STDOUT:   %arity.patt.loc26_27.2 => constants.%arity.patt.e09
// CHECK:STDOUT:   %arity.loc26_27.1 => constants.%int_2.ecc
// CHECK:STDOUT:   %pack_type.loc26_37 => constants.%pack_type.ac9
// CHECK:STDOUT:   %pattern_type.loc26_37 => constants.%pattern_type.c1e
// CHECK:STDOUT:   %T.patt.loc26_37.2 => constants.%T.patt.4d5
// CHECK:STDOUT:   %T.loc26_37.1 => constants.%.1fe
// CHECK:STDOUT:   %.loc26_27.2 => constants.%.acc
// CHECK:STDOUT:   %pattern_type.loc26_50 => constants.%pattern_type.bbc
// CHECK:STDOUT:   %u.param_patt.loc26_50.2 => constants.%u.param_patt.123
// CHECK:STDOUT:   %u.patt.loc26_50.2 => constants.%u.patt.cc7
// CHECK:STDOUT:   %.loc26_67.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc26_67.2 => constants.%.2a9
// CHECK:STDOUT:   %as_type.loc26_67.1 => constants.%as_type.1bb
// CHECK:STDOUT:   %pack_type.loc26_65 => constants.%pack_type.d7e
// CHECK:STDOUT:   %pattern_type.loc26_65 => constants.%pattern_type.b39
// CHECK:STDOUT:   %x.param_patt.loc26_65.2 => constants.%x.param_patt.231
// CHECK:STDOUT:   %x.patt.loc26_65.2 => constants.%x.patt.f2f
// CHECK:STDOUT:   %.loc26_55.2 => constants.%.a15
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc26_50 => constants.%complete_type.d47
// CHECK:STDOUT:   %require_complete.loc26_65 => constants.%complete_type.b1a
// CHECK:STDOUT:   %Make => constants.%inst.name_ref.426619.1
// CHECK:STDOUT:   %.loc28_16.3 => constants.%C.Make.cpp_overload_set.type
// CHECK:STDOUT:   %.loc28_16.4 => constants.%C.Make.cpp_overload_set.value
// CHECK:STDOUT:   %.loc28_22.3 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc28_22.4 => constants.%C
// CHECK:STDOUT:   %.loc28_22.5 => <not constant>
// CHECK:STDOUT:   %Get.loc28 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc28_23.3 => <bound method>
// CHECK:STDOUT:   %.loc28_23.4 => <not constant>
// CHECK:STDOUT:   %.loc28_28.3 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc28_28.4 => constants.%i32
// CHECK:STDOUT:   %.loc28_28.5 => <not constant>
// CHECK:STDOUT:   %require_complete.loc28_31 => constants.%require_complete.523
// CHECK:STDOUT:   %HasV.WithSelf.V.type => constants.%HasV.WithSelf.V.type.ecf
// CHECK:STDOUT:   %.loc28_37 => constants.%.c7a
// CHECK:STDOUT:   %HasV.lookup_impl_witness => constants.%HasV.lookup_impl_witness.541
// CHECK:STDOUT:   %impl.elem0.loc28_37.2 => constants.%impl.elem0.d4f
// CHECK:STDOUT:   %specific_impl_fn.loc28_37.2 => constants.%specific_impl_fn.f3a
// CHECK:STDOUT:   %.loc28_41.5 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc28_41.6 => constants.%empty_tuple.type
// CHECK:STDOUT:   %.loc28_41.7 => <not constant>
// CHECK:STDOUT:   %require_complete.loc28_41 => constants.%complete_type.782
// CHECK:STDOUT:   %.loc28_41.8 => constants.%inst.splice_block.426619.5
// CHECK:STDOUT:   %.loc28_41.9 => <not constant>
// CHECK:STDOUT:   %.loc28_41.10 => constants.%inst.splice_block.426619.6
// CHECK:STDOUT:   %.loc28_41.11 => <not constant>
// CHECK:STDOUT:   %Get.loc29 => constants.%inst.splice_block.426619.7
// CHECK:STDOUT:   %.loc29_11.3 => <bound method>
// CHECK:STDOUT:   %.loc29_11.4 => <not constant>
// CHECK:STDOUT:   %.loc29_16.4 => constants.%inst.splice_block.426619.8
// CHECK:STDOUT:   %.loc29_16.5 => constants.%i32
// CHECK:STDOUT:   %.loc29_16.6 => <not constant>
// CHECK:STDOUT:   %.loc29_16.7 => constants.%inst.splice_block.426619.9
// CHECK:STDOUT:   %.loc29_16.8 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc29_16.9 => constants.%.0b3
// CHECK:STDOUT:   %pattern_type.loc29 => constants.%pattern_type.d94
// CHECK:STDOUT:   %return.param_patt.loc29_16.2 => constants.%return.param_patt.299
// CHECK:STDOUT:   %return.patt.loc29_16.2 => constants.%return.patt.6fa
// CHECK:STDOUT:   %require_complete.loc29 => constants.%complete_type.f8a
// CHECK:STDOUT:   %.loc29_17.4 => constants.%inst.splice_block.426619.10
// CHECK:STDOUT:   %.loc29_17.5 => <not constant>
// CHECK:STDOUT:   %.loc29_17.6 => constants.%inst.splice_block.426619.11
// CHECK:STDOUT:   %.loc29_17.7 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
