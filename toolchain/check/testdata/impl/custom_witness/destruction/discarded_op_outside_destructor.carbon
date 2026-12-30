// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/none.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/impl/custom_witness/destruction/discarded_op_outside_destructor.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/impl/custom_witness/destruction/discarded_op_outside_destructor.carbon

package Core library "[[@TEST_NAME]]";

interface SubobjectDestroy { fn Op(ref self); }
interface DestroyImpl { fn Op(ref self); }
interface TrivialDestroyImpl {}

alias Unit = ();
impl Unit as DestroyImpl {
  fn Op(unused ref self) {}
}

// Return the initializer directly. There is no discarded call here.
fn SelfDestruct[T: DestroyImpl](ref t: T) -> () {
  return t.(DestroyImpl.Op)();
}

// This independent caller must clean up its discarded result exactly once.
fn Invoke[T: DestroyImpl](ref t: T) {
  //@dump-sem-ir-begin
  t.(DestroyImpl.Op)();
  //@dump-sem-ir-end
}

// CHECK:STDOUT: --- discarded_op_outside_destructor.carbon = $discarded_op_outside_destructor
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %DestroyImpl.assoc_type: type = assoc_entity_type @DestroyImpl [concrete]
// CHECK:STDOUT:   %assoc0.7e5: %DestroyImpl.assoc_type = assoc_entity element0, @DestroyImpl.WithSelf.%DestroyImpl.WithSelf.Op.decl [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness: <witness> = impl_witness @empty_tuple.type.as.DestroyImpl.impl.%DestroyImpl.impl_witness_table [concrete]
// CHECK:STDOUT:   %DestroyImpl.facet: %DestroyImpl.type = facet_value %empty_tuple.type, (%DestroyImpl.impl_witness) [concrete]
// CHECK:STDOUT:   %pattern_type.174: type = pattern_type %DestroyImpl.type [concrete]
// CHECK:STDOUT:   %T.patt: %pattern_type.174 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T: %DestroyImpl.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type: type = facet_access_type %T [symbolic]
// CHECK:STDOUT:   %pattern_type.7a2b79.2: type = pattern_type %T.as_type [symbolic]
// CHECK:STDOUT:   %t.param_patt.01d: %pattern_type.7a2b79.2 = ref_param_pattern [symbolic]
// CHECK:STDOUT:   %t.patt.f0a: %pattern_type.7a2b79.2 = wrapper_binding_pattern t, %t.param_patt.01d [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness: <witness> = lookup_impl_witness %T, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.38ef0b.2: type = fn_type @DestroyImpl.WithSelf.Op, @DestroyImpl.WithSelf(%T) [symbolic]
// CHECK:STDOUT:   %.7c0: type = fn_type_with_self_type %DestroyImpl.WithSelf.Op.type.38ef0b.2, %T [symbolic]
// CHECK:STDOUT:   %impl.elem0: %.7c0 = impl_witness_access %DestroyImpl.lookup_impl_witness, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn: <specific function> = specific_impl_function %impl.elem0, @DestroyImpl.WithSelf.Op(%T) [symbolic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Invoke(%T.loc30_12.2: %DestroyImpl.type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type: type = fn_type @DestroyImpl.WithSelf.Op, @DestroyImpl.WithSelf(%T.loc30_12.1) [symbolic = %DestroyImpl.WithSelf.Op.type (constants.%DestroyImpl.WithSelf.Op.type.38ef0b.2)]
// CHECK:STDOUT:   %.loc32_4: type = fn_type_with_self_type %DestroyImpl.WithSelf.Op.type, %T.loc30_12.1 [symbolic = %.loc32_4 (constants.%.7c0)]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc30_12.1, @DestroyImpl [symbolic = %DestroyImpl.lookup_impl_witness (constants.%DestroyImpl.lookup_impl_witness)]
// CHECK:STDOUT:   %impl.elem0.loc32_4.2: @Invoke.%.loc32_4 (%.7c0) = impl_witness_access %DestroyImpl.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc32_4.2 (constants.%impl.elem0)]
// CHECK:STDOUT:   %specific_impl_fn.loc32_4.2: <specific function> = specific_impl_function %impl.elem0.loc32_4.2, @DestroyImpl.WithSelf.Op(%T.loc30_12.1) [symbolic = %specific_impl_fn.loc32_4.2 (constants.%specific_impl_fn)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%t.param: ref @Invoke.%T.as_type.loc30_34.1 (%T.as_type)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %t.ref: ref @Invoke.%T.as_type.loc30_34.1 (%T.as_type) = name_ref t, %t
// CHECK:STDOUT:     %DestroyImpl.ref.loc32: type = name_ref DestroyImpl, file.%DestroyImpl.decl [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:     %Op.ref: %DestroyImpl.assoc_type = name_ref Op, @DestroyImpl.WithSelf.%assoc0 [concrete = constants.%assoc0.7e5]
// CHECK:STDOUT:     %impl.elem0.loc32_4.1: @Invoke.%.loc32_4 (%.7c0) = impl_witness_access constants.%DestroyImpl.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc32_4.2 (constants.%impl.elem0)]
// CHECK:STDOUT:     %bound_method.loc32_4: <bound method> = bound_method %t.ref, %impl.elem0.loc32_4.1
// CHECK:STDOUT:     %specific_impl_fn.loc32_4.1: <specific function> = specific_impl_function %impl.elem0.loc32_4.1, @DestroyImpl.WithSelf.Op(constants.%T) [symbolic = %specific_impl_fn.loc32_4.2 (constants.%specific_impl_fn)]
// CHECK:STDOUT:     %bound_method.loc32_22: <bound method> = bound_method %t.ref, %specific_impl_fn.loc32_4.1
// CHECK:STDOUT:     %DestroyImpl.WithSelf.Op.call: init %empty_tuple.type = call %bound_method.loc32_22(%t.ref)
// CHECK:STDOUT:     %.loc32_22.1: ref %empty_tuple.type = temporary_storage
// CHECK:STDOUT:     %.loc32_22.2: ref %empty_tuple.type = temporary %.loc32_22.1, %DestroyImpl.WithSelf.Op.call
// CHECK:STDOUT:     %DestroyImpl.facet.loc32_22.1: %DestroyImpl.type = facet_value constants.%empty_tuple.type, (constants.%DestroyImpl.impl_witness) [concrete = constants.%DestroyImpl.facet]
// CHECK:STDOUT:     %.loc32_22.3: %DestroyImpl.type = converted constants.%empty_tuple.type, %DestroyImpl.facet.loc32_22.1 [concrete = constants.%DestroyImpl.facet]
// CHECK:STDOUT:     %DestroyImpl.facet.loc32_22.2: %DestroyImpl.type = facet_value constants.%empty_tuple.type, (constants.%DestroyImpl.impl_witness) [concrete = constants.%DestroyImpl.facet]
// CHECK:STDOUT:     %.loc32_22.4: %DestroyImpl.type = converted constants.%empty_tuple.type, %DestroyImpl.facet.loc32_22.2 [concrete = constants.%DestroyImpl.facet]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc32_22.2)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc32(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Invoke(constants.%T) {
// CHECK:STDOUT:   %T.patt.loc30_12.2 => constants.%T.patt
// CHECK:STDOUT:   %T.loc30_12.1 => constants.%T
// CHECK:STDOUT:   %T.as_type.loc30_34.1 => constants.%T.as_type
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.7a2b79.2
// CHECK:STDOUT:   %t.param_patt.loc30_32.2 => constants.%t.param_patt.01d
// CHECK:STDOUT:   %t.patt.loc30_32.2 => constants.%t.patt.f0a
// CHECK:STDOUT: }
// CHECK:STDOUT:
