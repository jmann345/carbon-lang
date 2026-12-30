// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
// EXTRA-ARGS: --dump-sem-ir-ranges=only
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/return/conditional_init_lifetime.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/return/conditional_init_lifetime.carbon

library "[[@TEST_NAME]]";

class C {
  var n: i32;
  impl as Core.Copy { fn Op(self) -> Self { return {.n = self.n}; } }
  impl as Core.DestroyImpl { fn Op(unused ref self) {} }
}

fn Make() -> C { return {.n = 1}; }

// The selected value initializes a separate result before the temporary
// ends. The caller's object remains the caller's.
//@dump-sem-ir-begin
fn Pick(b: bool, other: C) -> C {
  return if b then Make() else other;
}
//@dump-sem-ir-end

// CHECK:STDOUT: --- conditional_init_lifetime.carbon = $conditional_init_lifetime
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.f9f: <witness> = impl_witness @C.as.Copy.impl.%Copy.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.98b: type = pattern_type %C [concrete]
// CHECK:STDOUT:   %.a44: Core.Form = init_form %C [concrete]
// CHECK:STDOUT:   %return.param_patt.89a: %pattern_type.98b = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.e4a: %pattern_type.98b = return_slot_pattern %return.param_patt.89a, %C [concrete]
// CHECK:STDOUT:   %C.as.Copy.impl.Op.type: type = fn_type @C.as.Copy.impl.Op [concrete]
// CHECK:STDOUT:   %C.as.Copy.impl.Op: %C.as.Copy.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %Copy.facet.8c6: %Copy.type = facet_value %C, (%Copy.impl_witness.f9f) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.87d: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.8c6) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.2bd: <witness> = impl_witness @C.as.DestroyImpl.impl.%DestroyImpl.impl_witness_table [concrete]
// CHECK:STDOUT:   %Make.type: type = fn_type @Make [concrete]
// CHECK:STDOUT:   %Make: %Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %b.param_patt: %pattern_type.831 = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt: %pattern_type.831 = wrapper_binding_pattern b, %b.param_patt [concrete]
// CHECK:STDOUT:   %other.param_patt: %pattern_type.98b = value_param_pattern [concrete]
// CHECK:STDOUT:   %other.patt: %pattern_type.98b = wrapper_binding_pattern other, %other.param_patt [concrete]
// CHECK:STDOUT:   %Pick.type: type = fn_type @Pick [concrete]
// CHECK:STDOUT:   %Pick: %Pick.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc28_25.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.3: %SubobjectDestroy.WithSelf.Op.type.2cb159.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %ptr.6b6: type = ptr_type %C [concrete]
// CHECK:STDOUT:   %false: bool = bool_literal false [concrete]
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete]
// CHECK:STDOUT:   %.a25: type = fn_type_with_self_type %Copy.WithSelf.Op.type.87d, %Copy.facet.8c6 [concrete]
// CHECK:STDOUT:   %Destroy.facet: %Destroy.type = facet_value %C, (%DestroyImpl.impl_witness.2bd, %custom_witness.d60edf.3) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Pick.decl: %Pick.type = fn_decl @Pick [concrete = constants.%Pick] {
// CHECK:STDOUT:     %b.param_patt: %pattern_type.831 = value_param_pattern [concrete = constants.%b.param_patt]
// CHECK:STDOUT:     %b.patt: %pattern_type.831 = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt]
// CHECK:STDOUT:     %other.param_patt: %pattern_type.98b = value_param_pattern [concrete = constants.%other.param_patt]
// CHECK:STDOUT:     %other.patt: %pattern_type.98b = wrapper_binding_pattern other, %other.param_patt [concrete = constants.%other.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.98b = out_param_pattern [concrete = constants.%return.param_patt.89a]
// CHECK:STDOUT:     %return.patt: %pattern_type.98b = return_slot_pattern %return.param_patt, %C.ref.loc27_31 [concrete = constants.%return.patt.e4a]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %C.ref.loc27_31: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:     %.loc27_31.2: Core.Form = init_form %C.ref.loc27_31 [concrete = constants.%.a44]
// CHECK:STDOUT:     %b.param: bool = value_param call_param0
// CHECK:STDOUT:     %.loc27_12: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %b: bool = wrapper_binding b, %b.param
// CHECK:STDOUT:     %other.param: %C = value_param call_param1
// CHECK:STDOUT:     %C.ref.loc27_25: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:     %other: %C = wrapper_binding other, %other.param
// CHECK:STDOUT:     %return.param: ref %C = out_param call_param2
// CHECK:STDOUT:     %return: ref %C = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Pick(%b.param: bool, %other.param: %C) -> out %return.param: %C {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %b.ref: bool = name_ref b, %b
// CHECK:STDOUT:   %.loc28_25.1: ref bool = temporary_storage
// CHECK:STDOUT:   %.loc28_25.2: ref %ptr.6b6 = temporary_storage
// CHECK:STDOUT:   %false: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:   assign %.loc28_25.1, %false
// CHECK:STDOUT:   if %b.ref br !if.expr.then else br !if.expr.else
// CHECK:STDOUT:
// CHECK:STDOUT: !if.expr.then:
// CHECK:STDOUT:   %Make.ref: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:   %.loc28_25.3: ref %C = temporary_storage
// CHECK:STDOUT:   %Make.call: init %C to %.loc28_25.3 = call %Make.ref()
// CHECK:STDOUT:   %.loc28_25.4: ref %C = temporary %.loc28_25.3, %Make.call
// CHECK:STDOUT:   %.loc28_25.5: %C = acquire_value %.loc28_25.4
// CHECK:STDOUT:   %addr: %ptr.6b6 = addr_of %.loc28_25.4
// CHECK:STDOUT:   assign %.loc28_25.2, %addr
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:   assign %.loc28_25.1, %true
// CHECK:STDOUT:   br !if.expr.result(%.loc28_25.5)
// CHECK:STDOUT:
// CHECK:STDOUT: !if.expr.else:
// CHECK:STDOUT:   %other.ref: %C = name_ref other, %other
// CHECK:STDOUT:   br !if.expr.result(%other.ref)
// CHECK:STDOUT:
// CHECK:STDOUT: !if.expr.result:
// CHECK:STDOUT:   %.loc28_10: %C = block_arg !if.expr.result
// CHECK:STDOUT:   %impl.elem0: %.a25 = impl_witness_access constants.%Copy.impl_witness.f9f, element0 [concrete = constants.%C.as.Copy.impl.Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %.loc28_10, %impl.elem0
// CHECK:STDOUT:   %.loc27_31.1: ref %C = splice_block %return.param {}
// CHECK:STDOUT:   %C.as.Copy.impl.Op.call: init %C to %.loc27_31.1 = call %bound_method(%.loc28_10)
// CHECK:STDOUT:   %.loc28_15.1: bool = acquire_value %.loc28_25.1
// CHECK:STDOUT:   if %.loc28_15.1 br !.loc28_15.1 else br !.loc28_15.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc28_15.1:
// CHECK:STDOUT:   %.loc28_15.2: %ptr.6b6 = acquire_value %.loc28_25.2
// CHECK:STDOUT:   %.loc28_25.6: ref %C = deref %.loc28_15.2
// CHECK:STDOUT:   %Destroy.facet.loc28_25.1: %Destroy.type = facet_value constants.%C, (constants.%DestroyImpl.impl_witness.2bd, constants.%custom_witness.d60edf.3) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc28_25.7: %Destroy.type = converted constants.%C, %Destroy.facet.loc28_25.1 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %Destroy.facet.loc28_25.2: %Destroy.type = facet_value constants.%C, (constants.%DestroyImpl.impl_witness.2bd, constants.%custom_witness.d60edf.3) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc28_25.8: %Destroy.type = converted constants.%C, %Destroy.facet.loc28_25.2 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc28_25.6)
// CHECK:STDOUT:   br !.loc28_15.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc28_15.2:
// CHECK:STDOUT:   return %C.as.Copy.impl.Op.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc28_25.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc28_25.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc28_25.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc28_25.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc28_25.3(%self.param: ref %C) = "no_op";
// CHECK:STDOUT:
