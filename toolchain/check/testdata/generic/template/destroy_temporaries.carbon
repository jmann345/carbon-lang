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

// --- fail_todo_conditional_arm_not_copied.carbon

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

// A value of `T` is not a copy in the specific for `Cpp.C`, so the operand's
// value could refer into its temporaries. Concrete code reports the same
// `TODO` at the operand.
fn Template[template T: type](unused ref a: T, b: bool) -> bool {
  //@dump-sem-ir-begin
  return (if b then T.Make() else T.Make()).Ok();
  //@dump-sem-ir-end
}

fn F(ref c: Cpp.C, b: bool) -> bool {
  // CHECK:STDERR:        ╭─┤ fail_todo_conditional_arm_not_copied.carbon:[[@LINE+28]]:10
  // CHECK:STDERR:        │   return (if b then T.Make() else T.Make()).Ok();
  // CHECK:STDERR:        ·                ──────┬──────
  // CHECK:STDERR:        · ╭────────────────────╯
  // CHECK:STDERR:        · │ semantics TODO:
  // CHECK:STDERR:        · │ `destroying temporaries of a conditionally evaluated operand whose value is not passed by copy`
  // CHECK:STDERR:        · │ [SemanticsTodo]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return Template(ref c, b);
  // CHECK:STDERR:        ·          ━━━━┳━━━
  // CHECK:STDERR:        ·              ┗━━┫ error: unable to monomorphize specific `Template(Cpp.C)`
  // CHECK:STDERR:        ·                 ┃        [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_todo_conditional_arm_not_copied.carbon:[[@LINE+14]]:10
  // CHECK:STDERR:        │   return (if b then T.Make() else T.Make()).Ok();
  // CHECK:STDERR:        ·           ────────────────┬───────────────
  // CHECK:STDERR:        · ╭─────────────────────────╯
  // CHECK:STDERR:        · │ semantics TODO:
  // CHECK:STDERR:        · │ `destroying temporaries of a conditionally evaluated operand whose value is not passed by copy`
  // CHECK:STDERR:        · │ [SemanticsTodo]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return Template(ref c, b);
  // CHECK:STDERR:        ·          ━━━━┳━━━
  // CHECK:STDERR:        ·              ┗━━┫ error: unable to monomorphize specific `Template(Cpp.C)`
  // CHECK:STDERR:        ·                 ┃        [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Template(ref c, b);
}

// --- todo_pack_expansion_not_destroyed.carbon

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

// TODO: Destroy the temporary that `U.Make()` makes for each element. An action
// in a pack expansion is performed once per element, and is not destroyed.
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
// CHECK:STDOUT:   %pattern_type.9a587c.1: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.3a0592.1: %pattern_type.9a587c.1 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.51d: type = pattern_type %T.67d [template]
// CHECK:STDOUT:   %a.param_patt.c99: %pattern_type.51d = ref_param_pattern [template]
// CHECK:STDOUT:   %a.patt.989: %pattern_type.51d = wrapper_binding_pattern a, %a.param_patt.c99 [template]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %.695: type = type_of_inst @Template.%.loc16_11.3 [template]
// CHECK:STDOUT:   %.e6b: %.695 = splice_inst @Template.%.loc16_11.3 [template]
// CHECK:STDOUT:   %.5e1: type = type_of_inst @Template.%.loc16_17.3 [template]
// CHECK:STDOUT:   %.03f: %.5e1 = splice_inst @Template.%.loc16_17.3 [template]
// CHECK:STDOUT:   %.1c3: type = type_of_inst @Template.%.loc16_18.3 [template]
// CHECK:STDOUT:   %.3a7: %.1c3 = splice_inst @Template.%.loc16_18.3 [template]
// CHECK:STDOUT:   %.c54: type = type_of_inst @Template.%.loc16_23.3 [template]
// CHECK:STDOUT:   %.424: %.c54 = splice_inst @Template.%.loc16_23.3 [template]
// CHECK:STDOUT:   %.25d: %i32 = splice_inst @Template.%.loc16_24.3 [template]
// CHECK:STDOUT:   %.c1b: %empty_tuple.type = splice_inst @Template.%.loc16_24.5 [template]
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
// CHECK:STDOUT:     %.6dd: <bound method> = splice_block %bound_method {
// CHECK:STDOUT:       %.d6b: ref %C = temporary %.126, %.f75
// CHECK:STDOUT:       %Get.ref: %C.Get.cpp_overload_set.type = name_ref Get, imports.%C.Get.cpp_overload_set.value [concrete = %C.Get.cpp_overload_set.value]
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
// CHECK:STDOUT:   %inst.splice_block.426619.5: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.f96: init %empty_tuple.type = splice_block %SelfDestruct.call {
// CHECK:STDOUT:       %Destroy.facet.4e04ce.2: %Destroy.type = facet_value %C, (%DestroyImpl.impl_witness.eb3, %custom_witness.fe1) [concrete = %Destroy.facet.4e04ce.1]
// CHECK:STDOUT:       %.ccb9cc.1: %Destroy.type = converted %C, %Destroy.facet.4e04ce.2 [concrete = %Destroy.facet.4e04ce.1]
// CHECK:STDOUT:       %Destroy.facet.4e04ce.3: %Destroy.type = facet_value %C, (%DestroyImpl.impl_witness.eb3, %custom_witness.fe1) [concrete = %Destroy.facet.4e04ce.1]
// CHECK:STDOUT:       %.ccb9cc.2: %Destroy.type = converted %C, %Destroy.facet.4e04ce.3 [concrete = %Destroy.facet.4e04ce.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn.c6046d.2(%.d6b)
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
// CHECK:STDOUT: generic fn @Template(%T.loc14_23.2: type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %.loc16_11.3: <instruction> = access_member_action %T.ref.loc16, Make [template]
// CHECK:STDOUT:   %.loc16_11.4: type = type_of_inst %.loc16_11.3 [template = %.loc16_11.4 (constants.%.695)]
// CHECK:STDOUT:   %.loc16_11.5: @Template.%.loc16_11.4 (%.695) = splice_inst %.loc16_11.3 [template = %.loc16_11.5 (constants.%.e6b)]
// CHECK:STDOUT:   %.loc16_17.3: <instruction> = call_action (%.loc16_11.2), false [template]
// CHECK:STDOUT:   %.loc16_17.4: type = type_of_inst %.loc16_17.3 [template = %.loc16_17.4 (constants.%.5e1)]
// CHECK:STDOUT:   %.loc16_17.5: @Template.%.loc16_17.4 (%.5e1) = splice_inst %.loc16_17.3 [template = %.loc16_17.5 (constants.%.03f)]
// CHECK:STDOUT:   %.loc16_18.3: <instruction> = access_member_action %.loc16_17.2, Get [template]
// CHECK:STDOUT:   %.loc16_18.4: type = type_of_inst %.loc16_18.3 [template = %.loc16_18.4 (constants.%.1c3)]
// CHECK:STDOUT:   %.loc16_18.5: @Template.%.loc16_18.4 (%.1c3) = splice_inst %.loc16_18.3 [template = %.loc16_18.5 (constants.%.3a7)]
// CHECK:STDOUT:   %.loc16_23.3: <instruction> = call_action (%.loc16_18.2), false [template]
// CHECK:STDOUT:   %.loc16_23.4: type = type_of_inst %.loc16_23.3 [template = %.loc16_23.4 (constants.%.c54)]
// CHECK:STDOUT:   %.loc16_23.5: @Template.%.loc16_23.4 (%.c54) = splice_inst %.loc16_23.3 [template = %.loc16_23.5 (constants.%.424)]
// CHECK:STDOUT:   %.loc16_24.3: <instruction> = convert_action %.loc16_23.2, constants.%i32, element10 [template]
// CHECK:STDOUT:   %.loc16_24.4: %i32 = splice_inst %.loc16_24.3 [template = %.loc16_24.4 (constants.%.25d)]
// CHECK:STDOUT:   %.loc16_24.5: <instruction> = destroy_temporaries_action (%.loc16_24.3, %.loc16_23.3, %.loc16_18.3, %.loc16_17.3, %.loc16_11.3), invalid [template]
// CHECK:STDOUT:   %.loc16_24.6: %empty_tuple.type = splice_inst %.loc16_24.5 [template = %.loc16_24.6 (constants.%.c1b)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: ref @Template.%T.loc14_23.1 (%T.67d)) -> out %return.param: %i32 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %T.ref.loc16: type = name_ref T, %T.loc14_23.2 [template = %T.loc14_23.1 (constants.%T.67d)]
// CHECK:STDOUT:     %.loc16_11.1: type = type_of_inst %.loc16_11.3 [template = %.loc16_11.4 (constants.%.695)]
// CHECK:STDOUT:     %.loc16_11.2: @Template.%.loc16_11.4 (%.695) = splice_inst %.loc16_11.3 [template = %.loc16_11.5 (constants.%.e6b)]
// CHECK:STDOUT:     %.loc16_17.1: type = type_of_inst %.loc16_17.3 [template = %.loc16_17.4 (constants.%.5e1)]
// CHECK:STDOUT:     %.loc16_17.2: @Template.%.loc16_17.4 (%.5e1) = splice_inst %.loc16_17.3 [template = %.loc16_17.5 (constants.%.03f)]
// CHECK:STDOUT:     %.loc16_18.1: type = type_of_inst %.loc16_18.3 [template = %.loc16_18.4 (constants.%.1c3)]
// CHECK:STDOUT:     %.loc16_18.2: @Template.%.loc16_18.4 (%.1c3) = splice_inst %.loc16_18.3 [template = %.loc16_18.5 (constants.%.3a7)]
// CHECK:STDOUT:     %.loc16_23.1: type = type_of_inst %.loc16_23.3 [template = %.loc16_23.4 (constants.%.c54)]
// CHECK:STDOUT:     %.loc16_23.2: @Template.%.loc16_23.4 (%.c54) = splice_inst %.loc16_23.3 [template = %.loc16_23.5 (constants.%.424)]
// CHECK:STDOUT:     %.loc16_24.1: %i32 = splice_inst %.loc16_24.3 [template = %.loc16_24.4 (constants.%.25d)]
// CHECK:STDOUT:     %.loc16_24.2: %empty_tuple.type = splice_inst %.loc16_24.5 [template = %.loc16_24.6 (constants.%.c1b)]
// CHECK:STDOUT:     return %.loc16_24.1
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Template(constants.%T.67d) {
// CHECK:STDOUT:   %T.patt.loc14_23.2 => constants.%T.patt.3a0592.1
// CHECK:STDOUT:   %T.loc14_23.1 => constants.%T.67d
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.51d
// CHECK:STDOUT:   %a.param_patt.loc14_43.2 => constants.%a.param_patt.c99
// CHECK:STDOUT:   %a.patt.loc14_43.2 => constants.%a.patt.989
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Template(constants.%C) {
// CHECK:STDOUT:   %T.patt.loc14_23.2 => constants.%T.patt.3a0592.1
// CHECK:STDOUT:   %T.loc14_23.1 => constants.%C
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.bbc
// CHECK:STDOUT:   %a.param_patt.loc14_43.2 => constants.%a.param_patt.500
// CHECK:STDOUT:   %a.patt.loc14_43.2 => constants.%a.patt.80b
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.d47
// CHECK:STDOUT:   %.loc16_11.3 => constants.%inst.name_ref
// CHECK:STDOUT:   %.loc16_11.4 => constants.%C.Make.cpp_overload_set.type
// CHECK:STDOUT:   %.loc16_11.5 => constants.%C.Make.cpp_overload_set.value
// CHECK:STDOUT:   %.loc16_17.3 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc16_17.4 => constants.%C
// CHECK:STDOUT:   %.loc16_17.5 => <not constant>
// CHECK:STDOUT:   %.loc16_18.3 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc16_18.4 => <bound method>
// CHECK:STDOUT:   %.loc16_18.5 => <not constant>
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
// CHECK:STDOUT:   %pattern_type.9a587c.1: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.3a0592.1: %pattern_type.9a587c.1 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.67db0b.1: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.51d: type = pattern_type %T.67db0b.1 [template]
// CHECK:STDOUT:   %a.param_patt.c99: %pattern_type.51d = ref_param_pattern [template]
// CHECK:STDOUT:   %a.patt.989: %pattern_type.51d = wrapper_binding_pattern a, %a.param_patt.c99 [template]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %x.patt.b41: %pattern_type.51d = value_binding_pattern x [template]
// CHECK:STDOUT:   %.695: type = type_of_inst @Template.%.loc16_15.3 [template]
// CHECK:STDOUT:   %.e6b: %.695 = splice_inst @Template.%.loc16_15.3 [template]
// CHECK:STDOUT:   %.5e1: type = type_of_inst @Template.%.loc16_21.5 [template]
// CHECK:STDOUT:   %.03f: %.5e1 = splice_inst @Template.%.loc16_21.5 [template]
// CHECK:STDOUT:   %.ce5: %T.67db0b.1 = splice_inst @Template.%.loc16_21.8 [template]
// CHECK:STDOUT:   %.3a2: type = type_of_inst @Template.%.loc18_13.3 [template]
// CHECK:STDOUT:   %.662: %.3a2 = splice_inst @Template.%.loc18_13.3 [template]
// CHECK:STDOUT:   %.b33: type = type_of_inst @Template.%.loc18_17.3 [template]
// CHECK:STDOUT:   %.124: %.b33 = splice_inst @Template.%.loc18_17.3 [template]
// CHECK:STDOUT:   %.ac3: bool = splice_inst @Template.%.loc18_18.3 [template]
// CHECK:STDOUT:   %.9a6: %empty_tuple.type = splice_inst @Template.%.loc18_18.5 [template]
// CHECK:STDOUT:   %.dca: %empty_tuple.type = splice_inst @Template.%.loc18_18.7 [template]
// CHECK:STDOUT:   %false: bool = bool_literal false [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.5e1: <witness> = impl_witness imports.%Copy.impl_witness_table.bda [concrete]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value bool, (%Copy.impl_witness.5e1) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.c98: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [concrete]
// CHECK:STDOUT:   %.68a: type = fn_type_with_self_type %Copy.WithSelf.Op.type.c98, %Copy.facet [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.type: type = fn_type @bool.as.Copy.impl.Op [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op: %bool.as.Copy.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.bound: <bound method> = bound_method %false, %bool.as.Copy.impl.Op [concrete]
// CHECK:STDOUT:   %.1a1: %empty_tuple.type = splice_inst @Template.%.loc16_21.10 [template]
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
// CHECK:STDOUT:     %.13d: <bound method> = splice_block %bound_method {
// CHECK:STDOUT:       %.0b8: %C = specific_inst @Template.%x.ref, @Template(%C)
// CHECK:STDOUT:       %Ok.ref: %C.Ok.cpp_overload_set.type = name_ref Ok, imports.%C.Ok.cpp_overload_set.value [concrete = %C.Ok.cpp_overload_set.value]
// CHECK:STDOUT:       %bound_method: <bound method> = bound_method %.0b8, %Ok.ref
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ptr.bb2: type = ptr_type bool [concrete]
// CHECK:STDOUT:   %Ok__carbon_thunk.type: type = fn_type @Ok__carbon_thunk [concrete]
// CHECK:STDOUT:   %Ok__carbon_thunk: %Ok__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.d08: init bool = splice_block %.309 {
// CHECK:STDOUT:       %.eed: ref bool = temporary_storage
// CHECK:STDOUT:       %addr.478: %ptr.bb2 = addr_of %.eed
// CHECK:STDOUT:       %Ok__carbon_thunk.call: init %empty_tuple.type = call imports.%Ok__carbon_thunk.decl(%.0b8, %addr.478)
// CHECK:STDOUT:       %.309: init bool to %.eed = mark_in_place_init %Ok__carbon_thunk.call
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.5: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.d11: init bool = splice_block %.d08 {}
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
// CHECK:STDOUT:     %.f963f7.1: init %empty_tuple.type = splice_block %SelfDestruct.call.910373.2 {
// CHECK:STDOUT:       %Destroy.facet.4e04ce.4: %Destroy.type = facet_value %C, (%DestroyImpl.impl_witness.eb3, %custom_witness.fe1) [concrete = %Destroy.facet.4e04ce.1]
// CHECK:STDOUT:       %.ccb9cc.3: %Destroy.type = converted %C, %Destroy.facet.4e04ce.4 [concrete = %Destroy.facet.4e04ce.1]
// CHECK:STDOUT:       %Destroy.facet.4e04ce.5: %Destroy.type = facet_value %C, (%DestroyImpl.impl_witness.eb3, %custom_witness.fe1) [concrete = %Destroy.facet.4e04ce.1]
// CHECK:STDOUT:       %.ccb9cc.4: %Destroy.type = converted %C, %Destroy.facet.4e04ce.5 [concrete = %Destroy.facet.4e04ce.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call.910373.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.c6046d.3(%.d6b)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.7: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.8: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.f963f7.2: init %empty_tuple.type = splice_block %SelfDestruct.call.910373.1 {
// CHECK:STDOUT:       %Destroy.facet.4e04ce.2: %Destroy.type = facet_value %C, (%DestroyImpl.impl_witness.eb3, %custom_witness.fe1) [concrete = %Destroy.facet.4e04ce.1]
// CHECK:STDOUT:       %.ccb9cc.1: %Destroy.type = converted %C, %Destroy.facet.4e04ce.2 [concrete = %Destroy.facet.4e04ce.1]
// CHECK:STDOUT:       %Destroy.facet.4e04ce.3: %Destroy.type = facet_value %C, (%DestroyImpl.impl_witness.eb3, %custom_witness.fe1) [concrete = %Destroy.facet.4e04ce.1]
// CHECK:STDOUT:       %.ccb9cc.2: %Destroy.type = converted %C, %Destroy.facet.4e04ce.3 [concrete = %Destroy.facet.4e04ce.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call.910373.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.c6046d.2(%.d6b)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.9c3: %bool.as.Copy.impl.Op.type = import_ref Core//prelude/copy, loc{{\d+_\d+}}, loaded [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %Copy.impl_witness_table.bda = impl_witness_table (%Core.import_ref.9c3), @bool.as.Copy.impl [concrete]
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
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Template(%T.loc14_23.2: type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %x.patt.loc16_8.2: @Template.%pattern_type (%pattern_type.51d) = value_binding_pattern x [template = %x.patt.loc16_8.2 (constants.%x.patt.b41)]
// CHECK:STDOUT:   %.loc16_15.3: <instruction> = access_member_action %T.ref.loc16_14, Make [template]
// CHECK:STDOUT:   %.loc16_15.4: type = type_of_inst %.loc16_15.3 [template = %.loc16_15.4 (constants.%.695)]
// CHECK:STDOUT:   %.loc16_15.5: @Template.%.loc16_15.4 (%.695) = splice_inst %.loc16_15.3 [template = %.loc16_15.5 (constants.%.e6b)]
// CHECK:STDOUT:   %.loc16_21.5: <instruction> = call_action (%.loc16_15.2), false [template]
// CHECK:STDOUT:   %.loc16_21.6: type = type_of_inst %.loc16_21.5 [template = %.loc16_21.6 (constants.%.5e1)]
// CHECK:STDOUT:   %.loc16_21.7: @Template.%.loc16_21.6 (%.5e1) = splice_inst %.loc16_21.5 [template = %.loc16_21.7 (constants.%.03f)]
// CHECK:STDOUT:   %.loc16_21.8: <instruction> = convert_to_value_action %.loc16_21.2, %T.loc14_23.1 [template]
// CHECK:STDOUT:   %.loc16_21.9: @Template.%T.loc14_23.1 (%T.67db0b.1) = splice_inst %.loc16_21.8 [template = %.loc16_21.9 (constants.%.ce5)]
// CHECK:STDOUT:   %.loc18_13.3: <instruction> = access_member_action %x.ref, Ok [template]
// CHECK:STDOUT:   %.loc18_13.4: type = type_of_inst %.loc18_13.3 [template = %.loc18_13.4 (constants.%.3a2)]
// CHECK:STDOUT:   %.loc18_13.5: @Template.%.loc18_13.4 (%.3a2) = splice_inst %.loc18_13.3 [template = %.loc18_13.5 (constants.%.662)]
// CHECK:STDOUT:   %.loc18_17.3: <instruction> = call_action (%.loc18_13.2), false [template]
// CHECK:STDOUT:   %.loc18_17.4: type = type_of_inst %.loc18_17.3 [template = %.loc18_17.4 (constants.%.b33)]
// CHECK:STDOUT:   %.loc18_17.5: @Template.%.loc18_17.4 (%.b33) = splice_inst %.loc18_17.3 [template = %.loc18_17.5 (constants.%.124)]
// CHECK:STDOUT:   %.loc18_18.3: <instruction> = convert_action %.loc18_17.2, bool, element10 [template]
// CHECK:STDOUT:   %.loc18_18.4: bool = splice_inst %.loc18_18.3 [template = %.loc18_18.4 (constants.%.ac3)]
// CHECK:STDOUT:   %.loc18_18.5: <instruction> = destroy_temporaries_action (%.loc18_18.3, %.loc18_17.3, %.loc18_13.3, %.loc16_21.8, %.loc16_21.5, %.loc16_15.3), invalid [template]
// CHECK:STDOUT:   %.loc18_18.6: %empty_tuple.type = splice_inst %.loc18_18.5 [template = %.loc18_18.6 (constants.%.9a6)]
// CHECK:STDOUT:   %.loc18_18.7: <instruction> = destroy_temporaries_action (%.loc18_18.3, %.loc18_17.3, %.loc18_13.3), invalid [template]
// CHECK:STDOUT:   %.loc18_18.8: %empty_tuple.type = splice_inst %.loc18_18.7 [template = %.loc18_18.8 (constants.%.dca)]
// CHECK:STDOUT:   %.loc16_21.10: <instruction> = destroy_temporaries_action (%.loc16_21.8, %.loc16_21.5, %.loc16_15.3), invalid [template]
// CHECK:STDOUT:   %.loc16_21.11: %empty_tuple.type = splice_inst %.loc16_21.10 [template = %.loc16_21.11 (constants.%.1a1)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: ref @Template.%T.loc14_23.1 (%T.67db0b.1), %b.param: bool) -> out %return.param: bool {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %T.ref.loc16_14: type = name_ref T, %T.loc14_23.2 [template = %T.loc14_23.1 (constants.%T.67db0b.1)]
// CHECK:STDOUT:     %.loc16_15.1: type = type_of_inst %.loc16_15.3 [template = %.loc16_15.4 (constants.%.695)]
// CHECK:STDOUT:     %.loc16_15.2: @Template.%.loc16_15.4 (%.695) = splice_inst %.loc16_15.3 [template = %.loc16_15.5 (constants.%.e6b)]
// CHECK:STDOUT:     %.loc16_21.1: type = type_of_inst %.loc16_21.5 [template = %.loc16_21.6 (constants.%.5e1)]
// CHECK:STDOUT:     %.loc16_21.2: @Template.%.loc16_21.6 (%.5e1) = splice_inst %.loc16_21.5 [template = %.loc16_21.7 (constants.%.03f)]
// CHECK:STDOUT:     %.loc16_21.3: @Template.%T.loc14_23.1 (%T.67db0b.1) = splice_inst %.loc16_21.8 [template = %.loc16_21.9 (constants.%.ce5)]
// CHECK:STDOUT:     %T.ref.loc16_10: type = name_ref T, %T.loc14_23.2 [template = %T.loc14_23.1 (constants.%T.67db0b.1)]
// CHECK:STDOUT:     %x: @Template.%T.loc14_23.1 (%T.67db0b.1) = wrapper_binding x, %.loc16_21.3
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %x.patt.loc16_8.1: @Template.%pattern_type (%pattern_type.51d) = value_binding_pattern x [template = %x.patt.loc16_8.2 (constants.%x.patt.b41)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b.ref: bool = name_ref b, %b
// CHECK:STDOUT:     if %b.ref br !if.then else br !if.else
// CHECK:STDOUT:
// CHECK:STDOUT:   !if.then:
// CHECK:STDOUT:     %x.ref: @Template.%T.loc14_23.1 (%T.67db0b.1) = name_ref x, %x
// CHECK:STDOUT:     %.loc18_13.1: type = type_of_inst %.loc18_13.3 [template = %.loc18_13.4 (constants.%.3a2)]
// CHECK:STDOUT:     %.loc18_13.2: @Template.%.loc18_13.4 (%.3a2) = splice_inst %.loc18_13.3 [template = %.loc18_13.5 (constants.%.662)]
// CHECK:STDOUT:     %.loc18_17.1: type = type_of_inst %.loc18_17.3 [template = %.loc18_17.4 (constants.%.b33)]
// CHECK:STDOUT:     %.loc18_17.2: @Template.%.loc18_17.4 (%.b33) = splice_inst %.loc18_17.3 [template = %.loc18_17.5 (constants.%.124)]
// CHECK:STDOUT:     %.loc18_18.1: bool = splice_inst %.loc18_18.3 [template = %.loc18_18.4 (constants.%.ac3)]
// CHECK:STDOUT:     %.loc18_18.2: %empty_tuple.type = splice_inst %.loc18_18.5 [template = %.loc18_18.6 (constants.%.9a6)]
// CHECK:STDOUT:     return %.loc18_18.1
// CHECK:STDOUT:
// CHECK:STDOUT:   !if.else:
// CHECK:STDOUT:     %false: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:     %impl.elem0: %.68a = impl_witness_access constants.%Copy.impl_witness.5e1, element0 [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:     %bound_method: <bound method> = bound_method %false, %impl.elem0 [concrete = constants.%bool.as.Copy.impl.Op.bound]
// CHECK:STDOUT:     %bool.as.Copy.impl.Op.call: init bool = call %bound_method(%false) [concrete = constants.%false]
// CHECK:STDOUT:     %.loc16_21.4: %empty_tuple.type = splice_inst %.loc16_21.10 [template = %.loc16_21.11 (constants.%.1a1)]
// CHECK:STDOUT:     return %bool.as.Copy.impl.Op.call
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Template(constants.%T.67db0b.1) {
// CHECK:STDOUT:   %T.patt.loc14_23.2 => constants.%T.patt.3a0592.1
// CHECK:STDOUT:   %T.loc14_23.1 => constants.%T.67db0b.1
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.51d
// CHECK:STDOUT:   %a.param_patt.loc14_43.2 => constants.%a.param_patt.c99
// CHECK:STDOUT:   %a.patt.loc14_43.2 => constants.%a.patt.989
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Template(constants.%C) {
// CHECK:STDOUT:   %T.patt.loc14_23.2 => constants.%T.patt.3a0592.1
// CHECK:STDOUT:   %T.loc14_23.1 => constants.%C
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.bbc
// CHECK:STDOUT:   %a.param_patt.loc14_43.2 => constants.%a.param_patt.500
// CHECK:STDOUT:   %a.patt.loc14_43.2 => constants.%a.patt.80b
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type
// CHECK:STDOUT:   %x.patt.loc16_8.2 => constants.%x.patt.809
// CHECK:STDOUT:   %.loc16_15.3 => constants.%inst.name_ref
// CHECK:STDOUT:   %.loc16_15.4 => constants.%C.Make.cpp_overload_set.type
// CHECK:STDOUT:   %.loc16_15.5 => constants.%C.Make.cpp_overload_set.value
// CHECK:STDOUT:   %.loc16_21.5 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc16_21.6 => constants.%C
// CHECK:STDOUT:   %.loc16_21.7 => <not constant>
// CHECK:STDOUT:   %.loc16_21.8 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc16_21.9 => <not constant>
// CHECK:STDOUT:   %.loc18_13.3 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc18_13.4 => <bound method>
// CHECK:STDOUT:   %.loc18_13.5 => <not constant>
// CHECK:STDOUT:   %.loc18_17.3 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc18_17.4 => bool
// CHECK:STDOUT:   %.loc18_17.5 => <not constant>
// CHECK:STDOUT:   %.loc18_18.3 => constants.%inst.splice_block.426619.5
// CHECK:STDOUT:   %.loc18_18.4 => <not constant>
// CHECK:STDOUT:   %.loc18_18.5 => constants.%inst.splice_block.426619.6
// CHECK:STDOUT:   %.loc18_18.6 => <not constant>
// CHECK:STDOUT:   %.loc18_18.7 => constants.%inst.splice_block.426619.7
// CHECK:STDOUT:   %.loc18_18.8 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc16_21.10 => constants.%inst.splice_block.426619.8
// CHECK:STDOUT:   %.loc16_21.11 => <not constant>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- and_operand.carbon = $and_operand
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %pattern_type.9a587c.1: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.3a0592.1: %pattern_type.9a587c.1 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.67db0b.1: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.51d: type = pattern_type %T.67db0b.1 [template]
// CHECK:STDOUT:   %a.param_patt.c99: %pattern_type.51d = ref_param_pattern [template]
// CHECK:STDOUT:   %a.patt.989: %pattern_type.51d = wrapper_binding_pattern a, %a.param_patt.c99 [template]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %false: bool = bool_literal false [concrete]
// CHECK:STDOUT:   %.695: type = type_of_inst @Template.%.loc16_17.3 [template]
// CHECK:STDOUT:   %.e6b: %.695 = splice_inst @Template.%.loc16_17.3 [template]
// CHECK:STDOUT:   %.5e1: type = type_of_inst @Template.%.loc16_23.3 [template]
// CHECK:STDOUT:   %.03f: %.5e1 = splice_inst @Template.%.loc16_23.3 [template]
// CHECK:STDOUT:   %.3a2: type = type_of_inst @Template.%.loc16_24.3 [template]
// CHECK:STDOUT:   %.662: %.3a2 = splice_inst @Template.%.loc16_24.3 [template]
// CHECK:STDOUT:   %.b33: type = type_of_inst @Template.%.loc16_28.3 [template]
// CHECK:STDOUT:   %.124: %.b33 = splice_inst @Template.%.loc16_28.3 [template]
// CHECK:STDOUT:   %.498: bool = splice_inst @Template.%.loc16_12.4 [template]
// CHECK:STDOUT:   %.fad: %empty_tuple.type = splice_inst @Template.%.loc16_12.6 [template]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.5e1: <witness> = impl_witness imports.%Copy.impl_witness_table.bda [concrete]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value bool, (%Copy.impl_witness.5e1) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.c98: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [concrete]
// CHECK:STDOUT:   %.68a: type = fn_type_with_self_type %Copy.WithSelf.Op.type.c98, %Copy.facet [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.type: type = fn_type @bool.as.Copy.impl.Op [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op: %bool.as.Copy.impl.Op.type = struct_value () [concrete]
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
// CHECK:STDOUT:     %.817: <bound method> = splice_block %bound_method {
// CHECK:STDOUT:       %.d6b: ref %C = temporary %.126, %.f75
// CHECK:STDOUT:       %Ok.ref: %C.Ok.cpp_overload_set.type = name_ref Ok, imports.%C.Ok.cpp_overload_set.value [concrete = %C.Ok.cpp_overload_set.value]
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
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.687: type = fn_type @SubobjectDestroy.WithSelf.Op.loc16 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f: %SubobjectDestroy.WithSelf.Op.type.687 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.a87: %SubobjectDestroy.type = facet_value bool, (%custom_witness.b80) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.778: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.a87) [concrete]
// CHECK:STDOUT:   %Destroy.facet.e688ce.1: %Destroy.type = facet_value bool, (%DestroyImpl.impl_witness.778, %custom_witness.b80) [concrete]
// CHECK:STDOUT:   %C.cpp_destructor.type: type = fn_type @C.cpp_destructor [concrete]
// CHECK:STDOUT:   %C.cpp_destructor: %C.cpp_destructor.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.fe1: <witness> = custom_witness (%C.cpp_destructor), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.e40: %SubobjectDestroy.type = facet_value %C, (%custom_witness.fe1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.eb3: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.e40) [concrete]
// CHECK:STDOUT:   %Destroy.facet.4e04ce.1: %Destroy.type = facet_value %C, (%DestroyImpl.impl_witness.eb3, %custom_witness.fe1) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.5: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.2aa: init %empty_tuple.type = splice_block %SelfDestruct.call.910 {
// CHECK:STDOUT:       %Destroy.facet.e688ce.2: %Destroy.type = facet_value bool, (%DestroyImpl.impl_witness.778, %custom_witness.b80) [concrete = %Destroy.facet.e688ce.1]
// CHECK:STDOUT:       %.6e353b.1: %Destroy.type = converted bool, %Destroy.facet.e688ce.2 [concrete = %Destroy.facet.e688ce.1]
// CHECK:STDOUT:       %Destroy.facet.e688ce.3: %Destroy.type = facet_value bool, (%DestroyImpl.impl_witness.778, %custom_witness.b80) [concrete = %Destroy.facet.e688ce.1]
// CHECK:STDOUT:       %.6e353b.2: %Destroy.type = converted bool, %Destroy.facet.e688ce.3 [concrete = %Destroy.facet.e688ce.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call.28a: init %empty_tuple.type = call %SelfDestruct.specific_fn.68f590.2(%.c1e)
// CHECK:STDOUT:       %Destroy.facet.4e04ce.2: %Destroy.type = facet_value %C, (%DestroyImpl.impl_witness.eb3, %custom_witness.fe1) [concrete = %Destroy.facet.4e04ce.1]
// CHECK:STDOUT:       %.ccb9cc.1: %Destroy.type = converted %C, %Destroy.facet.4e04ce.2 [concrete = %Destroy.facet.4e04ce.1]
// CHECK:STDOUT:       %Destroy.facet.4e04ce.3: %Destroy.type = facet_value %C, (%DestroyImpl.impl_witness.eb3, %custom_witness.fe1) [concrete = %Destroy.facet.4e04ce.1]
// CHECK:STDOUT:       %.ccb9cc.2: %Destroy.type = converted %C, %Destroy.facet.4e04ce.3 [concrete = %Destroy.facet.4e04ce.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call.910: init %empty_tuple.type = call %SelfDestruct.specific_fn.c6046d.2(%.d6b)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.9c3: %bool.as.Copy.impl.Op.type = import_ref Core//prelude/copy, loc{{\d+_\d+}}, loaded [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %Copy.impl_witness_table.bda = impl_witness_table (%Core.import_ref.9c3), @bool.as.Copy.impl [concrete]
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
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Template(%T.loc14_23.2: type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %.loc16_17.3: <instruction> = access_member_action %T.ref.loc16, Make [template]
// CHECK:STDOUT:   %.loc16_17.4: type = type_of_inst %.loc16_17.3 [template = %.loc16_17.4 (constants.%.695)]
// CHECK:STDOUT:   %.loc16_17.5: @Template.%.loc16_17.4 (%.695) = splice_inst %.loc16_17.3 [template = %.loc16_17.5 (constants.%.e6b)]
// CHECK:STDOUT:   %.loc16_23.3: <instruction> = call_action (%.loc16_17.2), false [template]
// CHECK:STDOUT:   %.loc16_23.4: type = type_of_inst %.loc16_23.3 [template = %.loc16_23.4 (constants.%.5e1)]
// CHECK:STDOUT:   %.loc16_23.5: @Template.%.loc16_23.4 (%.5e1) = splice_inst %.loc16_23.3 [template = %.loc16_23.5 (constants.%.03f)]
// CHECK:STDOUT:   %.loc16_24.3: <instruction> = access_member_action %.loc16_23.2, Ok [template]
// CHECK:STDOUT:   %.loc16_24.4: type = type_of_inst %.loc16_24.3 [template = %.loc16_24.4 (constants.%.3a2)]
// CHECK:STDOUT:   %.loc16_24.5: @Template.%.loc16_24.4 (%.3a2) = splice_inst %.loc16_24.3 [template = %.loc16_24.5 (constants.%.662)]
// CHECK:STDOUT:   %.loc16_28.3: <instruction> = call_action (%.loc16_24.2), false [template]
// CHECK:STDOUT:   %.loc16_28.4: type = type_of_inst %.loc16_28.3 [template = %.loc16_28.4 (constants.%.b33)]
// CHECK:STDOUT:   %.loc16_28.5: @Template.%.loc16_28.4 (%.b33) = splice_inst %.loc16_28.3 [template = %.loc16_28.5 (constants.%.124)]
// CHECK:STDOUT:   %.loc16_12.4: <instruction> = convert_to_value_action %.loc16_28.2, bool [template]
// CHECK:STDOUT:   %.loc16_12.5: bool = splice_inst %.loc16_12.4 [template = %.loc16_12.5 (constants.%.498)]
// CHECK:STDOUT:   %.loc16_12.6: <instruction> = destroy_temporaries_action (%.loc16_12.4, %.loc16_28.3, %.loc16_24.3, %.loc16_23.3, %.loc16_17.3), invalid [template]
// CHECK:STDOUT:   %.loc16_12.7: %empty_tuple.type = splice_inst %.loc16_12.6 [template = %.loc16_12.7 (constants.%.fad)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: ref @Template.%T.loc14_23.1 (%T.67db0b.1), %b.param: bool) -> out %return.param: bool {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %b.ref: bool = name_ref b, %b
// CHECK:STDOUT:     %false: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:     if %b.ref br !and.rhs else br !and.result(%false)
// CHECK:STDOUT:
// CHECK:STDOUT:   !and.rhs:
// CHECK:STDOUT:     %T.ref.loc16: type = name_ref T, %T.loc14_23.2 [template = %T.loc14_23.1 (constants.%T.67db0b.1)]
// CHECK:STDOUT:     %.loc16_17.1: type = type_of_inst %.loc16_17.3 [template = %.loc16_17.4 (constants.%.695)]
// CHECK:STDOUT:     %.loc16_17.2: @Template.%.loc16_17.4 (%.695) = splice_inst %.loc16_17.3 [template = %.loc16_17.5 (constants.%.e6b)]
// CHECK:STDOUT:     %.loc16_23.1: type = type_of_inst %.loc16_23.3 [template = %.loc16_23.4 (constants.%.5e1)]
// CHECK:STDOUT:     %.loc16_23.2: @Template.%.loc16_23.4 (%.5e1) = splice_inst %.loc16_23.3 [template = %.loc16_23.5 (constants.%.03f)]
// CHECK:STDOUT:     %.loc16_24.1: type = type_of_inst %.loc16_24.3 [template = %.loc16_24.4 (constants.%.3a2)]
// CHECK:STDOUT:     %.loc16_24.2: @Template.%.loc16_24.4 (%.3a2) = splice_inst %.loc16_24.3 [template = %.loc16_24.5 (constants.%.662)]
// CHECK:STDOUT:     %.loc16_28.1: type = type_of_inst %.loc16_28.3 [template = %.loc16_28.4 (constants.%.b33)]
// CHECK:STDOUT:     %.loc16_28.2: @Template.%.loc16_28.4 (%.b33) = splice_inst %.loc16_28.3 [template = %.loc16_28.5 (constants.%.124)]
// CHECK:STDOUT:     %.loc16_12.1: bool = splice_inst %.loc16_12.4 [template = %.loc16_12.5 (constants.%.498)]
// CHECK:STDOUT:     %.loc16_12.2: %empty_tuple.type = splice_inst %.loc16_12.6 [template = %.loc16_12.7 (constants.%.fad)]
// CHECK:STDOUT:     br !and.result(%.loc16_12.1)
// CHECK:STDOUT:
// CHECK:STDOUT:   !and.result:
// CHECK:STDOUT:     %.loc16_12.3: bool = block_arg !and.result
// CHECK:STDOUT:     %impl.elem0: %.68a = impl_witness_access constants.%Copy.impl_witness.5e1, element0 [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:     %bound_method: <bound method> = bound_method %.loc16_12.3, %impl.elem0
// CHECK:STDOUT:     %bool.as.Copy.impl.Op.call: init bool = call %bound_method(%.loc16_12.3)
// CHECK:STDOUT:     return %bool.as.Copy.impl.Op.call
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16(%self.param: ref bool) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Template(constants.%T.67db0b.1) {
// CHECK:STDOUT:   %T.patt.loc14_23.2 => constants.%T.patt.3a0592.1
// CHECK:STDOUT:   %T.loc14_23.1 => constants.%T.67db0b.1
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.51d
// CHECK:STDOUT:   %a.param_patt.loc14_43.2 => constants.%a.param_patt.c99
// CHECK:STDOUT:   %a.patt.loc14_43.2 => constants.%a.patt.989
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Template(constants.%C) {
// CHECK:STDOUT:   %T.patt.loc14_23.2 => constants.%T.patt.3a0592.1
// CHECK:STDOUT:   %T.loc14_23.1 => constants.%C
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.bbc
// CHECK:STDOUT:   %a.param_patt.loc14_43.2 => constants.%a.param_patt.500
// CHECK:STDOUT:   %a.patt.loc14_43.2 => constants.%a.patt.80b
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.d47
// CHECK:STDOUT:   %.loc16_17.3 => constants.%inst.name_ref
// CHECK:STDOUT:   %.loc16_17.4 => constants.%C.Make.cpp_overload_set.type
// CHECK:STDOUT:   %.loc16_17.5 => constants.%C.Make.cpp_overload_set.value
// CHECK:STDOUT:   %.loc16_23.3 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc16_23.4 => constants.%C
// CHECK:STDOUT:   %.loc16_23.5 => <not constant>
// CHECK:STDOUT:   %.loc16_24.3 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc16_24.4 => <bound method>
// CHECK:STDOUT:   %.loc16_24.5 => <not constant>
// CHECK:STDOUT:   %.loc16_28.3 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc16_28.4 => bool
// CHECK:STDOUT:   %.loc16_28.5 => <not constant>
// CHECK:STDOUT:   %.loc16_12.4 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc16_12.5 => <not constant>
// CHECK:STDOUT:   %.loc16_12.6 => constants.%inst.splice_block.426619.5
// CHECK:STDOUT:   %.loc16_12.7 => <not constant>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- if_expr_operand.carbon = $if_expr_operand
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %pattern_type.9a587c.1: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.3a0592.1: %pattern_type.9a587c.1 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.67db0b.1: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.51d1c4.1: type = pattern_type %T.67db0b.1 [template]
// CHECK:STDOUT:   %a.param_patt.c99: %pattern_type.51d1c4.1 = ref_param_pattern [template]
// CHECK:STDOUT:   %a.patt.989: %pattern_type.51d1c4.1 = wrapper_binding_pattern a, %a.param_patt.c99 [template]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %.695: type = type_of_inst @Template.%.loc16_21.3 [template]
// CHECK:STDOUT:   %.e6b: %.695 = splice_inst @Template.%.loc16_21.3 [template]
// CHECK:STDOUT:   %.5e1: type = type_of_inst @Template.%.loc16_27.3 [template]
// CHECK:STDOUT:   %.03f: %.5e1 = splice_inst @Template.%.loc16_27.3 [template]
// CHECK:STDOUT:   %.1c3: type = type_of_inst @Template.%.loc16_28.3 [template]
// CHECK:STDOUT:   %.3a7: %.1c3 = splice_inst @Template.%.loc16_28.3 [template]
// CHECK:STDOUT:   %.c54: type = type_of_inst @Template.%.loc16_33.4 [template]
// CHECK:STDOUT:   %.424: %.c54 = splice_inst @Template.%.loc16_33.4 [template]
// CHECK:STDOUT:   %require_complete.804: <witness> = require_complete_type %.c54 [template]
// CHECK:STDOUT:   %.78d903.1: %.c54 = splice_inst @Template.%.loc16_33.7 [template]
// CHECK:STDOUT:   %.b22: %empty_tuple.type = splice_inst @Template.%.loc16_15.2 [template]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %.78d903.2: %.c54 = splice_inst @Template.%.loc16_35.3 [template]
// CHECK:STDOUT:   %.aaa: %empty_tuple.type = splice_inst @Template.%.loc16_35.5 [template]
// CHECK:STDOUT:   %.25d: %i32 = splice_inst @Template.%.loc16_41.3 [template]
// CHECK:STDOUT:   %.895: %empty_tuple.type = splice_inst @Template.%.loc16_41.5 [template]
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
// CHECK:STDOUT:     %.6dd: <bound method> = splice_block %bound_method.1da {
// CHECK:STDOUT:       %.d6b: ref %C = temporary %.126, %.f75
// CHECK:STDOUT:       %Get.ref: %C.Get.cpp_overload_set.type = name_ref Get, imports.%C.Get.cpp_overload_set.value [concrete = %C.Get.cpp_overload_set.value]
// CHECK:STDOUT:       %bound_method.1da: <bound method> = bound_method %.d6b, %Get.ref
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
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.f96: init %empty_tuple.type = splice_block %SelfDestruct.call {
// CHECK:STDOUT:       %Destroy.facet.4e04ce.2: %Destroy.type = facet_value %C, (%DestroyImpl.impl_witness.eb3, %custom_witness.fe1) [concrete = %Destroy.facet.4e04ce.1]
// CHECK:STDOUT:       %.ccb9cc.1: %Destroy.type = converted %C, %Destroy.facet.4e04ce.2 [concrete = %Destroy.facet.4e04ce.1]
// CHECK:STDOUT:       %Destroy.facet.4e04ce.3: %Destroy.type = facet_value %C, (%DestroyImpl.impl_witness.eb3, %custom_witness.fe1) [concrete = %Destroy.facet.4e04ce.1]
// CHECK:STDOUT:       %.ccb9cc.2: %Destroy.type = converted %C, %Destroy.facet.4e04ce.3 [concrete = %Destroy.facet.4e04ce.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn.c6046d.2(%.d6b)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ImplicitAs.type.6b0: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.d73: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.6b0 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.d73) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.58f: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.33a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.58f, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.036: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.5: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.838: %i32 = splice_block %.09c [concrete = %int_0.753] {
// CHECK:STDOUT:       %impl.elem0.5f5: %.33a = impl_witness_access %ImplicitAs.impl_witness.d73, element0 [concrete = %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:       %bound_method.858: <bound method> = bound_method %int_0.5c6, %impl.elem0.5f5 [concrete = %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:       %specific_fn.54a: <specific function> = specific_function %impl.elem0.5f5, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete = %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:       %bound_method.095: <bound method> = bound_method %int_0.5c6, %specific_fn.54a [concrete = %bound_method.036]
// CHECK:STDOUT:       %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i32 = call %bound_method.095(%int_0.5c6) [concrete = %int_0.753]
// CHECK:STDOUT:       %.09c: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = %int_0.753]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.6: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.1: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.a1d: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.3c1: %Int.as.Copy.impl.Op.type.a1d = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.8af: <witness> = impl_witness imports.%Copy.impl_witness_table.f44, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.95d: %Copy.type = facet_value %i32, (%Copy.impl_witness.8af) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.f76: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.95d) [concrete]
// CHECK:STDOUT:   %.2b9: type = fn_type_with_self_type %Copy.WithSelf.Op.type.f76, %Copy.facet.95d [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.648: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.cae: %Int.as.Copy.impl.Op.type.648 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.cae, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.7: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.7c0: init %i32 = splice_block %Int.as.Copy.impl.Op.call {
// CHECK:STDOUT:       %.450: %i32 = specific_inst @Template.%.loc16_10, @Template(%C)
// CHECK:STDOUT:       %impl.elem0.5a8: %.2b9 = impl_witness_access %Copy.impl_witness.8af, element0 [concrete = %Int.as.Copy.impl.Op.cae]
// CHECK:STDOUT:       %bound_method.158: <bound method> = bound_method %.450, %impl.elem0.5a8
// CHECK:STDOUT:       %specific_fn.61e: <specific function> = specific_function %impl.elem0.5a8, @Int.as.Copy.impl.Op(%int_32) [concrete = %Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:       %bound_method.e32: <bound method> = bound_method %.450, %specific_fn.61e
// CHECK:STDOUT:       %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.e32(%.450)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.8: <instruction> = inst_value [concrete] {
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
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
// CHECK:STDOUT:   %Core.import_ref.72f: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.a1d) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.3c1)]
// CHECK:STDOUT:   %Copy.impl_witness_table.f44 = impl_witness_table (%Core.import_ref.72f), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Template(%T.loc14_23.2: type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %.loc16_21.3: <instruction> = access_member_action %T.ref.loc16, Make [template]
// CHECK:STDOUT:   %.loc16_21.4: type = type_of_inst %.loc16_21.3 [template = %.loc16_21.4 (constants.%.695)]
// CHECK:STDOUT:   %.loc16_21.5: @Template.%.loc16_21.4 (%.695) = splice_inst %.loc16_21.3 [template = %.loc16_21.5 (constants.%.e6b)]
// CHECK:STDOUT:   %.loc16_27.3: <instruction> = call_action (%.loc16_21.2), false [template]
// CHECK:STDOUT:   %.loc16_27.4: type = type_of_inst %.loc16_27.3 [template = %.loc16_27.4 (constants.%.5e1)]
// CHECK:STDOUT:   %.loc16_27.5: @Template.%.loc16_27.4 (%.5e1) = splice_inst %.loc16_27.3 [template = %.loc16_27.5 (constants.%.03f)]
// CHECK:STDOUT:   %.loc16_28.3: <instruction> = access_member_action %.loc16_27.2, Get [template]
// CHECK:STDOUT:   %.loc16_28.4: type = type_of_inst %.loc16_28.3 [template = %.loc16_28.4 (constants.%.1c3)]
// CHECK:STDOUT:   %.loc16_28.5: @Template.%.loc16_28.4 (%.1c3) = splice_inst %.loc16_28.3 [template = %.loc16_28.5 (constants.%.3a7)]
// CHECK:STDOUT:   %.loc16_33.4: <instruction> = call_action (%.loc16_28.2), false [template]
// CHECK:STDOUT:   %.loc16_33.5: type = type_of_inst %.loc16_33.4 [template = %.loc16_33.5 (constants.%.c54)]
// CHECK:STDOUT:   %.loc16_33.6: @Template.%.loc16_33.5 (%.c54) = splice_inst %.loc16_33.4 [template = %.loc16_33.6 (constants.%.424)]
// CHECK:STDOUT:   %require_complete.loc16: <witness> = require_complete_type %.loc16_33.5 [template = %require_complete.loc16 (constants.%require_complete.804)]
// CHECK:STDOUT:   %.loc16_33.7: <instruction> = convert_to_value_action %.loc16_33.2, %.loc16_33.5 [template]
// CHECK:STDOUT:   %.loc16_33.8: @Template.%.loc16_33.5 (%.c54) = splice_inst %.loc16_33.7 [template = %.loc16_33.8 (constants.%.78d903.1)]
// CHECK:STDOUT:   %.loc16_15.2: <instruction> = destroy_temporaries_action (%.loc16_33.7, %.loc16_33.4, %.loc16_28.3, %.loc16_27.3, %.loc16_21.3), %.loc16_33.5 [template]
// CHECK:STDOUT:   %.loc16_15.3: %empty_tuple.type = splice_inst %.loc16_15.2 [template = %.loc16_15.3 (constants.%.b22)]
// CHECK:STDOUT:   %.loc16_35.3: <instruction> = convert_to_value_action %int_0, %.loc16_33.5 [template]
// CHECK:STDOUT:   %.loc16_35.4: @Template.%.loc16_33.5 (%.c54) = splice_inst %.loc16_35.3 [template = %.loc16_35.4 (constants.%.78d903.2)]
// CHECK:STDOUT:   %.loc16_35.5: <instruction> = destroy_temporaries_action (%.loc16_35.3), %.loc16_33.5 [template]
// CHECK:STDOUT:   %.loc16_35.6: %empty_tuple.type = splice_inst %.loc16_35.5 [template = %.loc16_35.6 (constants.%.aaa)]
// CHECK:STDOUT:   %.loc16_41.3: <instruction> = convert_action %.loc16_10, constants.%i32, element10 [template]
// CHECK:STDOUT:   %.loc16_41.4: %i32 = splice_inst %.loc16_41.3 [template = %.loc16_41.4 (constants.%.25d)]
// CHECK:STDOUT:   %.loc16_41.5: <instruction> = destroy_temporaries_action (%.loc16_41.3), invalid [template]
// CHECK:STDOUT:   %.loc16_41.6: %empty_tuple.type = splice_inst %.loc16_41.5 [template = %.loc16_41.6 (constants.%.895)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: ref @Template.%T.loc14_23.1 (%T.67db0b.1), %b.param: bool) -> out %return.param: %i32 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %b.ref: bool = name_ref b, %b
// CHECK:STDOUT:     if %b.ref br !if.expr.then else br !if.expr.else
// CHECK:STDOUT:
// CHECK:STDOUT:   !if.expr.then:
// CHECK:STDOUT:     %T.ref.loc16: type = name_ref T, %T.loc14_23.2 [template = %T.loc14_23.1 (constants.%T.67db0b.1)]
// CHECK:STDOUT:     %.loc16_21.1: type = type_of_inst %.loc16_21.3 [template = %.loc16_21.4 (constants.%.695)]
// CHECK:STDOUT:     %.loc16_21.2: @Template.%.loc16_21.4 (%.695) = splice_inst %.loc16_21.3 [template = %.loc16_21.5 (constants.%.e6b)]
// CHECK:STDOUT:     %.loc16_27.1: type = type_of_inst %.loc16_27.3 [template = %.loc16_27.4 (constants.%.5e1)]
// CHECK:STDOUT:     %.loc16_27.2: @Template.%.loc16_27.4 (%.5e1) = splice_inst %.loc16_27.3 [template = %.loc16_27.5 (constants.%.03f)]
// CHECK:STDOUT:     %.loc16_28.1: type = type_of_inst %.loc16_28.3 [template = %.loc16_28.4 (constants.%.1c3)]
// CHECK:STDOUT:     %.loc16_28.2: @Template.%.loc16_28.4 (%.1c3) = splice_inst %.loc16_28.3 [template = %.loc16_28.5 (constants.%.3a7)]
// CHECK:STDOUT:     %.loc16_33.1: type = type_of_inst %.loc16_33.4 [template = %.loc16_33.5 (constants.%.c54)]
// CHECK:STDOUT:     %.loc16_33.2: @Template.%.loc16_33.5 (%.c54) = splice_inst %.loc16_33.4 [template = %.loc16_33.6 (constants.%.424)]
// CHECK:STDOUT:     %.loc16_33.3: @Template.%.loc16_33.5 (%.c54) = splice_inst %.loc16_33.7 [template = %.loc16_33.8 (constants.%.78d903.1)]
// CHECK:STDOUT:     %.loc16_15.1: %empty_tuple.type = splice_inst %.loc16_15.2 [template = %.loc16_15.3 (constants.%.b22)]
// CHECK:STDOUT:     br !if.expr.result(%.loc16_33.3)
// CHECK:STDOUT:
// CHECK:STDOUT:   !if.expr.else:
// CHECK:STDOUT:     %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:     %.loc16_35.1: @Template.%.loc16_33.5 (%.c54) = splice_inst %.loc16_35.3 [template = %.loc16_35.4 (constants.%.78d903.2)]
// CHECK:STDOUT:     %.loc16_35.2: %empty_tuple.type = splice_inst %.loc16_35.5 [template = %.loc16_35.6 (constants.%.aaa)]
// CHECK:STDOUT:     br !if.expr.result(%.loc16_35.1)
// CHECK:STDOUT:
// CHECK:STDOUT:   !if.expr.result:
// CHECK:STDOUT:     %.loc16_10: @Template.%.loc16_33.5 (%.c54) = block_arg !if.expr.result
// CHECK:STDOUT:     %.loc16_41.1: %i32 = splice_inst %.loc16_41.3 [template = %.loc16_41.4 (constants.%.25d)]
// CHECK:STDOUT:     %.loc16_41.2: %empty_tuple.type = splice_inst %.loc16_41.5 [template = %.loc16_41.6 (constants.%.895)]
// CHECK:STDOUT:     return %.loc16_41.1
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Template(constants.%T.67db0b.1) {
// CHECK:STDOUT:   %T.patt.loc14_23.2 => constants.%T.patt.3a0592.1
// CHECK:STDOUT:   %T.loc14_23.1 => constants.%T.67db0b.1
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.51d1c4.1
// CHECK:STDOUT:   %a.param_patt.loc14_43.2 => constants.%a.param_patt.c99
// CHECK:STDOUT:   %a.patt.loc14_43.2 => constants.%a.patt.989
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Template(constants.%C) {
// CHECK:STDOUT:   %T.patt.loc14_23.2 => constants.%T.patt.3a0592.1
// CHECK:STDOUT:   %T.loc14_23.1 => constants.%C
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.bbc
// CHECK:STDOUT:   %a.param_patt.loc14_43.2 => constants.%a.param_patt.500
// CHECK:STDOUT:   %a.patt.loc14_43.2 => constants.%a.patt.80b
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc14 => constants.%complete_type.d47
// CHECK:STDOUT:   %.loc16_21.3 => constants.%inst.name_ref
// CHECK:STDOUT:   %.loc16_21.4 => constants.%C.Make.cpp_overload_set.type
// CHECK:STDOUT:   %.loc16_21.5 => constants.%C.Make.cpp_overload_set.value
// CHECK:STDOUT:   %.loc16_27.3 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc16_27.4 => constants.%C
// CHECK:STDOUT:   %.loc16_27.5 => <not constant>
// CHECK:STDOUT:   %.loc16_28.3 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc16_28.4 => <bound method>
// CHECK:STDOUT:   %.loc16_28.5 => <not constant>
// CHECK:STDOUT:   %.loc16_33.4 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc16_33.5 => constants.%i32
// CHECK:STDOUT:   %.loc16_33.6 => <not constant>
// CHECK:STDOUT:   %require_complete.loc16 => constants.%complete_type.f8a
// CHECK:STDOUT:   %.loc16_33.7 => constants.%inst.value_of_initializer
// CHECK:STDOUT:   %.loc16_33.8 => <not constant>
// CHECK:STDOUT:   %.loc16_15.2 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc16_15.3 => <not constant>
// CHECK:STDOUT:   %.loc16_35.3 => constants.%inst.splice_block.426619.5
// CHECK:STDOUT:   %.loc16_35.4 => constants.%int_0.753
// CHECK:STDOUT:   %.loc16_35.5 => constants.%inst.splice_block.426619.6
// CHECK:STDOUT:   %.loc16_35.6 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc16_41.3 => constants.%inst.splice_block.426619.7
// CHECK:STDOUT:   %.loc16_41.4 => <not constant>
// CHECK:STDOUT:   %.loc16_41.5 => constants.%inst.splice_block.426619.8
// CHECK:STDOUT:   %.loc16_41.6 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- loop_with_break.carbon = $loop_with_break
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %pattern_type.9a587c.1: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.3a0592.1: %pattern_type.9a587c.1 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.51d: type = pattern_type %T.67d [template]
// CHECK:STDOUT:   %a.param_patt.c99: %pattern_type.51d = ref_param_pattern [template]
// CHECK:STDOUT:   %a.patt.989: %pattern_type.51d = wrapper_binding_pattern a, %a.param_patt.c99 [template]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %.6951bd.1: type = type_of_inst @Template.%.loc16_11.3 [template]
// CHECK:STDOUT:   %.e6bb03.1: %.6951bd.1 = splice_inst @Template.%.loc16_11.3 [template]
// CHECK:STDOUT:   %.5e1a30.1: type = type_of_inst @Template.%.loc16_17.3 [template]
// CHECK:STDOUT:   %.03fafa.1: %.5e1a30.1 = splice_inst @Template.%.loc16_17.3 [template]
// CHECK:STDOUT:   %.3a2cbb.1: type = type_of_inst @Template.%.loc16_18.3 [template]
// CHECK:STDOUT:   %.662a7c.1: %.3a2cbb.1 = splice_inst @Template.%.loc16_18.3 [template]
// CHECK:STDOUT:   %.b33928.1: type = type_of_inst @Template.%.loc16_22.3 [template]
// CHECK:STDOUT:   %.12401f.1: %.b33928.1 = splice_inst @Template.%.loc16_22.3 [template]
// CHECK:STDOUT:   %.498001.1: bool = splice_inst @Template.%.loc16_23.3 [template]
// CHECK:STDOUT:   %.fad333.1: %empty_tuple.type = splice_inst @Template.%.loc16_23.5 [template]
// CHECK:STDOUT:   %.6951bd.2: type = type_of_inst @Template.%.loc17_10.3 [template]
// CHECK:STDOUT:   %.e6bb03.2: %.6951bd.2 = splice_inst @Template.%.loc17_10.3 [template]
// CHECK:STDOUT:   %.5e1a30.2: type = type_of_inst @Template.%.loc17_16.3 [template]
// CHECK:STDOUT:   %.03fafa.2: %.5e1a30.2 = splice_inst @Template.%.loc17_16.3 [template]
// CHECK:STDOUT:   %.3a2cbb.2: type = type_of_inst @Template.%.loc17_17.3 [template]
// CHECK:STDOUT:   %.662a7c.2: %.3a2cbb.2 = splice_inst @Template.%.loc17_17.3 [template]
// CHECK:STDOUT:   %.b33928.2: type = type_of_inst @Template.%.loc17_21.3 [template]
// CHECK:STDOUT:   %.12401f.2: %.b33928.2 = splice_inst @Template.%.loc17_21.3 [template]
// CHECK:STDOUT:   %.498001.2: bool = splice_inst @Template.%.loc17_22.3 [template]
// CHECK:STDOUT:   %.fad333.2: %empty_tuple.type = splice_inst @Template.%.loc17_22.5 [template]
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
// CHECK:STDOUT:   %C.Ok.cpp_overload_set.type: type = cpp_overload_set_type @C.Ok.cpp_overload_set [concrete]
// CHECK:STDOUT:   %C.Ok.cpp_overload_set.value: %C.Ok.cpp_overload_set.type = cpp_overload_set_value @C.Ok.cpp_overload_set [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.8179f3.1: <bound method> = splice_block %bound_method.d4b37e.2 {
// CHECK:STDOUT:       %.d6b7d5.2: ref %C = temporary %.1260e6.2, %.f75c64.1
// CHECK:STDOUT:       %Ok.ref.20e212.2: %C.Ok.cpp_overload_set.type = name_ref Ok, imports.%C.Ok.cpp_overload_set.value [concrete = %C.Ok.cpp_overload_set.value]
// CHECK:STDOUT:       %bound_method.d4b37e.2: <bound method> = bound_method %.d6b7d5.2, %Ok.ref.20e212.2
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
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.687: type = fn_type @SubobjectDestroy.WithSelf.Op.loc16 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f: %SubobjectDestroy.WithSelf.Op.type.687 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.a87: %SubobjectDestroy.type = facet_value bool, (%custom_witness.b80) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.778: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.a87) [concrete]
// CHECK:STDOUT:   %Destroy.facet.e688ce.1: %Destroy.type = facet_value bool, (%DestroyImpl.impl_witness.778, %custom_witness.b80) [concrete]
// CHECK:STDOUT:   %C.cpp_destructor.type: type = fn_type @C.cpp_destructor [concrete]
// CHECK:STDOUT:   %C.cpp_destructor: %C.cpp_destructor.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.fe1: <witness> = custom_witness (%C.cpp_destructor), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.e40: %SubobjectDestroy.type = facet_value %C, (%custom_witness.fe1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.eb3: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.e40) [concrete]
// CHECK:STDOUT:   %Destroy.facet.4e04ce.1: %Destroy.type = facet_value %C, (%DestroyImpl.impl_witness.eb3, %custom_witness.fe1) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.5: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.2aa663.1: init %empty_tuple.type = splice_block %SelfDestruct.call.910373.2 {
// CHECK:STDOUT:       %Destroy.facet.e688ce.4: %Destroy.type = facet_value bool, (%DestroyImpl.impl_witness.778, %custom_witness.b80) [concrete = %Destroy.facet.e688ce.1]
// CHECK:STDOUT:       %.6e353b.3: %Destroy.type = converted bool, %Destroy.facet.e688ce.4 [concrete = %Destroy.facet.e688ce.1]
// CHECK:STDOUT:       %Destroy.facet.e688ce.5: %Destroy.type = facet_value bool, (%DestroyImpl.impl_witness.778, %custom_witness.b80) [concrete = %Destroy.facet.e688ce.1]
// CHECK:STDOUT:       %.6e353b.4: %Destroy.type = converted bool, %Destroy.facet.e688ce.5 [concrete = %Destroy.facet.e688ce.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call.28ab88.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.68f590.3(%.c1ec8b.2)
// CHECK:STDOUT:       %Destroy.facet.4e04ce.4: %Destroy.type = facet_value %C, (%DestroyImpl.impl_witness.eb3, %custom_witness.fe1) [concrete = %Destroy.facet.4e04ce.1]
// CHECK:STDOUT:       %.ccb9cc.3: %Destroy.type = converted %C, %Destroy.facet.4e04ce.4 [concrete = %Destroy.facet.4e04ce.1]
// CHECK:STDOUT:       %Destroy.facet.4e04ce.5: %Destroy.type = facet_value %C, (%DestroyImpl.impl_witness.eb3, %custom_witness.fe1) [concrete = %Destroy.facet.4e04ce.1]
// CHECK:STDOUT:       %.ccb9cc.4: %Destroy.type = converted %C, %Destroy.facet.4e04ce.5 [concrete = %Destroy.facet.4e04ce.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call.910373.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.c6046d.3(%.d6b7d5.2)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.name_ref.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %Make.ref.3618b0.2: %C.Make.cpp_overload_set.type = name_ref Make, imports.%C.Make.cpp_overload_set.value [concrete = %C.Make.cpp_overload_set.value]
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
// CHECK:STDOUT:     %.8179f3.2: <bound method> = splice_block %bound_method.d4b37e.1 {
// CHECK:STDOUT:       %.d6b7d5.1: ref %C = temporary %.1260e6.1, %.f75c64.2
// CHECK:STDOUT:       %Ok.ref.20e212.1: %C.Ok.cpp_overload_set.type = name_ref Ok, imports.%C.Ok.cpp_overload_set.value [concrete = %C.Ok.cpp_overload_set.value]
// CHECK:STDOUT:       %bound_method.d4b37e.1: <bound method> = bound_method %.d6b7d5.1, %Ok.ref.20e212.1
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
// CHECK:STDOUT:     %.2aa663.2: init %empty_tuple.type = splice_block %SelfDestruct.call.910373.1 {
// CHECK:STDOUT:       %Destroy.facet.e688ce.2: %Destroy.type = facet_value bool, (%DestroyImpl.impl_witness.778, %custom_witness.b80) [concrete = %Destroy.facet.e688ce.1]
// CHECK:STDOUT:       %.6e353b.1: %Destroy.type = converted bool, %Destroy.facet.e688ce.2 [concrete = %Destroy.facet.e688ce.1]
// CHECK:STDOUT:       %Destroy.facet.e688ce.3: %Destroy.type = facet_value bool, (%DestroyImpl.impl_witness.778, %custom_witness.b80) [concrete = %Destroy.facet.e688ce.1]
// CHECK:STDOUT:       %.6e353b.2: %Destroy.type = converted bool, %Destroy.facet.e688ce.3 [concrete = %Destroy.facet.e688ce.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call.28ab88.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.68f590.2(%.c1ec8b.1)
// CHECK:STDOUT:       %Destroy.facet.4e04ce.2: %Destroy.type = facet_value %C, (%DestroyImpl.impl_witness.eb3, %custom_witness.fe1) [concrete = %Destroy.facet.4e04ce.1]
// CHECK:STDOUT:       %.ccb9cc.1: %Destroy.type = converted %C, %Destroy.facet.4e04ce.2 [concrete = %Destroy.facet.4e04ce.1]
// CHECK:STDOUT:       %Destroy.facet.4e04ce.3: %Destroy.type = facet_value %C, (%DestroyImpl.impl_witness.eb3, %custom_witness.fe1) [concrete = %Destroy.facet.4e04ce.1]
// CHECK:STDOUT:       %.ccb9cc.2: %Destroy.type = converted %C, %Destroy.facet.4e04ce.3 [concrete = %Destroy.facet.4e04ce.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call.910373.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.c6046d.2(%.d6b7d5.1)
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
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Template(%T.loc14_23.2: type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %.loc16_11.3: <instruction> = access_member_action %T.ref.loc16, Make [template]
// CHECK:STDOUT:   %.loc16_11.4: type = type_of_inst %.loc16_11.3 [template = %.loc16_11.4 (constants.%.6951bd.1)]
// CHECK:STDOUT:   %.loc16_11.5: @Template.%.loc16_11.4 (%.6951bd.1) = splice_inst %.loc16_11.3 [template = %.loc16_11.5 (constants.%.e6bb03.1)]
// CHECK:STDOUT:   %.loc16_17.3: <instruction> = call_action (%.loc16_11.2), false [template]
// CHECK:STDOUT:   %.loc16_17.4: type = type_of_inst %.loc16_17.3 [template = %.loc16_17.4 (constants.%.5e1a30.1)]
// CHECK:STDOUT:   %.loc16_17.5: @Template.%.loc16_17.4 (%.5e1a30.1) = splice_inst %.loc16_17.3 [template = %.loc16_17.5 (constants.%.03fafa.1)]
// CHECK:STDOUT:   %.loc16_18.3: <instruction> = access_member_action %.loc16_17.2, Ok [template]
// CHECK:STDOUT:   %.loc16_18.4: type = type_of_inst %.loc16_18.3 [template = %.loc16_18.4 (constants.%.3a2cbb.1)]
// CHECK:STDOUT:   %.loc16_18.5: @Template.%.loc16_18.4 (%.3a2cbb.1) = splice_inst %.loc16_18.3 [template = %.loc16_18.5 (constants.%.662a7c.1)]
// CHECK:STDOUT:   %.loc16_22.3: <instruction> = call_action (%.loc16_18.2), false [template]
// CHECK:STDOUT:   %.loc16_22.4: type = type_of_inst %.loc16_22.3 [template = %.loc16_22.4 (constants.%.b33928.1)]
// CHECK:STDOUT:   %.loc16_22.5: @Template.%.loc16_22.4 (%.b33928.1) = splice_inst %.loc16_22.3 [template = %.loc16_22.5 (constants.%.12401f.1)]
// CHECK:STDOUT:   %.loc16_23.3: <instruction> = convert_to_value_action %.loc16_22.2, bool [template]
// CHECK:STDOUT:   %.loc16_23.4: bool = splice_inst %.loc16_23.3 [template = %.loc16_23.4 (constants.%.498001.1)]
// CHECK:STDOUT:   %.loc16_23.5: <instruction> = destroy_temporaries_action (%.loc16_23.3, %.loc16_22.3, %.loc16_18.3, %.loc16_17.3, %.loc16_11.3), invalid [template]
// CHECK:STDOUT:   %.loc16_23.6: %empty_tuple.type = splice_inst %.loc16_23.5 [template = %.loc16_23.6 (constants.%.fad333.1)]
// CHECK:STDOUT:   %.loc17_10.3: <instruction> = access_member_action %T.ref.loc17, Make [template]
// CHECK:STDOUT:   %.loc17_10.4: type = type_of_inst %.loc17_10.3 [template = %.loc17_10.4 (constants.%.6951bd.2)]
// CHECK:STDOUT:   %.loc17_10.5: @Template.%.loc17_10.4 (%.6951bd.2) = splice_inst %.loc17_10.3 [template = %.loc17_10.5 (constants.%.e6bb03.2)]
// CHECK:STDOUT:   %.loc17_16.3: <instruction> = call_action (%.loc17_10.2), false [template]
// CHECK:STDOUT:   %.loc17_16.4: type = type_of_inst %.loc17_16.3 [template = %.loc17_16.4 (constants.%.5e1a30.2)]
// CHECK:STDOUT:   %.loc17_16.5: @Template.%.loc17_16.4 (%.5e1a30.2) = splice_inst %.loc17_16.3 [template = %.loc17_16.5 (constants.%.03fafa.2)]
// CHECK:STDOUT:   %.loc17_17.3: <instruction> = access_member_action %.loc17_16.2, Ok [template]
// CHECK:STDOUT:   %.loc17_17.4: type = type_of_inst %.loc17_17.3 [template = %.loc17_17.4 (constants.%.3a2cbb.2)]
// CHECK:STDOUT:   %.loc17_17.5: @Template.%.loc17_17.4 (%.3a2cbb.2) = splice_inst %.loc17_17.3 [template = %.loc17_17.5 (constants.%.662a7c.2)]
// CHECK:STDOUT:   %.loc17_21.3: <instruction> = call_action (%.loc17_17.2), false [template]
// CHECK:STDOUT:   %.loc17_21.4: type = type_of_inst %.loc17_21.3 [template = %.loc17_21.4 (constants.%.b33928.2)]
// CHECK:STDOUT:   %.loc17_21.5: @Template.%.loc17_21.4 (%.b33928.2) = splice_inst %.loc17_21.3 [template = %.loc17_21.5 (constants.%.12401f.2)]
// CHECK:STDOUT:   %.loc17_22.3: <instruction> = convert_to_value_action %.loc17_21.2, bool [template]
// CHECK:STDOUT:   %.loc17_22.4: bool = splice_inst %.loc17_22.3 [template = %.loc17_22.4 (constants.%.498001.2)]
// CHECK:STDOUT:   %.loc17_22.5: <instruction> = destroy_temporaries_action (%.loc17_22.3, %.loc17_21.3, %.loc17_17.3, %.loc17_16.3, %.loc17_10.3), invalid [template]
// CHECK:STDOUT:   %.loc17_22.6: %empty_tuple.type = splice_inst %.loc17_22.5 [template = %.loc17_22.6 (constants.%.fad333.2)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: ref @Template.%T.loc14_23.1 (%T.67d)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     br !while.cond
// CHECK:STDOUT:
// CHECK:STDOUT:   !while.cond:
// CHECK:STDOUT:     %T.ref.loc16: type = name_ref T, %T.loc14_23.2 [template = %T.loc14_23.1 (constants.%T.67d)]
// CHECK:STDOUT:     %.loc16_11.1: type = type_of_inst %.loc16_11.3 [template = %.loc16_11.4 (constants.%.6951bd.1)]
// CHECK:STDOUT:     %.loc16_11.2: @Template.%.loc16_11.4 (%.6951bd.1) = splice_inst %.loc16_11.3 [template = %.loc16_11.5 (constants.%.e6bb03.1)]
// CHECK:STDOUT:     %.loc16_17.1: type = type_of_inst %.loc16_17.3 [template = %.loc16_17.4 (constants.%.5e1a30.1)]
// CHECK:STDOUT:     %.loc16_17.2: @Template.%.loc16_17.4 (%.5e1a30.1) = splice_inst %.loc16_17.3 [template = %.loc16_17.5 (constants.%.03fafa.1)]
// CHECK:STDOUT:     %.loc16_18.1: type = type_of_inst %.loc16_18.3 [template = %.loc16_18.4 (constants.%.3a2cbb.1)]
// CHECK:STDOUT:     %.loc16_18.2: @Template.%.loc16_18.4 (%.3a2cbb.1) = splice_inst %.loc16_18.3 [template = %.loc16_18.5 (constants.%.662a7c.1)]
// CHECK:STDOUT:     %.loc16_22.1: type = type_of_inst %.loc16_22.3 [template = %.loc16_22.4 (constants.%.b33928.1)]
// CHECK:STDOUT:     %.loc16_22.2: @Template.%.loc16_22.4 (%.b33928.1) = splice_inst %.loc16_22.3 [template = %.loc16_22.5 (constants.%.12401f.1)]
// CHECK:STDOUT:     %.loc16_23.1: bool = splice_inst %.loc16_23.3 [template = %.loc16_23.4 (constants.%.498001.1)]
// CHECK:STDOUT:     %.loc16_23.2: %empty_tuple.type = splice_inst %.loc16_23.5 [template = %.loc16_23.6 (constants.%.fad333.1)]
// CHECK:STDOUT:     if %.loc16_23.1 br !while.body else br !while.done
// CHECK:STDOUT:
// CHECK:STDOUT:   !while.body:
// CHECK:STDOUT:     %T.ref.loc17: type = name_ref T, %T.loc14_23.2 [template = %T.loc14_23.1 (constants.%T.67d)]
// CHECK:STDOUT:     %.loc17_10.1: type = type_of_inst %.loc17_10.3 [template = %.loc17_10.4 (constants.%.6951bd.2)]
// CHECK:STDOUT:     %.loc17_10.2: @Template.%.loc17_10.4 (%.6951bd.2) = splice_inst %.loc17_10.3 [template = %.loc17_10.5 (constants.%.e6bb03.2)]
// CHECK:STDOUT:     %.loc17_16.1: type = type_of_inst %.loc17_16.3 [template = %.loc17_16.4 (constants.%.5e1a30.2)]
// CHECK:STDOUT:     %.loc17_16.2: @Template.%.loc17_16.4 (%.5e1a30.2) = splice_inst %.loc17_16.3 [template = %.loc17_16.5 (constants.%.03fafa.2)]
// CHECK:STDOUT:     %.loc17_17.1: type = type_of_inst %.loc17_17.3 [template = %.loc17_17.4 (constants.%.3a2cbb.2)]
// CHECK:STDOUT:     %.loc17_17.2: @Template.%.loc17_17.4 (%.3a2cbb.2) = splice_inst %.loc17_17.3 [template = %.loc17_17.5 (constants.%.662a7c.2)]
// CHECK:STDOUT:     %.loc17_21.1: type = type_of_inst %.loc17_21.3 [template = %.loc17_21.4 (constants.%.b33928.2)]
// CHECK:STDOUT:     %.loc17_21.2: @Template.%.loc17_21.4 (%.b33928.2) = splice_inst %.loc17_21.3 [template = %.loc17_21.5 (constants.%.12401f.2)]
// CHECK:STDOUT:     %.loc17_22.1: bool = splice_inst %.loc17_22.3 [template = %.loc17_22.4 (constants.%.498001.2)]
// CHECK:STDOUT:     %.loc17_22.2: %empty_tuple.type = splice_inst %.loc17_22.5 [template = %.loc17_22.6 (constants.%.fad333.2)]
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
// CHECK:STDOUT: specific @Template(constants.%T.67d) {
// CHECK:STDOUT:   %T.patt.loc14_23.2 => constants.%T.patt.3a0592.1
// CHECK:STDOUT:   %T.loc14_23.1 => constants.%T.67d
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.51d
// CHECK:STDOUT:   %a.param_patt.loc14_43.2 => constants.%a.param_patt.c99
// CHECK:STDOUT:   %a.patt.loc14_43.2 => constants.%a.patt.989
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Template(constants.%C) {
// CHECK:STDOUT:   %T.patt.loc14_23.2 => constants.%T.patt.3a0592.1
// CHECK:STDOUT:   %T.loc14_23.1 => constants.%C
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.bbc
// CHECK:STDOUT:   %a.param_patt.loc14_43.2 => constants.%a.param_patt.500
// CHECK:STDOUT:   %a.patt.loc14_43.2 => constants.%a.patt.80b
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.d47
// CHECK:STDOUT:   %.loc16_11.3 => constants.%inst.name_ref.426619.1
// CHECK:STDOUT:   %.loc16_11.4 => constants.%C.Make.cpp_overload_set.type
// CHECK:STDOUT:   %.loc16_11.5 => constants.%C.Make.cpp_overload_set.value
// CHECK:STDOUT:   %.loc16_17.3 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc16_17.4 => constants.%C
// CHECK:STDOUT:   %.loc16_17.5 => <not constant>
// CHECK:STDOUT:   %.loc16_18.3 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc16_18.4 => <bound method>
// CHECK:STDOUT:   %.loc16_18.5 => <not constant>
// CHECK:STDOUT:   %.loc16_22.3 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc16_22.4 => bool
// CHECK:STDOUT:   %.loc16_22.5 => <not constant>
// CHECK:STDOUT:   %.loc16_23.3 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc16_23.4 => <not constant>
// CHECK:STDOUT:   %.loc16_23.5 => constants.%inst.splice_block.426619.5
// CHECK:STDOUT:   %.loc16_23.6 => <not constant>
// CHECK:STDOUT:   %.loc17_10.3 => constants.%inst.name_ref.426619.2
// CHECK:STDOUT:   %.loc17_10.4 => constants.%C.Make.cpp_overload_set.type
// CHECK:STDOUT:   %.loc17_10.5 => constants.%C.Make.cpp_overload_set.value
// CHECK:STDOUT:   %.loc17_16.3 => constants.%inst.splice_block.426619.6
// CHECK:STDOUT:   %.loc17_16.4 => constants.%C
// CHECK:STDOUT:   %.loc17_16.5 => <not constant>
// CHECK:STDOUT:   %.loc17_17.3 => constants.%inst.splice_block.426619.7
// CHECK:STDOUT:   %.loc17_17.4 => <bound method>
// CHECK:STDOUT:   %.loc17_17.5 => <not constant>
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
// CHECK:STDOUT:   %Holder.type: type = parameterized_class_name_type @Holder [concrete]
// CHECK:STDOUT:   %Holder.generic: %Holder.type = struct_value () [concrete]
// CHECK:STDOUT:   %struct_type.n.4d4: type = struct_type {.n: %i32} [concrete]
// CHECK:STDOUT:   %complete_type.31e: <witness> = complete_type_witness %struct_type.n.4d4 [concrete]
// CHECK:STDOUT:   %pattern_type.9a587c.2: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.3a0592.2: %pattern_type.9a587c.2 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.67db0b.1: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.51d: type = pattern_type %T.67db0b.1 [template]
// CHECK:STDOUT:   %a.param_patt.c99: %pattern_type.51d = ref_param_pattern [template]
// CHECK:STDOUT:   %a.patt.989: %pattern_type.51d = wrapper_binding_pattern a, %a.param_patt.c99 [template]
// CHECK:STDOUT:   %.ae7: type = type_of_inst @Template.%.loc28_18.6 [template]
// CHECK:STDOUT:   %.eb8: %.ae7 = splice_inst @Template.%.loc28_18.6 [template]
// CHECK:STDOUT:   %.537: type = splice_inst @Template.%.loc28_18.9 [template]
// CHECK:STDOUT:   %require_complete.cb0: <witness> = require_complete_type %.537 [template]
// CHECK:STDOUT:   %pattern_type.fcb: type = pattern_type %.537 [template]
// CHECK:STDOUT:   %h.patt.ef6: %pattern_type.fcb = ref_binding_pattern h [template]
// CHECK:STDOUT:   %h.var_patt.a97: %pattern_type.fcb = var_pattern %h.patt.ef6 [template]
// CHECK:STDOUT:   %.695: type = type_of_inst @Template.%.loc28_29.3 [template]
// CHECK:STDOUT:   %.e6b: %.695 = splice_inst @Template.%.loc28_29.3 [template]
// CHECK:STDOUT:   %.5e1: type = type_of_inst @Template.%.loc28_35.3 [template]
// CHECK:STDOUT:   %.03f: %.5e1 = splice_inst @Template.%.loc28_35.3 [template]
// CHECK:STDOUT:   %.1c3: type = type_of_inst @Template.%.loc28_36.3 [template]
// CHECK:STDOUT:   %.3a7: %.1c3 = splice_inst @Template.%.loc28_36.3 [template]
// CHECK:STDOUT:   %.c54: type = type_of_inst @Template.%.loc28_41.3 [template]
// CHECK:STDOUT:   %.424: %.c54 = splice_inst @Template.%.loc28_41.3 [template]
// CHECK:STDOUT:   %struct_type.n.883: type = struct_type {.n: %.c54} [template]
// CHECK:STDOUT:   %struct: %struct_type.n.883 = struct_value (%.424) [template]
// CHECK:STDOUT:   %tuple.type.f7a: type = tuple_type (<instruction>) [concrete]
// CHECK:STDOUT:   %.5d6: %.537 = splice_inst @Template.%tuple.elem0 [template]
// CHECK:STDOUT:   %.237: type = type_of_inst @Template.%.loc29_11.3 [template]
// CHECK:STDOUT:   %.f965: %.237 = splice_inst @Template.%.loc29_11.3 [template]
// CHECK:STDOUT:   %.25d: %i32 = splice_inst @Template.%.loc29_13.3 [template]
// CHECK:STDOUT:   %.c01: %empty_tuple.type = splice_inst @Template.%.loc29_13.5 [template]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %.dbc: type = type_of_inst @Template.%.loc28_3.6 [template]
// CHECK:STDOUT:   %.e45: %.dbc = splice_inst @Template.%.loc28_3.6 [template]
// CHECK:STDOUT:   %.fed: %empty_tuple.type = splice_inst @Template.%.loc28_18.11 [template]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %pattern_type.bbc: type = pattern_type %C [concrete]
// CHECK:STDOUT:   %.265: type = custom_layout_type {size=1, align=1} [concrete]
// CHECK:STDOUT:   %complete_type.d47: <witness> = complete_type_witness %.265 [concrete]
// CHECK:STDOUT:   %a.param_patt.500: %pattern_type.bbc = ref_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.80b: %pattern_type.bbc = wrapper_binding_pattern a, %a.param_patt.500 [concrete]
// CHECK:STDOUT:   %C.Get.cpp_overload_set.type: type = cpp_overload_set_type @C.Get.cpp_overload_set [concrete]
// CHECK:STDOUT:   %C.Get.cpp_overload_set.value: %C.Get.cpp_overload_set.type = cpp_overload_set_value @C.Get.cpp_overload_set [concrete]
// CHECK:STDOUT:   %Get__carbon_thunk.type: type = fn_type @Get__carbon_thunk [concrete]
// CHECK:STDOUT:   %Get__carbon_thunk: %Get__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %HasGet.facet.ca9e3b.1: %HasGet.type = facet_value %C, () [concrete]
// CHECK:STDOUT:   %Holder.06239a.1: type = class_type @Holder, @Holder(%HasGet.facet.ca9e3b.1) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.02f: type = splice_block %Holder.06239a.2 [concrete = %Holder.06239a.1] {
// CHECK:STDOUT:       %HasGet.facet.ca9e3b.2: %HasGet.type = facet_value %C, () [concrete = %HasGet.facet.ca9e3b.1]
// CHECK:STDOUT:       %.fa3: %HasGet.type = converted %C, %HasGet.facet.ca9e3b.2 [concrete = %HasGet.facet.ca9e3b.1]
// CHECK:STDOUT:       %Holder.06239a.2: type = class_type @Holder, @Holder(%HasGet.facet.ca9e3b.1) [concrete = %Holder.06239a.1]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.d04: type = splice_block %Holder.06239a.1 [concrete = %Holder.06239a.1] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Holder.elem.dbb: type = unbound_element_type %Holder.06239a.1, %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.78b: type = pattern_type %Holder.06239a.1 [concrete]
// CHECK:STDOUT:   %h.patt.cec: %pattern_type.78b = ref_binding_pattern h [concrete]
// CHECK:STDOUT:   %h.var_patt.ee6: %pattern_type.78b = var_pattern %h.patt.cec [concrete]
// CHECK:STDOUT:   %C.Make.cpp_overload_set.type: type = cpp_overload_set_type @C.Make.cpp_overload_set [concrete]
// CHECK:STDOUT:   %C.Make.cpp_overload_set.value: %C.Make.cpp_overload_set.type = cpp_overload_set_value @C.Make.cpp_overload_set [concrete]
// CHECK:STDOUT:   %inst.name_ref: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %Make.ref: %C.Make.cpp_overload_set.type = name_ref Make, imports.%C.Make.cpp_overload_set.value [concrete = %C.Make.cpp_overload_set.value]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ptr.0a2: type = ptr_type %C [concrete]
// CHECK:STDOUT:   %Make__carbon_thunk.type: type = fn_type @Make__carbon_thunk [concrete]
// CHECK:STDOUT:   %Make__carbon_thunk: %Make__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.f75: init %C = splice_block %.9a2 {
// CHECK:STDOUT:       %.126: ref %C = temporary_storage
// CHECK:STDOUT:       %addr: %ptr.0a2 = addr_of %.126
// CHECK:STDOUT:       %Make__carbon_thunk.call: init %empty_tuple.type = call imports.%Make__carbon_thunk.decl(%addr)
// CHECK:STDOUT:       %.9a2: init %C to %.126 = mark_in_place_init %Make__carbon_thunk.call
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.6dd: <bound method> = splice_block %bound_method.1da {
// CHECK:STDOUT:       %.d6b: ref %C = temporary %.126, %.f75
// CHECK:STDOUT:       %Get.ref: %C.Get.cpp_overload_set.type = name_ref Get, imports.%C.Get.cpp_overload_set.value [concrete = %C.Get.cpp_overload_set.value]
// CHECK:STDOUT:       %bound_method.1da: <bound method> = bound_method %.d6b, %Get.ref
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.5: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.238: init %i32 = splice_block %Get__carbon_thunk.call {
// CHECK:STDOUT:       %.0e5: %C = acquire_value %.d6b
// CHECK:STDOUT:       %Get__carbon_thunk.call: init %i32 = call imports.%Get__carbon_thunk.decl(%.0e5)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.6: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.3f7: init %Holder.06239a.1 = splice_block %.be1 {
// CHECK:STDOUT:       %.9a5: %struct_type.n.4d4 = specific_inst @Template.%.loc28_42, @Template(%C)
// CHECK:STDOUT:       %.96d: init %i32 = specific_inst @Template.%.loc28_41.2, @Template(%C)
// CHECK:STDOUT:       %.459c49.2: ref %Holder.06239a.1 = specific_inst @Template.%h.var, @Template(%C)
// CHECK:STDOUT:       %.824: ref %i32 = class_element_access %.459c49.2, element0
// CHECK:STDOUT:       %.9ff: init %i32 to %.824 = in_place_init %.96d
// CHECK:STDOUT:       %.be1: init %Holder.06239a.1 to %.459c49.2 = class_init (%.9ff)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %tuple.242: %tuple.type.f7a = tuple_value (%inst.splice_block.426619.6) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.7: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.cd0: ref %i32 = splice_block %.7db {
// CHECK:STDOUT:       %.2a3: ref %Holder.06239a.1 = specific_inst @Template.%h.ref, @Template(%C)
// CHECK:STDOUT:       %n.ref: %Holder.elem.dbb = name_ref n, @Holder.%field_decl [concrete = @Holder.%field_decl]
// CHECK:STDOUT:       %.7db: ref %i32 = class_element_access %.2a3, element0
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.a1d: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.3c1: %Int.as.Copy.impl.Op.type.a1d = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.8af: <witness> = impl_witness imports.%Copy.impl_witness_table.f44, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %i32, (%Copy.impl_witness.8af) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.f76: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [concrete]
// CHECK:STDOUT:   %.2b9: type = fn_type_with_self_type %Copy.WithSelf.Op.type.f76, %Copy.facet [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.648: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.cae: %Int.as.Copy.impl.Op.type.648 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.cae, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.8: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.0a1: init %i32 = splice_block %Int.as.Copy.impl.Op.call {
// CHECK:STDOUT:       %.e53: %i32 = acquire_value %.cd0
// CHECK:STDOUT:       %impl.elem0.5a8: %.2b9 = impl_witness_access %Copy.impl_witness.8af, element0 [concrete = %Int.as.Copy.impl.Op.cae]
// CHECK:STDOUT:       %bound_method.d38: <bound method> = bound_method %.e53, %impl.elem0.5a8
// CHECK:STDOUT:       %specific_fn: <specific function> = specific_function %impl.elem0.5a8, @Int.as.Copy.impl.Op(%int_32) [concrete = %Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:       %bound_method.941: <bound method> = bound_method %.e53, %specific_fn
// CHECK:STDOUT:       %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.941(%.e53)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %C.cpp_destructor.type: type = fn_type @C.cpp_destructor [concrete]
// CHECK:STDOUT:   %C.cpp_destructor: %C.cpp_destructor.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.fe1: <witness> = custom_witness (%C.cpp_destructor), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.e40: %SubobjectDestroy.type = facet_value %C, (%custom_witness.fe1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.eb3: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.e40) [concrete]
// CHECK:STDOUT:   %Destroy.facet.4e04ce.1: %Destroy.type = facet_value %C, (%DestroyImpl.impl_witness.eb3, %custom_witness.fe1) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.9: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.f963: init %empty_tuple.type = splice_block %SelfDestruct.call.910 {
// CHECK:STDOUT:       %Destroy.facet.4e04ce.2: %Destroy.type = facet_value %C, (%DestroyImpl.impl_witness.eb3, %custom_witness.fe1) [concrete = %Destroy.facet.4e04ce.1]
// CHECK:STDOUT:       %.ccb9cc.1: %Destroy.type = converted %C, %Destroy.facet.4e04ce.2 [concrete = %Destroy.facet.4e04ce.1]
// CHECK:STDOUT:       %Destroy.facet.4e04ce.3: %Destroy.type = facet_value %C, (%DestroyImpl.impl_witness.eb3, %custom_witness.fe1) [concrete = %Destroy.facet.4e04ce.1]
// CHECK:STDOUT:       %.ccb9cc.2: %Destroy.type = converted %C, %Destroy.facet.4e04ce.3 [concrete = %Destroy.facet.4e04ce.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call.910: init %empty_tuple.type = call %SelfDestruct.specific_fn.c6046d.2(%.d6b)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc28_3.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c2b: %Destroy.type = facet_value %i32, (%DestroyImpl.impl_witness.077, %custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc28_3.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.3: %SubobjectDestroy.WithSelf.Op.type.6870fd.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.28e: %SubobjectDestroy.type = facet_value %Holder.06239a.1, (%custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.e2a: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.28e) [concrete]
// CHECK:STDOUT:   %Destroy.facet.718c4c.1: %Destroy.type = facet_value %Holder.06239a.1, (%DestroyImpl.impl_witness.e2a, %custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.10: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.79a: init %empty_tuple.type = splice_block %SelfDestruct.call.168 {
// CHECK:STDOUT:       %.459c49.1: ref %Holder.06239a.1 = specific_inst @Template.%h.var, @Template(%C)
// CHECK:STDOUT:       %Destroy.facet.718c4c.2: %Destroy.type = facet_value %Holder.06239a.1, (%DestroyImpl.impl_witness.e2a, %custom_witness.b80ef6.3) [concrete = %Destroy.facet.718c4c.1]
// CHECK:STDOUT:       %.29a2e6.1: %Destroy.type = converted %Holder.06239a.1, %Destroy.facet.718c4c.2 [concrete = %Destroy.facet.718c4c.1]
// CHECK:STDOUT:       %Destroy.facet.718c4c.3: %Destroy.type = facet_value %Holder.06239a.1, (%DestroyImpl.impl_witness.e2a, %custom_witness.b80ef6.3) [concrete = %Destroy.facet.718c4c.1]
// CHECK:STDOUT:       %.29a2e6.2: %Destroy.type = converted %Holder.06239a.1, %Destroy.facet.718c4c.3 [concrete = %Destroy.facet.718c4c.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call.168: init %empty_tuple.type = call %SelfDestruct.specific_fn.50552f.2(%.459c49.1)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.11: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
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
// CHECK:STDOUT:   %Core.import_ref.72f: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.a1d) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.3c1)]
// CHECK:STDOUT:   %Copy.impl_witness_table.f44 = impl_witness_table (%Core.import_ref.72f), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Template(%T.loc26_23.2: type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %.loc28_18.6: <instruction> = call_action (%Holder.ref, %T.ref.loc28_17), false [template]
// CHECK:STDOUT:   %.loc28_18.7: type = type_of_inst %.loc28_18.6 [template = %.loc28_18.7 (constants.%.ae7)]
// CHECK:STDOUT:   %.loc28_18.8: @Template.%.loc28_18.7 (%.ae7) = splice_inst %.loc28_18.6 [template = %.loc28_18.8 (constants.%.eb8)]
// CHECK:STDOUT:   %.loc28_18.9: <instruction> = convert_to_value_action %.loc28_18.4, type [template]
// CHECK:STDOUT:   %.loc28_18.10: type = splice_inst %.loc28_18.9 [template = %.loc28_18.10 (constants.%.537)]
// CHECK:STDOUT:   %require_complete.loc28: <witness> = require_complete_type %.loc28_18.10 [template = %require_complete.loc28 (constants.%require_complete.cb0)]
// CHECK:STDOUT:   %pattern_type.loc28: type = pattern_type %.loc28_18.10 [template = %pattern_type.loc28 (constants.%pattern_type.fcb)]
// CHECK:STDOUT:   %h.patt.loc28_8.2: @Template.%pattern_type.loc28 (%pattern_type.fcb) = ref_binding_pattern h [template = %h.patt.loc28_8.2 (constants.%h.patt.ef6)]
// CHECK:STDOUT:   %h.var_patt.loc28_3.2: @Template.%pattern_type.loc28 (%pattern_type.fcb) = var_pattern %h.patt.loc28_8.2 [template = %h.var_patt.loc28_3.2 (constants.%h.var_patt.a97)]
// CHECK:STDOUT:   %.loc28_29.3: <instruction> = access_member_action %T.ref.loc28_28, Make [template]
// CHECK:STDOUT:   %.loc28_29.4: type = type_of_inst %.loc28_29.3 [template = %.loc28_29.4 (constants.%.695)]
// CHECK:STDOUT:   %.loc28_29.5: @Template.%.loc28_29.4 (%.695) = splice_inst %.loc28_29.3 [template = %.loc28_29.5 (constants.%.e6b)]
// CHECK:STDOUT:   %.loc28_35.3: <instruction> = call_action (%.loc28_29.2), false [template]
// CHECK:STDOUT:   %.loc28_35.4: type = type_of_inst %.loc28_35.3 [template = %.loc28_35.4 (constants.%.5e1)]
// CHECK:STDOUT:   %.loc28_35.5: @Template.%.loc28_35.4 (%.5e1) = splice_inst %.loc28_35.3 [template = %.loc28_35.5 (constants.%.03f)]
// CHECK:STDOUT:   %.loc28_36.3: <instruction> = access_member_action %.loc28_35.2, Get [template]
// CHECK:STDOUT:   %.loc28_36.4: type = type_of_inst %.loc28_36.3 [template = %.loc28_36.4 (constants.%.1c3)]
// CHECK:STDOUT:   %.loc28_36.5: @Template.%.loc28_36.4 (%.1c3) = splice_inst %.loc28_36.3 [template = %.loc28_36.5 (constants.%.3a7)]
// CHECK:STDOUT:   %.loc28_41.3: <instruction> = call_action (%.loc28_36.2), false [template]
// CHECK:STDOUT:   %.loc28_41.4: type = type_of_inst %.loc28_41.3 [template = %.loc28_41.4 (constants.%.c54)]
// CHECK:STDOUT:   %.loc28_41.5: @Template.%.loc28_41.4 (%.c54) = splice_inst %.loc28_41.3 [template = %.loc28_41.5 (constants.%.424)]
// CHECK:STDOUT:   %struct_type.n: type = struct_type {.n: @Template.%.loc28_41.4 (%.c54)} [template = %struct_type.n (constants.%struct_type.n.883)]
// CHECK:STDOUT:   %struct: @Template.%struct_type.n (%struct_type.n.883) = struct_value (%.loc28_41.5) [template = %struct (constants.%struct)]
// CHECK:STDOUT:   %.loc28_3.4: %tuple.type.f7a = initialize_action %.loc28_42, %.loc28_18.10, %h.var, none, false [template]
// CHECK:STDOUT:   %tuple.elem0: <instruction> = tuple_access %.loc28_3.4, element0 [template]
// CHECK:STDOUT:   %.loc28_3.5: @Template.%.loc28_18.10 (%.537) = splice_inst %tuple.elem0 [template = %.loc28_3.5 (constants.%.5d6)]
// CHECK:STDOUT:   %.loc29_11.3: <instruction> = access_member_action %h.ref, n [template]
// CHECK:STDOUT:   %.loc29_11.4: type = type_of_inst %.loc29_11.3 [template = %.loc29_11.4 (constants.%.237)]
// CHECK:STDOUT:   %.loc29_11.5: @Template.%.loc29_11.4 (%.237) = splice_inst %.loc29_11.3 [template = %.loc29_11.5 (constants.%.f965)]
// CHECK:STDOUT:   %.loc29_13.3: <instruction> = convert_action %.loc29_11.2, constants.%i32, element10 [template]
// CHECK:STDOUT:   %.loc29_13.4: %i32 = splice_inst %.loc29_13.3 [template = %.loc29_13.4 (constants.%.25d)]
// CHECK:STDOUT:   %.loc29_13.5: <instruction> = destroy_temporaries_action (%.loc29_13.3, %.loc29_11.3, %.loc28_3.4, %.loc28_41.3, %.loc28_36.3, %.loc28_35.3, %.loc28_29.3), invalid [template]
// CHECK:STDOUT:   %.loc29_13.6: %empty_tuple.type = splice_inst %.loc29_13.5 [template = %.loc29_13.6 (constants.%.c01)]
// CHECK:STDOUT:   %.loc28_3.6: <instruction> = call_action (constants.%SelfDestruct, %h.var), true [template]
// CHECK:STDOUT:   %.loc28_3.7: type = type_of_inst %.loc28_3.6 [template = %.loc28_3.7 (constants.%.dbc)]
// CHECK:STDOUT:   %.loc28_3.8: @Template.%.loc28_3.7 (%.dbc) = splice_inst %.loc28_3.6 [template = %.loc28_3.8 (constants.%.e45)]
// CHECK:STDOUT:   %.loc28_18.11: <instruction> = destroy_temporaries_action (%.loc28_18.6), invalid [template]
// CHECK:STDOUT:   %.loc28_18.12: %empty_tuple.type = splice_inst %.loc28_18.11 [template = %.loc28_18.12 (constants.%.fed)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: ref @Template.%T.loc26_23.1 (%T.67db0b.1)) -> out %return.param: %i32 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %h.var: ref @Template.%.loc28_18.10 (%.537) = var_storage %h.var_patt.loc28_3.1
// CHECK:STDOUT:     %T.ref.loc28_28: type = name_ref T, %T.loc26_23.2 [template = %T.loc26_23.1 (constants.%T.67db0b.1)]
// CHECK:STDOUT:     %.loc28_29.1: type = type_of_inst %.loc28_29.3 [template = %.loc28_29.4 (constants.%.695)]
// CHECK:STDOUT:     %.loc28_29.2: @Template.%.loc28_29.4 (%.695) = splice_inst %.loc28_29.3 [template = %.loc28_29.5 (constants.%.e6b)]
// CHECK:STDOUT:     %.loc28_35.1: type = type_of_inst %.loc28_35.3 [template = %.loc28_35.4 (constants.%.5e1)]
// CHECK:STDOUT:     %.loc28_35.2: @Template.%.loc28_35.4 (%.5e1) = splice_inst %.loc28_35.3 [template = %.loc28_35.5 (constants.%.03f)]
// CHECK:STDOUT:     %.loc28_36.1: type = type_of_inst %.loc28_36.3 [template = %.loc28_36.4 (constants.%.1c3)]
// CHECK:STDOUT:     %.loc28_36.2: @Template.%.loc28_36.4 (%.1c3) = splice_inst %.loc28_36.3 [template = %.loc28_36.5 (constants.%.3a7)]
// CHECK:STDOUT:     %.loc28_41.1: type = type_of_inst %.loc28_41.3 [template = %.loc28_41.4 (constants.%.c54)]
// CHECK:STDOUT:     %.loc28_41.2: @Template.%.loc28_41.4 (%.c54) = splice_inst %.loc28_41.3 [template = %.loc28_41.5 (constants.%.424)]
// CHECK:STDOUT:     %.loc28_42: @Template.%struct_type.n (%struct_type.n.883) = struct_literal (%.loc28_41.2) [template = %struct (constants.%struct)]
// CHECK:STDOUT:     %.loc28_3.1: @Template.%.loc28_18.10 (%.537) = splice_inst %tuple.elem0 [template = %.loc28_3.5 (constants.%.5d6)]
// CHECK:STDOUT:     assign %h.var, %.loc28_3.1
// CHECK:STDOUT:     %.loc28_18.1: type = splice_block %.loc28_18.5 [template = %.loc28_18.10 (constants.%.537)] {
// CHECK:STDOUT:       %Holder.ref: %Holder.type = name_ref Holder, file.%Holder.decl [concrete = constants.%Holder.generic]
// CHECK:STDOUT:       %T.ref.loc28_17: type = name_ref T, %T.loc26_23.2 [template = %T.loc26_23.1 (constants.%T.67db0b.1)]
// CHECK:STDOUT:       %.loc28_18.3: type = type_of_inst %.loc28_18.6 [template = %.loc28_18.7 (constants.%.ae7)]
// CHECK:STDOUT:       %.loc28_18.4: @Template.%.loc28_18.7 (%.ae7) = splice_inst %.loc28_18.6 [template = %.loc28_18.8 (constants.%.eb8)]
// CHECK:STDOUT:       %.loc28_18.5: type = splice_inst %.loc28_18.9 [template = %.loc28_18.10 (constants.%.537)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %h: ref @Template.%.loc28_18.10 (%.537) = wrapper_binding h, %h.var
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %h.patt.loc28_8.1: @Template.%pattern_type.loc28 (%pattern_type.fcb) = ref_binding_pattern h [template = %h.patt.loc28_8.2 (constants.%h.patt.ef6)]
// CHECK:STDOUT:       %h.var_patt.loc28_3.1: @Template.%pattern_type.loc28 (%pattern_type.fcb) = var_pattern %h.patt.loc28_8.1 [template = %h.var_patt.loc28_3.2 (constants.%h.var_patt.a97)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %h.ref: ref @Template.%.loc28_18.10 (%.537) = name_ref h, %h
// CHECK:STDOUT:     %.loc29_11.1: type = type_of_inst %.loc29_11.3 [template = %.loc29_11.4 (constants.%.237)]
// CHECK:STDOUT:     %.loc29_11.2: @Template.%.loc29_11.4 (%.237) = splice_inst %.loc29_11.3 [template = %.loc29_11.5 (constants.%.f965)]
// CHECK:STDOUT:     %.loc29_13.1: %i32 = splice_inst %.loc29_13.3 [template = %.loc29_13.4 (constants.%.25d)]
// CHECK:STDOUT:     %.loc29_13.2: %empty_tuple.type = splice_inst %.loc29_13.5 [template = %.loc29_13.6 (constants.%.c01)]
// CHECK:STDOUT:     %.loc28_3.2: type = type_of_inst %.loc28_3.6 [template = %.loc28_3.7 (constants.%.dbc)]
// CHECK:STDOUT:     %.loc28_3.3: @Template.%.loc28_3.7 (%.dbc) = splice_inst %.loc28_3.6 [template = %.loc28_3.8 (constants.%.e45)]
// CHECK:STDOUT:     %.loc28_18.2: %empty_tuple.type = splice_inst %.loc28_18.11 [template = %.loc28_18.12 (constants.%.fed)]
// CHECK:STDOUT:     return %.loc29_13.1
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc28_3.1(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc28_3.2(%self.param: ref %struct_type.n.4d4) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc28_3.1: ref %i32 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc28_3.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc28_3.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc28_3.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc28_3.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc28_3.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc28_3.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc28_3.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc28_3.3(%self.param: ref %Holder.06239a.1) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %n.ref: %Holder.elem.dbb = name_ref n, @Holder.%field_decl [concrete = @Holder.%field_decl]
// CHECK:STDOUT:   %.loc28_3.1: ref %i32 = class_element_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc28_3.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc28_3.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc28_3.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc28_3.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc28_3.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc28_3.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc28_3.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Template(constants.%T.67db0b.1) {
// CHECK:STDOUT:   %T.patt.loc26_23.2 => constants.%T.patt.3a0592.2
// CHECK:STDOUT:   %T.loc26_23.1 => constants.%T.67db0b.1
// CHECK:STDOUT:   %pattern_type.loc26 => constants.%pattern_type.51d
// CHECK:STDOUT:   %a.param_patt.loc26_43.2 => constants.%a.param_patt.c99
// CHECK:STDOUT:   %a.patt.loc26_43.2 => constants.%a.patt.989
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Template(constants.%C) {
// CHECK:STDOUT:   %T.patt.loc26_23.2 => constants.%T.patt.3a0592.2
// CHECK:STDOUT:   %T.loc26_23.1 => constants.%C
// CHECK:STDOUT:   %pattern_type.loc26 => constants.%pattern_type.bbc
// CHECK:STDOUT:   %a.param_patt.loc26_43.2 => constants.%a.param_patt.500
// CHECK:STDOUT:   %a.patt.loc26_43.2 => constants.%a.patt.80b
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc26 => constants.%complete_type.d47
// CHECK:STDOUT:   %.loc28_18.6 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc28_18.7 => type
// CHECK:STDOUT:   %.loc28_18.8 => constants.%Holder.06239a.1
// CHECK:STDOUT:   %.loc28_18.9 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc28_18.10 => constants.%Holder.06239a.1
// CHECK:STDOUT:   %require_complete.loc28 => constants.%complete_type.31e
// CHECK:STDOUT:   %pattern_type.loc28 => constants.%pattern_type.78b
// CHECK:STDOUT:   %h.patt.loc28_8.2 => constants.%h.patt.cec
// CHECK:STDOUT:   %h.var_patt.loc28_3.2 => constants.%h.var_patt.ee6
// CHECK:STDOUT:   %.loc28_29.3 => constants.%inst.name_ref
// CHECK:STDOUT:   %.loc28_29.4 => constants.%C.Make.cpp_overload_set.type
// CHECK:STDOUT:   %.loc28_29.5 => constants.%C.Make.cpp_overload_set.value
// CHECK:STDOUT:   %.loc28_35.3 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc28_35.4 => constants.%C
// CHECK:STDOUT:   %.loc28_35.5 => <not constant>
// CHECK:STDOUT:   %.loc28_36.3 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc28_36.4 => <bound method>
// CHECK:STDOUT:   %.loc28_36.5 => <not constant>
// CHECK:STDOUT:   %.loc28_41.3 => constants.%inst.splice_block.426619.5
// CHECK:STDOUT:   %.loc28_41.4 => constants.%i32
// CHECK:STDOUT:   %.loc28_41.5 => <not constant>
// CHECK:STDOUT:   %struct_type.n => constants.%struct_type.n.4d4
// CHECK:STDOUT:   %struct => <not constant>
// CHECK:STDOUT:   %.loc28_3.4 => constants.%tuple.242
// CHECK:STDOUT:   %tuple.elem0 => constants.%inst.splice_block.426619.6
// CHECK:STDOUT:   %.loc28_3.5 => <not constant>
// CHECK:STDOUT:   %.loc29_11.3 => constants.%inst.splice_block.426619.7
// CHECK:STDOUT:   %.loc29_11.4 => constants.%i32
// CHECK:STDOUT:   %.loc29_11.5 => <not constant>
// CHECK:STDOUT:   %.loc29_13.3 => constants.%inst.splice_block.426619.8
// CHECK:STDOUT:   %.loc29_13.4 => <not constant>
// CHECK:STDOUT:   %.loc29_13.5 => constants.%inst.splice_block.426619.9
// CHECK:STDOUT:   %.loc29_13.6 => <not constant>
// CHECK:STDOUT:   %.loc28_3.6 => constants.%inst.splice_block.426619.10
// CHECK:STDOUT:   %.loc28_3.7 => constants.%empty_tuple.type
// CHECK:STDOUT:   %.loc28_3.8 => <not constant>
// CHECK:STDOUT:   %.loc28_18.11 => constants.%inst.splice_block.426619.11
// CHECK:STDOUT:   %.loc28_18.12 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- fail_todo_conditional_arm_not_copied.carbon = $fail_todo_conditional_arm_not_copied
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %pattern_type.9a5: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt: %pattern_type.9a5 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.51d: type = pattern_type %T [template]
// CHECK:STDOUT:   %a.param_patt.c99: %pattern_type.51d = ref_param_pattern [template]
// CHECK:STDOUT:   %a.patt.989: %pattern_type.51d = wrapper_binding_pattern a, %a.param_patt.c99 [template]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %.6951bd.1: type = type_of_inst @Template.%.loc19_22.3 [template]
// CHECK:STDOUT:   %.e6bb03.1: %.6951bd.1 = splice_inst @Template.%.loc19_22.3 [template]
// CHECK:STDOUT:   %.5e1a30.1: type = type_of_inst @Template.%.loc19_28.4 [template]
// CHECK:STDOUT:   %.03fafa.1: %.5e1a30.1 = splice_inst @Template.%.loc19_28.4 [template]
// CHECK:STDOUT:   %require_complete.ee8: <witness> = require_complete_type %.5e1a30.1 [template]
// CHECK:STDOUT:   %.70372d.1: %.5e1a30.1 = splice_inst @Template.%.loc19_28.7 [template]
// CHECK:STDOUT:   %.a9d2bf.1: %empty_tuple.type = splice_inst @Template.%.loc19_16.2 [template]
// CHECK:STDOUT:   %.6951bd.2: type = type_of_inst @Template.%.loc19_36.3 [template]
// CHECK:STDOUT:   %.e6bb03.2: %.6951bd.2 = splice_inst @Template.%.loc19_36.3 [template]
// CHECK:STDOUT:   %.5e1a30.2: type = type_of_inst @Template.%.loc19_42.3 [template]
// CHECK:STDOUT:   %.03fafa.2: %.5e1a30.2 = splice_inst @Template.%.loc19_42.3 [template]
// CHECK:STDOUT:   %.70372d.2: %.5e1a30.1 = splice_inst @Template.%.loc19_30.3 [template]
// CHECK:STDOUT:   %.a9d2bf.2: %empty_tuple.type = splice_inst @Template.%.loc19_30.5 [template]
// CHECK:STDOUT:   %.3a2: type = type_of_inst @Template.%.loc19_44.3 [template]
// CHECK:STDOUT:   %.662: %.3a2 = splice_inst @Template.%.loc19_44.3 [template]
// CHECK:STDOUT:   %.b33: type = type_of_inst @Template.%.loc19_48.3 [template]
// CHECK:STDOUT:   %.124: %.b33 = splice_inst @Template.%.loc19_48.3 [template]
// CHECK:STDOUT:   %.ac3: bool = splice_inst @Template.%.loc19_49.3 [template]
// CHECK:STDOUT:   %.dca: %empty_tuple.type = splice_inst @Template.%.loc19_49.5 [template]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %pattern_type.bbc: type = pattern_type %C [concrete]
// CHECK:STDOUT:   %.265: type = custom_layout_type {size=1, align=1} [concrete]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness %.265 [concrete]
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
// CHECK:STDOUT:     %.5de772.2: %C = splice_block %.0e52d5.1 {
// CHECK:STDOUT:       %.d6b7d5.1: ref %C = temporary %.1260e6.1, %.f75c64.2
// CHECK:STDOUT:       %.0e52d5.1: %C = acquire_value %.d6b7d5.1
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.6: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %C.Ok.cpp_overload_set.type: type = cpp_overload_set_type @C.Ok.cpp_overload_set [concrete]
// CHECK:STDOUT:   %C.Ok.cpp_overload_set.value: %C.Ok.cpp_overload_set.type = cpp_overload_set_value @C.Ok.cpp_overload_set [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.7: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.edc: <bound method> = splice_block %bound_method {
// CHECK:STDOUT:       %.489: %C = specific_inst @Template.%.loc19_11, @Template(%C)
// CHECK:STDOUT:       %Ok.ref: %C.Ok.cpp_overload_set.type = name_ref Ok, imports.%C.Ok.cpp_overload_set.value [concrete = %C.Ok.cpp_overload_set.value]
// CHECK:STDOUT:       %bound_method: <bound method> = bound_method %.489, %Ok.ref
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ptr.bb2: type = ptr_type bool [concrete]
// CHECK:STDOUT:   %Ok__carbon_thunk.type: type = fn_type @Ok__carbon_thunk [concrete]
// CHECK:STDOUT:   %Ok__carbon_thunk: %Ok__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.8: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.812: init bool = splice_block %.78f {
// CHECK:STDOUT:       %.eed: ref bool = temporary_storage
// CHECK:STDOUT:       %addr.478: %ptr.bb2 = addr_of %.eed
// CHECK:STDOUT:       %Ok__carbon_thunk.call: init %empty_tuple.type = call imports.%Ok__carbon_thunk.decl(%.489, %addr.478)
// CHECK:STDOUT:       %.78f: init bool to %.eed = mark_in_place_init %Ok__carbon_thunk.call
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.9: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ecd: init bool = splice_block %.812 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.10: <instruction> = inst_value [concrete] {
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
// CHECK:STDOUT:   %C.Ok.cpp_overload_set.value: %C.Ok.cpp_overload_set.type = cpp_overload_set_value @C.Ok.cpp_overload_set [concrete = constants.%C.Ok.cpp_overload_set.value]
// CHECK:STDOUT:   %Ok__carbon_thunk.decl: %Ok__carbon_thunk.type = fn_decl @Ok__carbon_thunk [concrete = constants.%Ok__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Template(%T.loc17_23.2: type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %.loc19_22.3: <instruction> = access_member_action %T.ref.loc19_21, Make [template]
// CHECK:STDOUT:   %.loc19_22.4: type = type_of_inst %.loc19_22.3 [template = %.loc19_22.4 (constants.%.6951bd.1)]
// CHECK:STDOUT:   %.loc19_22.5: @Template.%.loc19_22.4 (%.6951bd.1) = splice_inst %.loc19_22.3 [template = %.loc19_22.5 (constants.%.e6bb03.1)]
// CHECK:STDOUT:   %.loc19_28.4: <instruction> = call_action (%.loc19_22.2), false [template]
// CHECK:STDOUT:   %.loc19_28.5: type = type_of_inst %.loc19_28.4 [template = %.loc19_28.5 (constants.%.5e1a30.1)]
// CHECK:STDOUT:   %.loc19_28.6: @Template.%.loc19_28.5 (%.5e1a30.1) = splice_inst %.loc19_28.4 [template = %.loc19_28.6 (constants.%.03fafa.1)]
// CHECK:STDOUT:   %require_complete.loc19: <witness> = require_complete_type %.loc19_28.5 [template = %require_complete.loc19 (constants.%require_complete.ee8)]
// CHECK:STDOUT:   %.loc19_28.7: <instruction> = convert_to_value_action %.loc19_28.2, %.loc19_28.5 [template]
// CHECK:STDOUT:   %.loc19_28.8: @Template.%.loc19_28.5 (%.5e1a30.1) = splice_inst %.loc19_28.7 [template = %.loc19_28.8 (constants.%.70372d.1)]
// CHECK:STDOUT:   %.loc19_16.2: <instruction> = destroy_temporaries_action (%.loc19_28.7, %.loc19_28.4, %.loc19_22.3), %.loc19_28.5 [template]
// CHECK:STDOUT:   %.loc19_16.3: %empty_tuple.type = splice_inst %.loc19_16.2 [template = %.loc19_16.3 (constants.%.a9d2bf.1)]
// CHECK:STDOUT:   %.loc19_36.3: <instruction> = access_member_action %T.ref.loc19_35, Make [template]
// CHECK:STDOUT:   %.loc19_36.4: type = type_of_inst %.loc19_36.3 [template = %.loc19_36.4 (constants.%.6951bd.2)]
// CHECK:STDOUT:   %.loc19_36.5: @Template.%.loc19_36.4 (%.6951bd.2) = splice_inst %.loc19_36.3 [template = %.loc19_36.5 (constants.%.e6bb03.2)]
// CHECK:STDOUT:   %.loc19_42.3: <instruction> = call_action (%.loc19_36.2), false [template]
// CHECK:STDOUT:   %.loc19_42.4: type = type_of_inst %.loc19_42.3 [template = %.loc19_42.4 (constants.%.5e1a30.2)]
// CHECK:STDOUT:   %.loc19_42.5: @Template.%.loc19_42.4 (%.5e1a30.2) = splice_inst %.loc19_42.3 [template = %.loc19_42.5 (constants.%.03fafa.2)]
// CHECK:STDOUT:   %.loc19_30.3: <instruction> = convert_to_value_action %.loc19_42.2, %.loc19_28.5 [template]
// CHECK:STDOUT:   %.loc19_30.4: @Template.%.loc19_28.5 (%.5e1a30.1) = splice_inst %.loc19_30.3 [template = %.loc19_30.4 (constants.%.70372d.2)]
// CHECK:STDOUT:   %.loc19_30.5: <instruction> = destroy_temporaries_action (%.loc19_30.3, %.loc19_42.3, %.loc19_36.3), %.loc19_28.5 [template]
// CHECK:STDOUT:   %.loc19_30.6: %empty_tuple.type = splice_inst %.loc19_30.5 [template = %.loc19_30.6 (constants.%.a9d2bf.2)]
// CHECK:STDOUT:   %.loc19_44.3: <instruction> = access_member_action %.loc19_11, Ok [template]
// CHECK:STDOUT:   %.loc19_44.4: type = type_of_inst %.loc19_44.3 [template = %.loc19_44.4 (constants.%.3a2)]
// CHECK:STDOUT:   %.loc19_44.5: @Template.%.loc19_44.4 (%.3a2) = splice_inst %.loc19_44.3 [template = %.loc19_44.5 (constants.%.662)]
// CHECK:STDOUT:   %.loc19_48.3: <instruction> = call_action (%.loc19_44.2), false [template]
// CHECK:STDOUT:   %.loc19_48.4: type = type_of_inst %.loc19_48.3 [template = %.loc19_48.4 (constants.%.b33)]
// CHECK:STDOUT:   %.loc19_48.5: @Template.%.loc19_48.4 (%.b33) = splice_inst %.loc19_48.3 [template = %.loc19_48.5 (constants.%.124)]
// CHECK:STDOUT:   %.loc19_49.3: <instruction> = convert_action %.loc19_48.2, bool, element10 [template]
// CHECK:STDOUT:   %.loc19_49.4: bool = splice_inst %.loc19_49.3 [template = %.loc19_49.4 (constants.%.ac3)]
// CHECK:STDOUT:   %.loc19_49.5: <instruction> = destroy_temporaries_action (%.loc19_49.3, %.loc19_48.3, %.loc19_44.3), invalid [template]
// CHECK:STDOUT:   %.loc19_49.6: %empty_tuple.type = splice_inst %.loc19_49.5 [template = %.loc19_49.6 (constants.%.dca)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: ref @Template.%T.loc17_23.1 (%T), %b.param: bool) -> out %return.param: bool {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %b.ref: bool = name_ref b, %b
// CHECK:STDOUT:     if %b.ref br !if.expr.then else br !if.expr.else
// CHECK:STDOUT:
// CHECK:STDOUT:   !if.expr.then:
// CHECK:STDOUT:     %T.ref.loc19_21: type = name_ref T, %T.loc17_23.2 [template = %T.loc17_23.1 (constants.%T)]
// CHECK:STDOUT:     %.loc19_22.1: type = type_of_inst %.loc19_22.3 [template = %.loc19_22.4 (constants.%.6951bd.1)]
// CHECK:STDOUT:     %.loc19_22.2: @Template.%.loc19_22.4 (%.6951bd.1) = splice_inst %.loc19_22.3 [template = %.loc19_22.5 (constants.%.e6bb03.1)]
// CHECK:STDOUT:     %.loc19_28.1: type = type_of_inst %.loc19_28.4 [template = %.loc19_28.5 (constants.%.5e1a30.1)]
// CHECK:STDOUT:     %.loc19_28.2: @Template.%.loc19_28.5 (%.5e1a30.1) = splice_inst %.loc19_28.4 [template = %.loc19_28.6 (constants.%.03fafa.1)]
// CHECK:STDOUT:     %.loc19_28.3: @Template.%.loc19_28.5 (%.5e1a30.1) = splice_inst %.loc19_28.7 [template = %.loc19_28.8 (constants.%.70372d.1)]
// CHECK:STDOUT:     %.loc19_16.1: %empty_tuple.type = splice_inst %.loc19_16.2 [template = %.loc19_16.3 (constants.%.a9d2bf.1)]
// CHECK:STDOUT:     br !if.expr.result(%.loc19_28.3)
// CHECK:STDOUT:
// CHECK:STDOUT:   !if.expr.else:
// CHECK:STDOUT:     %T.ref.loc19_35: type = name_ref T, %T.loc17_23.2 [template = %T.loc17_23.1 (constants.%T)]
// CHECK:STDOUT:     %.loc19_36.1: type = type_of_inst %.loc19_36.3 [template = %.loc19_36.4 (constants.%.6951bd.2)]
// CHECK:STDOUT:     %.loc19_36.2: @Template.%.loc19_36.4 (%.6951bd.2) = splice_inst %.loc19_36.3 [template = %.loc19_36.5 (constants.%.e6bb03.2)]
// CHECK:STDOUT:     %.loc19_42.1: type = type_of_inst %.loc19_42.3 [template = %.loc19_42.4 (constants.%.5e1a30.2)]
// CHECK:STDOUT:     %.loc19_42.2: @Template.%.loc19_42.4 (%.5e1a30.2) = splice_inst %.loc19_42.3 [template = %.loc19_42.5 (constants.%.03fafa.2)]
// CHECK:STDOUT:     %.loc19_30.1: @Template.%.loc19_28.5 (%.5e1a30.1) = splice_inst %.loc19_30.3 [template = %.loc19_30.4 (constants.%.70372d.2)]
// CHECK:STDOUT:     %.loc19_30.2: %empty_tuple.type = splice_inst %.loc19_30.5 [template = %.loc19_30.6 (constants.%.a9d2bf.2)]
// CHECK:STDOUT:     br !if.expr.result(%.loc19_30.1)
// CHECK:STDOUT:
// CHECK:STDOUT:   !if.expr.result:
// CHECK:STDOUT:     %.loc19_11: @Template.%.loc19_28.5 (%.5e1a30.1) = block_arg !if.expr.result
// CHECK:STDOUT:     %.loc19_44.1: type = type_of_inst %.loc19_44.3 [template = %.loc19_44.4 (constants.%.3a2)]
// CHECK:STDOUT:     %.loc19_44.2: @Template.%.loc19_44.4 (%.3a2) = splice_inst %.loc19_44.3 [template = %.loc19_44.5 (constants.%.662)]
// CHECK:STDOUT:     %.loc19_48.1: type = type_of_inst %.loc19_48.3 [template = %.loc19_48.4 (constants.%.b33)]
// CHECK:STDOUT:     %.loc19_48.2: @Template.%.loc19_48.4 (%.b33) = splice_inst %.loc19_48.3 [template = %.loc19_48.5 (constants.%.124)]
// CHECK:STDOUT:     %.loc19_49.1: bool = splice_inst %.loc19_49.3 [template = %.loc19_49.4 (constants.%.ac3)]
// CHECK:STDOUT:     %.loc19_49.2: %empty_tuple.type = splice_inst %.loc19_49.5 [template = %.loc19_49.6 (constants.%.dca)]
// CHECK:STDOUT:     return %.loc19_49.1
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Template(constants.%T) {
// CHECK:STDOUT:   %T.patt.loc17_23.2 => constants.%T.patt
// CHECK:STDOUT:   %T.loc17_23.1 => constants.%T
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.51d
// CHECK:STDOUT:   %a.param_patt.loc17_43.2 => constants.%a.param_patt.c99
// CHECK:STDOUT:   %a.patt.loc17_43.2 => constants.%a.patt.989
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Template(constants.%C) {
// CHECK:STDOUT:   %T.patt.loc17_23.2 => constants.%T.patt
// CHECK:STDOUT:   %T.loc17_23.1 => constants.%C
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.bbc
// CHECK:STDOUT:   %a.param_patt.loc17_43.2 => constants.%a.param_patt.500
// CHECK:STDOUT:   %a.patt.loc17_43.2 => constants.%a.patt.80b
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc17 => constants.%complete_type
// CHECK:STDOUT:   %.loc19_22.3 => constants.%inst.name_ref.426619.1
// CHECK:STDOUT:   %.loc19_22.4 => constants.%C.Make.cpp_overload_set.type
// CHECK:STDOUT:   %.loc19_22.5 => constants.%C.Make.cpp_overload_set.value
// CHECK:STDOUT:   %.loc19_28.4 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc19_28.5 => constants.%C
// CHECK:STDOUT:   %.loc19_28.6 => <not constant>
// CHECK:STDOUT:   %require_complete.loc19 => constants.%complete_type
// CHECK:STDOUT:   %.loc19_28.7 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc19_28.8 => <not constant>
// CHECK:STDOUT:   %.loc19_16.2 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc19_16.3 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc19_36.3 => constants.%inst.name_ref.426619.2
// CHECK:STDOUT:   %.loc19_36.4 => constants.%C.Make.cpp_overload_set.type
// CHECK:STDOUT:   %.loc19_36.5 => constants.%C.Make.cpp_overload_set.value
// CHECK:STDOUT:   %.loc19_42.3 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc19_42.4 => constants.%C
// CHECK:STDOUT:   %.loc19_42.5 => <not constant>
// CHECK:STDOUT:   %.loc19_30.3 => constants.%inst.splice_block.426619.5
// CHECK:STDOUT:   %.loc19_30.4 => <not constant>
// CHECK:STDOUT:   %.loc19_30.5 => constants.%inst.splice_block.426619.6
// CHECK:STDOUT:   %.loc19_30.6 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc19_44.3 => constants.%inst.splice_block.426619.7
// CHECK:STDOUT:   %.loc19_44.4 => <bound method>
// CHECK:STDOUT:   %.loc19_44.5 => <not constant>
// CHECK:STDOUT:   %.loc19_48.3 => constants.%inst.splice_block.426619.8
// CHECK:STDOUT:   %.loc19_48.4 => bool
// CHECK:STDOUT:   %.loc19_48.5 => <not constant>
// CHECK:STDOUT:   %.loc19_49.3 => constants.%inst.splice_block.426619.9
// CHECK:STDOUT:   %.loc19_49.4 => <not constant>
// CHECK:STDOUT:   %.loc19_49.5 => constants.%inst.splice_block.426619.10
// CHECK:STDOUT:   %.loc19_49.6 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- todo_pack_expansion_not_destroyed.carbon = $todo_pack_expansion_not_destroyed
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
// CHECK:STDOUT:   %assoc0.2e6: %HasV.assoc_type = assoc_entity element0, @HasV.WithSelf.%HasV.WithSelf.V.decl [concrete]
// CHECK:STDOUT:   %HasV.impl_witness: <witness> = impl_witness @i32.as.HasV.impl.%HasV.impl_witness_table [concrete]
// CHECK:STDOUT:   %HasV.facet: %HasV.type = facet_value %i32, (%HasV.impl_witness) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %pattern_type.9a5: type = pattern_type type [concrete]
// CHECK:STDOUT:   %.4ee9: Core.IntLiteral = pack_index [symbolic]
// CHECK:STDOUT:   %Consume.type: type = fn_type @Consume [concrete]
// CHECK:STDOUT:   %Consume: %Consume.type = struct_value () [concrete]
// CHECK:STDOUT:   %U.patt.3a0592.1: %pattern_type.9a5 = symbolic_binding_pattern U, 0, template [template]
// CHECK:STDOUT:   %U.67db0b.1: type = symbolic_binding U, 0, template [template]
// CHECK:STDOUT:   %arity.patt.94a: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 1 [symbolic]
// CHECK:STDOUT:   %arity.d23: Core.IntLiteral = symbolic_binding <pack arity>, 1 [symbolic]
// CHECK:STDOUT:   %pack_type.0f8: type = pack_type %HasV.type, %arity.d23 [symbolic]
// CHECK:STDOUT:   %pattern_type.dbb: type = pattern_type %pack_type.0f8 [symbolic]
// CHECK:STDOUT:   %T.patt.f44: %pattern_type.dbb = symbolic_binding_pattern T, 2 [symbolic]
// CHECK:STDOUT:   %T.c2e: %pack_type.0f8 = symbolic_binding T, 2 [symbolic]
// CHECK:STDOUT:   %.934: %pattern_type.dbb = pack_expansion_pattern %T.patt.f44, %arity.patt.94a [symbolic]
// CHECK:STDOUT:   %pattern_type.51d1c4.1: type = pattern_type %U.67db0b.1 [template]
// CHECK:STDOUT:   %u.param_patt.5e6: %pattern_type.51d1c4.1 = ref_param_pattern [template]
// CHECK:STDOUT:   %u.patt.c4b: %pattern_type.51d1c4.1 = wrapper_binding_pattern u, %u.param_patt.5e6 [template]
// CHECK:STDOUT:   %.e2c: %HasV.type = pack_element %T.c2e, %.4ee9 [symbolic]
// CHECK:STDOUT:   %as_type.0a3: type = facet_access_type %.e2c [symbolic]
// CHECK:STDOUT:   %pack_type.c70: type = pack_type %T.c2e, %arity.d23 [symbolic]
// CHECK:STDOUT:   %pattern_type.e1a: type = pattern_type %pack_type.c70 [symbolic]
// CHECK:STDOUT:   %x.param_patt.740: %pattern_type.e1a = value_param_pattern [symbolic]
// CHECK:STDOUT:   %x.patt.dd8: %pattern_type.e1a = wrapper_binding_pattern x, %x.param_patt.740 [symbolic]
// CHECK:STDOUT:   %.9ce: %pattern_type.e1a = pack_expansion_pattern %x.patt.dd8, invalid [symbolic]
// CHECK:STDOUT:   %.695: type = type_of_inst @Pack.%.loc28_16.3 [template]
// CHECK:STDOUT:   %.e6b: %.695 = splice_inst @Pack.%.loc28_16.3 [template]
// CHECK:STDOUT:   %.5e1: type = type_of_inst @Pack.%.loc28_22.3 [template]
// CHECK:STDOUT:   %.03f: %.5e1 = splice_inst @Pack.%.loc28_22.3 [template]
// CHECK:STDOUT:   %.1c31c2.1: type = type_of_inst @Pack.%.loc28_23.3 [template]
// CHECK:STDOUT:   %.3a7b25.1: %.1c31c2.1 = splice_inst @Pack.%.loc28_23.3 [template]
// CHECK:STDOUT:   %.c54775.1: type = type_of_inst @Pack.%.loc28_28.3 [template]
// CHECK:STDOUT:   %.4247b2.1: %.c54775.1 = splice_inst @Pack.%.loc28_28.3 [template]
// CHECK:STDOUT:   %require_complete.7b8: <witness> = require_complete_type %as_type.0a3 [symbolic]
// CHECK:STDOUT:   %HasV.WithSelf.V.type.658: type = fn_type @HasV.WithSelf.V, @HasV.WithSelf(%.e2c) [symbolic]
// CHECK:STDOUT:   %HasV.lookup_impl_witness.011: <witness> = lookup_impl_witness %.e2c, @HasV [symbolic]
// CHECK:STDOUT:   %.012: type = fn_type_with_self_type %HasV.WithSelf.V.type.658, %.e2c [symbolic]
// CHECK:STDOUT:   %impl.elem0.2e9: %.012 = impl_witness_access %HasV.lookup_impl_witness.011, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.946: <specific function> = specific_impl_function %impl.elem0.2e9, @HasV.WithSelf.V(%.e2c) [symbolic]
// CHECK:STDOUT:   %.446: type = type_of_inst @Pack.%.loc28_41.4 [template]
// CHECK:STDOUT:   %.a96: %.446 = splice_inst @Pack.%.loc28_41.4 [template]
// CHECK:STDOUT:   %require_complete.3b7: <witness> = require_complete_type %.446 [template]
// CHECK:STDOUT:   %.9a6: %.446 = splice_inst @Pack.%.loc28_41.7 [template]
// CHECK:STDOUT:   %.1c31c2.2: type = type_of_inst @Pack.%.loc29_11.3 [template]
// CHECK:STDOUT:   %.3a7b25.2: %.1c31c2.2 = splice_inst @Pack.%.loc29_11.3 [template]
// CHECK:STDOUT:   %.c54775.2: type = type_of_inst @Pack.%.loc29_16.4 [template]
// CHECK:STDOUT:   %.4247b2.2: %.c54775.2 = splice_inst @Pack.%.loc29_16.4 [template]
// CHECK:STDOUT:   %.fa9: %empty_tuple.type = splice_inst @Pack.%.loc29_16.7 [template]
// CHECK:STDOUT:   %.8f9: Core.Form = init_form %.c54775.2 [template]
// CHECK:STDOUT:   %pattern_type.f15: type = pattern_type %.c54775.2 [template]
// CHECK:STDOUT:   %return.param_patt.ad4: %pattern_type.f15 = out_param_pattern [template]
// CHECK:STDOUT:   %return.patt.2b9: %pattern_type.f15 = return_slot_pattern %return.param_patt.ad4, %.c54775.2 [template]
// CHECK:STDOUT:   %require_complete.804: <witness> = require_complete_type %.c54775.2 [template]
// CHECK:STDOUT:   %tuple.type.f7a: type = tuple_type (<instruction>) [concrete]
// CHECK:STDOUT:   %.9cc: %.c54775.2 = splice_inst @Pack.%tuple.elem0 [template]
// CHECK:STDOUT:   %.6a9: %empty_tuple.type = splice_inst @Pack.%.loc29_17.6 [template]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %pattern_type.bbc: type = pattern_type %C [concrete]
// CHECK:STDOUT:   %.265: type = custom_layout_type {size=1, align=1} [concrete]
// CHECK:STDOUT:   %complete_type.d47: <witness> = complete_type_witness %.265 [concrete]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %pack_type.c7c: type = pack_type %HasV.type, %int_2.ecc [concrete]
// CHECK:STDOUT:   %.5d4b: %pack_type.c7c = pack_value (%HasV.facet, %HasV.facet) [concrete]
// CHECK:STDOUT:   %pattern_type.fd8: type = pattern_type %pack_type.c7c [concrete]
// CHECK:STDOUT:   %T.patt.220: %pattern_type.fd8 = symbolic_binding_pattern T, 2 [symbolic]
// CHECK:STDOUT:   %.0ea: %pattern_type.fd8 = pack_expansion_pattern %T.patt.220, %arity.patt.94a [symbolic]
// CHECK:STDOUT:   %u.param_patt.123: %pattern_type.bbc = ref_param_pattern [concrete]
// CHECK:STDOUT:   %u.patt.cc7: %pattern_type.bbc = wrapper_binding_pattern u, %u.param_patt.123 [concrete]
// CHECK:STDOUT:   %.4ee1: %HasV.type = pack_element %.5d4b, %.4ee9 [symbolic]
// CHECK:STDOUT:   %as_type.910: type = facet_access_type %.4ee1 [symbolic]
// CHECK:STDOUT:   %pack_type.d65: type = pack_type %.5d4b, %int_2.ecc [concrete]
// CHECK:STDOUT:   %pattern_type.257: type = pattern_type %pack_type.d65 [concrete]
// CHECK:STDOUT:   %x.param_patt.0d6: %pattern_type.257 = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.73c: %pattern_type.257 = wrapper_binding_pattern x, %x.param_patt.0d6 [concrete]
// CHECK:STDOUT:   %.13f: %pattern_type.257 = pack_expansion_pattern %x.patt.73c, invalid [concrete]
// CHECK:STDOUT:   %complete_type.8a0: <witness> = complete_type_witness %pack_type.d65 [concrete]
// CHECK:STDOUT:   %C.Make.cpp_overload_set.type: type = cpp_overload_set_type @C.Make.cpp_overload_set [concrete]
// CHECK:STDOUT:   %C.Make.cpp_overload_set.value: %C.Make.cpp_overload_set.type = cpp_overload_set_value @C.Make.cpp_overload_set [concrete]
// CHECK:STDOUT:   %inst.name_ref.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %Make.ref.3618b0.1: %C.Make.cpp_overload_set.type = name_ref Make, imports.%C.Make.cpp_overload_set.value [concrete = %C.Make.cpp_overload_set.value]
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
// CHECK:STDOUT:     %.6ddfb9.1: <bound method> = splice_block %bound_method.1dae5e.3 {
// CHECK:STDOUT:       %.d6b7d5.3: ref %C = temporary %.1260e6.3, %.f75c64.1
// CHECK:STDOUT:       %Get.ref.687ad4.6: %C.Get.cpp_overload_set.type = name_ref Get, imports.%C.Get.cpp_overload_set.value [concrete = %C.Get.cpp_overload_set.value]
// CHECK:STDOUT:       %bound_method.1dae5e.3: <bound method> = bound_method %.d6b7d5.3, %Get.ref.687ad4.6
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
// CHECK:STDOUT:   %require_complete.49b: <witness> = require_complete_type %as_type.910 [symbolic]
// CHECK:STDOUT:   %HasV.WithSelf.V.type.be6: type = fn_type @HasV.WithSelf.V, @HasV.WithSelf(%.4ee1) [symbolic]
// CHECK:STDOUT:   %.d14: type = fn_type_with_self_type %HasV.WithSelf.V.type.be6, %.4ee1 [symbolic]
// CHECK:STDOUT:   %HasV.lookup_impl_witness.524: <witness> = lookup_impl_witness %.4ee1, @HasV [symbolic]
// CHECK:STDOUT:   %impl.elem0.36e: %.d14 = impl_witness_access %HasV.lookup_impl_witness.524, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.98b: <specific function> = specific_impl_function %impl.elem0.36e, @HasV.WithSelf.V(%.4ee1) [symbolic]
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.5584c6.1: init %empty_tuple.type = splice_block %Consume.call.7847b8.3 {
// CHECK:STDOUT:       %.c4f23f.3: %i32 = value_of_initializer %.238159.1
// CHECK:STDOUT:       %.f3b754.3: %i32 = converted %.238159.1, %.c4f23f.3
// CHECK:STDOUT:       %.9b9537.3: %i32 = value_of_initializer @Pack.%HasV.WithSelf.V.call
// CHECK:STDOUT:       %.8c518e.3: %i32 = converted @Pack.%HasV.WithSelf.V.call, %.9b9537.3
// CHECK:STDOUT:       %Consume.call.7847b8.3: init %empty_tuple.type = call %Consume(%.f3b754.3, %.8c518e.3)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %complete_type.782: <witness> = complete_type_witness %empty_tuple.type [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.5: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ed6903.1: init %empty_tuple.type = splice_block %.5584c6.1 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.6: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.5e82f4.1: <bound method> = splice_block %bound_method.dbcf4c.3 {
// CHECK:STDOUT:       %.ca9eaa.3: ref %C = specific_inst @Pack.%u.ref, @Pack(%C, %int_2.ecc, %.5d4b)
// CHECK:STDOUT:       %Get.ref.687ad4.5: %C.Get.cpp_overload_set.type = name_ref Get, imports.%C.Get.cpp_overload_set.value [concrete = %C.Get.cpp_overload_set.value]
// CHECK:STDOUT:       %bound_method.dbcf4c.3: <bound method> = bound_method %.ca9eaa.3, %Get.ref.687ad4.5
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.7: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.d99664.1: init %i32 = splice_block %Get__carbon_thunk.call.d212d7.3 {
// CHECK:STDOUT:       %.5d482b.3: %C = acquire_value %.ca9eaa.3
// CHECK:STDOUT:       %Get__carbon_thunk.call.d212d7.3: init %i32 = call imports.%Get__carbon_thunk.decl(%.5d482b.3)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.8: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.1: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.9: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.dfa27e.1: init %i32 = splice_block %.d99664.1 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %tuple.24243e.1: %tuple.type.f7a = tuple_value (%inst.splice_block.426619.9) [concrete]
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
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Pack(%U.loc26_19.2: type, %arity.loc26_27.2: Core.IntLiteral, %T.loc26_37.2: @Pack.%pack_type.loc26_37 (%pack_type.0f8)) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %.loc28_16.3: <instruction> = access_member_action %U.ref.loc28, Make [template]
// CHECK:STDOUT:   %.loc28_16.4: type = type_of_inst %.loc28_16.3 [template = %.loc28_16.4 (constants.%.695)]
// CHECK:STDOUT:   %.loc28_16.5: @Pack.%.loc28_16.4 (%.695) = splice_inst %.loc28_16.3 [template = %.loc28_16.5 (constants.%.e6b)]
// CHECK:STDOUT:   %.loc28_22.3: <instruction> = call_action (%.loc28_16.2), false [template]
// CHECK:STDOUT:   %.loc28_22.4: type = type_of_inst %.loc28_22.3 [template = %.loc28_22.4 (constants.%.5e1)]
// CHECK:STDOUT:   %.loc28_22.5: @Pack.%.loc28_22.4 (%.5e1) = splice_inst %.loc28_22.3 [template = %.loc28_22.5 (constants.%.03f)]
// CHECK:STDOUT:   %.loc28_23.3: <instruction> = access_member_action %.loc28_22.2, Get [template]
// CHECK:STDOUT:   %.loc28_23.4: type = type_of_inst %.loc28_23.3 [template = %.loc28_23.4 (constants.%.1c31c2.1)]
// CHECK:STDOUT:   %.loc28_23.5: @Pack.%.loc28_23.4 (%.1c31c2.1) = splice_inst %.loc28_23.3 [template = %.loc28_23.5 (constants.%.3a7b25.1)]
// CHECK:STDOUT:   %.loc28_28.3: <instruction> = call_action (%.loc28_23.2), false [template]
// CHECK:STDOUT:   %.loc28_28.4: type = type_of_inst %.loc28_28.3 [template = %.loc28_28.4 (constants.%.c54775.1)]
// CHECK:STDOUT:   %.loc28_28.5: @Pack.%.loc28_28.4 (%.c54775.1) = splice_inst %.loc28_28.3 [template = %.loc28_28.5 (constants.%.4247b2.1)]
// CHECK:STDOUT:   %require_complete.loc28_31: <witness> = require_complete_type %as_type.loc26_67.1 [symbolic = %require_complete.loc28_31 (constants.%require_complete.7b8)]
// CHECK:STDOUT:   %HasV.WithSelf.V.type: type = fn_type @HasV.WithSelf.V, @HasV.WithSelf(%.loc26_67.2) [symbolic = %HasV.WithSelf.V.type (constants.%HasV.WithSelf.V.type.658)]
// CHECK:STDOUT:   %.loc28_37: type = fn_type_with_self_type %HasV.WithSelf.V.type, %.loc26_67.2 [symbolic = %.loc28_37 (constants.%.012)]
// CHECK:STDOUT:   %HasV.lookup_impl_witness: <witness> = lookup_impl_witness %.loc26_67.2, @HasV [symbolic = %HasV.lookup_impl_witness (constants.%HasV.lookup_impl_witness.011)]
// CHECK:STDOUT:   %impl.elem0.loc28_37.2: @Pack.%.loc28_37 (%.012) = impl_witness_access %HasV.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc28_37.2 (constants.%impl.elem0.2e9)]
// CHECK:STDOUT:   %specific_impl_fn.loc28_37.2: <specific function> = specific_impl_function %impl.elem0.loc28_37.2, @HasV.WithSelf.V(%.loc26_67.2) [symbolic = %specific_impl_fn.loc28_37.2 (constants.%specific_impl_fn.946)]
// CHECK:STDOUT:   %.loc28_41.4: <instruction> = call_action (%Consume.ref, %.loc28_28.2, %HasV.WithSelf.V.call), false [template]
// CHECK:STDOUT:   %.loc28_41.5: type = type_of_inst %.loc28_41.4 [template = %.loc28_41.5 (constants.%.446)]
// CHECK:STDOUT:   %.loc28_41.6: @Pack.%.loc28_41.5 (%.446) = splice_inst %.loc28_41.4 [template = %.loc28_41.6 (constants.%.a96)]
// CHECK:STDOUT:   %require_complete.loc28_41: <witness> = require_complete_type %.loc28_41.5 [template = %require_complete.loc28_41 (constants.%require_complete.3b7)]
// CHECK:STDOUT:   %.loc28_41.7: <instruction> = convert_to_category_action %.loc28_41.2, element9 [template]
// CHECK:STDOUT:   %.loc28_41.8: @Pack.%.loc28_41.5 (%.446) = splice_inst %.loc28_41.7 [template = %.loc28_41.8 (constants.%.9a6)]
// CHECK:STDOUT:   %.loc29_11.3: <instruction> = access_member_action %u.ref, Get [template]
// CHECK:STDOUT:   %.loc29_11.4: type = type_of_inst %.loc29_11.3 [template = %.loc29_11.4 (constants.%.1c31c2.2)]
// CHECK:STDOUT:   %.loc29_11.5: @Pack.%.loc29_11.4 (%.1c31c2.2) = splice_inst %.loc29_11.3 [template = %.loc29_11.5 (constants.%.3a7b25.2)]
// CHECK:STDOUT:   %.loc29_16.4: <instruction> = call_action (%.loc29_11.2), false [template]
// CHECK:STDOUT:   %.loc29_16.5: type = type_of_inst %.loc29_16.4 [template = %.loc29_16.5 (constants.%.c54775.2)]
// CHECK:STDOUT:   %.loc29_16.6: @Pack.%.loc29_16.5 (%.c54775.2) = splice_inst %.loc29_16.4 [template = %.loc29_16.6 (constants.%.4247b2.2)]
// CHECK:STDOUT:   %.loc29_16.7: <instruction> = destroy_temporaries_action (%.loc29_16.4, %.loc29_11.3), invalid [template]
// CHECK:STDOUT:   %.loc29_16.8: %empty_tuple.type = splice_inst %.loc29_16.7 [template = %.loc29_16.8 (constants.%.fa9)]
// CHECK:STDOUT:   %.loc29_16.9: Core.Form = init_form %.loc29_16.5 [template = %.loc29_16.9 (constants.%.8f9)]
// CHECK:STDOUT:   %pattern_type.loc29: type = pattern_type %.loc29_16.5 [template = %pattern_type.loc29 (constants.%pattern_type.f15)]
// CHECK:STDOUT:   %return.param_patt.loc29_16.2: @Pack.%pattern_type.loc29 (%pattern_type.f15) = out_param_pattern [template = %return.param_patt.loc29_16.2 (constants.%return.param_patt.ad4)]
// CHECK:STDOUT:   %return.patt.loc29_16.2: @Pack.%pattern_type.loc29 (%pattern_type.f15) = return_slot_pattern %return.param_patt.loc29_16.2, %.loc29_16.5 [template = %return.patt.loc29_16.2 (constants.%return.patt.2b9)]
// CHECK:STDOUT:   %require_complete.loc29: <witness> = require_complete_type %.loc29_16.5 [template = %require_complete.loc29 (constants.%require_complete.804)]
// CHECK:STDOUT:   %.loc29_17.4: %tuple.type.f7a = initialize_action %.loc29_16.2, %.loc29_16.5, %return.param, none, false [template]
// CHECK:STDOUT:   %tuple.elem0: <instruction> = tuple_access %.loc29_17.4, element0 [template]
// CHECK:STDOUT:   %.loc29_17.5: @Pack.%.loc29_16.5 (%.c54775.2) = splice_inst %tuple.elem0 [template = %.loc29_17.5 (constants.%.9cc)]
// CHECK:STDOUT:   %.loc29_17.6: <instruction> = destroy_temporaries_action (%.loc29_17.4), invalid [template]
// CHECK:STDOUT:   %.loc29_17.7: %empty_tuple.type = splice_inst %.loc29_17.6 [template = %.loc29_17.7 (constants.%.6a9)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%u.param: ref @Pack.%U.loc26_19.1 (%U.67db0b.1), %x.param: @Pack.%pack_type.loc26_65 (%pack_type.c70)) -> out %return.param: @Pack.%.loc29_16.5 (%.c54775.2) [deduced] {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     pack_expansion_statement %arity.loc26_27.2 {
// CHECK:STDOUT:       %Consume.ref: %Consume.type = name_ref Consume, file.%Consume.decl [concrete = constants.%Consume]
// CHECK:STDOUT:       %U.ref.loc28: type = name_ref U, %U.loc26_19.2 [template = %U.loc26_19.1 (constants.%U.67db0b.1)]
// CHECK:STDOUT:       %.loc28_16.1: type = type_of_inst %.loc28_16.3 [template = %.loc28_16.4 (constants.%.695)]
// CHECK:STDOUT:       %.loc28_16.2: @Pack.%.loc28_16.4 (%.695) = splice_inst %.loc28_16.3 [template = %.loc28_16.5 (constants.%.e6b)]
// CHECK:STDOUT:       %.loc28_22.1: type = type_of_inst %.loc28_22.3 [template = %.loc28_22.4 (constants.%.5e1)]
// CHECK:STDOUT:       %.loc28_22.2: @Pack.%.loc28_22.4 (%.5e1) = splice_inst %.loc28_22.3 [template = %.loc28_22.5 (constants.%.03f)]
// CHECK:STDOUT:       %.loc28_23.1: type = type_of_inst %.loc28_23.3 [template = %.loc28_23.4 (constants.%.1c31c2.1)]
// CHECK:STDOUT:       %.loc28_23.2: @Pack.%.loc28_23.4 (%.1c31c2.1) = splice_inst %.loc28_23.3 [template = %.loc28_23.5 (constants.%.3a7b25.1)]
// CHECK:STDOUT:       %.loc28_28.1: type = type_of_inst %.loc28_28.3 [template = %.loc28_28.4 (constants.%.c54775.1)]
// CHECK:STDOUT:       %.loc28_28.2: @Pack.%.loc28_28.4 (%.c54775.1) = splice_inst %.loc28_28.3 [template = %.loc28_28.5 (constants.%.4247b2.1)]
// CHECK:STDOUT:       %x.ref: @Pack.%pack_type.loc26_65 (%pack_type.c70) = name_ref x, %x
// CHECK:STDOUT:       %.loc28_31.1: Core.IntLiteral = pack_index [symbolic = %.loc26_67.1 (constants.%.4ee9)]
// CHECK:STDOUT:       %.loc28_31.2: Core.IntLiteral = pack_index [symbolic = %.loc26_67.1 (constants.%.4ee9)]
// CHECK:STDOUT:       %.loc28_31.3: %HasV.type = pack_element constants.%T.c2e, %.loc28_31.2 [symbolic = %.loc26_67.2 (constants.%.e2c)]
// CHECK:STDOUT:       %as_type.loc28: type = facet_access_type %.loc28_31.3 [symbolic = %as_type.loc26_67.1 (constants.%as_type.0a3)]
// CHECK:STDOUT:       %.loc28_31.4: type = converted %.loc28_31.3, %as_type.loc28 [symbolic = %as_type.loc26_67.1 (constants.%as_type.0a3)]
// CHECK:STDOUT:       %.loc28_31.5: @Pack.%as_type.loc26_67.1 (%as_type.0a3) = pack_element %x.ref, %.loc28_31.1
// CHECK:STDOUT:       %V.ref: %HasV.assoc_type = name_ref V, @HasV.WithSelf.%assoc0 [concrete = constants.%assoc0.2e6]
// CHECK:STDOUT:       %impl.elem0.loc28_37.1: @Pack.%.loc28_37 (%.012) = impl_witness_access constants.%HasV.lookup_impl_witness.011, element0 [symbolic = %impl.elem0.loc28_37.2 (constants.%impl.elem0.2e9)]
// CHECK:STDOUT:       %bound_method.loc28_37: <bound method> = bound_method %.loc28_31.5, %impl.elem0.loc28_37.1
// CHECK:STDOUT:       %.loc28_40.1: %HasV.type = converted constants.%as_type.0a3, constants.%.e2c [symbolic = %.loc26_67.2 (constants.%.e2c)]
// CHECK:STDOUT:       %.loc28_40.2: %HasV.type = converted constants.%as_type.0a3, constants.%.e2c [symbolic = %.loc26_67.2 (constants.%.e2c)]
// CHECK:STDOUT:       %specific_impl_fn.loc28_37.1: <specific function> = specific_impl_function %impl.elem0.loc28_37.1, @HasV.WithSelf.V(constants.%.e2c) [symbolic = %specific_impl_fn.loc28_37.2 (constants.%specific_impl_fn.946)]
// CHECK:STDOUT:       %bound_method.loc28_40: <bound method> = bound_method %.loc28_31.5, %specific_impl_fn.loc28_37.1
// CHECK:STDOUT:       %HasV.WithSelf.V.call: init %i32 = call %bound_method.loc28_40(%.loc28_31.5)
// CHECK:STDOUT:       %.loc28_41.1: type = type_of_inst %.loc28_41.4 [template = %.loc28_41.5 (constants.%.446)]
// CHECK:STDOUT:       %.loc28_41.2: @Pack.%.loc28_41.5 (%.446) = splice_inst %.loc28_41.4 [template = %.loc28_41.6 (constants.%.a96)]
// CHECK:STDOUT:       %.loc28_41.3: @Pack.%.loc28_41.5 (%.446) = splice_inst %.loc28_41.7 [template = %.loc28_41.8 (constants.%.9a6)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %u.ref: ref @Pack.%U.loc26_19.1 (%U.67db0b.1) = name_ref u, %u
// CHECK:STDOUT:     %.loc29_11.1: type = type_of_inst %.loc29_11.3 [template = %.loc29_11.4 (constants.%.1c31c2.2)]
// CHECK:STDOUT:     %.loc29_11.2: @Pack.%.loc29_11.4 (%.1c31c2.2) = splice_inst %.loc29_11.3 [template = %.loc29_11.5 (constants.%.3a7b25.2)]
// CHECK:STDOUT:     %.loc29_16.1: type = type_of_inst %.loc29_16.4 [template = %.loc29_16.5 (constants.%.c54775.2)]
// CHECK:STDOUT:     %.loc29_16.2: @Pack.%.loc29_16.5 (%.c54775.2) = splice_inst %.loc29_16.4 [template = %.loc29_16.6 (constants.%.4247b2.2)]
// CHECK:STDOUT:     %.loc29_17.1: @Pack.%.loc29_16.5 (%.c54775.2) = splice_block %.loc29_17.2 [template = %.loc29_17.5 (constants.%.9cc)] {
// CHECK:STDOUT:       %.loc29_17.2: @Pack.%.loc29_16.5 (%.c54775.2) = splice_inst %tuple.elem0 [template = %.loc29_17.5 (constants.%.9cc)]
// CHECK:STDOUT:       %.loc29_17.3: %empty_tuple.type = splice_inst %.loc29_17.6 [template = %.loc29_17.7 (constants.%.6a9)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %.loc29_16.3: %empty_tuple.type = splice_inst %.loc29_16.7 [template = %.loc29_16.8 (constants.%.fa9)]
// CHECK:STDOUT:     return %.loc29_17.1 to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Pack(constants.%U.67db0b.1, constants.%arity.d23, constants.%T.c2e) {
// CHECK:STDOUT:   %U.patt.loc26_19.2 => constants.%U.patt.3a0592.1
// CHECK:STDOUT:   %U.loc26_19.1 => constants.%U.67db0b.1
// CHECK:STDOUT:   %arity.patt.loc26_27.2 => constants.%arity.patt.94a
// CHECK:STDOUT:   %arity.loc26_27.1 => constants.%arity.d23
// CHECK:STDOUT:   %pack_type.loc26_37 => constants.%pack_type.0f8
// CHECK:STDOUT:   %pattern_type.loc26_37 => constants.%pattern_type.dbb
// CHECK:STDOUT:   %T.patt.loc26_37.2 => constants.%T.patt.f44
// CHECK:STDOUT:   %T.loc26_37.1 => constants.%T.c2e
// CHECK:STDOUT:   %.loc26_27.2 => constants.%.934
// CHECK:STDOUT:   %pattern_type.loc26_50 => constants.%pattern_type.51d1c4.1
// CHECK:STDOUT:   %u.param_patt.loc26_50.2 => constants.%u.param_patt.5e6
// CHECK:STDOUT:   %u.patt.loc26_50.2 => constants.%u.patt.c4b
// CHECK:STDOUT:   %.loc26_67.1 => constants.%.4ee9
// CHECK:STDOUT:   %.loc26_67.2 => constants.%.e2c
// CHECK:STDOUT:   %as_type.loc26_67.1 => constants.%as_type.0a3
// CHECK:STDOUT:   %pack_type.loc26_65 => constants.%pack_type.c70
// CHECK:STDOUT:   %pattern_type.loc26_65 => constants.%pattern_type.e1a
// CHECK:STDOUT:   %x.param_patt.loc26_65.2 => constants.%x.param_patt.740
// CHECK:STDOUT:   %x.patt.loc26_65.2 => constants.%x.patt.dd8
// CHECK:STDOUT:   %.loc26_55.2 => constants.%.9ce
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Pack(constants.%C, constants.%int_2.ecc, constants.%.5d4b) {
// CHECK:STDOUT:   %U.patt.loc26_19.2 => constants.%U.patt.3a0592.1
// CHECK:STDOUT:   %U.loc26_19.1 => constants.%C
// CHECK:STDOUT:   %arity.patt.loc26_27.2 => constants.%arity.patt.94a
// CHECK:STDOUT:   %arity.loc26_27.1 => constants.%int_2.ecc
// CHECK:STDOUT:   %pack_type.loc26_37 => constants.%pack_type.c7c
// CHECK:STDOUT:   %pattern_type.loc26_37 => constants.%pattern_type.fd8
// CHECK:STDOUT:   %T.patt.loc26_37.2 => constants.%T.patt.220
// CHECK:STDOUT:   %T.loc26_37.1 => constants.%.5d4b
// CHECK:STDOUT:   %.loc26_27.2 => constants.%.0ea
// CHECK:STDOUT:   %pattern_type.loc26_50 => constants.%pattern_type.bbc
// CHECK:STDOUT:   %u.param_patt.loc26_50.2 => constants.%u.param_patt.123
// CHECK:STDOUT:   %u.patt.loc26_50.2 => constants.%u.patt.cc7
// CHECK:STDOUT:   %.loc26_67.1 => constants.%.4ee9
// CHECK:STDOUT:   %.loc26_67.2 => constants.%.4ee1
// CHECK:STDOUT:   %as_type.loc26_67.1 => constants.%as_type.910
// CHECK:STDOUT:   %pack_type.loc26_65 => constants.%pack_type.d65
// CHECK:STDOUT:   %pattern_type.loc26_65 => constants.%pattern_type.257
// CHECK:STDOUT:   %x.param_patt.loc26_65.2 => constants.%x.param_patt.0d6
// CHECK:STDOUT:   %x.patt.loc26_65.2 => constants.%x.patt.73c
// CHECK:STDOUT:   %.loc26_55.2 => constants.%.13f
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc26_50 => constants.%complete_type.d47
// CHECK:STDOUT:   %require_complete.loc26_65 => constants.%complete_type.8a0
// CHECK:STDOUT:   %.loc28_16.3 => constants.%inst.name_ref.426619.1
// CHECK:STDOUT:   %.loc28_16.4 => constants.%C.Make.cpp_overload_set.type
// CHECK:STDOUT:   %.loc28_16.5 => constants.%C.Make.cpp_overload_set.value
// CHECK:STDOUT:   %.loc28_22.3 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc28_22.4 => constants.%C
// CHECK:STDOUT:   %.loc28_22.5 => <not constant>
// CHECK:STDOUT:   %.loc28_23.3 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc28_23.4 => <bound method>
// CHECK:STDOUT:   %.loc28_23.5 => <not constant>
// CHECK:STDOUT:   %.loc28_28.3 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc28_28.4 => constants.%i32
// CHECK:STDOUT:   %.loc28_28.5 => <not constant>
// CHECK:STDOUT:   %require_complete.loc28_31 => constants.%require_complete.49b
// CHECK:STDOUT:   %HasV.WithSelf.V.type => constants.%HasV.WithSelf.V.type.be6
// CHECK:STDOUT:   %.loc28_37 => constants.%.d14
// CHECK:STDOUT:   %HasV.lookup_impl_witness => constants.%HasV.lookup_impl_witness.524
// CHECK:STDOUT:   %impl.elem0.loc28_37.2 => constants.%impl.elem0.36e
// CHECK:STDOUT:   %specific_impl_fn.loc28_37.2 => constants.%specific_impl_fn.98b
// CHECK:STDOUT:   %.loc28_41.4 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc28_41.5 => constants.%empty_tuple.type
// CHECK:STDOUT:   %.loc28_41.6 => <not constant>
// CHECK:STDOUT:   %require_complete.loc28_41 => constants.%complete_type.782
// CHECK:STDOUT:   %.loc28_41.7 => constants.%inst.splice_block.426619.5
// CHECK:STDOUT:   %.loc28_41.8 => <not constant>
// CHECK:STDOUT:   %.loc29_11.3 => constants.%inst.splice_block.426619.6
// CHECK:STDOUT:   %.loc29_11.4 => <bound method>
// CHECK:STDOUT:   %.loc29_11.5 => <not constant>
// CHECK:STDOUT:   %.loc29_16.4 => constants.%inst.splice_block.426619.7
// CHECK:STDOUT:   %.loc29_16.5 => constants.%i32
// CHECK:STDOUT:   %.loc29_16.6 => <not constant>
// CHECK:STDOUT:   %.loc29_16.7 => constants.%inst.splice_block.426619.8
// CHECK:STDOUT:   %.loc29_16.8 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc29_16.9 => constants.%.0b3
// CHECK:STDOUT:   %pattern_type.loc29 => constants.%pattern_type.d94
// CHECK:STDOUT:   %return.param_patt.loc29_16.2 => constants.%return.param_patt.299
// CHECK:STDOUT:   %return.patt.loc29_16.2 => constants.%return.patt.6fa
// CHECK:STDOUT:   %require_complete.loc29 => constants.%complete_type.f8a
// CHECK:STDOUT:   %.loc29_17.4 => constants.%tuple.24243e.1
// CHECK:STDOUT:   %tuple.elem0 => constants.%inst.splice_block.426619.9
// CHECK:STDOUT:   %.loc29_17.5 => <not constant>
// CHECK:STDOUT:   %.loc29_17.6 => constants.%inst.splice_block.426619.10
// CHECK:STDOUT:   %.loc29_17.7 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
