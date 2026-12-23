// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/generic/template/question.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/generic/template/question.carbon

// Postfix `?` on an operand that depends on a template parameter. The blocks of
// `?` are part of the template's body; the test and the reads of its operand's
// branch are actions, performed in each specific.

// --- dependent_operand.carbon
library "[[@TEST_NAME]]";

fn Find(id: i32) -> Core.Optional(i32);

fn F[template T: type](x: T) -> Core.Optional(i32) {
  //@dump-sem-ir-begin
  let y: i32 = Find(x)?;
  //@dump-sem-ir-end
  return Core.Optional(i32).Some(y);
}

fn Call(x: i32) {
  F(x);
}

// --- two_specifics.carbon
library "[[@TEST_NAME]]";

// `x?` has another type in each specific.
fn F[template T: type](x: T) -> T {
  //@dump-sem-ir-begin
  x?;
  //@dump-sem-ir-end
  return x;
}

fn Call(x: Core.Optional(i32), y: Core.Result((), bool)) {
  F(x);
  F(y);
}

// --- operand_with_destructor.carbon
library "[[@TEST_NAME]]";

class Outcome {
  var value: i32;
  impl as Core.DestroyImpl { fn Op(ref self); }
}
impl Outcome as Core.Try where .ContinueType = i32 and .BreakType = i32 {
  fn Branch(self) -> Core.ControlFlow(i32, i32);
  fn FromBreak(b: i32) -> Self;
}
fn Check(x: i32) -> Outcome;

class Error {
  var code: i32;
  impl as Core.DestroyImpl { fn Op(ref self); }
}
impl i32 as Core.ImplicitAs(Error) {
  fn Convert(self) -> Error;
}
class Report {
  var value: i32;
}
impl Report as Core.Try where .ContinueType = i32 and .BreakType = Error {
  fn Branch(self) -> Core.ControlFlow(i32, Error);
  fn FromBreak(b: Error) -> Self;
}

// Each path destroys the operand once. The break block alone destroys the
// `Error` that it makes: the `destroy_temporaries_action` of the continue block
// does not name an action of the break block.
fn F[template T: type](x: T) -> Report {
  //@dump-sem-ir-begin
  return {.value = Check(x)?};
  //@dump-sem-ir-end
}

fn Call(x: i32) {
  F(x);
}

// --- called_from_checked_generic.carbon
library "[[@TEST_NAME]]";

fn F[template U: type](x: U) -> U {
  x?;
  return x;
}

// `F` is instantiated with a symbolic type, whose impl of `Core.Try` is final.
fn G[T: Core.Copy & Core.Destroy](x: Core.Result(T, i32)) {
  F(x);
}

fn Call(x: Core.Result(i32, i32)) {
  G(x);
}

// --- fail_called_from_checked_generic_not_final.carbon
library "[[@TEST_NAME]]";

class Box(T: type) {
  var value: T;
}
impl forall [T: Core.Copy & Core.Destroy] Box(T) as Core.Try
    where .ContinueType = T and .BreakType = () {
  fn Branch(self) -> Core.ControlFlow(T, ());
  fn FromBreak(b: ()) -> Self;
}

fn F[template U: type](x: U) -> Core.Optional(i32) {
  // CHECK:STDERR:        ╭─┤ fail_called_from_checked_generic_not_final.carbon:[[@LINE+18]]:3
  // CHECK:STDERR: ->     │   x?;
  // CHECK:STDERR:        ·   ┳━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot implicitly convert expression of type
  // CHECK:STDERR:        ·      ┃        `Box(T).(Core.Try.BreakType)` to `()`
  // CHECK:STDERR:        ·      ┃        [ConversionFailure]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │   F(x);
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ in monomorphization of `F(Box(T))` here [ResolvingSpecificHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/types/optional.carbon
  // CHECK:STDERR:        │   fn FromBreak(unused b: ()) -> Self { return Optional(T).None(); }
  // CHECK:STDERR:        ·                       ──┬──
  // CHECK:STDERR:        ·                         ╰──┤ initializing function parameter
  // CHECK:STDERR:        ·                            │ [InCallToFunctionParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  x?;
  return Core.Optional(i32).None();
}

// As if `F` were a checked generic: another impl may give `Box(T)` another
// `BreakType`, so its conversion to `()` is not known.
fn G[T: Core.Copy & Core.Destroy](x: Box(T)) {
  F(x);
}

// --- fail_operand_not_try.carbon
library "[[@TEST_NAME]]";

fn F[template T: type](x: T) -> Core.Optional(i32) {
  // CHECK:STDERR:        ╭─┤ fail_operand_not_try.carbon:[[@LINE+12]]:16
  // CHECK:STDERR: ->     │   let y: i32 = x?;
  // CHECK:STDERR:        ·                ┳━
  // CHECK:STDERR:        ·                ┗━━┫ error: cannot access member of interface `Core.Try` in type
  // CHECK:STDERR:        ·                   ┃        `i32` that does not implement that interface
  // CHECK:STDERR:        ·                   ┃        [MissingImplInMemberAccess]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │   F(1 as i32);
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ in monomorphization of `F(i32)` here [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let y: i32 = x?;
  return Core.Optional(i32).Some(y);
}

fn Call() {
  F(1 as i32);
}

// --- fail_return_type_not_try.carbon
library "[[@TEST_NAME]]";

fn F[template T: type](x: T, o: Core.Optional(T)) -> T {
  // CHECK:STDERR:        ╭─┤ fail_return_type_not_try.carbon:[[@LINE+11]]:3
  // CHECK:STDERR: ->     │   o?;
  // CHECK:STDERR:        ·   ━┳
  // CHECK:STDERR:        ·    ┗━━┫ error: cannot convert type `i32` into type implementing `Core.Try`
  // CHECK:STDERR:        ·       ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │   F(1 as i32, o);
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ in monomorphization of `F(i32)` here [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  o?;
  return x;
}

fn Call(o: Core.Optional(i32)) {
  F(1 as i32, o);
}

// --- fail_break_not_convertible.carbon
library "[[@TEST_NAME]]";

fn F[template T: type](x: T) -> Core.Optional(i32) {
  // CHECK:STDERR:        ╭─┤ fail_break_not_convertible.carbon:[[@LINE+42]]:16
  // CHECK:STDERR: ->     │   let y: i32 = x?;
  // CHECK:STDERR:        ·                ┳━
  // CHECK:STDERR:        ·                ┗━━┫ error: cannot implicitly convert expression of type `i32` to
  // CHECK:STDERR:        ·                   ┃        `()`
  // CHECK:STDERR:        ·                   ┃        [ConversionFailure]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │   F(x);
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ in monomorphization of `F(Core.Result(i32, i32))` here
  // CHECK:STDERR:        ·      │ [ResolvingSpecificHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/types/optional.carbon
  // CHECK:STDERR:        │   fn FromBreak(unused b: ()) -> Self { return Optional(T).None(); }
  // CHECK:STDERR:        ·                       ──┬──
  // CHECK:STDERR:        ·                         ╰──┤ initializing function parameter
  // CHECK:STDERR:        ·                            │ [InCallToFunctionParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ {{.*}}/prelude/try.carbon:19:1
  // CHECK:STDERR: ->     │ choice ControlFlow(C: type, B: type) {
  // CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        · ┗━━┫ error: choice alternative payload type `Error` is not trivially copyable
  // CHECK:STDERR:        ·    ┃        and destructible in this specific
  // CHECK:STDERR:        ·    ┃        [ChoicePayloadNotTrivialInSpecific]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ fail_rejected_payload.carbon
  // CHECK:STDERR:        │   fn Branch(self) -> Core.ControlFlow(i32, Error);
  // CHECK:STDERR:        ·                   ┬──────────────────────────────
  // CHECK:STDERR:        ·                   ╰──┤ in monomorphization of `Core.ControlFlow(i32, Error)`
  // CHECK:STDERR:        ·                   │  │ here
  // CHECK:STDERR:        ·                   │  │ [ResolvingSpecificHere]
  // CHECK:STDERR:        ·                   ╰────┤ in completion of type `Core.ControlFlow(i32, Error)`
  // CHECK:STDERR:        ·                   │    │ here
  // CHECK:STDERR:        ·                   │    │ [InTypeCompletion]
  // CHECK:STDERR:        ·                   ╰──────┤ return type declared here [IncompleteReturnTypeHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │   F(x);
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ in monomorphization of `F(Outcome)` here [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let y: i32 = x?;
  return Core.Optional(i32).Some(y);
}

fn Call(x: Core.Result(i32, i32)) {
  F(x);
}

// --- fail_rejected_payload.carbon
library "[[@TEST_NAME]]";

class Error {
  var code: i32;
}
class Outcome {
  var value: i32;
}
impl Outcome as Core.Try where .ContinueType = i32 and .BreakType = Error {
  fn Branch(self) -> Core.ControlFlow(i32, Error);
  fn FromBreak(b: Error) -> Self;
}

// The first error is about the result of `Branch`. The other two are about its
// destruction, which each path of `?` does. The actions that read it add none.
fn F[template T: type](x: T) -> Outcome {
  // CHECK:STDERR:        ╭─┤ fail_rejected_payload.carbon:[[@LINE+38]]:20
  // CHECK:STDERR: ->     │   return {.value = x?};
  // CHECK:STDERR:        ·                    ┳━
  // CHECK:STDERR:        ·                    ┗━━┫ error: cannot convert type
  // CHECK:STDERR:        ·                       ┃        `Core.ControlFlow(i32, Error)` into type
  // CHECK:STDERR:        ·                       ┃        implementing `Core.Destroy`
  // CHECK:STDERR:        ·                       ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │   F(x);
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ in monomorphization of `F(Outcome)` here [ResolvingSpecificHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/destroy.carbon
  // CHECK:STDERR:        │ fn SelfDestruct[T: Destroy](ref t: T) {
  // CHECK:STDERR:        ·    ──────┬─────
  // CHECK:STDERR:        ·          ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·             │ [DeductionGenericHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_rejected_payload.carbon:[[@LINE+19]]:20
  // CHECK:STDERR: ->     │   return {.value = x?};
  // CHECK:STDERR:        ·                    ┳━
  // CHECK:STDERR:        ·                    ┗━━┫ error: cannot convert type
  // CHECK:STDERR:        ·                       ┃        `Core.ControlFlow(i32, Error)` into type
  // CHECK:STDERR:        ·                       ┃        implementing `Core.Destroy`
  // CHECK:STDERR:        ·                       ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │   F(x);
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ in monomorphization of `F(Outcome)` here [ResolvingSpecificHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/destroy.carbon
  // CHECK:STDERR:        │ fn SelfDestruct[T: Destroy](ref t: T) {
  // CHECK:STDERR:        ·    ──────┬─────
  // CHECK:STDERR:        ·          ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·             │ [DeductionGenericHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return {.value = x?};
}

fn Call(x: Outcome) {
  F(x);
}

// --- pack_expansion.carbon
library "[[@TEST_NAME]]";

fn Find(id: i32, limit: i32) -> Core.Optional(i32);

fn F[template T: type](limit: T, ... each x: i32) -> Core.Optional(i32) {
  ... if (each x > 0) { Find(each x, limit)?; }
  return Core.Optional(i32).None();
}

fn Call() {
  F(4 as i32, 1, 2);
}

// --- fail_todo_pack_expansion_without_block.carbon
library "[[@TEST_NAME]]";

fn Find(id: i32, limit: i32) -> Core.Optional(i32);

fn F[template T: type](limit: T, ... each x: i32) -> Core.Optional(i32) {
  // CHECK:STDERR:        ╭─┤ fail_todo_pack_expansion_without_block.carbon:[[@LINE+7]]:3
  // CHECK:STDERR: ->     │   ... Find(each x, limit)?;
  // CHECK:STDERR:        ·   ━━━━━━━━━━━━┳━━━━━━━━━━━━
  // CHECK:STDERR:        ·               ┗━━┫ error: semantics TODO: `control flow in a pack expansion`
  // CHECK:STDERR:        ·                  ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  ... Find(each x, limit)?;
  return Core.Optional(i32).None();
}

fn Call() {
  F(4 as i32, 1, 2);
}

// CHECK:STDOUT: --- dependent_operand.carbon = $dependent_operand
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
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
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.type.8f3: type = fn_type @T.as_type.as.OptionalStorage.impl.Some, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.d6c: %T.as_type.as.OptionalStorage.impl.Some.type.8f3 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.type.68f: type = fn_type @T.as_type.as.OptionalStorage.impl.None, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.a87: %T.as_type.as.OptionalStorage.impl.None.type.68f = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.e22: <witness> = lookup_impl_witness %DefaultOptionalStorage.0b9, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.dd6: <witness> = lookup_impl_witness %DefaultOptionalStorage.0b9, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.75f: %Destroy.type = facet_value %DefaultOptionalStorage.0b9, (%SubobjectDestroy.lookup_impl_witness.e22, %DestroyImpl.lookup_impl_witness.dd6) [symbolic]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.37b: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.ccd: %T.as_type.as.DestroyImpl.impl.Op.type.37b = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc3_38.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.825: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.6dc: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.825) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.032: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.9dc: %Int.as.Copy.impl.Op.type.032 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.a09: <witness> = impl_witness imports.%Copy.impl_witness_table.d7c, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value.57f: %facet_type.130 = facet_value %i32, (%custom_witness.b80ef6.2, %DestroyImpl.impl_witness.6dc, %Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.af2: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%facet_value.57f) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.617: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.36f, @T.as_type.as.OptionalStorage.impl(%facet_value.57f) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.fef: %OptionalStorage.type = facet_value %i32, (%OptionalStorage.impl_witness.617) [concrete]
// CHECK:STDOUT:   %Optional.23a: type = class_type @Optional, @Optional(%OptionalStorage.facet.fef) [concrete]
// CHECK:STDOUT:   %Find.type: type = fn_type @Find [concrete]
// CHECK:STDOUT:   %Find: %Find.type = struct_value () [concrete]
// CHECK:STDOUT:   %T.patt.a4c109.2: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.67db0b.2: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.51d1c4.1: type = pattern_type %T.67db0b.2 [template]
// CHECK:STDOUT:   %x.param_patt.91d: %pattern_type.51d1c4.1 = value_param_pattern [template]
// CHECK:STDOUT:   %x.patt.260: %pattern_type.51d1c4.1 = wrapper_binding_pattern x, %x.param_patt.91d [template]
// CHECK:STDOUT:   %complete_type.2cf: <witness> = complete_type_witness %DefaultOptionalStorage.af2 [concrete]
// CHECK:STDOUT:   %y.patt: %pattern_type.d94 = value_binding_pattern y [concrete]
// CHECK:STDOUT:   %.59d: type = type_of_inst @F.%.loc7_22.4 [template]
// CHECK:STDOUT:   %.e8e: %.59d = splice_inst @F.%.loc7_22.4 [template]
// CHECK:STDOUT:   %Try.type: type = facet_type <@Try> [concrete]
// CHECK:STDOUT:   %Self.6bf: %Try.type = symbolic_binding Self, 0 [symbolic]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.c90: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Self.6bf) [symbolic]
// CHECK:STDOUT:   %Try.WithSelf.Branch.3c1: %Try.WithSelf.Branch.type.c90 = struct_value () [symbolic]
// CHECK:STDOUT:   %int_1.5b8115.1: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8115.1) [concrete]
// CHECK:STDOUT:   %u1.builtin: type = int_type unsigned, %int_1.5b8115.1 [concrete]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %facet_type.83d: type = facet_type <@OptionalStorage & @Destroy> [concrete]
// CHECK:STDOUT:   %T.f9f: %facet_type.83d = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.type.3b1: type = fn_type @Optional.as.Try.impl.FromBreak, @Optional.as.Try.impl(%T.f9f) [symbolic]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.21b: %Optional.as.Try.impl.FromBreak.type.3b1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.type.c1c: type = fn_type @Optional.as.Try.impl.Branch, @Optional.as.Try.impl(%T.f9f) [symbolic]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.2f1: %Optional.as.Try.impl.Branch.type.c1c = struct_value () [symbolic]
// CHECK:STDOUT:   %tuple.type.9fb: type = tuple_type (%empty_tuple.type) [concrete]
// CHECK:STDOUT:   %facet_value.ae2b5f.1: %facet_type.83d = facet_value %i32, (%OptionalStorage.impl_witness.617, %custom_witness.b80ef6.2, %DestroyImpl.impl_witness.6dc) [concrete]
// CHECK:STDOUT:   %Try.impl_witness.409: <witness> = impl_witness imports.%Try.impl_witness_table, @Optional.as.Try.impl(%facet_value.ae2b5f.1) [concrete]
// CHECK:STDOUT:   %require_complete.da2: <witness> = require_complete_type %.59d [template]
// CHECK:STDOUT:   %.1c7b: %.59d = splice_inst @F.%.loc7_22.7 [template]
// CHECK:STDOUT:   %Try.assoc_type: type = assoc_entity_type @Try [concrete]
// CHECK:STDOUT:   %assoc2: %Try.assoc_type = assoc_entity element2, imports.%Core.Branch [concrete]
// CHECK:STDOUT:   %.8cb: type = type_of_inst @F.%.loc7_23.18 [template]
// CHECK:STDOUT:   %.c23: %.8cb = splice_inst @F.%.loc7_23.18 [template]
// CHECK:STDOUT:   %.57c: type = type_of_inst @F.%.loc7_23.21 [template]
// CHECK:STDOUT:   %.e63: %.57c = splice_inst @F.%.loc7_23.21 [template]
// CHECK:STDOUT:   %require_complete.a7a: <witness> = require_complete_type %.57c [template]
// CHECK:STDOUT:   %.0c5: %.57c = splice_inst @F.%.loc7_23.24 [template]
// CHECK:STDOUT:   %.a30: bool = splice_inst @F.%.loc7_23.26 [template]
// CHECK:STDOUT:   %.cb5: type = type_of_inst @F.%.loc7_23.28 [template]
// CHECK:STDOUT:   %.770: %.cb5 = splice_inst @F.%.loc7_23.28 [template]
// CHECK:STDOUT:   %Try.facet: %Try.type = facet_value %Optional.23a, (%Try.impl_witness.409) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.b31: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type.703: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Try.facet) [concrete]
// CHECK:STDOUT:   %.0ec: type = fn_type_with_self_type %Try.WithSelf.FromBreak.type.703, %Try.facet [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.type.d78: type = fn_type @Optional.as.Try.impl.Branch, @Optional.as.Try.impl(%facet_value.ae2b5f.1) [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.0c3: %Optional.as.Try.impl.Branch.type.d78 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.type.07c: type = fn_type @Optional.as.Try.impl.FromBreak, @Optional.as.Try.impl(%facet_value.ae2b5f.1) [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.045: %Optional.as.Try.impl.FromBreak.type.07c = struct_value () [concrete]
// CHECK:STDOUT:   %.d29: type = type_of_inst @F.%.loc7_23.31 [template]
// CHECK:STDOUT:   %.8e6: %.d29 = splice_inst @F.%.loc7_23.31 [template]
// CHECK:STDOUT:   %.189: %Optional.23a = splice_inst @F.%.loc7_23.34 [template]
// CHECK:STDOUT:   %.c82: %empty_tuple.type = splice_inst @F.%.loc7_23.36 [template]
// CHECK:STDOUT:   %.537: type = type_of_inst @F.%.loc7_23.38 [template]
// CHECK:STDOUT:   %.196: %.537 = splice_inst @F.%.loc7_23.38 [template]
// CHECK:STDOUT:   %.232: %i32 = splice_inst @F.%.loc7_23.41 [template]
// CHECK:STDOUT:   %.fb4: %empty_tuple.type = splice_inst @F.%.loc7_23.43 [template]
// CHECK:STDOUT:   %x.param_patt.051: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.0f7: %pattern_type.d94 = wrapper_binding_pattern x, %x.param_patt.051 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.8: type = fn_type @SubobjectDestroy.WithSelf.Op.loc13 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.8: %SubobjectDestroy.WithSelf.Op.type.6870fd.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.053: %SubobjectDestroy.type = facet_value %Optional.23a, (%custom_witness.b80ef6.8) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.4f2: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.053) [concrete]
// CHECK:STDOUT:   %Destroy.facet.bd6ad2.1: %Destroy.type = facet_value %Optional.23a, (%custom_witness.b80ef6.8, %DestroyImpl.impl_witness.4f2) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.2ad: init %Optional.23a = splice_block %Find.call {
// CHECK:STDOUT:       %.04c: %i32 = specific_inst @F.%x.ref, @F(%i32)
// CHECK:STDOUT:       %.be0: ref %Optional.23a = temporary_storage
// CHECK:STDOUT:       %Find.call: init %Optional.23a to %.be0 = call %Find(%.04c)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.temporary.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.a84: ref %Optional.23a = temporary %.be0, %.2ad
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.977: type = fn_type_with_self_type %Try.WithSelf.Branch.type.b31, %Try.facet [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.b1a: <bound method> = splice_block %bound_method.1a5 {
// CHECK:STDOUT:       %impl.elem2.bc9: %.977 = impl_witness_access %Try.impl_witness.409, element2 [concrete = %Optional.as.Try.impl.Branch.0c3]
// CHECK:STDOUT:       %bound_method.1a5: <bound method> = bound_method %.a84, %impl.elem2.bc9
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ControlFlow.23b: type = class_type @ControlFlow, @ControlFlow(%i32, %empty_tuple.type) [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.specific_fn: <specific function> = specific_function %Optional.as.Try.impl.Branch.0c3, @Optional.as.Try.impl.Branch(%facet_value.ae2b5f.1) [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %.1ec: type = custom_layout_type {size=4, align=4, .Continue@0: %tuple.type.294, .Break@0: %tuple.type.9fb} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.d8d: type = struct_type {.discriminant: %u1, .payload: %.1ec} [concrete]
// CHECK:STDOUT:   %complete_type.476: <witness> = complete_type_witness %struct_type.discriminant.payload.d8d [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.c4a: init %ControlFlow.23b = splice_block %Optional.as.Try.impl.Branch.call {
// CHECK:STDOUT:       %facet_value.ae2b5f.2: %facet_type.83d = facet_value %i32, (%OptionalStorage.impl_witness.617, %custom_witness.b80ef6.2, %DestroyImpl.impl_witness.6dc) [concrete = %facet_value.ae2b5f.1]
// CHECK:STDOUT:       %.cf85fc.1: %facet_type.83d = converted %i32, %facet_value.ae2b5f.2 [concrete = %facet_value.ae2b5f.1]
// CHECK:STDOUT:       %facet_value.ae2b5f.3: %facet_type.83d = facet_value %i32, (%OptionalStorage.impl_witness.617, %custom_witness.b80ef6.2, %DestroyImpl.impl_witness.6dc) [concrete = %facet_value.ae2b5f.1]
// CHECK:STDOUT:       %.cf85fc.2: %facet_type.83d = converted %i32, %facet_value.ae2b5f.3 [concrete = %facet_value.ae2b5f.1]
// CHECK:STDOUT:       %specific_fn.1b9: <specific function> = specific_function %impl.elem2.bc9, @Optional.as.Try.impl.Branch(%facet_value.ae2b5f.1) [concrete = %Optional.as.Try.impl.Branch.specific_fn]
// CHECK:STDOUT:       %bound_method.453: <bound method> = bound_method %.a84, %specific_fn.1b9
// CHECK:STDOUT:       %.c2d: ref %ControlFlow.23b = temporary_storage
// CHECK:STDOUT:       %.90d: %Optional.23a = acquire_value %.a84
// CHECK:STDOUT:       %Optional.as.Try.impl.Branch.call: init %ControlFlow.23b to %.c2d = call %bound_method.453(%.90d)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.temporary.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.2db: ref %ControlFlow.23b = temporary %.c2d, %.c4a
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ImplicitAs.type.aa2: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.bad: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.b0c(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.9c7: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.bad = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.291: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.9a7, @Core.IntLiteral.as.ImplicitAs.impl.b0c(%int_1.5b8115.1) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.aa2 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.291) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.6ab: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.8e1: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.6ab, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.d88: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.b0c(%int_1.5b8115.1) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.761: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.d88 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_1.5b8115.1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.761 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.761, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_1.5b8115.1) [concrete]
// CHECK:STDOUT:   %bound_method.564: <bound method> = bound_method %int_1.5b8115.1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %EqWith.type.ddb: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.4f4: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.dc4(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.ea9: %UInt.as.EqWith.impl.Equal.type.4f4 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.077: <witness> = impl_witness imports.%EqWith.impl_witness_table.a6f, @UInt.as.EqWith.impl.dc4(%int_1.5b8115.1, %int_1.5b8115.1) [concrete]
// CHECK:STDOUT:   %EqWith.facet.152: %EqWith.type.ddb = facet_value %u1, (%EqWith.impl_witness.077) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.d99: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.152) [concrete]
// CHECK:STDOUT:   %.de2: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.d99, %EqWith.facet.152 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.ac7: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.dc4(%int_1.5b8115.1, %int_1.5b8115.1) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.c2c: %UInt.as.EqWith.impl.Equal.type.ac7 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.c2c [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.1d6: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.c2c, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8115.1, %int_1.5b8115.1) [concrete]
// CHECK:STDOUT:   %bound_method.1d9: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.1d6 [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.fef: bool = splice_block %.6eb {
// CHECK:STDOUT:       %int_1.5b8115.2: Core.IntLiteral = int_value 1 [concrete = %int_1.5b8115.1]
// CHECK:STDOUT:       %impl.elem0.93a: %.8e1 = impl_witness_access %ImplicitAs.impl_witness.291, element0 [concrete = %Core.IntLiteral.as.ImplicitAs.impl.Convert.761]
// CHECK:STDOUT:       %bound_method.6ab: <bound method> = bound_method %int_1.5b8115.2, %impl.elem0.93a [concrete = %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:       %specific_fn.0b0: <specific function> = specific_function %impl.elem0.93a, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_1.5b8115.1) [concrete = %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:       %bound_method.71d: <bound method> = bound_method %int_1.5b8115.2, %specific_fn.0b0 [concrete = %bound_method.564]
// CHECK:STDOUT:       %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u1 = call %bound_method.71d(%int_1.5b8115.2) [concrete = %int_1.5c2]
// CHECK:STDOUT:       %.28e: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = %int_1.5c2]
// CHECK:STDOUT:       %.611: %u1 = converted %int_1.5b8115.2, %.28e [concrete = %int_1.5c2]
// CHECK:STDOUT:       %.e7a: ref %u1 = class_element_access %.2db, element0
// CHECK:STDOUT:       %impl.elem0.84a: %.de2 = impl_witness_access %EqWith.impl_witness.077, element0 [concrete = %UInt.as.EqWith.impl.Equal.c2c]
// CHECK:STDOUT:       %bound_method.3db: <bound method> = bound_method %.611, %impl.elem0.84a [concrete = %UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:       %specific_fn.db4: <specific function> = specific_function %impl.elem0.84a, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8115.1, %int_1.5b8115.1) [concrete = %UInt.as.EqWith.impl.Equal.specific_fn.1d6]
// CHECK:STDOUT:       %bound_method.655: <bound method> = bound_method %.611, %specific_fn.db4 [concrete = %bound_method.1d9]
// CHECK:STDOUT:       %.146: %u1 = acquire_value %.e7a
// CHECK:STDOUT:       %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.655(%.611, %.146)
// CHECK:STDOUT:       %.d1e1: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:       %.6eb: bool = converted %UInt.as.EqWith.impl.Equal.call, %.d1e1
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple.af4396.1: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.5: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.651: %empty_tuple.type = splice_block %.485 [concrete = %empty_tuple.af4396.1] {
// CHECK:STDOUT:       %.669954.2: ref %.1ec = class_element_access %.2db, element1
// CHECK:STDOUT:       %.855: ref %tuple.type.9fb = class_element_access %.669954.2, element1
// CHECK:STDOUT:       %tuple.elem0.f29: ref %empty_tuple.type = tuple_access %.855, element0
// CHECK:STDOUT:       %empty_tuple.af4396.2: %empty_tuple.type = tuple_value () [concrete = %empty_tuple.af4396.1]
// CHECK:STDOUT:       %.485: %empty_tuple.type = converted %tuple.elem0.f29, %empty_tuple.af4396.2 [concrete = %empty_tuple.af4396.1]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.6: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.594a: init %Optional.23a = splice_block %Optional.as.Try.impl.FromBreak.call {
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %Optional.as.Try.impl.FromBreak.call: init %Optional.23a to %.245 = call %Optional.as.Try.impl.FromBreak.specific_fn.b04284.2(%empty_tuple.af4396.1)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.7: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.474: init %Optional.23a = splice_block %.594a {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.8: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.118ca3.1: init %empty_tuple.type = splice_block %SelfDestruct.call.1f5e87.2 {
// CHECK:STDOUT:       %Destroy.facet.bd6ad2.4: %Destroy.type = facet_value %Optional.23a, (%custom_witness.b80ef6.8, %DestroyImpl.impl_witness.4f2) [concrete = %Destroy.facet.bd6ad2.1]
// CHECK:STDOUT:       %.47bf81.3: %Destroy.type = converted %Optional.23a, %Destroy.facet.bd6ad2.4 [concrete = %Destroy.facet.bd6ad2.1]
// CHECK:STDOUT:       %Destroy.facet.bd6ad2.5: %Destroy.type = facet_value %Optional.23a, (%custom_witness.b80ef6.8, %DestroyImpl.impl_witness.4f2) [concrete = %Destroy.facet.bd6ad2.1]
// CHECK:STDOUT:       %.47bf81.4: %Destroy.type = converted %Optional.23a, %Destroy.facet.bd6ad2.5 [concrete = %Destroy.facet.bd6ad2.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call.1f5e87.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.5b4d6d.3(%.a84)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.9: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ca6: %i32 = splice_block %.c80 {
// CHECK:STDOUT:       %.669954.1: ref %.1ec = class_element_access %.2db, element1
// CHECK:STDOUT:       %.71a: ref %tuple.type.294 = class_element_access %.669954.1, element0
// CHECK:STDOUT:       %tuple.elem0.10a: ref %i32 = tuple_access %.71a, element0
// CHECK:STDOUT:       %.c80: %i32 = acquire_value %tuple.elem0.10a
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.10: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.b0a: %i32 = splice_block %.ca6 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.11: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.118ca3.2: init %empty_tuple.type = splice_block %SelfDestruct.call.1f5e87.1 {
// CHECK:STDOUT:       %Destroy.facet.bd6ad2.2: %Destroy.type = facet_value %Optional.23a, (%custom_witness.b80ef6.8, %DestroyImpl.impl_witness.4f2) [concrete = %Destroy.facet.bd6ad2.1]
// CHECK:STDOUT:       %.47bf81.1: %Destroy.type = converted %Optional.23a, %Destroy.facet.bd6ad2.2 [concrete = %Destroy.facet.bd6ad2.1]
// CHECK:STDOUT:       %Destroy.facet.bd6ad2.3: %Destroy.type = facet_value %Optional.23a, (%custom_witness.b80ef6.8, %DestroyImpl.impl_witness.4f2) [concrete = %Destroy.facet.bd6ad2.1]
// CHECK:STDOUT:       %.47bf81.2: %Destroy.type = converted %Optional.23a, %Destroy.facet.bd6ad2.3 [concrete = %Destroy.facet.bd6ad2.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call.1f5e87.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.5b4d6d.2(%.a84)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.ee66: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.75f)]
// CHECK:STDOUT:   %Core.import_ref.bce: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None.type (%T.as_type.as.OptionalStorage.impl.None.type.68f) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None (constants.%T.as_type.as.OptionalStorage.impl.None.a87)]
// CHECK:STDOUT:   %Core.import_ref.738: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some.type (%T.as_type.as.OptionalStorage.impl.Some.type.8f3) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some (constants.%T.as_type.as.OptionalStorage.impl.Some.d6c)]
// CHECK:STDOUT:   %Core.import_ref.1ea: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.579) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.6a5)]
// CHECK:STDOUT:   %Core.import_ref.90c: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get.type (%T.as_type.as.OptionalStorage.impl.Get.type.f57) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get (constants.%T.as_type.as.OptionalStorage.impl.Get.8f0)]
// CHECK:STDOUT:   %Core.import_ref.0cd = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.36f = impl_witness_table (%Core.import_ref.ee66, %Core.import_ref.bce, %Core.import_ref.738, %Core.import_ref.1ea, %Core.import_ref.90c, %Core.import_ref.0cd), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.d14d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.37b) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.ccd)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.d14d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.69b: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.032) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.9dc)]
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.69b), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.Branch: @Try.WithSelf.%Try.WithSelf.Branch.type (%Try.WithSelf.Branch.type.c90) = import_ref Core//prelude/try, Branch, loaded [symbolic = @Try.WithSelf.%Try.WithSelf.Branch (constants.%Try.WithSelf.Branch.3c1)]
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
// CHECK:STDOUT: generic fn @F(%T.loc5_16.2: type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %.loc7_22.4: <instruction> = call_action (%Find.ref, %x.ref), false [template]
// CHECK:STDOUT:   %.loc7_22.5: type = type_of_inst %.loc7_22.4 [template = %.loc7_22.5 (constants.%.59d)]
// CHECK:STDOUT:   %.loc7_22.6: @F.%.loc7_22.5 (%.59d) = splice_inst %.loc7_22.4 [template = %.loc7_22.6 (constants.%.e8e)]
// CHECK:STDOUT:   %require_complete.loc7_22: <witness> = require_complete_type %.loc7_22.5 [template = %require_complete.loc7_22 (constants.%require_complete.da2)]
// CHECK:STDOUT:   %.loc7_22.7: <instruction> = convert_to_category_action %.loc7_22.2, value_or_ref [template]
// CHECK:STDOUT:   %.loc7_22.8: @F.%.loc7_22.5 (%.59d) = splice_inst %.loc7_22.7 [template = %.loc7_22.8 (constants.%.1c7b)]
// CHECK:STDOUT:   %.loc7_23.18: <instruction> = compound_member_access_action %.loc7_22.3, constants.%assoc2 [template]
// CHECK:STDOUT:   %.loc7_23.19: type = type_of_inst %.loc7_23.18 [template = %.loc7_23.19 (constants.%.8cb)]
// CHECK:STDOUT:   %.loc7_23.20: @F.%.loc7_23.19 (%.8cb) = splice_inst %.loc7_23.18 [template = %.loc7_23.20 (constants.%.c23)]
// CHECK:STDOUT:   %.loc7_23.21: <instruction> = call_action (%.loc7_23.2), true [template]
// CHECK:STDOUT:   %.loc7_23.22: type = type_of_inst %.loc7_23.21 [template = %.loc7_23.22 (constants.%.57c)]
// CHECK:STDOUT:   %.loc7_23.23: @F.%.loc7_23.22 (%.57c) = splice_inst %.loc7_23.21 [template = %.loc7_23.23 (constants.%.e63)]
// CHECK:STDOUT:   %require_complete.loc7_23: <witness> = require_complete_type %.loc7_23.22 [template = %require_complete.loc7_23 (constants.%require_complete.a7a)]
// CHECK:STDOUT:   %.loc7_23.24: <instruction> = convert_to_category_action %.loc7_23.4, value_or_ref [template]
// CHECK:STDOUT:   %.loc7_23.25: @F.%.loc7_23.22 (%.57c) = splice_inst %.loc7_23.24 [template = %.loc7_23.25 (constants.%.0c5)]
// CHECK:STDOUT:   %.loc7_23.26: <instruction> = choice_alternative_test_action %.loc7_23.5, Break [template]
// CHECK:STDOUT:   %.loc7_23.27: bool = splice_inst %.loc7_23.26 [template = %.loc7_23.27 (constants.%.a30)]
// CHECK:STDOUT:   %.loc7_23.28: <instruction> = choice_payload_action %.loc7_23.5, Break [template]
// CHECK:STDOUT:   %.loc7_23.29: type = type_of_inst %.loc7_23.28 [template = %.loc7_23.29 (constants.%.cb5)]
// CHECK:STDOUT:   %.loc7_23.30: @F.%.loc7_23.29 (%.cb5) = splice_inst %.loc7_23.28 [template = %.loc7_23.30 (constants.%.770)]
// CHECK:STDOUT:   %.loc7_23.31: <instruction> = call_action (%impl.elem3, %.loc7_23.8), true [template]
// CHECK:STDOUT:   %.loc7_23.32: type = type_of_inst %.loc7_23.31 [template = %.loc7_23.32 (constants.%.d29)]
// CHECK:STDOUT:   %.loc7_23.33: @F.%.loc7_23.32 (%.d29) = splice_inst %.loc7_23.31 [template = %.loc7_23.33 (constants.%.8e6)]
// CHECK:STDOUT:   %.loc7_23.34: <instruction> = initialize_action %.loc7_23.11, constants.%Optional.23a, %return.param, none, false [template]
// CHECK:STDOUT:   %.loc7_23.35: %Optional.23a = splice_inst %.loc7_23.34 [template = %.loc7_23.35 (constants.%.189)]
// CHECK:STDOUT:   %.loc7_23.36: <instruction> = destroy_temporaries_action (%.loc7_23.34, %.loc7_23.31, %.loc7_23.28, %.loc7_23.26, %.loc7_23.24, %.loc7_23.21, %.loc7_23.18, %.loc7_22.7, %.loc7_22.4), invalid [template]
// CHECK:STDOUT:   %.loc7_23.37: %empty_tuple.type = splice_inst %.loc7_23.36 [template = %.loc7_23.37 (constants.%.c82)]
// CHECK:STDOUT:   %.loc7_23.38: <instruction> = choice_payload_action %.loc7_23.5, Continue [template]
// CHECK:STDOUT:   %.loc7_23.39: type = type_of_inst %.loc7_23.38 [template = %.loc7_23.39 (constants.%.537)]
// CHECK:STDOUT:   %.loc7_23.40: @F.%.loc7_23.39 (%.537) = splice_inst %.loc7_23.38 [template = %.loc7_23.40 (constants.%.196)]
// CHECK:STDOUT:   %.loc7_23.41: <instruction> = convert_to_value_action %.loc7_23.15, constants.%i32 [template]
// CHECK:STDOUT:   %.loc7_23.42: %i32 = splice_inst %.loc7_23.41 [template = %.loc7_23.42 (constants.%.232)]
// CHECK:STDOUT:   %.loc7_23.43: <instruction> = destroy_temporaries_action (%.loc7_23.41, %.loc7_23.38, %.loc7_23.26, %.loc7_23.24, %.loc7_23.21, %.loc7_23.18, %.loc7_22.7, %.loc7_22.4), invalid [template]
// CHECK:STDOUT:   %.loc7_23.44: %empty_tuple.type = splice_inst %.loc7_23.43 [template = %.loc7_23.44 (constants.%.fb4)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: @F.%T.loc5_16.1 (%T.67db0b.2)) -> out %return.param: %Optional.23a {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %Find.ref: %Find.type = name_ref Find, file.%Find.decl [concrete = constants.%Find]
// CHECK:STDOUT:     %x.ref: @F.%T.loc5_16.1 (%T.67db0b.2) = name_ref x, %x
// CHECK:STDOUT:     %.loc7_22.1: type = type_of_inst %.loc7_22.4 [template = %.loc7_22.5 (constants.%.59d)]
// CHECK:STDOUT:     %.loc7_22.2: @F.%.loc7_22.5 (%.59d) = splice_inst %.loc7_22.4 [template = %.loc7_22.6 (constants.%.e8e)]
// CHECK:STDOUT:     %.loc7_22.3: @F.%.loc7_22.5 (%.59d) = splice_inst %.loc7_22.7 [template = %.loc7_22.8 (constants.%.1c7b)]
// CHECK:STDOUT:     %.loc7_23.1: type = type_of_inst %.loc7_23.18 [template = %.loc7_23.19 (constants.%.8cb)]
// CHECK:STDOUT:     %.loc7_23.2: @F.%.loc7_23.19 (%.8cb) = splice_inst %.loc7_23.18 [template = %.loc7_23.20 (constants.%.c23)]
// CHECK:STDOUT:     %.loc7_23.3: type = type_of_inst %.loc7_23.21 [template = %.loc7_23.22 (constants.%.57c)]
// CHECK:STDOUT:     %.loc7_23.4: @F.%.loc7_23.22 (%.57c) = splice_inst %.loc7_23.21 [template = %.loc7_23.23 (constants.%.e63)]
// CHECK:STDOUT:     %.loc7_23.5: @F.%.loc7_23.22 (%.57c) = splice_inst %.loc7_23.24 [template = %.loc7_23.25 (constants.%.0c5)]
// CHECK:STDOUT:     %.loc7_23.6: bool = splice_inst %.loc7_23.26 [template = %.loc7_23.27 (constants.%.a30)]
// CHECK:STDOUT:     if %.loc7_23.6 br !.loc7_23.1 else br !.loc7_23.2
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc7_23.1:
// CHECK:STDOUT:     %.loc7_23.7: type = type_of_inst %.loc7_23.28 [template = %.loc7_23.29 (constants.%.cb5)]
// CHECK:STDOUT:     %.loc7_23.8: @F.%.loc7_23.29 (%.cb5) = splice_inst %.loc7_23.28 [template = %.loc7_23.30 (constants.%.770)]
// CHECK:STDOUT:     %Try.facet: %Try.type = facet_value constants.%Optional.23a, (constants.%Try.impl_witness.409) [concrete = constants.%Try.facet]
// CHECK:STDOUT:     %.loc7_23.9: %Try.type = converted constants.%Optional.23a, %Try.facet [concrete = constants.%Try.facet]
// CHECK:STDOUT:     %impl.elem3: %.0ec = impl_witness_access constants.%Try.impl_witness.409, element3 [concrete = constants.%Optional.as.Try.impl.FromBreak.045]
// CHECK:STDOUT:     %.loc7_23.10: type = type_of_inst %.loc7_23.31 [template = %.loc7_23.32 (constants.%.d29)]
// CHECK:STDOUT:     %.loc7_23.11: @F.%.loc7_23.32 (%.d29) = splice_inst %.loc7_23.31 [template = %.loc7_23.33 (constants.%.8e6)]
// CHECK:STDOUT:     %.loc7_23.12: %Optional.23a = splice_inst %.loc7_23.34 [template = %.loc7_23.35 (constants.%.189)]
// CHECK:STDOUT:     %.loc7_23.13: %empty_tuple.type = splice_inst %.loc7_23.36 [template = %.loc7_23.37 (constants.%.c82)]
// CHECK:STDOUT:     return %.loc7_23.12 to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc7_23.2:
// CHECK:STDOUT:     %.loc7_23.14: type = type_of_inst %.loc7_23.38 [template = %.loc7_23.39 (constants.%.537)]
// CHECK:STDOUT:     %.loc7_23.15: @F.%.loc7_23.39 (%.537) = splice_inst %.loc7_23.38 [template = %.loc7_23.40 (constants.%.196)]
// CHECK:STDOUT:     %.loc7_23.16: %i32 = splice_inst %.loc7_23.41 [template = %.loc7_23.42 (constants.%.232)]
// CHECK:STDOUT:     %i32.loc7: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %y: %i32 = wrapper_binding y, %.loc7_23.16
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %y.patt: %pattern_type.d94 = value_binding_pattern y [concrete = constants.%y.patt]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %.loc7_23.17: %empty_tuple.type = splice_inst %.loc7_23.43 [template = %.loc7_23.44 (constants.%.fb4)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc7_23.1(%self.param: ref %u1.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc7_23.2(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc7_23.3(%self.param: ref %tuple.type.294) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc7_23.4(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc7_23.5(%self.param: ref %tuple.type.9fb) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc7_23.6(%self.param: ref %.1ec) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc7_23.7(%self.param: ref %struct_type.discriminant.payload.d8d) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc7_23.8(%self.param: ref %ControlFlow.23b) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%T.67db0b.2) {
// CHECK:STDOUT:   %T.patt.loc5_16.2 => constants.%T.patt.a4c109.2
// CHECK:STDOUT:   %T.loc5_16.1 => constants.%T.67db0b.2
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.51d1c4.1
// CHECK:STDOUT:   %x.param_patt.loc5_25.2 => constants.%x.param_patt.91d
// CHECK:STDOUT:   %x.patt.loc5_25.2 => constants.%x.patt.260
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%i32) {
// CHECK:STDOUT:   %T.patt.loc5_16.2 => constants.%T.patt.a4c109.2
// CHECK:STDOUT:   %T.loc5_16.1 => constants.%i32
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.d94
// CHECK:STDOUT:   %x.param_patt.loc5_25.2 => constants.%x.param_patt.051
// CHECK:STDOUT:   %x.patt.loc5_25.2 => constants.%x.patt.0f7
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc5 => constants.%complete_type.f8a
// CHECK:STDOUT:   %.loc7_22.4 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc7_22.5 => constants.%Optional.23a
// CHECK:STDOUT:   %.loc7_22.6 => <not constant>
// CHECK:STDOUT:   %require_complete.loc7_22 => constants.%complete_type.2cf
// CHECK:STDOUT:   %.loc7_22.7 => constants.%inst.temporary.426619.1
// CHECK:STDOUT:   %.loc7_22.8 => <not constant>
// CHECK:STDOUT:   %.loc7_23.18 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc7_23.19 => <bound method>
// CHECK:STDOUT:   %.loc7_23.20 => <not constant>
// CHECK:STDOUT:   %.loc7_23.21 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc7_23.22 => constants.%ControlFlow.23b
// CHECK:STDOUT:   %.loc7_23.23 => <not constant>
// CHECK:STDOUT:   %require_complete.loc7_23 => constants.%complete_type.476
// CHECK:STDOUT:   %.loc7_23.24 => constants.%inst.temporary.426619.2
// CHECK:STDOUT:   %.loc7_23.25 => <not constant>
// CHECK:STDOUT:   %.loc7_23.26 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc7_23.27 => <not constant>
// CHECK:STDOUT:   %.loc7_23.28 => constants.%inst.splice_block.426619.5
// CHECK:STDOUT:   %.loc7_23.29 => constants.%empty_tuple.type
// CHECK:STDOUT:   %.loc7_23.30 => constants.%empty_tuple.af4396.1
// CHECK:STDOUT:   %.loc7_23.31 => constants.%inst.splice_block.426619.6
// CHECK:STDOUT:   %.loc7_23.32 => constants.%Optional.23a
// CHECK:STDOUT:   %.loc7_23.33 => <not constant>
// CHECK:STDOUT:   %.loc7_23.34 => constants.%inst.splice_block.426619.7
// CHECK:STDOUT:   %.loc7_23.35 => <not constant>
// CHECK:STDOUT:   %.loc7_23.36 => constants.%inst.splice_block.426619.8
// CHECK:STDOUT:   %.loc7_23.37 => <not constant>
// CHECK:STDOUT:   %.loc7_23.38 => constants.%inst.splice_block.426619.9
// CHECK:STDOUT:   %.loc7_23.39 => constants.%i32
// CHECK:STDOUT:   %.loc7_23.40 => <not constant>
// CHECK:STDOUT:   %.loc7_23.41 => constants.%inst.splice_block.426619.10
// CHECK:STDOUT:   %.loc7_23.42 => <not constant>
// CHECK:STDOUT:   %.loc7_23.43 => constants.%inst.splice_block.426619.11
// CHECK:STDOUT:   %.loc7_23.44 => <not constant>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- two_specifics.carbon = $two_specifics
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.a4c109.1: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.67db0b.1: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.51d1c4.1: type = pattern_type %T.67db0b.1 [template]
// CHECK:STDOUT:   %x.param_patt.91d: %pattern_type.51d1c4.1 = value_param_pattern [template]
// CHECK:STDOUT:   %x.patt.260: %pattern_type.51d1c4.1 = wrapper_binding_pattern x, %x.param_patt.91d [template]
// CHECK:STDOUT:   %.184347.1: Core.Form = init_form %T.67db0b.1 [template]
// CHECK:STDOUT:   %return.param_patt.41d2d9.1: %pattern_type.51d1c4.1 = out_param_pattern [template]
// CHECK:STDOUT:   %return.patt.b39: %pattern_type.51d1c4.1 = return_slot_pattern %return.param_patt.41d2d9.1, %T.67db0b.1 [template]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Try.type: type = facet_type <@Try> [concrete]
// CHECK:STDOUT:   %Self.6bf: %Try.type = symbolic_binding Self, 0 [symbolic]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type.38f: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Self.6bf) [symbolic]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.b17: %Try.WithSelf.FromBreak.type.38f = struct_value () [symbolic]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.c90: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Self.6bf) [symbolic]
// CHECK:STDOUT:   %Try.WithSelf.Branch.3c1: %Try.WithSelf.Branch.type.c90 = struct_value () [symbolic]
// CHECK:STDOUT:   %int_1.5b8115.1: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8115.1) [concrete]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %Try.assoc_type: type = assoc_entity_type @Try [concrete]
// CHECK:STDOUT:   %assoc2: %Try.assoc_type = assoc_entity element2, imports.%Core.Branch [concrete]
// CHECK:STDOUT:   %.8cb5e6.1: type = type_of_inst @F.%.loc6_4.18 [template]
// CHECK:STDOUT:   %.c234ea.1: %.8cb5e6.1 = splice_inst @F.%.loc6_4.18 [template]
// CHECK:STDOUT:   %.57c: type = type_of_inst @F.%.loc6_4.21 [template]
// CHECK:STDOUT:   %.e63: %.57c = splice_inst @F.%.loc6_4.21 [template]
// CHECK:STDOUT:   %require_complete.a7a: <witness> = require_complete_type %.57c [template]
// CHECK:STDOUT:   %.0c5: %.57c = splice_inst @F.%.loc6_4.24 [template]
// CHECK:STDOUT:   %.a30: bool = splice_inst @F.%.loc6_4.26 [template]
// CHECK:STDOUT:   %.cb5: type = type_of_inst @F.%.loc6_4.28 [template]
// CHECK:STDOUT:   %.770: %.cb5 = splice_inst @F.%.loc6_4.28 [template]
// CHECK:STDOUT:   %assoc3: %Try.assoc_type = assoc_entity element3, imports.%Core.FromBreak [concrete]
// CHECK:STDOUT:   %.8cb5e6.2: type = type_of_inst @F.%.loc6_4.31 [template]
// CHECK:STDOUT:   %.c234ea.2: %.8cb5e6.2 = splice_inst @F.%.loc6_4.31 [template]
// CHECK:STDOUT:   %.f72: type = type_of_inst @F.%.loc6_4.34 [template]
// CHECK:STDOUT:   %.0e4: %.f72 = splice_inst @F.%.loc6_4.34 [template]
// CHECK:STDOUT:   %.05ff1c.1: %T.67db0b.1 = splice_inst @F.%.loc6_4.37 [template]
// CHECK:STDOUT:   %.f69: %empty_tuple.type = splice_inst @F.%.loc6_4.39 [template]
// CHECK:STDOUT:   %.537: type = type_of_inst @F.%.loc6_4.41 [template]
// CHECK:STDOUT:   %.196: %.537 = splice_inst @F.%.loc6_4.41 [template]
// CHECK:STDOUT:   %.9c8: %empty_tuple.type = splice_inst @F.%.loc6_4.44 [template]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %T.ee8: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Copy.type.9ea: type = fn_type @T.as_type.as.OptionalStorage.impl.Copy, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Copy.b74: %T.as_type.as.OptionalStorage.impl.Copy.type.9ea = struct_value () [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.0b9: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.type.f57: type = fn_type @T.as_type.as.OptionalStorage.impl.Get, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.8f0: %T.as_type.as.OptionalStorage.impl.Get.type.f57 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.579: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.6a5: %T.as_type.as.OptionalStorage.impl.Has.type.579 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.type.68f: type = fn_type @T.as_type.as.OptionalStorage.impl.None, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.a87: %T.as_type.as.OptionalStorage.impl.None.type.68f = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.e22: <witness> = lookup_impl_witness %DefaultOptionalStorage.0b9, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.dd6: <witness> = lookup_impl_witness %DefaultOptionalStorage.0b9, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.75f: %Destroy.type = facet_value %DefaultOptionalStorage.0b9, (%SubobjectDestroy.lookup_impl_witness.e22, %DestroyImpl.lookup_impl_witness.dd6) [symbolic]
// CHECK:STDOUT:   %T.67db0b.2: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.37b: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.ccd: %T.as_type.as.DestroyImpl.impl.Op.type.37b = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc11_29.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.825: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.6dc: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.825) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.032: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.9dc: %Int.as.Copy.impl.Op.type.032 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.a09: <witness> = impl_witness imports.%Copy.impl_witness_table.d7c, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value.57f: %facet_type.130 = facet_value %i32, (%custom_witness.b80ef6.2, %DestroyImpl.impl_witness.6dc, %Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.af2: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%facet_value.57f) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.617: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.36f, @T.as_type.as.OptionalStorage.impl(%facet_value.57f) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.fef: %OptionalStorage.type = facet_value %i32, (%OptionalStorage.impl_witness.617) [concrete]
// CHECK:STDOUT:   %Optional.23a: type = class_type @Optional, @Optional(%OptionalStorage.facet.fef) [concrete]
// CHECK:STDOUT:   %pattern_type.84d: type = pattern_type %Optional.23a [concrete]
// CHECK:STDOUT:   %x.param_patt.016: %pattern_type.84d = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.b10: %pattern_type.84d = wrapper_binding_pattern x, %x.param_patt.016 [concrete]
// CHECK:STDOUT:   %E: type = symbolic_binding E, 1 [symbolic]
// CHECK:STDOUT:   %empty_tuple.af4396.1: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %Result.d91: type = class_type @Result, @Result(%empty_tuple.type, bool) [concrete]
// CHECK:STDOUT:   %pattern_type.969: type = pattern_type %Result.d91 [concrete]
// CHECK:STDOUT:   %complete_type.2cf: <witness> = complete_type_witness %DefaultOptionalStorage.af2 [concrete]
// CHECK:STDOUT:   %tuple.type.9fb: type = tuple_type (%empty_tuple.type) [concrete]
// CHECK:STDOUT:   %tuple.type.bc0: type = tuple_type (bool) [concrete]
// CHECK:STDOUT:   %.656: type = custom_layout_type {size=1, align=1, .Success@0: %tuple.type.9fb, .Failure@0: %tuple.type.bc0} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.4f0: type = struct_type {.discriminant: %u1, .payload: %.656} [concrete]
// CHECK:STDOUT:   %complete_type.139: <witness> = complete_type_witness %struct_type.discriminant.payload.4f0 [concrete]
// CHECK:STDOUT:   %.726: Core.Form = init_form %Optional.23a [concrete]
// CHECK:STDOUT:   %return.param_patt.1a2: %pattern_type.84d = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.942: %pattern_type.84d = return_slot_pattern %return.param_patt.1a2, %Optional.23a [concrete]
// CHECK:STDOUT:   %x.param_patt.8c6: %pattern_type.969 = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.201: %pattern_type.969 = wrapper_binding_pattern x, %x.param_patt.8c6 [concrete]
// CHECK:STDOUT:   %.111ac0.1: Core.Form = init_form %Result.d91 [concrete]
// CHECK:STDOUT:   %return.param_patt.da3: %pattern_type.969 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.53d: %pattern_type.969 = return_slot_pattern %return.param_patt.da3, %Result.d91 [concrete]
// CHECK:STDOUT:   %facet_type.83d: type = facet_type <@OptionalStorage & @Destroy> [concrete]
// CHECK:STDOUT:   %T.f9f: %facet_type.83d = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.type.3b1: type = fn_type @Optional.as.Try.impl.FromBreak, @Optional.as.Try.impl(%T.f9f) [symbolic]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.21b: %Optional.as.Try.impl.FromBreak.type.3b1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.type.c1c: type = fn_type @Optional.as.Try.impl.Branch, @Optional.as.Try.impl(%T.f9f) [symbolic]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.2f1: %Optional.as.Try.impl.Branch.type.c1c = struct_value () [symbolic]
// CHECK:STDOUT:   %facet_value.ae2b5f.1: %facet_type.83d = facet_value %i32, (%OptionalStorage.impl_witness.617, %custom_witness.b80ef6.2, %DestroyImpl.impl_witness.6dc) [concrete]
// CHECK:STDOUT:   %Try.impl_witness.409: <witness> = impl_witness imports.%Try.impl_witness_table.57e, @Optional.as.Try.impl(%facet_value.ae2b5f.1) [concrete]
// CHECK:STDOUT:   %Try.facet.55602d.1: %Try.type = facet_value %Optional.23a, (%Try.impl_witness.409) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.b31: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet.55602d.1) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type.703: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Try.facet.55602d.1) [concrete]
// CHECK:STDOUT:   %.977: type = fn_type_with_self_type %Try.WithSelf.Branch.type.b31, %Try.facet.55602d.1 [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.type.d78: type = fn_type @Optional.as.Try.impl.Branch, @Optional.as.Try.impl(%facet_value.ae2b5f.1) [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.0c3: %Optional.as.Try.impl.Branch.type.d78 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.type.07c: type = fn_type @Optional.as.Try.impl.FromBreak, @Optional.as.Try.impl(%facet_value.ae2b5f.1) [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.045: %Optional.as.Try.impl.FromBreak.type.07c = struct_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.be3: <bound method> = splice_block %bound_method.6e2 {
// CHECK:STDOUT:       %.71ff13.2: %Optional.23a = specific_inst @F.%x.ref.loc6, @F(%Optional.23a)
// CHECK:STDOUT:       %impl.elem2.bc9: %.977 = impl_witness_access %Try.impl_witness.409, element2 [concrete = %Optional.as.Try.impl.Branch.0c3]
// CHECK:STDOUT:       %bound_method.6e2: <bound method> = bound_method %.71ff13.2, %impl.elem2.bc9
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ControlFlow.23b: type = class_type @ControlFlow, @ControlFlow(%i32, %empty_tuple.type) [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.specific_fn: <specific function> = specific_function %Optional.as.Try.impl.Branch.0c3, @Optional.as.Try.impl.Branch(%facet_value.ae2b5f.1) [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %.1ec: type = custom_layout_type {size=4, align=4, .Continue@0: %tuple.type.294, .Break@0: %tuple.type.9fb} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.d8d: type = struct_type {.discriminant: %u1, .payload: %.1ec} [concrete]
// CHECK:STDOUT:   %complete_type.476: <witness> = complete_type_witness %struct_type.discriminant.payload.d8d [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.3fb: init %ControlFlow.23b = splice_block %Optional.as.Try.impl.Branch.call {
// CHECK:STDOUT:       %facet_value.ae2b5f.2: %facet_type.83d = facet_value %i32, (%OptionalStorage.impl_witness.617, %custom_witness.b80ef6.2, %DestroyImpl.impl_witness.6dc) [concrete = %facet_value.ae2b5f.1]
// CHECK:STDOUT:       %.cf85fc.1: %facet_type.83d = converted %i32, %facet_value.ae2b5f.2 [concrete = %facet_value.ae2b5f.1]
// CHECK:STDOUT:       %facet_value.ae2b5f.3: %facet_type.83d = facet_value %i32, (%OptionalStorage.impl_witness.617, %custom_witness.b80ef6.2, %DestroyImpl.impl_witness.6dc) [concrete = %facet_value.ae2b5f.1]
// CHECK:STDOUT:       %.cf85fc.2: %facet_type.83d = converted %i32, %facet_value.ae2b5f.3 [concrete = %facet_value.ae2b5f.1]
// CHECK:STDOUT:       %specific_fn.1b9: <specific function> = specific_function %impl.elem2.bc9, @Optional.as.Try.impl.Branch(%facet_value.ae2b5f.1) [concrete = %Optional.as.Try.impl.Branch.specific_fn]
// CHECK:STDOUT:       %bound_method.3aa: <bound method> = bound_method %.71ff13.2, %specific_fn.1b9
// CHECK:STDOUT:       %.c2d: ref %ControlFlow.23b = temporary_storage
// CHECK:STDOUT:       %Optional.as.Try.impl.Branch.call: init %ControlFlow.23b to %.c2d = call %bound_method.3aa(%.71ff13.2)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.temporary.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.477: ref %ControlFlow.23b = temporary %.c2d, %.3fb
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ImplicitAs.type.aa2: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.bad: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.b0c(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.9c7: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.bad = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.291: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.9a7, @Core.IntLiteral.as.ImplicitAs.impl.b0c(%int_1.5b8115.1) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.aa2 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.291) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.6ab: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.8e1: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.6ab, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.d88: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.b0c(%int_1.5b8115.1) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.761: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.d88 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_1.5b8115.1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.761 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.761, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_1.5b8115.1) [concrete]
// CHECK:STDOUT:   %bound_method.564: <bound method> = bound_method %int_1.5b8115.1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %EqWith.type.ddb: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.4f4: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.dc4(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.ea9: %UInt.as.EqWith.impl.Equal.type.4f4 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.077: <witness> = impl_witness imports.%EqWith.impl_witness_table.a6f, @UInt.as.EqWith.impl.dc4(%int_1.5b8115.1, %int_1.5b8115.1) [concrete]
// CHECK:STDOUT:   %EqWith.facet.152: %EqWith.type.ddb = facet_value %u1, (%EqWith.impl_witness.077) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.d99: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.152) [concrete]
// CHECK:STDOUT:   %.de2: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.d99, %EqWith.facet.152 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.ac7: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.dc4(%int_1.5b8115.1, %int_1.5b8115.1) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.c2c: %UInt.as.EqWith.impl.Equal.type.ac7 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.c2c [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.1d6: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.c2c, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8115.1, %int_1.5b8115.1) [concrete]
// CHECK:STDOUT:   %bound_method.1d9: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.1d6 [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.0fb4: bool = splice_block %.936 {
// CHECK:STDOUT:       %int_1.5b8115.3: Core.IntLiteral = int_value 1 [concrete = %int_1.5b8115.1]
// CHECK:STDOUT:       %impl.elem0.93adb9.2: %.8e1 = impl_witness_access %ImplicitAs.impl_witness.291, element0 [concrete = %Core.IntLiteral.as.ImplicitAs.impl.Convert.761]
// CHECK:STDOUT:       %bound_method.6abb5b.2: <bound method> = bound_method %int_1.5b8115.3, %impl.elem0.93adb9.2 [concrete = %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:       %specific_fn.0b002c.2: <specific function> = specific_function %impl.elem0.93adb9.2, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_1.5b8115.1) [concrete = %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:       %bound_method.71de38.2: <bound method> = bound_method %int_1.5b8115.3, %specific_fn.0b002c.2 [concrete = %bound_method.564]
// CHECK:STDOUT:       %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.473189.2: init %u1 = call %bound_method.71de38.2(%int_1.5b8115.3) [concrete = %int_1.5c2]
// CHECK:STDOUT:       %.28e88a.2: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.473189.2 [concrete = %int_1.5c2]
// CHECK:STDOUT:       %.6112ec.2: %u1 = converted %int_1.5b8115.3, %.28e88a.2 [concrete = %int_1.5c2]
// CHECK:STDOUT:       %.8bd: ref %u1 = class_element_access %.477, element0
// CHECK:STDOUT:       %impl.elem0.84a124.2: %.de2 = impl_witness_access %EqWith.impl_witness.077, element0 [concrete = %UInt.as.EqWith.impl.Equal.c2c]
// CHECK:STDOUT:       %bound_method.3dbcd2.2: <bound method> = bound_method %.6112ec.2, %impl.elem0.84a124.2 [concrete = %UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:       %specific_fn.db44f4.2: <specific function> = specific_function %impl.elem0.84a124.2, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8115.1, %int_1.5b8115.1) [concrete = %UInt.as.EqWith.impl.Equal.specific_fn.1d6]
// CHECK:STDOUT:       %bound_method.655ee6.2: <bound method> = bound_method %.6112ec.2, %specific_fn.db44f4.2 [concrete = %bound_method.1d9]
// CHECK:STDOUT:       %.da1: %u1 = acquire_value %.8bd
// CHECK:STDOUT:       %UInt.as.EqWith.impl.Equal.call.15d: init bool = call %bound_method.655ee6.2(%.6112ec.2, %.da1)
// CHECK:STDOUT:       %.a2d: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.15d
// CHECK:STDOUT:       %.936: bool = converted %UInt.as.EqWith.impl.Equal.call.15d, %.a2d
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.35a: %empty_tuple.type = splice_block %.195 [concrete = %empty_tuple.af4396.1] {
// CHECK:STDOUT:       %.95a5e5.2: ref %.1ec = class_element_access %.477, element1
// CHECK:STDOUT:       %.86c: ref %tuple.type.9fb = class_element_access %.95a5e5.2, element1
// CHECK:STDOUT:       %tuple.elem0.b07: ref %empty_tuple.type = tuple_access %.86c, element0
// CHECK:STDOUT:       %empty_tuple.af4396.3: %empty_tuple.type = tuple_value () [concrete = %empty_tuple.af4396.1]
// CHECK:STDOUT:       %.195: %empty_tuple.type = converted %tuple.elem0.b07, %empty_tuple.af4396.3 [concrete = %empty_tuple.af4396.1]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.0ec: type = fn_type_with_self_type %Try.WithSelf.FromBreak.type.703, %Try.facet.55602d.1 [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.5: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.74a3: %.0ec = splice_block %impl.elem3.11b [concrete = %Optional.as.Try.impl.FromBreak.045] {
// CHECK:STDOUT:       %Try.facet.55602d.2: %Try.type = facet_value %Optional.23a, (%Try.impl_witness.409) [concrete = %Try.facet.55602d.1]
// CHECK:STDOUT:       %.6e1: %Try.type = converted %Optional.23a, %Try.facet.55602d.2 [concrete = %Try.facet.55602d.1]
// CHECK:STDOUT:       %impl.elem3.11b: %.0ec = impl_witness_access %Try.impl_witness.409, element3 [concrete = %Optional.as.Try.impl.FromBreak.045]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.6: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.d5e: init %Optional.23a = splice_block %Optional.as.Try.impl.FromBreak.call {
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %Optional.as.Try.impl.FromBreak.call: init %Optional.23a to %.b5dede.2 = call %Optional.as.Try.impl.FromBreak.specific_fn.b04284.2(%empty_tuple.af4396.1)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.7: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.c67: init %Optional.23a = splice_block %.d5e {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.8: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.1: %empty_tuple.type = splice_block %empty_tuple.af4396.1 [concrete = %empty_tuple.af4396.1] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.9: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.9859: %i32 = splice_block %.880 {
// CHECK:STDOUT:       %.95a5e5.1: ref %.1ec = class_element_access %.477, element1
// CHECK:STDOUT:       %.93d: ref %tuple.type.294 = class_element_access %.95a5e5.1, element0
// CHECK:STDOUT:       %tuple.elem0.a75: ref %i32 = tuple_access %.93d, element0
// CHECK:STDOUT:       %.880: %i32 = acquire_value %tuple.elem0.a75
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.10: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.2: %empty_tuple.type = splice_block %empty_tuple.af4396.1 [concrete = %empty_tuple.af4396.1] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.11: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.3ca: init %Optional.23a = splice_block %Optional.as.Copy.impl.Op.call {
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.12: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.3: %empty_tuple.type = splice_block %empty_tuple.af4396.1 [concrete = %empty_tuple.af4396.1] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.type.af2: type = fn_type @Result.as.Try.impl.FromBreak, @Result.as.Try.impl(%T.67db0b.2, %E) [symbolic]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.7cb: %Result.as.Try.impl.FromBreak.type.af2 = struct_value () [symbolic]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.type.9ef: type = fn_type @Result.as.Try.impl.Branch, @Result.as.Try.impl(%T.67db0b.2, %E) [symbolic]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.f4f: %Result.as.Try.impl.Branch.type.9ef = struct_value () [symbolic]
// CHECK:STDOUT:   %Try.impl_witness.a2a: <witness> = impl_witness imports.%Try.impl_witness_table.b49, @Result.as.Try.impl(%empty_tuple.type, bool) [concrete]
// CHECK:STDOUT:   %Try.facet.c88749.1: %Try.type = facet_value %Result.d91, (%Try.impl_witness.a2a) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.227: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet.c88749.1) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type.96c: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Try.facet.c88749.1) [concrete]
// CHECK:STDOUT:   %.a68: type = fn_type_with_self_type %Try.WithSelf.Branch.type.227, %Try.facet.c88749.1 [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.type.81e: type = fn_type @Result.as.Try.impl.Branch, @Result.as.Try.impl(%empty_tuple.type, bool) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.c91: %Result.as.Try.impl.Branch.type.81e = struct_value () [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.type.9ba: type = fn_type @Result.as.Try.impl.FromBreak, @Result.as.Try.impl(%empty_tuple.type, bool) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.d7a: %Result.as.Try.impl.FromBreak.type.9ba = struct_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.13: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.e78: <bound method> = splice_block %bound_method.5ec {
// CHECK:STDOUT:       %.2fe0e0.2: %Result.d91 = specific_inst @F.%x.ref.loc6, @F(%Result.d91)
// CHECK:STDOUT:       %impl.elem2.a34: %.a68 = impl_witness_access %Try.impl_witness.a2a, element2 [concrete = %Result.as.Try.impl.Branch.c91]
// CHECK:STDOUT:       %bound_method.5ec: <bound method> = bound_method %.2fe0e0.2, %impl.elem2.a34
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ControlFlow.571: type = class_type @ControlFlow, @ControlFlow(%empty_tuple.type, bool) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.specific_fn.3b0: <specific function> = specific_function %Result.as.Try.impl.Branch.c91, @Result.as.Try.impl.Branch(%empty_tuple.type, bool) [concrete]
// CHECK:STDOUT:   %.417: type = custom_layout_type {size=1, align=1, .Continue@0: %tuple.type.9fb, .Break@0: %tuple.type.bc0} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.019: type = struct_type {.discriminant: %u1, .payload: %.417} [concrete]
// CHECK:STDOUT:   %complete_type.9ae: <witness> = complete_type_witness %struct_type.discriminant.payload.019 [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.14: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.12a: init %ControlFlow.571 = splice_block %Result.as.Try.impl.Branch.call {
// CHECK:STDOUT:       %specific_fn.45c: <specific function> = specific_function %impl.elem2.a34, @Result.as.Try.impl.Branch(%empty_tuple.type, bool) [concrete = %Result.as.Try.impl.Branch.specific_fn.3b0]
// CHECK:STDOUT:       %bound_method.cea: <bound method> = bound_method %.2fe0e0.2, %specific_fn.45c
// CHECK:STDOUT:       %.8c4: ref %ControlFlow.571 = temporary_storage
// CHECK:STDOUT:       %Result.as.Try.impl.Branch.call: init %ControlFlow.571 to %.8c4 = call %bound_method.cea(%.2fe0e0.2)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.temporary.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.91a: ref %ControlFlow.571 = temporary %.8c4, %.12a
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.15: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.b59: bool = splice_block %.862 {
// CHECK:STDOUT:       %int_1.5b8115.2: Core.IntLiteral = int_value 1 [concrete = %int_1.5b8115.1]
// CHECK:STDOUT:       %impl.elem0.93adb9.1: %.8e1 = impl_witness_access %ImplicitAs.impl_witness.291, element0 [concrete = %Core.IntLiteral.as.ImplicitAs.impl.Convert.761]
// CHECK:STDOUT:       %bound_method.6abb5b.1: <bound method> = bound_method %int_1.5b8115.2, %impl.elem0.93adb9.1 [concrete = %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:       %specific_fn.0b002c.1: <specific function> = specific_function %impl.elem0.93adb9.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_1.5b8115.1) [concrete = %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:       %bound_method.71de38.1: <bound method> = bound_method %int_1.5b8115.2, %specific_fn.0b002c.1 [concrete = %bound_method.564]
// CHECK:STDOUT:       %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.473189.1: init %u1 = call %bound_method.71de38.1(%int_1.5b8115.2) [concrete = %int_1.5c2]
// CHECK:STDOUT:       %.28e88a.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.473189.1 [concrete = %int_1.5c2]
// CHECK:STDOUT:       %.6112ec.1: %u1 = converted %int_1.5b8115.2, %.28e88a.1 [concrete = %int_1.5c2]
// CHECK:STDOUT:       %.230: ref %u1 = class_element_access %.91a, element0
// CHECK:STDOUT:       %impl.elem0.84a124.1: %.de2 = impl_witness_access %EqWith.impl_witness.077, element0 [concrete = %UInt.as.EqWith.impl.Equal.c2c]
// CHECK:STDOUT:       %bound_method.3dbcd2.1: <bound method> = bound_method %.6112ec.1, %impl.elem0.84a124.1 [concrete = %UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:       %specific_fn.db44f4.1: <specific function> = specific_function %impl.elem0.84a124.1, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8115.1, %int_1.5b8115.1) [concrete = %UInt.as.EqWith.impl.Equal.specific_fn.1d6]
// CHECK:STDOUT:       %bound_method.655ee6.1: <bound method> = bound_method %.6112ec.1, %specific_fn.db44f4.1 [concrete = %bound_method.1d9]
// CHECK:STDOUT:       %.8e6: %u1 = acquire_value %.230
// CHECK:STDOUT:       %UInt.as.EqWith.impl.Equal.call.938: init bool = call %bound_method.655ee6.1(%.6112ec.1, %.8e6)
// CHECK:STDOUT:       %.4c9: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.938
// CHECK:STDOUT:       %.862: bool = converted %UInt.as.EqWith.impl.Equal.call.938, %.4c9
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.16: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.024: bool = splice_block %.ef6 {
// CHECK:STDOUT:       %.ac2852.2: ref %.417 = class_element_access %.91a, element1
// CHECK:STDOUT:       %.966: ref %tuple.type.bc0 = class_element_access %.ac2852.2, element1
// CHECK:STDOUT:       %tuple.elem0.f1b: ref bool = tuple_access %.966, element0
// CHECK:STDOUT:       %.ef6: bool = acquire_value %tuple.elem0.f1b
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.00f: type = fn_type_with_self_type %Try.WithSelf.FromBreak.type.96c, %Try.facet.c88749.1 [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.17: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.1c3: %.00f = splice_block %impl.elem3.e69 [concrete = %Result.as.Try.impl.FromBreak.d7a] {
// CHECK:STDOUT:       %Try.facet.c88749.2: %Try.type = facet_value %Result.d91, (%Try.impl_witness.a2a) [concrete = %Try.facet.c88749.1]
// CHECK:STDOUT:       %.cfd: %Try.type = converted %Result.d91, %Try.facet.c88749.2 [concrete = %Try.facet.c88749.1]
// CHECK:STDOUT:       %impl.elem3.e69: %.00f = impl_witness_access %Try.impl_witness.a2a, element3 [concrete = %Result.as.Try.impl.FromBreak.d7a]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.18: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.6da: init %Result.d91 = splice_block %Result.as.Try.impl.FromBreak.call {
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %Result.as.Try.impl.FromBreak.call: init %Result.d91 to %.5a46c1.2 = call %Result.as.Try.impl.FromBreak.specific_fn.a2d681.2(%.024)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.19: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.64a: init %Result.d91 = splice_block %.6da {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.20: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.4: %empty_tuple.type = splice_block %empty_tuple.af4396.1 [concrete = %empty_tuple.af4396.1] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.21: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.9851: %empty_tuple.type = splice_block %.069 [concrete = %empty_tuple.af4396.1] {
// CHECK:STDOUT:       %.ac2852.1: ref %.417 = class_element_access %.91a, element1
// CHECK:STDOUT:       %.d94: ref %tuple.type.9fb = class_element_access %.ac2852.1, element0
// CHECK:STDOUT:       %tuple.elem0.bee: ref %empty_tuple.type = tuple_access %.d94, element0
// CHECK:STDOUT:       %empty_tuple.af4396.2: %empty_tuple.type = tuple_value () [concrete = %empty_tuple.af4396.1]
// CHECK:STDOUT:       %.069: %empty_tuple.type = converted %tuple.elem0.bee, %empty_tuple.af4396.2 [concrete = %empty_tuple.af4396.1]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.22: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.5: %empty_tuple.type = splice_block %empty_tuple.af4396.1 [concrete = %empty_tuple.af4396.1] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.23: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.039: init %Result.d91 = splice_block %Copy.WithSelf.Op.call {
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.24: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.6: %empty_tuple.type = splice_block %empty_tuple.af4396.1 [concrete = %empty_tuple.af4396.1] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.Branch: @Try.WithSelf.%Try.WithSelf.Branch.type (%Try.WithSelf.Branch.type.c90) = import_ref Core//prelude/try, Branch, loaded [symbolic = @Try.WithSelf.%Try.WithSelf.Branch (constants.%Try.WithSelf.Branch.3c1)]
// CHECK:STDOUT:   %Core.FromBreak: @Try.WithSelf.%Try.WithSelf.FromBreak.type (%Try.WithSelf.FromBreak.type.38f) = import_ref Core//prelude/try, FromBreak, loaded [symbolic = @Try.WithSelf.%Try.WithSelf.FromBreak (constants.%Try.WithSelf.FromBreak.b17)]
// CHECK:STDOUT:   %Core.import_ref.ee66: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.75f)]
// CHECK:STDOUT:   %Core.import_ref.bce: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None.type (%T.as_type.as.OptionalStorage.impl.None.type.68f) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None (constants.%T.as_type.as.OptionalStorage.impl.None.a87)]
// CHECK:STDOUT:   %Core.import_ref.16eb = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.1ea: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.579) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.6a5)]
// CHECK:STDOUT:   %Core.import_ref.90c: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get.type (%T.as_type.as.OptionalStorage.impl.Get.type.f57) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get (constants.%T.as_type.as.OptionalStorage.impl.Get.8f0)]
// CHECK:STDOUT:   %Core.import_ref.4d0: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Copy.type (%T.as_type.as.OptionalStorage.impl.Copy.type.9ea) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Copy (constants.%T.as_type.as.OptionalStorage.impl.Copy.b74)]
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.36f = impl_witness_table (%Core.import_ref.ee66, %Core.import_ref.bce, %Core.import_ref.16eb, %Core.import_ref.1ea, %Core.import_ref.90c, %Core.import_ref.4d0), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.d14d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.37b) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.ccd)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.d14d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.69b: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.032) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.9dc)]
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.69b), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.727 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.f64 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.3b0: @Optional.as.Try.impl.%Optional.as.Try.impl.Branch.type (%Optional.as.Try.impl.Branch.type.c1c) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.Try.impl.%Optional.as.Try.impl.Branch (constants.%Optional.as.Try.impl.Branch.2f1)]
// CHECK:STDOUT:   %Core.import_ref.eb8: @Optional.as.Try.impl.%Optional.as.Try.impl.FromBreak.type (%Optional.as.Try.impl.FromBreak.type.3b1) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.Try.impl.%Optional.as.Try.impl.FromBreak (constants.%Optional.as.Try.impl.FromBreak.21b)]
// CHECK:STDOUT:   %Try.impl_witness_table.57e = impl_witness_table (%Core.import_ref.727, %Core.import_ref.f64, %Core.import_ref.3b0, %Core.import_ref.eb8), @Optional.as.Try.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.ac4: @Core.IntLiteral.as.ImplicitAs.impl.b0c.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.bad) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.b0c.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.9c7)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.9a7 = impl_witness_table (%Core.import_ref.ac4), @Core.IntLiteral.as.ImplicitAs.impl.b0c [concrete]
// CHECK:STDOUT:   %Core.import_ref.602: @UInt.as.EqWith.impl.dc4.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.4f4) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.dc4.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.ea9)]
// CHECK:STDOUT:   %Core.import_ref.3bd = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.a6f = impl_witness_table (%Core.import_ref.602, %Core.import_ref.3bd), @UInt.as.EqWith.impl.dc4 [concrete]
// CHECK:STDOUT:   %Core.import_ref.0b3 = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.6e9 = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.425: @Result.as.Try.impl.%Result.as.Try.impl.Branch.type (%Result.as.Try.impl.Branch.type.9ef) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.as.Try.impl.%Result.as.Try.impl.Branch (constants.%Result.as.Try.impl.Branch.f4f)]
// CHECK:STDOUT:   %Core.import_ref.464: @Result.as.Try.impl.%Result.as.Try.impl.FromBreak.type (%Result.as.Try.impl.FromBreak.type.af2) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.as.Try.impl.%Result.as.Try.impl.FromBreak (constants.%Result.as.Try.impl.FromBreak.7cb)]
// CHECK:STDOUT:   %Try.impl_witness_table.b49 = impl_witness_table (%Core.import_ref.0b3, %Core.import_ref.6e9, %Core.import_ref.425, %Core.import_ref.464), @Result.as.Try.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @F(%T.loc4_16.2: type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %.loc6_4.18: <instruction> = compound_member_access_action %x.ref.loc6, constants.%assoc2 [template]
// CHECK:STDOUT:   %.loc6_4.19: type = type_of_inst %.loc6_4.18 [template = %.loc6_4.19 (constants.%.8cb5e6.1)]
// CHECK:STDOUT:   %.loc6_4.20: @F.%.loc6_4.19 (%.8cb5e6.1) = splice_inst %.loc6_4.18 [template = %.loc6_4.20 (constants.%.c234ea.1)]
// CHECK:STDOUT:   %.loc6_4.21: <instruction> = call_action (%.loc6_4.2), true [template]
// CHECK:STDOUT:   %.loc6_4.22: type = type_of_inst %.loc6_4.21 [template = %.loc6_4.22 (constants.%.57c)]
// CHECK:STDOUT:   %.loc6_4.23: @F.%.loc6_4.22 (%.57c) = splice_inst %.loc6_4.21 [template = %.loc6_4.23 (constants.%.e63)]
// CHECK:STDOUT:   %require_complete.loc6: <witness> = require_complete_type %.loc6_4.22 [template = %require_complete.loc6 (constants.%require_complete.a7a)]
// CHECK:STDOUT:   %.loc6_4.24: <instruction> = convert_to_category_action %.loc6_4.4, value_or_ref [template]
// CHECK:STDOUT:   %.loc6_4.25: @F.%.loc6_4.22 (%.57c) = splice_inst %.loc6_4.24 [template = %.loc6_4.25 (constants.%.0c5)]
// CHECK:STDOUT:   %.loc6_4.26: <instruction> = choice_alternative_test_action %.loc6_4.5, Break [template]
// CHECK:STDOUT:   %.loc6_4.27: bool = splice_inst %.loc6_4.26 [template = %.loc6_4.27 (constants.%.a30)]
// CHECK:STDOUT:   %.loc6_4.28: <instruction> = choice_payload_action %.loc6_4.5, Break [template]
// CHECK:STDOUT:   %.loc6_4.29: type = type_of_inst %.loc6_4.28 [template = %.loc6_4.29 (constants.%.cb5)]
// CHECK:STDOUT:   %.loc6_4.30: @F.%.loc6_4.29 (%.cb5) = splice_inst %.loc6_4.28 [template = %.loc6_4.30 (constants.%.770)]
// CHECK:STDOUT:   %.loc6_4.31: <instruction> = compound_member_access_action %T.loc4_16.1, constants.%assoc3 [template]
// CHECK:STDOUT:   %.loc6_4.32: type = type_of_inst %.loc6_4.31 [template = %.loc6_4.32 (constants.%.8cb5e6.2)]
// CHECK:STDOUT:   %.loc6_4.33: @F.%.loc6_4.32 (%.8cb5e6.2) = splice_inst %.loc6_4.31 [template = %.loc6_4.33 (constants.%.c234ea.2)]
// CHECK:STDOUT:   %.loc6_4.34: <instruction> = call_action (%.loc6_4.10, %.loc6_4.8), true [template]
// CHECK:STDOUT:   %.loc6_4.35: type = type_of_inst %.loc6_4.34 [template = %.loc6_4.35 (constants.%.f72)]
// CHECK:STDOUT:   %.loc6_4.36: @F.%.loc6_4.35 (%.f72) = splice_inst %.loc6_4.34 [template = %.loc6_4.36 (constants.%.0e4)]
// CHECK:STDOUT:   %.loc6_4.37: <instruction> = initialize_action %.loc6_4.12, %T.loc4_16.1, %return.param, none, false [template]
// CHECK:STDOUT:   %.loc6_4.38: @F.%T.loc4_16.1 (%T.67db0b.1) = splice_inst %.loc6_4.37 [template = %.loc6_4.38 (constants.%.05ff1c.1)]
// CHECK:STDOUT:   %.loc6_4.39: <instruction> = destroy_temporaries_action (%.loc6_4.37, %.loc6_4.34, %.loc6_4.31, %.loc6_4.28, %.loc6_4.26, %.loc6_4.24, %.loc6_4.21, %.loc6_4.18), invalid [template]
// CHECK:STDOUT:   %.loc6_4.40: %empty_tuple.type = splice_inst %.loc6_4.39 [template = %.loc6_4.40 (constants.%.f69)]
// CHECK:STDOUT:   %.loc6_4.41: <instruction> = choice_payload_action %.loc6_4.5, Continue [template]
// CHECK:STDOUT:   %.loc6_4.42: type = type_of_inst %.loc6_4.41 [template = %.loc6_4.42 (constants.%.537)]
// CHECK:STDOUT:   %.loc6_4.43: @F.%.loc6_4.42 (%.537) = splice_inst %.loc6_4.41 [template = %.loc6_4.43 (constants.%.196)]
// CHECK:STDOUT:   %.loc6_4.44: <instruction> = destroy_temporaries_action (%.loc6_4.41, %.loc6_4.26, %.loc6_4.24, %.loc6_4.21, %.loc6_4.18), invalid [template]
// CHECK:STDOUT:   %.loc6_4.45: %empty_tuple.type = splice_inst %.loc6_4.44 [template = %.loc6_4.45 (constants.%.9c8)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: @F.%T.loc4_16.1 (%T.67db0b.1)) -> out %return.param: @F.%T.loc4_16.1 (%T.67db0b.1) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %x.ref.loc6: @F.%T.loc4_16.1 (%T.67db0b.1) = name_ref x, %x
// CHECK:STDOUT:     %.loc6_4.1: type = type_of_inst %.loc6_4.18 [template = %.loc6_4.19 (constants.%.8cb5e6.1)]
// CHECK:STDOUT:     %.loc6_4.2: @F.%.loc6_4.19 (%.8cb5e6.1) = splice_inst %.loc6_4.18 [template = %.loc6_4.20 (constants.%.c234ea.1)]
// CHECK:STDOUT:     %.loc6_4.3: type = type_of_inst %.loc6_4.21 [template = %.loc6_4.22 (constants.%.57c)]
// CHECK:STDOUT:     %.loc6_4.4: @F.%.loc6_4.22 (%.57c) = splice_inst %.loc6_4.21 [template = %.loc6_4.23 (constants.%.e63)]
// CHECK:STDOUT:     %.loc6_4.5: @F.%.loc6_4.22 (%.57c) = splice_inst %.loc6_4.24 [template = %.loc6_4.25 (constants.%.0c5)]
// CHECK:STDOUT:     %.loc6_4.6: bool = splice_inst %.loc6_4.26 [template = %.loc6_4.27 (constants.%.a30)]
// CHECK:STDOUT:     if %.loc6_4.6 br !.loc6_4.1 else br !.loc6_4.2
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc6_4.1:
// CHECK:STDOUT:     %.loc6_4.7: type = type_of_inst %.loc6_4.28 [template = %.loc6_4.29 (constants.%.cb5)]
// CHECK:STDOUT:     %.loc6_4.8: @F.%.loc6_4.29 (%.cb5) = splice_inst %.loc6_4.28 [template = %.loc6_4.30 (constants.%.770)]
// CHECK:STDOUT:     %.loc6_4.9: type = type_of_inst %.loc6_4.31 [template = %.loc6_4.32 (constants.%.8cb5e6.2)]
// CHECK:STDOUT:     %.loc6_4.10: @F.%.loc6_4.32 (%.8cb5e6.2) = splice_inst %.loc6_4.31 [template = %.loc6_4.33 (constants.%.c234ea.2)]
// CHECK:STDOUT:     %.loc6_4.11: type = type_of_inst %.loc6_4.34 [template = %.loc6_4.35 (constants.%.f72)]
// CHECK:STDOUT:     %.loc6_4.12: @F.%.loc6_4.35 (%.f72) = splice_inst %.loc6_4.34 [template = %.loc6_4.36 (constants.%.0e4)]
// CHECK:STDOUT:     %.loc6_4.13: @F.%T.loc4_16.1 (%T.67db0b.1) = splice_inst %.loc6_4.37 [template = %.loc6_4.38 (constants.%.05ff1c.1)]
// CHECK:STDOUT:     %.loc6_4.14: %empty_tuple.type = splice_inst %.loc6_4.39 [template = %.loc6_4.40 (constants.%.f69)]
// CHECK:STDOUT:     return %.loc6_4.13 to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc6_4.2:
// CHECK:STDOUT:     %.loc6_4.15: type = type_of_inst %.loc6_4.41 [template = %.loc6_4.42 (constants.%.537)]
// CHECK:STDOUT:     %.loc6_4.16: @F.%.loc6_4.42 (%.537) = splice_inst %.loc6_4.41 [template = %.loc6_4.43 (constants.%.196)]
// CHECK:STDOUT:     %.loc6_4.17: %empty_tuple.type = splice_inst %.loc6_4.44 [template = %.loc6_4.45 (constants.%.9c8)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc6_4.1(%self.param: ref %tuple.type.294) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc6_4.2(%self.param: ref %.1ec) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc6_4.3(%self.param: ref %struct_type.discriminant.payload.d8d) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc6_4.4(%self.param: ref %ControlFlow.23b) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc6_4.5(%self.param: ref %.417) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc6_4.6(%self.param: ref %struct_type.discriminant.payload.019) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc6_4.7(%self.param: ref %ControlFlow.571) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%T.67db0b.1) {
// CHECK:STDOUT:   %T.patt.loc4_16.2 => constants.%T.patt.a4c109.1
// CHECK:STDOUT:   %T.loc4_16.1 => constants.%T.67db0b.1
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.51d1c4.1
// CHECK:STDOUT:   %x.param_patt.loc4_25.2 => constants.%x.param_patt.91d
// CHECK:STDOUT:   %x.patt.loc4_25.2 => constants.%x.patt.260
// CHECK:STDOUT:   %.loc4_33.1 => constants.%.184347.1
// CHECK:STDOUT:   %return.param_patt.loc4_33.2 => constants.%return.param_patt.41d2d9.1
// CHECK:STDOUT:   %return.patt.loc4_30.2 => constants.%return.patt.b39
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%Optional.23a) {
// CHECK:STDOUT:   %T.patt.loc4_16.2 => constants.%T.patt.a4c109.1
// CHECK:STDOUT:   %T.loc4_16.1 => constants.%Optional.23a
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.84d
// CHECK:STDOUT:   %x.param_patt.loc4_25.2 => constants.%x.param_patt.016
// CHECK:STDOUT:   %x.patt.loc4_25.2 => constants.%x.patt.b10
// CHECK:STDOUT:   %.loc4_33.1 => constants.%.726
// CHECK:STDOUT:   %return.param_patt.loc4_33.2 => constants.%return.param_patt.1a2
// CHECK:STDOUT:   %return.patt.loc4_30.2 => constants.%return.patt.942
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc4 => constants.%complete_type.2cf
// CHECK:STDOUT:   %.loc6_4.18 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc6_4.19 => <bound method>
// CHECK:STDOUT:   %.loc6_4.20 => <not constant>
// CHECK:STDOUT:   %.loc6_4.21 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc6_4.22 => constants.%ControlFlow.23b
// CHECK:STDOUT:   %.loc6_4.23 => <not constant>
// CHECK:STDOUT:   %require_complete.loc6 => constants.%complete_type.476
// CHECK:STDOUT:   %.loc6_4.24 => constants.%inst.temporary.426619.1
// CHECK:STDOUT:   %.loc6_4.25 => <not constant>
// CHECK:STDOUT:   %.loc6_4.26 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc6_4.27 => <not constant>
// CHECK:STDOUT:   %.loc6_4.28 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc6_4.29 => constants.%empty_tuple.type
// CHECK:STDOUT:   %.loc6_4.30 => constants.%empty_tuple.af4396.1
// CHECK:STDOUT:   %.loc6_4.31 => constants.%inst.splice_block.426619.5
// CHECK:STDOUT:   %.loc6_4.32 => constants.%.0ec
// CHECK:STDOUT:   %.loc6_4.33 => constants.%Optional.as.Try.impl.FromBreak.045
// CHECK:STDOUT:   %.loc6_4.34 => constants.%inst.splice_block.426619.6
// CHECK:STDOUT:   %.loc6_4.35 => constants.%Optional.23a
// CHECK:STDOUT:   %.loc6_4.36 => <not constant>
// CHECK:STDOUT:   %.loc6_4.37 => constants.%inst.splice_block.426619.7
// CHECK:STDOUT:   %.loc6_4.38 => <not constant>
// CHECK:STDOUT:   %.loc6_4.39 => constants.%inst.splice_block.426619.8
// CHECK:STDOUT:   %.loc6_4.40 => constants.%empty_tuple.af4396.1
// CHECK:STDOUT:   %.loc6_4.41 => constants.%inst.splice_block.426619.9
// CHECK:STDOUT:   %.loc6_4.42 => constants.%i32
// CHECK:STDOUT:   %.loc6_4.43 => <not constant>
// CHECK:STDOUT:   %.loc6_4.44 => constants.%inst.splice_block.426619.10
// CHECK:STDOUT:   %.loc6_4.45 => constants.%empty_tuple.af4396.1
// CHECK:STDOUT:   %.loc8_11.3 => constants.%inst.splice_block.426619.11
// CHECK:STDOUT:   %.loc8_11.4 => <not constant>
// CHECK:STDOUT:   %.loc8_11.5 => constants.%inst.splice_block.426619.12
// CHECK:STDOUT:   %.loc8_11.6 => constants.%empty_tuple.af4396.1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%Result.d91) {
// CHECK:STDOUT:   %T.patt.loc4_16.2 => constants.%T.patt.a4c109.1
// CHECK:STDOUT:   %T.loc4_16.1 => constants.%Result.d91
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.969
// CHECK:STDOUT:   %x.param_patt.loc4_25.2 => constants.%x.param_patt.8c6
// CHECK:STDOUT:   %x.patt.loc4_25.2 => constants.%x.patt.201
// CHECK:STDOUT:   %.loc4_33.1 => constants.%.111ac0.1
// CHECK:STDOUT:   %return.param_patt.loc4_33.2 => constants.%return.param_patt.da3
// CHECK:STDOUT:   %return.patt.loc4_30.2 => constants.%return.patt.53d
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc4 => constants.%complete_type.139
// CHECK:STDOUT:   %.loc6_4.18 => constants.%inst.splice_block.426619.13
// CHECK:STDOUT:   %.loc6_4.19 => <bound method>
// CHECK:STDOUT:   %.loc6_4.20 => <not constant>
// CHECK:STDOUT:   %.loc6_4.21 => constants.%inst.splice_block.426619.14
// CHECK:STDOUT:   %.loc6_4.22 => constants.%ControlFlow.571
// CHECK:STDOUT:   %.loc6_4.23 => <not constant>
// CHECK:STDOUT:   %require_complete.loc6 => constants.%complete_type.9ae
// CHECK:STDOUT:   %.loc6_4.24 => constants.%inst.temporary.426619.2
// CHECK:STDOUT:   %.loc6_4.25 => <not constant>
// CHECK:STDOUT:   %.loc6_4.26 => constants.%inst.splice_block.426619.15
// CHECK:STDOUT:   %.loc6_4.27 => <not constant>
// CHECK:STDOUT:   %.loc6_4.28 => constants.%inst.splice_block.426619.16
// CHECK:STDOUT:   %.loc6_4.29 => bool
// CHECK:STDOUT:   %.loc6_4.30 => <not constant>
// CHECK:STDOUT:   %.loc6_4.31 => constants.%inst.splice_block.426619.17
// CHECK:STDOUT:   %.loc6_4.32 => constants.%.00f
// CHECK:STDOUT:   %.loc6_4.33 => constants.%Result.as.Try.impl.FromBreak.d7a
// CHECK:STDOUT:   %.loc6_4.34 => constants.%inst.splice_block.426619.18
// CHECK:STDOUT:   %.loc6_4.35 => constants.%Result.d91
// CHECK:STDOUT:   %.loc6_4.36 => <not constant>
// CHECK:STDOUT:   %.loc6_4.37 => constants.%inst.splice_block.426619.19
// CHECK:STDOUT:   %.loc6_4.38 => <not constant>
// CHECK:STDOUT:   %.loc6_4.39 => constants.%inst.splice_block.426619.20
// CHECK:STDOUT:   %.loc6_4.40 => constants.%empty_tuple.af4396.1
// CHECK:STDOUT:   %.loc6_4.41 => constants.%inst.splice_block.426619.21
// CHECK:STDOUT:   %.loc6_4.42 => constants.%empty_tuple.type
// CHECK:STDOUT:   %.loc6_4.43 => constants.%empty_tuple.af4396.1
// CHECK:STDOUT:   %.loc6_4.44 => constants.%inst.splice_block.426619.22
// CHECK:STDOUT:   %.loc6_4.45 => constants.%empty_tuple.af4396.1
// CHECK:STDOUT:   %.loc8_11.3 => constants.%inst.splice_block.426619.23
// CHECK:STDOUT:   %.loc8_11.4 => <not constant>
// CHECK:STDOUT:   %.loc8_11.5 => constants.%inst.splice_block.426619.24
// CHECK:STDOUT:   %.loc8_11.6 => constants.%empty_tuple.af4396.1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- operand_with_destructor.carbon = $operand_with_destructor
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Outcome: type = class_type @Outcome [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.310: <witness> = impl_witness @Outcome.as.DestroyImpl.impl.%DestroyImpl.impl_witness_table [concrete]
// CHECK:STDOUT:   %struct_type.value.7e4: type = struct_type {.value: %i32} [concrete]
// CHECK:STDOUT:   %complete_type.238: <witness> = complete_type_witness %struct_type.value.7e4 [concrete]
// CHECK:STDOUT:   %Try.type: type = facet_type <@Try> [concrete]
// CHECK:STDOUT:   %Self.6bf: %Try.type = symbolic_binding Self, 0 [symbolic]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.c90: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Self.6bf) [symbolic]
// CHECK:STDOUT:   %Try.WithSelf.Branch.3c1: %Try.WithSelf.Branch.type.c90 = struct_value () [symbolic]
// CHECK:STDOUT:   %int_1.5b8115.1: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8115.1) [concrete]
// CHECK:STDOUT:   %u1.builtin: type = int_type unsigned, %int_1.5b8115.1 [concrete]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %Try.assoc_type: type = assoc_entity_type @Try [concrete]
// CHECK:STDOUT:   %Try.impl_witness.efb: <witness> = impl_witness @Outcome.as.Try.impl.%Try.impl_witness_table [concrete]
// CHECK:STDOUT:   %ControlFlow.dfc: type = class_type @ControlFlow, @ControlFlow(%i32, %i32) [concrete]
// CHECK:STDOUT:   %Outcome.as.Try.impl.Branch.type: type = fn_type @Outcome.as.Try.impl.Branch [concrete]
// CHECK:STDOUT:   %Outcome.as.Try.impl.Branch: %Outcome.as.Try.impl.Branch.type = struct_value () [concrete]
// CHECK:STDOUT:   %Try.facet.596: %Try.type = facet_value %Outcome, (%Try.impl_witness.efb) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.411: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet.596) [concrete]
// CHECK:STDOUT:   %x.param_patt.051: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.0f7: %pattern_type.d94 = wrapper_binding_pattern x, %x.param_patt.051 [concrete]
// CHECK:STDOUT:   %Check.type: type = fn_type @Check [concrete]
// CHECK:STDOUT:   %Check: %Check.type = struct_value () [concrete]
// CHECK:STDOUT:   %Error: type = class_type @Error [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.698: <witness> = impl_witness @Error.as.DestroyImpl.impl.%DestroyImpl.impl_witness_table [concrete]
// CHECK:STDOUT:   %struct_type.code: type = struct_type {.code: %i32} [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.714: type = facet_type <@ImplicitAs, @ImplicitAs(%Error)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.962: <witness> = impl_witness @i32.as.ImplicitAs.impl.%ImplicitAs.impl_witness_table [concrete]
// CHECK:STDOUT:   %i32.as.ImplicitAs.impl.Convert.type: type = fn_type @i32.as.ImplicitAs.impl.Convert [concrete]
// CHECK:STDOUT:   %i32.as.ImplicitAs.impl.Convert: %i32.as.ImplicitAs.impl.Convert.type = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.27a: %ImplicitAs.type.714 = facet_value %i32, (%ImplicitAs.impl_witness.962) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.950: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%Error, %ImplicitAs.facet.27a) [concrete]
// CHECK:STDOUT:   %Report: type = class_type @Report [concrete]
// CHECK:STDOUT:   %Try.impl_witness.c05: <witness> = impl_witness @Report.as.Try.impl.%Try.impl_witness_table [concrete]
// CHECK:STDOUT:   %Report.as.Try.impl.FromBreak.type: type = fn_type @Report.as.Try.impl.FromBreak [concrete]
// CHECK:STDOUT:   %Report.as.Try.impl.FromBreak: %Report.as.Try.impl.FromBreak.type = struct_value () [concrete]
// CHECK:STDOUT:   %Try.facet.4c4: %Try.type = facet_value %Report, (%Try.impl_witness.c05) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type.7f9: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Try.facet.4c4) [concrete]
// CHECK:STDOUT:   %T.patt.a4c109.1: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.67db0b.1: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.51d1c4.3: type = pattern_type %T.67db0b.1 [template]
// CHECK:STDOUT:   %x.param_patt.91d: %pattern_type.51d1c4.3 = value_param_pattern [template]
// CHECK:STDOUT:   %x.patt.260: %pattern_type.51d1c4.3 = wrapper_binding_pattern x, %x.param_patt.91d [template]
// CHECK:STDOUT:   %.fe1: type = type_of_inst @F.%.loc33_27.4 [template]
// CHECK:STDOUT:   %.b58: %.fe1 = splice_inst @F.%.loc33_27.4 [template]
// CHECK:STDOUT:   %require_complete.ee4: <witness> = require_complete_type %.fe1 [template]
// CHECK:STDOUT:   %.1a4: %.fe1 = splice_inst @F.%.loc33_27.7 [template]
// CHECK:STDOUT:   %assoc2: %Try.assoc_type = assoc_entity element2, imports.%Core.Branch [concrete]
// CHECK:STDOUT:   %.8cb: type = type_of_inst @F.%.loc33_28.16 [template]
// CHECK:STDOUT:   %.c23: %.8cb = splice_inst @F.%.loc33_28.16 [template]
// CHECK:STDOUT:   %.57c: type = type_of_inst @F.%.loc33_28.19 [template]
// CHECK:STDOUT:   %.e63: %.57c = splice_inst @F.%.loc33_28.19 [template]
// CHECK:STDOUT:   %require_complete.a7a: <witness> = require_complete_type %.57c [template]
// CHECK:STDOUT:   %.0c5: %.57c = splice_inst @F.%.loc33_28.22 [template]
// CHECK:STDOUT:   %.a30: bool = splice_inst @F.%.loc33_28.24 [template]
// CHECK:STDOUT:   %.cb5: type = type_of_inst @F.%.loc33_28.26 [template]
// CHECK:STDOUT:   %.770: %.cb5 = splice_inst @F.%.loc33_28.26 [template]
// CHECK:STDOUT:   %.e75: type = fn_type_with_self_type %Try.WithSelf.FromBreak.type.7f9, %Try.facet.4c4 [concrete]
// CHECK:STDOUT:   %.753: type = type_of_inst @F.%.loc33_28.29 [template]
// CHECK:STDOUT:   %.9ce: %.753 = splice_inst @F.%.loc33_28.29 [template]
// CHECK:STDOUT:   %.a99: %Report = splice_inst @F.%.loc33_28.32 [template]
// CHECK:STDOUT:   %.11d: %empty_tuple.type = splice_inst @F.%.loc33_28.34 [template]
// CHECK:STDOUT:   %.537: type = type_of_inst @F.%.loc33_28.36 [template]
// CHECK:STDOUT:   %.196: %.537 = splice_inst @F.%.loc33_28.36 [template]
// CHECK:STDOUT:   %struct_type.value.0ee: type = struct_type {.value: %.537} [template]
// CHECK:STDOUT:   %struct: %struct_type.value.0ee = struct_value (%.196) [template]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.da6: ref <instruction> = splice_block %.208 {
// CHECK:STDOUT:       %.208: ref %i32 = class_element_access @F.%return.param, element0
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.ec9: %i32 = splice_inst @F.%.loc33_29.5 [template]
// CHECK:STDOUT:   %Report.val: %Report = struct_value (%.ec9) [template]
// CHECK:STDOUT:   %.601: %empty_tuple.type = splice_inst @F.%.loc33_29.7 [template]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.f35: init %Outcome = splice_block %Check.call {
// CHECK:STDOUT:       %.04c: %i32 = specific_inst @F.%x.ref, @F(%i32)
// CHECK:STDOUT:       %.c34: ref %Outcome = temporary_storage
// CHECK:STDOUT:       %Check.call: init %Outcome to %.c34 = call %Check(%.04c)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.temporary.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.927: ref %Outcome = temporary %.c34, %.f35
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.2a3: type = fn_type_with_self_type %Try.WithSelf.Branch.type.411, %Try.facet.596 [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.5be: <bound method> = splice_block %bound_method.962 {
// CHECK:STDOUT:       %impl.elem2: %.2a3 = impl_witness_access %Try.impl_witness.efb, element2 [concrete = %Outcome.as.Try.impl.Branch]
// CHECK:STDOUT:       %bound_method.962: <bound method> = bound_method %.927, %impl.elem2
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %.fbf: type = custom_layout_type {size=4, align=4, .Continue@0: %tuple.type.294, .Break@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.e33: type = struct_type {.discriminant: %u1, .payload: %.fbf} [concrete]
// CHECK:STDOUT:   %complete_type.5b1: <witness> = complete_type_witness %struct_type.discriminant.payload.e33 [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.82c: init %ControlFlow.dfc = splice_block %Outcome.as.Try.impl.Branch.call {
// CHECK:STDOUT:       %.f24: ref %ControlFlow.dfc = temporary_storage
// CHECK:STDOUT:       %.131: %Outcome = acquire_value %.927
// CHECK:STDOUT:       %Outcome.as.Try.impl.Branch.call: init %ControlFlow.dfc to %.f24 = call %.5be(%.131)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.temporary.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.115: ref %ControlFlow.dfc = temporary %.f24, %.82c
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ImplicitAs.type.aa2: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.bad: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.b0c(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.9c7: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.bad = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.291: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.9a7, @Core.IntLiteral.as.ImplicitAs.impl.b0c(%int_1.5b8115.1) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.178: %ImplicitAs.type.aa2 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.291) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.6ab: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.178) [concrete]
// CHECK:STDOUT:   %.8e1: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.6ab, %ImplicitAs.facet.178 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.d88: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.b0c(%int_1.5b8115.1) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.761: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.d88 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_1.5b8115.1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.761 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.761, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_1.5b8115.1) [concrete]
// CHECK:STDOUT:   %bound_method.564: <bound method> = bound_method %int_1.5b8115.1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %EqWith.type.ddb: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.4f4: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.dc4(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.ea9: %UInt.as.EqWith.impl.Equal.type.4f4 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.077: <witness> = impl_witness imports.%EqWith.impl_witness_table.a6f, @UInt.as.EqWith.impl.dc4(%int_1.5b8115.1, %int_1.5b8115.1) [concrete]
// CHECK:STDOUT:   %EqWith.facet.152: %EqWith.type.ddb = facet_value %u1, (%EqWith.impl_witness.077) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.d99: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.152) [concrete]
// CHECK:STDOUT:   %.de2: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.d99, %EqWith.facet.152 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.ac7: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.dc4(%int_1.5b8115.1, %int_1.5b8115.1) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.c2c: %UInt.as.EqWith.impl.Equal.type.ac7 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.c2c [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.1d6: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.c2c, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8115.1, %int_1.5b8115.1) [concrete]
// CHECK:STDOUT:   %bound_method.1d9: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.1d6 [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.5: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.41f: bool = splice_block %.3a4 {
// CHECK:STDOUT:       %int_1.5b8115.2: Core.IntLiteral = int_value 1 [concrete = %int_1.5b8115.1]
// CHECK:STDOUT:       %impl.elem0.93a: %.8e1 = impl_witness_access %ImplicitAs.impl_witness.291, element0 [concrete = %Core.IntLiteral.as.ImplicitAs.impl.Convert.761]
// CHECK:STDOUT:       %bound_method.6ab: <bound method> = bound_method %int_1.5b8115.2, %impl.elem0.93a [concrete = %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:       %specific_fn.0b0: <specific function> = specific_function %impl.elem0.93a, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_1.5b8115.1) [concrete = %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:       %bound_method.71d: <bound method> = bound_method %int_1.5b8115.2, %specific_fn.0b0 [concrete = %bound_method.564]
// CHECK:STDOUT:       %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u1 = call %bound_method.71d(%int_1.5b8115.2) [concrete = %int_1.5c2]
// CHECK:STDOUT:       %.28e: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = %int_1.5c2]
// CHECK:STDOUT:       %.611: %u1 = converted %int_1.5b8115.2, %.28e [concrete = %int_1.5c2]
// CHECK:STDOUT:       %.228: ref %u1 = class_element_access %.115, element0
// CHECK:STDOUT:       %impl.elem0.84a: %.de2 = impl_witness_access %EqWith.impl_witness.077, element0 [concrete = %UInt.as.EqWith.impl.Equal.c2c]
// CHECK:STDOUT:       %bound_method.3db: <bound method> = bound_method %.611, %impl.elem0.84a [concrete = %UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:       %specific_fn.db4: <specific function> = specific_function %impl.elem0.84a, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8115.1, %int_1.5b8115.1) [concrete = %UInt.as.EqWith.impl.Equal.specific_fn.1d6]
// CHECK:STDOUT:       %bound_method.655: <bound method> = bound_method %.611, %specific_fn.db4 [concrete = %bound_method.1d9]
// CHECK:STDOUT:       %.ef2: %u1 = acquire_value %.228
// CHECK:STDOUT:       %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.655(%.611, %.ef2)
// CHECK:STDOUT:       %.a4c: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:       %.3a4: bool = converted %UInt.as.EqWith.impl.Equal.call, %.a4c
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.6: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.93c: %i32 = splice_block %.21b {
// CHECK:STDOUT:       %.5d45a2.2: ref %.fbf = class_element_access %.115, element1
// CHECK:STDOUT:       %.d00: ref %tuple.type.294 = class_element_access %.5d45a2.2, element1
// CHECK:STDOUT:       %tuple.elem0.986: ref %i32 = tuple_access %.d00, element0
// CHECK:STDOUT:       %.21b: %i32 = acquire_value %tuple.elem0.986
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.0b8: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.950, %ImplicitAs.facet.27a [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.7: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.792: init %Report = splice_block %Report.as.Try.impl.FromBreak.call {
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %impl.elem0.52d: %.0b8 = impl_witness_access %ImplicitAs.impl_witness.962, element0 [concrete = %i32.as.ImplicitAs.impl.Convert]
// CHECK:STDOUT:       %bound_method.363: <bound method> = bound_method %.93c, %impl.elem0.52d
// CHECK:STDOUT:       %.fe2: ref %Error = temporary_storage
// CHECK:STDOUT:       %i32.as.ImplicitAs.impl.Convert.call: init %Error to %.fe2 = call %bound_method.363(%.93c)
// CHECK:STDOUT:       %.c0d: init %Error = converted %.93c, %i32.as.ImplicitAs.impl.Convert.call
// CHECK:STDOUT:       %.b84: ref %Error = temporary %.fe2, %.c0d
// CHECK:STDOUT:       %.b95: %Error = acquire_value %.b84
// CHECK:STDOUT:       %Report.as.Try.impl.FromBreak.call: init %Report to %.0cb = call %Report.as.Try.impl.FromBreak(%.b95)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.8: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.c7a: init %Report = splice_block %.792 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.6: type = fn_type @SubobjectDestroy.WithSelf.Op.loc33_28.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.6: %SubobjectDestroy.WithSelf.Op.type.6870fd.6 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.6: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.6), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.f219dd.1: %Destroy.type = facet_value %Error, (%DestroyImpl.impl_witness.698, %custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.13: type = fn_type @SubobjectDestroy.WithSelf.Op.loc33_27 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.13: %SubobjectDestroy.WithSelf.Op.type.6870fd.13 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.13: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.13), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.efbbd5.1: %Destroy.type = facet_value %Outcome, (%DestroyImpl.impl_witness.310, %custom_witness.b80ef6.13) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.9: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.c53: init %empty_tuple.type = splice_block %SelfDestruct.call.dd5b20.2 {
// CHECK:STDOUT:       %Destroy.facet.f219dd.2: %Destroy.type = facet_value %Error, (%DestroyImpl.impl_witness.698, %custom_witness.b80ef6.6) [concrete = %Destroy.facet.f219dd.1]
// CHECK:STDOUT:       %.3ed3e6.1: %Destroy.type = converted %Error, %Destroy.facet.f219dd.2 [concrete = %Destroy.facet.f219dd.1]
// CHECK:STDOUT:       %Destroy.facet.f219dd.3: %Destroy.type = facet_value %Error, (%DestroyImpl.impl_witness.698, %custom_witness.b80ef6.6) [concrete = %Destroy.facet.f219dd.1]
// CHECK:STDOUT:       %.3ed3e6.2: %Destroy.type = converted %Error, %Destroy.facet.f219dd.3 [concrete = %Destroy.facet.f219dd.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call.b29: init %empty_tuple.type = call %SelfDestruct.specific_fn.f6a4d8.2(%.b84)
// CHECK:STDOUT:       %Destroy.facet.efbbd5.4: %Destroy.type = facet_value %Outcome, (%DestroyImpl.impl_witness.310, %custom_witness.b80ef6.13) [concrete = %Destroy.facet.efbbd5.1]
// CHECK:STDOUT:       %.3de94c.3: %Destroy.type = converted %Outcome, %Destroy.facet.efbbd5.4 [concrete = %Destroy.facet.efbbd5.1]
// CHECK:STDOUT:       %Destroy.facet.efbbd5.5: %Destroy.type = facet_value %Outcome, (%DestroyImpl.impl_witness.310, %custom_witness.b80ef6.13) [concrete = %Destroy.facet.efbbd5.1]
// CHECK:STDOUT:       %.3de94c.4: %Destroy.type = converted %Outcome, %Destroy.facet.efbbd5.5 [concrete = %Destroy.facet.efbbd5.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call.dd5b20.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.59b615.3(%.927)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.10: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.b21: %i32 = splice_block %.86b {
// CHECK:STDOUT:       %.5d45a2.1: ref %.fbf = class_element_access %.115, element1
// CHECK:STDOUT:       %.a60: ref %tuple.type.294 = class_element_access %.5d45a2.1, element0
// CHECK:STDOUT:       %tuple.elem0.72b: ref %i32 = tuple_access %.a60, element0
// CHECK:STDOUT:       %.86b: %i32 = acquire_value %tuple.elem0.72b
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.032: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.9dc: %Int.as.Copy.impl.Op.type.032 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.a09: <witness> = impl_witness imports.%Copy.impl_witness_table.d7c, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.b1b: %Copy.type = facet_value %i32, (%Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.c66: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.b1b) [concrete]
// CHECK:STDOUT:   %.0fb: type = fn_type_with_self_type %Copy.WithSelf.Op.type.c66, %Copy.facet.b1b [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.1ce: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.ec0: %Int.as.Copy.impl.Op.type.1ce = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.ec0, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.11: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.c84: init %i32 = splice_block %.653 {
// CHECK:STDOUT:       %impl.elem0.6a3: %.0fb = impl_witness_access %Copy.impl_witness.a09, element0 [concrete = %Int.as.Copy.impl.Op.ec0]
// CHECK:STDOUT:       %bound_method.40f: <bound method> = bound_method %.b21, %impl.elem0.6a3
// CHECK:STDOUT:       %specific_fn.21e: <specific function> = specific_function %impl.elem0.6a3, @Int.as.Copy.impl.Op(%int_32) [concrete = %Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:       %bound_method.701: <bound method> = bound_method %.b21, %specific_fn.21e
// CHECK:STDOUT:       %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.701(%.b21)
// CHECK:STDOUT:       %.208: ref %i32 = class_element_access @F.%return.param, element0
// CHECK:STDOUT:       %.653: init %i32 to %.208 = in_place_init %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.12: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.9e2: init %empty_tuple.type = splice_block %SelfDestruct.call.dd5b20.1 {
// CHECK:STDOUT:       %Destroy.facet.efbbd5.2: %Destroy.type = facet_value %Outcome, (%DestroyImpl.impl_witness.310, %custom_witness.b80ef6.13) [concrete = %Destroy.facet.efbbd5.1]
// CHECK:STDOUT:       %.3de94c.1: %Destroy.type = converted %Outcome, %Destroy.facet.efbbd5.2 [concrete = %Destroy.facet.efbbd5.1]
// CHECK:STDOUT:       %Destroy.facet.efbbd5.3: %Destroy.type = facet_value %Outcome, (%DestroyImpl.impl_witness.310, %custom_witness.b80ef6.13) [concrete = %Destroy.facet.efbbd5.1]
// CHECK:STDOUT:       %.3de94c.2: %Destroy.type = converted %Outcome, %Destroy.facet.efbbd5.3 [concrete = %Destroy.facet.efbbd5.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call.dd5b20.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.59b615.2(%.927)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.Branch: @Try.WithSelf.%Try.WithSelf.Branch.type (%Try.WithSelf.Branch.type.c90) = import_ref Core//prelude/try, Branch, loaded [symbolic = @Try.WithSelf.%Try.WithSelf.Branch (constants.%Try.WithSelf.Branch.3c1)]
// CHECK:STDOUT:   %Core.import_ref.ac4: @Core.IntLiteral.as.ImplicitAs.impl.b0c.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.bad) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.b0c.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.9c7)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.9a7 = impl_witness_table (%Core.import_ref.ac4), @Core.IntLiteral.as.ImplicitAs.impl.b0c [concrete]
// CHECK:STDOUT:   %Core.import_ref.602: @UInt.as.EqWith.impl.dc4.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.4f4) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.dc4.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.ea9)]
// CHECK:STDOUT:   %Core.import_ref.3bd = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.a6f = impl_witness_table (%Core.import_ref.602, %Core.import_ref.3bd), @UInt.as.EqWith.impl.dc4 [concrete]
// CHECK:STDOUT:   %Core.import_ref.69b: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.032) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.9dc)]
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.69b), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @F(%T.loc31_16.2: type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %.loc33_27.4: <instruction> = call_action (%Check.ref, %x.ref), false [template]
// CHECK:STDOUT:   %.loc33_27.5: type = type_of_inst %.loc33_27.4 [template = %.loc33_27.5 (constants.%.fe1)]
// CHECK:STDOUT:   %.loc33_27.6: @F.%.loc33_27.5 (%.fe1) = splice_inst %.loc33_27.4 [template = %.loc33_27.6 (constants.%.b58)]
// CHECK:STDOUT:   %require_complete.loc33_27: <witness> = require_complete_type %.loc33_27.5 [template = %require_complete.loc33_27 (constants.%require_complete.ee4)]
// CHECK:STDOUT:   %.loc33_27.7: <instruction> = convert_to_category_action %.loc33_27.2, value_or_ref [template]
// CHECK:STDOUT:   %.loc33_27.8: @F.%.loc33_27.5 (%.fe1) = splice_inst %.loc33_27.7 [template = %.loc33_27.8 (constants.%.1a4)]
// CHECK:STDOUT:   %.loc33_28.16: <instruction> = compound_member_access_action %.loc33_27.3, constants.%assoc2 [template]
// CHECK:STDOUT:   %.loc33_28.17: type = type_of_inst %.loc33_28.16 [template = %.loc33_28.17 (constants.%.8cb)]
// CHECK:STDOUT:   %.loc33_28.18: @F.%.loc33_28.17 (%.8cb) = splice_inst %.loc33_28.16 [template = %.loc33_28.18 (constants.%.c23)]
// CHECK:STDOUT:   %.loc33_28.19: <instruction> = call_action (%.loc33_28.2), true [template]
// CHECK:STDOUT:   %.loc33_28.20: type = type_of_inst %.loc33_28.19 [template = %.loc33_28.20 (constants.%.57c)]
// CHECK:STDOUT:   %.loc33_28.21: @F.%.loc33_28.20 (%.57c) = splice_inst %.loc33_28.19 [template = %.loc33_28.21 (constants.%.e63)]
// CHECK:STDOUT:   %require_complete.loc33_28: <witness> = require_complete_type %.loc33_28.20 [template = %require_complete.loc33_28 (constants.%require_complete.a7a)]
// CHECK:STDOUT:   %.loc33_28.22: <instruction> = convert_to_category_action %.loc33_28.4, value_or_ref [template]
// CHECK:STDOUT:   %.loc33_28.23: @F.%.loc33_28.20 (%.57c) = splice_inst %.loc33_28.22 [template = %.loc33_28.23 (constants.%.0c5)]
// CHECK:STDOUT:   %.loc33_28.24: <instruction> = choice_alternative_test_action %.loc33_28.5, Break [template]
// CHECK:STDOUT:   %.loc33_28.25: bool = splice_inst %.loc33_28.24 [template = %.loc33_28.25 (constants.%.a30)]
// CHECK:STDOUT:   %.loc33_28.26: <instruction> = choice_payload_action %.loc33_28.5, Break [template]
// CHECK:STDOUT:   %.loc33_28.27: type = type_of_inst %.loc33_28.26 [template = %.loc33_28.27 (constants.%.cb5)]
// CHECK:STDOUT:   %.loc33_28.28: @F.%.loc33_28.27 (%.cb5) = splice_inst %.loc33_28.26 [template = %.loc33_28.28 (constants.%.770)]
// CHECK:STDOUT:   %.loc33_28.29: <instruction> = call_action (%impl.elem3, %.loc33_28.8), true [template]
// CHECK:STDOUT:   %.loc33_28.30: type = type_of_inst %.loc33_28.29 [template = %.loc33_28.30 (constants.%.753)]
// CHECK:STDOUT:   %.loc33_28.31: @F.%.loc33_28.30 (%.753) = splice_inst %.loc33_28.29 [template = %.loc33_28.31 (constants.%.9ce)]
// CHECK:STDOUT:   %.loc33_28.32: <instruction> = initialize_action %.loc33_28.11, constants.%Report, %return.param, none, false [template]
// CHECK:STDOUT:   %.loc33_28.33: %Report = splice_inst %.loc33_28.32 [template = %.loc33_28.33 (constants.%.a99)]
// CHECK:STDOUT:   %.loc33_28.34: <instruction> = destroy_temporaries_action (%.loc33_28.32, %.loc33_28.29, %.loc33_28.26, %.loc33_28.24, %.loc33_28.22, %.loc33_28.19, %.loc33_28.16, %.loc33_27.7, %.loc33_27.4), invalid [template]
// CHECK:STDOUT:   %.loc33_28.35: %empty_tuple.type = splice_inst %.loc33_28.34 [template = %.loc33_28.35 (constants.%.11d)]
// CHECK:STDOUT:   %.loc33_28.36: <instruction> = choice_payload_action %.loc33_28.5, Continue [template]
// CHECK:STDOUT:   %.loc33_28.37: type = type_of_inst %.loc33_28.36 [template = %.loc33_28.37 (constants.%.537)]
// CHECK:STDOUT:   %.loc33_28.38: @F.%.loc33_28.37 (%.537) = splice_inst %.loc33_28.36 [template = %.loc33_28.38 (constants.%.196)]
// CHECK:STDOUT:   %struct_type.value: type = struct_type {.value: @F.%.loc33_28.37 (%.537)} [template = %struct_type.value (constants.%struct_type.value.0ee)]
// CHECK:STDOUT:   %struct: @F.%struct_type.value (%struct_type.value.0ee) = struct_value (%.loc33_28.38) [template = %struct (constants.%struct)]
// CHECK:STDOUT:   %.loc33_29.5: <instruction> = initialize_action %.loc33_28.15, constants.%i32, <unexpected>.inst{{[0-9A-F]+}}.loc33_29, constants.%inst.splice_block.426619.1, true [template]
// CHECK:STDOUT:   %.loc33_29.6: %i32 = splice_inst %.loc33_29.5 [template = %.loc33_29.6 (constants.%.ec9)]
// CHECK:STDOUT:   %Report.val: %Report = struct_value (%.loc33_29.6) [template = %Report.val (constants.%Report.val)]
// CHECK:STDOUT:   %.loc33_29.7: <instruction> = destroy_temporaries_action (%.loc33_29.5, %.loc33_28.36, %.loc33_28.24, %.loc33_28.22, %.loc33_28.19, %.loc33_28.16, %.loc33_27.7, %.loc33_27.4), invalid [template]
// CHECK:STDOUT:   %.loc33_29.8: %empty_tuple.type = splice_inst %.loc33_29.7 [template = %.loc33_29.8 (constants.%.601)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: @F.%T.loc31_16.1 (%T.67db0b.1)) -> out %return.param: %Report {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %Check.ref: %Check.type = name_ref Check, file.%Check.decl [concrete = constants.%Check]
// CHECK:STDOUT:     %x.ref: @F.%T.loc31_16.1 (%T.67db0b.1) = name_ref x, %x
// CHECK:STDOUT:     %.loc33_27.1: type = type_of_inst %.loc33_27.4 [template = %.loc33_27.5 (constants.%.fe1)]
// CHECK:STDOUT:     %.loc33_27.2: @F.%.loc33_27.5 (%.fe1) = splice_inst %.loc33_27.4 [template = %.loc33_27.6 (constants.%.b58)]
// CHECK:STDOUT:     %.loc33_27.3: @F.%.loc33_27.5 (%.fe1) = splice_inst %.loc33_27.7 [template = %.loc33_27.8 (constants.%.1a4)]
// CHECK:STDOUT:     %.loc33_28.1: type = type_of_inst %.loc33_28.16 [template = %.loc33_28.17 (constants.%.8cb)]
// CHECK:STDOUT:     %.loc33_28.2: @F.%.loc33_28.17 (%.8cb) = splice_inst %.loc33_28.16 [template = %.loc33_28.18 (constants.%.c23)]
// CHECK:STDOUT:     %.loc33_28.3: type = type_of_inst %.loc33_28.19 [template = %.loc33_28.20 (constants.%.57c)]
// CHECK:STDOUT:     %.loc33_28.4: @F.%.loc33_28.20 (%.57c) = splice_inst %.loc33_28.19 [template = %.loc33_28.21 (constants.%.e63)]
// CHECK:STDOUT:     %.loc33_28.5: @F.%.loc33_28.20 (%.57c) = splice_inst %.loc33_28.22 [template = %.loc33_28.23 (constants.%.0c5)]
// CHECK:STDOUT:     %.loc33_28.6: bool = splice_inst %.loc33_28.24 [template = %.loc33_28.25 (constants.%.a30)]
// CHECK:STDOUT:     if %.loc33_28.6 br !.loc33_28.1 else br !.loc33_28.2
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc33_28.1:
// CHECK:STDOUT:     %.loc33_28.7: type = type_of_inst %.loc33_28.26 [template = %.loc33_28.27 (constants.%.cb5)]
// CHECK:STDOUT:     %.loc33_28.8: @F.%.loc33_28.27 (%.cb5) = splice_inst %.loc33_28.26 [template = %.loc33_28.28 (constants.%.770)]
// CHECK:STDOUT:     %Try.facet: %Try.type = facet_value constants.%Report, (constants.%Try.impl_witness.c05) [concrete = constants.%Try.facet.4c4]
// CHECK:STDOUT:     %.loc33_28.9: %Try.type = converted constants.%Report, %Try.facet [concrete = constants.%Try.facet.4c4]
// CHECK:STDOUT:     %impl.elem3: %.e75 = impl_witness_access constants.%Try.impl_witness.c05, element3 [concrete = constants.%Report.as.Try.impl.FromBreak]
// CHECK:STDOUT:     %.loc33_28.10: type = type_of_inst %.loc33_28.29 [template = %.loc33_28.30 (constants.%.753)]
// CHECK:STDOUT:     %.loc33_28.11: @F.%.loc33_28.30 (%.753) = splice_inst %.loc33_28.29 [template = %.loc33_28.31 (constants.%.9ce)]
// CHECK:STDOUT:     %.loc33_28.12: %Report = splice_inst %.loc33_28.32 [template = %.loc33_28.33 (constants.%.a99)]
// CHECK:STDOUT:     %.loc33_28.13: %empty_tuple.type = splice_inst %.loc33_28.34 [template = %.loc33_28.35 (constants.%.11d)]
// CHECK:STDOUT:     return %.loc33_28.12 to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc33_28.2:
// CHECK:STDOUT:     %.loc33_28.14: type = type_of_inst %.loc33_28.36 [template = %.loc33_28.37 (constants.%.537)]
// CHECK:STDOUT:     %.loc33_28.15: @F.%.loc33_28.37 (%.537) = splice_inst %.loc33_28.36 [template = %.loc33_28.38 (constants.%.196)]
// CHECK:STDOUT:     %.loc33_29.1: @F.%struct_type.value (%struct_type.value.0ee) = struct_literal (%.loc33_28.15) [template = %struct (constants.%struct)]
// CHECK:STDOUT:     %.loc33_29.2: %i32 = splice_inst %.loc33_29.5 [template = %.loc33_29.6 (constants.%.ec9)]
// CHECK:STDOUT:     %.loc33_29.3: init %Report to %return.param = class_init (%.loc33_29.2) [template = %Report.val (constants.%Report.val)]
// CHECK:STDOUT:     %.loc33_30: init %Report = converted %.loc33_29.1, %.loc33_29.3 [template = %Report.val (constants.%Report.val)]
// CHECK:STDOUT:     %.loc33_29.4: %empty_tuple.type = splice_inst %.loc33_29.7 [template = %.loc33_29.8 (constants.%.601)]
// CHECK:STDOUT:     return %.loc33_30 to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc33_28.1(%self.param: ref %struct_type.code) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc33_28.2(%self.param: ref %Error) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc33_28.3(%self.param: ref %u1.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc33_28.4(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc33_28.5(%self.param: ref %tuple.type.294) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc33_28.6(%self.param: ref %.fbf) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc33_28.7(%self.param: ref %struct_type.discriminant.payload.e33) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc33_28.8(%self.param: ref %ControlFlow.dfc) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc33_27(%self.param: ref %Outcome) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%T.67db0b.1) {
// CHECK:STDOUT:   %T.patt.loc31_16.2 => constants.%T.patt.a4c109.1
// CHECK:STDOUT:   %T.loc31_16.1 => constants.%T.67db0b.1
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.51d1c4.3
// CHECK:STDOUT:   %x.param_patt.loc31_25.2 => constants.%x.param_patt.91d
// CHECK:STDOUT:   %x.patt.loc31_25.2 => constants.%x.patt.260
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%i32) {
// CHECK:STDOUT:   %T.patt.loc31_16.2 => constants.%T.patt.a4c109.1
// CHECK:STDOUT:   %T.loc31_16.1 => constants.%i32
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.d94
// CHECK:STDOUT:   %x.param_patt.loc31_25.2 => constants.%x.param_patt.051
// CHECK:STDOUT:   %x.patt.loc31_25.2 => constants.%x.patt.0f7
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc31 => constants.%complete_type.f8a
// CHECK:STDOUT:   %.loc33_27.4 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc33_27.5 => constants.%Outcome
// CHECK:STDOUT:   %.loc33_27.6 => <not constant>
// CHECK:STDOUT:   %require_complete.loc33_27 => constants.%complete_type.238
// CHECK:STDOUT:   %.loc33_27.7 => constants.%inst.temporary.426619.1
// CHECK:STDOUT:   %.loc33_27.8 => <not constant>
// CHECK:STDOUT:   %.loc33_28.16 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc33_28.17 => <bound method>
// CHECK:STDOUT:   %.loc33_28.18 => <not constant>
// CHECK:STDOUT:   %.loc33_28.19 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc33_28.20 => constants.%ControlFlow.dfc
// CHECK:STDOUT:   %.loc33_28.21 => <not constant>
// CHECK:STDOUT:   %require_complete.loc33_28 => constants.%complete_type.5b1
// CHECK:STDOUT:   %.loc33_28.22 => constants.%inst.temporary.426619.2
// CHECK:STDOUT:   %.loc33_28.23 => <not constant>
// CHECK:STDOUT:   %.loc33_28.24 => constants.%inst.splice_block.426619.5
// CHECK:STDOUT:   %.loc33_28.25 => <not constant>
// CHECK:STDOUT:   %.loc33_28.26 => constants.%inst.splice_block.426619.6
// CHECK:STDOUT:   %.loc33_28.27 => constants.%i32
// CHECK:STDOUT:   %.loc33_28.28 => <not constant>
// CHECK:STDOUT:   %.loc33_28.29 => constants.%inst.splice_block.426619.7
// CHECK:STDOUT:   %.loc33_28.30 => constants.%Report
// CHECK:STDOUT:   %.loc33_28.31 => <not constant>
// CHECK:STDOUT:   %.loc33_28.32 => constants.%inst.splice_block.426619.8
// CHECK:STDOUT:   %.loc33_28.33 => <not constant>
// CHECK:STDOUT:   %.loc33_28.34 => constants.%inst.splice_block.426619.9
// CHECK:STDOUT:   %.loc33_28.35 => <not constant>
// CHECK:STDOUT:   %.loc33_28.36 => constants.%inst.splice_block.426619.10
// CHECK:STDOUT:   %.loc33_28.37 => constants.%i32
// CHECK:STDOUT:   %.loc33_28.38 => <not constant>
// CHECK:STDOUT:   %struct_type.value => constants.%struct_type.value.7e4
// CHECK:STDOUT:   %struct => <not constant>
// CHECK:STDOUT:   %.loc33_29.5 => constants.%inst.splice_block.426619.11
// CHECK:STDOUT:   %.loc33_29.6 => <not constant>
// CHECK:STDOUT:   %Report.val => <not constant>
// CHECK:STDOUT:   %.loc33_29.7 => constants.%inst.splice_block.426619.12
// CHECK:STDOUT:   %.loc33_29.8 => <not constant>
// CHECK:STDOUT: }
// CHECK:STDOUT:
