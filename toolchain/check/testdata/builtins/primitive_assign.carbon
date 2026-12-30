// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/primitives.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/builtins/primitive_assign.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/builtins/primitive_assign.carbon

// --- call.carbon

library "[[@TEST_NAME]]";

fn AssignInt(ref a: i32, b: i32) = "primitive_assign";
fn AssignBool(ref a: bool, b: bool) = "primitive_assign";
fn AssignPointer(ref a: i32*, b: i32*) = "primitive_assign";

fn Call(ref n: i32, m: i32, ref b: bool, c: bool, ref p: i32*, q: i32*) {
  //@dump-sem-ir-begin
  AssignInt(ref n, m);
  AssignBool(ref b, c);
  AssignPointer(ref p, q);
  //@dump-sem-ir-end
}

// --- fail_not_ref.carbon

library "[[@TEST_NAME]]";

// CHECK:STDERR:        ╭─┤ fail_not_ref.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ fn NotRef(a: i32, b: i32) = "primitive_assign";
// CHECK:STDERR:        · ━━━━━━━━━━━┳━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·            ┗━━┫ error: invalid signature for builtin function "primitive_assign"
// CHECK:STDERR:        ·               ┃        [InvalidBuiltinSignature]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn NotRef(a: i32, b: i32) = "primitive_assign";

// --- fail_mixed_types.carbon

library "[[@TEST_NAME]]";

// CHECK:STDERR:        ╭─┤ fail_mixed_types.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ fn MixedTypes(ref a: i32, b: i64) = "primitive_assign";
// CHECK:STDERR:        · ━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·            ┗━━┫ error: invalid signature for builtin function "primitive_assign"
// CHECK:STDERR:        ·               ┃        [InvalidBuiltinSignature]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn MixedTypes(ref a: i32, b: i64) = "primitive_assign";

// --- fail_return_type.carbon

library "[[@TEST_NAME]]";

// CHECK:STDERR:        ╭─┤ fail_return_type.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ fn ReturnType(ref a: i32, b: i32) -> i32 = "primitive_assign";
// CHECK:STDERR:        · ━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·            ┗━━┫ error: invalid signature for builtin function "primitive_assign"
// CHECK:STDERR:        ·               ┃        [InvalidBuiltinSignature]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn ReturnType(ref a: i32, b: i32) -> i32 = "primitive_assign";

// --- fail_class_with_fields.carbon

library "[[@TEST_NAME]]";

// A class does not support a primitive copy: its values are passed by address.
class C {
  var x: i32;
  var y: i32;
}

// CHECK:STDERR:        ╭─┤ fail_class_with_fields.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ fn AssignClass(ref a: C, b: C) = "primitive_assign";
// CHECK:STDERR:        · ━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·            ┗━━┫ error: invalid signature for builtin function "primitive_assign"
// CHECK:STDERR:        ·               ┃        [InvalidBuiltinSignature]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn AssignClass(ref a: C, b: C) = "primitive_assign";

// --- fail_one_param.carbon

library "[[@TEST_NAME]]";

// CHECK:STDERR:        ╭─┤ fail_one_param.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ fn OneParam(ref a: i32) = "primitive_assign";
// CHECK:STDERR:        · ━━━━━━━━━━━┳━━━━━━━━━━━━━
// CHECK:STDERR:        ·            ┗━━┫ error: invalid signature for builtin function "primitive_assign"
// CHECK:STDERR:        ·               ┃        [InvalidBuiltinSignature]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn OneParam(ref a: i32) = "primitive_assign";

// --- fail_three_params.carbon

library "[[@TEST_NAME]]";

// CHECK:STDERR:        ╭─┤ fail_three_params.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ fn ThreeParams(ref a: i32, b: i32, c: i32) = "primitive_assign";
// CHECK:STDERR:        · ━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·            ┗━━┫ error: invalid signature for builtin function "primitive_assign"
// CHECK:STDERR:        ·               ┃        [InvalidBuiltinSignature]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn ThreeParams(ref a: i32, b: i32, c: i32) = "primitive_assign";

// CHECK:STDOUT: --- call.carbon = $call
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %AssignInt.type: type = fn_type @AssignInt [concrete]
// CHECK:STDOUT:   %AssignInt: %AssignInt.type = struct_value () [concrete]
// CHECK:STDOUT:   %AssignBool.type: type = fn_type @AssignBool [concrete]
// CHECK:STDOUT:   %AssignBool: %AssignBool.type = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %AssignPointer.type: type = fn_type @AssignPointer [concrete]
// CHECK:STDOUT:   %AssignPointer: %AssignPointer.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call(%n.param: ref %i32, %m.param: %i32, %b.param: ref bool, %c.param: bool, %p.param: ref %ptr.a17, %q.param: %ptr.a17) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %AssignInt.ref: %AssignInt.type = name_ref AssignInt, file.%AssignInt.decl [concrete = constants.%AssignInt]
// CHECK:STDOUT:   %n.ref: ref %i32 = name_ref n, %n
// CHECK:STDOUT:   %.loc10: %i32 = ref_tag %n.ref
// CHECK:STDOUT:   %m.ref: %i32 = name_ref m, %m
// CHECK:STDOUT:   %AssignInt.call: init %empty_tuple.type = call %AssignInt.ref(%n.ref, %m.ref)
// CHECK:STDOUT:   %AssignBool.ref: %AssignBool.type = name_ref AssignBool, file.%AssignBool.decl [concrete = constants.%AssignBool]
// CHECK:STDOUT:   %b.ref: ref bool = name_ref b, %b
// CHECK:STDOUT:   %.loc11: bool = ref_tag %b.ref
// CHECK:STDOUT:   %c.ref: bool = name_ref c, %c
// CHECK:STDOUT:   %AssignBool.call: init %empty_tuple.type = call %AssignBool.ref(%b.ref, %c.ref)
// CHECK:STDOUT:   %AssignPointer.ref: %AssignPointer.type = name_ref AssignPointer, file.%AssignPointer.decl [concrete = constants.%AssignPointer]
// CHECK:STDOUT:   %p.ref: ref %ptr.a17 = name_ref p, %p
// CHECK:STDOUT:   %.loc12: %ptr.a17 = ref_tag %p.ref
// CHECK:STDOUT:   %q.ref: %ptr.a17 = name_ref q, %q
// CHECK:STDOUT:   %AssignPointer.call: init %empty_tuple.type = call %AssignPointer.ref(%p.ref, %q.ref)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
