// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/patterns/import_expression.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/patterns/import_expression.carbon

// --- match_in_generic.carbon

library "[[@TEST_NAME]]";

choice Slot(T: Core.Copy & Core.Destroy) {
  Full(value: T),
  Empty
}

fn IsSeven[T: Core.Copy & Core.Destroy](row: (Slot(T), i32)) -> bool {
  match (row) {
    case (_: Slot(T), 3 + 4) => { return true; }
    default => { return false; }
  }
}

// --- import_match_in_generic.carbon

library "[[@TEST_NAME]]";

import library "match_in_generic";

//@dump-sem-ir-begin
fn Call(row: (Slot(bool), i32)) -> bool {
  return IsSeven(row);
}
//@dump-sem-ir-end

// --- fail_todo_expression_in_parameter.carbon

library "[[@TEST_NAME]]";

// CHECK:STDERR:        ╭─┤ fail_todo_expression_in_parameter.carbon:[[@LINE+6]]:6
// CHECK:STDERR: ->     │ fn F(5, unused b: i32) {}
// CHECK:STDERR:        ·      ┳
// CHECK:STDERR:        ·      ┗━━┫ error: semantics TODO: `expression pattern` [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F(5, unused b: i32) {}
// CHECK:STDERR:        ╭─┤ fail_todo_expression_in_parameter.carbon:[[@LINE+7]]:22
// CHECK:STDERR: ->     │ fn G((unused a: i32, 5)) {}
// CHECK:STDERR:        ·                      ┳
// CHECK:STDERR:        ·                      ┗━━┫ error: semantics TODO: `expression pattern`
// CHECK:STDERR:        ·                         ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn G((unused a: i32, 5)) {}
// CHECK:STDERR:        ╭─┤ fail_todo_expression_in_parameter.carbon:[[@LINE+32]]:12
// CHECK:STDERR: ->     │ fn H({.a = 5}, unused b: i32) {}
// CHECK:STDERR:        ·            ┳
// CHECK:STDERR:        ·            ┗━━┫ error: semantics TODO: `expression pattern` [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╷ ╭── imported from: fail_todo_import_expression.carbon [InImport]
// CHECK:STDERR:        ├─┤ fail_todo_expression_in_parameter.carbon:[[@LINE-16]]:6
// CHECK:STDERR: ->     │ fn F(5, unused b: i32) {}
// CHECK:STDERR:        ·      ┳
// CHECK:STDERR:        ·      ┗━━┫ error: semantics TODO: `expression pattern` [SemanticsTodo]
// CHECK:STDERR:        ·      ╰────┤ initializing function parameter [InCallToFunctionParam]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╷ ╭── imported from: fail_todo_import_expression.carbon [InImport]
// CHECK:STDERR:        ├─┤ fail_todo_expression_in_parameter.carbon:[[@LINE-16]]:22
// CHECK:STDERR: ->     │ fn G((unused a: i32, 5)) {}
// CHECK:STDERR:        ·      ─────────┬──────┳─
// CHECK:STDERR:        ·               │      ┗━━┫ error: semantics TODO: `expression pattern`
// CHECK:STDERR:        ·               │         ┃        [SemanticsTodo]
// CHECK:STDERR:        ·               ╰───────────┤ initializing function parameter
// CHECK:STDERR:        ·                           │ [InCallToFunctionParam]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╷ ╭── imported from: fail_todo_import_expression.carbon [InImport]
// CHECK:STDERR:        ├─┤ fail_todo_expression_in_parameter.carbon:[[@LINE+7]]:12
// CHECK:STDERR: ->     │ fn H({.a = 5}, unused b: i32) {}
// CHECK:STDERR:        ·      ────┬─┳─
// CHECK:STDERR:        ·          │ ┗━━┫ error: semantics TODO: `expression pattern` [SemanticsTodo]
// CHECK:STDERR:        ·          ╰──────┤ initializing function parameter [InCallToFunctionParam]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn H({.a = 5}, unused b: i32) {}

// --- fail_todo_import_expression.carbon

library "[[@TEST_NAME]]";

import library "expression_in_parameter";

fn Call() {
  F(5, 1);
  G((1, 5));
  H({.a = 5}, 1);
}

// --- fail_todo_redeclare.carbon

library "[[@TEST_NAME]]";

// CHECK:STDERR:        ╭─┤ fail_todo_redeclare.carbon:[[@LINE+6]]:6
// CHECK:STDERR: ->     │ fn F(5, b: i32);
// CHECK:STDERR:        ·      ┳
// CHECK:STDERR:        ·      ┗━━┫ error: semantics TODO: `expression pattern` [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F(5, b: i32);
// CHECK:STDERR:        ╭─┤ fail_todo_redeclare.carbon:[[@LINE+6]]:6
// CHECK:STDERR: ->     │ fn F(5, unused b: i32) {}
// CHECK:STDERR:        ·      ┳
// CHECK:STDERR:        ·      ┗━━┫ error: semantics TODO: `expression pattern` [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F(5, unused b: i32) {}

// CHECK:STDERR:        ╭─┤ fail_todo_redeclare.carbon:[[@LINE+7]]:27
// CHECK:STDERR: ->     │ fn DifferentType((a: i32, 5));
// CHECK:STDERR:        ·                           ┳
// CHECK:STDERR:        ·                           ┗━━┫ error: semantics TODO: `expression pattern`
// CHECK:STDERR:        ·                              ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn DifferentType((a: i32, 5));
// CHECK:STDERR:        ╭─┤ fail_todo_redeclare.carbon:[[@LINE+22]]:34
// CHECK:STDERR: ->     │ fn DifferentType((unused a: i32, true)) {}
// CHECK:STDERR:        ·                                  ┳━━━
// CHECK:STDERR:        ·                                  ┗━━┫ error: semantics TODO:
// CHECK:STDERR:        ·                                     ┃        `expression pattern`
// CHECK:STDERR:        ·                                     ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_todo_redeclare.carbon:[[@LINE+14]]:18
// CHECK:STDERR:        │ fn DifferentType((a: i32, 5));
// CHECK:STDERR:        ·                  ─────┬─────
// CHECK:STDERR:        ·                       ╰──┤ previous declaration's corresponding parameter here
// CHECK:STDERR:        ·                          │ [RedeclParamPrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn DifferentType((unused a: i32, true)) {}
// CHECK:STDERR:        ·                  ┳━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                  ┗━━┫ error: type `<pattern for (i32, bool)>` of parameter 1 in
// CHECK:STDERR:        ·                     ┃        redeclaration differs from previous parameter type
// CHECK:STDERR:        ·                     ┃        `<pattern for (i32, Core.IntLiteral)>`
// CHECK:STDERR:        ·                     ┃        [RedeclParamDiffersType]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn DifferentType((unused a: i32, true)) {}

// --- fail_todo_redeclare_in_impl_file.carbon

library "[[@TEST_NAME]]";

// CHECK:STDERR:        ╭─┤ fail_todo_redeclare_in_impl_file.carbon:[[@LINE+13]]:6
// CHECK:STDERR: ->     │ fn F(5, (a: i32, 6));
// CHECK:STDERR:        ·      ┳
// CHECK:STDERR:        ·      ┗━━┫ error: semantics TODO: `expression pattern` [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_todo_redeclare_in_impl_file.carbon:[[@LINE+7]]:18
// CHECK:STDERR: ->     │ fn F(5, (a: i32, 6));
// CHECK:STDERR:        ·                  ┳
// CHECK:STDERR:        ·                  ┗━━┫ error: semantics TODO: `expression pattern`
// CHECK:STDERR:        ·                     ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F(5, (a: i32, 6));

// --- fail_todo_redeclare_in_impl_file.impl.carbon

impl library "[[@TEST_NAME]]";

// CHECK:STDERR:        ╭─┤ fail_todo_redeclare_in_impl_file.impl.carbon:[[@LINE+13]]:6
// CHECK:STDERR: ->     │ fn F(5, (unused a: i32, 6)) {}
// CHECK:STDERR:        ·      ┳
// CHECK:STDERR:        ·      ┗━━┫ error: semantics TODO: `expression pattern` [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_todo_redeclare_in_impl_file.impl.carbon:[[@LINE+7]]:25
// CHECK:STDERR: ->     │ fn F(5, (unused a: i32, 6)) {}
// CHECK:STDERR:        ·                         ┳
// CHECK:STDERR:        ·                         ┗━━┫ error: semantics TODO: `expression pattern`
// CHECK:STDERR:        ·                            ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F(5, (unused a: i32, 6)) {}

// --- fail_todo_signature.carbon

library "[[@TEST_NAME]]";

interface I {
  // CHECK:STDERR:        ╭─┤ fail_todo_signature.carbon:[[@LINE+6]]:14
  // CHECK:STDERR: ->     │   fn F(self, 5, b: i32);
  // CHECK:STDERR:        ·              ┳
  // CHECK:STDERR:        ·              ┗━━┫ error: semantics TODO: `expression pattern` [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn F(self, 5, b: i32);
}

base class Base {
  // CHECK:STDERR:        ╭─┤ fail_todo_signature.carbon:[[@LINE+7]]:31
  // CHECK:STDERR: ->     │   virtual fn F(self, (a: i32, 5), b: i32);
  // CHECK:STDERR:        ·                               ┳
  // CHECK:STDERR:        ·                               ┗━━┫ error: semantics TODO: `expression pattern`
  // CHECK:STDERR:        ·                                  ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  virtual fn F(self, (a: i32, 5), b: i32);
}

// --- fail_todo_implement_imported_signature.carbon

library "[[@TEST_NAME]]";

import library "signature";

class Same {
  impl as I {
    // CHECK:STDERR:        ╭─┤ fail_todo_implement_imported_signature.carbon:[[@LINE+7]]:23
    // CHECK:STDERR: ->     │     fn F(unused self, 5, unused b: i32) {}
    // CHECK:STDERR:        ·                       ┳
    // CHECK:STDERR:        ·                       ┗━━┫ error: semantics TODO: `expression pattern`
    // CHECK:STDERR:        ·                          ┃        [SemanticsTodo]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    fn F(unused self, 5, unused b: i32) {}
  }
}

class NeedsThunk {
  impl as I {
    // CHECK:STDERR:        ╭─┤ fail_todo_implement_imported_signature.carbon:[[@LINE+7]]:23
    // CHECK:STDERR: ->     │     fn F(unused self, 5, unused b: i64) {}
    // CHECK:STDERR:        ·                       ┳
    // CHECK:STDERR:        ·                       ┗━━┫ error: semantics TODO: `expression pattern`
    // CHECK:STDERR:        ·                          ┃        [SemanticsTodo]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    fn F(unused self, 5, unused b: i64) {}
  }
}

class Derived {
  extend base: Base;
  // CHECK:STDERR:        ╭─┤ fail_todo_implement_imported_signature.carbon:[[@LINE+8]]:46
  // CHECK:STDERR: ->     │   override fn F(unused self, (unused a: i32, 5), unused b: i32) {}
  // CHECK:STDERR:        ·                                              ┳
  // CHECK:STDERR:        ·                                              ┗━━┫ error: semantics TODO:
  // CHECK:STDERR:        ·                                                 ┃        `expression pattern`
  // CHECK:STDERR:        ·                                                 ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  override fn F(unused self, (unused a: i32, 5), unused b: i32) {}
}

// CHECK:STDOUT: --- import_match_in_generic.carbon = $import_match_in_generic
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Slot.type: type = parameterized_class_name_type @Slot [concrete]
// CHECK:STDOUT:   %Slot.generic: %Slot.type = struct_value () [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb: type = fn_type @SubobjectDestroy.WithSelf.Op.loc7 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f2: %SubobjectDestroy.WithSelf.Op.type.2cb = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.dc9: type = fn_type @DestroyImpl.WithSelf.Op.loc7 [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.549: %DestroyImpl.WithSelf.Op.type.dc9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.07e: <witness> = custom_witness (%DestroyImpl.WithSelf.Op.549), @DestroyImpl [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.d17: <witness> = impl_witness imports.%Copy.impl_witness_table.99c [concrete]
// CHECK:STDOUT:   %facet_value: %facet_type.130 = facet_value bool, (%custom_witness.d60, %custom_witness.07e, %Copy.impl_witness.d17) [concrete]
// CHECK:STDOUT:   %Slot.be6: type = class_type @Slot, @Slot(%facet_value) [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %tuple.type.315: type = tuple_type (type, type) [concrete]
// CHECK:STDOUT:   %tuple.5dc: %tuple.type.315 = tuple_value (%Slot.be6, %i32) [concrete]
// CHECK:STDOUT:   %tuple.type.291: type = tuple_type (%Slot.be6, %i32) [concrete]
// CHECK:STDOUT:   %pattern_type.efd: type = pattern_type %tuple.type.291 [concrete]
// CHECK:STDOUT:   %row.param_patt.582: %pattern_type.efd = value_param_pattern [concrete]
// CHECK:STDOUT:   %row.patt.62c: %pattern_type.efd = wrapper_binding_pattern row, %row.param_patt.582 [concrete]
// CHECK:STDOUT:   %.f34: Core.Form = init_form bool [concrete]
// CHECK:STDOUT:   %return.param_patt.5a1: %pattern_type.831 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.c0c: %pattern_type.831 = return_slot_pattern %return.param_patt.5a1, bool [concrete]
// CHECK:STDOUT:   %Call.type: type = fn_type @Call [concrete]
// CHECK:STDOUT:   %Call: %Call.type = struct_value () [concrete]
// CHECK:STDOUT:   %IsSeven.type: type = fn_type @IsSeven [concrete]
// CHECK:STDOUT:   %IsSeven: %IsSeven.type = struct_value () [concrete]
// CHECK:STDOUT:   %IsSeven.specific_fn: <specific function> = specific_function %IsSeven, @IsSeven(%facet_value) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.Slot: %Slot.type = import_ref Main//match_in_generic, Slot, loaded [concrete = constants.%Slot.generic]
// CHECK:STDOUT:   %Main.IsSeven: %IsSeven.type = import_ref Main//match_in_generic, IsSeven, loaded [concrete = constants.%IsSeven]
// CHECK:STDOUT:   %Core.import_ref.8dd = import_ref Core//prelude/copy, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Copy.impl_witness_table.99c = impl_witness_table (%Core.import_ref.8dd), @bool.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Call.decl: %Call.type = fn_decl @Call [concrete = constants.%Call] {
// CHECK:STDOUT:     %row.param_patt: %pattern_type.efd = value_param_pattern [concrete = constants.%row.param_patt.582]
// CHECK:STDOUT:     %row.patt: %pattern_type.efd = wrapper_binding_pattern row, %row.param_patt [concrete = constants.%row.patt.62c]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc7_36.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc7_36.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc7_36.2: Core.Form = init_form %.loc7_36.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %row.param: %tuple.type.291 = value_param call_param0
// CHECK:STDOUT:     %.loc7_30.1: type = splice_block %.loc7_30.3 [concrete = constants.%tuple.type.291] {
// CHECK:STDOUT:       %Slot.ref: %Slot.type = name_ref Slot, imports.%Main.Slot [concrete = constants.%Slot.generic]
// CHECK:STDOUT:       %.loc7_20: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:       %facet_value: %facet_type.130 = facet_value %.loc7_20, (constants.%custom_witness.d60, constants.%custom_witness.07e, constants.%Copy.impl_witness.d17) [concrete = constants.%facet_value]
// CHECK:STDOUT:       %.loc7_24: %facet_type.130 = converted %.loc7_20, %facet_value [concrete = constants.%facet_value]
// CHECK:STDOUT:       %Slot: type = class_type @Slot, @Slot(constants.%facet_value) [concrete = constants.%Slot.be6]
// CHECK:STDOUT:       %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %.loc7_30.2: %tuple.type.315 = tuple_literal (%Slot, %i32) [concrete = constants.%tuple.5dc]
// CHECK:STDOUT:       %.loc7_30.3: type = converted %.loc7_30.2, constants.%tuple.type.291 [concrete = constants.%tuple.type.291]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %row: %tuple.type.291 = wrapper_binding row, %row.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param1
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc7(%self.param: ref bool) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc7(%self.param: ref bool) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call(%row.param: %tuple.type.291) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %IsSeven.ref: %IsSeven.type = name_ref IsSeven, imports.%Main.IsSeven [concrete = constants.%IsSeven]
// CHECK:STDOUT:   %row.ref: %tuple.type.291 = name_ref row, %row
// CHECK:STDOUT:   %IsSeven.specific_fn: <specific function> = specific_function %IsSeven.ref, @IsSeven(constants.%facet_value) [concrete = constants.%IsSeven.specific_fn]
// CHECK:STDOUT:   %IsSeven.call: init bool = call %IsSeven.specific_fn(%row.ref)
// CHECK:STDOUT:   return %IsSeven.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
