// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/primitives.carbon
// EXTRA-ARGS: --dump-sem-ir-ranges=if-present
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/if_expr/imported_function.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/if_expr/imported_function.carbon

// --- step.carbon
library "[[@TEST_NAME]]";

class V(T: Core.Copy) {
  fn Id(n: T) -> T { return n; }
}

// --- main.carbon
library "[[@TEST_NAME]]";

import library "step";

// Both arms already have the same type. The join still needs to require
// completion of the imported function type in each specific.
fn Pick[T: Core.Copy](c: bool, n: T) -> T {
  //@dump-sem-ir-begin
  return (if c then V(T).Id else V(T).Id)(n);
  //@dump-sem-ir-end
}

// CHECK:STDOUT: --- step.carbon = $step
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %pattern_type.966: type = pattern_type %Copy.type [concrete]
// CHECK:STDOUT:   %T.patt.b0b: %pattern_type.966 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.dd2: %Copy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %V.type: type = parameterized_class_name_type @V [concrete]
// CHECK:STDOUT:   %V.generic: %V.type = struct_value () [concrete]
// CHECK:STDOUT:   %V.592: type = class_type @V, @V(%T.dd2) [symbolic]
// CHECK:STDOUT:   %T.as_type: type = facet_access_type %T.dd2 [symbolic]
// CHECK:STDOUT:   %pattern_type.4af751.2: type = pattern_type %T.as_type [symbolic]
// CHECK:STDOUT:   %n.param_patt: %pattern_type.4af751.2 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %n.patt: %pattern_type.4af751.2 = wrapper_binding_pattern n, %n.param_patt [symbolic]
// CHECK:STDOUT:   %.762d30.2: Core.Form = init_form %T.as_type [symbolic]
// CHECK:STDOUT:   %return.param_patt.70fc53.2: %pattern_type.4af751.2 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.fa7: %pattern_type.4af751.2 = return_slot_pattern %return.param_patt.70fc53.2, %T.as_type [symbolic]
// CHECK:STDOUT:   %V.Id.type: type = fn_type @V.Id, @V(%T.dd2) [symbolic]
// CHECK:STDOUT:   %V.Id: %V.Id.type = struct_value () [symbolic]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %require_complete.c97: <witness> = require_complete_type %T.as_type [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.f23: <witness> = lookup_impl_witness %T.dd2, @Copy [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.0c13a8.2: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%T.dd2) [symbolic]
// CHECK:STDOUT:   %.212: type = fn_type_with_self_type %Copy.WithSelf.Op.type.0c13a8.2, %T.dd2 [symbolic]
// CHECK:STDOUT:   %impl.elem0.8b3: %.212 = impl_witness_access %Copy.lookup_impl_witness.f23, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.a27: <specific function> = specific_impl_function %impl.elem0.8b3, @Copy.WithSelf.Op(%T.dd2) [symbolic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Copy = %Core.Copy
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Copy: type = import_ref Core//prelude/parts/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   package: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .Core = imports.%Core
// CHECK:STDOUT:     .V = %V.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import = import Core
// CHECK:STDOUT:   %V.decl: %V.type = class_decl @V [concrete = constants.%V.generic] {
// CHECK:STDOUT:     %T.patt.loc3_10.1: %pattern_type.966 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc3_10.2 (constants.%T.patt.b0b)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc3: type = splice_block %Copy.ref [concrete = constants.%Copy.type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Copy.ref: type = name_ref Copy, imports.%Core.Copy [concrete = constants.%Copy.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc3_10.2: %Copy.type = symbolic_binding T, 0 [symbolic = %T.loc3_10.1 (constants.%T.dd2)]
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic class @V(%T.loc3_10.2: %Copy.type) {
// CHECK:STDOUT:   %T.patt.loc3_10.2: %pattern_type.966 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc3_10.2 (constants.%T.patt.b0b)]
// CHECK:STDOUT:   %T.loc3_10.1: %Copy.type = symbolic_binding T, 0 [symbolic = %T.loc3_10.1 (constants.%T.dd2)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %V.Id.type: type = fn_type @V.Id, @V(%T.loc3_10.1) [symbolic = %V.Id.type (constants.%V.Id.type)]
// CHECK:STDOUT:   %V.Id: @V.%V.Id.type (%V.Id.type) = struct_value () [symbolic = %V.Id (constants.%V.Id)]
// CHECK:STDOUT:
// CHECK:STDOUT:   class {
// CHECK:STDOUT:     %V.Id.decl: @V.%V.Id.type (%V.Id.type) = fn_decl @V.Id [symbolic = @V.%V.Id (constants.%V.Id)] {
// CHECK:STDOUT:       %n.param_patt.loc4_10.1: @V.Id.%pattern_type (%pattern_type.4af751.2) = value_param_pattern [symbolic = %n.param_patt.loc4_10.2 (constants.%n.param_patt)]
// CHECK:STDOUT:       %n.patt.loc4_10.1: @V.Id.%pattern_type (%pattern_type.4af751.2) = wrapper_binding_pattern n, %n.param_patt.loc4_10.1 [symbolic = %n.patt.loc4_10.2 (constants.%n.patt)]
// CHECK:STDOUT:       %return.param_patt.loc4_18.1: @V.Id.%pattern_type (%pattern_type.4af751.2) = out_param_pattern [symbolic = %return.param_patt.loc4_18.2 (constants.%return.param_patt.70fc53.2)]
// CHECK:STDOUT:       %return.patt.loc4_15.1: @V.Id.%pattern_type (%pattern_type.4af751.2) = return_slot_pattern %return.param_patt.loc4_18.1, %.loc4_18.4 [symbolic = %return.patt.loc4_15.2 (constants.%return.patt.fa7)]
// CHECK:STDOUT:     } {
// CHECK:STDOUT:       %.loc4_18.3: %Copy.type = specific_constant @V.%T.loc3_10.2, @V(constants.%T.dd2) [symbolic = %T (constants.%T.dd2)]
// CHECK:STDOUT:       %T.ref.loc4_18: %Copy.type = name_ref T, %.loc4_18.3 [symbolic = %T (constants.%T.dd2)]
// CHECK:STDOUT:       %T.as_type.loc4_18: type = facet_access_type %T.ref.loc4_18 [symbolic = %T.as_type.loc4_12.1 (constants.%T.as_type)]
// CHECK:STDOUT:       %.loc4_18.4: type = converted %T.ref.loc4_18, %T.as_type.loc4_18 [symbolic = %T.as_type.loc4_12.1 (constants.%T.as_type)]
// CHECK:STDOUT:       %.loc4_18.5: Core.Form = init_form %.loc4_18.4 [symbolic = %.loc4_18.2 (constants.%.762d30.2)]
// CHECK:STDOUT:       %n.param: @V.Id.%T.as_type.loc4_12.1 (%T.as_type) = value_param call_param0
// CHECK:STDOUT:       %.loc4_12.1: type = splice_block %.loc4_12.3 [symbolic = %T.as_type.loc4_12.1 (constants.%T.as_type)] {
// CHECK:STDOUT:         %.loc4_12.2: %Copy.type = specific_constant @V.%T.loc3_10.2, @V(constants.%T.dd2) [symbolic = %T (constants.%T.dd2)]
// CHECK:STDOUT:         %T.ref.loc4_12: %Copy.type = name_ref T, %.loc4_12.2 [symbolic = %T (constants.%T.dd2)]
// CHECK:STDOUT:         %T.as_type.loc4_12.2: type = facet_access_type %T.ref.loc4_12 [symbolic = %T.as_type.loc4_12.1 (constants.%T.as_type)]
// CHECK:STDOUT:         %.loc4_12.3: type = converted %T.ref.loc4_12, %T.as_type.loc4_12.2 [symbolic = %T.as_type.loc4_12.1 (constants.%T.as_type)]
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %n: @V.Id.%T.as_type.loc4_12.1 (%T.as_type) = wrapper_binding n, %n.param
// CHECK:STDOUT:       %return.param: ref @V.Id.%T.as_type.loc4_12.1 (%T.as_type) = out_param call_param1
// CHECK:STDOUT:       %return: ref @V.Id.%T.as_type.loc4_12.1 (%T.as_type) = return_slot %return.param
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %complete_type: <witness> = complete_type_witness constants.%empty_struct_type [concrete = constants.%complete_type]
// CHECK:STDOUT:     complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT:   !members:
// CHECK:STDOUT:     .Self = constants.%V.592
// CHECK:STDOUT:     .T = <poisoned>
// CHECK:STDOUT:     .Id = %V.Id.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @V.Id(@V.%T.loc3_10.2: %Copy.type) {
// CHECK:STDOUT:   %T: %Copy.type = symbolic_binding T, 0 [symbolic = %T (constants.%T.dd2)]
// CHECK:STDOUT:   %T.as_type.loc4_12.1: type = facet_access_type %T [symbolic = %T.as_type.loc4_12.1 (constants.%T.as_type)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %T.as_type.loc4_12.1 [symbolic = %pattern_type (constants.%pattern_type.4af751.2)]
// CHECK:STDOUT:   %n.param_patt.loc4_10.2: @V.Id.%pattern_type (%pattern_type.4af751.2) = value_param_pattern [symbolic = %n.param_patt.loc4_10.2 (constants.%n.param_patt)]
// CHECK:STDOUT:   %n.patt.loc4_10.2: @V.Id.%pattern_type (%pattern_type.4af751.2) = wrapper_binding_pattern n, %n.param_patt.loc4_10.2 [symbolic = %n.patt.loc4_10.2 (constants.%n.patt)]
// CHECK:STDOUT:   %.loc4_18.2: Core.Form = init_form %T.as_type.loc4_12.1 [symbolic = %.loc4_18.2 (constants.%.762d30.2)]
// CHECK:STDOUT:   %return.param_patt.loc4_18.2: @V.Id.%pattern_type (%pattern_type.4af751.2) = out_param_pattern [symbolic = %return.param_patt.loc4_18.2 (constants.%return.param_patt.70fc53.2)]
// CHECK:STDOUT:   %return.patt.loc4_15.2: @V.Id.%pattern_type (%pattern_type.4af751.2) = return_slot_pattern %return.param_patt.loc4_18.2, %T.as_type.loc4_12.1 [symbolic = %return.patt.loc4_15.2 (constants.%return.patt.fa7)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %T.as_type.loc4_12.1 [symbolic = %require_complete (constants.%require_complete.c97)]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%T) [symbolic = %Copy.WithSelf.Op.type (constants.%Copy.WithSelf.Op.type.0c13a8.2)]
// CHECK:STDOUT:   %.loc4_29: type = fn_type_with_self_type %Copy.WithSelf.Op.type, %T [symbolic = %.loc4_29 (constants.%.212)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness: <witness> = lookup_impl_witness %T, @Copy [symbolic = %Copy.lookup_impl_witness (constants.%Copy.lookup_impl_witness.f23)]
// CHECK:STDOUT:   %impl.elem0.loc4_29.2: @V.Id.%.loc4_29 (%.212) = impl_witness_access %Copy.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc4_29.2 (constants.%impl.elem0.8b3)]
// CHECK:STDOUT:   %specific_impl_fn.loc4_29.2: <specific function> = specific_impl_function %impl.elem0.loc4_29.2, @Copy.WithSelf.Op(%T) [symbolic = %specific_impl_fn.loc4_29.2 (constants.%specific_impl_fn.a27)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%n.param: @V.Id.%T.as_type.loc4_12.1 (%T.as_type)) -> out %return.param: @V.Id.%T.as_type.loc4_12.1 (%T.as_type) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %n.ref: @V.Id.%T.as_type.loc4_12.1 (%T.as_type) = name_ref n, %n
// CHECK:STDOUT:     %impl.elem0.loc4_29.1: @V.Id.%.loc4_29 (%.212) = impl_witness_access constants.%Copy.lookup_impl_witness.f23, element0 [symbolic = %impl.elem0.loc4_29.2 (constants.%impl.elem0.8b3)]
// CHECK:STDOUT:     %bound_method.loc4_29.1: <bound method> = bound_method %n.ref, %impl.elem0.loc4_29.1
// CHECK:STDOUT:     %specific_impl_fn.loc4_29.1: <specific function> = specific_impl_function %impl.elem0.loc4_29.1, @Copy.WithSelf.Op(constants.%T.dd2) [symbolic = %specific_impl_fn.loc4_29.2 (constants.%specific_impl_fn.a27)]
// CHECK:STDOUT:     %bound_method.loc4_29.2: <bound method> = bound_method %n.ref, %specific_impl_fn.loc4_29.1
// CHECK:STDOUT:     %.loc4_18.1: ref @V.Id.%T.as_type.loc4_12.1 (%T.as_type) = splice_block %return.param {}
// CHECK:STDOUT:     %Copy.WithSelf.Op.call: init @V.Id.%T.as_type.loc4_12.1 (%T.as_type) to %.loc4_18.1 = call %bound_method.loc4_29.2(%n.ref)
// CHECK:STDOUT:     return %Copy.WithSelf.Op.call to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @V(constants.%T.dd2) {
// CHECK:STDOUT:   %T.patt.loc3_10.2 => constants.%T.patt.b0b
// CHECK:STDOUT:   %T.loc3_10.1 => constants.%T.dd2
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %V.Id.type => constants.%V.Id.type
// CHECK:STDOUT:   %V.Id => constants.%V.Id
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @V.Id(constants.%T.dd2) {
// CHECK:STDOUT:   %T => constants.%T.dd2
// CHECK:STDOUT:   %T.as_type.loc4_12.1 => constants.%T.as_type
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.4af751.2
// CHECK:STDOUT:   %n.param_patt.loc4_10.2 => constants.%n.param_patt
// CHECK:STDOUT:   %n.patt.loc4_10.2 => constants.%n.patt
// CHECK:STDOUT:   %.loc4_18.2 => constants.%.762d30.2
// CHECK:STDOUT:   %return.param_patt.loc4_18.2 => constants.%return.param_patt.70fc53.2
// CHECK:STDOUT:   %return.patt.loc4_15.2 => constants.%return.patt.fa7
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- main.carbon = $main
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %pattern_type.966: type = pattern_type %Copy.type [concrete]
// CHECK:STDOUT:   %T.patt.b0b: %pattern_type.966 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.dd2: %Copy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type: type = facet_access_type %T.dd2 [symbolic]
// CHECK:STDOUT:   %pattern_type.4af751.2: type = pattern_type %T.as_type [symbolic]
// CHECK:STDOUT:   %n.param_patt: %pattern_type.4af751.2 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %n.patt: %pattern_type.4af751.2 = wrapper_binding_pattern n, %n.param_patt [symbolic]
// CHECK:STDOUT:   %.762d30.2: Core.Form = init_form %T.as_type [symbolic]
// CHECK:STDOUT:   %return.param_patt.70fc53.2: %pattern_type.4af751.2 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.fa7: %pattern_type.4af751.2 = return_slot_pattern %return.param_patt.70fc53.2, %T.as_type [symbolic]
// CHECK:STDOUT:   %V.type: type = parameterized_class_name_type @V [concrete]
// CHECK:STDOUT:   %V.generic: %V.type = struct_value () [concrete]
// CHECK:STDOUT:   %V.592: type = class_type @V, @V(%T.dd2) [symbolic]
// CHECK:STDOUT:   %V.Id.type: type = fn_type @V.Id, @V(%T.dd2) [symbolic]
// CHECK:STDOUT:   %V.Id: %V.Id.type = struct_value () [symbolic]
// CHECK:STDOUT:   %require_complete.906: <witness> = require_complete_type %V.592 [symbolic]
// CHECK:STDOUT:   %require_complete.6ef: <witness> = require_complete_type %V.Id.type [symbolic]
// CHECK:STDOUT:   %V.Id.specific_fn: <specific function> = specific_function %V.Id, @V.Id(%T.dd2) [symbolic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.V: %V.type = import_ref Main//step, V, loaded [concrete = constants.%V.generic]
// CHECK:STDOUT:   %Main.import_ref.200: @V.%V.Id.type (%V.Id.type) = import_ref Main//step, loc4_20, loaded [symbolic = @V.%V.Id (constants.%V.Id)]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Pick(%T.loc7_10.2: %Copy.type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %V.loc9_24.2: type = class_type @V, @V(%T.loc7_10.1) [symbolic = %V.loc9_24.2 (constants.%V.592)]
// CHECK:STDOUT:   %require_complete.loc9_25: <witness> = require_complete_type %V.loc9_24.2 [symbolic = %require_complete.loc9_25 (constants.%require_complete.906)]
// CHECK:STDOUT:   %V.Id.type: type = fn_type @V.Id, @V(%T.loc7_10.1) [symbolic = %V.Id.type (constants.%V.Id.type)]
// CHECK:STDOUT:   %V.Id.loc9_25: @Pick.%V.Id.type (%V.Id.type) = struct_value () [symbolic = %V.Id.loc9_25 (constants.%V.Id)]
// CHECK:STDOUT:   %require_complete.loc9_29: <witness> = require_complete_type %V.Id.type [symbolic = %require_complete.loc9_29 (constants.%require_complete.6ef)]
// CHECK:STDOUT:   %V.Id.specific_fn.loc9_44.2: <specific function> = specific_function %V.Id.loc9_25, @V.Id(%T.loc7_10.1) [symbolic = %V.Id.specific_fn.loc9_44.2 (constants.%V.Id.specific_fn)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%c.param: bool, %n.param: @Pick.%T.as_type.loc7_35.1 (%T.as_type)) -> out %return.param: @Pick.%T.as_type.loc7_35.1 (%T.as_type) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %c.ref: bool = name_ref c, %c
// CHECK:STDOUT:     if %c.ref br !if.expr.then else br !if.expr.else
// CHECK:STDOUT:
// CHECK:STDOUT:   !if.expr.then:
// CHECK:STDOUT:     %V.ref.loc9_21: %V.type = name_ref V, imports.%Main.V [concrete = constants.%V.generic]
// CHECK:STDOUT:     %T.ref.loc9_23: %Copy.type = name_ref T, %T.loc7_10.2 [symbolic = %T.loc7_10.1 (constants.%T.dd2)]
// CHECK:STDOUT:     %V.loc9_24.1: type = class_type @V, @V(constants.%T.dd2) [symbolic = %V.loc9_24.2 (constants.%V.592)]
// CHECK:STDOUT:     %.loc9_25: @Pick.%V.Id.type (%V.Id.type) = specific_constant imports.%Main.import_ref.200, @V(constants.%T.dd2) [symbolic = %V.Id.loc9_25 (constants.%V.Id)]
// CHECK:STDOUT:     %Id.ref.loc9_25: @Pick.%V.Id.type (%V.Id.type) = name_ref Id, %.loc9_25 [symbolic = %V.Id.loc9_25 (constants.%V.Id)]
// CHECK:STDOUT:     br !if.expr.result(%Id.ref.loc9_25)
// CHECK:STDOUT:
// CHECK:STDOUT:   !if.expr.else:
// CHECK:STDOUT:     %V.ref.loc9_34: %V.type = name_ref V, imports.%Main.V [concrete = constants.%V.generic]
// CHECK:STDOUT:     %T.ref.loc9_36: %Copy.type = name_ref T, %T.loc7_10.2 [symbolic = %T.loc7_10.1 (constants.%T.dd2)]
// CHECK:STDOUT:     %V.loc9_37: type = class_type @V, @V(constants.%T.dd2) [symbolic = %V.loc9_24.2 (constants.%V.592)]
// CHECK:STDOUT:     %.loc9_38: @Pick.%V.Id.type (%V.Id.type) = specific_constant imports.%Main.import_ref.200, @V(constants.%T.dd2) [symbolic = %V.Id.loc9_25 (constants.%V.Id)]
// CHECK:STDOUT:     %Id.ref.loc9_38: @Pick.%V.Id.type (%V.Id.type) = name_ref Id, %.loc9_38 [symbolic = %V.Id.loc9_25 (constants.%V.Id)]
// CHECK:STDOUT:     br !if.expr.result(%Id.ref.loc9_38)
// CHECK:STDOUT:
// CHECK:STDOUT:   !if.expr.result:
// CHECK:STDOUT:     %.loc9_11: @Pick.%V.Id.type (%V.Id.type) = block_arg !if.expr.result
// CHECK:STDOUT:     %n.ref: @Pick.%T.as_type.loc7_35.1 (%T.as_type) = name_ref n, %n
// CHECK:STDOUT:     %V.Id.loc9_44: @Pick.%V.Id.type (%V.Id.type) = struct_value () [symbolic = %V.Id.loc9_25 (constants.%V.Id)]
// CHECK:STDOUT:     %V.Id.specific_fn.loc9_44.1: <specific function> = specific_function %V.Id.loc9_44, @V.Id(constants.%T.dd2) [symbolic = %V.Id.specific_fn.loc9_44.2 (constants.%V.Id.specific_fn)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %V.Id.call: init @Pick.%T.as_type.loc7_35.1 (%T.as_type) to %.loc7_41.1 = call %V.Id.specific_fn.loc9_44.1(%n.ref)
// CHECK:STDOUT:     return %V.Id.call to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Pick(constants.%T.dd2) {
// CHECK:STDOUT:   %T.patt.loc7_10.2 => constants.%T.patt.b0b
// CHECK:STDOUT:   %T.loc7_10.1 => constants.%T.dd2
// CHECK:STDOUT:   %T.as_type.loc7_35.1 => constants.%T.as_type
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.4af751.2
// CHECK:STDOUT:   %n.param_patt.loc7_33.2 => constants.%n.param_patt
// CHECK:STDOUT:   %n.patt.loc7_33.2 => constants.%n.patt
// CHECK:STDOUT:   %.loc7_41.2 => constants.%.762d30.2
// CHECK:STDOUT:   %return.param_patt.loc7_41.2 => constants.%return.param_patt.70fc53.2
// CHECK:STDOUT:   %return.patt.loc7_38.2 => constants.%return.patt.fa7
// CHECK:STDOUT: }
// CHECK:STDOUT:
