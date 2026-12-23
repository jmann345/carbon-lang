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

// What the early return of `?` destroys: the objects that exist at that point,
// as a `return` written there does (docs/design/error_handling.md, "Semantics
// and desugaring").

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

// --- uninitialized_var.carbon
library "[[@TEST_NAME]]";

class Object {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self); }
}
fn Make(id: i32) -> Object;

// The break block destroys `a` and not `b`, which its `return` leaves
// uninitialized.
fn Var(x: Core.Optional(i32)) -> Core.Optional(i32) {
  //@dump-sem-ir-begin
  var unused a: Object = Make(1);
  var unused b: Object = Make(x?);
  //@dump-sem-ir-end
  return Core.Optional(i32).None();
}

// Neither variable of the pattern is initialized before the whole initializer
// is evaluated.
fn VarTuple(x: Core.Optional(i32)) -> Core.Optional(i32) {
  //@dump-sem-ir-begin
  var (unused a: Object, unused b: Object) = (Make(x?), Make(2));
  //@dump-sem-ir-end
  return Core.Optional(i32).None();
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
// CHECK:STDOUT: --- uninitialized_var.carbon = $uninitialized_var
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Object: type = class_type @Object [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.093: <witness> = impl_witness @Object.as.DestroyImpl.impl.%DestroyImpl.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.bf59: type = pattern_type %Object [concrete]
// CHECK:STDOUT:   %struct_type.id: type = struct_type {.id: %i32} [concrete]
// CHECK:STDOUT:   %Make.type: type = fn_type @Make [concrete]
// CHECK:STDOUT:   %Make: %Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %T.ee8: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.0b9: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.type.f57: type = fn_type @T.as_type.as.OptionalStorage.impl.Get, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.8f0: %T.as_type.as.OptionalStorage.impl.Get.type.f57 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.579: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.6a5: %T.as_type.as.OptionalStorage.impl.Has.type.579 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.type.68f: type = fn_type @T.as_type.as.OptionalStorage.impl.None, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.a87: %T.as_type.as.OptionalStorage.impl.None.type.68f = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.e22: <witness> = lookup_impl_witness %DefaultOptionalStorage.0b9, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.dd6: <witness> = lookup_impl_witness %DefaultOptionalStorage.0b9, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.272: %Destroy.type = facet_value %DefaultOptionalStorage.0b9, (%DestroyImpl.lookup_impl_witness.dd6, %SubobjectDestroy.lookup_impl_witness.e22) [symbolic]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.37b: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.ccd: %T.as_type.as.DestroyImpl.impl.Op.type.37b = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc11_28.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.825: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.6dc: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.825) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.032: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.9dc: %Int.as.Copy.impl.Op.type.032 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.a09: <witness> = impl_witness imports.%Copy.impl_witness_table.d7c, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value.134: %facet_type.130 = facet_value %i32, (%DestroyImpl.impl_witness.6dc, %custom_witness.b80ef6.2, %Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.7e3: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.36f, @T.as_type.as.OptionalStorage.impl(%facet_value.134) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.169: %OptionalStorage.type = facet_value %i32, (%OptionalStorage.impl_witness.7e3) [concrete]
// CHECK:STDOUT:   %Optional.cf0: type = class_type @Optional, @Optional(%OptionalStorage.facet.169) [concrete]
// CHECK:STDOUT:   %a.patt.82bff2.1: %pattern_type.bf59 = ref_binding_pattern a [concrete]
// CHECK:STDOUT:   %a.var_patt: %pattern_type.bf59 = var_pattern %a.patt.82bff2.1 [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.c2c: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.2dc, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.972: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.c2c) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.c2b: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.972) [concrete]
// CHECK:STDOUT:   %.8f2: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.c2b, %ImplicitAs.facet.972 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.c23: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.c23 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.9c8: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.5fc: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1 [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %b.patt.0b5807.1: %pattern_type.bf59 = ref_binding_pattern b [concrete]
// CHECK:STDOUT:   %b.var_patt: %pattern_type.bf59 = var_pattern %b.patt.0b5807.1 [concrete]
// CHECK:STDOUT:   %Try.type: type = facet_type <@Try> [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %u1.builtin: type = int_type unsigned, %int_1.5b8 [concrete]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %facet_type.83d: type = facet_type <@OptionalStorage & @Destroy> [concrete]
// CHECK:STDOUT:   %T.f9f: %facet_type.83d = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.type.3b1: type = fn_type @Optional.as.Try.impl.FromBreak, @Optional.as.Try.impl(%T.f9f) [symbolic]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.21b: %Optional.as.Try.impl.FromBreak.type.3b1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.type.c1c: type = fn_type @Optional.as.Try.impl.Branch, @Optional.as.Try.impl(%T.f9f) [symbolic]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.2f1: %Optional.as.Try.impl.Branch.type.c1c = struct_value () [symbolic]
// CHECK:STDOUT:   %tuple.type.9fb: type = tuple_type (%empty_tuple.type) [concrete]
// CHECK:STDOUT:   %facet_value.7e6: %facet_type.83d = facet_value %i32, (%DestroyImpl.impl_witness.6dc, %OptionalStorage.impl_witness.7e3, %custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %Try.impl_witness.0bb: <witness> = impl_witness imports.%Try.impl_witness_table, @Optional.as.Try.impl(%facet_value.7e6) [concrete]
// CHECK:STDOUT:   %Try.facet: %Try.type = facet_value %Optional.cf0, (%Try.impl_witness.0bb) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.bd1: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type.495: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Try.facet) [concrete]
// CHECK:STDOUT:   %.b27: type = fn_type_with_self_type %Try.WithSelf.Branch.type.bd1, %Try.facet [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.type.ac3: type = fn_type @Optional.as.Try.impl.Branch, @Optional.as.Try.impl(%facet_value.7e6) [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.95a: %Optional.as.Try.impl.Branch.type.ac3 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.type.081: type = fn_type @Optional.as.Try.impl.FromBreak, @Optional.as.Try.impl(%facet_value.7e6) [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.3ee: %Optional.as.Try.impl.FromBreak.type.081 = struct_value () [concrete]
// CHECK:STDOUT:   %ControlFlow.23b: type = class_type @ControlFlow, @ControlFlow(%i32, %empty_tuple.type) [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.specific_fn: <specific function> = specific_function %Optional.as.Try.impl.Branch.95a, @Optional.as.Try.impl.Branch(%facet_value.7e6) [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %.1ec: type = custom_layout_type {size=4, align=4, .Continue@0: %tuple.type.294, .Break@0: %tuple.type.9fb} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.d8d: type = struct_type {.discriminant: %u1, .payload: %.1ec} [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.aa2: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.bad: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.b0c(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.9c7: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.bad = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.291: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.9a7, @Core.IntLiteral.as.ImplicitAs.impl.b0c(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.178: %ImplicitAs.type.aa2 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.291) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.6ab: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.178) [concrete]
// CHECK:STDOUT:   %.8e1: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.6ab, %ImplicitAs.facet.178 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.d88: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.b0c(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.761: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.d88 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.50f: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.761 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.014: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.761, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.564: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.014 [concrete]
// CHECK:STDOUT:   %EqWith.type.ddb: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.4f4: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.dc4(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.ea9: %UInt.as.EqWith.impl.Equal.type.4f4 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.077: <witness> = impl_witness imports.%EqWith.impl_witness_table.a6f, @UInt.as.EqWith.impl.dc4(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.152: %EqWith.type.ddb = facet_value %u1, (%EqWith.impl_witness.077) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.d99: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.152) [concrete]
// CHECK:STDOUT:   %.de23: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.d99, %EqWith.facet.152 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.ac7: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.dc4(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.c2c: %UInt.as.EqWith.impl.Equal.type.ac7 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.c2c [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.1d6: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.c2c, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.1d9: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.1d6 [concrete]
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %.3bb: type = fn_type_with_self_type %Try.WithSelf.FromBreak.type.495, %Try.facet [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.specific_fn: <specific function> = specific_function %Optional.as.Try.impl.FromBreak.3ee, @Optional.as.Try.impl.FromBreak(%facet_value.7e6) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.17: type = fn_type @SubobjectDestroy.WithSelf.Op.loc13_3.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.17: %SubobjectDestroy.WithSelf.Op.type.6870fd.17 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.17: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.17), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.030: %Destroy.type = facet_value %Object, (%DestroyImpl.impl_witness.093, %custom_witness.b80ef6.17) [concrete]
// CHECK:STDOUT:   %a.patt.82bff2.2: %pattern_type.bf59 = ref_binding_pattern a [concrete]
// CHECK:STDOUT:   %b.patt.0b5807.2: %pattern_type.bf59 = ref_binding_pattern b [concrete]
// CHECK:STDOUT:   %tuple.type.19b: type = tuple_type (%Object, %Object) [concrete]
// CHECK:STDOUT:   %pattern_type.4a4: type = pattern_type %tuple.type.19b [concrete]
// CHECK:STDOUT:   %.bb9: %pattern_type.4a4 = tuple_pattern (%a.patt.82bff2.2, %b.patt.0b5807.2) [concrete]
// CHECK:STDOUT:   %.var_patt: %pattern_type.4a4 = var_pattern %.bb9 [concrete]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.b8c: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66 [concrete]
// CHECK:STDOUT:   %bound_method.54c: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1 [concrete]
// CHECK:STDOUT:   %int_2.2e0: %i32 = int_value 2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.18: type = fn_type @SubobjectDestroy.WithSelf.Op.loc23 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.18: %SubobjectDestroy.WithSelf.Op.type.6870fd.18 = struct_value () [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.18: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.18), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.f3b: %SubobjectDestroy.type = facet_value %tuple.type.19b, (%custom_witness.b80ef6.18) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.439: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.f3b) [concrete]
// CHECK:STDOUT:   %Destroy.facet.5ae: %Destroy.type = facet_value %tuple.type.19b, (%DestroyImpl.impl_witness.439, %custom_witness.b80ef6.18) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.ee66: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.272)]
// CHECK:STDOUT:   %Core.import_ref.bce: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None.type (%T.as_type.as.OptionalStorage.impl.None.type.68f) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None (constants.%T.as_type.as.OptionalStorage.impl.None.a87)]
// CHECK:STDOUT:   %Core.import_ref.16eb = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.1ea: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.579) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.6a5)]
// CHECK:STDOUT:   %Core.import_ref.90c: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get.type (%T.as_type.as.OptionalStorage.impl.Get.type.f57) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get (constants.%T.as_type.as.OptionalStorage.impl.Get.8f0)]
// CHECK:STDOUT:   %Core.import_ref.0cd = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.36f = impl_witness_table (%Core.import_ref.ee66, %Core.import_ref.bce, %Core.import_ref.16eb, %Core.import_ref.1ea, %Core.import_ref.90c, %Core.import_ref.0cd), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.d14d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.37b) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.ccd)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.d14d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.69b: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.032) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.9dc)]
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.69b), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.0a4: @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.2dc = impl_witness_table (%Core.import_ref.0a4), @Core.IntLiteral.as.ImplicitAs.impl.0a5 [concrete]
// CHECK:STDOUT:   %Core.import_ref.727 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.f64 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.3b0: @Optional.as.Try.impl.%Optional.as.Try.impl.Branch.type (%Optional.as.Try.impl.Branch.type.c1c) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.Try.impl.%Optional.as.Try.impl.Branch (constants.%Optional.as.Try.impl.Branch.2f1)]
// CHECK:STDOUT:   %Core.import_ref.eb8: @Optional.as.Try.impl.%Optional.as.Try.impl.FromBreak.type (%Optional.as.Try.impl.FromBreak.type.3b1) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.Try.impl.%Optional.as.Try.impl.FromBreak (constants.%Optional.as.Try.impl.FromBreak.21b)]
// CHECK:STDOUT:   %Try.impl_witness_table = impl_witness_table (%Core.import_ref.727, %Core.import_ref.f64, %Core.import_ref.3b0, %Core.import_ref.eb8), @Optional.as.Try.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.ac4: @Core.IntLiteral.as.ImplicitAs.impl.b0c.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.bad) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.b0c.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.9c7)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.9a7 = impl_witness_table (%Core.import_ref.ac4), @Core.IntLiteral.as.ImplicitAs.impl.b0c [concrete]
// CHECK:STDOUT:   %Core.import_ref.602: @UInt.as.EqWith.impl.dc4.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.4f4) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.dc4.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.ea9)]
// CHECK:STDOUT:   %Core.import_ref.3bd = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.a6f = impl_witness_table (%Core.import_ref.602, %Core.import_ref.3bd), @UInt.as.EqWith.impl.dc4 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Var(%x.param: %Optional.cf0) -> out %return.param: %Optional.cf0 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.var: ref %Object = var_storage %a.var_patt
// CHECK:STDOUT:   %Make.ref.loc13: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:   %int_1.loc13: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %.loc13_3.1: ref %Object = splice_block %a.var {}
// CHECK:STDOUT:   %impl.elem0.loc13: %.8f2 = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c66]
// CHECK:STDOUT:   %bound_method.loc13_31.1: <bound method> = bound_method %int_1.loc13, %impl.elem0.loc13 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.9c8]
// CHECK:STDOUT:   %specific_fn.loc13: <specific function> = specific_function %impl.elem0.loc13, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1]
// CHECK:STDOUT:   %bound_method.loc13_31.2: <bound method> = bound_method %int_1.loc13, %specific_fn.loc13 [concrete = constants.%bound_method.5fc]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13: init %i32 = call %bound_method.loc13_31.2(%int_1.loc13) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc13_31.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc13_31.2: %i32 = converted %int_1.loc13, %.loc13_31.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %Make.call.loc13: init %Object to %.loc13_3.1 = call %Make.ref.loc13(%.loc13_31.2)
// CHECK:STDOUT:   assign %a.var, %Make.call.loc13
// CHECK:STDOUT:   %Object.ref.loc13: type = name_ref Object, file.%Object.decl [concrete = constants.%Object]
// CHECK:STDOUT:   %a: ref %Object = wrapper_binding a, %a.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %a.patt: %pattern_type.bf59 = ref_binding_pattern a [concrete = constants.%a.patt.82bff2.1]
// CHECK:STDOUT:     %a.var_patt: %pattern_type.bf59 = var_pattern %a.patt [concrete = constants.%a.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %b.var: ref %Object = var_storage %b.var_patt
// CHECK:STDOUT:   %Make.ref.loc14: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:   %x.ref: %Optional.cf0 = name_ref x, %x
// CHECK:STDOUT:   %impl.elem2: %.b27 = impl_witness_access constants.%Try.impl_witness.0bb, element2 [concrete = constants.%Optional.as.Try.impl.Branch.95a]
// CHECK:STDOUT:   %bound_method.loc14_32.1: <bound method> = bound_method %x.ref, %impl.elem2
// CHECK:STDOUT:   %facet_value.loc14_32.1: %facet_type.83d = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.6dc, constants.%OptionalStorage.impl_witness.7e3, constants.%custom_witness.b80ef6.2) [concrete = constants.%facet_value.7e6]
// CHECK:STDOUT:   %.loc14_32.1: %facet_type.83d = converted constants.%i32, %facet_value.loc14_32.1 [concrete = constants.%facet_value.7e6]
// CHECK:STDOUT:   %facet_value.loc14_32.2: %facet_type.83d = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.6dc, constants.%OptionalStorage.impl_witness.7e3, constants.%custom_witness.b80ef6.2) [concrete = constants.%facet_value.7e6]
// CHECK:STDOUT:   %.loc14_32.2: %facet_type.83d = converted constants.%i32, %facet_value.loc14_32.2 [concrete = constants.%facet_value.7e6]
// CHECK:STDOUT:   %specific_fn.loc14_32.1: <specific function> = specific_function %impl.elem2, @Optional.as.Try.impl.Branch(constants.%facet_value.7e6) [concrete = constants.%Optional.as.Try.impl.Branch.specific_fn]
// CHECK:STDOUT:   %bound_method.loc14_32.2: <bound method> = bound_method %x.ref, %specific_fn.loc14_32.1
// CHECK:STDOUT:   %.loc14_32.3: ref %ControlFlow.23b = temporary_storage
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.call: init %ControlFlow.23b to %.loc14_32.3 = call %bound_method.loc14_32.2(%x.ref)
// CHECK:STDOUT:   %.loc14_32.4: ref %ControlFlow.23b = temporary %.loc14_32.3, %Optional.as.Try.impl.Branch.call
// CHECK:STDOUT:   %int_1.loc14: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc14_32.1: %.8e1 = impl_witness_access constants.%ImplicitAs.impl_witness.291, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.761]
// CHECK:STDOUT:   %bound_method.loc14_32.3: <bound method> = bound_method %int_1.loc14, %impl.elem0.loc14_32.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.50f]
// CHECK:STDOUT:   %specific_fn.loc14_32.2: <specific function> = specific_function %impl.elem0.loc14_32.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.014]
// CHECK:STDOUT:   %bound_method.loc14_32.4: <bound method> = bound_method %int_1.loc14, %specific_fn.loc14_32.2 [concrete = constants.%bound_method.564]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc14: init %u1 = call %bound_method.loc14_32.4(%int_1.loc14) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc14_32.5: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc14 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc14_32.6: %u1 = converted %int_1.loc14, %.loc14_32.5 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc14_32.7: ref %u1 = class_element_access %.loc14_32.4, element0
// CHECK:STDOUT:   %impl.elem0.loc14_32.2: %.de23 = impl_witness_access constants.%EqWith.impl_witness.077, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.c2c]
// CHECK:STDOUT:   %bound_method.loc14_32.5: <bound method> = bound_method %.loc14_32.6, %impl.elem0.loc14_32.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc14_32.3: <specific function> = specific_function %impl.elem0.loc14_32.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.1d6]
// CHECK:STDOUT:   %bound_method.loc14_32.6: <bound method> = bound_method %.loc14_32.6, %specific_fn.loc14_32.3 [concrete = constants.%bound_method.1d9]
// CHECK:STDOUT:   %.loc14_32.8: %u1 = acquire_value %.loc14_32.7
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc14_32.6(%.loc14_32.6, %.loc14_32.8)
// CHECK:STDOUT:   %.loc14_32.9: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc14_32.10: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc14_32.9
// CHECK:STDOUT:   if %.loc14_32.10 br !.loc14_32.1 else br !.loc14_32.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc14_32.1:
// CHECK:STDOUT:   %.loc14_32.11: ref %.1ec = class_element_access %.loc14_32.4, element1
// CHECK:STDOUT:   %.loc14_32.12: ref %tuple.type.9fb = class_element_access %.loc14_32.11, element1
// CHECK:STDOUT:   %tuple.elem0.loc14_32.1: ref %empty_tuple.type = tuple_access %.loc14_32.12, element0
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %.loc14_32.13: %empty_tuple.type = converted %tuple.elem0.loc14_32.1, %empty_tuple [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %Try.facet: %Try.type = facet_value constants.%Optional.cf0, (constants.%Try.impl_witness.0bb) [concrete = constants.%Try.facet]
// CHECK:STDOUT:   %.loc14_32.14: %Try.type = converted constants.%Optional.cf0, %Try.facet [concrete = constants.%Try.facet]
// CHECK:STDOUT:   %impl.elem3: %.3bb = impl_witness_access constants.%Try.impl_witness.0bb, element3 [concrete = constants.%Optional.as.Try.impl.FromBreak.3ee]
// CHECK:STDOUT:   %specific_fn.loc14_32.4: <specific function> = specific_function %impl.elem3, @Optional.as.Try.impl.FromBreak(constants.%facet_value.7e6) [concrete = constants.%Optional.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.call: init %Optional.cf0 to %.loc11_51.1 = call %specific_fn.loc14_32.4(%.loc14_32.13)
// CHECK:STDOUT:   %Destroy.facet.loc13_3.1: %Destroy.type = facet_value constants.%Object, (constants.%DestroyImpl.impl_witness.093, constants.%custom_witness.b80ef6.17) [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %.loc13_3.2: %Destroy.type = converted constants.%Object, %Destroy.facet.loc13_3.1 [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %Destroy.facet.loc13_3.2: %Destroy.type = facet_value constants.%Object, (constants.%DestroyImpl.impl_witness.093, constants.%custom_witness.b80ef6.17) [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %.loc13_3.3: %Destroy.type = converted constants.%Object, %Destroy.facet.loc13_3.2 [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc13_3.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%a.var)
// CHECK:STDOUT:   return %Optional.as.Try.impl.FromBreak.call to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc14_32.2:
// CHECK:STDOUT:   %.loc14_32.15: ref %.1ec = class_element_access %.loc14_32.4, element1
// CHECK:STDOUT:   %.loc14_32.16: ref %tuple.type.294 = class_element_access %.loc14_32.15, element0
// CHECK:STDOUT:   %tuple.elem0.loc14_32.2: ref %i32 = tuple_access %.loc14_32.16, element0
// CHECK:STDOUT:   %.loc14_32.17: %i32 = acquire_value %tuple.elem0.loc14_32.2
// CHECK:STDOUT:   %.loc14_3.1: ref %Object = splice_block %b.var {}
// CHECK:STDOUT:   %Make.call.loc14: init %Object to %.loc14_3.1 = call %Make.ref.loc14(%.loc14_32.17)
// CHECK:STDOUT:   assign %b.var, %Make.call.loc14
// CHECK:STDOUT:   %Object.ref.loc14: type = name_ref Object, file.%Object.decl [concrete = constants.%Object]
// CHECK:STDOUT:   %b: ref %Object = wrapper_binding b, %b.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %b.patt: %pattern_type.bf59 = ref_binding_pattern b [concrete = constants.%b.patt.0b5807.1]
// CHECK:STDOUT:     %b.var_patt: %pattern_type.bf59 = var_pattern %b.patt [concrete = constants.%b.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Destroy.facet.loc14_3.1: %Destroy.type = facet_value constants.%Object, (constants.%DestroyImpl.impl_witness.093, constants.%custom_witness.b80ef6.17) [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %.loc14_3.2: %Destroy.type = converted constants.%Object, %Destroy.facet.loc14_3.1 [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %Destroy.facet.loc14_3.2: %Destroy.type = facet_value constants.%Object, (constants.%DestroyImpl.impl_witness.093, constants.%custom_witness.b80ef6.17) [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %.loc14_3.3: %Destroy.type = converted constants.%Object, %Destroy.facet.loc14_3.2 [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc14: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%b.var)
// CHECK:STDOUT:   %Destroy.facet.loc13_3.3: %Destroy.type = facet_value constants.%Object, (constants.%DestroyImpl.impl_witness.093, constants.%custom_witness.b80ef6.17) [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %.loc13_3.4: %Destroy.type = converted constants.%Object, %Destroy.facet.loc13_3.3 [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %Destroy.facet.loc13_3.4: %Destroy.type = facet_value constants.%Object, (constants.%DestroyImpl.impl_witness.093, constants.%custom_witness.b80ef6.17) [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %.loc13_3.5: %Destroy.type = converted constants.%Object, %Destroy.facet.loc13_3.4 [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc13_3.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%a.var)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_32.1(%self.param: ref %u1.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_32.2(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_32.3(%self.param: ref %tuple.type.294) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_32.4(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_32.5(%self.param: ref %tuple.type.9fb) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_32.6(%self.param: ref %.1ec) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_32.7(%self.param: ref %struct_type.discriminant.payload.d8d) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_32.8(%self.param: ref %ControlFlow.23b) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_3.1(%self.param: ref %struct_type.id) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_3.2(%self.param: ref %Object) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @VarTuple(%x.param: %Optional.cf0) -> out %return.param: %Optional.cf0 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.var: ref %tuple.type.19b = var_storage %.var_patt
// CHECK:STDOUT:   %Make.ref.loc23_47: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:   %x.ref: %Optional.cf0 = name_ref x, %x
// CHECK:STDOUT:   %impl.elem2: %.b27 = impl_witness_access constants.%Try.impl_witness.0bb, element2 [concrete = constants.%Optional.as.Try.impl.Branch.95a]
// CHECK:STDOUT:   %bound_method.loc23_53.1: <bound method> = bound_method %x.ref, %impl.elem2
// CHECK:STDOUT:   %facet_value.loc23_53.1: %facet_type.83d = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.6dc, constants.%OptionalStorage.impl_witness.7e3, constants.%custom_witness.b80ef6.2) [concrete = constants.%facet_value.7e6]
// CHECK:STDOUT:   %.loc23_53.1: %facet_type.83d = converted constants.%i32, %facet_value.loc23_53.1 [concrete = constants.%facet_value.7e6]
// CHECK:STDOUT:   %facet_value.loc23_53.2: %facet_type.83d = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.6dc, constants.%OptionalStorage.impl_witness.7e3, constants.%custom_witness.b80ef6.2) [concrete = constants.%facet_value.7e6]
// CHECK:STDOUT:   %.loc23_53.2: %facet_type.83d = converted constants.%i32, %facet_value.loc23_53.2 [concrete = constants.%facet_value.7e6]
// CHECK:STDOUT:   %specific_fn.loc23_53.1: <specific function> = specific_function %impl.elem2, @Optional.as.Try.impl.Branch(constants.%facet_value.7e6) [concrete = constants.%Optional.as.Try.impl.Branch.specific_fn]
// CHECK:STDOUT:   %bound_method.loc23_53.2: <bound method> = bound_method %x.ref, %specific_fn.loc23_53.1
// CHECK:STDOUT:   %.loc23_53.3: ref %ControlFlow.23b = temporary_storage
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.call: init %ControlFlow.23b to %.loc23_53.3 = call %bound_method.loc23_53.2(%x.ref)
// CHECK:STDOUT:   %.loc23_53.4: ref %ControlFlow.23b = temporary %.loc23_53.3, %Optional.as.Try.impl.Branch.call
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc23_53.1: %.8e1 = impl_witness_access constants.%ImplicitAs.impl_witness.291, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.761]
// CHECK:STDOUT:   %bound_method.loc23_53.3: <bound method> = bound_method %int_1, %impl.elem0.loc23_53.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.50f]
// CHECK:STDOUT:   %specific_fn.loc23_53.2: <specific function> = specific_function %impl.elem0.loc23_53.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.014]
// CHECK:STDOUT:   %bound_method.loc23_53.4: <bound method> = bound_method %int_1, %specific_fn.loc23_53.2 [concrete = constants.%bound_method.564]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc23_53: init %u1 = call %bound_method.loc23_53.4(%int_1) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc23_53.5: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc23_53 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc23_53.6: %u1 = converted %int_1, %.loc23_53.5 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc23_53.7: ref %u1 = class_element_access %.loc23_53.4, element0
// CHECK:STDOUT:   %impl.elem0.loc23_53.2: %.de23 = impl_witness_access constants.%EqWith.impl_witness.077, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.c2c]
// CHECK:STDOUT:   %bound_method.loc23_53.5: <bound method> = bound_method %.loc23_53.6, %impl.elem0.loc23_53.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc23_53.3: <specific function> = specific_function %impl.elem0.loc23_53.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.1d6]
// CHECK:STDOUT:   %bound_method.loc23_53.6: <bound method> = bound_method %.loc23_53.6, %specific_fn.loc23_53.3 [concrete = constants.%bound_method.1d9]
// CHECK:STDOUT:   %.loc23_53.8: %u1 = acquire_value %.loc23_53.7
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc23_53.6(%.loc23_53.6, %.loc23_53.8)
// CHECK:STDOUT:   %.loc23_53.9: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc23_53.10: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc23_53.9
// CHECK:STDOUT:   if %.loc23_53.10 br !.loc23_53.1 else br !.loc23_53.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc23_53.1:
// CHECK:STDOUT:   %.loc23_53.11: ref %.1ec = class_element_access %.loc23_53.4, element1
// CHECK:STDOUT:   %.loc23_53.12: ref %tuple.type.9fb = class_element_access %.loc23_53.11, element1
// CHECK:STDOUT:   %tuple.elem0.loc23_53.1: ref %empty_tuple.type = tuple_access %.loc23_53.12, element0
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %.loc23_53.13: %empty_tuple.type = converted %tuple.elem0.loc23_53.1, %empty_tuple [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %Try.facet: %Try.type = facet_value constants.%Optional.cf0, (constants.%Try.impl_witness.0bb) [concrete = constants.%Try.facet]
// CHECK:STDOUT:   %.loc23_53.14: %Try.type = converted constants.%Optional.cf0, %Try.facet [concrete = constants.%Try.facet]
// CHECK:STDOUT:   %impl.elem3: %.3bb = impl_witness_access constants.%Try.impl_witness.0bb, element3 [concrete = constants.%Optional.as.Try.impl.FromBreak.3ee]
// CHECK:STDOUT:   %specific_fn.loc23_53.4: <specific function> = specific_function %impl.elem3, @Optional.as.Try.impl.FromBreak(constants.%facet_value.7e6) [concrete = constants.%Optional.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.call: init %Optional.cf0 to %.loc21_56.1 = call %specific_fn.loc23_53.4(%.loc23_53.13)
// CHECK:STDOUT:   return %Optional.as.Try.impl.FromBreak.call to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc23_53.2:
// CHECK:STDOUT:   %.loc23_53.15: ref %.1ec = class_element_access %.loc23_53.4, element1
// CHECK:STDOUT:   %.loc23_53.16: ref %tuple.type.294 = class_element_access %.loc23_53.15, element0
// CHECK:STDOUT:   %tuple.elem0.loc23_53.2: ref %i32 = tuple_access %.loc23_53.16, element0
// CHECK:STDOUT:   %.loc23_53.17: %i32 = acquire_value %tuple.elem0.loc23_53.2
// CHECK:STDOUT:   %tuple.elem0.loc23_64: ref %Object = tuple_access %.var, element0
// CHECK:STDOUT:   %Make.call.loc23_54: init %Object to %tuple.elem0.loc23_64 = call %Make.ref.loc23_47(%.loc23_53.17)
// CHECK:STDOUT:   %Make.ref.loc23_57: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %tuple.elem1.loc23_64: ref %Object = tuple_access %.var, element1
// CHECK:STDOUT:   %impl.elem0.loc23_62: %.8f2 = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c66]
// CHECK:STDOUT:   %bound_method.loc23_62.1: <bound method> = bound_method %int_2, %impl.elem0.loc23_62 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.b8c]
// CHECK:STDOUT:   %specific_fn.loc23_62: <specific function> = specific_function %impl.elem0.loc23_62, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1]
// CHECK:STDOUT:   %bound_method.loc23_62.2: <bound method> = bound_method %int_2, %specific_fn.loc23_62 [concrete = constants.%bound_method.54c]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc23_62: init %i32 = call %bound_method.loc23_62.2(%int_2) [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc23_62.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc23_62 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc23_62.2: %i32 = converted %int_2, %.loc23_62.1 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %Make.call.loc23_63: init %Object to %tuple.elem1.loc23_64 = call %Make.ref.loc23_57(%.loc23_62.2)
// CHECK:STDOUT:   %.loc23_64.1: %tuple.type.19b = tuple_literal (%Make.call.loc23_54, %Make.call.loc23_63)
// CHECK:STDOUT:   %.loc23_64.2: init %tuple.type.19b to %.var = tuple_init (%Make.call.loc23_54, %Make.call.loc23_63)
// CHECK:STDOUT:   %.loc23_3.1: init %tuple.type.19b = converted %.loc23_64.1, %.loc23_64.2
// CHECK:STDOUT:   assign %.var, %.loc23_3.1
// CHECK:STDOUT:   %tuple.elem0.loc23_3: ref %Object = tuple_access %.var, element0
// CHECK:STDOUT:   %tuple.elem1.loc23_3: ref %Object = tuple_access %.var, element1
// CHECK:STDOUT:   %Object.ref.loc23_18: type = name_ref Object, file.%Object.decl [concrete = constants.%Object]
// CHECK:STDOUT:   %a: ref %Object = wrapper_binding a, %tuple.elem0.loc23_3
// CHECK:STDOUT:   %Object.ref.loc23_36: type = name_ref Object, file.%Object.decl [concrete = constants.%Object]
// CHECK:STDOUT:   %b: ref %Object = wrapper_binding b, %tuple.elem1.loc23_3
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %a.patt: %pattern_type.bf59 = ref_binding_pattern a [concrete = constants.%a.patt.82bff2.2]
// CHECK:STDOUT:     %b.patt: %pattern_type.bf59 = ref_binding_pattern b [concrete = constants.%b.patt.0b5807.2]
// CHECK:STDOUT:     %.loc23_42: %pattern_type.4a4 = tuple_pattern (%a.patt, %b.patt) [concrete = constants.%.bb9]
// CHECK:STDOUT:     %.var_patt: %pattern_type.4a4 = var_pattern %.loc23_42 [concrete = constants.%.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Destroy.facet.loc23_3.1: %Destroy.type = facet_value constants.%tuple.type.19b, (constants.%DestroyImpl.impl_witness.439, constants.%custom_witness.b80ef6.18) [concrete = constants.%Destroy.facet.5ae]
// CHECK:STDOUT:   %.loc23_3.2: %Destroy.type = converted constants.%tuple.type.19b, %Destroy.facet.loc23_3.1 [concrete = constants.%Destroy.facet.5ae]
// CHECK:STDOUT:   %Destroy.facet.loc23_3.2: %Destroy.type = facet_value constants.%tuple.type.19b, (constants.%DestroyImpl.impl_witness.439, constants.%custom_witness.b80ef6.18) [concrete = constants.%Destroy.facet.5ae]
// CHECK:STDOUT:   %.loc23_3.3: %Destroy.type = converted constants.%tuple.type.19b, %Destroy.facet.loc23_3.2 [concrete = constants.%Destroy.facet.5ae]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.var)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc23(%self.param: ref %tuple.type.19b) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %tuple.elem1: ref %Object = tuple_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc23_3.1: %Destroy.type = facet_value constants.%Object, (constants.%DestroyImpl.impl_witness.093, constants.%custom_witness.b80ef6.17) [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %.loc23_3.1: %Destroy.type = converted constants.%Object, %Destroy.facet.loc23_3.1 [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %Destroy.facet.loc23_3.2: %Destroy.type = facet_value constants.%Object, (constants.%DestroyImpl.impl_witness.093, constants.%custom_witness.b80ef6.17) [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %.loc23_3.2: %Destroy.type = converted constants.%Object, %Destroy.facet.loc23_3.2 [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc23_3.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%tuple.elem1)
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %tuple.elem0: ref %Object = tuple_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc23_3.3: %Destroy.type = facet_value constants.%Object, (constants.%DestroyImpl.impl_witness.093, constants.%custom_witness.b80ef6.17) [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %.loc23_3.3: %Destroy.type = converted constants.%Object, %Destroy.facet.loc23_3.3 [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %Destroy.facet.loc23_3.4: %Destroy.type = facet_value constants.%Object, (constants.%DestroyImpl.impl_witness.093, constants.%custom_witness.b80ef6.17) [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %.loc23_3.4: %Destroy.type = converted constants.%Object, %Destroy.facet.loc23_3.4 [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc23_3.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%tuple.elem0)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
