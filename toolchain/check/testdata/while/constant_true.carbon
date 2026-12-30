// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/bool.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/while/constant_true.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/while/constant_true.carbon

// --- return_only.carbon
library "[[@TEST_NAME]]";

fn Cond() -> bool;

// The loop only ends by returning, so no `return` is needed after it.
//@dump-sem-ir-begin
fn ReturnOnly() -> bool {
  while (true) {
    if (Cond()) {
      return true;
    }
  }
}
//@dump-sem-ir-end

// --- not_false.carbon
library "[[@TEST_NAME]]";

fn Cond() -> bool;

// Any condition whose constant value is `true` counts.
fn NotFalse() -> bool {
  while (not false) {
    if (Cond()) {
      return true;
    }
  }
}

// --- break.carbon
library "[[@TEST_NAME]]";

fn Cond() -> bool;
fn F();

// The exit is made by the first `break`, and code after the loop runs.
//@dump-sem-ir-begin
fn Break() -> bool {
  while (true) {
    if (Cond()) {
      break;
    }
    if (Cond()) {
      continue;
    }
    if (Cond()) {
      break;
    }
  }
  F();
  return false;
}
//@dump-sem-ir-end

// --- irrefutable_while_let.carbon
library "[[@TEST_NAME]]";

fn Cond() -> bool;

// The test of a pattern that always matches is the constant `true`.
fn IrrefutableWhileLet() -> bool {
  // CHECK:STDERR:        ╭─┤ irrefutable_while_let.carbon:[[@LINE+7]]:10
  // CHECK:STDERR: ->     │   while (let b: bool = Cond()) {
  // CHECK:STDERR:        ·          ━┳━
  // CHECK:STDERR:        ·           ┗━━┫ warning: pattern always matches, so this binding cannot fail
  // CHECK:STDERR:        ·              ┃          [IrrefutablePatternAlwaysMatches]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  while (let b: bool = Cond()) {
    if (b) {
      return true;
    }
  }
}

// --- nested.carbon
library "[[@TEST_NAME]]";

fn Cond() -> bool;

// A `break` of the inner loop does not make the outer loop's exit reachable.
fn Nested() -> bool {
  while (true) {
    while (true) {
      if (Cond()) {
        break;
      }
    }
    if (Cond()) {
      return true;
    }
  }
}

// --- unreachable_break.carbon
library "[[@TEST_NAME]]";

fn Cond() -> bool;

// A `break` that cannot be reached does not make the exit reachable.
fn UnreachableBreak() -> bool {
  while (true) {
    return true;
    break;
  }
}

// --- fail_break_missing_return.carbon
library "[[@TEST_NAME]]";

fn Cond() -> bool;

fn BreakMissingReturn() -> bool {
  while (true) {
    if (Cond()) {
      break;
    }
  }
// CHECK:STDERR:        ╭─┤ fail_break_missing_return.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ }
// CHECK:STDERR:        · ┳
// CHECK:STDERR:        · ┗━━┫ error: missing `return` at end of function with declared return type
// CHECK:STDERR:        ·    ┃        [MissingReturnStatement]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
}

// --- fail_break_under_if_false.carbon
library "[[@TEST_NAME]]";

fn Cond() -> bool;

// `if` does not look at its condition, so a `break` under `if (false)` makes
// the exit reachable.
fn BreakUnderIfFalse() -> bool {
  while (true) {
    if (false) {
      break;
    }
    if (Cond()) {
      return true;
    }
  }
// CHECK:STDERR:        ╭─┤ fail_break_under_if_false.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ }
// CHECK:STDERR:        · ┳
// CHECK:STDERR:        · ┗━━┫ error: missing `return` at end of function with declared return type
// CHECK:STDERR:        ·    ┃        [MissingReturnStatement]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
}

// --- fail_false_missing_return.carbon
library "[[@TEST_NAME]]";

fn FalseMissingReturn() -> bool {
  while (false) {
    return true;
  }
// CHECK:STDERR:        ╭─┤ fail_false_missing_return.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ }
// CHECK:STDERR:        · ┳
// CHECK:STDERR:        · ┗━━┫ error: missing `return` at end of function with declared return type
// CHECK:STDERR:        ·    ┃        [MissingReturnStatement]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
}

// --- fail_symbolic_missing_return.carbon
library "[[@TEST_NAME]]";

// A condition that is only known once the function is specialized does not
// count.
fn SymbolicMissingReturn[B: bool]() -> bool {
  while (B) {
    return true;
  }
// CHECK:STDERR:        ╭─┤ fail_symbolic_missing_return.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ }
// CHECK:STDERR:        · ┳
// CHECK:STDERR:        · ┗━━┫ error: missing `return` at end of function with declared return type
// CHECK:STDERR:        ·    ┃        [MissingReturnStatement]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
}

// --- short_circuit.carbon
library "[[@TEST_NAME]]";

// `and` and `or` of constants are constant too.
fn ShortCircuit() -> bool {
  while (true and true) {
    return true;
  }
}

// CHECK:STDOUT: --- return_only.carbon = $return_only
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.f34: Core.Form = init_form bool [concrete]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %return.param_patt.5a1: %pattern_type.831 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.c0c: %pattern_type.831 = return_slot_pattern %return.param_patt.5a1, bool [concrete]
// CHECK:STDOUT:   %Cond.type: type = fn_type @Cond [concrete]
// CHECK:STDOUT:   %Cond: %Cond.type = struct_value () [concrete]
// CHECK:STDOUT:   %ReturnOnly.type: type = fn_type @ReturnOnly [concrete]
// CHECK:STDOUT:   %ReturnOnly: %ReturnOnly.type = struct_value () [concrete]
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.d17: <witness> = impl_witness imports.%Copy.impl_witness_table.99c [concrete]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value bool, (%Copy.impl_witness.d17) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.8ad: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [concrete]
// CHECK:STDOUT:   %.690: type = fn_type_with_self_type %Copy.WithSelf.Op.type.8ad, %Copy.facet [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.type: type = fn_type @bool.as.Copy.impl.Op [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op: %bool.as.Copy.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.bound: <bound method> = bound_method %true, %bool.as.Copy.impl.Op [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.613: %bool.as.Copy.impl.Op.type = import_ref Core//prelude/parts/copy, loc{{\d+_\d+}}, loaded [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %Copy.impl_witness_table.99c = impl_witness_table (%Core.import_ref.613), @bool.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %ReturnOnly.decl: %ReturnOnly.type = fn_decl @ReturnOnly [concrete = constants.%ReturnOnly] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc7_20.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc7_20.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc7_20.2: Core.Form = init_form %.loc7_20.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param0
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @ReturnOnly() -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   br !while.cond
// CHECK:STDOUT:
// CHECK:STDOUT: !while.cond:
// CHECK:STDOUT:   %true.loc8: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:   br !while.body
// CHECK:STDOUT:
// CHECK:STDOUT: !while.body:
// CHECK:STDOUT:   %Cond.ref: %Cond.type = name_ref Cond, file.%Cond.decl [concrete = constants.%Cond]
// CHECK:STDOUT:   %Cond.call: init bool = call %Cond.ref()
// CHECK:STDOUT:   %.loc9_15.1: bool = value_of_initializer %Cond.call
// CHECK:STDOUT:   %.loc9_15.2: bool = converted %Cond.call, %.loc9_15.1
// CHECK:STDOUT:   if %.loc9_15.2 br !if.then else br !if.else
// CHECK:STDOUT:
// CHECK:STDOUT: !if.then:
// CHECK:STDOUT:   %true.loc10: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:   %impl.elem0: %.690 = impl_witness_access constants.%Copy.impl_witness.d17, element0 [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %true.loc10, %impl.elem0 [concrete = constants.%bool.as.Copy.impl.Op.bound]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.call: init bool = call %bound_method(%true.loc10) [concrete = constants.%true]
// CHECK:STDOUT:   return %bool.as.Copy.impl.Op.call
// CHECK:STDOUT:
// CHECK:STDOUT: !if.else:
// CHECK:STDOUT:   br !while.cond
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9(%self.param: ref bool) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- break.carbon = $break
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.f34: Core.Form = init_form bool [concrete]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %return.param_patt.5a1: %pattern_type.831 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.c0c: %pattern_type.831 = return_slot_pattern %return.param_patt.5a1, bool [concrete]
// CHECK:STDOUT:   %Cond.type: type = fn_type @Cond [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Cond: %Cond.type = struct_value () [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %Break.type: type = fn_type @Break [concrete]
// CHECK:STDOUT:   %Break: %Break.type = struct_value () [concrete]
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete]
// CHECK:STDOUT:   %false: bool = bool_literal false [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.d17: <witness> = impl_witness imports.%Copy.impl_witness_table.99c [concrete]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value bool, (%Copy.impl_witness.d17) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.8ad: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [concrete]
// CHECK:STDOUT:   %.690: type = fn_type_with_self_type %Copy.WithSelf.Op.type.8ad, %Copy.facet [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.type: type = fn_type @bool.as.Copy.impl.Op [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op: %bool.as.Copy.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.bound: <bound method> = bound_method %false, %bool.as.Copy.impl.Op [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.613: %bool.as.Copy.impl.Op.type = import_ref Core//prelude/parts/copy, loc{{\d+_\d+}}, loaded [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %Copy.impl_witness_table.99c = impl_witness_table (%Core.import_ref.613), @bool.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Break.decl: %Break.type = fn_decl @Break [concrete = constants.%Break] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc8_15.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc8_15.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc8_15.2: Core.Form = init_form %.loc8_15.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param0
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Break() -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   br !while.cond
// CHECK:STDOUT:
// CHECK:STDOUT: !while.cond:
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:   br !while.body
// CHECK:STDOUT:
// CHECK:STDOUT: !while.body:
// CHECK:STDOUT:   %Cond.ref.loc10: %Cond.type = name_ref Cond, file.%Cond.decl [concrete = constants.%Cond]
// CHECK:STDOUT:   %Cond.call.loc10: init bool = call %Cond.ref.loc10()
// CHECK:STDOUT:   %.loc10_15.1: bool = value_of_initializer %Cond.call.loc10
// CHECK:STDOUT:   %.loc10_15.2: bool = converted %Cond.call.loc10, %.loc10_15.1
// CHECK:STDOUT:   if %.loc10_15.2 br !if.then.loc10 else br !if.else.loc10
// CHECK:STDOUT:
// CHECK:STDOUT: !if.then.loc10:
// CHECK:STDOUT:   br !while.done
// CHECK:STDOUT:
// CHECK:STDOUT: !if.else.loc10:
// CHECK:STDOUT:   %Cond.ref.loc13: %Cond.type = name_ref Cond, file.%Cond.decl [concrete = constants.%Cond]
// CHECK:STDOUT:   %Cond.call.loc13: init bool = call %Cond.ref.loc13()
// CHECK:STDOUT:   %.loc13_15.1: bool = value_of_initializer %Cond.call.loc13
// CHECK:STDOUT:   %.loc13_15.2: bool = converted %Cond.call.loc13, %.loc13_15.1
// CHECK:STDOUT:   if %.loc13_15.2 br !if.then.loc13 else br !if.else.loc13
// CHECK:STDOUT:
// CHECK:STDOUT: !if.then.loc13:
// CHECK:STDOUT:   br !while.cond
// CHECK:STDOUT:
// CHECK:STDOUT: !if.else.loc13:
// CHECK:STDOUT:   %Cond.ref.loc16: %Cond.type = name_ref Cond, file.%Cond.decl [concrete = constants.%Cond]
// CHECK:STDOUT:   %Cond.call.loc16: init bool = call %Cond.ref.loc16()
// CHECK:STDOUT:   %.loc16_15.1: bool = value_of_initializer %Cond.call.loc16
// CHECK:STDOUT:   %.loc16_15.2: bool = converted %Cond.call.loc16, %.loc16_15.1
// CHECK:STDOUT:   if %.loc16_15.2 br !if.then.loc16 else br !if.else.loc16
// CHECK:STDOUT:
// CHECK:STDOUT: !if.then.loc16:
// CHECK:STDOUT:   br !while.done
// CHECK:STDOUT:
// CHECK:STDOUT: !if.else.loc16:
// CHECK:STDOUT:   br !while.cond
// CHECK:STDOUT:
// CHECK:STDOUT: !while.done:
// CHECK:STDOUT:   %F.ref: %F.type = name_ref F, file.%F.decl [concrete = constants.%F]
// CHECK:STDOUT:   %F.call: init %empty_tuple.type = call %F.ref()
// CHECK:STDOUT:   %false: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:   %impl.elem0: %.690 = impl_witness_access constants.%Copy.impl_witness.d17, element0 [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %false, %impl.elem0 [concrete = constants.%bool.as.Copy.impl.Op.bound]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.call: init bool = call %bound_method(%false) [concrete = constants.%false]
// CHECK:STDOUT:   return %bool.as.Copy.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10(%self.param: ref bool) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc20(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
