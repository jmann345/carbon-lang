// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/class/self/var_self_temporary.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/class/self/var_self_temporary.carbon

// A method that takes `var self`, named on an initializing expression, binds
// the initializer itself: no `temporary` is made for it when it is called,
// however the callee is written. Any other use of the bound method makes a
// temporary. A method that takes `self` still binds a temporary.

// --- called.carbon
library "[[@TEST_NAME]]";

class C {
  var id: i32;
  fn Get(var self) -> i32 { return self.id; }
  fn Peek(self) -> i32 { return self.id; }
}

fn Make() -> C;

fn F() -> i32 {
  //@dump-sem-ir-begin
  let a: i32 = Make().Get();
  let b: i32 = Make().Peek();
  //@dump-sem-ir-end
  return a + b;
}

// --- not_called.carbon
library "[[@TEST_NAME]]";

// A method that takes `var self`, named but not called, binds a temporary,
// which is destroyed at the end of the statement.
class C {
  var id: i32;
  fn Get(var self) -> i32 { return self.id; }
}

fn Make() -> C;

fn F() {
  //@dump-sem-ir-begin
  Make().Get;
  //@dump-sem-ir-end
}

// --- other_callee_forms.carbon
library "[[@TEST_NAME]]";

// No `Copy` impl: the calls below need none.
class NC {
  var id: i32;
  fn Get(var self) -> i32 { return self.id; }
}

fn Make() -> NC;

fn F() -> i32 {
  //@dump-sem-ir-begin
  let a: i32 = (Make().Get)();
  let b: i32 = Make().(NC.Get)();
  //@dump-sem-ir-end
  return a + b;
}

fn Template[template T: type](t: T) -> i32 {
  return t.Clone().Get();
}

class Cloneable {
  var id: i32;
  fn Get(var self) -> i32 { return self.id; }
  fn Clone(self) -> Self { return {.id = self.id}; }
}

fn G(c: Cloneable) -> i32 {
  return Template(c);
}

// --- compound_not_called.carbon
library "[[@TEST_NAME]]";

// A compound member access that is not called binds a temporary too.
class C {
  var id: i32;
  fn Get(var self) -> i32 { return self.id; }
}

fn Make() -> C;

fn F() {
  //@dump-sem-ir-begin
  Make().(C.Get);
  //@dump-sem-ir-end
}

// CHECK:STDOUT: --- called.carbon = $called
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %C.Get.type: type = fn_type @C.Get [concrete]
// CHECK:STDOUT:   %C.Get: %C.Get.type = struct_value () [concrete]
// CHECK:STDOUT:   %C.Peek.type: type = fn_type @C.Peek [concrete]
// CHECK:STDOUT:   %C.Peek: %C.Peek.type = struct_value () [concrete]
// CHECK:STDOUT:   %struct_type.id: type = struct_type {.id: %i32} [concrete]
// CHECK:STDOUT:   %Make.type: type = fn_type @Make [concrete]
// CHECK:STDOUT:   %Make: %Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %a.patt: %pattern_type.d94 = value_binding_pattern a [concrete]
// CHECK:STDOUT:   %b.patt: %pattern_type.d94 = value_binding_pattern b [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Make.ref.loc13: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Make.call.loc13: init %C to %self.var = call %Make.ref.loc13()
// CHECK:STDOUT:   %Get.ref: %C.Get.type = name_ref Get, @C.%C.Get.decl [concrete = constants.%C.Get]
// CHECK:STDOUT:   %C.Get.bound: <bound method> = bound_method %Make.call.loc13, %Get.ref
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %C.Get.call: init %i32 = call %C.Get.bound(%self.var)
// CHECK:STDOUT:   %.loc13_27.1: %i32 = value_of_initializer %C.Get.call
// CHECK:STDOUT:   %.loc13_27.2: %i32 = converted %C.Get.call, %.loc13_27.1
// CHECK:STDOUT:   %i32.loc13: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %a: %i32 = wrapper_binding a, %.loc13_27.2
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %a.patt: %pattern_type.d94 = value_binding_pattern a [concrete = constants.%a.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Make.ref.loc14: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:   %.loc14_21.1: ref %C = temporary_storage
// CHECK:STDOUT:   %Make.call.loc14: init %C to %.loc14_21.1 = call %Make.ref.loc14()
// CHECK:STDOUT:   %Peek.ref: %C.Peek.type = name_ref Peek, @C.%C.Peek.decl [concrete = constants.%C.Peek]
// CHECK:STDOUT:   %.loc14_21.2: ref %C = temporary %.loc14_21.1, %Make.call.loc14
// CHECK:STDOUT:   %C.Peek.bound: <bound method> = bound_method %.loc14_21.2, %Peek.ref
// CHECK:STDOUT:   %.loc14_21.3: %C = acquire_value %.loc14_21.2
// CHECK:STDOUT:   %C.Peek.call: init %i32 = call %C.Peek.bound(%.loc14_21.3)
// CHECK:STDOUT:   %.loc14_28.1: %i32 = value_of_initializer %C.Peek.call
// CHECK:STDOUT:   %.loc14_28.2: %i32 = converted %C.Peek.call, %.loc14_28.1
// CHECK:STDOUT:   %i32.loc14: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %b: %i32 = wrapper_binding b, %.loc14_28.2
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %b.patt: %pattern_type.d94 = value_binding_pattern b [concrete = constants.%b.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_21.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_21.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_21.3(%self.param: ref %struct_type.id) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_21.4(%self.param: ref %C) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- not_called.carbon = $not_called
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %C.Get.type: type = fn_type @C.Get [concrete]
// CHECK:STDOUT:   %C.Get: %C.Get.type = struct_value () [concrete]
// CHECK:STDOUT:   %struct_type.id: type = struct_type {.id: %i32} [concrete]
// CHECK:STDOUT:   %Make.type: type = fn_type @Make [concrete]
// CHECK:STDOUT:   %Make: %Make.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Make.ref: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:   %.loc14_8.1: ref %C = temporary_storage
// CHECK:STDOUT:   %Make.call: init %C to %.loc14_8.1 = call %Make.ref()
// CHECK:STDOUT:   %Get.ref: %C.Get.type = name_ref Get, @C.%C.Get.decl [concrete = constants.%C.Get]
// CHECK:STDOUT:   %C.Get.bound.loc14_9.1: <bound method> = bound_method %Make.call, %Get.ref
// CHECK:STDOUT:   %.loc14_8.2: ref %C = temporary %.loc14_8.1, %Make.call
// CHECK:STDOUT:   %C.Get.bound.loc14_9.2: <bound method> = bound_method %.loc14_8.2, %Get.ref
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_8.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_8.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_8.3(%self.param: ref %struct_type.id) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_8.4(%self.param: ref %C) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- other_callee_forms.carbon = $other_callee_forms
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %NC: type = class_type @NC [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %NC.Get.type: type = fn_type @NC.Get [concrete]
// CHECK:STDOUT:   %NC.Get: %NC.Get.type = struct_value () [concrete]
// CHECK:STDOUT:   %Make.type: type = fn_type @Make [concrete]
// CHECK:STDOUT:   %Make: %Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %a.patt: %pattern_type.d94 = value_binding_pattern a [concrete]
// CHECK:STDOUT:   %b.patt: %pattern_type.d94 = value_binding_pattern b [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Make.ref.loc13: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Make.call.loc13: init %NC to %self.var.loc6_10.1 = call %Make.ref.loc13()
// CHECK:STDOUT:   %Get.ref.loc13: %NC.Get.type = name_ref Get, @NC.%NC.Get.decl [concrete = constants.%NC.Get]
// CHECK:STDOUT:   %NC.Get.bound.loc13: <bound method> = bound_method %Make.call.loc13, %Get.ref.loc13
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %NC.Get.call.loc13: init %i32 = call %NC.Get.bound.loc13(%self.var.loc6_10.1)
// CHECK:STDOUT:   %.loc13_29.1: %i32 = value_of_initializer %NC.Get.call.loc13
// CHECK:STDOUT:   %.loc13_29.2: %i32 = converted %NC.Get.call.loc13, %.loc13_29.1
// CHECK:STDOUT:   %i32.loc13: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %a: %i32 = wrapper_binding a, %.loc13_29.2
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %a.patt: %pattern_type.d94 = value_binding_pattern a [concrete = constants.%a.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Make.ref.loc14: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Make.call.loc14: init %NC to %self.var.loc6_10.2 = call %Make.ref.loc14()
// CHECK:STDOUT:   %NC.ref: type = name_ref NC, file.%NC.decl [concrete = constants.%NC]
// CHECK:STDOUT:   %Get.ref.loc14: %NC.Get.type = name_ref Get, @NC.%NC.Get.decl [concrete = constants.%NC.Get]
// CHECK:STDOUT:   %NC.Get.bound.loc14: <bound method> = bound_method %Make.call.loc14, %Get.ref.loc14
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %NC.Get.call.loc14: init %i32 = call %NC.Get.bound.loc14(%self.var.loc6_10.2)
// CHECK:STDOUT:   %.loc14_32.1: %i32 = value_of_initializer %NC.Get.call.loc14
// CHECK:STDOUT:   %.loc14_32.2: %i32 = converted %NC.Get.call.loc14, %.loc14_32.1
// CHECK:STDOUT:   %i32.loc14: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %b: %i32 = wrapper_binding b, %.loc14_32.2
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %b.patt: %pattern_type.d94 = value_binding_pattern b [concrete = constants.%b.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- compound_not_called.carbon = $compound_not_called
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %C.Get.type: type = fn_type @C.Get [concrete]
// CHECK:STDOUT:   %C.Get: %C.Get.type = struct_value () [concrete]
// CHECK:STDOUT:   %struct_type.id: type = struct_type {.id: %i32} [concrete]
// CHECK:STDOUT:   %Make.type: type = fn_type @Make [concrete]
// CHECK:STDOUT:   %Make: %Make.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Make.ref: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:   %.loc13_8.1: ref %C = temporary_storage
// CHECK:STDOUT:   %Make.call: init %C to %.loc13_8.1 = call %Make.ref()
// CHECK:STDOUT:   %C.ref: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:   %Get.ref: %C.Get.type = name_ref Get, @C.%C.Get.decl [concrete = constants.%C.Get]
// CHECK:STDOUT:   %C.Get.bound.loc13_9.1: <bound method> = bound_method %Make.call, %Get.ref
// CHECK:STDOUT:   %.loc13_8.2: ref %C = temporary %.loc13_8.1, %Make.call
// CHECK:STDOUT:   %C.Get.bound.loc13_9.2: <bound method> = bound_method %.loc13_8.2, %Get.ref
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_8.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_8.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_8.3(%self.param: ref %struct_type.id) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_8.4(%self.param: ref %C) = "no_op";
// CHECK:STDOUT:
