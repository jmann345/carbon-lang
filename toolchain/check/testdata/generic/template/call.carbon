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

// --- dependent_call_method_of_constant_temporary.carbon
library "[[@TEST_NAME]]";

class C {
  var n: ();
  fn Take[template T: type](unused ref self, unused x: T) {}
  impl as Core.DestroyImpl {
    fn Op(unused ref self) {}
  }
}

// The value of the temporary is a constant. The call and the destructor use the
// `temporary` instruction all the same, because the object is not its value.
fn CallTake[template T: type](x: T) {
  //@dump-sem-ir-begin
  ({.n = ()} as C).Take(x);
  //@dump-sem-ir-end
}

class X {}

fn GoodCall(x: X) {
  CallTake(x);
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
// CHECK:STDOUT:   %V.Take.type.1b9: type = fn_type @V.Take, @V(%T) [symbolic]
// CHECK:STDOUT:   %V.Take.e34: %V.Take.type.1b9 = struct_value () [symbolic]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type.357: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %v.param_patt.79e: %pattern_type.e90 = ref_param_pattern [symbolic]
// CHECK:STDOUT:   %v.patt.c6c: %pattern_type.e90 = wrapper_binding_pattern v, %v.param_patt.79e [symbolic]
// CHECK:STDOUT:   %x.patt.2cee26.2: %pattern_type.946 = wrapper_binding_pattern x, %x.param_patt.175 [template]
// CHECK:STDOUT:   %.b37: type = type_of_inst @CallTake.%.loc11_11.5 [template]
// CHECK:STDOUT:   %.893: %.b37 = splice_inst @CallTake.%.loc11_11.5 [template]
// CHECK:STDOUT:   %require_complete.f72: <witness> = require_complete_type %.b37 [template]
// CHECK:STDOUT:   %.3c3: %.b37 = splice_inst @CallTake.%.loc11_11.8 [template]
// CHECK:STDOUT:   %.75d: %empty_tuple.type = splice_inst @CallTake.%.loc11_11.10 [template]
// CHECK:STDOUT:   %X: type = class_type @X [concrete]
// CHECK:STDOUT:   %V.20d: type = class_type @V, @V(%X) [concrete]
// CHECK:STDOUT:   %pattern_type.503: type = pattern_type %V.20d [concrete]
// CHECK:STDOUT:   %v.param_patt.bc3: %pattern_type.503 = ref_param_pattern [concrete]
// CHECK:STDOUT:   %v.patt.ca7: %pattern_type.503 = wrapper_binding_pattern v, %v.param_patt.bc3 [concrete]
// CHECK:STDOUT:   %pattern_type.6cb: type = pattern_type %X [concrete]
// CHECK:STDOUT:   %x.param_patt.5e8: %pattern_type.6cb = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.8c7e28.1: %pattern_type.6cb = wrapper_binding_pattern x, %x.param_patt.5e8 [concrete]
// CHECK:STDOUT:   %V.Take.type.730: type = fn_type @V.Take, @V(%X) [concrete]
// CHECK:STDOUT:   %V.Take.c09: %V.Take.type.730 = struct_value () [concrete]
// CHECK:STDOUT:   %V.Take.specific_fn.d68: <specific function> = specific_function %V.Take.c09, @V.Take(%X, %X) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.8c4: init %empty_tuple.type = splice_block %V.Take.call {
// CHECK:STDOUT:       %.9ae: ref %V.20d = specific_inst @CallTake.%v.ref, @CallTake(%X, %X)
// CHECK:STDOUT:       %.a77: %V.Take.type.730 = specific_inst @CallTake.%Take.ref, @CallTake(%X, %X) [concrete = %V.Take.c09]
// CHECK:STDOUT:       %V.Take.bound: <bound method> = bound_method %.9ae, %.a77
// CHECK:STDOUT:       %.a1f: %X = specific_inst @CallTake.%x.ref, @CallTake(%X, %X)
// CHECK:STDOUT:       %V.Take.specific_fn.7a8: <specific function> = specific_function %.a77, @V.Take(%X, %X) [concrete = %V.Take.specific_fn.d68]
// CHECK:STDOUT:       %bound_method: <bound method> = bound_method %.9ae, %V.Take.specific_fn.7a8
// CHECK:STDOUT:       %V.Take.call: init %empty_tuple.type = call %bound_method(%.9ae, %.a1f)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %complete_type.782: <witness> = complete_type_witness %empty_tuple.type [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.808: init %empty_tuple.type = splice_block %.8c4 {}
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
// CHECK:STDOUT:   %V.Take.type: type = fn_type @V.Take, @V(%T.loc9_14.1) [symbolic = %V.Take.type (constants.%V.Take.type.1b9)]
// CHECK:STDOUT:   %V.Take: @CallTake.%V.Take.type (%V.Take.type.1b9) = struct_value () [symbolic = %V.Take (constants.%V.Take.e34)]
// CHECK:STDOUT:   %.loc11_11.5: <instruction> = call_action (%V.Take.bound, %x.ref), false [template]
// CHECK:STDOUT:   %.loc11_11.6: type = type_of_inst %.loc11_11.5 [template = %.loc11_11.6 (constants.%.b37)]
// CHECK:STDOUT:   %.loc11_11.7: @CallTake.%.loc11_11.6 (%.b37) = splice_inst %.loc11_11.5 [template = %.loc11_11.7 (constants.%.893)]
// CHECK:STDOUT:   %require_complete.loc11: <witness> = require_complete_type %.loc11_11.6 [template = %require_complete.loc11 (constants.%require_complete.f72)]
// CHECK:STDOUT:   %.loc11_11.8: <instruction> = convert_to_category_action %.loc11_11.2, discarded [template]
// CHECK:STDOUT:   %.loc11_11.9: @CallTake.%.loc11_11.6 (%.b37) = splice_inst %.loc11_11.8 [template = %.loc11_11.9 (constants.%.3c3)]
// CHECK:STDOUT:   %.loc11_11.10: <instruction> = destroy_temporaries_action (%.loc11_11.8, %.loc11_11.5), invalid [template]
// CHECK:STDOUT:   %.loc11_11.11: %empty_tuple.type = splice_inst %.loc11_11.10 [template = %.loc11_11.11 (constants.%.75d)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%v.param: ref @CallTake.%V.loc9_50.1 (%V.ad6), %x.param: @CallTake.%U.loc9_32.1 (%U)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %v.ref: ref @CallTake.%V.loc9_50.1 (%V.ad6) = name_ref v, %v
// CHECK:STDOUT:     %.loc11_4: @CallTake.%V.Take.type (%V.Take.type.1b9) = specific_constant @V.%V.Take.decl, @V(constants.%T) [symbolic = %V.Take (constants.%V.Take.e34)]
// CHECK:STDOUT:     %Take.ref: @CallTake.%V.Take.type (%V.Take.type.1b9) = name_ref Take, %.loc11_4 [symbolic = %V.Take (constants.%V.Take.e34)]
// CHECK:STDOUT:     %V.Take.bound: <bound method> = bound_method %v.ref, %Take.ref
// CHECK:STDOUT:     %x.ref: @CallTake.%U.loc9_32.1 (%U) = name_ref x, %x
// CHECK:STDOUT:     %.loc11_11.1: type = type_of_inst %.loc11_11.5 [template = %.loc11_11.6 (constants.%.b37)]
// CHECK:STDOUT:     %.loc11_11.2: @CallTake.%.loc11_11.6 (%.b37) = splice_inst %.loc11_11.5 [template = %.loc11_11.7 (constants.%.893)]
// CHECK:STDOUT:     %.loc11_11.3: @CallTake.%.loc11_11.6 (%.b37) = splice_inst %.loc11_11.8 [template = %.loc11_11.9 (constants.%.3c3)]
// CHECK:STDOUT:     %.loc11_11.4: %empty_tuple.type = splice_inst %.loc11_11.10 [template = %.loc11_11.11 (constants.%.75d)]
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
// CHECK:STDOUT:   %V.Take.type => constants.%V.Take.type.730
// CHECK:STDOUT:   %V.Take => constants.%V.Take.c09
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
// CHECK:STDOUT: --- dependent_call_method_of_constant_temporary.carbon = $dependent_call_method_of_constant_temporary
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.a4c: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.51d: type = pattern_type %T.67d [template]
// CHECK:STDOUT:   %x.param_patt.91d: %pattern_type.51d = value_param_pattern [template]
// CHECK:STDOUT:   %C.Take.type: type = fn_type @C.Take [concrete]
// CHECK:STDOUT:   %C.Take: %C.Take.type = struct_value () [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.2bd: <witness> = impl_witness @C.as.DestroyImpl.impl.%DestroyImpl.impl_witness_table [concrete]
// CHECK:STDOUT:   %struct_type.n: type = struct_type {.n: %empty_tuple.type} [concrete]
// CHECK:STDOUT:   %x.patt.26065e.2: %pattern_type.51d = wrapper_binding_pattern x, %x.param_patt.91d [template]
// CHECK:STDOUT:   %struct: %struct_type.n = struct_value (%empty_tuple) [concrete]
// CHECK:STDOUT:   %C.val: %C = struct_value (%empty_tuple) [concrete]
// CHECK:STDOUT:   %.96c: ref %C = temporary invalid, %C.val [concrete]
// CHECK:STDOUT:   %C.Take.bound: <bound method> = bound_method %.96c, %C.Take [concrete]
// CHECK:STDOUT:   %.f25: type = type_of_inst @CallTake.%.loc15_26.5 [template]
// CHECK:STDOUT:   %.cf6: %.f25 = splice_inst @CallTake.%.loc15_26.5 [template]
// CHECK:STDOUT:   %require_complete.fac: <witness> = require_complete_type %.f25 [template]
// CHECK:STDOUT:   %.551: %.f25 = splice_inst @CallTake.%.loc15_26.8 [template]
// CHECK:STDOUT:   %.94c: %empty_tuple.type = splice_inst @CallTake.%.loc15_26.10 [template]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %complete_type.782: <witness> = complete_type_witness %empty_tuple.type [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc15_14.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.3: %SubobjectDestroy.WithSelf.Op.type.2cb159.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet: %Destroy.type = facet_value %C, (%DestroyImpl.impl_witness.2bd, %custom_witness.d60edf.3) [concrete]
// CHECK:STDOUT:   %X: type = class_type @X [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type.357: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %pattern_type.6cb: type = pattern_type %X [concrete]
// CHECK:STDOUT:   %x.param_patt.5e8: %pattern_type.6cb = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.8c7e28.1: %pattern_type.6cb = wrapper_binding_pattern x, %x.param_patt.5e8 [concrete]
// CHECK:STDOUT:   %C.Take.specific_fn.615: <specific function> = specific_function %C.Take, @C.Take(%X) [concrete]
// CHECK:STDOUT:   %bound_method.d17: <bound method> = bound_method %.96c, %C.Take.specific_fn.615 [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ef9: init %empty_tuple.type = splice_block %C.Take.call {
// CHECK:STDOUT:       %.7e7: %X = specific_inst @CallTake.%x.ref, @CallTake(%X)
// CHECK:STDOUT:       %C.Take.specific_fn.7fb: <specific function> = specific_function @CallTake.%Take.ref, @C.Take(%X) [concrete = %C.Take.specific_fn.615]
// CHECK:STDOUT:       %bound_method.1a4: <bound method> = bound_method @CallTake.%.loc15_14.2, %C.Take.specific_fn.7fb [concrete = %bound_method.d17]
// CHECK:STDOUT:       %C.Take.call: init %empty_tuple.type = call %bound_method.1a4(@CallTake.%.loc15_14.2, %.7e7)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.fe9: init %empty_tuple.type = splice_block %.ef9 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @CallTake(%T.loc13_23.2: type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %.loc15_26.5: <instruction> = call_action (%C.Take.bound, %x.ref), false [template]
// CHECK:STDOUT:   %.loc15_26.6: type = type_of_inst %.loc15_26.5 [template = %.loc15_26.6 (constants.%.f25)]
// CHECK:STDOUT:   %.loc15_26.7: @CallTake.%.loc15_26.6 (%.f25) = splice_inst %.loc15_26.5 [template = %.loc15_26.7 (constants.%.cf6)]
// CHECK:STDOUT:   %require_complete.loc15: <witness> = require_complete_type %.loc15_26.6 [template = %require_complete.loc15 (constants.%require_complete.fac)]
// CHECK:STDOUT:   %.loc15_26.8: <instruction> = convert_to_category_action %.loc15_26.2, discarded [template]
// CHECK:STDOUT:   %.loc15_26.9: @CallTake.%.loc15_26.6 (%.f25) = splice_inst %.loc15_26.8 [template = %.loc15_26.9 (constants.%.551)]
// CHECK:STDOUT:   %.loc15_26.10: <instruction> = destroy_temporaries_action (%.loc15_26.8, %.loc15_26.5), invalid [template]
// CHECK:STDOUT:   %.loc15_26.11: %empty_tuple.type = splice_inst %.loc15_26.10 [template = %.loc15_26.11 (constants.%.94c)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: @CallTake.%T.loc13_23.1 (%T.67d)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %.loc15_11.1: %empty_tuple.type = tuple_literal () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:     %.loc15_12.1: %struct_type.n = struct_literal (%.loc15_11.1) [concrete = constants.%struct]
// CHECK:STDOUT:     %C.ref: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:     %.loc15_12.2: ref %C = temporary_storage
// CHECK:STDOUT:     %.loc15_12.3: ref %empty_tuple.type = class_element_access %.loc15_12.2, element0
// CHECK:STDOUT:     %.loc15_11.2: init %empty_tuple.type to %.loc15_12.3 = tuple_init () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:     %.loc15_12.4: init %empty_tuple.type = converted %.loc15_11.1, %.loc15_11.2 [concrete = constants.%empty_tuple]
// CHECK:STDOUT:     %.loc15_12.5: init %empty_tuple.type to %.loc15_12.3 = in_place_init %.loc15_12.4 [concrete = constants.%empty_tuple]
// CHECK:STDOUT:     %.loc15_12.6: init %C to %.loc15_12.2 = class_init (%.loc15_12.5) [concrete = constants.%C.val]
// CHECK:STDOUT:     %.loc15_14.1: init %C = converted %.loc15_12.1, %.loc15_12.6 [concrete = constants.%C.val]
// CHECK:STDOUT:     %.loc15_14.2: ref %C = temporary %.loc15_12.2, %.loc15_14.1 [concrete = constants.%.96c]
// CHECK:STDOUT:     %Take.ref: %C.Take.type = name_ref Take, @C.%C.Take.decl [concrete = constants.%C.Take]
// CHECK:STDOUT:     %C.Take.bound: <bound method> = bound_method %.loc15_14.2, %Take.ref [concrete = constants.%C.Take.bound]
// CHECK:STDOUT:     %x.ref: @CallTake.%T.loc13_23.1 (%T.67d) = name_ref x, %x
// CHECK:STDOUT:     %.loc15_26.1: type = type_of_inst %.loc15_26.5 [template = %.loc15_26.6 (constants.%.f25)]
// CHECK:STDOUT:     %.loc15_26.2: @CallTake.%.loc15_26.6 (%.f25) = splice_inst %.loc15_26.5 [template = %.loc15_26.7 (constants.%.cf6)]
// CHECK:STDOUT:     %.loc15_26.3: @CallTake.%.loc15_26.6 (%.f25) = splice_inst %.loc15_26.8 [template = %.loc15_26.9 (constants.%.551)]
// CHECK:STDOUT:     %.loc15_26.4: %empty_tuple.type = splice_inst %.loc15_26.10 [template = %.loc15_26.11 (constants.%.94c)]
// CHECK:STDOUT:     %Destroy.facet.loc15_14.1: %Destroy.type = facet_value constants.%C, (constants.%DestroyImpl.impl_witness.2bd, constants.%custom_witness.d60edf.3) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:     %.loc15_14.3: %Destroy.type = converted constants.%C, %Destroy.facet.loc15_14.1 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:     %Destroy.facet.loc15_14.2: %Destroy.type = facet_value constants.%C, (constants.%DestroyImpl.impl_witness.2bd, constants.%custom_witness.d60edf.3) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:     %.loc15_14.4: %Destroy.type = converted constants.%C, %Destroy.facet.loc15_14.2 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc15_14.2)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_14.1(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_14.2(%self.param: ref %struct_type.n) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_14.3(%self.param: ref %C) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @CallTake(constants.%T.67d) {
// CHECK:STDOUT:   %T.patt.loc13_23.2 => constants.%T.patt.a4c
// CHECK:STDOUT:   %T.loc13_23.1 => constants.%T.67d
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.51d
// CHECK:STDOUT:   %x.param_patt.loc13_32.2 => constants.%x.param_patt.91d
// CHECK:STDOUT:   %x.patt.loc13_32.2 => constants.%x.patt.26065e.2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @CallTake(constants.%X) {
// CHECK:STDOUT:   %T.patt.loc13_23.2 => constants.%T.patt.a4c
// CHECK:STDOUT:   %T.loc13_23.1 => constants.%X
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.6cb
// CHECK:STDOUT:   %x.param_patt.loc13_32.2 => constants.%x.param_patt.5e8
// CHECK:STDOUT:   %x.patt.loc13_32.2 => constants.%x.patt.8c7e28.1
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc13 => constants.%complete_type.357
// CHECK:STDOUT:   %.loc15_26.5 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc15_26.6 => constants.%empty_tuple.type
// CHECK:STDOUT:   %.loc15_26.7 => <not constant>
// CHECK:STDOUT:   %require_complete.loc15 => constants.%complete_type.782
// CHECK:STDOUT:   %.loc15_26.8 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc15_26.9 => <not constant>
// CHECK:STDOUT:   %.loc15_26.10 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc15_26.11 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
