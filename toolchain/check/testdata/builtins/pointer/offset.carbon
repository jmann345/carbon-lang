// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/builtins/pointer/offset.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/builtins/pointer/offset.carbon

// Fork (SL-1, fork/slices/plan.md §4.A): the `pointer.offset` builtin, plus the
// two isolating symbolic-pointer shapes of risk R-4 (`Load`: a value read
// through a `Deref` of symbolic `T` goes through the `Copy` witness; `Store`:
// an assignment into a `Deref` of symbolic `T`). If the prelude's own compile
// fails on the same shapes, this file attributes the failure to the shape.

// --- call.carbon

library "[[@TEST_NAME]]";

fn Offset[T: type](p: T*, n: i64) -> T* = "pointer.offset";

//@dump-sem-ir-begin
fn F(p: i32*) -> i32* {
  return Offset(p, 1);
}
//@dump-sem-ir-end

// --- symbolic_deref.carbon

library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
fn Load[T: Core.Copy](p: T*) -> T {
  return *p;
}

fn Store[T: Core.Copy](p: T*, v: T) {
  *p = v;
}
//@dump-sem-ir-end

// --- fail_incomplete_pointee.carbon

library "[[@TEST_NAME]]";

class Incomplete;

fn Offset[T: type](p: T*, n: i64) -> T* = "pointer.offset";

// Predicted: `IncompleteTypeInBuiltinCall` "pointee type `Incomplete` is
// incomplete in call to builtin function pointer.offset", with the
// `ClassForwardDeclaredHere` note — the lowering strides by the pointee's
// size, so the call requires it complete (an incomplete type would lower to
// an unsized opaque struct and fail the LLVM verifier).
fn F(p: Incomplete*) -> Incomplete* {
  // CHECK:STDERR:        ╭─┤ fail_incomplete_pointee.carbon:[[@LINE+12]]:10
  // CHECK:STDERR:        │ class Incomplete;
  // CHECK:STDERR:        ·       ─────┬────
  // CHECK:STDERR:        ·            ╰──┤ class was forward declared here [ClassForwardDeclaredHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return Offset(p, 1);
  // CHECK:STDERR:        ·          ┳━━━━━━━━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: pointee type `Incomplete` is incomplete in call to builtin
  // CHECK:STDERR:        ·             ┃        function pointer.offset
  // CHECK:STDERR:        ·             ┃        [IncompleteTypeInBuiltinCall]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Offset(p, 1);
}

// --- fail_mismatched_pointee.carbon

library "[[@TEST_NAME]]";

// Predicted: `InvalidBuiltinSignature` "invalid signature for builtin function
// \"pointer.offset\"" — the result pointee must be the parameter pointee.
// CHECK:STDERR:        ╭─┤ fail_mismatched_pointee.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ fn Bad[T: type, U: type](p: T*, n: i64) -> U* = "pointer.offset";
// CHECK:STDERR:        · ━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·              ┗━━┫ error: invalid signature for builtin function "pointer.offset"
// CHECK:STDERR:        ·                 ┃        [InvalidBuiltinSignature]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Bad[T: type, U: type](p: T*, n: i64) -> U* = "pointer.offset";

// --- fail_non_pointer.carbon

library "[[@TEST_NAME]]";

// Predicted: `InvalidBuiltinSignature` "invalid signature for builtin function
// \"pointer.offset\"" — the first parameter must be a pointer.
// CHECK:STDERR:        ╭─┤ fail_non_pointer.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ fn Bad(p: i64, n: i64) -> i64 = "pointer.offset";
// CHECK:STDERR:        · ━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·              ┗━━┫ error: invalid signature for builtin function "pointer.offset"
// CHECK:STDERR:        ·                 ┃        [InvalidBuiltinSignature]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Bad(p: i64, n: i64) -> i64 = "pointer.offset";

// CHECK:STDOUT: --- call.carbon = $call
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %Offset.type: type = fn_type @Offset [concrete]
// CHECK:STDOUT:   %Offset: %Offset.type = struct_value () [concrete]
// CHECK:STDOUT:   %i64.builtin: type = int_type signed, %int_64 [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.7dc: type = pattern_type %ptr.a17 [concrete]
// CHECK:STDOUT:   %p.param_patt.3c8: %pattern_type.7dc = value_param_pattern [concrete]
// CHECK:STDOUT:   %p.patt.09a: %pattern_type.7dc = wrapper_binding_pattern p, %p.param_patt.3c8 [concrete]
// CHECK:STDOUT:   %.43c: Core.Form = init_form %ptr.a17 [concrete]
// CHECK:STDOUT:   %return.param_patt.6e5: %pattern_type.7dc = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.1b4: %pattern_type.7dc = return_slot_pattern %return.param_patt.6e5, %ptr.a17 [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %Offset.specific_fn: <specific function> = specific_function %Offset, @Offset(%i32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.5a6: type = facet_type <@ImplicitAs, @ImplicitAs(%i64)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.352: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl(%int_64) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.5a6 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.352) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.6b9: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i64, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.b6d: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.6b9, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.125: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.44e: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.125 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.44e [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.44e, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_64) [concrete]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.836: %i64 = int_value 1 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.6f5: @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5), @Core.IntLiteral.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %p.param_patt: %pattern_type.7dc = value_param_pattern [concrete = constants.%p.param_patt.3c8]
// CHECK:STDOUT:     %p.patt: %pattern_type.7dc = wrapper_binding_pattern p, %p.param_patt [concrete = constants.%p.patt.09a]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.7dc = out_param_pattern [concrete = constants.%return.param_patt.6e5]
// CHECK:STDOUT:     %return.patt: %pattern_type.7dc = return_slot_pattern %return.param_patt, %ptr.loc7_21 [concrete = constants.%return.patt.1b4]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc7_18: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %ptr.loc7_21: type = ptr_type %i32.loc7_18 [concrete = constants.%ptr.a17]
// CHECK:STDOUT:     %.loc7_21: Core.Form = init_form %ptr.loc7_21 [concrete = constants.%.43c]
// CHECK:STDOUT:     %p.param: %ptr.a17 = value_param call_param0
// CHECK:STDOUT:     %.loc7_12: type = splice_block %ptr.loc7_12 [concrete = constants.%ptr.a17] {
// CHECK:STDOUT:       %i32.loc7_9: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %ptr.loc7_12: type = ptr_type %i32.loc7_9 [concrete = constants.%ptr.a17]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: %ptr.a17 = wrapper_binding p, %p.param
// CHECK:STDOUT:     %return.param: ref %ptr.a17 = out_param call_param1
// CHECK:STDOUT:     %return: ref %ptr.a17 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%p.param: %ptr.a17) -> out %return.param: %ptr.a17 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Offset.ref: %Offset.type = name_ref Offset, file.%Offset.decl [concrete = constants.%Offset]
// CHECK:STDOUT:   %p.ref: %ptr.a17 = name_ref p, %p
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %Offset.specific_fn: <specific function> = specific_function %Offset.ref, @Offset(constants.%i32) [concrete = constants.%Offset.specific_fn]
// CHECK:STDOUT:   %impl.elem0: %.b6d = impl_witness_access constants.%ImplicitAs.impl_witness.352, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.44e]
// CHECK:STDOUT:   %bound_method.loc8_20.1: <bound method> = bound_method %int_1, %impl.elem0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc8_20.2: <bound method> = bound_method %int_1, %specific_fn [concrete = constants.%bound_method]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i64 = call %bound_method.loc8_20.2(%int_1) [concrete = constants.%int_1.836]
// CHECK:STDOUT:   %.loc8_20.1: %i64 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_1.836]
// CHECK:STDOUT:   %.loc8_20.2: %i64 = converted %int_1, %.loc8_20.1 [concrete = constants.%int_1.836]
// CHECK:STDOUT:   %Offset.call: init %ptr.a17 = call %Offset.specific_fn(%p.ref, %.loc8_20.2)
// CHECK:STDOUT:   return %Offset.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc8_20.1(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc8_20.2(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- symbolic_deref.carbon = $symbolic_deref
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %pattern_type.966: type = pattern_type %Copy.type [concrete]
// CHECK:STDOUT:   %T.patt.d0f: %pattern_type.966 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.ceb: %Copy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type: type = facet_access_type %T.ceb [symbolic]
// CHECK:STDOUT:   %ptr.1dc: type = ptr_type %T.as_type [symbolic]
// CHECK:STDOUT:   %pattern_type.2d2: type = pattern_type %ptr.1dc [symbolic]
// CHECK:STDOUT:   %p.param_patt: %pattern_type.2d2 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %p.patt: %pattern_type.2d2 = wrapper_binding_pattern p, %p.param_patt [symbolic]
// CHECK:STDOUT:   %.a4cf31.2: Core.Form = init_form %T.as_type [symbolic]
// CHECK:STDOUT:   %pattern_type.e86ed7.2: type = pattern_type %T.as_type [symbolic]
// CHECK:STDOUT:   %return.param_patt.ae471b.2: %pattern_type.e86ed7.2 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.3af: %pattern_type.e86ed7.2 = return_slot_pattern %return.param_patt.ae471b.2, %T.as_type [symbolic]
// CHECK:STDOUT:   %Load.type: type = fn_type @Load [concrete]
// CHECK:STDOUT:   %Load: %Load.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.a8f: <witness> = require_complete_type %ptr.1dc [symbolic]
// CHECK:STDOUT:   %require_complete.19d: <witness> = require_complete_type %T.as_type [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.765: <witness> = lookup_impl_witness %T.ceb, @Copy [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.19c6e5.2: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%T.ceb) [symbolic]
// CHECK:STDOUT:   %.544: type = fn_type_with_self_type %Copy.WithSelf.Op.type.19c6e5.2, %T.ceb [symbolic]
// CHECK:STDOUT:   %impl.elem0.cfd: %.544 = impl_witness_access %Copy.lookup_impl_witness.765, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.a4e: <specific function> = specific_impl_function %impl.elem0.cfd, @Copy.WithSelf.Op(%T.ceb) [symbolic]
// CHECK:STDOUT:   %v.param_patt: %pattern_type.e86ed7.2 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %v.patt: %pattern_type.e86ed7.2 = wrapper_binding_pattern v, %v.param_patt [symbolic]
// CHECK:STDOUT:   %Store.type: type = fn_type @Store [concrete]
// CHECK:STDOUT:   %Store: %Store.type = struct_value () [concrete]
// CHECK:STDOUT:   %MovableImpl.type: type = facet_type <@MovableImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Copy = %Core.Copy
// CHECK:STDOUT:     .AssignWith = <poisoned>
// CHECK:STDOUT:     .MovableImpl = %Core.MovableImpl
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Copy: type = import_ref Core//prelude/parts/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.MovableImpl: type = import_ref Core//prelude/parts/destroy, MovableImpl, loaded [concrete = constants.%MovableImpl.type]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/parts/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/parts/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Load.decl: %Load.type = fn_decl @Load [concrete = constants.%Load] {
// CHECK:STDOUT:     %T.patt.loc5_10.1: %pattern_type.966 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc5_10.2 (constants.%T.patt.d0f)]
// CHECK:STDOUT:     %p.param_patt.loc5_24.1: @Load.%pattern_type.loc5_24 (%pattern_type.2d2) = value_param_pattern [symbolic = %p.param_patt.loc5_24.2 (constants.%p.param_patt)]
// CHECK:STDOUT:     %p.patt.loc5_24.1: @Load.%pattern_type.loc5_24 (%pattern_type.2d2) = wrapper_binding_pattern p, %p.param_patt.loc5_24.1 [symbolic = %p.patt.loc5_24.2 (constants.%p.patt)]
// CHECK:STDOUT:     %return.param_patt.loc5_33.1: @Load.%pattern_type.loc5_33 (%pattern_type.e86ed7.2) = out_param_pattern [symbolic = %return.param_patt.loc5_33.2 (constants.%return.param_patt.ae471b.2)]
// CHECK:STDOUT:     %return.patt.loc5_30.1: @Load.%pattern_type.loc5_33 (%pattern_type.e86ed7.2) = return_slot_pattern %return.param_patt.loc5_33.1, %.loc5_33.3 [symbolic = %return.patt.loc5_30.2 (constants.%return.patt.3af)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %T.ref.loc5_33: %Copy.type = name_ref T, %T.loc5_10.2 [symbolic = %T.loc5_10.1 (constants.%T.ceb)]
// CHECK:STDOUT:     %T.as_type.loc5_33: type = facet_access_type %T.ref.loc5_33 [symbolic = %T.as_type.loc5_27.1 (constants.%T.as_type)]
// CHECK:STDOUT:     %.loc5_33.3: type = converted %T.ref.loc5_33, %T.as_type.loc5_33 [symbolic = %T.as_type.loc5_27.1 (constants.%T.as_type)]
// CHECK:STDOUT:     %.loc5_33.4: Core.Form = init_form %.loc5_33.3 [symbolic = %.loc5_33.2 (constants.%.a4cf31.2)]
// CHECK:STDOUT:     %.loc5_16: type = splice_block %Copy.ref [concrete = constants.%Copy.type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Copy.ref: type = name_ref Copy, imports.%Core.Copy [concrete = constants.%Copy.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc5_10.2: %Copy.type = symbolic_binding T, 0 [symbolic = %T.loc5_10.1 (constants.%T.ceb)]
// CHECK:STDOUT:     %p.param: @Load.%ptr.loc5_27.1 (%ptr.1dc) = value_param call_param0
// CHECK:STDOUT:     %.loc5_27.1: type = splice_block %ptr.loc5_27.2 [symbolic = %ptr.loc5_27.1 (constants.%ptr.1dc)] {
// CHECK:STDOUT:       %T.ref.loc5_26: %Copy.type = name_ref T, %T.loc5_10.2 [symbolic = %T.loc5_10.1 (constants.%T.ceb)]
// CHECK:STDOUT:       %T.as_type.loc5_27.2: type = facet_access_type %T.ref.loc5_26 [symbolic = %T.as_type.loc5_27.1 (constants.%T.as_type)]
// CHECK:STDOUT:       %.loc5_27.2: type = converted %T.ref.loc5_26, %T.as_type.loc5_27.2 [symbolic = %T.as_type.loc5_27.1 (constants.%T.as_type)]
// CHECK:STDOUT:       %ptr.loc5_27.2: type = ptr_type %.loc5_27.2 [symbolic = %ptr.loc5_27.1 (constants.%ptr.1dc)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: @Load.%ptr.loc5_27.1 (%ptr.1dc) = wrapper_binding p, %p.param
// CHECK:STDOUT:     %return.param: ref @Load.%T.as_type.loc5_27.1 (%T.as_type) = out_param call_param1
// CHECK:STDOUT:     %return: ref @Load.%T.as_type.loc5_27.1 (%T.as_type) = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Store.decl: %Store.type = fn_decl @Store [concrete = constants.%Store] {
// CHECK:STDOUT:     %T.patt.loc9_11.1: %pattern_type.966 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc9_11.2 (constants.%T.patt.d0f)]
// CHECK:STDOUT:     %p.param_patt.loc9_25.1: @Store.%pattern_type.loc9_25 (%pattern_type.2d2) = value_param_pattern [symbolic = %p.param_patt.loc9_25.2 (constants.%p.param_patt)]
// CHECK:STDOUT:     %p.patt.loc9_25.1: @Store.%pattern_type.loc9_25 (%pattern_type.2d2) = wrapper_binding_pattern p, %p.param_patt.loc9_25.1 [symbolic = %p.patt.loc9_25.2 (constants.%p.patt)]
// CHECK:STDOUT:     %v.param_patt.loc9_32.1: @Store.%pattern_type.loc9_32 (%pattern_type.e86ed7.2) = value_param_pattern [symbolic = %v.param_patt.loc9_32.2 (constants.%v.param_patt)]
// CHECK:STDOUT:     %v.patt.loc9_32.1: @Store.%pattern_type.loc9_32 (%pattern_type.e86ed7.2) = wrapper_binding_pattern v, %v.param_patt.loc9_32.1 [symbolic = %v.patt.loc9_32.2 (constants.%v.patt)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc9_17: type = splice_block %Copy.ref [concrete = constants.%Copy.type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Copy.ref: type = name_ref Copy, imports.%Core.Copy [concrete = constants.%Copy.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc9_11.2: %Copy.type = symbolic_binding T, 0 [symbolic = %T.loc9_11.1 (constants.%T.ceb)]
// CHECK:STDOUT:     %p.param: @Store.%ptr.loc9_28.1 (%ptr.1dc) = value_param call_param0
// CHECK:STDOUT:     %.loc9_28.1: type = splice_block %ptr.loc9_28.2 [symbolic = %ptr.loc9_28.1 (constants.%ptr.1dc)] {
// CHECK:STDOUT:       %T.ref.loc9_27: %Copy.type = name_ref T, %T.loc9_11.2 [symbolic = %T.loc9_11.1 (constants.%T.ceb)]
// CHECK:STDOUT:       %T.as_type.loc9_28.2: type = facet_access_type %T.ref.loc9_27 [symbolic = %T.as_type.loc9_28.1 (constants.%T.as_type)]
// CHECK:STDOUT:       %.loc9_28.2: type = converted %T.ref.loc9_27, %T.as_type.loc9_28.2 [symbolic = %T.as_type.loc9_28.1 (constants.%T.as_type)]
// CHECK:STDOUT:       %ptr.loc9_28.2: type = ptr_type %.loc9_28.2 [symbolic = %ptr.loc9_28.1 (constants.%ptr.1dc)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: @Store.%ptr.loc9_28.1 (%ptr.1dc) = wrapper_binding p, %p.param
// CHECK:STDOUT:     %v.param: @Store.%T.as_type.loc9_28.1 (%T.as_type) = value_param call_param1
// CHECK:STDOUT:     %.loc9_34.1: type = splice_block %.loc9_34.2 [symbolic = %T.as_type.loc9_28.1 (constants.%T.as_type)] {
// CHECK:STDOUT:       %T.ref.loc9_34: %Copy.type = name_ref T, %T.loc9_11.2 [symbolic = %T.loc9_11.1 (constants.%T.ceb)]
// CHECK:STDOUT:       %T.as_type.loc9_34: type = facet_access_type %T.ref.loc9_34 [symbolic = %T.as_type.loc9_28.1 (constants.%T.as_type)]
// CHECK:STDOUT:       %.loc9_34.2: type = converted %T.ref.loc9_34, %T.as_type.loc9_34 [symbolic = %T.as_type.loc9_28.1 (constants.%T.as_type)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %v: @Store.%T.as_type.loc9_28.1 (%T.as_type) = wrapper_binding v, %v.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Load(%T.loc5_10.2: %Copy.type) {
// CHECK:STDOUT:   %T.patt.loc5_10.2: %pattern_type.966 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc5_10.2 (constants.%T.patt.d0f)]
// CHECK:STDOUT:   %T.loc5_10.1: %Copy.type = symbolic_binding T, 0 [symbolic = %T.loc5_10.1 (constants.%T.ceb)]
// CHECK:STDOUT:   %T.as_type.loc5_27.1: type = facet_access_type %T.loc5_10.1 [symbolic = %T.as_type.loc5_27.1 (constants.%T.as_type)]
// CHECK:STDOUT:   %ptr.loc5_27.1: type = ptr_type %T.as_type.loc5_27.1 [symbolic = %ptr.loc5_27.1 (constants.%ptr.1dc)]
// CHECK:STDOUT:   %pattern_type.loc5_24: type = pattern_type %ptr.loc5_27.1 [symbolic = %pattern_type.loc5_24 (constants.%pattern_type.2d2)]
// CHECK:STDOUT:   %p.param_patt.loc5_24.2: @Load.%pattern_type.loc5_24 (%pattern_type.2d2) = value_param_pattern [symbolic = %p.param_patt.loc5_24.2 (constants.%p.param_patt)]
// CHECK:STDOUT:   %p.patt.loc5_24.2: @Load.%pattern_type.loc5_24 (%pattern_type.2d2) = wrapper_binding_pattern p, %p.param_patt.loc5_24.2 [symbolic = %p.patt.loc5_24.2 (constants.%p.patt)]
// CHECK:STDOUT:   %.loc5_33.2: Core.Form = init_form %T.as_type.loc5_27.1 [symbolic = %.loc5_33.2 (constants.%.a4cf31.2)]
// CHECK:STDOUT:   %pattern_type.loc5_33: type = pattern_type %T.as_type.loc5_27.1 [symbolic = %pattern_type.loc5_33 (constants.%pattern_type.e86ed7.2)]
// CHECK:STDOUT:   %return.param_patt.loc5_33.2: @Load.%pattern_type.loc5_33 (%pattern_type.e86ed7.2) = out_param_pattern [symbolic = %return.param_patt.loc5_33.2 (constants.%return.param_patt.ae471b.2)]
// CHECK:STDOUT:   %return.patt.loc5_30.2: @Load.%pattern_type.loc5_33 (%pattern_type.e86ed7.2) = return_slot_pattern %return.param_patt.loc5_33.2, %T.as_type.loc5_27.1 [symbolic = %return.patt.loc5_30.2 (constants.%return.patt.3af)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc5_24: <witness> = require_complete_type %ptr.loc5_27.1 [symbolic = %require_complete.loc5_24 (constants.%require_complete.a8f)]
// CHECK:STDOUT:   %require_complete.loc5_30: <witness> = require_complete_type %T.as_type.loc5_27.1 [symbolic = %require_complete.loc5_30 (constants.%require_complete.19d)]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%T.loc5_10.1) [symbolic = %Copy.WithSelf.Op.type (constants.%Copy.WithSelf.Op.type.19c6e5.2)]
// CHECK:STDOUT:   %.loc6_10.3: type = fn_type_with_self_type %Copy.WithSelf.Op.type, %T.loc5_10.1 [symbolic = %.loc6_10.3 (constants.%.544)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc5_10.1, @Copy [symbolic = %Copy.lookup_impl_witness (constants.%Copy.lookup_impl_witness.765)]
// CHECK:STDOUT:   %impl.elem0.loc6_10.2: @Load.%.loc6_10.3 (%.544) = impl_witness_access %Copy.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc6_10.2 (constants.%impl.elem0.cfd)]
// CHECK:STDOUT:   %specific_impl_fn.loc6_10.2: <specific function> = specific_impl_function %impl.elem0.loc6_10.2, @Copy.WithSelf.Op(%T.loc5_10.1) [symbolic = %specific_impl_fn.loc6_10.2 (constants.%specific_impl_fn.a4e)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%p.param: @Load.%ptr.loc5_27.1 (%ptr.1dc)) -> out %return.param: @Load.%T.as_type.loc5_27.1 (%T.as_type) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %p.ref: @Load.%ptr.loc5_27.1 (%ptr.1dc) = name_ref p, %p
// CHECK:STDOUT:     %.loc6_10.1: ref @Load.%T.as_type.loc5_27.1 (%T.as_type) = deref %p.ref
// CHECK:STDOUT:     %.loc6_10.2: @Load.%T.as_type.loc5_27.1 (%T.as_type) = acquire_value %.loc6_10.1
// CHECK:STDOUT:     %impl.elem0.loc6_10.1: @Load.%.loc6_10.3 (%.544) = impl_witness_access constants.%Copy.lookup_impl_witness.765, element0 [symbolic = %impl.elem0.loc6_10.2 (constants.%impl.elem0.cfd)]
// CHECK:STDOUT:     %bound_method.loc6_10.1: <bound method> = bound_method %.loc6_10.2, %impl.elem0.loc6_10.1
// CHECK:STDOUT:     %specific_impl_fn.loc6_10.1: <specific function> = specific_impl_function %impl.elem0.loc6_10.1, @Copy.WithSelf.Op(constants.%T.ceb) [symbolic = %specific_impl_fn.loc6_10.2 (constants.%specific_impl_fn.a4e)]
// CHECK:STDOUT:     %bound_method.loc6_10.2: <bound method> = bound_method %.loc6_10.2, %specific_impl_fn.loc6_10.1
// CHECK:STDOUT:     %.loc5_33.1: ref @Load.%T.as_type.loc5_27.1 (%T.as_type) = splice_block %return.param {}
// CHECK:STDOUT:     %Copy.WithSelf.Op.call: init @Load.%T.as_type.loc5_27.1 (%T.as_type) to %.loc5_33.1 = call %bound_method.loc6_10.2(%.loc6_10.2)
// CHECK:STDOUT:     return %Copy.WithSelf.Op.call to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Store(%T.loc9_11.2: %Copy.type) {
// CHECK:STDOUT:   %T.patt.loc9_11.2: %pattern_type.966 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc9_11.2 (constants.%T.patt.d0f)]
// CHECK:STDOUT:   %T.loc9_11.1: %Copy.type = symbolic_binding T, 0 [symbolic = %T.loc9_11.1 (constants.%T.ceb)]
// CHECK:STDOUT:   %T.as_type.loc9_28.1: type = facet_access_type %T.loc9_11.1 [symbolic = %T.as_type.loc9_28.1 (constants.%T.as_type)]
// CHECK:STDOUT:   %ptr.loc9_28.1: type = ptr_type %T.as_type.loc9_28.1 [symbolic = %ptr.loc9_28.1 (constants.%ptr.1dc)]
// CHECK:STDOUT:   %pattern_type.loc9_25: type = pattern_type %ptr.loc9_28.1 [symbolic = %pattern_type.loc9_25 (constants.%pattern_type.2d2)]
// CHECK:STDOUT:   %p.param_patt.loc9_25.2: @Store.%pattern_type.loc9_25 (%pattern_type.2d2) = value_param_pattern [symbolic = %p.param_patt.loc9_25.2 (constants.%p.param_patt)]
// CHECK:STDOUT:   %p.patt.loc9_25.2: @Store.%pattern_type.loc9_25 (%pattern_type.2d2) = wrapper_binding_pattern p, %p.param_patt.loc9_25.2 [symbolic = %p.patt.loc9_25.2 (constants.%p.patt)]
// CHECK:STDOUT:   %pattern_type.loc9_32: type = pattern_type %T.as_type.loc9_28.1 [symbolic = %pattern_type.loc9_32 (constants.%pattern_type.e86ed7.2)]
// CHECK:STDOUT:   %v.param_patt.loc9_32.2: @Store.%pattern_type.loc9_32 (%pattern_type.e86ed7.2) = value_param_pattern [symbolic = %v.param_patt.loc9_32.2 (constants.%v.param_patt)]
// CHECK:STDOUT:   %v.patt.loc9_32.2: @Store.%pattern_type.loc9_32 (%pattern_type.e86ed7.2) = wrapper_binding_pattern v, %v.param_patt.loc9_32.2 [symbolic = %v.patt.loc9_32.2 (constants.%v.patt)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc9_25: <witness> = require_complete_type %ptr.loc9_28.1 [symbolic = %require_complete.loc9_25 (constants.%require_complete.a8f)]
// CHECK:STDOUT:   %require_complete.loc9_32: <witness> = require_complete_type %T.as_type.loc9_28.1 [symbolic = %require_complete.loc9_32 (constants.%require_complete.19d)]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%T.loc9_11.1) [symbolic = %Copy.WithSelf.Op.type (constants.%Copy.WithSelf.Op.type.19c6e5.2)]
// CHECK:STDOUT:   %.loc10_8: type = fn_type_with_self_type %Copy.WithSelf.Op.type, %T.loc9_11.1 [symbolic = %.loc10_8 (constants.%.544)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc9_11.1, @Copy [symbolic = %Copy.lookup_impl_witness (constants.%Copy.lookup_impl_witness.765)]
// CHECK:STDOUT:   %impl.elem0.loc10_8.2: @Store.%.loc10_8 (%.544) = impl_witness_access %Copy.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc10_8.2 (constants.%impl.elem0.cfd)]
// CHECK:STDOUT:   %specific_impl_fn.loc10_8.2: <specific function> = specific_impl_function %impl.elem0.loc10_8.2, @Copy.WithSelf.Op(%T.loc9_11.1) [symbolic = %specific_impl_fn.loc10_8.2 (constants.%specific_impl_fn.a4e)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%p.param: @Store.%ptr.loc9_28.1 (%ptr.1dc), %v.param: @Store.%T.as_type.loc9_28.1 (%T.as_type)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %p.ref: @Store.%ptr.loc9_28.1 (%ptr.1dc) = name_ref p, %p
// CHECK:STDOUT:     %.loc10_3: ref @Store.%T.as_type.loc9_28.1 (%T.as_type) = deref %p.ref
// CHECK:STDOUT:     %v.ref: @Store.%T.as_type.loc9_28.1 (%T.as_type) = name_ref v, %v
// CHECK:STDOUT:     %impl.elem0.loc10_8.1: @Store.%.loc10_8 (%.544) = impl_witness_access constants.%Copy.lookup_impl_witness.765, element0 [symbolic = %impl.elem0.loc10_8.2 (constants.%impl.elem0.cfd)]
// CHECK:STDOUT:     %bound_method.loc10_8.1: <bound method> = bound_method %v.ref, %impl.elem0.loc10_8.1
// CHECK:STDOUT:     %specific_impl_fn.loc10_8.1: <specific function> = specific_impl_function %impl.elem0.loc10_8.1, @Copy.WithSelf.Op(constants.%T.ceb) [symbolic = %specific_impl_fn.loc10_8.2 (constants.%specific_impl_fn.a4e)]
// CHECK:STDOUT:     %bound_method.loc10_8.2: <bound method> = bound_method %v.ref, %specific_impl_fn.loc10_8.1
// CHECK:STDOUT:     %.loc10_6: ref @Store.%T.as_type.loc9_28.1 (%T.as_type) = assign_storage %.loc10_3
// CHECK:STDOUT:     %Copy.WithSelf.Op.call: init @Store.%T.as_type.loc9_28.1 (%T.as_type) to %.loc10_6 = call %bound_method.loc10_8.2(%v.ref)
// CHECK:STDOUT:     assign %.loc10_6, %Copy.WithSelf.Op.call
// CHECK:STDOUT:     finish_assign %.loc10_3, %.loc10_6
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Load(constants.%T.ceb) {
// CHECK:STDOUT:   %T.patt.loc5_10.2 => constants.%T.patt.d0f
// CHECK:STDOUT:   %T.loc5_10.1 => constants.%T.ceb
// CHECK:STDOUT:   %T.as_type.loc5_27.1 => constants.%T.as_type
// CHECK:STDOUT:   %ptr.loc5_27.1 => constants.%ptr.1dc
// CHECK:STDOUT:   %pattern_type.loc5_24 => constants.%pattern_type.2d2
// CHECK:STDOUT:   %p.param_patt.loc5_24.2 => constants.%p.param_patt
// CHECK:STDOUT:   %p.patt.loc5_24.2 => constants.%p.patt
// CHECK:STDOUT:   %.loc5_33.2 => constants.%.a4cf31.2
// CHECK:STDOUT:   %pattern_type.loc5_33 => constants.%pattern_type.e86ed7.2
// CHECK:STDOUT:   %return.param_patt.loc5_33.2 => constants.%return.param_patt.ae471b.2
// CHECK:STDOUT:   %return.patt.loc5_30.2 => constants.%return.patt.3af
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Store(constants.%T.ceb) {
// CHECK:STDOUT:   %T.patt.loc9_11.2 => constants.%T.patt.d0f
// CHECK:STDOUT:   %T.loc9_11.1 => constants.%T.ceb
// CHECK:STDOUT:   %T.as_type.loc9_28.1 => constants.%T.as_type
// CHECK:STDOUT:   %ptr.loc9_28.1 => constants.%ptr.1dc
// CHECK:STDOUT:   %pattern_type.loc9_25 => constants.%pattern_type.2d2
// CHECK:STDOUT:   %p.param_patt.loc9_25.2 => constants.%p.param_patt
// CHECK:STDOUT:   %p.patt.loc9_25.2 => constants.%p.patt
// CHECK:STDOUT:   %pattern_type.loc9_32 => constants.%pattern_type.e86ed7.2
// CHECK:STDOUT:   %v.param_patt.loc9_32.2 => constants.%v.param_patt
// CHECK:STDOUT:   %v.patt.loc9_32.2 => constants.%v.patt
// CHECK:STDOUT: }
// CHECK:STDOUT:
