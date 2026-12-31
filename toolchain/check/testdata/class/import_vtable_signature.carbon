// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/primitives.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/class/import_vtable_signature.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/class/import_vtable_signature.carbon

// --- library.carbon
library "[[@TEST_NAME]]";

eval fn Twice(n: i32) -> i32 { return n; }

// Other files can't import a type that has to evaluate a call of `Twice`.
class Buffer(N: i32) {
  var data: array(i32, Twice(N));
}

base class Shape {
  virtual fn Get(unused self) -> i32 { return 1; }
  virtual fn Fill(unused self, unused buffer: Buffer(2)*) {}
}

// --- make_object.carbon
library "[[@TEST_NAME]]";

import library "library";

// An object needs the vtable, but not the functions in it.
//@dump-sem-ir-begin
fn Make() -> Shape { return {}; }
//@dump-sem-ir-end

fn Call() -> i32 {
  var shape: Shape = {};
  return shape.Get();
}

// --- fail_todo_derive.carbon
library "[[@TEST_NAME]]";

// CHECK:STDERR:        ╭─┤ fail_todo_derive.carbon:[[@LINE+9]]:1
// CHECK:STDERR: ->     │ import library "library";
// CHECK:STDERR:        · ━━━━━━━━━━━━┳━━━━━━━━━━━━
// CHECK:STDERR:        · ┏━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `using a generic from another library whose definition is resolved for each instantiation, such as a template`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
import library "library";

// The vtable of a derived class refers to the functions.
class Derived {
  extend base: Shape;
}

// --- fail_todo_call.carbon
library "[[@TEST_NAME]]";

// CHECK:STDERR:        ╭─┤ fail_todo_call.carbon:[[@LINE+9]]:1
// CHECK:STDERR: ->     │ import library "library";
// CHECK:STDERR:        · ━━━━━━━━━━━━┳━━━━━━━━━━━━
// CHECK:STDERR:        · ┏━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `using a generic from another library whose definition is resolved for each instantiation, such as a template`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
import library "library";

fn Call(shape: Shape*, buffer: Buffer(2)*) {
  shape->Fill(buffer);
}

// CHECK:STDOUT: --- make_object.carbon = $make_object
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Shape: type = class_type @Shape [concrete]
// CHECK:STDOUT:   %ptr.454: type = ptr_type <vtable> [concrete]
// CHECK:STDOUT:   %.521: Core.Form = init_form %Shape [concrete]
// CHECK:STDOUT:   %pattern_type.6e5: type = pattern_type %Shape [concrete]
// CHECK:STDOUT:   %return.param_patt.14c: %pattern_type.6e5 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.634: %pattern_type.6e5 = return_slot_pattern %return.param_patt.14c, %Shape [concrete]
// CHECK:STDOUT:   %Make.type: type = fn_type @Make [concrete]
// CHECK:STDOUT:   %Make: %Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %empty_struct: %empty_struct_type = struct_value () [concrete]
// CHECK:STDOUT:   %Shape.vtable_ptr: ref %ptr.454 = vtable_ptr @Shape.vtable [concrete]
// CHECK:STDOUT:   %Shape.val: %Shape = struct_value (%Shape.vtable_ptr) [concrete]
// CHECK:STDOUT:   %Shape.Get.type: type = fn_type @Shape.Get [concrete]
// CHECK:STDOUT:   %Shape.Get: %Shape.Get.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.Shape: type = import_ref Main//library, Shape, loaded [concrete = constants.%Shape]
// CHECK:STDOUT:   %Main.import_ref.765: %Shape.Get.type = import_ref Main//library, loc11_38, loaded [concrete = constants.%Shape.Get]
// CHECK:STDOUT:   %Main.import_ref.a64 = import_ref Main//library, loc12_59, unloaded
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Make.decl: %Make.type = fn_decl @Make [concrete = constants.%Make] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.6e5 = out_param_pattern [concrete = constants.%return.param_patt.14c]
// CHECK:STDOUT:     %return.patt: %pattern_type.6e5 = return_slot_pattern %return.param_patt, %Shape.ref [concrete = constants.%return.patt.634]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Shape.ref: type = name_ref Shape, imports.%Main.Shape [concrete = constants.%Shape]
// CHECK:STDOUT:     %.loc7_14: Core.Form = init_form %Shape.ref [concrete = constants.%.521]
// CHECK:STDOUT:     %return.param: ref %Shape = out_param call_param0
// CHECK:STDOUT:     %return: ref %Shape = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: vtable @Shape.vtable {
// CHECK:STDOUT:   invalid
// CHECK:STDOUT:   imports.%Main.import_ref.765
// CHECK:STDOUT:   invalid
// CHECK:STDOUT:   imports.%Main.import_ref.a64
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Make() -> out %return.param: %Shape {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc7_30.1: %empty_struct_type = struct_literal () [concrete = constants.%empty_struct]
// CHECK:STDOUT:   %.loc7_30.2: ref %ptr.454 = class_element_access %return.param, element0
// CHECK:STDOUT:   %Shape.vtable_ptr: ref %ptr.454 = vtable_ptr @Shape.vtable [concrete = constants.%Shape.vtable_ptr]
// CHECK:STDOUT:   %.loc7_30.3: init %ptr.454 to %.loc7_30.2 = in_place_init %Shape.vtable_ptr [concrete = constants.%Shape.vtable_ptr]
// CHECK:STDOUT:   %.loc7_30.4: init %Shape to %return.param = class_init (%.loc7_30.3) [concrete = constants.%Shape.val]
// CHECK:STDOUT:   %.loc7_31: init %Shape = converted %.loc7_30.1, %.loc7_30.4 [concrete = constants.%Shape.val]
// CHECK:STDOUT:   return %.loc7_31 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
