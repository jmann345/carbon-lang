// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
// EXTRA-ARGS: --dump-sem-ir-ranges=only
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/return/conditional_val_lifetime.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/return/conditional_val_lifetime.carbon

// A value of class type refers to its object. A temporary made in an arm
// cannot outlive the return statement (ownership.md, rule 3).

// --- fail_todo_fresh_then.carbon
library "[[@TEST_NAME]]";

class C {
  var n: i32;
  impl as Core.Copy { fn Op(self) -> Self { return {.n = self.n}; } }
  impl as Core.DestroyImpl { fn Op(unused ref self) {} }
}

fn Make() -> C { return {.n = 1}; }

fn Pick(b: bool, other: C) -> val C {
  // CHECK:STDERR:        ╭─┤ fail_todo_fresh_then.carbon:[[@LINE+9]]:15
  // CHECK:STDERR: ->     │   return if b then Make() else other;
  // CHECK:STDERR:        ·               ━━━━━┳━━━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `destroying temporaries of a conditionally evaluated operand whose value is not passed by copy`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return if b then Make() else other;
}

// --- fail_todo_fresh_else.carbon
library "[[@TEST_NAME]]";

class C {
  var n: i32;
  impl as Core.DestroyImpl { fn Op(unused ref self) {} }
}

fn Make() -> C { return {.n = 1}; }

fn Pick(b: bool, other: C) -> val C {
  // CHECK:STDERR:        ╭─┤ fail_todo_fresh_else.carbon:[[@LINE+9]]:10
  // CHECK:STDERR: ->     │   return if b then other else Make();
  // CHECK:STDERR:        ·          ━━━━━━━━━━━━━┳━━━━━━━━━━━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `destroying temporaries of a conditionally evaluated operand whose value is not passed by copy`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return if b then other else Make();
}

// --- fail_todo_both_fresh.carbon
library "[[@TEST_NAME]]";

class C {
  var n: i32;
  impl as Core.DestroyImpl { fn Op(unused ref self) {} }
}

fn Make(n: i32) -> C { return {.n = n}; }

fn Pick(b: bool) -> val C {
  // CHECK:STDERR:        ╭─┤ fail_todo_both_fresh.carbon:[[@LINE+9]]:15
  // CHECK:STDERR: ->     │   return if b then Make(1) else Make(2);
  // CHECK:STDERR:        ·               ━━━━━━┳━━━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `destroying temporaries of a conditionally evaluated operand whose value is not passed by copy`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return if b then Make(1) else Make(2);
}

// --- fail_todo_fresh_alias.carbon
library "[[@TEST_NAME]]";

class C {
  var n: i32;
  impl as Core.DestroyImpl { fn Op(unused ref self) {} }
}

fn Make() -> C { return {.n = 1}; }

fn Pick(b: bool, other: C) -> val C {
  // CHECK:STDERR:        ╭─┤ fail_todo_fresh_alias.carbon:[[@LINE+9]]:26
  // CHECK:STDERR: ->     │   let selected: C = if b then Make() else other;
  // CHECK:STDERR:        ·                          ━━━━━┳━━━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `destroying temporaries of a conditionally evaluated operand whose value is not passed by copy`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let selected: C = if b then Make() else other;
  return selected;
}

// --- external_objects.carbon
library "[[@TEST_NAME]]";

class C { var n: i32; }
var global: C = {.n = 1};

// Neither arm makes a new object.
fn Pick(b: bool, left: C, right: C) -> val C {
  return if b then left else right;
}

fn PickAlias(b: bool, left: C, right: C) -> val C {
  let kept: C = left;
  return if b then kept else right;
}

// Ending the binding leaves the caller's object alive.
//@dump-sem-ir-begin
fn PickRef(b: bool, p: C*) -> val C {
  let ref kept: C = *p;
  return if b then kept else global;
}
//@dump-sem-ir-end

// CHECK:STDOUT: --- external_objects.carbon = $external_objects
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %pattern_type.98b: type = pattern_type %C [concrete]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %b.param_patt: %pattern_type.831 = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt: %pattern_type.831 = wrapper_binding_pattern b, %b.param_patt [concrete]
// CHECK:STDOUT:   %.fbb: Core.Form = value_form %C [concrete]
// CHECK:STDOUT:   %.483: %pattern_type.98b = value_return_pattern [concrete]
// CHECK:STDOUT:   %return.patt.b6f: %pattern_type.98b = return_slot_pattern %.483, %C [concrete]
// CHECK:STDOUT:   %ptr.6b6: type = ptr_type %C [concrete]
// CHECK:STDOUT:   %pattern_type.fcb: type = pattern_type %ptr.6b6 [concrete]
// CHECK:STDOUT:   %p.param_patt: %pattern_type.fcb = value_param_pattern [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type.fcb = wrapper_binding_pattern p, %p.param_patt [concrete]
// CHECK:STDOUT:   %PickRef.type: type = fn_type @PickRef [concrete]
// CHECK:STDOUT:   %PickRef: %PickRef.type = struct_value () [concrete]
// CHECK:STDOUT:   %kept.patt.512: %pattern_type.98b = ref_binding_pattern kept [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %PickRef.decl: %PickRef.type = fn_decl @PickRef [concrete = constants.%PickRef] {
// CHECK:STDOUT:     %b.param_patt: %pattern_type.831 = value_param_pattern [concrete = constants.%b.param_patt]
// CHECK:STDOUT:     %b.patt: %pattern_type.831 = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt]
// CHECK:STDOUT:     %p.param_patt: %pattern_type.fcb = value_param_pattern [concrete = constants.%p.param_patt]
// CHECK:STDOUT:     %p.patt: %pattern_type.fcb = wrapper_binding_pattern p, %p.param_patt [concrete = constants.%p.patt]
// CHECK:STDOUT:     %.loc18_31.1: %pattern_type.98b = value_return_pattern [concrete = constants.%.483]
// CHECK:STDOUT:     %return.patt: %pattern_type.98b = return_slot_pattern %.loc18_31.1, %.loc18_31.3 [concrete = constants.%return.patt.b6f]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %C.ref.loc18_35: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:     %.loc18_31.2: Core.Form = value_form %C.ref.loc18_35 [concrete = constants.%.fbb]
// CHECK:STDOUT:     %.loc18_31.3: type = type_component_of %.loc18_31.2 [concrete = constants.%C]
// CHECK:STDOUT:     %b.param: bool = value_param call_param0
// CHECK:STDOUT:     %.loc18_15: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %b: bool = wrapper_binding b, %b.param
// CHECK:STDOUT:     %p.param: %ptr.6b6 = value_param call_param1
// CHECK:STDOUT:     %.loc18_25: type = splice_block %ptr [concrete = constants.%ptr.6b6] {
// CHECK:STDOUT:       %C.ref.loc18_24: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:       %ptr: type = ptr_type %C.ref.loc18_24 [concrete = constants.%ptr.6b6]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: %ptr.6b6 = wrapper_binding p, %p.param
// CHECK:STDOUT:     %.loc18_31.4: %C = value_return
// CHECK:STDOUT:     %return: %C = return_slot %.loc18_31.4
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @PickRef(%b.param: bool, %p.param: %ptr.6b6) -> val %C {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %p.ref: %ptr.6b6 = name_ref p, %p
// CHECK:STDOUT:   %.loc19: ref %C = deref %p.ref
// CHECK:STDOUT:   %C.ref.loc19: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:   %kept: ref %C = wrapper_binding kept, %.loc19
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %kept.patt: %pattern_type.98b = ref_binding_pattern kept [concrete = constants.%kept.patt.512]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %b.ref: bool = name_ref b, %b
// CHECK:STDOUT:   if %b.ref br !if.expr.then else br !if.expr.else
// CHECK:STDOUT:
// CHECK:STDOUT: !if.expr.then:
// CHECK:STDOUT:   %kept.ref: ref %C = name_ref kept, %kept
// CHECK:STDOUT:   %.loc20_20: %C = acquire_value %kept.ref
// CHECK:STDOUT:   br !if.expr.result(%.loc20_20)
// CHECK:STDOUT:
// CHECK:STDOUT: !if.expr.else:
// CHECK:STDOUT:   %global.ref: ref %C = name_ref global, file.%global [concrete = file.%global.var]
// CHECK:STDOUT:   %.loc20_30: %C = acquire_value %global.ref
// CHECK:STDOUT:   br !if.expr.result(%.loc20_30)
// CHECK:STDOUT:
// CHECK:STDOUT: !if.expr.result:
// CHECK:STDOUT:   %.loc20_10: %C = block_arg !if.expr.result
// CHECK:STDOUT:   return %.loc20_10
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @__global_init() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
