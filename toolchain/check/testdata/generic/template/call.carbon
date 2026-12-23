// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/destroy.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/generic/template/call.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/generic/template/call.carbon

// --- dependent_call_nonconst_arg.carbon
library "[[@TEST_NAME]]";

class X {}
class Y {}
fn F[template G: type](H: G, x: X) {
  H(x);
}
fn TakeX(unused x: X) {}

fn GoodCall(x: X) { F(TakeX, x); }

// --- dependent_call_two_callees.carbon
library "[[@TEST_NAME]]";

class X {}
fn F[template G: type](H: G, x: X) {
  H(x);
}
fn TakeX(unused x: X) {}
fn AlsoTakeX(unused x: X) {}

fn GoodCalls(x: X) {
  F(TakeX, x);
  F(AlsoTakeX, x);
}

// --- dependent_call_struct_literal_arg_with_field_default.carbon
library "[[@TEST_NAME]]";

class D {
  var a: ();
  var b: () = ();
}
class K {
  fn Take(unused d: D) {}
}
fn F(template T: type) {
  T.Take({.a = ()});
}

fn GoodCall() { F(K); }

// --- dependent_call_method_of_generic_object.carbon
library "[[@TEST_NAME]]";

class V(T: type) {
  fn Take[template U: type](unused ref self, unused x: U) {}
}

// The type of `v` and the function `Take` depend on `T`, so in each specific the
// call binds the function of that specific to the object of that specific.
fn CallTake[T: type, template U: type](ref v: V(T), x: U) {
  //@dump-sem-ir-begin
  v.Take(x);
  //@dump-sem-ir-end
}

class X {}

fn GoodCall(ref v: V(X), x: X) {
  CallTake(ref v, x);
}

// CHECK:STDOUT: --- dependent_call_method_of_generic_object.carbon = $dependent_call_method_of_generic_object
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %V.ad6: type = class_type @V, @V(%T) [symbolic]
// CHECK:STDOUT:   %U.patt: %pattern_type.e48 = symbolic_binding_pattern U, 1, template [template]
// CHECK:STDOUT:   %U: type = symbolic_binding U, 1, template [template]
// CHECK:STDOUT:   %pattern_type.e90: type = pattern_type %V.ad6 [symbolic]
// CHECK:STDOUT:   %pattern_type.946: type = pattern_type %U [template]
// CHECK:STDOUT:   %x.param_patt.175: %pattern_type.946 = value_param_pattern [template]
// CHECK:STDOUT:   %V.Take.type.45f: type = fn_type @V.Take, @V(%T) [symbolic]
// CHECK:STDOUT:   %V.Take.2f0: %V.Take.type.45f = struct_value () [symbolic]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type.357: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %v.param_patt.79e: %pattern_type.e90 = ref_param_pattern [symbolic]
// CHECK:STDOUT:   %v.patt.c6c: %pattern_type.e90 = wrapper_binding_pattern v, %v.param_patt.79e [symbolic]
// CHECK:STDOUT:   %x.patt.2cee26.2: %pattern_type.946 = wrapper_binding_pattern x, %x.param_patt.175 [template]
// CHECK:STDOUT:   %.ec3: type = type_of_inst @CallTake.%.loc11_11.5 [template]
// CHECK:STDOUT:   %.b88: %.ec3 = splice_inst @CallTake.%.loc11_11.5 [template]
// CHECK:STDOUT:   %require_complete.6c6: <witness> = require_complete_type %.ec3 [template]
// CHECK:STDOUT:   %.e4a: %.ec3 = splice_inst @CallTake.%.loc11_11.8 [template]
// CHECK:STDOUT:   %.d59: %empty_tuple.type = splice_inst @CallTake.%.loc11_11.10 [template]
// CHECK:STDOUT:   %X: type = class_type @X [concrete]
// CHECK:STDOUT:   %V.20d: type = class_type @V, @V(%X) [concrete]
// CHECK:STDOUT:   %pattern_type.503: type = pattern_type %V.20d [concrete]
// CHECK:STDOUT:   %v.param_patt.bc3: %pattern_type.503 = ref_param_pattern [concrete]
// CHECK:STDOUT:   %v.patt.ca7: %pattern_type.503 = wrapper_binding_pattern v, %v.param_patt.bc3 [concrete]
// CHECK:STDOUT:   %pattern_type.6cb: type = pattern_type %X [concrete]
// CHECK:STDOUT:   %x.param_patt.5e8: %pattern_type.6cb = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.8c7e28.1: %pattern_type.6cb = wrapper_binding_pattern x, %x.param_patt.5e8 [concrete]
// CHECK:STDOUT:   %V.Take.type.977: type = fn_type @V.Take, @V(%X) [concrete]
// CHECK:STDOUT:   %V.Take.cd9: %V.Take.type.977 = struct_value () [concrete]
// CHECK:STDOUT:   %V.Take.specific_fn.434: <specific function> = specific_function %V.Take.cd9, @V.Take(%X, %X) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.0ed: init %empty_tuple.type = splice_block %V.Take.call {
// CHECK:STDOUT:       %.9ae: ref %V.20d = specific_inst @CallTake.%v.ref, @CallTake(%X, %X)
// CHECK:STDOUT:       %.a8f: %V.Take.type.977 = specific_inst @CallTake.%Take.ref, @CallTake(%X, %X) [concrete = %V.Take.cd9]
// CHECK:STDOUT:       %V.Take.bound: <bound method> = bound_method %.9ae, %.a8f
// CHECK:STDOUT:       %.a1f: %X = specific_inst @CallTake.%x.ref, @CallTake(%X, %X)
// CHECK:STDOUT:       %V.Take.specific_fn.65c: <specific function> = specific_function %.a8f, @V.Take(%X, %X) [concrete = %V.Take.specific_fn.434]
// CHECK:STDOUT:       %bound_method: <bound method> = bound_method %.9ae, %V.Take.specific_fn.65c
// CHECK:STDOUT:       %V.Take.call: init %empty_tuple.type = call %bound_method(%.9ae, %.a1f)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %complete_type.782: <witness> = complete_type_witness %empty_tuple.type [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.04d: init %empty_tuple.type = splice_block %.0ed {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @CallTake(%T.loc9_14.2: type, %U.loc9_32.2: type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %V.Take.type: type = fn_type @V.Take, @V(%T.loc9_14.1) [symbolic = %V.Take.type (constants.%V.Take.type.45f)]
// CHECK:STDOUT:   %V.Take: @CallTake.%V.Take.type (%V.Take.type.45f) = struct_value () [symbolic = %V.Take (constants.%V.Take.2f0)]
// CHECK:STDOUT:   %.loc11_11.5: <instruction> = call_action (%V.Take.bound, %x.ref), false [template]
// CHECK:STDOUT:   %.loc11_11.6: type = type_of_inst %.loc11_11.5 [template = %.loc11_11.6 (constants.%.ec3)]
// CHECK:STDOUT:   %.loc11_11.7: @CallTake.%.loc11_11.6 (%.ec3) = splice_inst %.loc11_11.5 [template = %.loc11_11.7 (constants.%.b88)]
// CHECK:STDOUT:   %require_complete.loc11: <witness> = require_complete_type %.loc11_11.6 [template = %require_complete.loc11 (constants.%require_complete.6c6)]
// CHECK:STDOUT:   %.loc11_11.8: <instruction> = convert_to_category_action %.loc11_11.2, discarded [template]
// CHECK:STDOUT:   %.loc11_11.9: @CallTake.%.loc11_11.6 (%.ec3) = splice_inst %.loc11_11.8 [template = %.loc11_11.9 (constants.%.e4a)]
// CHECK:STDOUT:   %.loc11_11.10: <instruction> = destroy_temporaries_action (%.loc11_11.8, %.loc11_11.5), invalid [template]
// CHECK:STDOUT:   %.loc11_11.11: %empty_tuple.type = splice_inst %.loc11_11.10 [template = %.loc11_11.11 (constants.%.d59)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%v.param: ref @CallTake.%V.loc9_50.1 (%V.ad6), %x.param: @CallTake.%U.loc9_32.1 (%U)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %v.ref: ref @CallTake.%V.loc9_50.1 (%V.ad6) = name_ref v, %v
// CHECK:STDOUT:     %.loc11_4: @CallTake.%V.Take.type (%V.Take.type.45f) = specific_constant @V.%V.Take.decl, @V(constants.%T) [symbolic = %V.Take (constants.%V.Take.2f0)]
// CHECK:STDOUT:     %Take.ref: @CallTake.%V.Take.type (%V.Take.type.45f) = name_ref Take, %.loc11_4 [symbolic = %V.Take (constants.%V.Take.2f0)]
// CHECK:STDOUT:     %V.Take.bound: <bound method> = bound_method %v.ref, %Take.ref
// CHECK:STDOUT:     %x.ref: @CallTake.%U.loc9_32.1 (%U) = name_ref x, %x
// CHECK:STDOUT:     %.loc11_11.1: type = type_of_inst %.loc11_11.5 [template = %.loc11_11.6 (constants.%.ec3)]
// CHECK:STDOUT:     %.loc11_11.2: @CallTake.%.loc11_11.6 (%.ec3) = splice_inst %.loc11_11.5 [template = %.loc11_11.7 (constants.%.b88)]
// CHECK:STDOUT:     %.loc11_11.3: @CallTake.%.loc11_11.6 (%.ec3) = splice_inst %.loc11_11.8 [template = %.loc11_11.9 (constants.%.e4a)]
// CHECK:STDOUT:     %.loc11_11.4: %empty_tuple.type = splice_inst %.loc11_11.10 [template = %.loc11_11.11 (constants.%.d59)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @CallTake(constants.%T, constants.%U) {
// CHECK:STDOUT:   %T.patt.loc9_14.2 => constants.%T.patt
// CHECK:STDOUT:   %T.loc9_14.1 => constants.%T
// CHECK:STDOUT:   %U.patt.loc9_32.2 => constants.%U.patt
// CHECK:STDOUT:   %U.loc9_32.1 => constants.%U
// CHECK:STDOUT:   %V.loc9_50.1 => constants.%V.ad6
// CHECK:STDOUT:   %pattern_type.loc9_45 => constants.%pattern_type.e90
// CHECK:STDOUT:   %v.param_patt.loc9_45.2 => constants.%v.param_patt.79e
// CHECK:STDOUT:   %v.patt.loc9_45.2 => constants.%v.patt.c6c
// CHECK:STDOUT:   %pattern_type.loc9_54 => constants.%pattern_type.946
// CHECK:STDOUT:   %x.param_patt.loc9_54.2 => constants.%x.param_patt.175
// CHECK:STDOUT:   %x.patt.loc9_54.2 => constants.%x.patt.2cee26.2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @CallTake(constants.%X, constants.%X) {
// CHECK:STDOUT:   %T.patt.loc9_14.2 => constants.%T.patt
// CHECK:STDOUT:   %T.loc9_14.1 => constants.%X
// CHECK:STDOUT:   %U.patt.loc9_32.2 => constants.%U.patt
// CHECK:STDOUT:   %U.loc9_32.1 => constants.%X
// CHECK:STDOUT:   %V.loc9_50.1 => constants.%V.20d
// CHECK:STDOUT:   %pattern_type.loc9_45 => constants.%pattern_type.503
// CHECK:STDOUT:   %v.param_patt.loc9_45.2 => constants.%v.param_patt.bc3
// CHECK:STDOUT:   %v.patt.loc9_45.2 => constants.%v.patt.ca7
// CHECK:STDOUT:   %pattern_type.loc9_54 => constants.%pattern_type.6cb
// CHECK:STDOUT:   %x.param_patt.loc9_54.2 => constants.%x.param_patt.5e8
// CHECK:STDOUT:   %x.patt.loc9_54.2 => constants.%x.patt.8c7e28.1
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc9_45 => constants.%complete_type.357
// CHECK:STDOUT:   %require_complete.loc9_54 => constants.%complete_type.357
// CHECK:STDOUT:   %V.Take.type => constants.%V.Take.type.977
// CHECK:STDOUT:   %V.Take => constants.%V.Take.cd9
// CHECK:STDOUT:   %.loc11_11.5 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc11_11.6 => constants.%empty_tuple.type
// CHECK:STDOUT:   %.loc11_11.7 => <not constant>
// CHECK:STDOUT:   %require_complete.loc11 => constants.%complete_type.782
// CHECK:STDOUT:   %.loc11_11.8 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc11_11.9 => <not constant>
// CHECK:STDOUT:   %.loc11_11.10 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc11_11.11 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
