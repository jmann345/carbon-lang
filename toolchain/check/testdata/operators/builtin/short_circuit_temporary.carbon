// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/primitives.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/operators/builtin/short_circuit_temporary.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/operators/builtin/short_circuit_temporary.carbon

class C {
  var b: bool;

  impl as Core.DestroyImpl {
    fn Op(unused ref self) {}
  }
}

fn Make(b: bool) -> C { return {.b = b}; }

// Short-circuiting skips both `Make` and the member read. When the
// right-hand operand runs, it saves the temporary's address and sets
// its live flag. After the paths meet, the cleanup checks the flag
// before reading the address and destroying the temporary.
//@dump-sem-ir-begin
fn And(c: bool) -> bool {
  return c and Make(true).b;
}

fn Or(c: bool) -> bool {
  return c or Make(false).b;
}
//@dump-sem-ir-end

// CHECK:STDOUT: --- short_circuit_temporary.carbon = $short_circuit_temporary
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %C.elem: type = unbound_element_type %C, bool [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.2bd: <witness> = impl_witness @C.as.DestroyImpl.impl.%DestroyImpl.impl_witness_table [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Make.type: type = fn_type @Make [concrete]
// CHECK:STDOUT:   %Make: %Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.d17: <witness> = impl_witness imports.%Copy.impl_witness_table.99c [concrete]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value bool, (%Copy.impl_witness.d17) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.8ad: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [concrete]
// CHECK:STDOUT:   %.690: type = fn_type_with_self_type %Copy.WithSelf.Op.type.8ad, %Copy.facet [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.type: type = fn_type @bool.as.Copy.impl.Op [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op: %bool.as.Copy.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %return.param_patt.5a1: %pattern_type.831 = out_param_pattern [concrete]
// CHECK:STDOUT:   %.f34: Core.Form = init_form bool [concrete]
// CHECK:STDOUT:   %c.param_patt: %pattern_type.831 = value_param_pattern [concrete]
// CHECK:STDOUT:   %c.patt: %pattern_type.831 = wrapper_binding_pattern c, %c.param_patt [concrete]
// CHECK:STDOUT:   %return.patt.c0c: %pattern_type.831 = return_slot_pattern %return.param_patt.5a1, bool [concrete]
// CHECK:STDOUT:   %And.type: type = fn_type @And [concrete]
// CHECK:STDOUT:   %And: %And.type = struct_value () [concrete]
// CHECK:STDOUT:   %false: bool = bool_literal false [concrete]
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc29_25.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %ptr.6b6: type = ptr_type %C [concrete]
// CHECK:STDOUT:   %Destroy.facet: %Destroy.type = facet_value %C, (%DestroyImpl.impl_witness.2bd, %custom_witness.d60edf.2) [concrete]
// CHECK:STDOUT:   %Or.type: type = fn_type @Or [concrete]
// CHECK:STDOUT:   %Or: %Or.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.613: %bool.as.Copy.impl.Op.type = import_ref Core//prelude/parts/copy, loc{{\d+_\d+}}, loaded [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %Copy.impl_witness_table.99c = impl_witness_table (%Core.import_ref.613), @bool.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %And.decl: %And.type = fn_decl @And [concrete = constants.%And] {
// CHECK:STDOUT:     %c.param_patt: %pattern_type.831 = value_param_pattern [concrete = constants.%c.param_patt]
// CHECK:STDOUT:     %c.patt: %pattern_type.831 = wrapper_binding_pattern c, %c.param_patt [concrete = constants.%c.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc28_20.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc28_20.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc28_20.2: Core.Form = init_form %.loc28_20.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %c.param: bool = value_param call_param0
// CHECK:STDOUT:     %.loc28_11: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %c: bool = wrapper_binding c, %c.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param1
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Or.decl: %Or.type = fn_decl @Or [concrete = constants.%Or] {
// CHECK:STDOUT:     %c.param_patt: %pattern_type.831 = value_param_pattern [concrete = constants.%c.param_patt]
// CHECK:STDOUT:     %c.patt: %pattern_type.831 = wrapper_binding_pattern c, %c.param_patt [concrete = constants.%c.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc32_19.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc32_19.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc32_19.2: Core.Form = init_form %.loc32_19.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %c.param: bool = value_param call_param0
// CHECK:STDOUT:     %.loc32_10: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %c: bool = wrapper_binding c, %c.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param1
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @And(%c.param: bool) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %c.ref: bool = name_ref c, %c
// CHECK:STDOUT:   %false.loc29_12: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:   %.loc29_25.1: ref bool = temporary_storage
// CHECK:STDOUT:   %.loc29_25.2: ref %ptr.6b6 = temporary_storage
// CHECK:STDOUT:   %false.loc29_25: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:   assign %.loc29_25.1, %false.loc29_25
// CHECK:STDOUT:   if %c.ref br !and.rhs else br !and.result(%false.loc29_12)
// CHECK:STDOUT:
// CHECK:STDOUT: !and.rhs:
// CHECK:STDOUT:   %Make.ref: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:   %true.loc29_21: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:   %.loc29_25.3: ref %C = temporary_storage
// CHECK:STDOUT:   %Make.call: init %C to %.loc29_25.3 = call %Make.ref(%true.loc29_21)
// CHECK:STDOUT:   %b.ref: %C.elem = name_ref b, @C.%field_decl [concrete = @C.%field_decl]
// CHECK:STDOUT:   %.loc29_25.4: ref %C = temporary %.loc29_25.3, %Make.call
// CHECK:STDOUT:   %.loc29_26.1: ref bool = class_element_access %.loc29_25.4, element0
// CHECK:STDOUT:   %.loc29_26.2: bool = acquire_value %.loc29_26.1
// CHECK:STDOUT:   %addr: %ptr.6b6 = addr_of %.loc29_25.4
// CHECK:STDOUT:   assign %.loc29_25.2, %addr
// CHECK:STDOUT:   %true.loc29_25: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:   assign %.loc29_25.1, %true.loc29_25
// CHECK:STDOUT:   br !and.result(%.loc29_26.2)
// CHECK:STDOUT:
// CHECK:STDOUT: !and.result:
// CHECK:STDOUT:   %.loc29_12.1: bool = block_arg !and.result
// CHECK:STDOUT:   %impl.elem0: %.690 = impl_witness_access constants.%Copy.impl_witness.d17, element0 [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %.loc29_12.1, %impl.elem0
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.call: init bool = call %bound_method(%.loc29_12.1)
// CHECK:STDOUT:   %.loc29_12.2: bool = acquire_value %.loc29_25.1
// CHECK:STDOUT:   if %.loc29_12.2 br !.loc29_12.1 else br !.loc29_12.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc29_12.1:
// CHECK:STDOUT:   %.loc29_12.3: %ptr.6b6 = acquire_value %.loc29_25.2
// CHECK:STDOUT:   %.loc29_25.5: ref %C = deref %.loc29_12.3
// CHECK:STDOUT:   %Destroy.facet.loc29_25.1: %Destroy.type = facet_value constants.%C, (constants.%DestroyImpl.impl_witness.2bd, constants.%custom_witness.d60edf.2) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc29_25.6: %Destroy.type = converted constants.%C, %Destroy.facet.loc29_25.1 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %Destroy.facet.loc29_25.2: %Destroy.type = facet_value constants.%C, (constants.%DestroyImpl.impl_witness.2bd, constants.%custom_witness.d60edf.2) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc29_25.7: %Destroy.type = converted constants.%C, %Destroy.facet.loc29_25.2 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc29_25.5)
// CHECK:STDOUT:   br !.loc29_12.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc29_12.2:
// CHECK:STDOUT:   return %bool.as.Copy.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc29_25.1(%self.param: ref bool) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc29(%self.param: ref bool) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc29_25.2(%self.param: ref %C) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Or(%c.param: bool) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %c.ref: bool = name_ref c, %c
// CHECK:STDOUT:   %.loc33_12.1: bool = not %c.ref
// CHECK:STDOUT:   %true.loc33_12: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:   %.loc33_25.1: ref bool = temporary_storage
// CHECK:STDOUT:   %.loc33_25.2: ref %ptr.6b6 = temporary_storage
// CHECK:STDOUT:   %false.loc33_25: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:   assign %.loc33_25.1, %false.loc33_25
// CHECK:STDOUT:   if %.loc33_12.1 br !or.rhs else br !or.result(%true.loc33_12)
// CHECK:STDOUT:
// CHECK:STDOUT: !or.rhs:
// CHECK:STDOUT:   %Make.ref: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:   %false.loc33_20: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:   %.loc33_25.3: ref %C = temporary_storage
// CHECK:STDOUT:   %Make.call: init %C to %.loc33_25.3 = call %Make.ref(%false.loc33_20)
// CHECK:STDOUT:   %b.ref: %C.elem = name_ref b, @C.%field_decl [concrete = @C.%field_decl]
// CHECK:STDOUT:   %.loc33_25.4: ref %C = temporary %.loc33_25.3, %Make.call
// CHECK:STDOUT:   %.loc33_26.1: ref bool = class_element_access %.loc33_25.4, element0
// CHECK:STDOUT:   %.loc33_26.2: bool = acquire_value %.loc33_26.1
// CHECK:STDOUT:   %addr: %ptr.6b6 = addr_of %.loc33_25.4
// CHECK:STDOUT:   assign %.loc33_25.2, %addr
// CHECK:STDOUT:   %true.loc33_25: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:   assign %.loc33_25.1, %true.loc33_25
// CHECK:STDOUT:   br !or.result(%.loc33_26.2)
// CHECK:STDOUT:
// CHECK:STDOUT: !or.result:
// CHECK:STDOUT:   %.loc33_12.2: bool = block_arg !or.result
// CHECK:STDOUT:   %impl.elem0: %.690 = impl_witness_access constants.%Copy.impl_witness.d17, element0 [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %.loc33_12.2, %impl.elem0
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.call: init bool = call %bound_method(%.loc33_12.2)
// CHECK:STDOUT:   %.loc33_12.3: bool = acquire_value %.loc33_25.1
// CHECK:STDOUT:   if %.loc33_12.3 br !.loc33_12.1 else br !.loc33_12.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc33_12.1:
// CHECK:STDOUT:   %.loc33_12.4: %ptr.6b6 = acquire_value %.loc33_25.2
// CHECK:STDOUT:   %.loc33_25.5: ref %C = deref %.loc33_12.4
// CHECK:STDOUT:   %Destroy.facet.loc33_25.1: %Destroy.type = facet_value constants.%C, (constants.%DestroyImpl.impl_witness.2bd, constants.%custom_witness.d60edf.2) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc33_25.6: %Destroy.type = converted constants.%C, %Destroy.facet.loc33_25.1 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %Destroy.facet.loc33_25.2: %Destroy.type = facet_value constants.%C, (constants.%DestroyImpl.impl_witness.2bd, constants.%custom_witness.d60edf.2) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc33_25.7: %Destroy.type = converted constants.%C, %Destroy.facet.loc33_25.2 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc33_25.5)
// CHECK:STDOUT:   br !.loc33_12.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc33_12.2:
// CHECK:STDOUT:   return %bool.as.Copy.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
