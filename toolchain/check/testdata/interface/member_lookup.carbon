// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
// TODO: Add ranges and switch to "--dump-sem-ir-ranges=only".
// EXTRA-ARGS: --dump-sem-ir-ranges=if-present
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interface/member_lookup.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interface/member_lookup.carbon

// --- member_access.carbon

library "[[@TEST_NAME]]";

interface Interface(T: type) {
  let X: T*;
}

fn AccessGeneric[T: type](generic I: Interface(T)) -> T* {
  return I.X;
}

fn AccessConcrete(generic I: Interface(i32)) -> i32* {
  return I.X;
}

// --- fail_no_member.carbon

library "[[@TEST_NAME]]";

interface Interface(T: type) {
  let X: T*;
}

fn AccessMissingGeneric[T: type](generic I: Interface(T)) -> T {
  // CHECK:STDERR:        ╭─┤ fail_no_member.carbon:[[@LINE+7]]:10
  // CHECK:STDERR: ->     │   return I.nonesuch;
  // CHECK:STDERR:        ·          ━━━━━┳━━━━
  // CHECK:STDERR:        ·               ┗━━┫ error: member name `nonesuch` not found in `Interface(T)`
  // CHECK:STDERR:        ·                  ┃        [MemberNameNotFoundInSpecificScope]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return I.nonesuch;
}

fn AccessMissingConcrete(generic I: Interface(i32)) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_no_member.carbon:[[@LINE+7]]:10
  // CHECK:STDERR: ->     │   return I.nonesuch;
  // CHECK:STDERR:        ·          ━━━━━┳━━━━
  // CHECK:STDERR:        ·               ┗━━┫ error: member name `nonesuch` not found in `Interface(i32)`
  // CHECK:STDERR:        ·                  ┃        [MemberNameNotFoundInSpecificScope]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return I.nonesuch;
}


// CHECK:STDOUT: --- member_access.carbon = $member_access
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.f66: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Interface.type.1b1: type = generic_interface_type @Interface [concrete]
// CHECK:STDOUT:   %Interface.generic: %Interface.type.1b1 = struct_value () [concrete]
// CHECK:STDOUT:   %Interface.type.b44: type = facet_type <@Interface, @Interface(%T.d9f)> [symbolic]
// CHECK:STDOUT:   %Self.b60: %Interface.type.b44 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %ptr.4f0: type = ptr_type %T.d9f [symbolic]
// CHECK:STDOUT:   %Interface.assoc_type.026: type = assoc_entity_type @Interface, @Interface(%T.d9f) [symbolic]
// CHECK:STDOUT:   %assoc0.2c7: %Interface.assoc_type.026 = assoc_entity element0, @Interface.WithSelf.%X [symbolic]
// CHECK:STDOUT:   %pattern_type.dec: type = pattern_type %Interface.type.b44 [symbolic]
// CHECK:STDOUT:   %I.patt.bd4: %pattern_type.dec = symbolic_binding_pattern I, 1 [symbolic]
// CHECK:STDOUT:   %I.b60: %Interface.type.b44 = symbolic_binding I, 1 [symbolic]
// CHECK:STDOUT:   %.134: Core.Form = init_form %ptr.4f0 [symbolic]
// CHECK:STDOUT:   %pattern_type.a60: type = pattern_type %ptr.4f0 [symbolic]
// CHECK:STDOUT:   %return.param_patt.c1f: %pattern_type.a60 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.6de: %pattern_type.a60 = return_slot_pattern %return.param_patt.c1f, %ptr.4f0 [symbolic]
// CHECK:STDOUT:   %AccessGeneric.type: type = fn_type @AccessGeneric [concrete]
// CHECK:STDOUT:   %AccessGeneric: %AccessGeneric.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.482: <witness> = require_complete_type %ptr.4f0 [symbolic]
// CHECK:STDOUT:   %require_complete.4b0: <witness> = require_complete_type %Interface.type.b44 [symbolic]
// CHECK:STDOUT:   %I.as_type.fe9: type = facet_access_type %I.b60 [symbolic]
// CHECK:STDOUT:   %Interface.lookup_impl_witness.084: <witness> = lookup_impl_witness %I.b60, @Interface, @Interface(%T.d9f) [symbolic]
// CHECK:STDOUT:   %impl.elem0.c1c: %ptr.4f0 = impl_witness_access %Interface.lookup_impl_witness.084, element0 [symbolic]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.type.656: type = fn_type @ptr.as.Copy.impl.Op, @ptr.as.Copy.impl(%T.d9f) [symbolic]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.d16: %ptr.as.Copy.impl.Op.type.656 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.959: <witness> = lookup_impl_witness %ptr.4f0, @Copy [symbolic]
// CHECK:STDOUT:   %Copy.facet.1dc: %Copy.type = facet_value %ptr.4f0, (%Copy.lookup_impl_witness.959) [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.810: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.1dc) [symbolic]
// CHECK:STDOUT:   %.ab9: type = fn_type_with_self_type %Copy.WithSelf.Op.type.810, %Copy.facet.1dc [symbolic]
// CHECK:STDOUT:   %impl.elem0.2d4: %.ab9 = impl_witness_access %Copy.lookup_impl_witness.959, element0 [symbolic]
// CHECK:STDOUT:   %bound_method.73b: <bound method> = bound_method %impl.elem0.c1c, %impl.elem0.2d4 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.e53: <specific function> = specific_impl_function %impl.elem0.2d4, @Copy.WithSelf.Op(%Copy.facet.1dc) [symbolic]
// CHECK:STDOUT:   %bound_method.b96: <bound method> = bound_method %impl.elem0.c1c, %specific_impl_fn.e53 [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Interface.type.21e: type = facet_type <@Interface, @Interface(%i32)> [concrete]
// CHECK:STDOUT:   %pattern_type.777: type = pattern_type %Interface.type.21e [concrete]
// CHECK:STDOUT:   %I.patt.bcb: %pattern_type.777 = symbolic_binding_pattern I, 0 [symbolic]
// CHECK:STDOUT:   %I.94c: %Interface.type.21e = symbolic_binding I, 0 [symbolic]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %.43c: Core.Form = init_form %ptr.a17 [concrete]
// CHECK:STDOUT:   %pattern_type.7dc: type = pattern_type %ptr.a17 [concrete]
// CHECK:STDOUT:   %return.param_patt.6e5: %pattern_type.7dc = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.1b4: %pattern_type.7dc = return_slot_pattern %return.param_patt.6e5, %ptr.a17 [concrete]
// CHECK:STDOUT:   %AccessConcrete.type: type = fn_type @AccessConcrete [concrete]
// CHECK:STDOUT:   %AccessConcrete: %AccessConcrete.type = struct_value () [concrete]
// CHECK:STDOUT:   %Self.ef7: %Interface.type.21e = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %Interface.assoc_type.2d5: type = assoc_entity_type @Interface, @Interface(%i32) [concrete]
// CHECK:STDOUT:   %assoc0.6b0: %Interface.assoc_type.2d5 = assoc_entity element0, @Interface.WithSelf.%X [concrete]
// CHECK:STDOUT:   %I.as_type.675: type = facet_access_type %I.94c [symbolic]
// CHECK:STDOUT:   %Interface.lookup_impl_witness.03d: <witness> = lookup_impl_witness %I.94c, @Interface, @Interface(%i32) [symbolic]
// CHECK:STDOUT:   %impl.elem0.750: %ptr.a17 = impl_witness_access %Interface.lookup_impl_witness.03d, element0 [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.3b2: <witness> = impl_witness imports.%Copy.impl_witness_table.661, @ptr.as.Copy.impl(%i32) [concrete]
// CHECK:STDOUT:   %Copy.facet.45d: %Copy.type = facet_value %ptr.a17, (%Copy.impl_witness.3b2) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.dcb: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.45d) [concrete]
// CHECK:STDOUT:   %.892: type = fn_type_with_self_type %Copy.WithSelf.Op.type.dcb, %Copy.facet.45d [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.type.590: type = fn_type @ptr.as.Copy.impl.Op, @ptr.as.Copy.impl(%i32) [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.6b2: %ptr.as.Copy.impl.Op.type.590 = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.bound: <bound method> = bound_method %impl.elem0.750, %ptr.as.Copy.impl.Op.6b2 [symbolic]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %ptr.as.Copy.impl.Op.6b2, @ptr.as.Copy.impl.Op(%i32) [concrete]
// CHECK:STDOUT:   %bound_method.f6a: <bound method> = bound_method %impl.elem0.750, %ptr.as.Copy.impl.Op.specific_fn [symbolic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Copy = %Core.Copy
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Copy: type = import_ref Core//prelude/parts/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.import_ref.e21: @ptr.as.Copy.impl.%ptr.as.Copy.impl.Op.type (%ptr.as.Copy.impl.Op.type.656) = import_ref Core//prelude/parts/copy, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.Copy.impl.%ptr.as.Copy.impl.Op (constants.%ptr.as.Copy.impl.Op.d16)]
// CHECK:STDOUT:   %Copy.impl_witness_table.661 = impl_witness_table (%Core.import_ref.e21), @ptr.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/parts/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   package: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .Core = imports.%Core
// CHECK:STDOUT:     .Interface = %Interface.decl
// CHECK:STDOUT:     .AccessGeneric = %AccessGeneric.decl
// CHECK:STDOUT:     .AccessConcrete = %AccessConcrete.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import = import Core
// CHECK:STDOUT:   %Interface.decl: %Interface.type.1b1 = interface_decl @Interface [concrete = constants.%Interface.generic] {
// CHECK:STDOUT:     %T.patt.loc4_22.1: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc4_22.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc4_24.1: type = splice_block %.loc4_24.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc4_24.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc4_22.2: type = symbolic_binding T, 0 [symbolic = %T.loc4_22.1 (constants.%T.d9f)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %AccessGeneric.decl: %AccessGeneric.type = fn_decl @AccessGeneric [concrete = constants.%AccessGeneric] {
// CHECK:STDOUT:     %T.patt.loc8_19.1: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc8_19.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:     %I.patt.loc8_36.1: @AccessGeneric.%pattern_type.loc8_36 (%pattern_type.dec) = symbolic_binding_pattern I, 1 [symbolic = %I.patt.loc8_36.2 (constants.%I.patt.bd4)]
// CHECK:STDOUT:     %return.param_patt.loc8_56.1: @AccessGeneric.%pattern_type.loc8_56 (%pattern_type.a60) = out_param_pattern [symbolic = %return.param_patt.loc8_56.2 (constants.%return.param_patt.c1f)]
// CHECK:STDOUT:     %return.patt.loc8_52.1: @AccessGeneric.%pattern_type.loc8_56 (%pattern_type.a60) = return_slot_pattern %return.param_patt.loc8_56.1, %ptr.loc8_56.2 [symbolic = %return.patt.loc8_52.2 (constants.%return.patt.6de)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %T.ref.loc8_55: type = name_ref T, %T.loc8_19.2 [symbolic = %T.loc8_19.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %ptr.loc8_56.2: type = ptr_type %T.ref.loc8_55 [symbolic = %ptr.loc8_56.1 (constants.%ptr.4f0)]
// CHECK:STDOUT:     %.loc8_56.2: Core.Form = init_form %ptr.loc8_56.2 [symbolic = %.loc8_56.1 (constants.%.134)]
// CHECK:STDOUT:     %.loc8_21.1: type = splice_block %.loc8_21.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen.loc8_19: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc8_21.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc8_19.2: type = symbolic_binding T, 0 [symbolic = %T.loc8_19.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %.loc8_49: type = splice_block %Interface.type.loc8_49.2 [symbolic = %Interface.type.loc8_49.1 (constants.%Interface.type.b44)] {
// CHECK:STDOUT:       %.Self.frozen.loc8_36: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Interface.ref: %Interface.type.1b1 = name_ref Interface, file.%Interface.decl [concrete = constants.%Interface.generic]
// CHECK:STDOUT:       %T.ref.loc8_48: type = name_ref T, %T.loc8_19.2 [symbolic = %T.loc8_19.1 (constants.%T.d9f)]
// CHECK:STDOUT:       %Interface.type.loc8_49.2: type = facet_type <@Interface, @Interface(constants.%T.d9f)> [symbolic = %Interface.type.loc8_49.1 (constants.%Interface.type.b44)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %I.loc8_36.2: @AccessGeneric.%Interface.type.loc8_49.1 (%Interface.type.b44) = symbolic_binding I, 1 [symbolic = %I.loc8_36.1 (constants.%I.b60)]
// CHECK:STDOUT:     %return.param: ref @AccessGeneric.%ptr.loc8_56.1 (%ptr.4f0) = out_param call_param0
// CHECK:STDOUT:     %return: ref @AccessGeneric.%ptr.loc8_56.1 (%ptr.4f0) = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %AccessConcrete.decl: %AccessConcrete.type = fn_decl @AccessConcrete [concrete = constants.%AccessConcrete] {
// CHECK:STDOUT:     %I.patt.loc12_28.1: %pattern_type.777 = symbolic_binding_pattern I, 0 [symbolic = %I.patt.loc12_28.2 (constants.%I.patt.bcb)]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.7dc = out_param_pattern [concrete = constants.%return.param_patt.6e5]
// CHECK:STDOUT:     %return.patt: %pattern_type.7dc = return_slot_pattern %return.param_patt, %ptr [concrete = constants.%return.patt.1b4]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc12_49: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %ptr: type = ptr_type %i32.loc12_49 [concrete = constants.%ptr.a17]
// CHECK:STDOUT:     %.loc12_52: Core.Form = init_form %ptr [concrete = constants.%.43c]
// CHECK:STDOUT:     %.loc12_43: type = splice_block %Interface.type [concrete = constants.%Interface.type.21e] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Interface.ref: %Interface.type.1b1 = name_ref Interface, file.%Interface.decl [concrete = constants.%Interface.generic]
// CHECK:STDOUT:       %i32.loc12_40: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %Interface.type: type = facet_type <@Interface, @Interface(constants.%i32)> [concrete = constants.%Interface.type.21e]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %I.loc12_28.2: %Interface.type.21e = symbolic_binding I, 0 [symbolic = %I.loc12_28.1 (constants.%I.94c)]
// CHECK:STDOUT:     %return.param: ref %ptr.a17 = out_param call_param0
// CHECK:STDOUT:     %return: ref %ptr.a17 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic interface @Interface(%T.loc4_22.2: type) {
// CHECK:STDOUT:   %T.patt.loc4_22.2: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc4_22.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:   %T.loc4_22.1: type = symbolic_binding T, 0 [symbolic = %T.loc4_22.1 (constants.%T.d9f)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Interface.type: type = facet_type <@Interface, @Interface(%T.loc4_22.1)> [symbolic = %Interface.type (constants.%Interface.type.b44)]
// CHECK:STDOUT:   %Self.loc4_30.2: @Interface.%Interface.type (%Interface.type.b44) = symbolic_binding Self, 1 [symbolic = %Self.loc4_30.2 (constants.%Self.b60)]
// CHECK:STDOUT:
// CHECK:STDOUT:   interface {
// CHECK:STDOUT:     %Self.loc4_30.1: @Interface.%Interface.type (%Interface.type.b44) = symbolic_binding Self, 1 [symbolic = %Self.loc4_30.2 (constants.%Self.b60)]
// CHECK:STDOUT:     %Interface.WithSelf.decl = interface_with_self_decl @Interface [concrete]
// CHECK:STDOUT:
// CHECK:STDOUT:   !with Self:
// CHECK:STDOUT:     %X: @Interface.WithSelf.%ptr (%ptr.4f0) = assoc_const_decl @X [concrete] {
// CHECK:STDOUT:       %assoc0: @Interface.WithSelf.%Interface.assoc_type (%Interface.assoc_type.026) = assoc_entity element0, @Interface.WithSelf.%X [symbolic = @Interface.WithSelf.%assoc0 (constants.%assoc0.2c7)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:
// CHECK:STDOUT:   !members:
// CHECK:STDOUT:     .Self = %Self.loc4_30.1
// CHECK:STDOUT:     .T = <poisoned>
// CHECK:STDOUT:     .T = <poisoned>
// CHECK:STDOUT:     .X = @X.%assoc0
// CHECK:STDOUT:     witness = (@Interface.WithSelf.%X)
// CHECK:STDOUT:
// CHECK:STDOUT:   !requires:
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @AccessGeneric(%T.loc8_19.2: type, %I.loc8_36.2: @AccessGeneric.%Interface.type.loc8_49.1 (%Interface.type.b44)) {
// CHECK:STDOUT:   %T.patt.loc8_19.2: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc8_19.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:   %T.loc8_19.1: type = symbolic_binding T, 0 [symbolic = %T.loc8_19.1 (constants.%T.d9f)]
// CHECK:STDOUT:   %Interface.type.loc8_49.1: type = facet_type <@Interface, @Interface(%T.loc8_19.1)> [symbolic = %Interface.type.loc8_49.1 (constants.%Interface.type.b44)]
// CHECK:STDOUT:   %pattern_type.loc8_36: type = pattern_type %Interface.type.loc8_49.1 [symbolic = %pattern_type.loc8_36 (constants.%pattern_type.dec)]
// CHECK:STDOUT:   %I.patt.loc8_36.2: @AccessGeneric.%pattern_type.loc8_36 (%pattern_type.dec) = symbolic_binding_pattern I, 1 [symbolic = %I.patt.loc8_36.2 (constants.%I.patt.bd4)]
// CHECK:STDOUT:   %I.loc8_36.1: @AccessGeneric.%Interface.type.loc8_49.1 (%Interface.type.b44) = symbolic_binding I, 1 [symbolic = %I.loc8_36.1 (constants.%I.b60)]
// CHECK:STDOUT:   %ptr.loc8_56.1: type = ptr_type %T.loc8_19.1 [symbolic = %ptr.loc8_56.1 (constants.%ptr.4f0)]
// CHECK:STDOUT:   %.loc8_56.1: Core.Form = init_form %ptr.loc8_56.1 [symbolic = %.loc8_56.1 (constants.%.134)]
// CHECK:STDOUT:   %pattern_type.loc8_56: type = pattern_type %ptr.loc8_56.1 [symbolic = %pattern_type.loc8_56 (constants.%pattern_type.a60)]
// CHECK:STDOUT:   %return.param_patt.loc8_56.2: @AccessGeneric.%pattern_type.loc8_56 (%pattern_type.a60) = out_param_pattern [symbolic = %return.param_patt.loc8_56.2 (constants.%return.param_patt.c1f)]
// CHECK:STDOUT:   %return.patt.loc8_52.2: @AccessGeneric.%pattern_type.loc8_56 (%pattern_type.a60) = return_slot_pattern %return.param_patt.loc8_56.2, %ptr.loc8_56.1 [symbolic = %return.patt.loc8_52.2 (constants.%return.patt.6de)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc8: <witness> = require_complete_type %ptr.loc8_56.1 [symbolic = %require_complete.loc8 (constants.%require_complete.482)]
// CHECK:STDOUT:   %require_complete.loc9: <witness> = require_complete_type %Interface.type.loc8_49.1 [symbolic = %require_complete.loc9 (constants.%require_complete.4b0)]
// CHECK:STDOUT:   %I.as_type.loc9_11.2: type = facet_access_type %I.loc8_36.1 [symbolic = %I.as_type.loc9_11.2 (constants.%I.as_type.fe9)]
// CHECK:STDOUT:   %Interface.assoc_type: type = assoc_entity_type @Interface, @Interface(%T.loc8_19.1) [symbolic = %Interface.assoc_type (constants.%Interface.assoc_type.026)]
// CHECK:STDOUT:   %assoc0: @AccessGeneric.%Interface.assoc_type (%Interface.assoc_type.026) = assoc_entity element0, @Interface.WithSelf.%X [symbolic = %assoc0 (constants.%assoc0.2c7)]
// CHECK:STDOUT:   %Interface.lookup_impl_witness: <witness> = lookup_impl_witness %I.loc8_36.1, @Interface, @Interface(%T.loc8_19.1) [symbolic = %Interface.lookup_impl_witness (constants.%Interface.lookup_impl_witness.084)]
// CHECK:STDOUT:   %impl.elem0.loc9_11.3: @AccessGeneric.%ptr.loc8_56.1 (%ptr.4f0) = impl_witness_access %Interface.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc9_11.3 (constants.%impl.elem0.c1c)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness: <witness> = lookup_impl_witness %ptr.loc8_56.1, @Copy [symbolic = %Copy.lookup_impl_witness (constants.%Copy.lookup_impl_witness.959)]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %ptr.loc8_56.1, (%Copy.lookup_impl_witness) [symbolic = %Copy.facet (constants.%Copy.facet.1dc)]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [symbolic = %Copy.WithSelf.Op.type (constants.%Copy.WithSelf.Op.type.810)]
// CHECK:STDOUT:   %.loc9_11.3: type = fn_type_with_self_type %Copy.WithSelf.Op.type, %Copy.facet [symbolic = %.loc9_11.3 (constants.%.ab9)]
// CHECK:STDOUT:   %impl.elem0.loc9_11.4: @AccessGeneric.%.loc9_11.3 (%.ab9) = impl_witness_access %Copy.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc9_11.4 (constants.%impl.elem0.2d4)]
// CHECK:STDOUT:   %bound_method.loc9_11.3: <bound method> = bound_method %impl.elem0.loc9_11.3, %impl.elem0.loc9_11.4 [symbolic = %bound_method.loc9_11.3 (constants.%bound_method.73b)]
// CHECK:STDOUT:   %specific_impl_fn.loc9_11.2: <specific function> = specific_impl_function %impl.elem0.loc9_11.4, @Copy.WithSelf.Op(%Copy.facet) [symbolic = %specific_impl_fn.loc9_11.2 (constants.%specific_impl_fn.e53)]
// CHECK:STDOUT:   %bound_method.loc9_11.4: <bound method> = bound_method %impl.elem0.loc9_11.3, %specific_impl_fn.loc9_11.2 [symbolic = %bound_method.loc9_11.4 (constants.%bound_method.b96)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn() -> out %return.param: @AccessGeneric.%ptr.loc8_56.1 (%ptr.4f0) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %I.ref: @AccessGeneric.%Interface.type.loc8_49.1 (%Interface.type.b44) = name_ref I, %I.loc8_36.2 [symbolic = %I.loc8_36.1 (constants.%I.b60)]
// CHECK:STDOUT:     %I.as_type.loc9_11.1: type = facet_access_type %I.ref [symbolic = %I.as_type.loc9_11.2 (constants.%I.as_type.fe9)]
// CHECK:STDOUT:     %.loc9_11.1: type = converted %I.ref, %I.as_type.loc9_11.1 [symbolic = %I.as_type.loc9_11.2 (constants.%I.as_type.fe9)]
// CHECK:STDOUT:     %.loc9_11.2: @AccessGeneric.%Interface.assoc_type (%Interface.assoc_type.026) = specific_constant @X.%assoc0, @Interface.WithSelf(constants.%T.d9f, constants.%I.b60) [symbolic = %assoc0 (constants.%assoc0.2c7)]
// CHECK:STDOUT:     %X.ref: @AccessGeneric.%Interface.assoc_type (%Interface.assoc_type.026) = name_ref X, %.loc9_11.2 [symbolic = %assoc0 (constants.%assoc0.2c7)]
// CHECK:STDOUT:     %impl.elem0.loc9_11.1: @AccessGeneric.%ptr.loc8_56.1 (%ptr.4f0) = impl_witness_access constants.%Interface.lookup_impl_witness.084, element0 [symbolic = %impl.elem0.loc9_11.3 (constants.%impl.elem0.c1c)]
// CHECK:STDOUT:     %impl.elem0.loc9_11.2: @AccessGeneric.%.loc9_11.3 (%.ab9) = impl_witness_access constants.%Copy.lookup_impl_witness.959, element0 [symbolic = %impl.elem0.loc9_11.4 (constants.%impl.elem0.2d4)]
// CHECK:STDOUT:     %bound_method.loc9_11.1: <bound method> = bound_method %impl.elem0.loc9_11.1, %impl.elem0.loc9_11.2 [symbolic = %bound_method.loc9_11.3 (constants.%bound_method.73b)]
// CHECK:STDOUT:     %specific_impl_fn.loc9_11.1: <specific function> = specific_impl_function %impl.elem0.loc9_11.2, @Copy.WithSelf.Op(constants.%Copy.facet.1dc) [symbolic = %specific_impl_fn.loc9_11.2 (constants.%specific_impl_fn.e53)]
// CHECK:STDOUT:     %bound_method.loc9_11.2: <bound method> = bound_method %impl.elem0.loc9_11.1, %specific_impl_fn.loc9_11.1 [symbolic = %bound_method.loc9_11.4 (constants.%bound_method.b96)]
// CHECK:STDOUT:     %Copy.WithSelf.Op.call: init @AccessGeneric.%ptr.loc8_56.1 (%ptr.4f0) = call %bound_method.loc9_11.2(%impl.elem0.loc9_11.1)
// CHECK:STDOUT:     return %Copy.WithSelf.Op.call
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @AccessConcrete(%I.loc12_28.2: %Interface.type.21e) {
// CHECK:STDOUT:   %I.patt.loc12_28.2: %pattern_type.777 = symbolic_binding_pattern I, 0 [symbolic = %I.patt.loc12_28.2 (constants.%I.patt.bcb)]
// CHECK:STDOUT:   %I.loc12_28.1: %Interface.type.21e = symbolic_binding I, 0 [symbolic = %I.loc12_28.1 (constants.%I.94c)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %I.as_type.loc13_11.2: type = facet_access_type %I.loc12_28.1 [symbolic = %I.as_type.loc13_11.2 (constants.%I.as_type.675)]
// CHECK:STDOUT:   %Interface.lookup_impl_witness: <witness> = lookup_impl_witness %I.loc12_28.1, @Interface, @Interface(constants.%i32) [symbolic = %Interface.lookup_impl_witness (constants.%Interface.lookup_impl_witness.03d)]
// CHECK:STDOUT:   %impl.elem0.loc13_11.3: %ptr.a17 = impl_witness_access %Interface.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc13_11.3 (constants.%impl.elem0.750)]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.bound: <bound method> = bound_method %impl.elem0.loc13_11.3, constants.%ptr.as.Copy.impl.Op.6b2 [symbolic = %ptr.as.Copy.impl.Op.bound (constants.%ptr.as.Copy.impl.Op.bound)]
// CHECK:STDOUT:   %bound_method.loc13_11.3: <bound method> = bound_method %impl.elem0.loc13_11.3, constants.%ptr.as.Copy.impl.Op.specific_fn [symbolic = %bound_method.loc13_11.3 (constants.%bound_method.f6a)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn() -> out %return.param: %ptr.a17 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %I.ref: %Interface.type.21e = name_ref I, %I.loc12_28.2 [symbolic = %I.loc12_28.1 (constants.%I.94c)]
// CHECK:STDOUT:     %I.as_type.loc13_11.1: type = facet_access_type %I.ref [symbolic = %I.as_type.loc13_11.2 (constants.%I.as_type.675)]
// CHECK:STDOUT:     %.loc13_11.1: type = converted %I.ref, %I.as_type.loc13_11.1 [symbolic = %I.as_type.loc13_11.2 (constants.%I.as_type.675)]
// CHECK:STDOUT:     %.loc13_11.2: %Interface.assoc_type.2d5 = specific_constant @X.%assoc0, @Interface.WithSelf(constants.%i32, constants.%I.94c) [concrete = constants.%assoc0.6b0]
// CHECK:STDOUT:     %X.ref: %Interface.assoc_type.2d5 = name_ref X, %.loc13_11.2 [concrete = constants.%assoc0.6b0]
// CHECK:STDOUT:     %impl.elem0.loc13_11.1: %ptr.a17 = impl_witness_access constants.%Interface.lookup_impl_witness.03d, element0 [symbolic = %impl.elem0.loc13_11.3 (constants.%impl.elem0.750)]
// CHECK:STDOUT:     %impl.elem0.loc13_11.2: %.892 = impl_witness_access constants.%Copy.impl_witness.3b2, element0 [concrete = constants.%ptr.as.Copy.impl.Op.6b2]
// CHECK:STDOUT:     %bound_method.loc13_11.1: <bound method> = bound_method %impl.elem0.loc13_11.1, %impl.elem0.loc13_11.2 [symbolic = %ptr.as.Copy.impl.Op.bound (constants.%ptr.as.Copy.impl.Op.bound)]
// CHECK:STDOUT:     %specific_fn: <specific function> = specific_function %impl.elem0.loc13_11.2, @ptr.as.Copy.impl.Op(constants.%i32) [concrete = constants.%ptr.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:     %bound_method.loc13_11.2: <bound method> = bound_method %impl.elem0.loc13_11.1, %specific_fn [symbolic = %bound_method.loc13_11.3 (constants.%bound_method.f6a)]
// CHECK:STDOUT:     %ptr.as.Copy.impl.Op.call: init %ptr.a17 = call %bound_method.loc13_11.2(%impl.elem0.loc13_11.1) [symbolic = %impl.elem0.loc13_11.3 (constants.%impl.elem0.750)]
// CHECK:STDOUT:     return %ptr.as.Copy.impl.Op.call
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Interface(constants.%T.d9f) {
// CHECK:STDOUT:   %T.patt.loc4_22.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc4_22.1 => constants.%T.d9f
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Interface.type => constants.%Interface.type.b44
// CHECK:STDOUT:   %Self.loc4_30.2 => constants.%Self.b60
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Interface.WithSelf(constants.%T.d9f, constants.%Self.b60) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %T => constants.%T.d9f
// CHECK:STDOUT:   %ptr => constants.%ptr.4f0
// CHECK:STDOUT:   %Interface.assoc_type => constants.%Interface.assoc_type.026
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.2c7
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AccessGeneric(constants.%T.d9f, constants.%I.b60) {
// CHECK:STDOUT:   %T.patt.loc8_19.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc8_19.1 => constants.%T.d9f
// CHECK:STDOUT:   %Interface.type.loc8_49.1 => constants.%Interface.type.b44
// CHECK:STDOUT:   %pattern_type.loc8_36 => constants.%pattern_type.dec
// CHECK:STDOUT:   %I.patt.loc8_36.2 => constants.%I.patt.bd4
// CHECK:STDOUT:   %I.loc8_36.1 => constants.%I.b60
// CHECK:STDOUT:   %ptr.loc8_56.1 => constants.%ptr.4f0
// CHECK:STDOUT:   %.loc8_56.1 => constants.%.134
// CHECK:STDOUT:   %pattern_type.loc8_56 => constants.%pattern_type.a60
// CHECK:STDOUT:   %return.param_patt.loc8_56.2 => constants.%return.param_patt.c1f
// CHECK:STDOUT:   %return.patt.loc8_52.2 => constants.%return.patt.6de
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Interface.WithSelf(constants.%T.d9f, constants.%I.b60) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %T => constants.%T.d9f
// CHECK:STDOUT:   %ptr => constants.%ptr.4f0
// CHECK:STDOUT:   %Interface.assoc_type => constants.%Interface.assoc_type.026
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.2c7
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Interface(constants.%i32) {
// CHECK:STDOUT:   %T.patt.loc4_22.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc4_22.1 => constants.%i32
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Interface.type => constants.%Interface.type.21e
// CHECK:STDOUT:   %Self.loc4_30.2 => constants.%Self.ef7
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AccessConcrete(constants.%I.94c) {
// CHECK:STDOUT:   %I.patt.loc12_28.2 => constants.%I.patt.bcb
// CHECK:STDOUT:   %I.loc12_28.1 => constants.%I.94c
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Interface.WithSelf(constants.%i32, constants.%Self.b60) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %T => constants.%i32
// CHECK:STDOUT:   %ptr => constants.%ptr.a17
// CHECK:STDOUT:   %Interface.assoc_type => constants.%Interface.assoc_type.2d5
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.6b0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Interface.WithSelf(constants.%i32, constants.%I.94c) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %T => constants.%i32
// CHECK:STDOUT:   %ptr => constants.%ptr.a17
// CHECK:STDOUT:   %Interface.assoc_type => constants.%Interface.assoc_type.2d5
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.6b0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- fail_no_member.carbon = $fail_no_member
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Interface.type.1b1: type = generic_interface_type @Interface [concrete]
// CHECK:STDOUT:   %Interface.generic: %Interface.type.1b1 = struct_value () [concrete]
// CHECK:STDOUT:   %Interface.type.b44: type = facet_type <@Interface, @Interface(%T)> [symbolic]
// CHECK:STDOUT:   %Self.b60: %Interface.type.b44 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %ptr.4f0: type = ptr_type %T [symbolic]
// CHECK:STDOUT:   %Interface.assoc_type.026: type = assoc_entity_type @Interface, @Interface(%T) [symbolic]
// CHECK:STDOUT:   %assoc0.2c7: %Interface.assoc_type.026 = assoc_entity element0, @Interface.WithSelf.%X [symbolic]
// CHECK:STDOUT:   %pattern_type.dec: type = pattern_type %Interface.type.b44 [symbolic]
// CHECK:STDOUT:   %I.patt.bd4: %pattern_type.dec = symbolic_binding_pattern I, 1 [symbolic]
// CHECK:STDOUT:   %I.b60: %Interface.type.b44 = symbolic_binding I, 1 [symbolic]
// CHECK:STDOUT:   %.5ef: Core.Form = init_form %T [symbolic]
// CHECK:STDOUT:   %pattern_type.e68: type = pattern_type %T [symbolic]
// CHECK:STDOUT:   %return.param_patt.984: %pattern_type.e68 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.a0e: %pattern_type.e68 = return_slot_pattern %return.param_patt.984, %T [symbolic]
// CHECK:STDOUT:   %AccessMissingGeneric.type: type = fn_type @AccessMissingGeneric [concrete]
// CHECK:STDOUT:   %AccessMissingGeneric: %AccessMissingGeneric.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.4b7: <witness> = require_complete_type %T [symbolic]
// CHECK:STDOUT:   %require_complete.4b0: <witness> = require_complete_type %Interface.type.b44 [symbolic]
// CHECK:STDOUT:   %I.as_type.fe9: type = facet_access_type %I.b60 [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Interface.type.21e: type = facet_type <@Interface, @Interface(%i32)> [concrete]
// CHECK:STDOUT:   %pattern_type.777: type = pattern_type %Interface.type.21e [concrete]
// CHECK:STDOUT:   %I.patt.bcb: %pattern_type.777 = symbolic_binding_pattern I, 0 [symbolic]
// CHECK:STDOUT:   %I.94c: %Interface.type.21e = symbolic_binding I, 0 [symbolic]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %AccessMissingConcrete.type: type = fn_type @AccessMissingConcrete [concrete]
// CHECK:STDOUT:   %AccessMissingConcrete: %AccessMissingConcrete.type = struct_value () [concrete]
// CHECK:STDOUT:   %Self.ef7: %Interface.type.21e = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %Interface.assoc_type.2d5: type = assoc_entity_type @Interface, @Interface(%i32) [concrete]
// CHECK:STDOUT:   %assoc0.6b0: %Interface.assoc_type.2d5 = assoc_entity element0, @Interface.WithSelf.%X [concrete]
// CHECK:STDOUT:   %I.as_type.675: type = facet_access_type %I.94c [symbolic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/parts/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   package: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .Core = imports.%Core
// CHECK:STDOUT:     .Interface = %Interface.decl
// CHECK:STDOUT:     .AccessMissingGeneric = %AccessMissingGeneric.decl
// CHECK:STDOUT:     .AccessMissingConcrete = %AccessMissingConcrete.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import = import Core
// CHECK:STDOUT:   %Interface.decl: %Interface.type.1b1 = interface_decl @Interface [concrete = constants.%Interface.generic] {
// CHECK:STDOUT:     %T.patt.loc4_22.1: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc4_22.2 (constants.%T.patt)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc4_24.1: type = splice_block %.loc4_24.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc4_24.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc4_22.2: type = symbolic_binding T, 0 [symbolic = %T.loc4_22.1 (constants.%T)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %AccessMissingGeneric.decl: %AccessMissingGeneric.type = fn_decl @AccessMissingGeneric [concrete = constants.%AccessMissingGeneric] {
// CHECK:STDOUT:     %T.patt.loc8_26.1: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc8_26.2 (constants.%T.patt)]
// CHECK:STDOUT:     %I.patt.loc8_43.1: @AccessMissingGeneric.%pattern_type.loc8_43 (%pattern_type.dec) = symbolic_binding_pattern I, 1 [symbolic = %I.patt.loc8_43.2 (constants.%I.patt.bd4)]
// CHECK:STDOUT:     %return.param_patt.loc8_62.1: @AccessMissingGeneric.%pattern_type.loc8_62 (%pattern_type.e68) = out_param_pattern [symbolic = %return.param_patt.loc8_62.2 (constants.%return.param_patt.984)]
// CHECK:STDOUT:     %return.patt.loc8_59.1: @AccessMissingGeneric.%pattern_type.loc8_62 (%pattern_type.e68) = return_slot_pattern %return.param_patt.loc8_62.1, %T.ref.loc8_62 [symbolic = %return.patt.loc8_59.2 (constants.%return.patt.a0e)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %T.ref.loc8_62: type = name_ref T, %T.loc8_26.2 [symbolic = %T.loc8_26.1 (constants.%T)]
// CHECK:STDOUT:     %.loc8_62.2: Core.Form = init_form %T.ref.loc8_62 [symbolic = %.loc8_62.1 (constants.%.5ef)]
// CHECK:STDOUT:     %.loc8_28.1: type = splice_block %.loc8_28.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen.loc8_26: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc8_28.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc8_26.2: type = symbolic_binding T, 0 [symbolic = %T.loc8_26.1 (constants.%T)]
// CHECK:STDOUT:     %.loc8_56: type = splice_block %Interface.type.loc8_56.2 [symbolic = %Interface.type.loc8_56.1 (constants.%Interface.type.b44)] {
// CHECK:STDOUT:       %.Self.frozen.loc8_43: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Interface.ref: %Interface.type.1b1 = name_ref Interface, file.%Interface.decl [concrete = constants.%Interface.generic]
// CHECK:STDOUT:       %T.ref.loc8_55: type = name_ref T, %T.loc8_26.2 [symbolic = %T.loc8_26.1 (constants.%T)]
// CHECK:STDOUT:       %Interface.type.loc8_56.2: type = facet_type <@Interface, @Interface(constants.%T)> [symbolic = %Interface.type.loc8_56.1 (constants.%Interface.type.b44)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %I.loc8_43.2: @AccessMissingGeneric.%Interface.type.loc8_56.1 (%Interface.type.b44) = symbolic_binding I, 1 [symbolic = %I.loc8_43.1 (constants.%I.b60)]
// CHECK:STDOUT:     %return.param: ref @AccessMissingGeneric.%T.loc8_26.1 (%T) = out_param call_param0
// CHECK:STDOUT:     %return: ref @AccessMissingGeneric.%T.loc8_26.1 (%T) = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %AccessMissingConcrete.decl: %AccessMissingConcrete.type = fn_decl @AccessMissingConcrete [concrete = constants.%AccessMissingConcrete] {
// CHECK:STDOUT:     %I.patt.loc19_35.1: %pattern_type.777 = symbolic_binding_pattern I, 0 [symbolic = %I.patt.loc19_35.2 (constants.%I.patt.bcb)]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc19_56 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc19_56: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc19_56: Core.Form = init_form %i32.loc19_56 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %.loc19_50: type = splice_block %Interface.type [concrete = constants.%Interface.type.21e] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Interface.ref: %Interface.type.1b1 = name_ref Interface, file.%Interface.decl [concrete = constants.%Interface.generic]
// CHECK:STDOUT:       %i32.loc19_47: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %Interface.type: type = facet_type <@Interface, @Interface(constants.%i32)> [concrete = constants.%Interface.type.21e]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %I.loc19_35.2: %Interface.type.21e = symbolic_binding I, 0 [symbolic = %I.loc19_35.1 (constants.%I.94c)]
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param0
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic interface @Interface(%T.loc4_22.2: type) {
// CHECK:STDOUT:   %T.patt.loc4_22.2: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc4_22.2 (constants.%T.patt)]
// CHECK:STDOUT:   %T.loc4_22.1: type = symbolic_binding T, 0 [symbolic = %T.loc4_22.1 (constants.%T)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Interface.type: type = facet_type <@Interface, @Interface(%T.loc4_22.1)> [symbolic = %Interface.type (constants.%Interface.type.b44)]
// CHECK:STDOUT:   %Self.loc4_30.2: @Interface.%Interface.type (%Interface.type.b44) = symbolic_binding Self, 1 [symbolic = %Self.loc4_30.2 (constants.%Self.b60)]
// CHECK:STDOUT:
// CHECK:STDOUT:   interface {
// CHECK:STDOUT:     %Self.loc4_30.1: @Interface.%Interface.type (%Interface.type.b44) = symbolic_binding Self, 1 [symbolic = %Self.loc4_30.2 (constants.%Self.b60)]
// CHECK:STDOUT:     %Interface.WithSelf.decl = interface_with_self_decl @Interface [concrete]
// CHECK:STDOUT:
// CHECK:STDOUT:   !with Self:
// CHECK:STDOUT:     %X: @Interface.WithSelf.%ptr (%ptr.4f0) = assoc_const_decl @X [concrete] {
// CHECK:STDOUT:       %assoc0: @Interface.WithSelf.%Interface.assoc_type (%Interface.assoc_type.026) = assoc_entity element0, @Interface.WithSelf.%X [symbolic = @Interface.WithSelf.%assoc0 (constants.%assoc0.2c7)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:
// CHECK:STDOUT:   !members:
// CHECK:STDOUT:     .Self = %Self.loc4_30.1
// CHECK:STDOUT:     .T = <poisoned>
// CHECK:STDOUT:     .T = <poisoned>
// CHECK:STDOUT:     .X = @X.%assoc0
// CHECK:STDOUT:     .nonesuch = <poisoned>
// CHECK:STDOUT:     witness = (@Interface.WithSelf.%X)
// CHECK:STDOUT:
// CHECK:STDOUT:   !requires:
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @AccessMissingGeneric(%T.loc8_26.2: type, %I.loc8_43.2: @AccessMissingGeneric.%Interface.type.loc8_56.1 (%Interface.type.b44)) {
// CHECK:STDOUT:   %T.patt.loc8_26.2: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc8_26.2 (constants.%T.patt)]
// CHECK:STDOUT:   %T.loc8_26.1: type = symbolic_binding T, 0 [symbolic = %T.loc8_26.1 (constants.%T)]
// CHECK:STDOUT:   %Interface.type.loc8_56.1: type = facet_type <@Interface, @Interface(%T.loc8_26.1)> [symbolic = %Interface.type.loc8_56.1 (constants.%Interface.type.b44)]
// CHECK:STDOUT:   %pattern_type.loc8_43: type = pattern_type %Interface.type.loc8_56.1 [symbolic = %pattern_type.loc8_43 (constants.%pattern_type.dec)]
// CHECK:STDOUT:   %I.patt.loc8_43.2: @AccessMissingGeneric.%pattern_type.loc8_43 (%pattern_type.dec) = symbolic_binding_pattern I, 1 [symbolic = %I.patt.loc8_43.2 (constants.%I.patt.bd4)]
// CHECK:STDOUT:   %I.loc8_43.1: @AccessMissingGeneric.%Interface.type.loc8_56.1 (%Interface.type.b44) = symbolic_binding I, 1 [symbolic = %I.loc8_43.1 (constants.%I.b60)]
// CHECK:STDOUT:   %.loc8_62.1: Core.Form = init_form %T.loc8_26.1 [symbolic = %.loc8_62.1 (constants.%.5ef)]
// CHECK:STDOUT:   %pattern_type.loc8_62: type = pattern_type %T.loc8_26.1 [symbolic = %pattern_type.loc8_62 (constants.%pattern_type.e68)]
// CHECK:STDOUT:   %return.param_patt.loc8_62.2: @AccessMissingGeneric.%pattern_type.loc8_62 (%pattern_type.e68) = out_param_pattern [symbolic = %return.param_patt.loc8_62.2 (constants.%return.param_patt.984)]
// CHECK:STDOUT:   %return.patt.loc8_59.2: @AccessMissingGeneric.%pattern_type.loc8_62 (%pattern_type.e68) = return_slot_pattern %return.param_patt.loc8_62.2, %T.loc8_26.1 [symbolic = %return.patt.loc8_59.2 (constants.%return.patt.a0e)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc8: <witness> = require_complete_type %T.loc8_26.1 [symbolic = %require_complete.loc8 (constants.%require_complete.4b7)]
// CHECK:STDOUT:   %require_complete.loc16: <witness> = require_complete_type %Interface.type.loc8_56.1 [symbolic = %require_complete.loc16 (constants.%require_complete.4b0)]
// CHECK:STDOUT:   %I.as_type.loc16_11.2: type = facet_access_type %I.loc8_43.1 [symbolic = %I.as_type.loc16_11.2 (constants.%I.as_type.fe9)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn() -> out %return.param: @AccessMissingGeneric.%T.loc8_26.1 (%T) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %I.ref: @AccessMissingGeneric.%Interface.type.loc8_56.1 (%Interface.type.b44) = name_ref I, %I.loc8_43.2 [symbolic = %I.loc8_43.1 (constants.%I.b60)]
// CHECK:STDOUT:     %I.as_type.loc16_11.1: type = facet_access_type %I.ref [symbolic = %I.as_type.loc16_11.2 (constants.%I.as_type.fe9)]
// CHECK:STDOUT:     %.loc16: type = converted %I.ref, %I.as_type.loc16_11.1 [symbolic = %I.as_type.loc16_11.2 (constants.%I.as_type.fe9)]
// CHECK:STDOUT:     %nonesuch.ref: <error> = name_ref nonesuch, <error> [concrete = <error>]
// CHECK:STDOUT:     return <error> to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @AccessMissingConcrete(%I.loc19_35.2: %Interface.type.21e) {
// CHECK:STDOUT:   %I.patt.loc19_35.2: %pattern_type.777 = symbolic_binding_pattern I, 0 [symbolic = %I.patt.loc19_35.2 (constants.%I.patt.bcb)]
// CHECK:STDOUT:   %I.loc19_35.1: %Interface.type.21e = symbolic_binding I, 0 [symbolic = %I.loc19_35.1 (constants.%I.94c)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %I.as_type.loc27_11.2: type = facet_access_type %I.loc19_35.1 [symbolic = %I.as_type.loc27_11.2 (constants.%I.as_type.675)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn() -> out %return.param: %i32 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %I.ref: %Interface.type.21e = name_ref I, %I.loc19_35.2 [symbolic = %I.loc19_35.1 (constants.%I.94c)]
// CHECK:STDOUT:     %I.as_type.loc27_11.1: type = facet_access_type %I.ref [symbolic = %I.as_type.loc27_11.2 (constants.%I.as_type.675)]
// CHECK:STDOUT:     %.loc27: type = converted %I.ref, %I.as_type.loc27_11.1 [symbolic = %I.as_type.loc27_11.2 (constants.%I.as_type.675)]
// CHECK:STDOUT:     %nonesuch.ref: <error> = name_ref nonesuch, <error> [concrete = <error>]
// CHECK:STDOUT:     return <error>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Interface(constants.%T) {
// CHECK:STDOUT:   %T.patt.loc4_22.2 => constants.%T.patt
// CHECK:STDOUT:   %T.loc4_22.1 => constants.%T
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Interface.type => constants.%Interface.type.b44
// CHECK:STDOUT:   %Self.loc4_30.2 => constants.%Self.b60
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Interface.WithSelf(constants.%T, constants.%Self.b60) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %T => constants.%T
// CHECK:STDOUT:   %ptr => constants.%ptr.4f0
// CHECK:STDOUT:   %Interface.assoc_type => constants.%Interface.assoc_type.026
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.2c7
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AccessMissingGeneric(constants.%T, constants.%I.b60) {
// CHECK:STDOUT:   %T.patt.loc8_26.2 => constants.%T.patt
// CHECK:STDOUT:   %T.loc8_26.1 => constants.%T
// CHECK:STDOUT:   %Interface.type.loc8_56.1 => constants.%Interface.type.b44
// CHECK:STDOUT:   %pattern_type.loc8_43 => constants.%pattern_type.dec
// CHECK:STDOUT:   %I.patt.loc8_43.2 => constants.%I.patt.bd4
// CHECK:STDOUT:   %I.loc8_43.1 => constants.%I.b60
// CHECK:STDOUT:   %.loc8_62.1 => constants.%.5ef
// CHECK:STDOUT:   %pattern_type.loc8_62 => constants.%pattern_type.e68
// CHECK:STDOUT:   %return.param_patt.loc8_62.2 => constants.%return.param_patt.984
// CHECK:STDOUT:   %return.patt.loc8_59.2 => constants.%return.patt.a0e
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Interface.WithSelf(constants.%T, constants.%I.b60) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %T => constants.%T
// CHECK:STDOUT:   %ptr => constants.%ptr.4f0
// CHECK:STDOUT:   %Interface.assoc_type => constants.%Interface.assoc_type.026
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.2c7
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Interface(constants.%i32) {
// CHECK:STDOUT:   %T.patt.loc4_22.2 => constants.%T.patt
// CHECK:STDOUT:   %T.loc4_22.1 => constants.%i32
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Interface.type => constants.%Interface.type.21e
// CHECK:STDOUT:   %Self.loc4_30.2 => constants.%Self.ef7
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AccessMissingConcrete(constants.%I.94c) {
// CHECK:STDOUT:   %I.patt.loc19_35.2 => constants.%I.patt.bcb
// CHECK:STDOUT:   %I.loc19_35.1 => constants.%I.94c
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Interface.WithSelf(constants.%i32, constants.%Self.b60) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %T => constants.%i32
// CHECK:STDOUT:   %ptr => constants.%ptr.a17
// CHECK:STDOUT:   %Interface.assoc_type => constants.%Interface.assoc_type.2d5
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.6b0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Interface.WithSelf(constants.%i32, constants.%I.94c) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %T => constants.%i32
// CHECK:STDOUT:   %ptr => constants.%ptr.a17
// CHECK:STDOUT:   %Interface.assoc_type => constants.%Interface.assoc_type.2d5
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.6b0
// CHECK:STDOUT: }
// CHECK:STDOUT:
