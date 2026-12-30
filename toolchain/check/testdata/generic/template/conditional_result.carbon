// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/generic/template/conditional_result.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/generic/template/conditional_result.carbon

// --- fail_todo_borrow_trivial.carbon
library "[[@TEST_NAME]]";

// The result refers to the selected object. The fresh object dies at the
// return even though there is no destructor to call.
class C {
  var n: i32;
  fn Make() -> Self { return {.n = 1}; }
}
fn Pick[template T: type](b: bool, other: T) -> val T {
  // CHECK:STDERR:        ╭─┤ fail_todo_borrow_trivial.carbon:[[@LINE+14]]:15
  // CHECK:STDERR: ->     │   return if b then T.Make() else other;
  // CHECK:STDERR:        ·               ━━━━━━┳━━━━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `destroying temporaries of a conditionally evaluated operand whose value is not passed by copy`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        │ }
  // CHECK:STDERR:        │ fn Use(b: bool, c: C) -> i32 { return Pick(b, c).n; }
  // CHECK:STDERR:        ·                                       ┬───
  // CHECK:STDERR:        ·                                       ╰──┤ in monomorphization of `Pick(C)` here
  // CHECK:STDERR:        ·                                          │ [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return if b then T.Make() else other;
}
fn Use(b: bool, c: C) -> i32 { return Pick(b, c).n; }

// --- fail_todo_borrow_alias.carbon
library "[[@TEST_NAME]]";

// A binding can keep the temporary alive until the end of Pick. Neither
// the binding nor the existence of a copy operation makes a copy here.
class C {
  var n: i32;
  fn Make() -> Self { return {.n = 1}; }
  impl as Core.Copy { fn Op(self) -> Self { return {.n = self.n}; } }
  impl as Core.DestroyImpl { fn Op(unused ref self) {} }
}
fn Pick[template T: type](b: bool, other: T) -> val T {
  // CHECK:STDERR:        ╭─┤ fail_todo_borrow_alias.carbon:[[@LINE+14]]:21
  // CHECK:STDERR: ->     │   let selected: T = if b then other else T.Make();
  // CHECK:STDERR:        ·                     ━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `destroying temporaries of a conditionally evaluated operand whose value is not passed by copy`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ fn Use(b: bool, c: C) -> i32 { return Pick(b, c).n; }
  // CHECK:STDERR:        ·                                       ┬───
  // CHECK:STDERR:        ·                                       ╰──┤ in monomorphization of `Pick(C)` here
  // CHECK:STDERR:        ·                                          │ [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let selected: T = if b then other else T.Make();
  return selected;
}
fn Use(b: bool, c: C) -> i32 { return Pick(b, c).n; }

// --- fail_owner_without_copy.carbon
library "[[@TEST_NAME]]";

// The conditional produces a value. Initializing an owned result from
// that value requires a copy, including when the caller's object wins.
class C {
  var n: i32;
  fn Make() -> Self { return {.n = 1}; }
}
fn Pick[template T: type](b: bool, other: T) -> T {
  // CHECK:STDERR:        ╭─┤ fail_owner_without_copy.carbon:[[@LINE+11]]:10
  // CHECK:STDERR: ->     │   return if b then T.Make() else other;
  // CHECK:STDERR:        ·          ━━┳━
  // CHECK:STDERR:        ·            ┗━━┫ error: cannot copy value of type `C` [CopyOfUncopyableType]
  // CHECK:STDERR:        │ }
  // CHECK:STDERR:        │ fn Use(b: bool, c: C) -> i32 { return Pick(b, c).n; }
  // CHECK:STDERR:        ·                                       ┬───
  // CHECK:STDERR:        ·                                       ╰──┤ in monomorphization of `Pick(C)` here
  // CHECK:STDERR:        ·                                          │ [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return if b then T.Make() else other;
}
fn Use(b: bool, c: C) -> i32 { return Pick(b, c).n; }

// --- owner_with_copy.carbon
library "[[@TEST_NAME]]";

class C {
  var n: i32;
  fn Make() -> Self { return {.n = 1}; }
  impl as Core.Copy { fn Op(self) -> Self { return {.n = self.n}; } }
  impl as Core.DestroyImpl { fn Op(unused ref self) {} }
}
fn Pick[template T: type](b: bool, other: T) -> T {
  return if b then T.Make() else other;
}
fn Use(b: bool, c: C) -> i32 { return Pick(b, c).n; }

// --- borrow_parameters.carbon
library "[[@TEST_NAME]]";

// Both objects survive the call. Returning their values needs no copy.
class C { var n: i32; }
fn Pick[template T: type](b: bool, left: T, right: T) -> val T {
  return if b then left else right;
}
fn Use(b: bool, x: C, y: C) -> i32 { return Pick(b, x, y).n; }

// --- copied_projection.carbon
library "[[@TEST_NAME]]";

// Whether the selected field is passed by copy is known in the specific.
// The integer survives the destruction of the object it came from.
class C {
  var n: i32;
  fn Make() -> Self { return {.n = 1}; }
  impl as Core.DestroyImpl { fn Op(unused ref self) {} }
}
fn Read[template T: type](b: bool, other: T) -> val i32 {
  //@dump-sem-ir-begin
  return if b then T.Make().n else other.n;
  //@dump-sem-ir-end
}
fn Use(b: bool, c: C) -> i32 { return Read(b, c); }

// CHECK:STDOUT: --- copied_projection.carbon = $copied_projection
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %C.elem: type = unbound_element_type %C, %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.98b: type = pattern_type %C [concrete]
// CHECK:STDOUT:   %C.Make.type: type = fn_type @C.Make [concrete]
// CHECK:STDOUT:   %C.Make: %C.Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.2bd: <witness> = impl_witness @C.as.DestroyImpl.impl.%DestroyImpl.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.f66dc0.1: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.d9fe7a.1: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.e6836e.2: type = pattern_type %T.d9fe7a.1 [template]
// CHECK:STDOUT:   %other.param_patt.a30: %pattern_type.e6836e.2 = value_param_pattern [template]
// CHECK:STDOUT:   %other.patt.19d: %pattern_type.e6836e.2 = wrapper_binding_pattern other, %other.param_patt.a30 [template]
// CHECK:STDOUT:   %.695: type = type_of_inst @Read.%Make [template]
// CHECK:STDOUT:   %.e6b: %.695 = splice_inst @Read.%Make [template]
// CHECK:STDOUT:   %.5e1: type = type_of_inst @Read.%.loc12_27.6 [template]
// CHECK:STDOUT:   %.03f: %.5e1 = splice_inst @Read.%.loc12_27.6 [template]
// CHECK:STDOUT:   %.237907.1: type = type_of_inst @Read.%n.loc12_28 [template]
// CHECK:STDOUT:   %.f9658d.1: %.237907.1 = splice_inst @Read.%n.loc12_28 [template]
// CHECK:STDOUT:   %require_complete.b43: <witness> = require_complete_type %.237907.1 [template]
// CHECK:STDOUT:   %.7376ff.1: %.237907.1 = splice_inst @Read.%.loc12_28.12 [template]
// CHECK:STDOUT:   %false: bool = bool_literal false [concrete]
// CHECK:STDOUT:   %.5a2: %empty_tuple.type = splice_inst @Read.%.loc12_21.8 [template]
// CHECK:STDOUT:   %.3ef: %empty_tuple.type = splice_inst @Read.%.loc12_21.9 [template]
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete]
// CHECK:STDOUT:   %.c3f: %empty_tuple.type = splice_inst @Read.%.loc12_27.9 [template]
// CHECK:STDOUT:   %.0db: %empty_tuple.type = splice_inst @Read.%.loc12_27.10 [template]
// CHECK:STDOUT:   %.acfb46.1: %empty_tuple.type = splice_inst @Read.%.loc12_28.14 [template]
// CHECK:STDOUT:   %.33d995.1: %empty_tuple.type = splice_inst @Read.%.loc12_28.15 [template]
// CHECK:STDOUT:   %.f1451d.1: %empty_tuple.type = splice_inst @Read.%.loc12_28.18 [template]
// CHECK:STDOUT:   %.cd2b8a.1: %empty_tuple.type = splice_inst @Read.%.loc12_28.19 [template]
// CHECK:STDOUT:   %.237907.2: type = type_of_inst @Read.%n.loc12_41 [template]
// CHECK:STDOUT:   %.f9658d.2: %.237907.2 = splice_inst @Read.%n.loc12_41 [template]
// CHECK:STDOUT:   %.7376ff.2: %.237907.1 = splice_inst @Read.%.loc12_31.9 [template]
// CHECK:STDOUT:   %.acfb46.2: %empty_tuple.type = splice_inst @Read.%.loc12_41.8 [template]
// CHECK:STDOUT:   %.33d995.2: %empty_tuple.type = splice_inst @Read.%.loc12_41.9 [template]
// CHECK:STDOUT:   %.f1451d.2: %empty_tuple.type = splice_inst @Read.%.loc12_31.12 [template]
// CHECK:STDOUT:   %.cd2b8a.2: %empty_tuple.type = splice_inst @Read.%.loc12_31.13 [template]
// CHECK:STDOUT:   %.232: %i32 = splice_inst @Read.%.loc12_43.3 [template]
// CHECK:STDOUT:   %.a6e: %empty_tuple.type = splice_inst @Read.%.loc12_43.5 [template]
// CHECK:STDOUT:   %.f55bf4.1: %empty_tuple.type = splice_inst @Read.%.loc12_31.16 [template]
// CHECK:STDOUT:   %.7bf618.1: %empty_tuple.type = splice_inst @Read.%.loc12_31.18 [template]
// CHECK:STDOUT:   %.f55bf4.2: %empty_tuple.type = splice_inst @Read.%.loc12_15.10 [template]
// CHECK:STDOUT:   %.7bf618.2: %empty_tuple.type = splice_inst @Read.%.loc12_15.12 [template]
// CHECK:STDOUT:   %.7a5: %empty_tuple.type = splice_inst @Read.%.loc12_15.14 [template]
// CHECK:STDOUT:   %.9d6: %empty_tuple.type = splice_inst @Read.%.loc12_15.16 [template]
// CHECK:STDOUT:   %other.param_patt.d59: %pattern_type.98b = value_param_pattern [concrete]
// CHECK:STDOUT:   %other.patt.725: %pattern_type.98b = wrapper_binding_pattern other, %other.param_patt.d59 [concrete]
// CHECK:STDOUT:   %inst.name_ref: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %Make.ref: %C.Make.type = name_ref Make, @C.%C.Make.decl [concrete = %C.Make]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.bc1: init %C = splice_block %C.Make.call {
// CHECK:STDOUT:       %.29d: ref %C = temporary_storage
// CHECK:STDOUT:       %C.Make.call: init %C to %.29d = call %C.Make()
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.bfe: ref %i32 = splice_block %.712 {
// CHECK:STDOUT:       %n.ref.8d45b8.2: %C.elem = name_ref n, @C.%field_decl [concrete = @C.%field_decl]
// CHECK:STDOUT:       %.be5: ref %C = temporary %.29d, %.bc1
// CHECK:STDOUT:       %.712: ref %i32 = class_element_access %.be5, element0
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.acquire_value: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.20a: %i32 = acquire_value %.bfe
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.1: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.5: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.3: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.6: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.4: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.7: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.5: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc12_27.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.3: %SubobjectDestroy.WithSelf.Op.type.2cb159.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %ptr.6b6: type = ptr_type %C [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.8: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.d0b: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {
// CHECK:STDOUT:       %.3b4: ref %ptr.6b6 = temporary_storage
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.9: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.774: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {
// CHECK:STDOUT:       %addr: %ptr.6b6 = addr_of %.be5
// CHECK:STDOUT:       assign %.3b4, %addr
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.10: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.6: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.11: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.7: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.12: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.0ee: %i32 = splice_block %.188 {
// CHECK:STDOUT:       %.145: %C = specific_inst @Read.%other.ref, @Read(%C)
// CHECK:STDOUT:       %n.ref.8d45b8.1: %C.elem = name_ref n, @C.%field_decl [concrete = @C.%field_decl]
// CHECK:STDOUT:       %.09e: ref %i32 = class_element_access %.145, element0
// CHECK:STDOUT:       %.188: %i32 = acquire_value %.09e
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.13: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.157: %i32 = splice_block %.0ee {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.14: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.8: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.15: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.9: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.16: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.10: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.17: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.11: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.18: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.12: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.specific_inst: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.666: %i32 = specific_inst @Read.%.loc12_10, @Read(%C)
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.19: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.13: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.20: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.14: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.21: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.15: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.22: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.16: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Destroy.facet.508b58.1: %Destroy.type = facet_value %C, (%DestroyImpl.impl_witness.2bd, %custom_witness.d60edf.3) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.23: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.6b7: init %empty_tuple.type = splice_block %SelfDestruct.call {
// CHECK:STDOUT:       %.cfd: %ptr.6b6 = acquire_value %.3b4
// CHECK:STDOUT:       %.d9c: ref %C = deref %.cfd
// CHECK:STDOUT:       %Destroy.facet.508b58.2: %Destroy.type = facet_value %C, (%DestroyImpl.impl_witness.2bd, %custom_witness.d60edf.3) [concrete = %Destroy.facet.508b58.1]
// CHECK:STDOUT:       %.24028d.1: %Destroy.type = converted %C, %Destroy.facet.508b58.2 [concrete = %Destroy.facet.508b58.1]
// CHECK:STDOUT:       %Destroy.facet.508b58.3: %Destroy.type = facet_value %C, (%DestroyImpl.impl_witness.2bd, %custom_witness.d60edf.3) [concrete = %Destroy.facet.508b58.1]
// CHECK:STDOUT:       %.24028d.2: %Destroy.type = converted %C, %Destroy.facet.508b58.3 [concrete = %Destroy.facet.508b58.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn.2b7a71.2(%.d9c)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.24: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.17: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.25: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.18: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Read(%T.loc10_19.2: type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Make: <instruction> = access_member_action %T.ref.loc12, Make [template]
// CHECK:STDOUT:   %.loc12_21.6: type = type_of_inst %Make [template = %.loc12_21.6 (constants.%.695)]
// CHECK:STDOUT:   %.loc12_21.7: @Read.%.loc12_21.6 (%.695) = splice_inst %Make [template = %.loc12_21.7 (constants.%.e6b)]
// CHECK:STDOUT:   %.loc12_27.6: <instruction> = call_action (%.loc12_21.4), false [template]
// CHECK:STDOUT:   %.loc12_27.7: type = type_of_inst %.loc12_27.6 [template = %.loc12_27.7 (constants.%.5e1)]
// CHECK:STDOUT:   %.loc12_27.8: @Read.%.loc12_27.7 (%.5e1) = splice_inst %.loc12_27.6 [template = %.loc12_27.8 (constants.%.03f)]
// CHECK:STDOUT:   %n.loc12_28: <instruction> = access_member_action %.loc12_27.4, n [template]
// CHECK:STDOUT:   %.loc12_28.10: type = type_of_inst %n.loc12_28 [template = %.loc12_28.10 (constants.%.237907.1)]
// CHECK:STDOUT:   %.loc12_28.11: @Read.%.loc12_28.10 (%.237907.1) = splice_inst %n.loc12_28 [template = %.loc12_28.11 (constants.%.f9658d.1)]
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %.loc12_28.10 [template = %require_complete (constants.%require_complete.b43)]
// CHECK:STDOUT:   %.loc12_28.12: <instruction> = convert_to_value_action %.loc12_28.6, %.loc12_28.10 [template]
// CHECK:STDOUT:   %.loc12_28.13: @Read.%.loc12_28.10 (%.237907.1) = splice_inst %.loc12_28.12 [template = %.loc12_28.13 (constants.%.7376ff.1)]
// CHECK:STDOUT:   %.loc12_15.9: <instruction> = check_conditional_result_action (%Make, %.loc12_27.6, %n.loc12_28, %.loc12_28.12), %.loc12_28.10 [template]
// CHECK:STDOUT:   %.loc12_21.8: <instruction> = guard_temporaries_action %Make, false [template]
// CHECK:STDOUT:   %.loc12_21.9: <instruction> = guard_temporaries_action %Make, true [template]
// CHECK:STDOUT:   %.loc12_21.10: %empty_tuple.type = splice_inst %.loc12_21.8 [template = %.loc12_21.10 (constants.%.5a2)]
// CHECK:STDOUT:   %.loc12_21.11: %empty_tuple.type = splice_inst %.loc12_21.9 [template = %.loc12_21.11 (constants.%.3ef)]
// CHECK:STDOUT:   %.loc12_27.9: <instruction> = guard_temporaries_action %.loc12_27.6, false [template]
// CHECK:STDOUT:   %.loc12_27.10: <instruction> = guard_temporaries_action %.loc12_27.6, true [template]
// CHECK:STDOUT:   %.loc12_27.11: %empty_tuple.type = splice_inst %.loc12_27.9 [template = %.loc12_27.11 (constants.%.c3f)]
// CHECK:STDOUT:   %.loc12_27.12: %empty_tuple.type = splice_inst %.loc12_27.10 [template = %.loc12_27.12 (constants.%.0db)]
// CHECK:STDOUT:   %.loc12_28.14: <instruction> = guard_temporaries_action %n.loc12_28, false [template]
// CHECK:STDOUT:   %.loc12_28.15: <instruction> = guard_temporaries_action %n.loc12_28, true [template]
// CHECK:STDOUT:   %.loc12_28.16: %empty_tuple.type = splice_inst %.loc12_28.14 [template = %.loc12_28.16 (constants.%.acfb46.1)]
// CHECK:STDOUT:   %.loc12_28.17: %empty_tuple.type = splice_inst %.loc12_28.15 [template = %.loc12_28.17 (constants.%.33d995.1)]
// CHECK:STDOUT:   %.loc12_28.18: <instruction> = guard_temporaries_action %.loc12_28.12, false [template]
// CHECK:STDOUT:   %.loc12_28.19: <instruction> = guard_temporaries_action %.loc12_28.12, true [template]
// CHECK:STDOUT:   %.loc12_28.20: %empty_tuple.type = splice_inst %.loc12_28.18 [template = %.loc12_28.20 (constants.%.f1451d.1)]
// CHECK:STDOUT:   %.loc12_28.21: %empty_tuple.type = splice_inst %.loc12_28.19 [template = %.loc12_28.21 (constants.%.cd2b8a.1)]
// CHECK:STDOUT:   %n.loc12_41: <instruction> = access_member_action %other.ref, n [template]
// CHECK:STDOUT:   %.loc12_41.6: type = type_of_inst %n.loc12_41 [template = %.loc12_41.6 (constants.%.237907.2)]
// CHECK:STDOUT:   %.loc12_41.7: @Read.%.loc12_41.6 (%.237907.2) = splice_inst %n.loc12_41 [template = %.loc12_41.7 (constants.%.f9658d.2)]
// CHECK:STDOUT:   %.loc12_31.9: <instruction> = convert_to_value_action %.loc12_41.4, %.loc12_28.10 [template]
// CHECK:STDOUT:   %.loc12_31.10: @Read.%.loc12_28.10 (%.237907.1) = splice_inst %.loc12_31.9 [template = %.loc12_31.10 (constants.%.7376ff.2)]
// CHECK:STDOUT:   %.loc12_31.11: <instruction> = check_conditional_result_action (%n.loc12_41, %.loc12_31.9), %.loc12_28.10 [template]
// CHECK:STDOUT:   %.loc12_41.8: <instruction> = guard_temporaries_action %n.loc12_41, false [template]
// CHECK:STDOUT:   %.loc12_41.9: <instruction> = guard_temporaries_action %n.loc12_41, true [template]
// CHECK:STDOUT:   %.loc12_41.10: %empty_tuple.type = splice_inst %.loc12_41.8 [template = %.loc12_41.10 (constants.%.acfb46.2)]
// CHECK:STDOUT:   %.loc12_41.11: %empty_tuple.type = splice_inst %.loc12_41.9 [template = %.loc12_41.11 (constants.%.33d995.2)]
// CHECK:STDOUT:   %.loc12_31.12: <instruction> = guard_temporaries_action %.loc12_31.9, false [template]
// CHECK:STDOUT:   %.loc12_31.13: <instruction> = guard_temporaries_action %.loc12_31.9, true [template]
// CHECK:STDOUT:   %.loc12_31.14: %empty_tuple.type = splice_inst %.loc12_31.12 [template = %.loc12_31.14 (constants.%.f1451d.2)]
// CHECK:STDOUT:   %.loc12_31.15: %empty_tuple.type = splice_inst %.loc12_31.13 [template = %.loc12_31.15 (constants.%.cd2b8a.2)]
// CHECK:STDOUT:   %.loc12_43.3: <instruction> = convert_to_value_action %.loc12_10, constants.%i32 [template]
// CHECK:STDOUT:   %.loc12_43.4: %i32 = splice_inst %.loc12_43.3 [template = %.loc12_43.4 (constants.%.232)]
// CHECK:STDOUT:   %.loc12_43.5: <instruction> = destroy_temporaries_action (%.loc12_43.3) [template]
// CHECK:STDOUT:   %.loc12_43.6: %empty_tuple.type = splice_inst %.loc12_43.5 [template = %.loc12_43.6 (constants.%.a6e)]
// CHECK:STDOUT:   %.loc12_31.16: <instruction> = destroy_temporaries_action (%.loc12_31.9) [template]
// CHECK:STDOUT:   %.loc12_31.17: %empty_tuple.type = splice_inst %.loc12_31.16 [template = %.loc12_31.17 (constants.%.f55bf4.1)]
// CHECK:STDOUT:   %.loc12_31.18: <instruction> = destroy_temporaries_action (%n.loc12_41) [template]
// CHECK:STDOUT:   %.loc12_31.19: %empty_tuple.type = splice_inst %.loc12_31.18 [template = %.loc12_31.19 (constants.%.7bf618.1)]
// CHECK:STDOUT:   %.loc12_15.10: <instruction> = destroy_temporaries_action (%.loc12_28.12) [template]
// CHECK:STDOUT:   %.loc12_15.11: %empty_tuple.type = splice_inst %.loc12_15.10 [template = %.loc12_15.11 (constants.%.f55bf4.2)]
// CHECK:STDOUT:   %.loc12_15.12: <instruction> = destroy_temporaries_action (%n.loc12_28) [template]
// CHECK:STDOUT:   %.loc12_15.13: %empty_tuple.type = splice_inst %.loc12_15.12 [template = %.loc12_15.13 (constants.%.7bf618.2)]
// CHECK:STDOUT:   %.loc12_15.14: <instruction> = destroy_temporaries_action (%.loc12_27.6) [template]
// CHECK:STDOUT:   %.loc12_15.15: %empty_tuple.type = splice_inst %.loc12_15.14 [template = %.loc12_15.15 (constants.%.7a5)]
// CHECK:STDOUT:   %.loc12_15.16: <instruction> = destroy_temporaries_action (%Make) [template]
// CHECK:STDOUT:   %.loc12_15.17: %empty_tuple.type = splice_inst %.loc12_15.16 [template = %.loc12_15.17 (constants.%.9d6)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%b.param: bool, %other.param: @Read.%T.loc10_19.1 (%T.d9fe7a.1)) -> val %i32 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %b.ref: bool = name_ref b, %b
// CHECK:STDOUT:     %.loc12_21.1: ref bool = temporary_storage
// CHECK:STDOUT:     %false.loc12_21: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:     assign %.loc12_21.1, %false.loc12_21
// CHECK:STDOUT:     %.loc12_21.2: %empty_tuple.type = splice_inst %.loc12_21.8 [template = %.loc12_21.10 (constants.%.5a2)]
// CHECK:STDOUT:     %.loc12_27.1: ref bool = temporary_storage
// CHECK:STDOUT:     %false.loc12_27: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:     assign %.loc12_27.1, %false.loc12_27
// CHECK:STDOUT:     %.loc12_27.2: %empty_tuple.type = splice_inst %.loc12_27.9 [template = %.loc12_27.11 (constants.%.c3f)]
// CHECK:STDOUT:     %.loc12_28.1: ref bool = temporary_storage
// CHECK:STDOUT:     %false.loc12_28.1: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:     assign %.loc12_28.1, %false.loc12_28.1
// CHECK:STDOUT:     %.loc12_28.2: %empty_tuple.type = splice_inst %.loc12_28.14 [template = %.loc12_28.16 (constants.%.acfb46.1)]
// CHECK:STDOUT:     %.loc12_28.3: ref bool = temporary_storage
// CHECK:STDOUT:     %false.loc12_28.2: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:     assign %.loc12_28.3, %false.loc12_28.2
// CHECK:STDOUT:     %.loc12_28.4: %empty_tuple.type = splice_inst %.loc12_28.18 [template = %.loc12_28.20 (constants.%.f1451d.1)]
// CHECK:STDOUT:     %.loc12_41.1: ref bool = temporary_storage
// CHECK:STDOUT:     %false.loc12_41: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:     assign %.loc12_41.1, %false.loc12_41
// CHECK:STDOUT:     %.loc12_41.2: %empty_tuple.type = splice_inst %.loc12_41.8 [template = %.loc12_41.10 (constants.%.acfb46.2)]
// CHECK:STDOUT:     %.loc12_31.1: ref bool = temporary_storage
// CHECK:STDOUT:     %false.loc12_31: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:     assign %.loc12_31.1, %false.loc12_31
// CHECK:STDOUT:     %.loc12_31.2: %empty_tuple.type = splice_inst %.loc12_31.12 [template = %.loc12_31.14 (constants.%.f1451d.2)]
// CHECK:STDOUT:     if %b.ref br !if.expr.then else br !if.expr.else
// CHECK:STDOUT:
// CHECK:STDOUT:   !if.expr.then:
// CHECK:STDOUT:     %T.ref.loc12: type = name_ref T, %T.loc10_19.2 [template = %T.loc10_19.1 (constants.%T.d9fe7a.1)]
// CHECK:STDOUT:     %.loc12_21.3: type = type_of_inst %Make [template = %.loc12_21.6 (constants.%.695)]
// CHECK:STDOUT:     %.loc12_21.4: @Read.%.loc12_21.6 (%.695) = splice_inst %Make [template = %.loc12_21.7 (constants.%.e6b)]
// CHECK:STDOUT:     %.loc12_27.3: type = type_of_inst %.loc12_27.6 [template = %.loc12_27.7 (constants.%.5e1)]
// CHECK:STDOUT:     %.loc12_27.4: @Read.%.loc12_27.7 (%.5e1) = splice_inst %.loc12_27.6 [template = %.loc12_27.8 (constants.%.03f)]
// CHECK:STDOUT:     %.loc12_28.5: type = type_of_inst %n.loc12_28 [template = %.loc12_28.10 (constants.%.237907.1)]
// CHECK:STDOUT:     %.loc12_28.6: @Read.%.loc12_28.10 (%.237907.1) = splice_inst %n.loc12_28 [template = %.loc12_28.11 (constants.%.f9658d.1)]
// CHECK:STDOUT:     %.loc12_28.7: @Read.%.loc12_28.10 (%.237907.1) = splice_inst %.loc12_28.12 [template = %.loc12_28.13 (constants.%.7376ff.1)]
// CHECK:STDOUT:     %.loc12_21.5: %empty_tuple.type = splice_inst %.loc12_21.9 [template = %.loc12_21.11 (constants.%.3ef)]
// CHECK:STDOUT:     %true.loc12_21: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:     assign %.loc12_21.1, %true.loc12_21
// CHECK:STDOUT:     %.loc12_27.5: %empty_tuple.type = splice_inst %.loc12_27.10 [template = %.loc12_27.12 (constants.%.0db)]
// CHECK:STDOUT:     %true.loc12_27: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:     assign %.loc12_27.1, %true.loc12_27
// CHECK:STDOUT:     %.loc12_28.8: %empty_tuple.type = splice_inst %.loc12_28.15 [template = %.loc12_28.17 (constants.%.33d995.1)]
// CHECK:STDOUT:     %true.loc12_28.1: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:     assign %.loc12_28.1, %true.loc12_28.1
// CHECK:STDOUT:     %.loc12_28.9: %empty_tuple.type = splice_inst %.loc12_28.19 [template = %.loc12_28.21 (constants.%.cd2b8a.1)]
// CHECK:STDOUT:     %true.loc12_28.2: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:     assign %.loc12_28.3, %true.loc12_28.2
// CHECK:STDOUT:     br !if.expr.result(%.loc12_28.7)
// CHECK:STDOUT:
// CHECK:STDOUT:   !if.expr.else:
// CHECK:STDOUT:     %other.ref: @Read.%T.loc10_19.1 (%T.d9fe7a.1) = name_ref other, %other
// CHECK:STDOUT:     %.loc12_41.3: type = type_of_inst %n.loc12_41 [template = %.loc12_41.6 (constants.%.237907.2)]
// CHECK:STDOUT:     %.loc12_41.4: @Read.%.loc12_41.6 (%.237907.2) = splice_inst %n.loc12_41 [template = %.loc12_41.7 (constants.%.f9658d.2)]
// CHECK:STDOUT:     %.loc12_31.3: @Read.%.loc12_28.10 (%.237907.1) = splice_inst %.loc12_31.9 [template = %.loc12_31.10 (constants.%.7376ff.2)]
// CHECK:STDOUT:     %.loc12_41.5: %empty_tuple.type = splice_inst %.loc12_41.9 [template = %.loc12_41.11 (constants.%.33d995.2)]
// CHECK:STDOUT:     %true.loc12_41: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:     assign %.loc12_41.1, %true.loc12_41
// CHECK:STDOUT:     %.loc12_31.4: %empty_tuple.type = splice_inst %.loc12_31.13 [template = %.loc12_31.15 (constants.%.cd2b8a.2)]
// CHECK:STDOUT:     %true.loc12_31: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:     assign %.loc12_31.1, %true.loc12_31
// CHECK:STDOUT:     br !if.expr.result(%.loc12_31.3)
// CHECK:STDOUT:
// CHECK:STDOUT:   !if.expr.result:
// CHECK:STDOUT:     %.loc12_10: @Read.%.loc12_28.10 (%.237907.1) = block_arg !if.expr.result
// CHECK:STDOUT:     %.loc12_43.1: %i32 = splice_inst %.loc12_43.3 [template = %.loc12_43.4 (constants.%.232)]
// CHECK:STDOUT:     %.loc12_43.2: %empty_tuple.type = splice_inst %.loc12_43.5 [template = %.loc12_43.6 (constants.%.a6e)]
// CHECK:STDOUT:     %.loc12_31.5: bool = acquire_value %.loc12_31.1
// CHECK:STDOUT:     if %.loc12_31.5 br !.loc12_31.1 else br !.loc12_31.2
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc12_31.1:
// CHECK:STDOUT:     %.loc12_31.6: %empty_tuple.type = splice_inst %.loc12_31.16 [template = %.loc12_31.17 (constants.%.f55bf4.1)]
// CHECK:STDOUT:     br !.loc12_31.2
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc12_31.2:
// CHECK:STDOUT:     %.loc12_31.7: bool = acquire_value %.loc12_41.1
// CHECK:STDOUT:     if %.loc12_31.7 br !.loc12_31.3 else br !.loc12_31.4
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc12_31.3:
// CHECK:STDOUT:     %.loc12_31.8: %empty_tuple.type = splice_inst %.loc12_31.18 [template = %.loc12_31.19 (constants.%.7bf618.1)]
// CHECK:STDOUT:     br !.loc12_31.4
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc12_31.4:
// CHECK:STDOUT:     %.loc12_15.1: bool = acquire_value %.loc12_28.3
// CHECK:STDOUT:     if %.loc12_15.1 br !.loc12_15.1 else br !.loc12_15.2
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc12_15.1:
// CHECK:STDOUT:     %.loc12_15.2: %empty_tuple.type = splice_inst %.loc12_15.10 [template = %.loc12_15.11 (constants.%.f55bf4.2)]
// CHECK:STDOUT:     br !.loc12_15.2
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc12_15.2:
// CHECK:STDOUT:     %.loc12_15.3: bool = acquire_value %.loc12_28.1
// CHECK:STDOUT:     if %.loc12_15.3 br !.loc12_15.3 else br !.loc12_15.4
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc12_15.3:
// CHECK:STDOUT:     %.loc12_15.4: %empty_tuple.type = splice_inst %.loc12_15.12 [template = %.loc12_15.13 (constants.%.7bf618.2)]
// CHECK:STDOUT:     br !.loc12_15.4
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc12_15.4:
// CHECK:STDOUT:     %.loc12_15.5: bool = acquire_value %.loc12_27.1
// CHECK:STDOUT:     if %.loc12_15.5 br !.loc12_15.5 else br !.loc12_15.6
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc12_15.5:
// CHECK:STDOUT:     %.loc12_15.6: %empty_tuple.type = splice_inst %.loc12_15.14 [template = %.loc12_15.15 (constants.%.7a5)]
// CHECK:STDOUT:     br !.loc12_15.6
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc12_15.6:
// CHECK:STDOUT:     %.loc12_15.7: bool = acquire_value %.loc12_21.1
// CHECK:STDOUT:     if %.loc12_15.7 br !.loc12_15.7 else br !.loc12_15.8
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc12_15.7:
// CHECK:STDOUT:     %.loc12_15.8: %empty_tuple.type = splice_inst %.loc12_15.16 [template = %.loc12_15.17 (constants.%.9d6)]
// CHECK:STDOUT:     br !.loc12_15.8
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc12_15.8:
// CHECK:STDOUT:     return %.loc12_43.1
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc12_27.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc12_27.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc12_27.3(%self.param: ref %C) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Read(constants.%T.d9fe7a.1) {
// CHECK:STDOUT:   %T.patt.loc10_19.2 => constants.%T.patt.f66dc0.1
// CHECK:STDOUT:   %T.loc10_19.1 => constants.%T.d9fe7a.1
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.e6836e.2
// CHECK:STDOUT:   %other.param_patt.loc10_41.2 => constants.%other.param_patt.a30
// CHECK:STDOUT:   %other.patt.loc10_41.2 => constants.%other.patt.19d
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Read(constants.%C) {
// CHECK:STDOUT:   %T.patt.loc10_19.2 => constants.%T.patt.f66dc0.1
// CHECK:STDOUT:   %T.loc10_19.1 => constants.%C
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.98b
// CHECK:STDOUT:   %other.param_patt.loc10_41.2 => constants.%other.param_patt.d59
// CHECK:STDOUT:   %other.patt.loc10_41.2 => constants.%other.patt.725
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Make => constants.%inst.name_ref
// CHECK:STDOUT:   %.loc12_21.6 => constants.%C.Make.type
// CHECK:STDOUT:   %.loc12_21.7 => constants.%C.Make
// CHECK:STDOUT:   %.loc12_27.6 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc12_27.7 => constants.%C
// CHECK:STDOUT:   %.loc12_27.8 => <not constant>
// CHECK:STDOUT:   %n.loc12_28 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc12_28.10 => constants.%i32
// CHECK:STDOUT:   %.loc12_28.11 => <not constant>
// CHECK:STDOUT:   %require_complete => constants.%complete_type.f8a
// CHECK:STDOUT:   %.loc12_28.12 => constants.%inst.acquire_value
// CHECK:STDOUT:   %.loc12_28.13 => <not constant>
// CHECK:STDOUT:   %.loc12_15.9 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc12_21.8 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc12_21.9 => constants.%inst.splice_block.426619.5
// CHECK:STDOUT:   %.loc12_21.10 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc12_21.11 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc12_27.9 => constants.%inst.splice_block.426619.6
// CHECK:STDOUT:   %.loc12_27.10 => constants.%inst.splice_block.426619.7
// CHECK:STDOUT:   %.loc12_27.11 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc12_27.12 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc12_28.14 => constants.%inst.splice_block.426619.8
// CHECK:STDOUT:   %.loc12_28.15 => constants.%inst.splice_block.426619.9
// CHECK:STDOUT:   %.loc12_28.16 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc12_28.17 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc12_28.18 => constants.%inst.splice_block.426619.10
// CHECK:STDOUT:   %.loc12_28.19 => constants.%inst.splice_block.426619.11
// CHECK:STDOUT:   %.loc12_28.20 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc12_28.21 => constants.%empty_tuple
// CHECK:STDOUT:   %n.loc12_41 => constants.%inst.splice_block.426619.12
// CHECK:STDOUT:   %.loc12_41.6 => constants.%i32
// CHECK:STDOUT:   %.loc12_41.7 => <not constant>
// CHECK:STDOUT:   %.loc12_31.9 => constants.%inst.splice_block.426619.13
// CHECK:STDOUT:   %.loc12_31.10 => <not constant>
// CHECK:STDOUT:   %.loc12_31.11 => constants.%inst.splice_block.426619.14
// CHECK:STDOUT:   %.loc12_41.8 => constants.%inst.splice_block.426619.15
// CHECK:STDOUT:   %.loc12_41.9 => constants.%inst.splice_block.426619.16
// CHECK:STDOUT:   %.loc12_41.10 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc12_41.11 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc12_31.12 => constants.%inst.splice_block.426619.17
// CHECK:STDOUT:   %.loc12_31.13 => constants.%inst.splice_block.426619.18
// CHECK:STDOUT:   %.loc12_31.14 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc12_31.15 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc12_43.3 => constants.%inst.specific_inst
// CHECK:STDOUT:   %.loc12_43.4 => <not constant>
// CHECK:STDOUT:   %.loc12_43.5 => constants.%inst.splice_block.426619.19
// CHECK:STDOUT:   %.loc12_43.6 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc12_31.16 => constants.%inst.splice_block.426619.20
// CHECK:STDOUT:   %.loc12_31.17 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc12_31.18 => constants.%inst.splice_block.426619.21
// CHECK:STDOUT:   %.loc12_31.19 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc12_15.10 => constants.%inst.splice_block.426619.22
// CHECK:STDOUT:   %.loc12_15.11 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc12_15.12 => constants.%inst.splice_block.426619.23
// CHECK:STDOUT:   %.loc12_15.13 => <not constant>
// CHECK:STDOUT:   %.loc12_15.14 => constants.%inst.splice_block.426619.24
// CHECK:STDOUT:   %.loc12_15.15 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc12_15.16 => constants.%inst.splice_block.426619.25
// CHECK:STDOUT:   %.loc12_15.17 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
