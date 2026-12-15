// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/bool.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/builtins/pointer/eq.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/builtins/pointer/eq.carbon

// --- call_exact.carbon

library "[[@TEST_NAME]]";

class C {}

fn EqC(a: C*, b: C*) -> bool = "pointer.eq";
fn NeqC(a: C*, b: C*) -> bool = "pointer.neq";

//@dump-sem-ir-begin
fn TestC(a: C*, b: C*) -> bool {
  return EqC(a, b);
}

fn TestNeqC(a: C*, b: C*) -> bool {
  return NeqC(a, b);
}
//@dump-sem-ir-end

// --- call_generic.carbon

library "[[@TEST_NAME]]";

fn Eq[T: type](a: T*, b: T*) -> bool = "pointer.eq";
fn Neq[T: type](a: T*, b: T*) -> bool = "pointer.neq";

class C {}

//@dump-sem-ir-begin
fn TestGeneric(a: C*, b: C*) -> bool {
  return Eq(a, b);
}

fn TestGenericNeq(a: const C*, b: const C*) -> bool {
  return Neq(a, b);
}
//@dump-sem-ir-end

// --- fail_bad_decl.carbon

library "[[@TEST_NAME]]";

class A {}
class B {}

// CHECK:STDERR:        ╭─┤ fail_bad_decl.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ fn OneParam(a: A*) -> bool = "pointer.eq";
// CHECK:STDERR:        · ━━━━━━━━━━━━━━┳━━━━━━━━━━━━━
// CHECK:STDERR:        ·               ┗━━┫ error: invalid signature for builtin function "pointer.eq"
// CHECK:STDERR:        ·                  ┃        [InvalidBuiltinSignature]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn OneParam(a: A*) -> bool = "pointer.eq";
// CHECK:STDERR:        ╭─┤ fail_bad_decl.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ fn MismatchedPointee(a: A*, b: B*) -> bool = "pointer.eq";
// CHECK:STDERR:        · ━━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                  ┗━━┫ error: invalid signature for builtin function "pointer.eq"
// CHECK:STDERR:        ·                     ┃        [InvalidBuiltinSignature]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn MismatchedPointee(a: A*, b: B*) -> bool = "pointer.eq";
// CHECK:STDERR:        ╭─┤ fail_bad_decl.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ fn WrongRet(a: A*, b: A*) -> {} = "pointer.neq";
// CHECK:STDERR:        · ━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                 ┗━━┫ error: invalid signature for builtin function "pointer.neq"
// CHECK:STDERR:        ·                    ┃        [InvalidBuiltinSignature]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn WrongRet(a: A*, b: A*) -> {} = "pointer.neq";
// CHECK:STDERR:        ╭─┤ fail_bad_decl.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ fn NotPointers(a: A, b: A) -> bool = "pointer.neq";
// CHECK:STDERR:        · ━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                 ┗━━┫ error: invalid signature for builtin function "pointer.neq"
// CHECK:STDERR:        ·                    ┃        [InvalidBuiltinSignature]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn NotPointers(a: A, b: A) -> bool = "pointer.neq";
// CHECK:STDERR:        ╭─┤ fail_bad_decl.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ fn MixedConst(a: A*, b: const A*) -> bool = "pointer.eq";
// CHECK:STDERR:        · ━━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                  ┗━━┫ error: invalid signature for builtin function "pointer.eq"
// CHECK:STDERR:        ·                     ┃        [InvalidBuiltinSignature]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn MixedConst(a: A*, b: const A*) -> bool = "pointer.eq";

// CHECK:STDOUT: --- call_exact.carbon = $call_exact
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %ptr: type = ptr_type %C [concrete]
// CHECK:STDOUT:   %pattern_type.fcb: type = pattern_type %ptr [concrete]
// CHECK:STDOUT:   %a.param_patt: %pattern_type.fcb = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt: %pattern_type.fcb = wrapper_binding_pattern a, %a.param_patt [concrete]
// CHECK:STDOUT:   %b.param_patt: %pattern_type.fcb = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt: %pattern_type.fcb = wrapper_binding_pattern b, %b.param_patt [concrete]
// CHECK:STDOUT:   %.f34: Core.Form = init_form bool [concrete]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %return.param_patt: %pattern_type.831 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, bool [concrete]
// CHECK:STDOUT:   %EqC.type: type = fn_type @EqC [concrete]
// CHECK:STDOUT:   %EqC: %EqC.type = struct_value () [concrete]
// CHECK:STDOUT:   %NeqC.type: type = fn_type @NeqC [concrete]
// CHECK:STDOUT:   %NeqC: %NeqC.type = struct_value () [concrete]
// CHECK:STDOUT:   %TestC.type: type = fn_type @TestC [concrete]
// CHECK:STDOUT:   %TestC: %TestC.type = struct_value () [concrete]
// CHECK:STDOUT:   %TestNeqC.type: type = fn_type @TestNeqC [concrete]
// CHECK:STDOUT:   %TestNeqC: %TestNeqC.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %TestC.decl: %TestC.type = fn_decl @TestC [concrete = constants.%TestC] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.fcb = value_param_pattern [concrete = constants.%a.param_patt]
// CHECK:STDOUT:     %a.patt: %pattern_type.fcb = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt]
// CHECK:STDOUT:     %b.param_patt: %pattern_type.fcb = value_param_pattern [concrete = constants.%b.param_patt]
// CHECK:STDOUT:     %b.patt: %pattern_type.fcb = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc10_27.1 [concrete = constants.%return.patt]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc10_27.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc10_27.2: Core.Form = init_form %.loc10_27.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %a.param: %ptr = value_param call_param0
// CHECK:STDOUT:     %.loc10_14: type = splice_block %ptr.loc10_14 [concrete = constants.%ptr] {
// CHECK:STDOUT:       %C.ref.loc10_13: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:       %ptr.loc10_14: type = ptr_type %C.ref.loc10_13 [concrete = constants.%ptr]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: %ptr = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: %ptr = value_param call_param1
// CHECK:STDOUT:     %.loc10_21: type = splice_block %ptr.loc10_21 [concrete = constants.%ptr] {
// CHECK:STDOUT:       %C.ref.loc10_20: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:       %ptr.loc10_21: type = ptr_type %C.ref.loc10_20 [concrete = constants.%ptr]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: %ptr = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %TestNeqC.decl: %TestNeqC.type = fn_decl @TestNeqC [concrete = constants.%TestNeqC] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.fcb = value_param_pattern [concrete = constants.%a.param_patt]
// CHECK:STDOUT:     %a.patt: %pattern_type.fcb = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt]
// CHECK:STDOUT:     %b.param_patt: %pattern_type.fcb = value_param_pattern [concrete = constants.%b.param_patt]
// CHECK:STDOUT:     %b.patt: %pattern_type.fcb = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc14_30.1 [concrete = constants.%return.patt]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc14_30.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc14_30.2: Core.Form = init_form %.loc14_30.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %a.param: %ptr = value_param call_param0
// CHECK:STDOUT:     %.loc14_17: type = splice_block %ptr.loc14_17 [concrete = constants.%ptr] {
// CHECK:STDOUT:       %C.ref.loc14_16: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:       %ptr.loc14_17: type = ptr_type %C.ref.loc14_16 [concrete = constants.%ptr]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: %ptr = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: %ptr = value_param call_param1
// CHECK:STDOUT:     %.loc14_24: type = splice_block %ptr.loc14_24 [concrete = constants.%ptr] {
// CHECK:STDOUT:       %C.ref.loc14_23: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:       %ptr.loc14_24: type = ptr_type %C.ref.loc14_23 [concrete = constants.%ptr]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: %ptr = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @TestC(%a.param: %ptr, %b.param: %ptr) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %EqC.ref: %EqC.type = name_ref EqC, file.%EqC.decl [concrete = constants.%EqC]
// CHECK:STDOUT:   %a.ref: %ptr = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %ptr = name_ref b, %b
// CHECK:STDOUT:   %EqC.call: init bool = call %EqC.ref(%a.ref, %b.ref)
// CHECK:STDOUT:   return %EqC.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @TestNeqC(%a.param: %ptr, %b.param: %ptr) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %NeqC.ref: %NeqC.type = name_ref NeqC, file.%NeqC.decl [concrete = constants.%NeqC]
// CHECK:STDOUT:   %a.ref: %ptr = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %ptr = name_ref b, %b
// CHECK:STDOUT:   %NeqC.call: init bool = call %NeqC.ref(%a.ref, %b.ref)
// CHECK:STDOUT:   return %NeqC.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- call_generic.carbon = $call_generic
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.f34: Core.Form = init_form bool [concrete]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %return.param_patt: %pattern_type.831 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, bool [concrete]
// CHECK:STDOUT:   %Eq.type: type = fn_type @Eq [concrete]
// CHECK:STDOUT:   %Eq: %Eq.type = struct_value () [concrete]
// CHECK:STDOUT:   %Neq.type: type = fn_type @Neq [concrete]
// CHECK:STDOUT:   %Neq: %Neq.type = struct_value () [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %ptr.6b6: type = ptr_type %C [concrete]
// CHECK:STDOUT:   %pattern_type.fcb: type = pattern_type %ptr.6b6 [concrete]
// CHECK:STDOUT:   %a.param_patt.7e3: %pattern_type.fcb = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.cb7: %pattern_type.fcb = wrapper_binding_pattern a, %a.param_patt.7e3 [concrete]
// CHECK:STDOUT:   %b.param_patt.21d: %pattern_type.fcb = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.183: %pattern_type.fcb = wrapper_binding_pattern b, %b.param_patt.21d [concrete]
// CHECK:STDOUT:   %TestGeneric.type: type = fn_type @TestGeneric [concrete]
// CHECK:STDOUT:   %TestGeneric: %TestGeneric.type = struct_value () [concrete]
// CHECK:STDOUT:   %Eq.specific_fn: <specific function> = specific_function %Eq, @Eq(%C) [concrete]
// CHECK:STDOUT:   %const: type = const_type %C [concrete]
// CHECK:STDOUT:   %ptr.77f: type = ptr_type %const [concrete]
// CHECK:STDOUT:   %pattern_type.7d2: type = pattern_type %ptr.77f [concrete]
// CHECK:STDOUT:   %a.param_patt.cbb: %pattern_type.7d2 = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.908: %pattern_type.7d2 = wrapper_binding_pattern a, %a.param_patt.cbb [concrete]
// CHECK:STDOUT:   %b.param_patt.89f: %pattern_type.7d2 = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.3ba: %pattern_type.7d2 = wrapper_binding_pattern b, %b.param_patt.89f [concrete]
// CHECK:STDOUT:   %TestGenericNeq.type: type = fn_type @TestGenericNeq [concrete]
// CHECK:STDOUT:   %TestGenericNeq: %TestGenericNeq.type = struct_value () [concrete]
// CHECK:STDOUT:   %Neq.specific_fn: <specific function> = specific_function %Neq, @Neq(%const) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %TestGeneric.decl: %TestGeneric.type = fn_decl @TestGeneric [concrete = constants.%TestGeneric] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.fcb = value_param_pattern [concrete = constants.%a.param_patt.7e3]
// CHECK:STDOUT:     %a.patt: %pattern_type.fcb = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt.cb7]
// CHECK:STDOUT:     %b.param_patt: %pattern_type.fcb = value_param_pattern [concrete = constants.%b.param_patt.21d]
// CHECK:STDOUT:     %b.patt: %pattern_type.fcb = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt.183]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc10_33.1 [concrete = constants.%return.patt]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc10_33.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc10_33.2: Core.Form = init_form %.loc10_33.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %a.param: %ptr.6b6 = value_param call_param0
// CHECK:STDOUT:     %.loc10_20: type = splice_block %ptr.loc10_20 [concrete = constants.%ptr.6b6] {
// CHECK:STDOUT:       %C.ref.loc10_19: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:       %ptr.loc10_20: type = ptr_type %C.ref.loc10_19 [concrete = constants.%ptr.6b6]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: %ptr.6b6 = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: %ptr.6b6 = value_param call_param1
// CHECK:STDOUT:     %.loc10_27: type = splice_block %ptr.loc10_27 [concrete = constants.%ptr.6b6] {
// CHECK:STDOUT:       %C.ref.loc10_26: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:       %ptr.loc10_27: type = ptr_type %C.ref.loc10_26 [concrete = constants.%ptr.6b6]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: %ptr.6b6 = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %TestGenericNeq.decl: %TestGenericNeq.type = fn_decl @TestGenericNeq [concrete = constants.%TestGenericNeq] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.7d2 = value_param_pattern [concrete = constants.%a.param_patt.cbb]
// CHECK:STDOUT:     %a.patt: %pattern_type.7d2 = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt.908]
// CHECK:STDOUT:     %b.param_patt: %pattern_type.7d2 = value_param_pattern [concrete = constants.%b.param_patt.89f]
// CHECK:STDOUT:     %b.patt: %pattern_type.7d2 = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt.3ba]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc14_48.1 [concrete = constants.%return.patt]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc14_48.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc14_48.2: Core.Form = init_form %.loc14_48.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %a.param: %ptr.77f = value_param call_param0
// CHECK:STDOUT:     %.loc14_29: type = splice_block %ptr.loc14_29 [concrete = constants.%ptr.77f] {
// CHECK:STDOUT:       %C.ref.loc14_28: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:       %const.loc14_22: type = const_type %C.ref.loc14_28 [concrete = constants.%const]
// CHECK:STDOUT:       %ptr.loc14_29: type = ptr_type %const.loc14_22 [concrete = constants.%ptr.77f]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: %ptr.77f = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: %ptr.77f = value_param call_param1
// CHECK:STDOUT:     %.loc14_42: type = splice_block %ptr.loc14_42 [concrete = constants.%ptr.77f] {
// CHECK:STDOUT:       %C.ref.loc14_41: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:       %const.loc14_35: type = const_type %C.ref.loc14_41 [concrete = constants.%const]
// CHECK:STDOUT:       %ptr.loc14_42: type = ptr_type %const.loc14_35 [concrete = constants.%ptr.77f]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: %ptr.77f = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @TestGeneric(%a.param: %ptr.6b6, %b.param: %ptr.6b6) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Eq.ref: %Eq.type = name_ref Eq, file.%Eq.decl [concrete = constants.%Eq]
// CHECK:STDOUT:   %a.ref: %ptr.6b6 = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %ptr.6b6 = name_ref b, %b
// CHECK:STDOUT:   %Eq.specific_fn: <specific function> = specific_function %Eq.ref, @Eq(constants.%C) [concrete = constants.%Eq.specific_fn]
// CHECK:STDOUT:   %Eq.call: init bool = call %Eq.specific_fn(%a.ref, %b.ref)
// CHECK:STDOUT:   return %Eq.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @TestGenericNeq(%a.param: %ptr.77f, %b.param: %ptr.77f) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Neq.ref: %Neq.type = name_ref Neq, file.%Neq.decl [concrete = constants.%Neq]
// CHECK:STDOUT:   %a.ref: %ptr.77f = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %ptr.77f = name_ref b, %b
// CHECK:STDOUT:   %Neq.specific_fn: <specific function> = specific_function %Neq.ref, @Neq(constants.%const) [concrete = constants.%Neq.specific_fn]
// CHECK:STDOUT:   %Neq.call: init bool = call %Neq.specific_fn(%a.ref, %b.ref)
// CHECK:STDOUT:   return %Neq.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
