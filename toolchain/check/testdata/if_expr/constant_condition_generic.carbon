// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --dump-sem-ir-ranges=only
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/if_expr/constant_condition_generic.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/if_expr/constant_condition_generic.carbon

// The result of `and` with a constant condition takes the constant value of
// the chosen operand. When that value depends on a generic parameter, it is
// in the generic's eval block, like any other symbolic constant, so that each
// specific has its value.

// --- checked.carbon
library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
fn And(generic B: bool) -> bool { return true and B; }
//@dump-sem-ir-end

// CHECK:STDOUT: --- checked.carbon = $checked
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %B.patt: %pattern_type.831 = symbolic_binding_pattern B, 0 [symbolic]
// CHECK:STDOUT:   %B: bool = symbolic_binding B, 0 [symbolic]
// CHECK:STDOUT:   %.f34: Core.Form = init_form bool [concrete]
// CHECK:STDOUT:   %return.param_patt.5a1: %pattern_type.831 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.c0c: %pattern_type.831 = return_slot_pattern %return.param_patt.5a1, bool [concrete]
// CHECK:STDOUT:   %And.type: type = fn_type @And [concrete]
// CHECK:STDOUT:   %And: %And.type = struct_value () [concrete]
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete]
// CHECK:STDOUT:   %false: bool = bool_literal false [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.9c1: <witness> = impl_witness imports.%Copy.impl_witness_table.296 [concrete]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value bool, (%Copy.impl_witness.9c1) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.93a: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [concrete]
// CHECK:STDOUT:   %.41c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.93a, %Copy.facet [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.type: type = fn_type @bool.as.Copy.impl.Op [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op: %bool.as.Copy.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.bound: <bound method> = bound_method %B, %bool.as.Copy.impl.Op [symbolic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.9c3: %bool.as.Copy.impl.Op.type = import_ref Core//prelude/copy, loc{{\d+_\d+}}, loaded [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %Copy.impl_witness_table.296 = impl_witness_table (%Core.import_ref.9c3), @bool.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %And.decl: %And.type = fn_decl @And [concrete = constants.%And] {
// CHECK:STDOUT:     %B.patt.loc4_17.1: %pattern_type.831 = symbolic_binding_pattern B, 0 [symbolic = %B.patt.loc4_17.2 (constants.%B.patt)]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc4_28.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc4_28.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc4_28.2: Core.Form = init_form %.loc4_28.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %.loc4_19.1: type = splice_block %.loc4_19.2 [concrete = bool] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc4_19.2: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %B.loc4_17.2: bool = symbolic_binding B, 0 [symbolic = %B.loc4_17.1 (constants.%B)]
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param0
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @And(%B.loc4_17.2: bool) {
// CHECK:STDOUT:   %B.patt.loc4_17.2: %pattern_type.831 = symbolic_binding_pattern B, 0 [symbolic = %B.patt.loc4_17.2 (constants.%B.patt)]
// CHECK:STDOUT:   %B.loc4_17.1: bool = symbolic_binding B, 0 [symbolic = %B.loc4_17.1 (constants.%B)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.bound: <bound method> = bound_method %B.loc4_17.1, constants.%bool.as.Copy.impl.Op [symbolic = %bool.as.Copy.impl.Op.bound (constants.%bool.as.Copy.impl.Op.bound)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn() -> out %return.param: bool {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %true: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:     %false: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:     if %true br !and.rhs else br !and.result(%false)
// CHECK:STDOUT:
// CHECK:STDOUT:   !and.rhs:
// CHECK:STDOUT:     %B.ref: bool = name_ref B, %B.loc4_17.2 [symbolic = %B.loc4_17.1 (constants.%B)]
// CHECK:STDOUT:     br !and.result(%B.ref)
// CHECK:STDOUT:
// CHECK:STDOUT:   !and.result:
// CHECK:STDOUT:     %.loc4_47: bool = block_arg !and.result [symbolic = %B.loc4_17.1 (constants.%B)]
// CHECK:STDOUT:     %impl.elem0: %.41c = impl_witness_access constants.%Copy.impl_witness.9c1, element0 [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:     %bound_method: <bound method> = bound_method %.loc4_47, %impl.elem0 [symbolic = %bool.as.Copy.impl.Op.bound (constants.%bool.as.Copy.impl.Op.bound)]
// CHECK:STDOUT:     %bool.as.Copy.impl.Op.call: init bool = call %bound_method(%.loc4_47) [symbolic = %B.loc4_17.1 (constants.%B)]
// CHECK:STDOUT:     return %bool.as.Copy.impl.Op.call
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @And(constants.%B) {
// CHECK:STDOUT:   %B.patt.loc4_17.2 => constants.%B.patt
// CHECK:STDOUT:   %B.loc4_17.1 => constants.%B
// CHECK:STDOUT: }
// CHECK:STDOUT:
