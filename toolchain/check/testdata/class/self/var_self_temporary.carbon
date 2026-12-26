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

// --- template_not_called.carbon
library "[[@TEST_NAME]]";

// In a template, a method that takes `var self`, named on a dependent
// temporary and not called, binds a temporary too.
class C {
  var id: i32;
  fn Get(var self) -> i32 { return self.id; }
}

fn Make(template T: type) -> T { return {.id = 1}; }

fn F(template T: Core.Destroy) {
  //@dump-sem-ir-begin
  Make(T).Get;
  (Make(T).Get, 5);
  //@dump-sem-ir-end
}

fn G() {
  F(C);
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
// CHECK:STDOUT: --- template_not_called.carbon = $template_not_called
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %C.Get.type: type = fn_type @C.Get [concrete]
// CHECK:STDOUT:   %C.Get: %C.Get.type = struct_value () [concrete]
// CHECK:STDOUT:   %Make.type: type = fn_type @Make [concrete]
// CHECK:STDOUT:   %Make: %Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %pattern_type.96a: type = pattern_type %Destroy.type [concrete]
// CHECK:STDOUT:   %T.patt.b6e8ca.1: %pattern_type.96a = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.d3e25d.1: %Destroy.type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %.0562bd.1: type = type_of_inst @F.%.loc14_9.3 [template]
// CHECK:STDOUT:   %.886201.1: %.0562bd.1 = splice_inst @F.%.loc14_9.3 [template]
// CHECK:STDOUT:   %.1c31c2.1: type = type_of_inst @F.%Get.loc14 [template]
// CHECK:STDOUT:   %.3a7b25.1: %.1c31c2.1 = splice_inst @F.%Get.loc14 [template]
// CHECK:STDOUT:   %require_complete.59c961.1: <witness> = require_complete_type %.1c31c2.1 [template]
// CHECK:STDOUT:   %.9a3: %.1c31c2.1 = splice_inst @F.%.loc14_10.7 [template]
// CHECK:STDOUT:   %.882: %empty_tuple.type = splice_inst @F.%.loc14_10.9 [template]
// CHECK:STDOUT:   %.0562bd.2: type = type_of_inst @F.%.loc15_10.3 [template]
// CHECK:STDOUT:   %.886201.2: %.0562bd.2 = splice_inst @F.%.loc15_10.3 [template]
// CHECK:STDOUT:   %.1c31c2.2: type = type_of_inst @F.%Get.loc15 [template]
// CHECK:STDOUT:   %.3a7b25.2: %.1c31c2.2 = splice_inst @F.%Get.loc15 [template]
// CHECK:STDOUT:   %int_5: Core.IntLiteral = int_value 5 [concrete]
// CHECK:STDOUT:   %tuple.type.300: type = tuple_type (%.1c31c2.2, Core.IntLiteral) [template]
// CHECK:STDOUT:   %tuple.310: %tuple.type.300 = tuple_value (%.3a7b25.2, %int_5) [template]
// CHECK:STDOUT:   %require_complete.e45: <witness> = require_complete_type %tuple.type.300 [template]
// CHECK:STDOUT:   %require_complete.59c961.2: <witness> = require_complete_type %.1c31c2.2 [template]
// CHECK:STDOUT:   %.feb: %.1c31c2.2 = splice_inst @F.%.loc15_18.5 [template]
// CHECK:STDOUT:   %tuple.f28: %tuple.type.300 = tuple_value (%.feb, %int_5) [template]
// CHECK:STDOUT:   %.821: %empty_tuple.type = splice_inst @F.%.loc15_18.7 [template]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.37b: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.ccd: %T.as_type.as.DestroyImpl.impl.Op.type.37b = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc20_6.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.4: %SubobjectDestroy.WithSelf.Op.type.6870fd.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.db2: %SubobjectDestroy.type = facet_value %C, (%custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.453: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.db2) [concrete]
// CHECK:STDOUT:   %Destroy.facet: %Destroy.type = facet_value %C, (%DestroyImpl.impl_witness.453, %custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ed4ab4.1: init %C = splice_block %Make.call.3deea0.2 {
// CHECK:STDOUT:       %as_type.cda2a5.2: type = facet_access_type %Destroy.facet [concrete = %C]
// CHECK:STDOUT:       %.937380.2: type = converted %Destroy.facet, %as_type.cda2a5.2 [concrete = %C]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %.29d69a.2: ref %C = temporary_storage
// CHECK:STDOUT:       %Make.call.3deea0.2: init %C to %.29d69a.2 = call %Make.specific_fn.17eeaf.3()
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.4b40ac.1: <bound method> = splice_block %C.Get.bound.3d0771.2 {
// CHECK:STDOUT:       %Get.ref.7f00af.2: %C.Get.type = name_ref Get, @C.%C.Get.decl [concrete = %C.Get]
// CHECK:STDOUT:       %C.Get.bound.3d0771.2: <bound method> = bound_method %.ed4ab4.1, %Get.ref.7f00af.2
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %complete_type.10c: <witness> = complete_type_witness <bound method> [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ddbd46.1: <bound method> = splice_block %C.Get.bound.7c3592.2 {
// CHECK:STDOUT:       %.aeef4f.2: ref %C = temporary %.29d69a.2, %.ed4ab4.1
// CHECK:STDOUT:       %C.Get.bound.7c3592.2: <bound method> = bound_method %.aeef4f.2, %Get.ref.7f00af.2
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.1: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.5: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ed4ab4.2: init %C = splice_block %Make.call.3deea0.1 {
// CHECK:STDOUT:       %as_type.cda2a5.1: type = facet_access_type %Destroy.facet [concrete = %C]
// CHECK:STDOUT:       %.937380.1: type = converted %Destroy.facet, %as_type.cda2a5.1 [concrete = %C]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %.29d69a.1: ref %C = temporary_storage
// CHECK:STDOUT:       %Make.call.3deea0.1: init %C to %.29d69a.1 = call %Make.specific_fn.17eeaf.2()
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.6: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.4b40ac.2: <bound method> = splice_block %C.Get.bound.3d0771.1 {
// CHECK:STDOUT:       %Get.ref.7f00af.1: %C.Get.type = name_ref Get, @C.%C.Get.decl [concrete = %C.Get]
// CHECK:STDOUT:       %C.Get.bound.3d0771.1: <bound method> = bound_method %.ed4ab4.2, %Get.ref.7f00af.1
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %tuple.type.e1a: type = tuple_type (<bound method>, Core.IntLiteral) [concrete]
// CHECK:STDOUT:   %complete_type.1ec: <witness> = complete_type_witness %tuple.type.e1a [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.7: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ddbd46.2: <bound method> = splice_block %C.Get.bound.7c3592.1 {
// CHECK:STDOUT:       %.aeef4f.1: ref %C = temporary %.29d69a.1, %.ed4ab4.2
// CHECK:STDOUT:       %C.Get.bound.7c3592.1: <bound method> = bound_method %.aeef4f.1, %Get.ref.7f00af.1
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.8: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.d14: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.37b) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.ccd)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.d14), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @F(%T.loc12_16.2: %Destroy.type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %.loc14_9.3: <instruction> = call_action (%Make.ref.loc14, %T.ref.loc14), false [template]
// CHECK:STDOUT:   %.loc14_9.4: type = type_of_inst %.loc14_9.3 [template = %.loc14_9.4 (constants.%.0562bd.1)]
// CHECK:STDOUT:   %.loc14_9.5: @F.%.loc14_9.4 (%.0562bd.1) = splice_inst %.loc14_9.3 [template = %.loc14_9.5 (constants.%.886201.1)]
// CHECK:STDOUT:   %Get.loc14: <instruction> = access_member_action %.loc14_9.2, Get [template]
// CHECK:STDOUT:   %.loc14_10.5: type = type_of_inst %Get.loc14 [template = %.loc14_10.5 (constants.%.1c31c2.1)]
// CHECK:STDOUT:   %.loc14_10.6: @F.%.loc14_10.5 (%.1c31c2.1) = splice_inst %Get.loc14 [template = %.loc14_10.6 (constants.%.3a7b25.1)]
// CHECK:STDOUT:   %require_complete.loc14: <witness> = require_complete_type %.loc14_10.5 [template = %require_complete.loc14 (constants.%require_complete.59c961.1)]
// CHECK:STDOUT:   %.loc14_10.7: <instruction> = convert_to_category_action %.loc14_10.2, discarded [template]
// CHECK:STDOUT:   %.loc14_10.8: @F.%.loc14_10.5 (%.1c31c2.1) = splice_inst %.loc14_10.7 [template = %.loc14_10.8 (constants.%.9a3)]
// CHECK:STDOUT:   %.loc14_10.9: <instruction> = destroy_temporaries_action (%.loc14_10.7, %Get.loc14, %.loc14_9.3), invalid [template]
// CHECK:STDOUT:   %.loc14_10.10: %empty_tuple.type = splice_inst %.loc14_10.9 [template = %.loc14_10.10 (constants.%.882)]
// CHECK:STDOUT:   %.loc15_10.3: <instruction> = call_action (%Make.ref.loc15, %T.ref.loc15), false [template]
// CHECK:STDOUT:   %.loc15_10.4: type = type_of_inst %.loc15_10.3 [template = %.loc15_10.4 (constants.%.0562bd.2)]
// CHECK:STDOUT:   %.loc15_10.5: @F.%.loc15_10.4 (%.0562bd.2) = splice_inst %.loc15_10.3 [template = %.loc15_10.5 (constants.%.886201.2)]
// CHECK:STDOUT:   %Get.loc15: <instruction> = access_member_action %.loc15_10.2, Get [template]
// CHECK:STDOUT:   %.loc15_11.3: type = type_of_inst %Get.loc15 [template = %.loc15_11.3 (constants.%.1c31c2.2)]
// CHECK:STDOUT:   %.loc15_11.4: @F.%.loc15_11.3 (%.1c31c2.2) = splice_inst %Get.loc15 [template = %.loc15_11.4 (constants.%.3a7b25.2)]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%.loc15_11.3, Core.IntLiteral) [template = %tuple.type (constants.%tuple.type.300)]
// CHECK:STDOUT:   %tuple.loc15_18.2: @F.%tuple.type (%tuple.type.300) = tuple_value (%.loc15_11.4, constants.%int_5) [template = %tuple.loc15_18.2 (constants.%tuple.310)]
// CHECK:STDOUT:   %require_complete.loc15_18.1: <witness> = require_complete_type %tuple.type [template = %require_complete.loc15_18.1 (constants.%require_complete.e45)]
// CHECK:STDOUT:   %require_complete.loc15_18.2: <witness> = require_complete_type %.loc15_11.3 [template = %require_complete.loc15_18.2 (constants.%require_complete.59c961.2)]
// CHECK:STDOUT:   %.loc15_18.5: <instruction> = convert_to_value_action %.loc15_11.2, %.loc15_11.3 [template]
// CHECK:STDOUT:   %.loc15_18.6: @F.%.loc15_11.3 (%.1c31c2.2) = splice_inst %.loc15_18.5 [template = %.loc15_18.6 (constants.%.feb)]
// CHECK:STDOUT:   %tuple.loc15_18.3: @F.%tuple.type (%tuple.type.300) = tuple_value (%.loc15_18.6, constants.%int_5) [template = %tuple.loc15_18.3 (constants.%tuple.f28)]
// CHECK:STDOUT:   %.loc15_18.7: <instruction> = destroy_temporaries_action (%.loc15_18.5, %Get.loc15, %.loc15_10.3), invalid [template]
// CHECK:STDOUT:   %.loc15_18.8: %empty_tuple.type = splice_inst %.loc15_18.7 [template = %.loc15_18.8 (constants.%.821)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn() {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %Make.ref.loc14: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:     %T.ref.loc14: %Destroy.type = name_ref T, %T.loc12_16.2 [template = %T.loc12_16.1 (constants.%T.d3e25d.1)]
// CHECK:STDOUT:     %.loc14_9.1: type = type_of_inst %.loc14_9.3 [template = %.loc14_9.4 (constants.%.0562bd.1)]
// CHECK:STDOUT:     %.loc14_9.2: @F.%.loc14_9.4 (%.0562bd.1) = splice_inst %.loc14_9.3 [template = %.loc14_9.5 (constants.%.886201.1)]
// CHECK:STDOUT:     %.loc14_10.1: type = type_of_inst %Get.loc14 [template = %.loc14_10.5 (constants.%.1c31c2.1)]
// CHECK:STDOUT:     %.loc14_10.2: @F.%.loc14_10.5 (%.1c31c2.1) = splice_inst %Get.loc14 [template = %.loc14_10.6 (constants.%.3a7b25.1)]
// CHECK:STDOUT:     %.loc14_10.3: @F.%.loc14_10.5 (%.1c31c2.1) = splice_inst %.loc14_10.7 [template = %.loc14_10.8 (constants.%.9a3)]
// CHECK:STDOUT:     %.loc14_10.4: %empty_tuple.type = splice_inst %.loc14_10.9 [template = %.loc14_10.10 (constants.%.882)]
// CHECK:STDOUT:     %Make.ref.loc15: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:     %T.ref.loc15: %Destroy.type = name_ref T, %T.loc12_16.2 [template = %T.loc12_16.1 (constants.%T.d3e25d.1)]
// CHECK:STDOUT:     %.loc15_10.1: type = type_of_inst %.loc15_10.3 [template = %.loc15_10.4 (constants.%.0562bd.2)]
// CHECK:STDOUT:     %.loc15_10.2: @F.%.loc15_10.4 (%.0562bd.2) = splice_inst %.loc15_10.3 [template = %.loc15_10.5 (constants.%.886201.2)]
// CHECK:STDOUT:     %.loc15_11.1: type = type_of_inst %Get.loc15 [template = %.loc15_11.3 (constants.%.1c31c2.2)]
// CHECK:STDOUT:     %.loc15_11.2: @F.%.loc15_11.3 (%.1c31c2.2) = splice_inst %Get.loc15 [template = %.loc15_11.4 (constants.%.3a7b25.2)]
// CHECK:STDOUT:     %int_5: Core.IntLiteral = int_value 5 [concrete = constants.%int_5]
// CHECK:STDOUT:     %.loc15_18.1: @F.%tuple.type (%tuple.type.300) = tuple_literal (%.loc15_11.2, %int_5) [template = %tuple.loc15_18.2 (constants.%tuple.310)]
// CHECK:STDOUT:     %.loc15_18.2: @F.%.loc15_11.3 (%.1c31c2.2) = splice_inst %.loc15_18.5 [template = %.loc15_18.6 (constants.%.feb)]
// CHECK:STDOUT:     %tuple.loc15_18.1: @F.%tuple.type (%tuple.type.300) = tuple_value (%.loc15_18.2, %int_5) [template = %tuple.loc15_18.3 (constants.%tuple.f28)]
// CHECK:STDOUT:     %.loc15_18.3: @F.%tuple.type (%tuple.type.300) = converted %.loc15_18.1, %tuple.loc15_18.1 [template = %tuple.loc15_18.3 (constants.%tuple.f28)]
// CHECK:STDOUT:     %.loc15_18.4: %empty_tuple.type = splice_inst %.loc15_18.7 [template = %.loc15_18.8 (constants.%.821)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%T.d3e25d.1) {
// CHECK:STDOUT:   %T.patt.loc12_16.2 => constants.%T.patt.b6e8ca.1
// CHECK:STDOUT:   %T.loc12_16.1 => constants.%T.d3e25d.1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%Destroy.facet) {
// CHECK:STDOUT:   %T.patt.loc12_16.2 => constants.%T.patt.b6e8ca.1
// CHECK:STDOUT:   %T.loc12_16.1 => constants.%Destroy.facet
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %.loc14_9.3 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc14_9.4 => constants.%C
// CHECK:STDOUT:   %.loc14_9.5 => <not constant>
// CHECK:STDOUT:   %Get.loc14 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc14_10.5 => <bound method>
// CHECK:STDOUT:   %.loc14_10.6 => <not constant>
// CHECK:STDOUT:   %require_complete.loc14 => constants.%complete_type.10c
// CHECK:STDOUT:   %.loc14_10.7 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc14_10.8 => <not constant>
// CHECK:STDOUT:   %.loc14_10.9 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc14_10.10 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc15_10.3 => constants.%inst.splice_block.426619.5
// CHECK:STDOUT:   %.loc15_10.4 => constants.%C
// CHECK:STDOUT:   %.loc15_10.5 => <not constant>
// CHECK:STDOUT:   %Get.loc15 => constants.%inst.splice_block.426619.6
// CHECK:STDOUT:   %.loc15_11.3 => <bound method>
// CHECK:STDOUT:   %.loc15_11.4 => <not constant>
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.e1a
// CHECK:STDOUT:   %tuple.loc15_18.2 => <not constant>
// CHECK:STDOUT:   %require_complete.loc15_18.1 => constants.%complete_type.1ec
// CHECK:STDOUT:   %require_complete.loc15_18.2 => constants.%complete_type.10c
// CHECK:STDOUT:   %.loc15_18.5 => constants.%inst.splice_block.426619.7
// CHECK:STDOUT:   %.loc15_18.6 => <not constant>
// CHECK:STDOUT:   %tuple.loc15_18.3 => <not constant>
// CHECK:STDOUT:   %.loc15_18.7 => constants.%inst.splice_block.426619.8
// CHECK:STDOUT:   %.loc15_18.8 => constants.%empty_tuple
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
