// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
// EXTRA-ARGS: --dump-sem-ir-ranges=only
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/return/val_form.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/return/val_form.carbon

// --- param.carbon
library "[[@TEST_NAME]]";

class C { var a: i32; }

//@dump-sem-ir-begin
fn F(c: C) ->? form(val C) {
  return c;
}
//@dump-sem-ir-end

// --- fail_dangling_local.carbon
library "[[@TEST_NAME]]";

class C { var a: i32; }

fn F() ->? form(val C) {
  var c: C = {.a = 1};
  // CHECK:STDERR:        ╭─┤ fail_dangling_local.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   return c;
  // CHECK:STDERR:        ·   ┳━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: returned value refers to a local object that ends when the
  // CHECK:STDERR:        ·      ┃        function returns
  // CHECK:STDERR:        ·      ┃        [ReturnValueOfLocal]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return c;
}

// --- fail_dangling_temporary.carbon
library "[[@TEST_NAME]]";

class C { var a: i32; }

fn F() ->? form(val C) {
  // CHECK:STDERR:        ╭─┤ fail_dangling_temporary.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   return {.a = 1};
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: returned value refers to a local object that ends when the
  // CHECK:STDERR:        ·      ┃        function returns
  // CHECK:STDERR:        ·      ┃        [ReturnValueOfLocal]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return {.a = 1};
}

// --- field_of_result.carbon
library "[[@TEST_NAME]]";

class C { var a: i32; var b: i32; }

fn F(p: C*) -> val C { return *p; }

// A field of a class value is an ephemeral reference into the object that the
// value points to, from which a value is acquired, as for a class parameter.
fn G(p: C*) -> i32 {
  //@dump-sem-ir-begin
  let b: i32 = F(p).b;
  //@dump-sem-ir-end
  return b;
}

fn H(c: C) -> i32 {
  //@dump-sem-ir-begin
  let b: i32 = c.b;
  //@dump-sem-ir-end
  return b;
}

// CHECK:STDOUT: --- param.carbon = $param
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %pattern_type.98b: type = pattern_type %C [concrete]
// CHECK:STDOUT:   %c.param_patt: %pattern_type.98b = value_param_pattern [concrete]
// CHECK:STDOUT:   %c.patt: %pattern_type.98b = wrapper_binding_pattern c, %c.param_patt [concrete]
// CHECK:STDOUT:   %.fbb: Core.Form = value_form %C [concrete]
// CHECK:STDOUT:   %.483: %pattern_type.98b = value_return_pattern [concrete]
// CHECK:STDOUT:   %return.patt: %pattern_type.98b = return_slot_pattern %.483, %C [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %c.param_patt: %pattern_type.98b = value_param_pattern [concrete = constants.%c.param_patt]
// CHECK:STDOUT:     %c.patt: %pattern_type.98b = wrapper_binding_pattern c, %c.param_patt [concrete = constants.%c.patt]
// CHECK:STDOUT:     %.loc6_21.1: %pattern_type.98b = value_return_pattern [concrete = constants.%.483]
// CHECK:STDOUT:     %return.patt: %pattern_type.98b = return_slot_pattern %.loc6_21.1, %.loc6_21.3 [concrete = constants.%return.patt]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %C.ref.loc6_25: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:     %.loc6_21.2: Core.Form = value_form %C.ref.loc6_25 [concrete = constants.%.fbb]
// CHECK:STDOUT:     %.loc6_21.3: type = type_component_of %.loc6_21.2 [concrete = constants.%C]
// CHECK:STDOUT:     %c.param: %C = value_param call_param0
// CHECK:STDOUT:     %C.ref.loc6_9: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:     %c: %C = wrapper_binding c, %c.param
// CHECK:STDOUT:     %.loc6_21.4: %C = value_return
// CHECK:STDOUT:     %return: %C = return_slot %.loc6_21.4
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%c.param: %C) -> val %C {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %c.ref: %C = name_ref c, %c
// CHECK:STDOUT:   return %c.ref
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- field_of_result.carbon = $field_of_result
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %C.elem: type = unbound_element_type %C, %i32 [concrete]
// CHECK:STDOUT:   %ptr.6b6: type = ptr_type %C [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %b.patt: %pattern_type.d94 = value_binding_pattern b [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @G(%p.param: %ptr.6b6) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %F.ref: %F.type = name_ref F, file.%F.decl [concrete = constants.%F]
// CHECK:STDOUT:   %p.ref: %ptr.6b6 = name_ref p, %p
// CHECK:STDOUT:   %F.call: %C = call %F.ref(%p.ref)
// CHECK:STDOUT:   %b.ref.loc11: %C.elem = name_ref b, @C.%field_decl.loc3_28 [concrete = @C.%field_decl.loc3_28]
// CHECK:STDOUT:   %.loc11_20.1: ref %i32 = class_element_access %F.call, element1
// CHECK:STDOUT:   %.loc11_20.2: %i32 = acquire_value %.loc11_20.1
// CHECK:STDOUT:   %i32.loc11: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %b: %i32 = wrapper_binding b, %.loc11_20.2
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %b.patt: %pattern_type.d94 = value_binding_pattern b [concrete = constants.%b.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @H(%c.param: %C) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %c.ref: %C = name_ref c, %c
// CHECK:STDOUT:   %b.ref.loc18: %C.elem = name_ref b, @C.%field_decl.loc3_28 [concrete = @C.%field_decl.loc3_28]
// CHECK:STDOUT:   %.loc18_17.1: ref %i32 = class_element_access %c.ref, element1
// CHECK:STDOUT:   %.loc18_17.2: %i32 = acquire_value %.loc18_17.1
// CHECK:STDOUT:   %i32.loc18: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %b: %i32 = wrapper_binding b, %.loc18_17.2
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %b.patt: %pattern_type.d94 = value_binding_pattern b [concrete = constants.%b.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
