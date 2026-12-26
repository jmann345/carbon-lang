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

// A method that takes `var self`, called by its simple name on an initializing
// expression, binds the initializer itself: no `temporary` is made for it.
// A method that takes `self` still binds a temporary.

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

// CHECK:STDOUT: --- var_self_temporary.carbon = $var_self_temporary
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
// CHECK:STDOUT:   %Make.ref.loc27: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Make.call.loc27: init %C to %self.var = call %Make.ref.loc27()
// CHECK:STDOUT:   %Get.ref: %C.Get.type = name_ref Get, @C.%C.Get.decl [concrete = constants.%C.Get]
// CHECK:STDOUT:   %C.Get.bound: <bound method> = bound_method %Make.call.loc27, %Get.ref
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %C.Get.call: init %i32 = call %C.Get.bound(%self.var)
// CHECK:STDOUT:   %.loc27_27.1: %i32 = value_of_initializer %C.Get.call
// CHECK:STDOUT:   %.loc27_27.2: %i32 = converted %C.Get.call, %.loc27_27.1
// CHECK:STDOUT:   %i32.loc27: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %a: %i32 = wrapper_binding a, %.loc27_27.2
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %a.patt: %pattern_type.d94 = value_binding_pattern a [concrete = constants.%a.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Make.ref.loc28: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:   %.loc28_21.1: ref %C = temporary_storage
// CHECK:STDOUT:   %Make.call.loc28: init %C to %.loc28_21.1 = call %Make.ref.loc28()
// CHECK:STDOUT:   %Peek.ref: %C.Peek.type = name_ref Peek, @C.%C.Peek.decl [concrete = constants.%C.Peek]
// CHECK:STDOUT:   %.loc28_21.2: ref %C = temporary %.loc28_21.1, %Make.call.loc28
// CHECK:STDOUT:   %C.Peek.bound: <bound method> = bound_method %.loc28_21.2, %Peek.ref
// CHECK:STDOUT:   %.loc28_21.3: %C = acquire_value %.loc28_21.2
// CHECK:STDOUT:   %C.Peek.call: init %i32 = call %C.Peek.bound(%.loc28_21.3)
// CHECK:STDOUT:   %.loc28_28.1: %i32 = value_of_initializer %C.Peek.call
// CHECK:STDOUT:   %.loc28_28.2: %i32 = converted %C.Peek.call, %.loc28_28.1
// CHECK:STDOUT:   %i32.loc28: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %b: %i32 = wrapper_binding b, %.loc28_28.2
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %b.patt: %pattern_type.d94 = value_binding_pattern b [concrete = constants.%b.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc28_21.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc28_21.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc28_21.3(%self.param: ref %struct_type.id) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc28_21.4(%self.param: ref %C) = "no_op";
// CHECK:STDOUT:
