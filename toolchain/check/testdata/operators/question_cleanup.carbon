// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/operators/question_cleanup.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/operators/question_cleanup.carbon

// What each path of `?` destroys (docs/design/error_handling.md, "Semantics and
// desugaring").

// --- break_value_temporary.carbon
library "[[@TEST_NAME]]";

class Error {
  var code: i32;
  impl as Core.DestroyImpl { fn Op(ref self); }
}
impl i32 as Core.ImplicitAs(Error) {
  fn Convert(self) -> Error;
}

class Outcome(E: type) {
  var value: i32;
}
impl Outcome(i32) as Core.Try where .ContinueType = i32 and .BreakType = i32 {
  fn Branch(self) -> Core.ControlFlow(i32, i32);
  fn FromBreak(b: i32) -> Self;
}
impl Outcome(Error) as Core.Try
    where .ContinueType = i32 and .BreakType = Error {
  fn Branch(self) -> Core.ControlFlow(i32, Error);
  fn FromBreak(b: Error) -> Self;
}

// The error is converted to a temporary of type `Error`. Only the break block
// makes it, and only the break block destroys it.
fn Convert(x: Outcome(i32)) -> Outcome(Error) {
  //@dump-sem-ir-begin
  return {.value = x?};
  //@dump-sem-ir-end
}

// CHECK:STDOUT: --- break_value_temporary.carbon = $break_value_temporary
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Error: type = class_type @Error [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.698: <witness> = impl_witness @Error.as.DestroyImpl.impl.%DestroyImpl.impl_witness_table [concrete]
// CHECK:STDOUT:   %struct_type.code: type = struct_type {.code: %i32} [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.714: type = facet_type <@ImplicitAs, @ImplicitAs(%Error)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.962: <witness> = impl_witness @i32.as.ImplicitAs.impl.%ImplicitAs.impl_witness_table [concrete]
// CHECK:STDOUT:   %i32.as.ImplicitAs.impl.Convert.type: type = fn_type @i32.as.ImplicitAs.impl.Convert [concrete]
// CHECK:STDOUT:   %i32.as.ImplicitAs.impl.Convert: %i32.as.ImplicitAs.impl.Convert.type = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.27a: %ImplicitAs.type.714 = facet_value %i32, (%ImplicitAs.impl_witness.962) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.950: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%Error, %ImplicitAs.facet.27a) [concrete]
// CHECK:STDOUT:   %struct_type.value: type = struct_type {.value: %i32} [concrete]
// CHECK:STDOUT:   %Outcome.1a0: type = class_type @Outcome, @Outcome(%i32) [concrete]
// CHECK:STDOUT:   %Try.type: type = facet_type <@Try> [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %u1.builtin: type = int_type unsigned, %int_1.5b8 [concrete]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %Try.impl_witness.7de: <witness> = impl_witness @Outcome.as.Try.impl.fb6.%Try.impl_witness_table [concrete]
// CHECK:STDOUT:   %ControlFlow.dfc: type = class_type @ControlFlow, @ControlFlow(%i32, %i32) [concrete]
// CHECK:STDOUT:   %Outcome.as.Try.impl.Branch.type.be197e.1: type = fn_type @Outcome.as.Try.impl.Branch.loc15 [concrete]
// CHECK:STDOUT:   %Outcome.as.Try.impl.Branch.c90fe9.1: %Outcome.as.Try.impl.Branch.type.be197e.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Try.facet.87d: %Try.type = facet_value %Outcome.1a0, (%Try.impl_witness.7de) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.9aa: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet.87d) [concrete]
// CHECK:STDOUT:   %Outcome.bab: type = class_type @Outcome, @Outcome(%Error) [concrete]
// CHECK:STDOUT:   %Try.impl_witness.c34: <witness> = impl_witness @Outcome.as.Try.impl.f7f.%Try.impl_witness_table [concrete]
// CHECK:STDOUT:   %Outcome.as.Try.impl.FromBreak.type.b1a693.2: type = fn_type @Outcome.as.Try.impl.FromBreak.loc21 [concrete]
// CHECK:STDOUT:   %Outcome.as.Try.impl.FromBreak.0c7ec8.2: %Outcome.as.Try.impl.FromBreak.type.b1a693.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Try.facet.f52: %Try.type = facet_value %Outcome.bab, (%Try.impl_witness.c34) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type.6ff: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Try.facet.f52) [concrete]
// CHECK:STDOUT:   %.794: type = fn_type_with_self_type %Try.WithSelf.Branch.type.9aa, %Try.facet.87d [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %.fbf: type = custom_layout_type {size=4, align=4, .Continue@0: %tuple.type.294, .Break@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.e33: type = struct_type {.discriminant: %u1, .payload: %.fbf} [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.aa2: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.bad: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.b0c(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.9c7: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.bad = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.291: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.9a7, @Core.IntLiteral.as.ImplicitAs.impl.b0c(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.178: %ImplicitAs.type.aa2 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.291) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.6ab: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.178) [concrete]
// CHECK:STDOUT:   %.8e1: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.6ab, %ImplicitAs.facet.178 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.d88: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.b0c(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.761: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.d88 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.761 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.761, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.564: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %EqWith.type.ddb: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.4f4: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.dc4(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.ea9: %UInt.as.EqWith.impl.Equal.type.4f4 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.077: <witness> = impl_witness imports.%EqWith.impl_witness_table.a6f, @UInt.as.EqWith.impl.dc4(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.152: %EqWith.type.ddb = facet_value %u1, (%EqWith.impl_witness.077) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.d99: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.152) [concrete]
// CHECK:STDOUT:   %.de2: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.d99, %EqWith.facet.152 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.ac7: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.dc4(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.c2c: %UInt.as.EqWith.impl.Equal.type.ac7 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.c2c [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.1d6: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.c2c, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.1d9: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.1d6 [concrete]
// CHECK:STDOUT:   %.4fc: type = fn_type_with_self_type %Try.WithSelf.FromBreak.type.6ff, %Try.facet.f52 [concrete]
// CHECK:STDOUT:   %.0b8: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.950, %ImplicitAs.facet.27a [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc28_21.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.4: %SubobjectDestroy.WithSelf.Op.type.6870fd.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet: %Destroy.type = facet_value %Error, (%DestroyImpl.impl_witness.698, %custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.032: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.9dc: %Int.as.Copy.impl.Op.type.032 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.a09: <witness> = impl_witness imports.%Copy.impl_witness_table.d7c, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.b1b: %Copy.type = facet_value %i32, (%Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.c66: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.b1b) [concrete]
// CHECK:STDOUT:   %.0fb: type = fn_type_with_self_type %Copy.WithSelf.Op.type.c66, %Copy.facet.b1b [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.1ce: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.ec0: %Int.as.Copy.impl.Op.type.1ce = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.ec0, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.ac4: @Core.IntLiteral.as.ImplicitAs.impl.b0c.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.bad) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.b0c.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.9c7)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.9a7 = impl_witness_table (%Core.import_ref.ac4), @Core.IntLiteral.as.ImplicitAs.impl.b0c [concrete]
// CHECK:STDOUT:   %Core.import_ref.602: @UInt.as.EqWith.impl.dc4.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.4f4) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.dc4.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.ea9)]
// CHECK:STDOUT:   %Core.import_ref.3bd = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.a6f = impl_witness_table (%Core.import_ref.602, %Core.import_ref.3bd), @UInt.as.EqWith.impl.dc4 [concrete]
// CHECK:STDOUT:   %Core.import_ref.69b: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.032) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.9dc)]
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.69b), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Convert(%x.param: %Outcome.1a0) -> out %return.param: %Outcome.bab {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %x.ref: %Outcome.1a0 = name_ref x, %x
// CHECK:STDOUT:   %impl.elem2: %.794 = impl_witness_access constants.%Try.impl_witness.7de, element2 [concrete = constants.%Outcome.as.Try.impl.Branch.c90fe9.1]
// CHECK:STDOUT:   %bound_method.loc28_21.1: <bound method> = bound_method %x.ref, %impl.elem2
// CHECK:STDOUT:   %.loc28_21.1: ref %ControlFlow.dfc = temporary_storage
// CHECK:STDOUT:   %Outcome.as.Try.impl.Branch.call: init %ControlFlow.dfc to %.loc28_21.1 = call %bound_method.loc28_21.1(%x.ref)
// CHECK:STDOUT:   %.loc28_21.2: ref %ControlFlow.dfc = temporary %.loc28_21.1, %Outcome.as.Try.impl.Branch.call
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc28_21.1: %.8e1 = impl_witness_access constants.%ImplicitAs.impl_witness.291, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.761]
// CHECK:STDOUT:   %bound_method.loc28_21.2: <bound method> = bound_method %int_1, %impl.elem0.loc28_21.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn.loc28_21.1: <specific function> = specific_function %impl.elem0.loc28_21.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc28_21.3: <bound method> = bound_method %int_1, %specific_fn.loc28_21.1 [concrete = constants.%bound_method.564]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u1 = call %bound_method.loc28_21.3(%int_1) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc28_21.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc28_21.4: %u1 = converted %int_1, %.loc28_21.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc28_21.5: ref %u1 = class_element_access %.loc28_21.2, element0
// CHECK:STDOUT:   %impl.elem0.loc28_21.2: %.de2 = impl_witness_access constants.%EqWith.impl_witness.077, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.c2c]
// CHECK:STDOUT:   %bound_method.loc28_21.4: <bound method> = bound_method %.loc28_21.4, %impl.elem0.loc28_21.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc28_21.2: <specific function> = specific_function %impl.elem0.loc28_21.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.1d6]
// CHECK:STDOUT:   %bound_method.loc28_21.5: <bound method> = bound_method %.loc28_21.4, %specific_fn.loc28_21.2 [concrete = constants.%bound_method.1d9]
// CHECK:STDOUT:   %.loc28_21.6: %u1 = acquire_value %.loc28_21.5
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc28_21.5(%.loc28_21.4, %.loc28_21.6)
// CHECK:STDOUT:   %.loc28_21.7: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc28_21.8: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc28_21.7
// CHECK:STDOUT:   if %.loc28_21.8 br !.loc28_21.1 else br !.loc28_21.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc28_21.1:
// CHECK:STDOUT:   %.loc28_21.9: ref %.fbf = class_element_access %.loc28_21.2, element1
// CHECK:STDOUT:   %.loc28_21.10: ref %tuple.type.294 = class_element_access %.loc28_21.9, element1
// CHECK:STDOUT:   %tuple.elem0.loc28_21.1: ref %i32 = tuple_access %.loc28_21.10, element0
// CHECK:STDOUT:   %.loc28_21.11: %i32 = acquire_value %tuple.elem0.loc28_21.1
// CHECK:STDOUT:   %Try.facet: %Try.type = facet_value constants.%Outcome.bab, (constants.%Try.impl_witness.c34) [concrete = constants.%Try.facet.f52]
// CHECK:STDOUT:   %.loc28_21.12: %Try.type = converted constants.%Outcome.bab, %Try.facet [concrete = constants.%Try.facet.f52]
// CHECK:STDOUT:   %impl.elem3: %.4fc = impl_witness_access constants.%Try.impl_witness.c34, element3 [concrete = constants.%Outcome.as.Try.impl.FromBreak.0c7ec8.2]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %impl.elem0.loc28_21.3: %.0b8 = impl_witness_access constants.%ImplicitAs.impl_witness.962, element0 [concrete = constants.%i32.as.ImplicitAs.impl.Convert]
// CHECK:STDOUT:   %bound_method.loc28_21.6: <bound method> = bound_method %.loc28_21.11, %impl.elem0.loc28_21.3
// CHECK:STDOUT:   %.loc28_21.13: ref %Error = temporary_storage
// CHECK:STDOUT:   %i32.as.ImplicitAs.impl.Convert.call: init %Error to %.loc28_21.13 = call %bound_method.loc28_21.6(%.loc28_21.11)
// CHECK:STDOUT:   %.loc28_21.14: init %Error = converted %.loc28_21.11, %i32.as.ImplicitAs.impl.Convert.call
// CHECK:STDOUT:   %.loc28_21.15: ref %Error = temporary %.loc28_21.13, %.loc28_21.14
// CHECK:STDOUT:   %.loc28_21.16: %Error = acquire_value %.loc28_21.15
// CHECK:STDOUT:   %Outcome.as.Try.impl.FromBreak.call: init %Outcome.bab to %.loc26_45.1 = call %impl.elem3(%.loc28_21.16)
// CHECK:STDOUT:   %Destroy.facet.loc28_21.1: %Destroy.type = facet_value constants.%Error, (constants.%DestroyImpl.impl_witness.698, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc28_21.17: %Destroy.type = converted constants.%Error, %Destroy.facet.loc28_21.1 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %Destroy.facet.loc28_21.2: %Destroy.type = facet_value constants.%Error, (constants.%DestroyImpl.impl_witness.698, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc28_21.18: %Destroy.type = converted constants.%Error, %Destroy.facet.loc28_21.2 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc28_21.15)
// CHECK:STDOUT:   return %Outcome.as.Try.impl.FromBreak.call to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc28_21.2:
// CHECK:STDOUT:   %.loc28_21.19: ref %.fbf = class_element_access %.loc28_21.2, element1
// CHECK:STDOUT:   %.loc28_21.20: ref %tuple.type.294 = class_element_access %.loc28_21.19, element0
// CHECK:STDOUT:   %tuple.elem0.loc28_21.2: ref %i32 = tuple_access %.loc28_21.20, element0
// CHECK:STDOUT:   %.loc28_21.21: %i32 = acquire_value %tuple.elem0.loc28_21.2
// CHECK:STDOUT:   %.loc28_22.1: %struct_type.value = struct_literal (%.loc28_21.21)
// CHECK:STDOUT:   %impl.elem0.loc28_21.4: %.0fb = impl_witness_access constants.%Copy.impl_witness.a09, element0 [concrete = constants.%Int.as.Copy.impl.Op.ec0]
// CHECK:STDOUT:   %bound_method.loc28_21.7: <bound method> = bound_method %.loc28_21.21, %impl.elem0.loc28_21.4
// CHECK:STDOUT:   %specific_fn.loc28_21.3: <specific function> = specific_function %impl.elem0.loc28_21.4, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc28_21.8: <bound method> = bound_method %.loc28_21.21, %specific_fn.loc28_21.3
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc28_21.8(%.loc28_21.21)
// CHECK:STDOUT:   %.loc28_22.2: ref %i32 = class_element_access %return.param, element0
// CHECK:STDOUT:   %.loc28_22.3: init %i32 to %.loc28_22.2 = in_place_init %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:   %.loc28_22.4: init %Outcome.bab to %return.param = class_init (%.loc28_22.3)
// CHECK:STDOUT:   %.loc28_23: init %Outcome.bab = converted %.loc28_22.1, %.loc28_22.4
// CHECK:STDOUT:   return %.loc28_23 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc28_21.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc28_21.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc28_21.3(%self.param: ref %struct_type.code) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc28_21.4(%self.param: ref %Error) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc28_21.5(%self.param: ref %u1.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc28_21.6(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc28_21.7(%self.param: ref %tuple.type.294) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc28_21.8(%self.param: ref %.fbf) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc28_21.9(%self.param: ref %struct_type.discriminant.payload.e33) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc28_21.10(%self.param: ref %ControlFlow.dfc) = "no_op";
// CHECK:STDOUT:
