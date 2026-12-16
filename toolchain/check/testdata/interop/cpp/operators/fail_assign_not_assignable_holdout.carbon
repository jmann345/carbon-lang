// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/operators/fail_assign_not_assignable_holdout.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/operators/fail_assign_not_assignable_holdout.carbon

// --- fail_template_right_operand.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Cell {
  ~Cell();
  auto operator=(const Cell& other) -> Cell&;
};
''';

// The left operand is known to be `const` when the template is checked; only
// the right operand is template-dependent, and in neither specific does it
// convert to `const Cpp.Cell`.
fn F[template U: type](c: const Cpp.Cell*, src: U) {
  //@dump-sem-ir-begin
  // CHECK:STDERR:        ╭─┤ fail_template_right_operand.carbon:[[@LINE+6]]:3
  // CHECK:STDERR: ->     │   *c = src;
  // CHECK:STDERR:        ·   ━┳
  // CHECK:STDERR:        ·    ┗━━┫ error: expression is not assignable [AssignmentToNonAssignable]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  *c = src;
  //@dump-sem-ir-end
}

fn G(c: const Cpp.Cell*) {
  F(c, true);
  F(c, 1);
}

// --- fail_template_left_operand_initializing_right.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Cell {
  ~Cell();
  auto operator=(const Cell& other) -> Cell&;
};
auto MakeCell() -> Cell;
''';

// The left operand's type is template-dependent, so the assignment is decided
// per specific. The right operand initializes a temporary with a destructor.
fn F[template T: type](p: T*) {
  *p = Cpp.MakeCell();
}

fn G(c: const Cpp.Cell*, d: Cpp.Cell*) {
  // CHECK:STDERR:        ╭─┤ fail_template_left_operand_initializing_right.carbon:[[@LINE+11]]:3
  // CHECK:STDERR:        │   *p = Cpp.MakeCell();
  // CHECK:STDERR:        ·   ─┬
  // CHECK:STDERR:        ·    ╰──┤ expression is not assignable [AssignmentToNonAssignable]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   F(c);
  // CHECK:STDERR:        ·   ┳
  // CHECK:STDERR:        ·   ┗━━┫ error: unable to monomorphize specific `F(const Cpp.Cell)`
  // CHECK:STDERR:        ·      ┃        [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  F(c);
  F(d);
}

// --- fail_recovery_next_statement.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Cell {
  ~Cell();
  auto operator=(const Cell& other) -> Cell&;
};
auto MakeCell() -> Cell;
''';

// After the rejected first assignment, the second one is checked as usual.
fn F(c: const Cpp.Cell*, d: Cpp.Cell*) {
  //@dump-sem-ir-begin
  // CHECK:STDERR:        ╭─┤ fail_recovery_next_statement.carbon:[[@LINE+6]]:3
  // CHECK:STDERR: ->     │   *c = Cpp.MakeCell();
  // CHECK:STDERR:        ·   ━┳
  // CHECK:STDERR:        ·    ┗━━┫ error: expression is not assignable [AssignmentToNonAssignable]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  *c = Cpp.MakeCell();
  *d = Cpp.MakeCell();
  //@dump-sem-ir-end
}

// CHECK:STDOUT: --- fail_template_right_operand.carbon = $fail_template_right_operand
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %pattern_type.9a5: type = pattern_type type [concrete]
// CHECK:STDOUT:   %U.patt: %pattern_type.9a5 = symbolic_binding_pattern U, 0, template [template]
// CHECK:STDOUT:   %U: type = symbolic_binding U, 0, template [template]
// CHECK:STDOUT:   %Cell: type = class_type @Cell [concrete]
// CHECK:STDOUT:   %const: type = const_type %Cell [concrete]
// CHECK:STDOUT:   %ptr: type = ptr_type %const [concrete]
// CHECK:STDOUT:   %pattern_type.51d: type = pattern_type %U [template]
// CHECK:STDOUT:   %src.param_patt.b14: %pattern_type.51d = value_param_pattern [template]
// CHECK:STDOUT:   %src.patt.e98: %pattern_type.51d = wrapper_binding_pattern src, %src.param_patt.b14 [template]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %src.param_patt.e20: %pattern_type.831 = value_param_pattern [concrete]
// CHECK:STDOUT:   %src.patt.430: %pattern_type.831 = wrapper_binding_pattern src, %src.param_patt.e20 [concrete]
// CHECK:STDOUT:   %pattern_type.dc0: type = pattern_type Core.IntLiteral [concrete]
// CHECK:STDOUT:   %src.param_patt.356: %pattern_type.dc0 = value_param_pattern [concrete]
// CHECK:STDOUT:   %src.patt.47e: %pattern_type.dc0 = wrapper_binding_pattern src, %src.param_patt.356 [concrete]
// CHECK:STDOUT:   %complete_type.127: <witness> = complete_type_witness bool [concrete]
// CHECK:STDOUT:   %complete_type.972: <witness> = complete_type_witness Core.IntLiteral [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @F(%U.loc14_16.2: type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%c.param: %ptr, %src.param: @F.%U.loc14_16.1 (%U)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %c.ref: %ptr = name_ref c, %c
// CHECK:STDOUT:     %.loc16: ref %const = deref %c.ref
// CHECK:STDOUT:     %src.ref: @F.%U.loc14_16.1 (%U) = name_ref src, %src
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%U) {
// CHECK:STDOUT:   %U.patt.loc14_16.2 => constants.%U.patt
// CHECK:STDOUT:   %U.loc14_16.1 => constants.%U
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.51d
// CHECK:STDOUT:   %src.param_patt.loc14_47.2 => constants.%src.param_patt.b14
// CHECK:STDOUT:   %src.patt.loc14_47.2 => constants.%src.patt.e98
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(bool) {
// CHECK:STDOUT:   %U.patt.loc14_16.2 => constants.%U.patt
// CHECK:STDOUT:   %U.loc14_16.1 => bool
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.831
// CHECK:STDOUT:   %src.param_patt.loc14_47.2 => constants.%src.param_patt.e20
// CHECK:STDOUT:   %src.patt.loc14_47.2 => constants.%src.patt.430
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.127
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(Core.IntLiteral) {
// CHECK:STDOUT:   %U.patt.loc14_16.2 => constants.%U.patt
// CHECK:STDOUT:   %U.loc14_16.1 => Core.IntLiteral
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.dc0
// CHECK:STDOUT:   %src.param_patt.loc14_47.2 => constants.%src.param_patt.356
// CHECK:STDOUT:   %src.patt.loc14_47.2 => constants.%src.patt.47e
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.972
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- fail_recovery_next_statement.carbon = $fail_recovery_next_statement
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Cell: type = class_type @Cell [concrete]
// CHECK:STDOUT:   %const: type = const_type %Cell [concrete]
// CHECK:STDOUT:   %ptr.c25: type = ptr_type %const [concrete]
// CHECK:STDOUT:   %ptr.d86: type = ptr_type %Cell [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %MakeCell.cpp_overload_set.type: type = cpp_overload_set_type @MakeCell.cpp_overload_set [concrete]
// CHECK:STDOUT:   %MakeCell.cpp_overload_set.value: %MakeCell.cpp_overload_set.type = cpp_overload_set_value @MakeCell.cpp_overload_set [concrete]
// CHECK:STDOUT:   %MakeCell__carbon_thunk.type: type = fn_type @MakeCell__carbon_thunk [concrete]
// CHECK:STDOUT:   %MakeCell__carbon_thunk: %MakeCell__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.type: type = fn_type @operator_Equal__carbon_thunk [concrete]
// CHECK:STDOUT:   %operator_Equal__carbon_thunk: %operator_Equal__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %Cell.cpp_destructor.type: type = fn_type @Cell.cpp_destructor [concrete]
// CHECK:STDOUT:   %Cell.cpp_destructor: %Cell.cpp_destructor.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.fe1: <witness> = custom_witness (%Cell.cpp_destructor), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.712: %SubobjectDestroy.type = facet_value %Cell, (%custom_witness.fe1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.71d: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.712) [concrete]
// CHECK:STDOUT:   %Destroy.facet: %Destroy.type = facet_value %Cell, (%DestroyImpl.impl_witness.71d, %custom_witness.fe1) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .Cell = %Cell.decl
// CHECK:STDOUT:     .MakeCell = %MakeCell.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Cell.decl: type = class_decl @Cell [concrete = constants.%Cell] {} {}
// CHECK:STDOUT:   %MakeCell.cpp_overload_set.value: %MakeCell.cpp_overload_set.type = cpp_overload_set_value @MakeCell.cpp_overload_set [concrete = constants.%MakeCell.cpp_overload_set.value]
// CHECK:STDOUT:   %MakeCell__carbon_thunk.decl: %MakeCell__carbon_thunk.type = fn_decl @MakeCell__carbon_thunk [concrete = constants.%MakeCell__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.decl: %operator_Equal__carbon_thunk.type = fn_decl @operator_Equal__carbon_thunk [concrete = constants.%operator_Equal__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%c.param: %ptr.c25, %d.param: %ptr.d86) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %c.ref: %ptr.c25 = name_ref c, %c
// CHECK:STDOUT:   %.loc15_3: ref %const = deref %c.ref
// CHECK:STDOUT:   %Cpp.ref.loc15: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %MakeCell.ref.loc15: %MakeCell.cpp_overload_set.type = name_ref MakeCell, imports.%MakeCell.cpp_overload_set.value [concrete = constants.%MakeCell.cpp_overload_set.value]
// CHECK:STDOUT:   %.loc15_21.1: ref %Cell = temporary_storage
// CHECK:STDOUT:   %addr.loc15: %ptr.d86 = addr_of %.loc15_21.1
// CHECK:STDOUT:   %MakeCell__carbon_thunk.call.loc15: init %empty_tuple.type = call imports.%MakeCell__carbon_thunk.decl(%addr.loc15)
// CHECK:STDOUT:   %.loc15_21.2: init %Cell to %.loc15_21.1 = mark_in_place_init %MakeCell__carbon_thunk.call.loc15
// CHECK:STDOUT:   %d.ref: %ptr.d86 = name_ref d, %d
// CHECK:STDOUT:   %.loc16_3: ref %Cell = deref %d.ref
// CHECK:STDOUT:   %Cpp.ref.loc16: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %MakeCell.ref.loc16: %MakeCell.cpp_overload_set.type = name_ref MakeCell, imports.%MakeCell.cpp_overload_set.value [concrete = constants.%MakeCell.cpp_overload_set.value]
// CHECK:STDOUT:   %.loc16_21.1: ref %Cell = temporary_storage
// CHECK:STDOUT:   %addr.loc16_21: %ptr.d86 = addr_of %.loc16_21.1
// CHECK:STDOUT:   %MakeCell__carbon_thunk.call.loc16: init %empty_tuple.type = call imports.%MakeCell__carbon_thunk.decl(%addr.loc16_21)
// CHECK:STDOUT:   %.loc16_21.2: init %Cell to %.loc16_21.1 = mark_in_place_init %MakeCell__carbon_thunk.call.loc16
// CHECK:STDOUT:   %.loc16_21.3: ref %Cell = temporary %.loc16_21.1, %.loc16_21.2
// CHECK:STDOUT:   %.loc16_21.4: %Cell = acquire_value %.loc16_21.3
// CHECK:STDOUT:   %.loc16_21.5: ref %Cell = value_as_ref %.loc16_21.4
// CHECK:STDOUT:   %addr.loc16_6: %ptr.d86 = addr_of %.loc16_21.5
// CHECK:STDOUT:   %.loc16_6.1: %ptr.c25 = as_compatible %addr.loc16_6
// CHECK:STDOUT:   %.loc16_6.2: %ptr.c25 = converted %addr.loc16_6, %.loc16_6.1
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.call: ref %Cell = call imports.%operator_Equal__carbon_thunk.decl(%.loc16_3, %.loc16_6.2)
// CHECK:STDOUT:   %Destroy.facet.loc16_21.1: %Destroy.type = facet_value constants.%Cell, (constants.%DestroyImpl.impl_witness.71d, constants.%custom_witness.fe1) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc16_21.6: %Destroy.type = converted constants.%Cell, %Destroy.facet.loc16_21.1 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %Destroy.facet.loc16_21.2: %Destroy.type = facet_value constants.%Cell, (constants.%DestroyImpl.impl_witness.71d, constants.%custom_witness.fe1) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc16_21.7: %Destroy.type = converted constants.%Cell, %Destroy.facet.loc16_21.2 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc16_21.3)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
