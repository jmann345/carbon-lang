// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/class/adapter/destroy_temporary.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/class/adapter/destroy_temporary.carbon

// The initializing representation of an adapter of an integer is a copy of its
// value, so a value can be used without an object. That is done only if the
// destruction of the object does nothing.

// --- destructible.carbon

library "[[@TEST_NAME]]";

class Handle {
  adapt i32;
  impl as Core.DestroyImpl {
    fn Op(unused ref self) {}
  }
}

fn Make() -> Handle;
fn Use(handle: Handle);

//@dump-sem-ir-begin
fn F() {
  Use(Make());
  Make();
}
//@dump-sem-ir-end

// --- trivial.carbon

library "[[@TEST_NAME]]";

class Number {
  adapt i32;
}

fn Make() -> Number;
fn Use(number: Number);

//@dump-sem-ir-begin
fn F() {
  Use(Make());
  Make();
}
//@dump-sem-ir-end

// --- aggregate.carbon

library "[[@TEST_NAME]]";

class Pair {
  adapt (i32, i32);
  impl as Core.DestroyImpl {
    fn Op(unused ref self) {}
  }
}

fn Make() -> Pair;
fn Use(pair: Pair);

// The temporary is a `Pair`, although its value is that of the tuple.
//@dump-sem-ir-begin
fn F() {
  Use(Make());
}
//@dump-sem-ir-end

// CHECK:STDOUT: --- destructible.carbon = $destructible
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Handle: type = class_type @Handle [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.de5: <witness> = impl_witness @Handle.as.DestroyImpl.impl.%DestroyImpl.impl_witness_table [concrete]
// CHECK:STDOUT:   %Make.type: type = fn_type @Make [concrete]
// CHECK:STDOUT:   %Make: %Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %Use.type: type = fn_type @Use [concrete]
// CHECK:STDOUT:   %Use: %Use.type = struct_value () [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc16_12.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.3: %SubobjectDestroy.WithSelf.Op.type.6870fd.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet: %Destroy.type = facet_value %Handle, (%DestroyImpl.impl_witness.de5, %custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Use.ref: %Use.type = name_ref Use, file.%Use.decl [concrete = constants.%Use]
// CHECK:STDOUT:   %Make.ref.loc16: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:   %Make.call.loc16: init %Handle = call %Make.ref.loc16()
// CHECK:STDOUT:   %.loc16_12.1: ref %Handle = temporary_storage
// CHECK:STDOUT:   %.loc16_12.2: ref %Handle = temporary %.loc16_12.1, %Make.call.loc16
// CHECK:STDOUT:   %.loc16_12.3: %Handle = acquire_value %.loc16_12.2
// CHECK:STDOUT:   %Use.call: init %empty_tuple.type = call %Use.ref(%.loc16_12.3)
// CHECK:STDOUT:   %Destroy.facet.loc16_12.1: %Destroy.type = facet_value constants.%Handle, (constants.%DestroyImpl.impl_witness.de5, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc16_12.4: %Destroy.type = converted constants.%Handle, %Destroy.facet.loc16_12.1 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %Destroy.facet.loc16_12.2: %Destroy.type = facet_value constants.%Handle, (constants.%DestroyImpl.impl_witness.de5, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc16_12.5: %Destroy.type = converted constants.%Handle, %Destroy.facet.loc16_12.2 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc16: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc16_12.2)
// CHECK:STDOUT:   %Make.ref.loc17: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:   %Make.call.loc17: init %Handle = call %Make.ref.loc17()
// CHECK:STDOUT:   %.loc17_8.1: ref %Handle = temporary_storage
// CHECK:STDOUT:   %.loc17_8.2: ref %Handle = temporary %.loc17_8.1, %Make.call.loc17
// CHECK:STDOUT:   %Destroy.facet.loc17_8.1: %Destroy.type = facet_value constants.%Handle, (constants.%DestroyImpl.impl_witness.de5, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc17_8.3: %Destroy.type = converted constants.%Handle, %Destroy.facet.loc17_8.1 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %Destroy.facet.loc17_8.2: %Destroy.type = facet_value constants.%Handle, (constants.%DestroyImpl.impl_witness.de5, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc17_8.4: %Destroy.type = converted constants.%Handle, %Destroy.facet.loc17_8.2 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc17: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc17_8.2)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_12.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_12.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_12.3(%self.param: ref %Handle) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- trivial.carbon = $trivial
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Number: type = class_type @Number [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %Make.type: type = fn_type @Make [concrete]
// CHECK:STDOUT:   %Make: %Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %Use.type: type = fn_type @Use [concrete]
// CHECK:STDOUT:   %Use: %Use.type = struct_value () [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Use.ref: %Use.type = name_ref Use, file.%Use.decl [concrete = constants.%Use]
// CHECK:STDOUT:   %Make.ref.loc13: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:   %Make.call.loc13: init %Number = call %Make.ref.loc13()
// CHECK:STDOUT:   %.loc13_12.1: %Number = value_of_initializer %Make.call.loc13
// CHECK:STDOUT:   %.loc13_12.2: %Number = converted %Make.call.loc13, %.loc13_12.1
// CHECK:STDOUT:   %Use.call: init %empty_tuple.type = call %Use.ref(%.loc13_12.2)
// CHECK:STDOUT:   %Make.ref.loc14: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:   %Make.call.loc14: init %Number = call %Make.ref.loc14()
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_12.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_12.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_12.3(%self.param: ref %Number) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- aggregate.carbon = $aggregate
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Pair: type = class_type @Pair [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %tuple.type.35f: type = tuple_type (%i32, %i32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.e15: <witness> = impl_witness @Pair.as.DestroyImpl.impl.%DestroyImpl.impl_witness_table [concrete]
// CHECK:STDOUT:   %Make.type: type = fn_type @Make [concrete]
// CHECK:STDOUT:   %Make: %Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %Use.type: type = fn_type @Use [concrete]
// CHECK:STDOUT:   %Use: %Use.type = struct_value () [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc17_12.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.4: %SubobjectDestroy.WithSelf.Op.type.6870fd.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet: %Destroy.type = facet_value %Pair, (%DestroyImpl.impl_witness.e15, %custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Use.ref: %Use.type = name_ref Use, file.%Use.decl [concrete = constants.%Use]
// CHECK:STDOUT:   %Make.ref: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:   %.loc17_12.1: ref %Pair = temporary_storage
// CHECK:STDOUT:   %Make.call: init %Pair to %.loc17_12.1 = call %Make.ref()
// CHECK:STDOUT:   %.loc17_12.2: ref %Pair = temporary %.loc17_12.1, %Make.call
// CHECK:STDOUT:   %.loc17_12.3: ref %tuple.type.35f = as_compatible %.loc17_12.2
// CHECK:STDOUT:   %tuple.elem0: ref %i32 = tuple_access %.loc17_12.3, element0
// CHECK:STDOUT:   %.loc17_12.4: %i32 = acquire_value %tuple.elem0
// CHECK:STDOUT:   %tuple.elem1: ref %i32 = tuple_access %.loc17_12.3, element1
// CHECK:STDOUT:   %.loc17_12.5: %i32 = acquire_value %tuple.elem1
// CHECK:STDOUT:   %tuple: %tuple.type.35f = tuple_value (%.loc17_12.4, %.loc17_12.5)
// CHECK:STDOUT:   %.loc17_12.6: %Pair = as_compatible %tuple
// CHECK:STDOUT:   %.loc17_12.7: %Pair = converted %Make.call, %.loc17_12.6
// CHECK:STDOUT:   %Use.call: init %empty_tuple.type = call %Use.ref(%.loc17_12.7)
// CHECK:STDOUT:   %Destroy.facet.loc17_12.1: %Destroy.type = facet_value constants.%Pair, (constants.%DestroyImpl.impl_witness.e15, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc17_12.8: %Destroy.type = converted constants.%Pair, %Destroy.facet.loc17_12.1 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %Destroy.facet.loc17_12.2: %Destroy.type = facet_value constants.%Pair, (constants.%DestroyImpl.impl_witness.e15, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc17_12.9: %Destroy.type = converted constants.%Pair, %Destroy.facet.loc17_12.2 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc17_12.2)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_12.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_12.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_12.3(%self.param: ref %tuple.type.35f) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_12.4(%self.param: ref %Pair) = "no_op";
// CHECK:STDOUT:
