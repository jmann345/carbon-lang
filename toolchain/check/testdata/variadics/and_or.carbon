// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/primitives.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/variadics/and_or.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/variadics/and_or.carbon

// `...and` and `...or` evaluate their operand for each element while the result
// can still change (docs/design/variadics.md, "Execution Semantics").

// --- and.carbon
library "[[@TEST_NAME]]";

fn Check(b: bool) -> bool { return b; }

//@dump-sem-ir-begin
fn All(... each b: bool) -> bool { return ...and Check(each b); }
//@dump-sem-ir-end

fn Call() -> bool { return All(true, false, true); }

// --- or.carbon
library "[[@TEST_NAME]]";

fn Any(... each b: bool) -> bool { return ...or each b; }

fn Call() -> bool { return Any() or Any(false, true); }

// --- operand_of_and.carbon
library "[[@TEST_NAME]]";

fn F(x: bool, ... each b: bool) -> bool { return x and ...and each b; }

// --- statement.carbon
library "[[@TEST_NAME]]";

fn Check(b: bool) -> bool { return b; }

fn F(... each b: bool) {
  // `...and` starts an expression statement, not a statement expansion.
  ...and Check(each b);
  ...or Check(each b);
}

// --- generic_pack.carbon
library "[[@TEST_NAME]]";

interface Truthy { fn Get(self) -> bool; }
impl bool as Truthy { fn Get(self) -> bool { return self; } }
class C {}
impl C as Truthy { fn Get(unused self) -> bool { return false; } }

fn AllTruthy[... each T: Truthy](... each x: each T) -> bool {
  return ...and each x.Get();
}

fn Call(c: C) -> bool { return AllTruthy(true, c); }

// --- fail_no_each_name.carbon
library "[[@TEST_NAME]]";

// CHECK:STDERR:        ╭─┤ fail_no_each_name.carbon:[[@LINE+8]]:48
// CHECK:STDERR: ->     │ fn F(... unused each b: bool) -> bool { return ...and true; }
// CHECK:STDERR:        ·                                                ┳━━
// CHECK:STDERR:        ·                                                ┗━━┫ error: pack expansion does
// CHECK:STDERR:        ·                                                   ┃        not use any each-name
// CHECK:STDERR:        ·                                                   ┃        [PackExpansionWithoutEachName]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F(... unused each b: bool) -> bool { return ...and true; }

// --- fail_not_bool.carbon
library "[[@TEST_NAME]]";

class C {}

// CHECK:STDERR:        ╭─┤ fail_not_bool.carbon:[[@LINE+9]]:38
// CHECK:STDERR: ->     │ fn F(... each c: C) -> bool { return ...or each c; }
// CHECK:STDERR:        ·                                      ┳━━━━━━━━━━━
// CHECK:STDERR:        ·                                      ┗━━┫ error: cannot implicitly convert
// CHECK:STDERR:        ·                                         ┃        expression of type `C` to
// CHECK:STDERR:        ·                                         ┃        `bool`
// CHECK:STDERR:        ·                                         ┃        [ConversionFailure]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F(... each c: C) -> bool { return ...or each c; }

// --- fail_nested.carbon
library "[[@TEST_NAME]]";

fn G(unused b: bool) {}

fn F(... each b: bool) {
  // CHECK:STDERR:        ╭─┤ fail_nested.carbon:[[@LINE+8]]:9
  // CHECK:STDERR: ->     │   ... G(...and each b);
  // CHECK:STDERR:        ·   ─┬─   ━┳━
  // CHECK:STDERR:        ·    │     ┗━━┫ error: pack expansion cannot contain another pack expansion
  // CHECK:STDERR:        ·    │        ┃        [NestedPackExpansion]
  // CHECK:STDERR:        ·    ╰──────────┤ enclosing pack expansion is here [EnclosingPackExpansion]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  ... G(...and each b);
}

// --- fail_todo_file_scope.carbon
library "[[@TEST_NAME]]";

// CHECK:STDERR:        ╭─┤ fail_todo_file_scope.carbon:[[@LINE+8]]:15
// CHECK:STDERR: ->     │ let b: bool = ...and true;
// CHECK:STDERR:        ·               ┳━━
// CHECK:STDERR:        ·               ┗━━┫ error: semantics TODO:
// CHECK:STDERR:        ·                  ┃        ``...and` or `...or` outside a function`
// CHECK:STDERR:        ·                  ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
let b: bool = ...and true;

// CHECK:STDOUT: --- and.carbon = $and
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %.f34: Core.Form = init_form bool [concrete]
// CHECK:STDOUT:   %return.param_patt.5a1: %pattern_type.831 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.c0c: %pattern_type.831 = return_slot_pattern %return.param_patt.5a1, bool [concrete]
// CHECK:STDOUT:   %Check.type: type = fn_type @Check [concrete]
// CHECK:STDOUT:   %Check: %Check.type = struct_value () [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.9c1: <witness> = impl_witness imports.%Copy.impl_witness_table.296 [concrete]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value bool, (%Copy.impl_witness.9c1) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.93a: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [concrete]
// CHECK:STDOUT:   %.41c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.93a, %Copy.facet [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.type: type = fn_type @bool.as.Copy.impl.Op [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op: %bool.as.Copy.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.dc0: type = pattern_type Core.IntLiteral [concrete]
// CHECK:STDOUT:   %arity.patt: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %pack_type.092: type = pack_type bool, %arity [symbolic]
// CHECK:STDOUT:   %pattern_type.601: type = pattern_type %pack_type.092 [symbolic]
// CHECK:STDOUT:   %b.param_patt.b72: %pattern_type.601 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %b.patt.c13: %pattern_type.601 = wrapper_binding_pattern b, %b.param_patt.b72 [symbolic]
// CHECK:STDOUT:   %.835: %pattern_type.601 = pack_expansion_pattern %b.patt.c13, %arity.patt [symbolic]
// CHECK:STDOUT:   %All.type: type = fn_type @All [concrete]
// CHECK:STDOUT:   %All: %All.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.7b2: <witness> = require_complete_type %pack_type.092 [symbolic]
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.bound: <bound method> = bound_method %true, %bool.as.Copy.impl.Op [concrete]
// CHECK:STDOUT:   %.4ee: Core.IntLiteral = pack_index [symbolic]
// CHECK:STDOUT:   %int_3: Core.IntLiteral = int_value 3 [concrete]
// CHECK:STDOUT:   %pack_type.e2a: type = pack_type bool, %int_3 [concrete]
// CHECK:STDOUT:   %pattern_type.33a: type = pattern_type %pack_type.e2a [concrete]
// CHECK:STDOUT:   %b.param_patt.5a6: %pattern_type.33a = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.1c6: %pattern_type.33a = wrapper_binding_pattern b, %b.param_patt.5a6 [concrete]
// CHECK:STDOUT:   %.24f: %pattern_type.33a = pack_expansion_pattern %b.patt.1c6, %arity.patt [symbolic]
// CHECK:STDOUT:   %complete_type.a78: <witness> = complete_type_witness %pack_type.e2a [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.9c3: %bool.as.Copy.impl.Op.type = import_ref Core//prelude/parts/copy, loc{{\d+_\d+}}, loaded [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %Copy.impl_witness_table.296 = impl_witness_table (%Core.import_ref.9c3), @bool.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %All.decl: %All.type = fn_decl @All [concrete = constants.%All] {
// CHECK:STDOUT:     %arity.patt.loc6_8.1: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc6_8.2 (constants.%arity.patt)]
// CHECK:STDOUT:     %b.param_patt.loc6_18.1: @All.%pattern_type (%pattern_type.601) = value_param_pattern [symbolic = %b.param_patt.loc6_18.2 (constants.%b.param_patt.b72)]
// CHECK:STDOUT:     %b.patt.loc6_18.1: @All.%pattern_type (%pattern_type.601) = wrapper_binding_pattern b, %b.param_patt.loc6_18.1 [symbolic = %b.patt.loc6_18.2 (constants.%b.patt.c13)]
// CHECK:STDOUT:     %.loc6_8.1: @All.%pattern_type (%pattern_type.601) = pack_expansion_pattern %b.patt.loc6_18.1, %arity.patt.loc6_8.1 [symbolic = %.loc6_8.2 (constants.%.835)]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc6_29.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc6_29.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc6_29.2: Core.Form = init_form %.loc6_29.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %arity.loc6_8.2: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc6_8.1 (constants.%arity)]
// CHECK:STDOUT:     %b.param: @All.%pack_type (%pack_type.092) = value_param call_param0
// CHECK:STDOUT:     %.loc6_20: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %b: @All.%pack_type (%pack_type.092) = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param1
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @All(%arity.loc6_8.2: Core.IntLiteral) {
// CHECK:STDOUT:   %arity.patt.loc6_8.2: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc6_8.2 (constants.%arity.patt)]
// CHECK:STDOUT:   %arity.loc6_8.1: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc6_8.1 (constants.%arity)]
// CHECK:STDOUT:   %pack_type: type = pack_type bool, %arity.loc6_8.1 [symbolic = %pack_type (constants.%pack_type.092)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %pack_type [symbolic = %pattern_type (constants.%pattern_type.601)]
// CHECK:STDOUT:   %b.param_patt.loc6_18.2: @All.%pattern_type (%pattern_type.601) = value_param_pattern [symbolic = %b.param_patt.loc6_18.2 (constants.%b.param_patt.b72)]
// CHECK:STDOUT:   %b.patt.loc6_18.2: @All.%pattern_type (%pattern_type.601) = wrapper_binding_pattern b, %b.param_patt.loc6_18.2 [symbolic = %b.patt.loc6_18.2 (constants.%b.patt.c13)]
// CHECK:STDOUT:   %.loc6_8.2: @All.%pattern_type (%pattern_type.601) = pack_expansion_pattern %b.patt.loc6_18.2, %arity.patt.loc6_8.2 [symbolic = %.loc6_8.2 (constants.%.835)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %pack_type [symbolic = %require_complete (constants.%require_complete.7b2)]
// CHECK:STDOUT:   %.loc6_56.3: Core.IntLiteral = pack_index [symbolic = %.loc6_56.3 (constants.%.4ee)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%b.param: @All.%pack_type (%pack_type.092)) -> out %return.param: bool {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %true: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:     %impl.elem0.loc6_43.1: %.41c = impl_witness_access constants.%Copy.impl_witness.9c1, element0 [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:     %bound_method.loc6_43.1: <bound method> = bound_method %true, %impl.elem0.loc6_43.1 [concrete = constants.%bool.as.Copy.impl.Op.bound]
// CHECK:STDOUT:     %bool.as.Copy.impl.Op.call.loc6_43.1: init bool = call %bound_method.loc6_43.1(%true) [concrete = constants.%true]
// CHECK:STDOUT:     %var: ref bool = var_storage invalid
// CHECK:STDOUT:     assign %var, %bool.as.Copy.impl.Op.call.loc6_43.1
// CHECK:STDOUT:     pack_expansion_statement %arity.loc6_8.2 {
// CHECK:STDOUT:       %.loc6_43.2: bool = acquire_value %var
// CHECK:STDOUT:       if %.loc6_43.2 br !.loc6_43.1 else br !.loc6_43.2
// CHECK:STDOUT:
// CHECK:STDOUT:     !.loc6_43.1:
// CHECK:STDOUT:       %Check.ref: %Check.type = name_ref Check, file.%Check.decl [concrete = constants.%Check]
// CHECK:STDOUT:       %b.ref: @All.%pack_type (%pack_type.092) = name_ref b, %b
// CHECK:STDOUT:       %.loc6_56.1: Core.IntLiteral = pack_index [symbolic = %.loc6_56.3 (constants.%.4ee)]
// CHECK:STDOUT:       %.loc6_56.2: bool = pack_element %b.ref, %.loc6_56.1
// CHECK:STDOUT:       %Check.call: init bool = call %Check.ref(%.loc6_56.2)
// CHECK:STDOUT:       %.loc6_43.3: bool = value_of_initializer %Check.call
// CHECK:STDOUT:       %.loc6_43.4: bool = converted %Check.call, %.loc6_43.3
// CHECK:STDOUT:       assign %var, %.loc6_43.4
// CHECK:STDOUT:       br !.loc6_43.2
// CHECK:STDOUT:
// CHECK:STDOUT:     !.loc6_43.2:
// CHECK:STDOUT:       pack_expansion_next
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %.loc6_43.1: bool = acquire_value %var
// CHECK:STDOUT:     %impl.elem0.loc6_43.2: %.41c = impl_witness_access constants.%Copy.impl_witness.9c1, element0 [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:     %bound_method.loc6_43.2: <bound method> = bound_method %.loc6_43.1, %impl.elem0.loc6_43.2
// CHECK:STDOUT:     %bool.as.Copy.impl.Op.call.loc6_43.2: init bool = call %bound_method.loc6_43.2(%.loc6_43.1)
// CHECK:STDOUT:     return %bool.as.Copy.impl.Op.call.loc6_43.2
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc6(%self.param: ref bool) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @All(constants.%arity) {
// CHECK:STDOUT:   %arity.patt.loc6_8.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc6_8.1 => constants.%arity
// CHECK:STDOUT:   %pack_type => constants.%pack_type.092
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.601
// CHECK:STDOUT:   %b.param_patt.loc6_18.2 => constants.%b.param_patt.b72
// CHECK:STDOUT:   %b.patt.loc6_18.2 => constants.%b.patt.c13
// CHECK:STDOUT:   %.loc6_8.2 => constants.%.835
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @All(constants.%int_3) {
// CHECK:STDOUT:   %arity.patt.loc6_8.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc6_8.1 => constants.%int_3
// CHECK:STDOUT:   %pack_type => constants.%pack_type.e2a
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.33a
// CHECK:STDOUT:   %b.param_patt.loc6_18.2 => constants.%b.param_patt.5a6
// CHECK:STDOUT:   %b.patt.loc6_18.2 => constants.%b.patt.1c6
// CHECK:STDOUT:   %.loc6_8.2 => constants.%.24f
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.a78
// CHECK:STDOUT:   %.loc6_56.3 => constants.%.4ee
// CHECK:STDOUT: }
// CHECK:STDOUT:
