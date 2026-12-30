// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
// EXTRA-ARGS: --dump-sem-ir-ranges=only
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interface/import_associated_entity.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interface/import_associated_entity.carbon

// --- types.carbon

library "[[@TEST_NAME]]";

interface I(T: type) {
  fn F();
  fn G();
}

class Tag[T: type](X: T) {}

// --- make.carbon

library "[[@TEST_NAME]]";
import library "types";

fn Make() -> Tag(I(bool).F)*;

// --- take.carbon

library "[[@TEST_NAME]]";
import library "types";

fn Take(unused p: Tag(I(bool).F)*) {}
fn TakeOtherMember(unused p: Tag(I(bool).G)*) {}
fn TakeOtherSpecific(unused p: Tag(I(i32).F)*) {}

// --- use.carbon

library "[[@TEST_NAME]]";
import library "make";
import library "take";

// Both import paths name the same function of the same interface specific.
fn Use() {
  //@dump-sem-ir-begin
  Take(Make());
  //@dump-sem-ir-end
}

// --- fail_different.carbon

library "[[@TEST_NAME]]";
import library "make";
import library "take";

fn Reject() {
  // CHECK:STDERR:        ╭─┤ fail_different.carbon:[[@LINE+14]]:19
  // CHECK:STDERR: ->     │   TakeOtherMember(Make());
  // CHECK:STDERR:        ·                   ┳━━━━━
  // CHECK:STDERR:        ·                   ┗━━┫ error: cannot implicitly convert expression of type
  // CHECK:STDERR:        ·                      ┃        `Tag(I(bool).F)*` to `Tag(I(bool).G)*`
  // CHECK:STDERR:        ·                      ┃        [ConversionFailure]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ take.carbon
  // CHECK:STDERR:        │ fn TakeOtherMember(unused p: Tag(I(bool).G)*) {}
  // CHECK:STDERR:        ·                           ─────────┬────────
  // CHECK:STDERR:        ·                                    ╰──┤ initializing function parameter
  // CHECK:STDERR:        ·                                       │ [InCallToFunctionParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  TakeOtherMember(Make());
  // CHECK:STDERR:        ╭─┤ fail_different.carbon:[[@LINE+14]]:21
  // CHECK:STDERR: ->     │   TakeOtherSpecific(Make());
  // CHECK:STDERR:        ·                     ┳━━━━━
  // CHECK:STDERR:        ·                     ┗━━┫ error: cannot implicitly convert expression of type
  // CHECK:STDERR:        ·                        ┃        `Tag(I(bool).F)*` to `Tag(I(i32).F)*`
  // CHECK:STDERR:        ·                        ┃        [ConversionFailure]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ take.carbon
  // CHECK:STDERR:        │ fn TakeOtherSpecific(unused p: Tag(I(i32).F)*) {}
  // CHECK:STDERR:        ·                             ────────┬────────
  // CHECK:STDERR:        ·                                     ╰──┤ initializing function parameter
  // CHECK:STDERR:        ·                                        │ [InCallToFunctionParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  TakeOtherSpecific(Make());
}

// CHECK:STDOUT: --- use.carbon = $use
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Take.type: type = fn_type @Take [concrete]
// CHECK:STDOUT:   %Take: %Take.type = struct_value () [concrete]
// CHECK:STDOUT:   %I.assoc_type.7c8: type = assoc_entity_type @I, @I(bool) [concrete]
// CHECK:STDOUT:   %assoc0.bc3: %I.assoc_type.7c8 = assoc_entity element0, imports.%Main.import_ref.b21 [concrete]
// CHECK:STDOUT:   %Tag.0c5: type = class_type @Tag, @Tag(%I.assoc_type.7c8, %assoc0.bc3) [concrete]
// CHECK:STDOUT:   %ptr.ce3: type = ptr_type %Tag.0c5 [concrete]
// CHECK:STDOUT:   %Make.type: type = fn_type @Make [concrete]
// CHECK:STDOUT:   %Make: %Make.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.Make: %Make.type = import_ref Main//make, Make, loaded [concrete = constants.%Make]
// CHECK:STDOUT:   %Main.Take: %Take.type = import_ref Main//take, Take, loaded [concrete = constants.%Take]
// CHECK:STDOUT:   %Main.import_ref.b21 = import_ref Main//types, loc5_9, unloaded
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Use() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Take.ref: %Take.type = name_ref Take, imports.%Main.Take [concrete = constants.%Take]
// CHECK:STDOUT:   %Make.ref: %Make.type = name_ref Make, imports.%Main.Make [concrete = constants.%Make]
// CHECK:STDOUT:   %Make.call: init %ptr.ce3 = call %Make.ref()
// CHECK:STDOUT:   %.loc9_13.1: %ptr.ce3 = value_of_initializer %Make.call
// CHECK:STDOUT:   %.loc9_13.2: %ptr.ce3 = converted %Make.call, %.loc9_13.1
// CHECK:STDOUT:   %Take.call: init %empty_tuple.type = call %Take.ref(%.loc9_13.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_13(%self.param: ref %ptr.ce3) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_14(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
