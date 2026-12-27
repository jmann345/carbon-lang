// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/operators/question_pending_objects.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/operators/question_pending_objects.carbon

// The early return of `?` destroys the objects that the expressions around it
// have made and not converted yet (docs/design/error_handling.md, "Semantics
// and desugaring").

// --- arguments.carbon
library "[[@TEST_NAME]]";

class Object {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self); }
  fn Id(self) -> i32;
}
fn Make(id: i32) -> Object;
fn Use(a: Object, b: i32, c: Object, d: i32);

// The break block makes temporaries for `Make(1)` and `Make(3)`. It destroys
// them and the temporary of `Make(2)`, which has a cleanup already, in the
// reverse order of their making.
fn F(x: Core.Optional(i32)) -> Core.Optional(i32) {
  //@dump-sem-ir-begin
  Use(Make(1), Make(2).Id(), Make(3), x?);
  //@dump-sem-ir-end
  return Core.Optional(i32).None();
}

// --- variable.carbon
library "[[@TEST_NAME]]";

class Object {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self); }
}
fn Make(id: i32) -> Object;
class Record {
  var a: Object;
  var b: i32;
}

// The break block destroys the field `a` and not the whole variable.
fn F(x: Core.Optional(i32)) -> Core.Optional(i32) {
  //@dump-sem-ir-begin
  var record: Record = {.a = Make(1), .b = x?};
  //@dump-sem-ir-end
  return Core.Optional(i32).Some(record.b);
}

// --- returned_literal.carbon
library "[[@TEST_NAME]]";

class Object {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self); }
}
fn Make(id: i32) -> Object;
class Outcome {
  var a: Object;
  var b: i32;
}
impl Outcome as Core.Try where .ContinueType = i32 and .BreakType = () {
  fn Branch(self) -> Core.ControlFlow(i32, ());
  fn FromBreak(b: ()) -> Self;
}

// `Make(1)` is in the storage that `FromBreak` initializes, so the break block
// destroys it before the call.
fn F(x: Core.Optional(i32)) -> Outcome {
  //@dump-sem-ir-begin
  return {.a = Make(1), .b = x?};
  //@dump-sem-ir-end
}

// --- assigned_literal.carbon
library "[[@TEST_NAME]]";

class Object {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self); }
}
fn Make(id: i32) -> Object;
class Record {
  var a: Object;
  var b: i32;
}

// The break block destroys `Make(1)` only if it is not a part of `record`.
fn F(ref record: Record, x: Core.Optional(i32)) -> Core.Optional(i32) {
  //@dump-sem-ir-begin
  record = {.a = Make(1), .b = x?};
  //@dump-sem-ir-end
  return Core.Optional(i32).None();
}

// --- fail_type_parameter_without_destroy.carbon
library "[[@TEST_NAME]]";

interface Makes {
  fn Make() -> Self;
}
class Outcome(T: type) {
  var a: T;
  var b: i32;
}
final impl forall [T: type] Outcome(T) as Core.Try
    where .ContinueType = i32 and .BreakType = () {
  fn Branch(self) -> Core.ControlFlow(i32, ()) {
    return Core.ControlFlow(i32, ()).Continue(self.b);
  }
  fn FromBreak(b: ()) -> Self { return Self.(Core.Try.FromBreak)(b); }
}

// The early return has to destroy the `T`, as the end of the scope of a variable
// of that type does.
fn F[T: Makes](unused p: T*, x: Core.Optional(i32)) -> Outcome(T) {
  // CHECK:STDERR:        ╭─┤ fail_type_parameter_without_destroy.carbon:[[@LINE+14]]:16
  // CHECK:STDERR: ->     │   return {.a = T.Make(), .b = x?};
  // CHECK:STDERR:        ·                ┳━━━━━━━
  // CHECK:STDERR:        ·                ┗━━┫ error: cannot convert type `T` that implements `Makes` into
  // CHECK:STDERR:        ·                   ┃        type implementing `Core.Destroy`
  // CHECK:STDERR:        ·                   ┃        [ConversionFailureFacetToFacet]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/destroy.carbon
  // CHECK:STDERR:        │ fn SelfDestruct[T: Destroy](ref t: T) {
  // CHECK:STDERR:        ·    ──────┬─────
  // CHECK:STDERR:        ·          ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·             │ [DeductionGenericHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return {.a = T.Make(), .b = x?};
}

// --- template.carbon
library "[[@TEST_NAME]]";

class Object {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self); }
}
fn Make(id: i32) -> Object;
fn Use(a: Object, b: i32);

// Whether `Make(x)` makes an object is known only in a specific, where an
// action of the break block makes the temporary.
fn F[template T: type](x: T, y: Core.Optional(i32)) -> Core.Optional(i32) {
  //@dump-sem-ir-begin
  Use(Make(x), y?);
  //@dump-sem-ir-end
  return Core.Optional(i32).None();
}

fn Call(x: Core.Optional(i32)) {
  F(1 as i32, x);
}

// CHECK:STDOUT: --- arguments.carbon = $arguments
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Object: type = class_type @Object [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.093: <witness> = impl_witness @Object.as.DestroyImpl.impl.%DestroyImpl.impl_witness_table [concrete]
// CHECK:STDOUT:   %Object.Id.type: type = fn_type @Object.Id [concrete]
// CHECK:STDOUT:   %Object.Id: %Object.Id.type = struct_value () [concrete]
// CHECK:STDOUT:   %struct_type.id: type = struct_type {.id: %i32} [concrete]
// CHECK:STDOUT:   %Make.type: type = fn_type @Make [concrete]
// CHECK:STDOUT:   %Make: %Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %Use.type: type = fn_type @Use [concrete]
// CHECK:STDOUT:   %Use: %Use.type = struct_value () [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %T.ee8: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.7cc: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.type.721: type = fn_type @T.as_type.as.OptionalStorage.impl.Get, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.cef: %T.as_type.as.OptionalStorage.impl.Get.type.721 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.53b: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.ab3: %T.as_type.as.OptionalStorage.impl.Has.type.53b = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.type.667: type = fn_type @T.as_type.as.OptionalStorage.impl.None, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.116: %T.as_type.as.OptionalStorage.impl.None.type.667 = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.327: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.2b4: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.a27: %Destroy.type = facet_value %DefaultOptionalStorage.7cc, (%DestroyImpl.lookup_impl_witness.2b4, %SubobjectDestroy.lookup_impl_witness.327) [symbolic]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.37b: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.ccd: %T.as_type.as.DestroyImpl.impl.Op.type.37b = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc14_26.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.825: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.6dc: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.825) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.032: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.9dc: %Int.as.Copy.impl.Op.type.032 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.a09: <witness> = impl_witness imports.%Copy.impl_witness_table.d7c, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value.134: %facet_type.130 = facet_value %i32, (%DestroyImpl.impl_witness.6dc, %custom_witness.b80ef6.2, %Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.4c4: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.0b4, @T.as_type.as.OptionalStorage.impl(%facet_value.134) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.16e: %OptionalStorage.type = facet_value %i32, (%OptionalStorage.impl_witness.4c4) [concrete]
// CHECK:STDOUT:   %Optional.9d6: type = class_type @Optional, @Optional(%OptionalStorage.facet.16e) [concrete]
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
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.b8c: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66 [concrete]
// CHECK:STDOUT:   %bound_method.54c: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1 [concrete]
// CHECK:STDOUT:   %int_2.2e0: %i32 = int_value 2 [concrete]
// CHECK:STDOUT:   %int_3.1ba: Core.IntLiteral = int_value 3 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.90f: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66 [concrete]
// CHECK:STDOUT:   %bound_method.6d0: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1 [concrete]
// CHECK:STDOUT:   %int_3.9f3: %i32 = int_value 3 [concrete]
// CHECK:STDOUT:   %Try.type: type = facet_type <@Try> [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %u1.builtin: type = int_type unsigned, %int_1.5b8 [concrete]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %facet_type.43d: type = facet_type <@OptionalStorage & @Destroy> [concrete]
// CHECK:STDOUT:   %T.5db: %facet_type.43d = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.type.61c: type = fn_type @Optional.as.Try.impl.FromBreak, @Optional.as.Try.impl(%T.5db) [symbolic]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.9c5: %Optional.as.Try.impl.FromBreak.type.61c = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.type.7aa: type = fn_type @Optional.as.Try.impl.Branch, @Optional.as.Try.impl(%T.5db) [symbolic]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.66f: %Optional.as.Try.impl.Branch.type.7aa = struct_value () [symbolic]
// CHECK:STDOUT:   %tuple.type.9fb: type = tuple_type (%empty_tuple.type) [concrete]
// CHECK:STDOUT:   %facet_value.f86: %facet_type.43d = facet_value %i32, (%DestroyImpl.impl_witness.6dc, %OptionalStorage.impl_witness.4c4, %custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %Try.impl_witness.645: <witness> = impl_witness imports.%Try.impl_witness_table, @Optional.as.Try.impl(%facet_value.f86) [concrete]
// CHECK:STDOUT:   %Try.facet: %Try.type = facet_value %Optional.9d6, (%Try.impl_witness.645) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.abd: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type.db2: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Try.facet) [concrete]
// CHECK:STDOUT:   %.997: type = fn_type_with_self_type %Try.WithSelf.Branch.type.abd, %Try.facet [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.type.6dd: type = fn_type @Optional.as.Try.impl.Branch, @Optional.as.Try.impl(%facet_value.f86) [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.360: %Optional.as.Try.impl.Branch.type.6dd = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.type.eb4: type = fn_type @Optional.as.Try.impl.FromBreak, @Optional.as.Try.impl(%facet_value.f86) [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.b55: %Optional.as.Try.impl.FromBreak.type.eb4 = struct_value () [concrete]
// CHECK:STDOUT:   %ControlFlow.23b: type = class_type @ControlFlow, @ControlFlow(%i32, %empty_tuple.type) [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.specific_fn: <specific function> = specific_function %Optional.as.Try.impl.Branch.360, @Optional.as.Try.impl.Branch(%facet_value.f86) [concrete]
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
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.9: type = fn_type @SubobjectDestroy.WithSelf.Op.loc16_13.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.9: %SubobjectDestroy.WithSelf.Op.type.6870fd.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %.da6: type = fn_type_with_self_type %Try.WithSelf.FromBreak.type.db2, %Try.facet [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.specific_fn: <specific function> = specific_function %Optional.as.Try.impl.FromBreak.b55, @Optional.as.Try.impl.FromBreak(%facet_value.f86) [concrete]
// CHECK:STDOUT:   %Destroy.facet.030: %Destroy.type = facet_value %Object, (%DestroyImpl.impl_witness.093, %custom_witness.b80ef6.9) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.ee66: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.a27)]
// CHECK:STDOUT:   %Core.import_ref.11d: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None.type (%T.as_type.as.OptionalStorage.impl.None.type.667) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None (constants.%T.as_type.as.OptionalStorage.impl.None.116)]
// CHECK:STDOUT:   %Core.import_ref.16eb = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.cbc: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.53b) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.ab3)]
// CHECK:STDOUT:   %Core.import_ref.59e: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get.type (%T.as_type.as.OptionalStorage.impl.Get.type.721) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get (constants.%T.as_type.as.OptionalStorage.impl.Get.cef)]
// CHECK:STDOUT:   %Core.import_ref.0cd = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.0b4 = impl_witness_table (%Core.import_ref.ee66, %Core.import_ref.11d, %Core.import_ref.16eb, %Core.import_ref.cbc, %Core.import_ref.59e, %Core.import_ref.0cd), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.d14d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.37b) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.ccd)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.d14d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.69b: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.032) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.9dc)]
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.69b), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.0a4: @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.2dc = impl_witness_table (%Core.import_ref.0a4), @Core.IntLiteral.as.ImplicitAs.impl.0a5 [concrete]
// CHECK:STDOUT:   %Core.import_ref.727 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.f64 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.5e1: @Optional.as.Try.impl.%Optional.as.Try.impl.Branch.type (%Optional.as.Try.impl.Branch.type.7aa) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.Try.impl.%Optional.as.Try.impl.Branch (constants.%Optional.as.Try.impl.Branch.66f)]
// CHECK:STDOUT:   %Core.import_ref.6a36: @Optional.as.Try.impl.%Optional.as.Try.impl.FromBreak.type (%Optional.as.Try.impl.FromBreak.type.61c) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.Try.impl.%Optional.as.Try.impl.FromBreak (constants.%Optional.as.Try.impl.FromBreak.9c5)]
// CHECK:STDOUT:   %Try.impl_witness_table = impl_witness_table (%Core.import_ref.727, %Core.import_ref.f64, %Core.import_ref.5e1, %Core.import_ref.6a36), @Optional.as.Try.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.ac4: @Core.IntLiteral.as.ImplicitAs.impl.b0c.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.bad) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.b0c.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.9c7)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.9a7 = impl_witness_table (%Core.import_ref.ac4), @Core.IntLiteral.as.ImplicitAs.impl.b0c [concrete]
// CHECK:STDOUT:   %Core.import_ref.602: @UInt.as.EqWith.impl.dc4.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.4f4) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.dc4.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.ea9)]
// CHECK:STDOUT:   %Core.import_ref.3bd = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.a6f = impl_witness_table (%Core.import_ref.602, %Core.import_ref.3bd), @UInt.as.EqWith.impl.dc4 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%x.param: %Optional.9d6) -> out %return.param: %Optional.9d6 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Use.ref: %Use.type = name_ref Use, file.%Use.decl [concrete = constants.%Use]
// CHECK:STDOUT:   %Make.ref.loc16_7: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:   %int_1.loc16_12: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %.loc16_13.1: ref %Object = temporary_storage
// CHECK:STDOUT:   %impl.elem0.loc16_12: %.8f2 = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c66]
// CHECK:STDOUT:   %bound_method.loc16_12.1: <bound method> = bound_method %int_1.loc16_12, %impl.elem0.loc16_12 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.9c8]
// CHECK:STDOUT:   %specific_fn.loc16_12: <specific function> = specific_function %impl.elem0.loc16_12, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1]
// CHECK:STDOUT:   %bound_method.loc16_12.2: <bound method> = bound_method %int_1.loc16_12, %specific_fn.loc16_12 [concrete = constants.%bound_method.5fc]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc16_12: init %i32 = call %bound_method.loc16_12.2(%int_1.loc16_12) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc16_12.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc16_12 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc16_12.2: %i32 = converted %int_1.loc16_12, %.loc16_12.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %Make.call.loc16_13: init %Object to %.loc16_13.1 = call %Make.ref.loc16_7(%.loc16_12.2)
// CHECK:STDOUT:   %Make.ref.loc16_16: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %.loc16_22.1: ref %Object = temporary_storage
// CHECK:STDOUT:   %impl.elem0.loc16_21: %.8f2 = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c66]
// CHECK:STDOUT:   %bound_method.loc16_21.1: <bound method> = bound_method %int_2, %impl.elem0.loc16_21 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.b8c]
// CHECK:STDOUT:   %specific_fn.loc16_21: <specific function> = specific_function %impl.elem0.loc16_21, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1]
// CHECK:STDOUT:   %bound_method.loc16_21.2: <bound method> = bound_method %int_2, %specific_fn.loc16_21 [concrete = constants.%bound_method.54c]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc16_21: init %i32 = call %bound_method.loc16_21.2(%int_2) [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc16_21.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc16_21 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc16_21.2: %i32 = converted %int_2, %.loc16_21.1 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %Make.call.loc16_22: init %Object to %.loc16_22.1 = call %Make.ref.loc16_16(%.loc16_21.2)
// CHECK:STDOUT:   %Id.ref: %Object.Id.type = name_ref Id, @Object.%Object.Id.decl [concrete = constants.%Object.Id]
// CHECK:STDOUT:   %.loc16_22.2: ref %Object = temporary %.loc16_22.1, %Make.call.loc16_22
// CHECK:STDOUT:   %Object.Id.bound: <bound method> = bound_method %.loc16_22.2, %Id.ref
// CHECK:STDOUT:   %.loc16_22.3: %Object = acquire_value %.loc16_22.2
// CHECK:STDOUT:   %Object.Id.call: init %i32 = call %Object.Id.bound(%.loc16_22.3)
// CHECK:STDOUT:   %Make.ref.loc16_30: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:   %int_3: Core.IntLiteral = int_value 3 [concrete = constants.%int_3.1ba]
// CHECK:STDOUT:   %.loc16_36.1: ref %Object = temporary_storage
// CHECK:STDOUT:   %impl.elem0.loc16_35: %.8f2 = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c66]
// CHECK:STDOUT:   %bound_method.loc16_35.1: <bound method> = bound_method %int_3, %impl.elem0.loc16_35 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.90f]
// CHECK:STDOUT:   %specific_fn.loc16_35: <specific function> = specific_function %impl.elem0.loc16_35, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1]
// CHECK:STDOUT:   %bound_method.loc16_35.2: <bound method> = bound_method %int_3, %specific_fn.loc16_35 [concrete = constants.%bound_method.6d0]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc16_35: init %i32 = call %bound_method.loc16_35.2(%int_3) [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %.loc16_35.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc16_35 [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %.loc16_35.2: %i32 = converted %int_3, %.loc16_35.1 [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %Make.call.loc16_36: init %Object to %.loc16_36.1 = call %Make.ref.loc16_30(%.loc16_35.2)
// CHECK:STDOUT:   %x.ref: %Optional.9d6 = name_ref x, %x
// CHECK:STDOUT:   %impl.elem2: %.997 = impl_witness_access constants.%Try.impl_witness.645, element2 [concrete = constants.%Optional.as.Try.impl.Branch.360]
// CHECK:STDOUT:   %bound_method.loc16_40.1: <bound method> = bound_method %x.ref, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc16_40.1: <specific function> = specific_function %impl.elem2, @Optional.as.Try.impl.Branch(constants.%facet_value.f86) [concrete = constants.%Optional.as.Try.impl.Branch.specific_fn]
// CHECK:STDOUT:   %bound_method.loc16_40.2: <bound method> = bound_method %x.ref, %specific_fn.loc16_40.1
// CHECK:STDOUT:   %.loc16_40.1: ref %ControlFlow.23b = temporary_storage
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.call: init %ControlFlow.23b to %.loc16_40.1 = call %bound_method.loc16_40.2(%x.ref)
// CHECK:STDOUT:   %.loc16_40.2: ref %ControlFlow.23b = temporary %.loc16_40.1, %Optional.as.Try.impl.Branch.call
// CHECK:STDOUT:   %int_1.loc16_40: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc16_40.1: %.8e1 = impl_witness_access constants.%ImplicitAs.impl_witness.291, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.761]
// CHECK:STDOUT:   %bound_method.loc16_40.3: <bound method> = bound_method %int_1.loc16_40, %impl.elem0.loc16_40.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.50f]
// CHECK:STDOUT:   %specific_fn.loc16_40.2: <specific function> = specific_function %impl.elem0.loc16_40.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.014]
// CHECK:STDOUT:   %bound_method.loc16_40.4: <bound method> = bound_method %int_1.loc16_40, %specific_fn.loc16_40.2 [concrete = constants.%bound_method.564]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc16_40: init %u1 = call %bound_method.loc16_40.4(%int_1.loc16_40) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc16_40.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc16_40 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc16_40.4: %u1 = converted %int_1.loc16_40, %.loc16_40.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc16_40.5: ref %u1 = class_element_access %.loc16_40.2, element0
// CHECK:STDOUT:   %impl.elem0.loc16_40.2: %.de23 = impl_witness_access constants.%EqWith.impl_witness.077, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.c2c]
// CHECK:STDOUT:   %bound_method.loc16_40.5: <bound method> = bound_method %.loc16_40.4, %impl.elem0.loc16_40.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc16_40.3: <specific function> = specific_function %impl.elem0.loc16_40.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.1d6]
// CHECK:STDOUT:   %bound_method.loc16_40.6: <bound method> = bound_method %.loc16_40.4, %specific_fn.loc16_40.3 [concrete = constants.%bound_method.1d9]
// CHECK:STDOUT:   %.loc16_40.6: %u1 = acquire_value %.loc16_40.5
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc16_40.6(%.loc16_40.4, %.loc16_40.6)
// CHECK:STDOUT:   %.loc16_40.7: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc16_40.8: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc16_40.7
// CHECK:STDOUT:   if %.loc16_40.8 br !.loc16_40.1 else br !.loc16_40.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc16_40.1:
// CHECK:STDOUT:   %.loc16_40.9: ref %.1ec = class_element_access %.loc16_40.2, element1
// CHECK:STDOUT:   %.loc16_40.10: ref %tuple.type.9fb = class_element_access %.loc16_40.9, element1
// CHECK:STDOUT:   %tuple.elem0.loc16_40.1: ref %empty_tuple.type = tuple_access %.loc16_40.10, element0
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %.loc16_40.11: %empty_tuple.type = converted %tuple.elem0.loc16_40.1, %empty_tuple [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %Try.facet: %Try.type = facet_value constants.%Optional.9d6, (constants.%Try.impl_witness.645) [concrete = constants.%Try.facet]
// CHECK:STDOUT:   %.loc16_40.12: %Try.type = converted constants.%Optional.9d6, %Try.facet [concrete = constants.%Try.facet]
// CHECK:STDOUT:   %impl.elem3: %.da6 = impl_witness_access constants.%Try.impl_witness.645, element3 [concrete = constants.%Optional.as.Try.impl.FromBreak.b55]
// CHECK:STDOUT:   %specific_fn.loc16_40.4: <specific function> = specific_function %impl.elem3, @Optional.as.Try.impl.FromBreak(constants.%facet_value.f86) [concrete = constants.%Optional.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.call: init %Optional.9d6 to %.loc14_49.1 = call %specific_fn.loc16_40.4(%.loc16_40.11)
// CHECK:STDOUT:   %.loc16_36.2: ref %Object = temporary %.loc16_36.1, %Make.call.loc16_36
// CHECK:STDOUT:   %Destroy.facet.loc16_36.1: %Destroy.type = facet_value constants.%Object, (constants.%DestroyImpl.impl_witness.093, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %.loc16_36.3: %Destroy.type = converted constants.%Object, %Destroy.facet.loc16_36.1 [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %Destroy.facet.loc16_36.2: %Destroy.type = facet_value constants.%Object, (constants.%DestroyImpl.impl_witness.093, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %.loc16_36.4: %Destroy.type = converted constants.%Object, %Destroy.facet.loc16_36.2 [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc16_36.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc16_36.2)
// CHECK:STDOUT:   %Destroy.facet.loc16_22.1: %Destroy.type = facet_value constants.%Object, (constants.%DestroyImpl.impl_witness.093, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %.loc16_22.4: %Destroy.type = converted constants.%Object, %Destroy.facet.loc16_22.1 [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %Destroy.facet.loc16_22.2: %Destroy.type = facet_value constants.%Object, (constants.%DestroyImpl.impl_witness.093, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %.loc16_22.5: %Destroy.type = converted constants.%Object, %Destroy.facet.loc16_22.2 [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc16_22.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc16_22.2)
// CHECK:STDOUT:   %.loc16_13.2: ref %Object = temporary %.loc16_13.1, %Make.call.loc16_13
// CHECK:STDOUT:   %Destroy.facet.loc16_13.1: %Destroy.type = facet_value constants.%Object, (constants.%DestroyImpl.impl_witness.093, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %.loc16_13.3: %Destroy.type = converted constants.%Object, %Destroy.facet.loc16_13.1 [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %Destroy.facet.loc16_13.2: %Destroy.type = facet_value constants.%Object, (constants.%DestroyImpl.impl_witness.093, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %.loc16_13.4: %Destroy.type = converted constants.%Object, %Destroy.facet.loc16_13.2 [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc16_13.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%.loc16_13.2)
// CHECK:STDOUT:   return %Optional.as.Try.impl.FromBreak.call to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc16_40.2:
// CHECK:STDOUT:   %.loc16_40.13: ref %.1ec = class_element_access %.loc16_40.2, element1
// CHECK:STDOUT:   %.loc16_40.14: ref %tuple.type.294 = class_element_access %.loc16_40.13, element0
// CHECK:STDOUT:   %tuple.elem0.loc16_40.2: ref %i32 = tuple_access %.loc16_40.14, element0
// CHECK:STDOUT:   %.loc16_40.15: %i32 = acquire_value %tuple.elem0.loc16_40.2
// CHECK:STDOUT:   %.loc16_13.5: ref %Object = temporary %.loc16_13.1, %Make.call.loc16_13
// CHECK:STDOUT:   %.loc16_13.6: %Object = acquire_value %.loc16_13.5
// CHECK:STDOUT:   %.loc16_27.1: %i32 = value_of_initializer %Object.Id.call
// CHECK:STDOUT:   %.loc16_27.2: %i32 = converted %Object.Id.call, %.loc16_27.1
// CHECK:STDOUT:   %.loc16_36.5: ref %Object = temporary %.loc16_36.1, %Make.call.loc16_36
// CHECK:STDOUT:   %.loc16_36.6: %Object = acquire_value %.loc16_36.5
// CHECK:STDOUT:   %Use.call: init %empty_tuple.type = call %Use.ref(%.loc16_13.6, %.loc16_27.2, %.loc16_36.6, %.loc16_40.15)
// CHECK:STDOUT:   %Destroy.facet.loc16_36.3: %Destroy.type = facet_value constants.%Object, (constants.%DestroyImpl.impl_witness.093, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %.loc16_36.7: %Destroy.type = converted constants.%Object, %Destroy.facet.loc16_36.3 [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %Destroy.facet.loc16_36.4: %Destroy.type = facet_value constants.%Object, (constants.%DestroyImpl.impl_witness.093, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %.loc16_36.8: %Destroy.type = converted constants.%Object, %Destroy.facet.loc16_36.4 [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc16_36.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%.loc16_36.5)
// CHECK:STDOUT:   %Destroy.facet.loc16_22.3: %Destroy.type = facet_value constants.%Object, (constants.%DestroyImpl.impl_witness.093, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %.loc16_22.6: %Destroy.type = converted constants.%Object, %Destroy.facet.loc16_22.3 [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %Destroy.facet.loc16_22.4: %Destroy.type = facet_value constants.%Object, (constants.%DestroyImpl.impl_witness.093, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %.loc16_22.7: %Destroy.type = converted constants.%Object, %Destroy.facet.loc16_22.4 [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc16_22.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.5(%.loc16_22.2)
// CHECK:STDOUT:   %Destroy.facet.loc16_13.3: %Destroy.type = facet_value constants.%Object, (constants.%DestroyImpl.impl_witness.093, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %.loc16_13.7: %Destroy.type = converted constants.%Object, %Destroy.facet.loc16_13.3 [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %Destroy.facet.loc16_13.4: %Destroy.type = facet_value constants.%Object, (constants.%DestroyImpl.impl_witness.093, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %.loc16_13.8: %Destroy.type = converted constants.%Object, %Destroy.facet.loc16_13.4 [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc16_13.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.6(%.loc16_13.5)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_13.1(%self.param: ref %struct_type.id) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_13.2(%self.param: ref %Object) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_40.1(%self.param: ref %u1.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_40.2(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_40.3(%self.param: ref %tuple.type.294) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_40.4(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_40.5(%self.param: ref %tuple.type.9fb) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_40.6(%self.param: ref %.1ec) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_40.7(%self.param: ref %struct_type.discriminant.payload.d8d) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_40.8(%self.param: ref %ControlFlow.23b) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- variable.carbon = $variable
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Object: type = class_type @Object [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.093: <witness> = impl_witness @Object.as.DestroyImpl.impl.%DestroyImpl.impl_witness_table [concrete]
// CHECK:STDOUT:   %struct_type.id: type = struct_type {.id: %i32} [concrete]
// CHECK:STDOUT:   %Make.type: type = fn_type @Make [concrete]
// CHECK:STDOUT:   %Make: %Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %Record: type = class_type @Record [concrete]
// CHECK:STDOUT:   %Record.elem.b6f: type = unbound_element_type %Record, %Object [concrete]
// CHECK:STDOUT:   %Record.elem.c29: type = unbound_element_type %Record, %i32 [concrete]
// CHECK:STDOUT:   %struct_type.a.b.c34: type = struct_type {.a: %Object, .b: %i32} [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %T.ee8: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.7cc: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.type.721: type = fn_type @T.as_type.as.OptionalStorage.impl.Get, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.cef: %T.as_type.as.OptionalStorage.impl.Get.type.721 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.53b: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.ab3: %T.as_type.as.OptionalStorage.impl.Has.type.53b = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.type.f6b: type = fn_type @T.as_type.as.OptionalStorage.impl.Some, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.c7b: %T.as_type.as.OptionalStorage.impl.Some.type.f6b = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.type.667: type = fn_type @T.as_type.as.OptionalStorage.impl.None, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.116: %T.as_type.as.OptionalStorage.impl.None.type.667 = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.327: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.2b4: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.a27: %Destroy.type = facet_value %DefaultOptionalStorage.7cc, (%DestroyImpl.lookup_impl_witness.2b4, %SubobjectDestroy.lookup_impl_witness.327) [symbolic]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.37b: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.ccd: %T.as_type.as.DestroyImpl.impl.Op.type.37b = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc14_26.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.825: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.6dc: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.825) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.032: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.9dc: %Int.as.Copy.impl.Op.type.032 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.a09: <witness> = impl_witness imports.%Copy.impl_witness_table.d7c, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value.134: %facet_type.130 = facet_value %i32, (%DestroyImpl.impl_witness.6dc, %custom_witness.b80ef6.2, %Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.4c4: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.0b4, @T.as_type.as.OptionalStorage.impl(%facet_value.134) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.16e: %OptionalStorage.type = facet_value %i32, (%OptionalStorage.impl_witness.4c4) [concrete]
// CHECK:STDOUT:   %Optional.9d6: type = class_type @Optional, @Optional(%OptionalStorage.facet.16e) [concrete]
// CHECK:STDOUT:   %pattern_type.afd: type = pattern_type %Record [concrete]
// CHECK:STDOUT:   %record.patt: %pattern_type.afd = ref_binding_pattern record [concrete]
// CHECK:STDOUT:   %record.var_patt: %pattern_type.afd = var_pattern %record.patt [concrete]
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
// CHECK:STDOUT:   %Try.type: type = facet_type <@Try> [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %u1.builtin: type = int_type unsigned, %int_1.5b8 [concrete]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %facet_type.43d: type = facet_type <@OptionalStorage & @Destroy> [concrete]
// CHECK:STDOUT:   %T.5db: %facet_type.43d = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.type.61c: type = fn_type @Optional.as.Try.impl.FromBreak, @Optional.as.Try.impl(%T.5db) [symbolic]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.9c5: %Optional.as.Try.impl.FromBreak.type.61c = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.type.7aa: type = fn_type @Optional.as.Try.impl.Branch, @Optional.as.Try.impl(%T.5db) [symbolic]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.66f: %Optional.as.Try.impl.Branch.type.7aa = struct_value () [symbolic]
// CHECK:STDOUT:   %tuple.type.9fb: type = tuple_type (%empty_tuple.type) [concrete]
// CHECK:STDOUT:   %facet_value.f86: %facet_type.43d = facet_value %i32, (%DestroyImpl.impl_witness.6dc, %OptionalStorage.impl_witness.4c4, %custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %Try.impl_witness.645: <witness> = impl_witness imports.%Try.impl_witness_table, @Optional.as.Try.impl(%facet_value.f86) [concrete]
// CHECK:STDOUT:   %Try.facet: %Try.type = facet_value %Optional.9d6, (%Try.impl_witness.645) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.abd: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type.db2: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Try.facet) [concrete]
// CHECK:STDOUT:   %.997: type = fn_type_with_self_type %Try.WithSelf.Branch.type.abd, %Try.facet [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.type.6dd: type = fn_type @Optional.as.Try.impl.Branch, @Optional.as.Try.impl(%facet_value.f86) [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.360: %Optional.as.Try.impl.Branch.type.6dd = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.type.eb4: type = fn_type @Optional.as.Try.impl.FromBreak, @Optional.as.Try.impl(%facet_value.f86) [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.b55: %Optional.as.Try.impl.FromBreak.type.eb4 = struct_value () [concrete]
// CHECK:STDOUT:   %ControlFlow.23b: type = class_type @ControlFlow, @ControlFlow(%i32, %empty_tuple.type) [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.specific_fn: <specific function> = specific_function %Optional.as.Try.impl.Branch.360, @Optional.as.Try.impl.Branch(%facet_value.f86) [concrete]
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
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.9: type = fn_type @SubobjectDestroy.WithSelf.Op.loc16_36.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.9: %SubobjectDestroy.WithSelf.Op.type.6870fd.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %.da6: type = fn_type_with_self_type %Try.WithSelf.FromBreak.type.db2, %Try.facet [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.specific_fn: <specific function> = specific_function %Optional.as.Try.impl.FromBreak.b55, @Optional.as.Try.impl.FromBreak(%facet_value.f86) [concrete]
// CHECK:STDOUT:   %Destroy.facet.030: %Destroy.type = facet_value %Object, (%DestroyImpl.impl_witness.093, %custom_witness.b80ef6.9) [concrete]
// CHECK:STDOUT:   %Copy.facet.b1b: %Copy.type = facet_value %i32, (%Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.c66: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.b1b) [concrete]
// CHECK:STDOUT:   %.0fb: type = fn_type_with_self_type %Copy.WithSelf.Op.type.c66, %Copy.facet.b1b [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.1ce: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.ec0: %Int.as.Copy.impl.Op.type.1ce = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.ec0, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.19: type = fn_type @SubobjectDestroy.WithSelf.Op.loc16_3.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.19: %SubobjectDestroy.WithSelf.Op.type.6870fd.19 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.19: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.19), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.558: %SubobjectDestroy.type = facet_value %Record, (%custom_witness.b80ef6.19) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.73c4: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.558) [concrete]
// CHECK:STDOUT:   %Destroy.facet.3b9: %Destroy.type = facet_value %Record, (%DestroyImpl.impl_witness.73c4, %custom_witness.b80ef6.19) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.ee66: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.a27)]
// CHECK:STDOUT:   %Core.import_ref.11d: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None.type (%T.as_type.as.OptionalStorage.impl.None.type.667) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None (constants.%T.as_type.as.OptionalStorage.impl.None.116)]
// CHECK:STDOUT:   %Core.import_ref.5f2: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some.type (%T.as_type.as.OptionalStorage.impl.Some.type.f6b) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some (constants.%T.as_type.as.OptionalStorage.impl.Some.c7b)]
// CHECK:STDOUT:   %Core.import_ref.cbc: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.53b) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.ab3)]
// CHECK:STDOUT:   %Core.import_ref.59e: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get.type (%T.as_type.as.OptionalStorage.impl.Get.type.721) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get (constants.%T.as_type.as.OptionalStorage.impl.Get.cef)]
// CHECK:STDOUT:   %Core.import_ref.0cd = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.0b4 = impl_witness_table (%Core.import_ref.ee66, %Core.import_ref.11d, %Core.import_ref.5f2, %Core.import_ref.cbc, %Core.import_ref.59e, %Core.import_ref.0cd), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.d14d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.37b) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.ccd)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.d14d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.69b: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.032) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.9dc)]
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.69b), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.0a4: @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.2dc = impl_witness_table (%Core.import_ref.0a4), @Core.IntLiteral.as.ImplicitAs.impl.0a5 [concrete]
// CHECK:STDOUT:   %Core.import_ref.727 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.f64 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.5e1: @Optional.as.Try.impl.%Optional.as.Try.impl.Branch.type (%Optional.as.Try.impl.Branch.type.7aa) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.Try.impl.%Optional.as.Try.impl.Branch (constants.%Optional.as.Try.impl.Branch.66f)]
// CHECK:STDOUT:   %Core.import_ref.6a36: @Optional.as.Try.impl.%Optional.as.Try.impl.FromBreak.type (%Optional.as.Try.impl.FromBreak.type.61c) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.Try.impl.%Optional.as.Try.impl.FromBreak (constants.%Optional.as.Try.impl.FromBreak.9c5)]
// CHECK:STDOUT:   %Try.impl_witness_table = impl_witness_table (%Core.import_ref.727, %Core.import_ref.f64, %Core.import_ref.5e1, %Core.import_ref.6a36), @Optional.as.Try.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.ac4: @Core.IntLiteral.as.ImplicitAs.impl.b0c.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.bad) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.b0c.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.9c7)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.9a7 = impl_witness_table (%Core.import_ref.ac4), @Core.IntLiteral.as.ImplicitAs.impl.b0c [concrete]
// CHECK:STDOUT:   %Core.import_ref.602: @UInt.as.EqWith.impl.dc4.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.4f4) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.dc4.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.ea9)]
// CHECK:STDOUT:   %Core.import_ref.3bd = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.a6f = impl_witness_table (%Core.import_ref.602, %Core.import_ref.3bd), @UInt.as.EqWith.impl.dc4 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%x.param: %Optional.9d6) -> out %return.param: %Optional.9d6 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %record.var: ref %Record = var_storage %record.var_patt
// CHECK:STDOUT:   %Make.ref: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:   %int_1.loc16_35: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %.loc16_46.1: ref %Object = class_element_access %record.var, element0
// CHECK:STDOUT:   %impl.elem0.loc16_35: %.8f2 = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c66]
// CHECK:STDOUT:   %bound_method.loc16_35.1: <bound method> = bound_method %int_1.loc16_35, %impl.elem0.loc16_35 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.9c8]
// CHECK:STDOUT:   %specific_fn.loc16_35: <specific function> = specific_function %impl.elem0.loc16_35, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1]
// CHECK:STDOUT:   %bound_method.loc16_35.2: <bound method> = bound_method %int_1.loc16_35, %specific_fn.loc16_35 [concrete = constants.%bound_method.5fc]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc16_35: init %i32 = call %bound_method.loc16_35.2(%int_1.loc16_35) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc16_35.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc16_35 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc16_35.2: %i32 = converted %int_1.loc16_35, %.loc16_35.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %Make.call: init %Object to %.loc16_46.1 = call %Make.ref(%.loc16_35.2)
// CHECK:STDOUT:   %x.ref: %Optional.9d6 = name_ref x, %x
// CHECK:STDOUT:   %impl.elem2: %.997 = impl_witness_access constants.%Try.impl_witness.645, element2 [concrete = constants.%Optional.as.Try.impl.Branch.360]
// CHECK:STDOUT:   %bound_method.loc16_45.1: <bound method> = bound_method %x.ref, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc16_45.1: <specific function> = specific_function %impl.elem2, @Optional.as.Try.impl.Branch(constants.%facet_value.f86) [concrete = constants.%Optional.as.Try.impl.Branch.specific_fn]
// CHECK:STDOUT:   %bound_method.loc16_45.2: <bound method> = bound_method %x.ref, %specific_fn.loc16_45.1
// CHECK:STDOUT:   %.loc16_45.1: ref %ControlFlow.23b = temporary_storage
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.call: init %ControlFlow.23b to %.loc16_45.1 = call %bound_method.loc16_45.2(%x.ref)
// CHECK:STDOUT:   %.loc16_45.2: ref %ControlFlow.23b = temporary %.loc16_45.1, %Optional.as.Try.impl.Branch.call
// CHECK:STDOUT:   %int_1.loc16_45: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc16_45.1: %.8e1 = impl_witness_access constants.%ImplicitAs.impl_witness.291, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.761]
// CHECK:STDOUT:   %bound_method.loc16_45.3: <bound method> = bound_method %int_1.loc16_45, %impl.elem0.loc16_45.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.50f]
// CHECK:STDOUT:   %specific_fn.loc16_45.2: <specific function> = specific_function %impl.elem0.loc16_45.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.014]
// CHECK:STDOUT:   %bound_method.loc16_45.4: <bound method> = bound_method %int_1.loc16_45, %specific_fn.loc16_45.2 [concrete = constants.%bound_method.564]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc16_45: init %u1 = call %bound_method.loc16_45.4(%int_1.loc16_45) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc16_45.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc16_45 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc16_45.4: %u1 = converted %int_1.loc16_45, %.loc16_45.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc16_45.5: ref %u1 = class_element_access %.loc16_45.2, element0
// CHECK:STDOUT:   %impl.elem0.loc16_45.2: %.de23 = impl_witness_access constants.%EqWith.impl_witness.077, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.c2c]
// CHECK:STDOUT:   %bound_method.loc16_45.5: <bound method> = bound_method %.loc16_45.4, %impl.elem0.loc16_45.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc16_45.3: <specific function> = specific_function %impl.elem0.loc16_45.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.1d6]
// CHECK:STDOUT:   %bound_method.loc16_45.6: <bound method> = bound_method %.loc16_45.4, %specific_fn.loc16_45.3 [concrete = constants.%bound_method.1d9]
// CHECK:STDOUT:   %.loc16_45.6: %u1 = acquire_value %.loc16_45.5
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc16_45.6(%.loc16_45.4, %.loc16_45.6)
// CHECK:STDOUT:   %.loc16_45.7: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc16_45.8: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc16_45.7
// CHECK:STDOUT:   if %.loc16_45.8 br !.loc16_45.1 else br !.loc16_45.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc16_45.1:
// CHECK:STDOUT:   %.loc16_45.9: ref %.1ec = class_element_access %.loc16_45.2, element1
// CHECK:STDOUT:   %.loc16_45.10: ref %tuple.type.9fb = class_element_access %.loc16_45.9, element1
// CHECK:STDOUT:   %tuple.elem0.loc16_45.1: ref %empty_tuple.type = tuple_access %.loc16_45.10, element0
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %.loc16_45.11: %empty_tuple.type = converted %tuple.elem0.loc16_45.1, %empty_tuple [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %Try.facet: %Try.type = facet_value constants.%Optional.9d6, (constants.%Try.impl_witness.645) [concrete = constants.%Try.facet]
// CHECK:STDOUT:   %.loc16_45.12: %Try.type = converted constants.%Optional.9d6, %Try.facet [concrete = constants.%Try.facet]
// CHECK:STDOUT:   %impl.elem3: %.da6 = impl_witness_access constants.%Try.impl_witness.645, element3 [concrete = constants.%Optional.as.Try.impl.FromBreak.b55]
// CHECK:STDOUT:   %specific_fn.loc16_45.4: <specific function> = specific_function %impl.elem3, @Optional.as.Try.impl.FromBreak(constants.%facet_value.f86) [concrete = constants.%Optional.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.call: init %Optional.9d6 to %.loc14_49.1 = call %specific_fn.loc16_45.4(%.loc16_45.11)
// CHECK:STDOUT:   %.loc16_36.1: ref %Object = temporary %.loc16_46.1, %Make.call
// CHECK:STDOUT:   %Destroy.facet.loc16_36.1: %Destroy.type = facet_value constants.%Object, (constants.%DestroyImpl.impl_witness.093, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %.loc16_36.2: %Destroy.type = converted constants.%Object, %Destroy.facet.loc16_36.1 [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %Destroy.facet.loc16_36.2: %Destroy.type = facet_value constants.%Object, (constants.%DestroyImpl.impl_witness.093, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %.loc16_36.3: %Destroy.type = converted constants.%Object, %Destroy.facet.loc16_36.2 [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc16_36: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc16_36.1)
// CHECK:STDOUT:   return %Optional.as.Try.impl.FromBreak.call to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc16_45.2:
// CHECK:STDOUT:   %.loc16_45.13: ref %.1ec = class_element_access %.loc16_45.2, element1
// CHECK:STDOUT:   %.loc16_45.14: ref %tuple.type.294 = class_element_access %.loc16_45.13, element0
// CHECK:STDOUT:   %tuple.elem0.loc16_45.2: ref %i32 = tuple_access %.loc16_45.14, element0
// CHECK:STDOUT:   %.loc16_45.15: %i32 = acquire_value %tuple.elem0.loc16_45.2
// CHECK:STDOUT:   %.loc16_46.2: %struct_type.a.b.c34 = struct_literal (%Make.call, %.loc16_45.15)
// CHECK:STDOUT:   %impl.elem0.loc16_45.3: %.0fb = impl_witness_access constants.%Copy.impl_witness.a09, element0 [concrete = constants.%Int.as.Copy.impl.Op.ec0]
// CHECK:STDOUT:   %bound_method.loc16_45.7: <bound method> = bound_method %.loc16_45.15, %impl.elem0.loc16_45.3
// CHECK:STDOUT:   %specific_fn.loc16_45.5: <specific function> = specific_function %impl.elem0.loc16_45.3, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc16_45.8: <bound method> = bound_method %.loc16_45.15, %specific_fn.loc16_45.5
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc16_45.8(%.loc16_45.15)
// CHECK:STDOUT:   %.loc16_46.3: ref %i32 = class_element_access %record.var, element1
// CHECK:STDOUT:   %.loc16_46.4: init %i32 to %.loc16_46.3 = in_place_init %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:   %.loc16_46.5: init %Record to %record.var = class_init (%Make.call, %.loc16_46.4)
// CHECK:STDOUT:   %.loc16_3.1: init %Record = converted %.loc16_46.2, %.loc16_46.5
// CHECK:STDOUT:   assign %record.var, %.loc16_3.1
// CHECK:STDOUT:   %Record.ref: type = name_ref Record, file.%Record.decl [concrete = constants.%Record]
// CHECK:STDOUT:   %record: ref %Record = wrapper_binding record, %record.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %record.patt: %pattern_type.afd = ref_binding_pattern record [concrete = constants.%record.patt]
// CHECK:STDOUT:     %record.var_patt: %pattern_type.afd = var_pattern %record.patt [concrete = constants.%record.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Destroy.facet.loc16_3.1: %Destroy.type = facet_value constants.%Record, (constants.%DestroyImpl.impl_witness.73c4, constants.%custom_witness.b80ef6.19) [concrete = constants.%Destroy.facet.3b9]
// CHECK:STDOUT:   %.loc16_3.2: %Destroy.type = converted constants.%Record, %Destroy.facet.loc16_3.1 [concrete = constants.%Destroy.facet.3b9]
// CHECK:STDOUT:   %Destroy.facet.loc16_3.2: %Destroy.type = facet_value constants.%Record, (constants.%DestroyImpl.impl_witness.73c4, constants.%custom_witness.b80ef6.19) [concrete = constants.%Destroy.facet.3b9]
// CHECK:STDOUT:   %.loc16_3.3: %Destroy.type = converted constants.%Record, %Destroy.facet.loc16_3.2 [concrete = constants.%Destroy.facet.3b9]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc16_3: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%record.var)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_36.1(%self.param: ref %struct_type.id) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_36.2(%self.param: ref %Object) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_45.1(%self.param: ref %u1.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_45.2(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_45.3(%self.param: ref %tuple.type.294) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_45.4(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_45.5(%self.param: ref %tuple.type.9fb) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_45.6(%self.param: ref %.1ec) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_45.7(%self.param: ref %struct_type.discriminant.payload.d8d) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_45.8(%self.param: ref %ControlFlow.23b) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_3.1(%self.param: ref %struct_type.a.b.c34) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc16_3.1: ref %i32 = struct_access %self.param, element1
// CHECK:STDOUT:   %.loc16_3.2: ref %Object = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc16_3.1: %Destroy.type = facet_value constants.%Object, (constants.%DestroyImpl.impl_witness.093, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %.loc16_3.3: %Destroy.type = converted constants.%Object, %Destroy.facet.loc16_3.1 [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %Destroy.facet.loc16_3.2: %Destroy.type = facet_value constants.%Object, (constants.%DestroyImpl.impl_witness.093, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %.loc16_3.4: %Destroy.type = converted constants.%Object, %Destroy.facet.loc16_3.2 [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc16_3.2)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_3.2(%self.param: ref %Record) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %b.ref: %Record.elem.c29 = name_ref b, @Record.%field_decl.loc10 [concrete = @Record.%field_decl.loc10]
// CHECK:STDOUT:   %.loc16_3.1: ref %i32 = class_element_access %self.param, element1
// CHECK:STDOUT:   %a.ref: %Record.elem.b6f = name_ref a, @Record.%field_decl.loc9 [concrete = @Record.%field_decl.loc9]
// CHECK:STDOUT:   %.loc16_3.2: ref %Object = class_element_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc16_3.1: %Destroy.type = facet_value constants.%Object, (constants.%DestroyImpl.impl_witness.093, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %.loc16_3.3: %Destroy.type = converted constants.%Object, %Destroy.facet.loc16_3.1 [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %Destroy.facet.loc16_3.2: %Destroy.type = facet_value constants.%Object, (constants.%DestroyImpl.impl_witness.093, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %.loc16_3.4: %Destroy.type = converted constants.%Object, %Destroy.facet.loc16_3.2 [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc16_3.2)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- returned_literal.carbon = $returned_literal
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Object: type = class_type @Object [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.093: <witness> = impl_witness @Object.as.DestroyImpl.impl.%DestroyImpl.impl_witness_table [concrete]
// CHECK:STDOUT:   %struct_type.id: type = struct_type {.id: %i32} [concrete]
// CHECK:STDOUT:   %Make.type: type = fn_type @Make [concrete]
// CHECK:STDOUT:   %Make: %Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %Outcome: type = class_type @Outcome [concrete]
// CHECK:STDOUT:   %struct_type.a.b.c34: type = struct_type {.a: %Object, .b: %i32} [concrete]
// CHECK:STDOUT:   %Try.type: type = facet_type <@Try> [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %u1.builtin: type = int_type unsigned, %int_1.5b8 [concrete]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %Try.impl_witness.efb: <witness> = impl_witness @Outcome.as.Try.impl.%Try.impl_witness_table [concrete]
// CHECK:STDOUT:   %ControlFlow.23b: type = class_type @ControlFlow, @ControlFlow(%i32, %empty_tuple.type) [concrete]
// CHECK:STDOUT:   %Outcome.as.Try.impl.FromBreak.type: type = fn_type @Outcome.as.Try.impl.FromBreak [concrete]
// CHECK:STDOUT:   %Outcome.as.Try.impl.FromBreak: %Outcome.as.Try.impl.FromBreak.type = struct_value () [concrete]
// CHECK:STDOUT:   %Try.facet.596: %Try.type = facet_value %Outcome, (%Try.impl_witness.efb) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type.005: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Try.facet.596) [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %T.ee8: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.7cc: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.type.721: type = fn_type @T.as_type.as.OptionalStorage.impl.Get, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.cef: %T.as_type.as.OptionalStorage.impl.Get.type.721 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.53b: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.ab3: %T.as_type.as.OptionalStorage.impl.Has.type.53b = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.327: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.2b4: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.a27: %Destroy.type = facet_value %DefaultOptionalStorage.7cc, (%DestroyImpl.lookup_impl_witness.2b4, %SubobjectDestroy.lookup_impl_witness.327) [symbolic]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.37b: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.ccd: %T.as_type.as.DestroyImpl.impl.Op.type.37b = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc19_26.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.825: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.6dc: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.825) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.032: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.9dc: %Int.as.Copy.impl.Op.type.032 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.a09: <witness> = impl_witness imports.%Copy.impl_witness_table.d7c, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value.134: %facet_type.130 = facet_value %i32, (%DestroyImpl.impl_witness.6dc, %custom_witness.b80ef6.2, %Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.4c4: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.0b4, @T.as_type.as.OptionalStorage.impl(%facet_value.134) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.16e: %OptionalStorage.type = facet_value %i32, (%OptionalStorage.impl_witness.4c4) [concrete]
// CHECK:STDOUT:   %Optional.9d6: type = class_type @Optional, @Optional(%OptionalStorage.facet.16e) [concrete]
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
// CHECK:STDOUT:   %facet_type.43d: type = facet_type <@OptionalStorage & @Destroy> [concrete]
// CHECK:STDOUT:   %T.5db: %facet_type.43d = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.type.7aa: type = fn_type @Optional.as.Try.impl.Branch, @Optional.as.Try.impl(%T.5db) [symbolic]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.66f: %Optional.as.Try.impl.Branch.type.7aa = struct_value () [symbolic]
// CHECK:STDOUT:   %tuple.type.9fb: type = tuple_type (%empty_tuple.type) [concrete]
// CHECK:STDOUT:   %facet_value.f86: %facet_type.43d = facet_value %i32, (%DestroyImpl.impl_witness.6dc, %OptionalStorage.impl_witness.4c4, %custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %Try.impl_witness.645: <witness> = impl_witness imports.%Try.impl_witness_table, @Optional.as.Try.impl(%facet_value.f86) [concrete]
// CHECK:STDOUT:   %Try.facet.8d4: %Try.type = facet_value %Optional.9d6, (%Try.impl_witness.645) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.abd: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet.8d4) [concrete]
// CHECK:STDOUT:   %.997: type = fn_type_with_self_type %Try.WithSelf.Branch.type.abd, %Try.facet.8d4 [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.type.6dd: type = fn_type @Optional.as.Try.impl.Branch, @Optional.as.Try.impl(%facet_value.f86) [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.360: %Optional.as.Try.impl.Branch.type.6dd = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.specific_fn: <specific function> = specific_function %Optional.as.Try.impl.Branch.360, @Optional.as.Try.impl.Branch(%facet_value.f86) [concrete]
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
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.9: type = fn_type @SubobjectDestroy.WithSelf.Op.loc21_22.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.9: %SubobjectDestroy.WithSelf.Op.type.6870fd.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.030: %Destroy.type = facet_value %Object, (%DestroyImpl.impl_witness.093, %custom_witness.b80ef6.9) [concrete]
// CHECK:STDOUT:   %.a22: type = fn_type_with_self_type %Try.WithSelf.FromBreak.type.005, %Try.facet.596 [concrete]
// CHECK:STDOUT:   %Copy.facet.b1b: %Copy.type = facet_value %i32, (%Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.c66: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.b1b) [concrete]
// CHECK:STDOUT:   %.0fb: type = fn_type_with_self_type %Copy.WithSelf.Op.type.c66, %Copy.facet.b1b [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.1ce: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.ec0: %Int.as.Copy.impl.Op.type.1ce = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.ec0, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.ee66: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.a27)]
// CHECK:STDOUT:   %Core.import_ref.ef8 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.16eb = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.cbc: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.53b) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.ab3)]
// CHECK:STDOUT:   %Core.import_ref.59e: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get.type (%T.as_type.as.OptionalStorage.impl.Get.type.721) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get (constants.%T.as_type.as.OptionalStorage.impl.Get.cef)]
// CHECK:STDOUT:   %Core.import_ref.0cd = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.0b4 = impl_witness_table (%Core.import_ref.ee66, %Core.import_ref.ef8, %Core.import_ref.16eb, %Core.import_ref.cbc, %Core.import_ref.59e, %Core.import_ref.0cd), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.d14d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.37b) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.ccd)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.d14d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.69b: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.032) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.9dc)]
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.69b), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.0a4: @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.2dc = impl_witness_table (%Core.import_ref.0a4), @Core.IntLiteral.as.ImplicitAs.impl.0a5 [concrete]
// CHECK:STDOUT:   %Core.import_ref.727 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.f64 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.5e1: @Optional.as.Try.impl.%Optional.as.Try.impl.Branch.type (%Optional.as.Try.impl.Branch.type.7aa) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.Try.impl.%Optional.as.Try.impl.Branch (constants.%Optional.as.Try.impl.Branch.66f)]
// CHECK:STDOUT:   %Core.import_ref.879 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Try.impl_witness_table = impl_witness_table (%Core.import_ref.727, %Core.import_ref.f64, %Core.import_ref.5e1, %Core.import_ref.879), @Optional.as.Try.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.ac4: @Core.IntLiteral.as.ImplicitAs.impl.b0c.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.bad) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.b0c.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.9c7)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.9a7 = impl_witness_table (%Core.import_ref.ac4), @Core.IntLiteral.as.ImplicitAs.impl.b0c [concrete]
// CHECK:STDOUT:   %Core.import_ref.602: @UInt.as.EqWith.impl.dc4.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.4f4) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.dc4.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.ea9)]
// CHECK:STDOUT:   %Core.import_ref.3bd = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.a6f = impl_witness_table (%Core.import_ref.602, %Core.import_ref.3bd), @UInt.as.EqWith.impl.dc4 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%x.param: %Optional.9d6) -> out %return.param: %Outcome {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Make.ref: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:   %int_1.loc21_21: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %.loc21_32.1: ref %Object = class_element_access %return.param, element0
// CHECK:STDOUT:   %impl.elem0.loc21_21: %.8f2 = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c66]
// CHECK:STDOUT:   %bound_method.loc21_21.1: <bound method> = bound_method %int_1.loc21_21, %impl.elem0.loc21_21 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.9c8]
// CHECK:STDOUT:   %specific_fn.loc21_21: <specific function> = specific_function %impl.elem0.loc21_21, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1]
// CHECK:STDOUT:   %bound_method.loc21_21.2: <bound method> = bound_method %int_1.loc21_21, %specific_fn.loc21_21 [concrete = constants.%bound_method.5fc]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc21_21: init %i32 = call %bound_method.loc21_21.2(%int_1.loc21_21) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc21_21.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc21_21 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc21_21.2: %i32 = converted %int_1.loc21_21, %.loc21_21.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %Make.call: init %Object to %.loc21_32.1 = call %Make.ref(%.loc21_21.2)
// CHECK:STDOUT:   %x.ref: %Optional.9d6 = name_ref x, %x
// CHECK:STDOUT:   %impl.elem2: %.997 = impl_witness_access constants.%Try.impl_witness.645, element2 [concrete = constants.%Optional.as.Try.impl.Branch.360]
// CHECK:STDOUT:   %bound_method.loc21_31.1: <bound method> = bound_method %x.ref, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc21_31.1: <specific function> = specific_function %impl.elem2, @Optional.as.Try.impl.Branch(constants.%facet_value.f86) [concrete = constants.%Optional.as.Try.impl.Branch.specific_fn]
// CHECK:STDOUT:   %bound_method.loc21_31.2: <bound method> = bound_method %x.ref, %specific_fn.loc21_31.1
// CHECK:STDOUT:   %.loc21_31.1: ref %ControlFlow.23b = temporary_storage
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.call: init %ControlFlow.23b to %.loc21_31.1 = call %bound_method.loc21_31.2(%x.ref)
// CHECK:STDOUT:   %.loc21_31.2: ref %ControlFlow.23b = temporary %.loc21_31.1, %Optional.as.Try.impl.Branch.call
// CHECK:STDOUT:   %int_1.loc21_31: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc21_31.1: %.8e1 = impl_witness_access constants.%ImplicitAs.impl_witness.291, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.761]
// CHECK:STDOUT:   %bound_method.loc21_31.3: <bound method> = bound_method %int_1.loc21_31, %impl.elem0.loc21_31.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.50f]
// CHECK:STDOUT:   %specific_fn.loc21_31.2: <specific function> = specific_function %impl.elem0.loc21_31.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.014]
// CHECK:STDOUT:   %bound_method.loc21_31.4: <bound method> = bound_method %int_1.loc21_31, %specific_fn.loc21_31.2 [concrete = constants.%bound_method.564]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc21_31: init %u1 = call %bound_method.loc21_31.4(%int_1.loc21_31) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc21_31.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc21_31 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc21_31.4: %u1 = converted %int_1.loc21_31, %.loc21_31.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc21_31.5: ref %u1 = class_element_access %.loc21_31.2, element0
// CHECK:STDOUT:   %impl.elem0.loc21_31.2: %.de23 = impl_witness_access constants.%EqWith.impl_witness.077, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.c2c]
// CHECK:STDOUT:   %bound_method.loc21_31.5: <bound method> = bound_method %.loc21_31.4, %impl.elem0.loc21_31.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc21_31.3: <specific function> = specific_function %impl.elem0.loc21_31.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.1d6]
// CHECK:STDOUT:   %bound_method.loc21_31.6: <bound method> = bound_method %.loc21_31.4, %specific_fn.loc21_31.3 [concrete = constants.%bound_method.1d9]
// CHECK:STDOUT:   %.loc21_31.6: %u1 = acquire_value %.loc21_31.5
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc21_31.6(%.loc21_31.4, %.loc21_31.6)
// CHECK:STDOUT:   %.loc21_31.7: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc21_31.8: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc21_31.7
// CHECK:STDOUT:   if %.loc21_31.8 br !.loc21_31.1 else br !.loc21_31.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc21_31.1:
// CHECK:STDOUT:   %.loc21_22.1: ref %Object = temporary %.loc21_32.1, %Make.call
// CHECK:STDOUT:   %Destroy.facet.loc21_22.1: %Destroy.type = facet_value constants.%Object, (constants.%DestroyImpl.impl_witness.093, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %.loc21_22.2: %Destroy.type = converted constants.%Object, %Destroy.facet.loc21_22.1 [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %Destroy.facet.loc21_22.2: %Destroy.type = facet_value constants.%Object, (constants.%DestroyImpl.impl_witness.093, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %.loc21_22.3: %Destroy.type = converted constants.%Object, %Destroy.facet.loc21_22.2 [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc21_22.1)
// CHECK:STDOUT:   %.loc21_31.9: ref %.1ec = class_element_access %.loc21_31.2, element1
// CHECK:STDOUT:   %.loc21_31.10: ref %tuple.type.9fb = class_element_access %.loc21_31.9, element1
// CHECK:STDOUT:   %tuple.elem0.loc21_31.1: ref %empty_tuple.type = tuple_access %.loc21_31.10, element0
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %.loc21_31.11: %empty_tuple.type = converted %tuple.elem0.loc21_31.1, %empty_tuple [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %Try.facet: %Try.type = facet_value constants.%Outcome, (constants.%Try.impl_witness.efb) [concrete = constants.%Try.facet.596]
// CHECK:STDOUT:   %.loc21_31.12: %Try.type = converted constants.%Outcome, %Try.facet [concrete = constants.%Try.facet.596]
// CHECK:STDOUT:   %impl.elem3: %.a22 = impl_witness_access constants.%Try.impl_witness.efb, element3 [concrete = constants.%Outcome.as.Try.impl.FromBreak]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Outcome.as.Try.impl.FromBreak.call: init %Outcome to %.loc19_32.1 = call %impl.elem3(%.loc21_31.11)
// CHECK:STDOUT:   return %Outcome.as.Try.impl.FromBreak.call to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc21_31.2:
// CHECK:STDOUT:   %.loc21_31.13: ref %.1ec = class_element_access %.loc21_31.2, element1
// CHECK:STDOUT:   %.loc21_31.14: ref %tuple.type.294 = class_element_access %.loc21_31.13, element0
// CHECK:STDOUT:   %tuple.elem0.loc21_31.2: ref %i32 = tuple_access %.loc21_31.14, element0
// CHECK:STDOUT:   %.loc21_31.15: %i32 = acquire_value %tuple.elem0.loc21_31.2
// CHECK:STDOUT:   %.loc21_32.2: %struct_type.a.b.c34 = struct_literal (%Make.call, %.loc21_31.15)
// CHECK:STDOUT:   %impl.elem0.loc21_31.3: %.0fb = impl_witness_access constants.%Copy.impl_witness.a09, element0 [concrete = constants.%Int.as.Copy.impl.Op.ec0]
// CHECK:STDOUT:   %bound_method.loc21_31.7: <bound method> = bound_method %.loc21_31.15, %impl.elem0.loc21_31.3
// CHECK:STDOUT:   %specific_fn.loc21_31.4: <specific function> = specific_function %impl.elem0.loc21_31.3, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc21_31.8: <bound method> = bound_method %.loc21_31.15, %specific_fn.loc21_31.4
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc21_31.8(%.loc21_31.15)
// CHECK:STDOUT:   %.loc21_32.3: ref %i32 = class_element_access %return.param, element1
// CHECK:STDOUT:   %.loc21_32.4: init %i32 to %.loc21_32.3 = in_place_init %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:   %.loc21_32.5: init %Outcome to %return.param = class_init (%Make.call, %.loc21_32.4)
// CHECK:STDOUT:   %.loc21_33: init %Outcome = converted %.loc21_32.2, %.loc21_32.5
// CHECK:STDOUT:   return %.loc21_33 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_22.1(%self.param: ref %struct_type.id) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_22.2(%self.param: ref %Object) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_31.1(%self.param: ref %u1.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_31.2(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_31.3(%self.param: ref %tuple.type.294) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_31.4(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_31.5(%self.param: ref %tuple.type.9fb) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_31.6(%self.param: ref %.1ec) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_31.7(%self.param: ref %struct_type.discriminant.payload.d8d) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_31.8(%self.param: ref %ControlFlow.23b) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- assigned_literal.carbon = $assigned_literal
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Object: type = class_type @Object [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.093: <witness> = impl_witness @Object.as.DestroyImpl.impl.%DestroyImpl.impl_witness_table [concrete]
// CHECK:STDOUT:   %struct_type.id: type = struct_type {.id: %i32} [concrete]
// CHECK:STDOUT:   %Make.type: type = fn_type @Make [concrete]
// CHECK:STDOUT:   %Make: %Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %Record: type = class_type @Record [concrete]
// CHECK:STDOUT:   %Record.elem.b6f: type = unbound_element_type %Record, %Object [concrete]
// CHECK:STDOUT:   %Record.elem.c29: type = unbound_element_type %Record, %i32 [concrete]
// CHECK:STDOUT:   %struct_type.a.b.c34: type = struct_type {.a: %Object, .b: %i32} [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %T.ee8: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.7cc: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.type.721: type = fn_type @T.as_type.as.OptionalStorage.impl.Get, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.cef: %T.as_type.as.OptionalStorage.impl.Get.type.721 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.53b: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.ab3: %T.as_type.as.OptionalStorage.impl.Has.type.53b = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.type.667: type = fn_type @T.as_type.as.OptionalStorage.impl.None, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.116: %T.as_type.as.OptionalStorage.impl.None.type.667 = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.327: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.2b4: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.a27: %Destroy.type = facet_value %DefaultOptionalStorage.7cc, (%DestroyImpl.lookup_impl_witness.2b4, %SubobjectDestroy.lookup_impl_witness.327) [symbolic]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.37b: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.ccd: %T.as_type.as.DestroyImpl.impl.Op.type.37b = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc14_46.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.825: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.6dc: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.825) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.032: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.9dc: %Int.as.Copy.impl.Op.type.032 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.a09: <witness> = impl_witness imports.%Copy.impl_witness_table.d7c, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value.134: %facet_type.130 = facet_value %i32, (%DestroyImpl.impl_witness.6dc, %custom_witness.b80ef6.2, %Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.4c4: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.0b4, @T.as_type.as.OptionalStorage.impl(%facet_value.134) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.16e: %OptionalStorage.type = facet_value %i32, (%OptionalStorage.impl_witness.4c4) [concrete]
// CHECK:STDOUT:   %Optional.9d6: type = class_type @Optional, @Optional(%OptionalStorage.facet.16e) [concrete]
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
// CHECK:STDOUT:   %Try.type: type = facet_type <@Try> [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %u1.builtin: type = int_type unsigned, %int_1.5b8 [concrete]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %facet_type.43d: type = facet_type <@OptionalStorage & @Destroy> [concrete]
// CHECK:STDOUT:   %T.5db: %facet_type.43d = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.type.61c: type = fn_type @Optional.as.Try.impl.FromBreak, @Optional.as.Try.impl(%T.5db) [symbolic]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.9c5: %Optional.as.Try.impl.FromBreak.type.61c = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.type.7aa: type = fn_type @Optional.as.Try.impl.Branch, @Optional.as.Try.impl(%T.5db) [symbolic]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.66f: %Optional.as.Try.impl.Branch.type.7aa = struct_value () [symbolic]
// CHECK:STDOUT:   %tuple.type.9fb: type = tuple_type (%empty_tuple.type) [concrete]
// CHECK:STDOUT:   %facet_value.f86: %facet_type.43d = facet_value %i32, (%DestroyImpl.impl_witness.6dc, %OptionalStorage.impl_witness.4c4, %custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %Try.impl_witness.645: <witness> = impl_witness imports.%Try.impl_witness_table, @Optional.as.Try.impl(%facet_value.f86) [concrete]
// CHECK:STDOUT:   %Try.facet: %Try.type = facet_value %Optional.9d6, (%Try.impl_witness.645) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.abd: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type.db2: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Try.facet) [concrete]
// CHECK:STDOUT:   %.997: type = fn_type_with_self_type %Try.WithSelf.Branch.type.abd, %Try.facet [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.type.6dd: type = fn_type @Optional.as.Try.impl.Branch, @Optional.as.Try.impl(%facet_value.f86) [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.360: %Optional.as.Try.impl.Branch.type.6dd = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.type.eb4: type = fn_type @Optional.as.Try.impl.FromBreak, @Optional.as.Try.impl(%facet_value.f86) [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.b55: %Optional.as.Try.impl.FromBreak.type.eb4 = struct_value () [concrete]
// CHECK:STDOUT:   %ControlFlow.23b: type = class_type @ControlFlow, @ControlFlow(%i32, %empty_tuple.type) [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.specific_fn: <specific function> = specific_function %Optional.as.Try.impl.Branch.360, @Optional.as.Try.impl.Branch(%facet_value.f86) [concrete]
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
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.9: type = fn_type @SubobjectDestroy.WithSelf.Op.loc16_24.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.9: %SubobjectDestroy.WithSelf.Op.type.6870fd.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %.da6: type = fn_type_with_self_type %Try.WithSelf.FromBreak.type.db2, %Try.facet [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.specific_fn: <specific function> = specific_function %Optional.as.Try.impl.FromBreak.b55, @Optional.as.Try.impl.FromBreak(%facet_value.f86) [concrete]
// CHECK:STDOUT:   %Destroy.facet.030: %Destroy.type = facet_value %Object, (%DestroyImpl.impl_witness.093, %custom_witness.b80ef6.9) [concrete]
// CHECK:STDOUT:   %Copy.facet.b1b: %Copy.type = facet_value %i32, (%Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.c66: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.b1b) [concrete]
// CHECK:STDOUT:   %.0fb: type = fn_type_with_self_type %Copy.WithSelf.Op.type.c66, %Copy.facet.b1b [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.1ce: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.ec0: %Int.as.Copy.impl.Op.type.1ce = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.ec0, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.19: type = fn_type @SubobjectDestroy.WithSelf.Op.loc16_3.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.19: %SubobjectDestroy.WithSelf.Op.type.6870fd.19 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.19: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.19), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.558: %SubobjectDestroy.type = facet_value %Record, (%custom_witness.b80ef6.19) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.73c4: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.558) [concrete]
// CHECK:STDOUT:   %Destroy.facet.3b9: %Destroy.type = facet_value %Record, (%DestroyImpl.impl_witness.73c4, %custom_witness.b80ef6.19) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.ee66: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.a27)]
// CHECK:STDOUT:   %Core.import_ref.11d: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None.type (%T.as_type.as.OptionalStorage.impl.None.type.667) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None (constants.%T.as_type.as.OptionalStorage.impl.None.116)]
// CHECK:STDOUT:   %Core.import_ref.16eb = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.cbc: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.53b) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.ab3)]
// CHECK:STDOUT:   %Core.import_ref.59e: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get.type (%T.as_type.as.OptionalStorage.impl.Get.type.721) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get (constants.%T.as_type.as.OptionalStorage.impl.Get.cef)]
// CHECK:STDOUT:   %Core.import_ref.0cd = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.0b4 = impl_witness_table (%Core.import_ref.ee66, %Core.import_ref.11d, %Core.import_ref.16eb, %Core.import_ref.cbc, %Core.import_ref.59e, %Core.import_ref.0cd), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.d14d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.37b) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.ccd)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.d14d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.69b: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.032) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.9dc)]
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.69b), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.0a4: @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.2dc = impl_witness_table (%Core.import_ref.0a4), @Core.IntLiteral.as.ImplicitAs.impl.0a5 [concrete]
// CHECK:STDOUT:   %Core.import_ref.727 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.f64 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.5e1: @Optional.as.Try.impl.%Optional.as.Try.impl.Branch.type (%Optional.as.Try.impl.Branch.type.7aa) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.Try.impl.%Optional.as.Try.impl.Branch (constants.%Optional.as.Try.impl.Branch.66f)]
// CHECK:STDOUT:   %Core.import_ref.6a36: @Optional.as.Try.impl.%Optional.as.Try.impl.FromBreak.type (%Optional.as.Try.impl.FromBreak.type.61c) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.Try.impl.%Optional.as.Try.impl.FromBreak (constants.%Optional.as.Try.impl.FromBreak.9c5)]
// CHECK:STDOUT:   %Try.impl_witness_table = impl_witness_table (%Core.import_ref.727, %Core.import_ref.f64, %Core.import_ref.5e1, %Core.import_ref.6a36), @Optional.as.Try.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.ac4: @Core.IntLiteral.as.ImplicitAs.impl.b0c.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.bad) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.b0c.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.9c7)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.9a7 = impl_witness_table (%Core.import_ref.ac4), @Core.IntLiteral.as.ImplicitAs.impl.b0c [concrete]
// CHECK:STDOUT:   %Core.import_ref.602: @UInt.as.EqWith.impl.dc4.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.4f4) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.dc4.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.ea9)]
// CHECK:STDOUT:   %Core.import_ref.3bd = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.a6f = impl_witness_table (%Core.import_ref.602, %Core.import_ref.3bd), @UInt.as.EqWith.impl.dc4 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%record.param: ref %Record, %x.param: %Optional.9d6) -> out %return.param: %Optional.9d6 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %record.ref: ref %Record = name_ref record, %record
// CHECK:STDOUT:   %Make.ref: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:   %int_1.loc16_23: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %.loc16_34.1: ref %Object = splice_block %.loc16_34.2 {
// CHECK:STDOUT:     %.loc16_10.1: ref %Record = assign_storage %record.ref
// CHECK:STDOUT:     %.loc16_34.2: ref %Object = class_element_access %.loc16_10.1, element0
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %impl.elem0.loc16_23: %.8f2 = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c66]
// CHECK:STDOUT:   %bound_method.loc16_23.1: <bound method> = bound_method %int_1.loc16_23, %impl.elem0.loc16_23 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.9c8]
// CHECK:STDOUT:   %specific_fn.loc16_23: <specific function> = specific_function %impl.elem0.loc16_23, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1]
// CHECK:STDOUT:   %bound_method.loc16_23.2: <bound method> = bound_method %int_1.loc16_23, %specific_fn.loc16_23 [concrete = constants.%bound_method.5fc]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc16_23: init %i32 = call %bound_method.loc16_23.2(%int_1.loc16_23) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc16_23.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc16_23 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc16_23.2: %i32 = converted %int_1.loc16_23, %.loc16_23.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %Make.call: init %Object to %.loc16_34.1 = call %Make.ref(%.loc16_23.2)
// CHECK:STDOUT:   %x.ref: %Optional.9d6 = name_ref x, %x
// CHECK:STDOUT:   %impl.elem2: %.997 = impl_witness_access constants.%Try.impl_witness.645, element2 [concrete = constants.%Optional.as.Try.impl.Branch.360]
// CHECK:STDOUT:   %bound_method.loc16_33.1: <bound method> = bound_method %x.ref, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc16_33.1: <specific function> = specific_function %impl.elem2, @Optional.as.Try.impl.Branch(constants.%facet_value.f86) [concrete = constants.%Optional.as.Try.impl.Branch.specific_fn]
// CHECK:STDOUT:   %bound_method.loc16_33.2: <bound method> = bound_method %x.ref, %specific_fn.loc16_33.1
// CHECK:STDOUT:   %.loc16_33.1: ref %ControlFlow.23b = temporary_storage
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.call: init %ControlFlow.23b to %.loc16_33.1 = call %bound_method.loc16_33.2(%x.ref)
// CHECK:STDOUT:   %.loc16_33.2: ref %ControlFlow.23b = temporary %.loc16_33.1, %Optional.as.Try.impl.Branch.call
// CHECK:STDOUT:   %int_1.loc16_33: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc16_33.1: %.8e1 = impl_witness_access constants.%ImplicitAs.impl_witness.291, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.761]
// CHECK:STDOUT:   %bound_method.loc16_33.3: <bound method> = bound_method %int_1.loc16_33, %impl.elem0.loc16_33.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.50f]
// CHECK:STDOUT:   %specific_fn.loc16_33.2: <specific function> = specific_function %impl.elem0.loc16_33.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.014]
// CHECK:STDOUT:   %bound_method.loc16_33.4: <bound method> = bound_method %int_1.loc16_33, %specific_fn.loc16_33.2 [concrete = constants.%bound_method.564]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc16_33: init %u1 = call %bound_method.loc16_33.4(%int_1.loc16_33) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc16_33.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc16_33 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc16_33.4: %u1 = converted %int_1.loc16_33, %.loc16_33.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc16_33.5: ref %u1 = class_element_access %.loc16_33.2, element0
// CHECK:STDOUT:   %impl.elem0.loc16_33.2: %.de23 = impl_witness_access constants.%EqWith.impl_witness.077, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.c2c]
// CHECK:STDOUT:   %bound_method.loc16_33.5: <bound method> = bound_method %.loc16_33.4, %impl.elem0.loc16_33.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc16_33.3: <specific function> = specific_function %impl.elem0.loc16_33.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.1d6]
// CHECK:STDOUT:   %bound_method.loc16_33.6: <bound method> = bound_method %.loc16_33.4, %specific_fn.loc16_33.3 [concrete = constants.%bound_method.1d9]
// CHECK:STDOUT:   %.loc16_33.6: %u1 = acquire_value %.loc16_33.5
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc16_33.6(%.loc16_33.4, %.loc16_33.6)
// CHECK:STDOUT:   %.loc16_33.7: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc16_33.8: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc16_33.7
// CHECK:STDOUT:   if %.loc16_33.8 br !.loc16_33.1 else br !.loc16_33.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc16_33.1:
// CHECK:STDOUT:   %.loc16_33.9: ref %.1ec = class_element_access %.loc16_33.2, element1
// CHECK:STDOUT:   %.loc16_33.10: ref %tuple.type.9fb = class_element_access %.loc16_33.9, element1
// CHECK:STDOUT:   %tuple.elem0.loc16_33.1: ref %empty_tuple.type = tuple_access %.loc16_33.10, element0
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %.loc16_33.11: %empty_tuple.type = converted %tuple.elem0.loc16_33.1, %empty_tuple [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %Try.facet: %Try.type = facet_value constants.%Optional.9d6, (constants.%Try.impl_witness.645) [concrete = constants.%Try.facet]
// CHECK:STDOUT:   %.loc16_33.12: %Try.type = converted constants.%Optional.9d6, %Try.facet [concrete = constants.%Try.facet]
// CHECK:STDOUT:   %impl.elem3: %.da6 = impl_witness_access constants.%Try.impl_witness.645, element3 [concrete = constants.%Optional.as.Try.impl.FromBreak.b55]
// CHECK:STDOUT:   %specific_fn.loc16_33.4: <specific function> = specific_function %impl.elem3, @Optional.as.Try.impl.FromBreak(constants.%facet_value.f86) [concrete = constants.%Optional.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.call: init %Optional.9d6 to %.loc14_69.1 = call %specific_fn.loc16_33.4(%.loc16_33.11)
// CHECK:STDOUT:   %.loc16_33.13: bool = init_is_part_of %Make.call, %record.ref
// CHECK:STDOUT:   if %.loc16_33.13 br !.loc16_33.3 else br !.loc16_33.4
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc16_33.4:
// CHECK:STDOUT:   %.loc16_24.1: ref %Object = temporary %.loc16_34.1, %Make.call
// CHECK:STDOUT:   %Destroy.facet.loc16_24.1: %Destroy.type = facet_value constants.%Object, (constants.%DestroyImpl.impl_witness.093, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %.loc16_24.2: %Destroy.type = converted constants.%Object, %Destroy.facet.loc16_24.1 [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %Destroy.facet.loc16_24.2: %Destroy.type = facet_value constants.%Object, (constants.%DestroyImpl.impl_witness.093, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %.loc16_24.3: %Destroy.type = converted constants.%Object, %Destroy.facet.loc16_24.2 [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc16_24: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc16_24.1)
// CHECK:STDOUT:   br !.loc16_33.3
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc16_33.3:
// CHECK:STDOUT:   return %Optional.as.Try.impl.FromBreak.call to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc16_33.2:
// CHECK:STDOUT:   %.loc16_33.14: ref %.1ec = class_element_access %.loc16_33.2, element1
// CHECK:STDOUT:   %.loc16_33.15: ref %tuple.type.294 = class_element_access %.loc16_33.14, element0
// CHECK:STDOUT:   %tuple.elem0.loc16_33.2: ref %i32 = tuple_access %.loc16_33.15, element0
// CHECK:STDOUT:   %.loc16_33.16: %i32 = acquire_value %tuple.elem0.loc16_33.2
// CHECK:STDOUT:   %.loc16_34.3: %struct_type.a.b.c34 = struct_literal (%Make.call, %.loc16_33.16)
// CHECK:STDOUT:   %impl.elem0.loc16_33.3: %.0fb = impl_witness_access constants.%Copy.impl_witness.a09, element0 [concrete = constants.%Int.as.Copy.impl.Op.ec0]
// CHECK:STDOUT:   %bound_method.loc16_33.7: <bound method> = bound_method %.loc16_33.16, %impl.elem0.loc16_33.3
// CHECK:STDOUT:   %specific_fn.loc16_33.5: <specific function> = specific_function %impl.elem0.loc16_33.3, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc16_33.8: <bound method> = bound_method %.loc16_33.16, %specific_fn.loc16_33.5
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc16_33.8(%.loc16_33.16)
// CHECK:STDOUT:   %.loc16_34.4: ref %i32 = class_element_access %.loc16_10.1, element1
// CHECK:STDOUT:   %.loc16_34.5: init %i32 to %.loc16_34.4 = in_place_init %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:   %.loc16_34.6: init %Record to %.loc16_10.1 = class_init (%Make.call, %.loc16_34.5)
// CHECK:STDOUT:   %.loc16_10.2: init %Record = converted %.loc16_34.3, %.loc16_34.6
// CHECK:STDOUT:   assign %.loc16_10.1, %.loc16_10.2
// CHECK:STDOUT:   %Destroy.facet.loc16_3.1: %Destroy.type = facet_value constants.%Record, (constants.%DestroyImpl.impl_witness.73c4, constants.%custom_witness.b80ef6.19) [concrete = constants.%Destroy.facet.3b9]
// CHECK:STDOUT:   %.loc16_3.1: %Destroy.type = converted constants.%Record, %Destroy.facet.loc16_3.1 [concrete = constants.%Destroy.facet.3b9]
// CHECK:STDOUT:   %Destroy.facet.loc16_3.2: %Destroy.type = facet_value constants.%Record, (constants.%DestroyImpl.impl_witness.73c4, constants.%custom_witness.b80ef6.19) [concrete = constants.%Destroy.facet.3b9]
// CHECK:STDOUT:   %.loc16_3.2: %Destroy.type = converted constants.%Record, %Destroy.facet.loc16_3.2 [concrete = constants.%Destroy.facet.3b9]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc16_3: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%record.ref)
// CHECK:STDOUT:   finish_assign %record.ref, %.loc16_10.1
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_24.1(%self.param: ref %struct_type.id) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_24.2(%self.param: ref %Object) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_33.1(%self.param: ref %u1.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_33.2(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_33.3(%self.param: ref %tuple.type.294) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_33.4(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_33.5(%self.param: ref %tuple.type.9fb) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_33.6(%self.param: ref %.1ec) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_33.7(%self.param: ref %struct_type.discriminant.payload.d8d) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_33.8(%self.param: ref %ControlFlow.23b) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_3.1(%self.param: ref %struct_type.a.b.c34) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc16_3.1: ref %i32 = struct_access %self.param, element1
// CHECK:STDOUT:   %.loc16_3.2: ref %Object = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc16_3.1: %Destroy.type = facet_value constants.%Object, (constants.%DestroyImpl.impl_witness.093, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %.loc16_3.3: %Destroy.type = converted constants.%Object, %Destroy.facet.loc16_3.1 [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %Destroy.facet.loc16_3.2: %Destroy.type = facet_value constants.%Object, (constants.%DestroyImpl.impl_witness.093, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %.loc16_3.4: %Destroy.type = converted constants.%Object, %Destroy.facet.loc16_3.2 [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc16_3.2)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_3.2(%self.param: ref %Record) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %b.ref: %Record.elem.c29 = name_ref b, @Record.%field_decl.loc10 [concrete = @Record.%field_decl.loc10]
// CHECK:STDOUT:   %.loc16_3.1: ref %i32 = class_element_access %self.param, element1
// CHECK:STDOUT:   %a.ref: %Record.elem.b6f = name_ref a, @Record.%field_decl.loc9 [concrete = @Record.%field_decl.loc9]
// CHECK:STDOUT:   %.loc16_3.2: ref %Object = class_element_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc16_3.1: %Destroy.type = facet_value constants.%Object, (constants.%DestroyImpl.impl_witness.093, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %.loc16_3.3: %Destroy.type = converted constants.%Object, %Destroy.facet.loc16_3.1 [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %Destroy.facet.loc16_3.2: %Destroy.type = facet_value constants.%Object, (constants.%DestroyImpl.impl_witness.093, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   %.loc16_3.4: %Destroy.type = converted constants.%Object, %Destroy.facet.loc16_3.2 [concrete = constants.%Destroy.facet.030]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc16_3.2)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- template.carbon = $template
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Object: type = class_type @Object [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.093: <witness> = impl_witness @Object.as.DestroyImpl.impl.%DestroyImpl.impl_witness_table [concrete]
// CHECK:STDOUT:   %struct_type.id: type = struct_type {.id: %i32} [concrete]
// CHECK:STDOUT:   %Make.type: type = fn_type @Make [concrete]
// CHECK:STDOUT:   %Make: %Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %Use.type: type = fn_type @Use [concrete]
// CHECK:STDOUT:   %Use: %Use.type = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.a4c109.1: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.67db0b.1: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.51d1c4.1: type = pattern_type %T.67db0b.1 [template]
// CHECK:STDOUT:   %x.param_patt.91d: %pattern_type.51d1c4.1 = value_param_pattern [template]
// CHECK:STDOUT:   %x.patt.260: %pattern_type.51d1c4.1 = wrapper_binding_pattern x, %x.param_patt.91d [template]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %T.ee8: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.7cc: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.type.721: type = fn_type @T.as_type.as.OptionalStorage.impl.Get, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.cef: %T.as_type.as.OptionalStorage.impl.Get.type.721 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.53b: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.ab3: %T.as_type.as.OptionalStorage.impl.Has.type.53b = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.type.667: type = fn_type @T.as_type.as.OptionalStorage.impl.None, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.116: %T.as_type.as.OptionalStorage.impl.None.type.667 = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.327: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.2b4: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.a27: %Destroy.type = facet_value %DefaultOptionalStorage.7cc, (%DestroyImpl.lookup_impl_witness.2b4, %SubobjectDestroy.lookup_impl_witness.327) [symbolic]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.37b: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.ccd: %T.as_type.as.DestroyImpl.impl.Op.type.37b = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc12_50.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.825: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.6dc: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.825) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.032: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.9dc: %Int.as.Copy.impl.Op.type.032 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.a09: <witness> = impl_witness imports.%Copy.impl_witness_table.d7c, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value.134: %facet_type.130 = facet_value %i32, (%DestroyImpl.impl_witness.6dc, %custom_witness.b80ef6.2, %Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.4c4: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.0b4, @T.as_type.as.OptionalStorage.impl(%facet_value.134) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.16e: %OptionalStorage.type = facet_value %i32, (%OptionalStorage.impl_witness.4c4) [concrete]
// CHECK:STDOUT:   %Optional.9d6: type = class_type @Optional, @Optional(%OptionalStorage.facet.16e) [concrete]
// CHECK:STDOUT:   %.8903: type = type_of_inst @F.%.loc14_13.7 [template]
// CHECK:STDOUT:   %.cc4: %.8903 = splice_inst @F.%.loc14_13.7 [template]
// CHECK:STDOUT:   %Try.type: type = facet_type <@Try> [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %u1.builtin: type = int_type unsigned, %int_1.5b8 [concrete]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %facet_type.43d: type = facet_type <@OptionalStorage & @Destroy> [concrete]
// CHECK:STDOUT:   %T.5db: %facet_type.43d = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.type.61c: type = fn_type @Optional.as.Try.impl.FromBreak, @Optional.as.Try.impl(%T.5db) [symbolic]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.9c5: %Optional.as.Try.impl.FromBreak.type.61c = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.type.7aa: type = fn_type @Optional.as.Try.impl.Branch, @Optional.as.Try.impl(%T.5db) [symbolic]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.66f: %Optional.as.Try.impl.Branch.type.7aa = struct_value () [symbolic]
// CHECK:STDOUT:   %tuple.type.9fb: type = tuple_type (%empty_tuple.type) [concrete]
// CHECK:STDOUT:   %complete_type.782: <witness> = complete_type_witness %empty_tuple.type [concrete]
// CHECK:STDOUT:   %facet_value.f86: %facet_type.43d = facet_value %i32, (%DestroyImpl.impl_witness.6dc, %OptionalStorage.impl_witness.4c4, %custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %Try.impl_witness.645: <witness> = impl_witness imports.%Try.impl_witness_table, @Optional.as.Try.impl(%facet_value.f86) [concrete]
// CHECK:STDOUT:   %Try.facet: %Try.type = facet_value %Optional.9d6, (%Try.impl_witness.645) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.abd: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type.db2: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Try.facet) [concrete]
// CHECK:STDOUT:   %.997: type = fn_type_with_self_type %Try.WithSelf.Branch.type.abd, %Try.facet [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.type.6dd: type = fn_type @Optional.as.Try.impl.Branch, @Optional.as.Try.impl(%facet_value.f86) [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.360: %Optional.as.Try.impl.Branch.type.6dd = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.type.eb4: type = fn_type @Optional.as.Try.impl.FromBreak, @Optional.as.Try.impl(%facet_value.f86) [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.b55: %Optional.as.Try.impl.FromBreak.type.eb4 = struct_value () [concrete]
// CHECK:STDOUT:   %ControlFlow.23b: type = class_type @ControlFlow, @ControlFlow(%i32, %empty_tuple.type) [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.specific_fn: <specific function> = specific_function %Optional.as.Try.impl.Branch.360, @Optional.as.Try.impl.Branch(%facet_value.f86) [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %.1ec: type = custom_layout_type {size=4, align=4, .Continue@0: %tuple.type.294, .Break@0: %tuple.type.9fb} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.d8d: type = struct_type {.discriminant: %u1, .payload: %.1ec} [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.aa2: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.bad: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.b0c(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.9c7: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.bad = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.291: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.9a7, @Core.IntLiteral.as.ImplicitAs.impl.b0c(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.aa2 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.291) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.6ab: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.8e1: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.6ab, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.d88: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.b0c(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.761: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.d88 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.761 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.761, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.564: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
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
// CHECK:STDOUT:   %.da6: type = fn_type_with_self_type %Try.WithSelf.FromBreak.type.db2, %Try.facet [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.specific_fn: <specific function> = specific_function %Optional.as.Try.impl.FromBreak.b55, @Optional.as.Try.impl.FromBreak(%facet_value.f86) [concrete]
// CHECK:STDOUT:   %.6fe: %.8903 = splice_inst @F.%.loc14_13.10 [template]
// CHECK:STDOUT:   %.8909: %empty_tuple.type = splice_inst @F.%.loc14_13.12 [template]
// CHECK:STDOUT:   %.d0f550.1: %empty_tuple.type = splice_inst @F.%.loc14_13.14 [template]
// CHECK:STDOUT:   %.e56: type = type_of_inst @F.%.loc14_18.5 [template]
// CHECK:STDOUT:   %.450: %.e56 = splice_inst @F.%.loc14_18.5 [template]
// CHECK:STDOUT:   %require_complete.df1: <witness> = require_complete_type %.e56 [template]
// CHECK:STDOUT:   %.0db: %.e56 = splice_inst @F.%.loc14_18.8 [template]
// CHECK:STDOUT:   %.7ab: %empty_tuple.type = splice_inst @F.%.loc14_18.10 [template]
// CHECK:STDOUT:   %.d0f550.2: %empty_tuple.type = splice_inst @F.%.loc14_13.16 [template]
// CHECK:STDOUT:   %x.param_patt.051: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.0f7: %pattern_type.d94 = wrapper_binding_pattern x, %x.param_patt.051 [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.c84: init %Object = splice_block %Make.call {
// CHECK:STDOUT:       %.04c: %i32 = specific_inst @F.%x.ref, @F(%i32)
// CHECK:STDOUT:       %.b13: ref %Object = temporary_storage
// CHECK:STDOUT:       %Make.call: init %Object to %.b13 = call %Make(%.04c)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.temporary: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.865150.1: ref %Object = temporary %.b13, %.c84
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.18: type = fn_type @SubobjectDestroy.WithSelf.Op.loc14_13.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.18: %SubobjectDestroy.WithSelf.Op.type.6870fd.18 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.18: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.18), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.030dd6.1: %Destroy.type = facet_value %Object, (%DestroyImpl.impl_witness.093, %custom_witness.b80ef6.18) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.87ad42.1: init %empty_tuple.type = splice_block %SelfDestruct.call.9df81d.2 {
// CHECK:STDOUT:       %Destroy.facet.030dd6.4: %Destroy.type = facet_value %Object, (%DestroyImpl.impl_witness.093, %custom_witness.b80ef6.18) [concrete = %Destroy.facet.030dd6.1]
// CHECK:STDOUT:       %.40c979.3: %Destroy.type = converted %Object, %Destroy.facet.030dd6.4 [concrete = %Destroy.facet.030dd6.1]
// CHECK:STDOUT:       %Destroy.facet.030dd6.5: %Destroy.type = facet_value %Object, (%DestroyImpl.impl_witness.093, %custom_witness.b80ef6.18) [concrete = %Destroy.facet.030dd6.1]
// CHECK:STDOUT:       %.40c979.4: %Destroy.type = converted %Object, %Destroy.facet.030dd6.5 [concrete = %Destroy.facet.030dd6.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call.9df81d.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.712fd6.3(%.865150.1)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.1: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.0e5: init %empty_tuple.type = splice_block %Use.call {
// CHECK:STDOUT:       %.865150.2: ref %Object = temporary %.b13, %.c84
// CHECK:STDOUT:       %.8bc: %Object = acquire_value %.865150.2
// CHECK:STDOUT:       %Use.call: init %empty_tuple.type = call %Use(%.8bc, @F.%.loc14_17.15)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.5: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.000: init %empty_tuple.type = splice_block %.0e5 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.6: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.87ad42.2: init %empty_tuple.type = splice_block %SelfDestruct.call.9df81d.1 {
// CHECK:STDOUT:       %Destroy.facet.030dd6.2: %Destroy.type = facet_value %Object, (%DestroyImpl.impl_witness.093, %custom_witness.b80ef6.18) [concrete = %Destroy.facet.030dd6.1]
// CHECK:STDOUT:       %.40c979.1: %Destroy.type = converted %Object, %Destroy.facet.030dd6.2 [concrete = %Destroy.facet.030dd6.1]
// CHECK:STDOUT:       %Destroy.facet.030dd6.3: %Destroy.type = facet_value %Object, (%DestroyImpl.impl_witness.093, %custom_witness.b80ef6.18) [concrete = %Destroy.facet.030dd6.1]
// CHECK:STDOUT:       %.40c979.2: %Destroy.type = converted %Object, %Destroy.facet.030dd6.3 [concrete = %Destroy.facet.030dd6.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call.9df81d.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.712fd6.2(%.865150.2)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.7: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.ee66: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.a27)]
// CHECK:STDOUT:   %Core.import_ref.11d: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None.type (%T.as_type.as.OptionalStorage.impl.None.type.667) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None (constants.%T.as_type.as.OptionalStorage.impl.None.116)]
// CHECK:STDOUT:   %Core.import_ref.16eb = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.cbc: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.53b) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.ab3)]
// CHECK:STDOUT:   %Core.import_ref.59e: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get.type (%T.as_type.as.OptionalStorage.impl.Get.type.721) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get (constants.%T.as_type.as.OptionalStorage.impl.Get.cef)]
// CHECK:STDOUT:   %Core.import_ref.0cd = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.0b4 = impl_witness_table (%Core.import_ref.ee66, %Core.import_ref.11d, %Core.import_ref.16eb, %Core.import_ref.cbc, %Core.import_ref.59e, %Core.import_ref.0cd), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.d14d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.37b) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.ccd)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.d14d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.69b: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.032) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.9dc)]
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.69b), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.727 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.f64 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.5e1: @Optional.as.Try.impl.%Optional.as.Try.impl.Branch.type (%Optional.as.Try.impl.Branch.type.7aa) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.Try.impl.%Optional.as.Try.impl.Branch (constants.%Optional.as.Try.impl.Branch.66f)]
// CHECK:STDOUT:   %Core.import_ref.6a36: @Optional.as.Try.impl.%Optional.as.Try.impl.FromBreak.type (%Optional.as.Try.impl.FromBreak.type.61c) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.Try.impl.%Optional.as.Try.impl.FromBreak (constants.%Optional.as.Try.impl.FromBreak.9c5)]
// CHECK:STDOUT:   %Try.impl_witness_table = impl_witness_table (%Core.import_ref.727, %Core.import_ref.f64, %Core.import_ref.5e1, %Core.import_ref.6a36), @Optional.as.Try.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.ac4: @Core.IntLiteral.as.ImplicitAs.impl.b0c.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.bad) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.b0c.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.9c7)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.9a7 = impl_witness_table (%Core.import_ref.ac4), @Core.IntLiteral.as.ImplicitAs.impl.b0c [concrete]
// CHECK:STDOUT:   %Core.import_ref.602: @UInt.as.EqWith.impl.dc4.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.4f4) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.dc4.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.ea9)]
// CHECK:STDOUT:   %Core.import_ref.3bd = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.a6f = impl_witness_table (%Core.import_ref.602, %Core.import_ref.3bd), @UInt.as.EqWith.impl.dc4 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @F(%T.loc12_16.2: type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %.loc14_13.7: <instruction> = call_action (%Make.ref, %x.ref), false [template]
// CHECK:STDOUT:   %.loc14_13.8: type = type_of_inst %.loc14_13.7 [template = %.loc14_13.8 (constants.%.8903)]
// CHECK:STDOUT:   %.loc14_13.9: @F.%.loc14_13.8 (%.8903) = splice_inst %.loc14_13.7 [template = %.loc14_13.9 (constants.%.cc4)]
// CHECK:STDOUT:   %.loc14_13.10: <instruction> = convert_to_category_action %.loc14_13.2, value_or_ref [template]
// CHECK:STDOUT:   %.loc14_13.11: @F.%.loc14_13.8 (%.8903) = splice_inst %.loc14_13.10 [template = %.loc14_13.11 (constants.%.6fe)]
// CHECK:STDOUT:   %.loc14_13.12: <instruction> = destroy_temporaries_action (%.loc14_13.10), invalid [template]
// CHECK:STDOUT:   %.loc14_13.13: %empty_tuple.type = splice_inst %.loc14_13.12 [template = %.loc14_13.13 (constants.%.8909)]
// CHECK:STDOUT:   %.loc14_13.14: <instruction> = destroy_temporaries_action (%.loc14_13.7), invalid [template]
// CHECK:STDOUT:   %.loc14_13.15: %empty_tuple.type = splice_inst %.loc14_13.14 [template = %.loc14_13.15 (constants.%.d0f550.1)]
// CHECK:STDOUT:   %.loc14_18.5: <instruction> = call_action (%Use.ref, %.loc14_13.2, %.loc14_17.15), false [template]
// CHECK:STDOUT:   %.loc14_18.6: type = type_of_inst %.loc14_18.5 [template = %.loc14_18.6 (constants.%.e56)]
// CHECK:STDOUT:   %.loc14_18.7: @F.%.loc14_18.6 (%.e56) = splice_inst %.loc14_18.5 [template = %.loc14_18.7 (constants.%.450)]
// CHECK:STDOUT:   %require_complete.loc14: <witness> = require_complete_type %.loc14_18.6 [template = %require_complete.loc14 (constants.%require_complete.df1)]
// CHECK:STDOUT:   %.loc14_18.8: <instruction> = convert_to_category_action %.loc14_18.2, discarded [template]
// CHECK:STDOUT:   %.loc14_18.9: @F.%.loc14_18.6 (%.e56) = splice_inst %.loc14_18.8 [template = %.loc14_18.9 (constants.%.0db)]
// CHECK:STDOUT:   %.loc14_18.10: <instruction> = destroy_temporaries_action (%.loc14_18.8, %.loc14_18.5), invalid [template]
// CHECK:STDOUT:   %.loc14_18.11: %empty_tuple.type = splice_inst %.loc14_18.10 [template = %.loc14_18.11 (constants.%.7ab)]
// CHECK:STDOUT:   %.loc14_13.16: <instruction> = destroy_temporaries_action (%.loc14_13.7), invalid [template]
// CHECK:STDOUT:   %.loc14_13.17: %empty_tuple.type = splice_inst %.loc14_13.16 [template = %.loc14_13.17 (constants.%.d0f550.2)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: @F.%T.loc12_16.1 (%T.67db0b.1), %y.param: %Optional.9d6) -> out %return.param: %Optional.9d6 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %Use.ref: %Use.type = name_ref Use, file.%Use.decl [concrete = constants.%Use]
// CHECK:STDOUT:     %Make.ref: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:     %x.ref: @F.%T.loc12_16.1 (%T.67db0b.1) = name_ref x, %x
// CHECK:STDOUT:     %.loc14_13.1: type = type_of_inst %.loc14_13.7 [template = %.loc14_13.8 (constants.%.8903)]
// CHECK:STDOUT:     %.loc14_13.2: @F.%.loc14_13.8 (%.8903) = splice_inst %.loc14_13.7 [template = %.loc14_13.9 (constants.%.cc4)]
// CHECK:STDOUT:     %y.ref: %Optional.9d6 = name_ref y, %y
// CHECK:STDOUT:     %impl.elem2: %.997 = impl_witness_access constants.%Try.impl_witness.645, element2 [concrete = constants.%Optional.as.Try.impl.Branch.360]
// CHECK:STDOUT:     %bound_method.loc14_17.1: <bound method> = bound_method %y.ref, %impl.elem2
// CHECK:STDOUT:     %specific_fn.loc14_17.1: <specific function> = specific_function %impl.elem2, @Optional.as.Try.impl.Branch(constants.%facet_value.f86) [concrete = constants.%Optional.as.Try.impl.Branch.specific_fn]
// CHECK:STDOUT:     %bound_method.loc14_17.2: <bound method> = bound_method %y.ref, %specific_fn.loc14_17.1
// CHECK:STDOUT:     %.loc14_17.1: ref %ControlFlow.23b = temporary_storage
// CHECK:STDOUT:     %Optional.as.Try.impl.Branch.call: init %ControlFlow.23b to %.loc14_17.1 = call %bound_method.loc14_17.2(%y.ref)
// CHECK:STDOUT:     %.loc14_17.2: ref %ControlFlow.23b = temporary %.loc14_17.1, %Optional.as.Try.impl.Branch.call
// CHECK:STDOUT:     %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:     %impl.elem0.loc14_17.1: %.8e1 = impl_witness_access constants.%ImplicitAs.impl_witness.291, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.761]
// CHECK:STDOUT:     %bound_method.loc14_17.3: <bound method> = bound_method %int_1, %impl.elem0.loc14_17.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:     %specific_fn.loc14_17.2: <specific function> = specific_function %impl.elem0.loc14_17.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:     %bound_method.loc14_17.4: <bound method> = bound_method %int_1, %specific_fn.loc14_17.2 [concrete = constants.%bound_method.564]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u1 = call %bound_method.loc14_17.4(%int_1) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc14_17.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc14_17.4: %u1 = converted %int_1, %.loc14_17.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc14_17.5: ref %u1 = class_element_access %.loc14_17.2, element0
// CHECK:STDOUT:     %impl.elem0.loc14_17.2: %.de23 = impl_witness_access constants.%EqWith.impl_witness.077, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.c2c]
// CHECK:STDOUT:     %bound_method.loc14_17.5: <bound method> = bound_method %.loc14_17.4, %impl.elem0.loc14_17.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:     %specific_fn.loc14_17.3: <specific function> = specific_function %impl.elem0.loc14_17.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.1d6]
// CHECK:STDOUT:     %bound_method.loc14_17.6: <bound method> = bound_method %.loc14_17.4, %specific_fn.loc14_17.3 [concrete = constants.%bound_method.1d9]
// CHECK:STDOUT:     %.loc14_17.6: %u1 = acquire_value %.loc14_17.5
// CHECK:STDOUT:     %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc14_17.6(%.loc14_17.4, %.loc14_17.6)
// CHECK:STDOUT:     %.loc14_17.7: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:     %.loc14_17.8: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc14_17.7
// CHECK:STDOUT:     if %.loc14_17.8 br !.loc14_17.1 else br !.loc14_17.2
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc14_17.1:
// CHECK:STDOUT:     %.loc14_17.9: ref %.1ec = class_element_access %.loc14_17.2, element1
// CHECK:STDOUT:     %.loc14_17.10: ref %tuple.type.9fb = class_element_access %.loc14_17.9, element1
// CHECK:STDOUT:     %tuple.elem0.loc14_17.1: ref %empty_tuple.type = tuple_access %.loc14_17.10, element0
// CHECK:STDOUT:     %empty_tuple: %empty_tuple.type = tuple_value () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:     %.loc14_17.11: %empty_tuple.type = converted %tuple.elem0.loc14_17.1, %empty_tuple [concrete = constants.%empty_tuple]
// CHECK:STDOUT:     %Try.facet: %Try.type = facet_value constants.%Optional.9d6, (constants.%Try.impl_witness.645) [concrete = constants.%Try.facet]
// CHECK:STDOUT:     %.loc14_17.12: %Try.type = converted constants.%Optional.9d6, %Try.facet [concrete = constants.%Try.facet]
// CHECK:STDOUT:     %impl.elem3: %.da6 = impl_witness_access constants.%Try.impl_witness.645, element3 [concrete = constants.%Optional.as.Try.impl.FromBreak.b55]
// CHECK:STDOUT:     %specific_fn.loc14_17.4: <specific function> = specific_function %impl.elem3, @Optional.as.Try.impl.FromBreak(constants.%facet_value.f86) [concrete = constants.%Optional.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %Optional.as.Try.impl.FromBreak.call: init %Optional.9d6 to %.loc12_73.1 = call %specific_fn.loc14_17.4(%.loc14_17.11)
// CHECK:STDOUT:     %.loc14_13.3: @F.%.loc14_13.8 (%.8903) = splice_inst %.loc14_13.10 [template = %.loc14_13.11 (constants.%.6fe)]
// CHECK:STDOUT:     %.loc14_13.4: %empty_tuple.type = splice_inst %.loc14_13.12 [template = %.loc14_13.13 (constants.%.8909)]
// CHECK:STDOUT:     %.loc14_13.5: %empty_tuple.type = splice_inst %.loc14_13.14 [template = %.loc14_13.15 (constants.%.d0f550.1)]
// CHECK:STDOUT:     return %Optional.as.Try.impl.FromBreak.call to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc14_17.2:
// CHECK:STDOUT:     %.loc14_17.13: ref %.1ec = class_element_access %.loc14_17.2, element1
// CHECK:STDOUT:     %.loc14_17.14: ref %tuple.type.294 = class_element_access %.loc14_17.13, element0
// CHECK:STDOUT:     %tuple.elem0.loc14_17.2: ref %i32 = tuple_access %.loc14_17.14, element0
// CHECK:STDOUT:     %.loc14_17.15: %i32 = acquire_value %tuple.elem0.loc14_17.2
// CHECK:STDOUT:     %.loc14_18.1: type = type_of_inst %.loc14_18.5 [template = %.loc14_18.6 (constants.%.e56)]
// CHECK:STDOUT:     %.loc14_18.2: @F.%.loc14_18.6 (%.e56) = splice_inst %.loc14_18.5 [template = %.loc14_18.7 (constants.%.450)]
// CHECK:STDOUT:     %.loc14_18.3: @F.%.loc14_18.6 (%.e56) = splice_inst %.loc14_18.8 [template = %.loc14_18.9 (constants.%.0db)]
// CHECK:STDOUT:     %.loc14_18.4: %empty_tuple.type = splice_inst %.loc14_18.10 [template = %.loc14_18.11 (constants.%.7ab)]
// CHECK:STDOUT:     %.loc14_13.6: %empty_tuple.type = splice_inst %.loc14_13.16 [template = %.loc14_13.17 (constants.%.d0f550.2)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_17.1(%self.param: ref %u1.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_17.2(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_17.3(%self.param: ref %tuple.type.294) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_17.4(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_17.5(%self.param: ref %tuple.type.9fb) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_17.6(%self.param: ref %.1ec) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_17.7(%self.param: ref %struct_type.discriminant.payload.d8d) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_17.8(%self.param: ref %ControlFlow.23b) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_13.1(%self.param: ref %struct_type.id) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_13.2(%self.param: ref %Object) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%T.67db0b.1) {
// CHECK:STDOUT:   %T.patt.loc12_16.2 => constants.%T.patt.a4c109.1
// CHECK:STDOUT:   %T.loc12_16.1 => constants.%T.67db0b.1
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.51d1c4.1
// CHECK:STDOUT:   %x.param_patt.loc12_25.2 => constants.%x.param_patt.91d
// CHECK:STDOUT:   %x.patt.loc12_25.2 => constants.%x.patt.260
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%i32) {
// CHECK:STDOUT:   %T.patt.loc12_16.2 => constants.%T.patt.a4c109.1
// CHECK:STDOUT:   %T.loc12_16.1 => constants.%i32
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.d94
// CHECK:STDOUT:   %x.param_patt.loc12_25.2 => constants.%x.param_patt.051
// CHECK:STDOUT:   %x.patt.loc12_25.2 => constants.%x.patt.0f7
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc12 => constants.%complete_type.f8a
// CHECK:STDOUT:   %.loc14_13.7 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc14_13.8 => constants.%Object
// CHECK:STDOUT:   %.loc14_13.9 => <not constant>
// CHECK:STDOUT:   %.loc14_13.10 => constants.%inst.temporary
// CHECK:STDOUT:   %.loc14_13.11 => <not constant>
// CHECK:STDOUT:   %.loc14_13.12 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc14_13.13 => <not constant>
// CHECK:STDOUT:   %.loc14_13.14 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc14_13.15 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc14_18.5 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc14_18.6 => constants.%empty_tuple.type
// CHECK:STDOUT:   %.loc14_18.7 => <not constant>
// CHECK:STDOUT:   %require_complete.loc14 => constants.%complete_type.782
// CHECK:STDOUT:   %.loc14_18.8 => constants.%inst.splice_block.426619.5
// CHECK:STDOUT:   %.loc14_18.9 => <not constant>
// CHECK:STDOUT:   %.loc14_18.10 => constants.%inst.splice_block.426619.6
// CHECK:STDOUT:   %.loc14_18.11 => <not constant>
// CHECK:STDOUT:   %.loc14_13.16 => constants.%inst.splice_block.426619.7
// CHECK:STDOUT:   %.loc14_13.17 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
