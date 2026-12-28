// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/operators/question_optional.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/operators/question_optional.carbon

// Postfix `?` over `Core.Optional(T)` (fork/eh/plan.md §4.A; decision D9 of
// docs/design/error_handling.md): the prelude's `final impl forall [T:
// OptionalStorage] Optional(T) as Try where .ContinueType = T and .BreakType
// = ()` in core/prelude/types/optional.carbon, over the placeholder
// `HasValue()`/`Get()` API (D-EH-1). The carrier is `Core.ControlFlow(T,
// ())`, whose `()` payload is admitted by D-EH-2. The two `fail_*_in_*`
// subfiles pin D9's "no implicit bridge": absence does not become an error
// value and an error does not become absence — each direction is the
// ordinary `()`/`E` conversion failure at the prelude `FromBreak` call.
// `fail_class_element` pins the SF-6 bound on the carrier specific:
// `Optional(i32)` and `Optional(T*)` are the 0.1 `?` surface.

// --- some_none.carbon
library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
fn F(o: Core.Optional(i32)) -> Core.Optional(i32) {
  return Core.Optional(i32).Some(o? + 1);
}
//@dump-sem-ir-end

// --- pointer_niche.carbon
library "[[@TEST_NAME]]";

// The pointer storage (null is `None`): `p?` is the held `i32*`.
//@dump-sem-ir-begin
fn Deref(p: Core.Optional(i32*)) -> Core.Optional(i32) {
  return Core.Optional(i32).Some(*(p?));
}
//@dump-sem-ir-end

// --- fail_optional_in_result.carbon
library "[[@TEST_NAME]]";

// D9: `Optional?` inside a `Result`-returning function is a `()`-to-`E`
// conversion failure at `Core.Result(i32, i32).(Core.Try.FromBreak)`.
fn Bridge(o: Core.Optional(i32)) -> Core.Result(i32, i32) {
  // CHECK:STDERR:        ╭─┤ fail_optional_in_result.carbon:[[@LINE+14]]:40
  // CHECK:STDERR: ->     │   return Core.Result(i32, i32).Success(o?);
  // CHECK:STDERR:        ·                                        ┳━
  // CHECK:STDERR:        ·                                        ┗━━┫ error: cannot implicitly convert
  // CHECK:STDERR:        ·                                           ┃        expression of type `()` to
  // CHECK:STDERR:        ·                                           ┃        `i32`
  // CHECK:STDERR:        ·                                           ┃        [ConversionFailure]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/types/result.carbon
  // CHECK:STDERR:        │   fn FromBreak(b: E) -> Self { return Result(T, E).Failure(b); }
  // CHECK:STDERR:        ·                ──┬─
  // CHECK:STDERR:        ·                  ╰──┤ initializing function parameter [InCallToFunctionParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Core.Result(i32, i32).Success(o?);
}

// --- fail_result_in_optional.carbon
library "[[@TEST_NAME]]";

// D9, the converse: `Result?` inside an `Optional`-returning function is an
// `E`-to-`()` conversion failure at `Core.Optional(i32).(Core.Try.FromBreak)`.
fn Swallow(r: Core.Result(i32, i32)) -> Core.Optional(i32) {
  // CHECK:STDERR:        ╭─┤ fail_result_in_optional.carbon:[[@LINE+31]]:34
  // CHECK:STDERR: ->     │   return Core.Optional(i32).Some(r?);
  // CHECK:STDERR:        ·                                  ┳━
  // CHECK:STDERR:        ·                                  ┗━━┫ error: cannot implicitly convert
  // CHECK:STDERR:        ·                                     ┃        expression of type `i32` to `()`
  // CHECK:STDERR:        ·                                     ┃        [ConversionFailure]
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
  // CHECK:STDERR:        · ┗━━┫ error: choice alternative payload type `str` is not trivially copyable and
  // CHECK:STDERR:        ·    ┃        destructible in this specific
  // CHECK:STDERR:        ·    ┃        [ChoicePayloadNotTrivialInSpecific]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/types/optional.carbon
  // CHECK:STDERR:        │   fn Branch(self) -> ControlFlow(T, ()) {
  // CHECK:STDERR:        ·                   ─┬───────────────────
  // CHECK:STDERR:        ·                    ╰──┤ in monomorphization of `Core.ControlFlow(str, ())` here
  // CHECK:STDERR:        ·                    │  │ [ResolvingSpecificHere]
  // CHECK:STDERR:        ·                    ╰────┤ in completion of type `Core.ControlFlow(str, ())` here
  // CHECK:STDERR:        ·                    │    │ [InTypeCompletion]
  // CHECK:STDERR:        ·                    ╰──────┤ return type declared here [IncompleteReturnTypeHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Core.Optional(i32).Some(r?);
}

// --- fail_class_element.carbon
library "[[@TEST_NAME]]";

// `Core.Optional(str)` is a fine type (`str` is `Copy & Destroy`), but its
// `Branch` forms the `Core.ControlFlow(str, ())` specific, whose `str`
// payload fails SF-6 (toolchain/check/type.cpp `IsInSliceChoicePayloadType`).
fn Element(s: Core.Optional(str)) -> Core.Optional(str) {
  // CHECK:STDERR:        ╭─┤ fail_class_element.carbon:[[@LINE+43]]:34
  // CHECK:STDERR: ->     │   return Core.Optional(str).Some(s?);
  // CHECK:STDERR:        ·                                  ┳━
  // CHECK:STDERR:        ·                                  ┗━━┫ error: cannot convert type
  // CHECK:STDERR:        ·                                     ┃        `Core.ControlFlow(str, ())` into
  // CHECK:STDERR:        ·                                     ┃        type implementing `Core.Destroy`
  // CHECK:STDERR:        ·                                     ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/destroy.carbon
  // CHECK:STDERR:        │ fn SelfDestruct[T: Destroy](ref t: T) {
  // CHECK:STDERR:        ·    ──────┬─────
  // CHECK:STDERR:        ·          ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·             │ [DeductionGenericHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ {{.*}}/prelude/try.carbon:19:1
  // CHECK:STDERR: ->     │ choice ControlFlow(C: type, B: type) {
  // CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        · ┗━━┫ error: choice alternative payload type `str` is not trivially copyable and
  // CHECK:STDERR:        ·    ┃        destructible in this specific
  // CHECK:STDERR:        ·    ┃        [ChoicePayloadNotTrivialInSpecific]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/types/optional.carbon
  // CHECK:STDERR:        │       return ControlFlow(T, ()).Continue(self.Get());
  // CHECK:STDERR:        ·              ─────────────┬─────────────
  // CHECK:STDERR:        ·                           ╰──┤ in monomorphization of `Core.Continue(())` here
  // CHECK:STDERR:        ·                              │ [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ {{.*}}/prelude/try.carbon:19:1
  // CHECK:STDERR: ->     │ choice ControlFlow(C: type, B: type) {
  // CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        · ┗━━┫ error: choice alternative payload type `str` is not trivially copyable and
  // CHECK:STDERR:        ·    ┃        destructible in this specific
  // CHECK:STDERR:        ·    ┃        [ChoicePayloadNotTrivialInSpecific]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/types/optional.carbon
  // CHECK:STDERR:        │     return ControlFlow(T, ()).Break(());
  // CHECK:STDERR:        ·            ────────────┬───────────
  // CHECK:STDERR:        ·                        ╰──┤ in monomorphization of `Core.Break(())` here
  // CHECK:STDERR:        ·                           │ [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Core.Optional(str).Some(s?);
}

// CHECK:STDOUT: --- some_none.carbon = $some_none
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Optional.type: type = parameterized_class_name_type @Optional [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Optional.generic: %Optional.type = struct_value () [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %T.918: %OptionalStorage.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.Some.type.469: type = fn_type @Optional.Some, @Optional(%T.918) [symbolic]
// CHECK:STDOUT:   %Optional.Some.dea: %Optional.Some.type.469 = struct_value () [symbolic]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %T.ee8: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.7cc: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.type.9c5: type = fn_type @T.as_type.as.OptionalStorage.impl.Get, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.050: %T.as_type.as.OptionalStorage.impl.Get.type.9c5 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.749: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.74f: %T.as_type.as.OptionalStorage.impl.Has.type.749 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.type.edf: type = fn_type @T.as_type.as.OptionalStorage.impl.Some, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.063: %T.as_type.as.OptionalStorage.impl.Some.type.edf = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.type.68f: type = fn_type @T.as_type.as.OptionalStorage.impl.None, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.f6c: %T.as_type.as.OptionalStorage.impl.None.type.68f = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.327: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.2b4: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.074: %Destroy.type = facet_value %DefaultOptionalStorage.7cc, (%SubobjectDestroy.lookup_impl_witness.327, %DestroyImpl.lookup_impl_witness.2b4) [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Int.d4bbe0.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.846: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.495: %T.as_type.as.DestroyImpl.impl.Op.type.846 = struct_value () [symbolic]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc4_26.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.6ec: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.d60edf.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.f89: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.6ec) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.14d: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.d86: %Int.as.Copy.impl.Op.type.14d = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.879: <witness> = impl_witness imports.%Copy.impl_witness_table.936, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value.b62: %facet_type.130 = facet_value %i32, (%custom_witness.d60edf.2, %DestroyImpl.impl_witness.f89, %Copy.impl_witness.879) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.bfa: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.ed4, @T.as_type.as.OptionalStorage.impl(%facet_value.b62) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.7ee: %OptionalStorage.type = facet_value %i32, (%OptionalStorage.impl_witness.bfa) [concrete]
// CHECK:STDOUT:   %Optional.47e: type = class_type @Optional, @Optional(%OptionalStorage.facet.7ee) [concrete]
// CHECK:STDOUT:   %pattern_type.270: type = pattern_type %Optional.47e [concrete]
// CHECK:STDOUT:   %o.param_patt: %pattern_type.270 = value_param_pattern [concrete]
// CHECK:STDOUT:   %o.patt: %pattern_type.270 = wrapper_binding_pattern o, %o.param_patt [concrete]
// CHECK:STDOUT:   %.575: Core.Form = init_form %Optional.47e [concrete]
// CHECK:STDOUT:   %return.param_patt.0ad: %pattern_type.270 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.3ee: %pattern_type.270 = return_slot_pattern %return.param_patt.0ad, %Optional.47e [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.Some.type.e00: type = fn_type @Optional.Some, @Optional(%OptionalStorage.facet.7ee) [concrete]
// CHECK:STDOUT:   %Optional.Some.e4d: %Optional.Some.type.e00 = struct_value () [concrete]
// CHECK:STDOUT:   %Try.type: type = facet_type <@Try> [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %u1.builtin: type = int_type unsigned, %int_1.5b8 [concrete]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %facet_type.43d: type = facet_type <@OptionalStorage & @Destroy> [concrete]
// CHECK:STDOUT:   %T.5db: %facet_type.43d = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.type.a4d: type = fn_type @Optional.as.Try.impl.FromBreak, @Optional.as.Try.impl(%T.5db) [symbolic]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.cde: %Optional.as.Try.impl.FromBreak.type.a4d = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.type.591: type = fn_type @Optional.as.Try.impl.Branch, @Optional.as.Try.impl(%T.5db) [symbolic]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.50b: %Optional.as.Try.impl.Branch.type.591 = struct_value () [symbolic]
// CHECK:STDOUT:   %tuple.type.9fb: type = tuple_type (%empty_tuple.type) [concrete]
// CHECK:STDOUT:   %facet_value.32c: %facet_type.43d = facet_value %i32, (%OptionalStorage.impl_witness.bfa, %custom_witness.d60edf.2, %DestroyImpl.impl_witness.f89) [concrete]
// CHECK:STDOUT:   %Try.impl_witness.ce3: <witness> = impl_witness imports.%Try.impl_witness_table, @Optional.as.Try.impl(%facet_value.32c) [concrete]
// CHECK:STDOUT:   %Try.facet: %Try.type = facet_value %Optional.47e, (%Try.impl_witness.ce3) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.aa4: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type.46e: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Try.facet) [concrete]
// CHECK:STDOUT:   %.e4d: type = fn_type_with_self_type %Try.WithSelf.Branch.type.aa4, %Try.facet [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.type.9bf: type = fn_type @Optional.as.Try.impl.Branch, @Optional.as.Try.impl(%facet_value.32c) [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.228: %Optional.as.Try.impl.Branch.type.9bf = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.type.867: type = fn_type @Optional.as.Try.impl.FromBreak, @Optional.as.Try.impl(%facet_value.32c) [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.e89: %Optional.as.Try.impl.FromBreak.type.867 = struct_value () [concrete]
// CHECK:STDOUT:   %ControlFlow.23b: type = class_type @ControlFlow, @ControlFlow(%i32, %empty_tuple.type) [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.specific_fn: <specific function> = specific_function %Optional.as.Try.impl.Branch.228, @Optional.as.Try.impl.Branch(%facet_value.32c) [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %.1ec: type = custom_layout_type {size=4, align=4, .Continue@0: %tuple.type.294, .Break@0: %tuple.type.9fb} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.d8d: type = struct_type {.discriminant: %u1, .payload: %.1ec} [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.aa2: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.035: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.5f2(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.973: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.035 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.23c: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.1c3, @Core.IntLiteral.as.ImplicitAs.impl.5f2(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.8ab: %ImplicitAs.type.aa2 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.23c) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.c25: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.8ab) [concrete]
// CHECK:STDOUT:   %.1ac: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.c25, %ImplicitAs.facet.8ab [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.249: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.5f2(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.0ac: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.249 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.b09: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.0ac [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.ea6: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.0ac, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.ea0: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.ea6 [concrete]
// CHECK:STDOUT:   %EqWith.type.f77: type = generic_interface_type @EqWith [concrete]
// CHECK:STDOUT:   %EqWith.generic: %EqWith.type.f77 = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.ddb: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.8ae: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.9a2(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.b74: %UInt.as.EqWith.impl.Equal.type.8ae = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.eae: <witness> = impl_witness imports.%EqWith.impl_witness_table.0bb, @UInt.as.EqWith.impl.9a2(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.c93: %EqWith.type.ddb = facet_value %u1, (%EqWith.impl_witness.eae) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.85d: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.c93) [concrete]
// CHECK:STDOUT:   %.f16: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.85d, %EqWith.facet.c93 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.4a6: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.9a2(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.e1e: %UInt.as.EqWith.impl.Equal.type.4a6 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.e1e [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.ddd: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.e1e, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.3d7: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.ddd [concrete]
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %.256: type = fn_type_with_self_type %Try.WithSelf.FromBreak.type.46e, %Try.facet [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.specific_fn: <specific function> = specific_function %Optional.as.Try.impl.FromBreak.e89, @Optional.as.Try.impl.FromBreak(%facet_value.32c) [concrete]
// CHECK:STDOUT:   %AddWith.type.2ef: type = generic_interface_type @AddWith [concrete]
// CHECK:STDOUT:   %AddWith.generic: %AddWith.type.2ef = struct_value () [concrete]
// CHECK:STDOUT:   %AddWith.type.4f7: type = facet_type <@AddWith, @AddWith(Core.IntLiteral)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.2af437.1: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.d4bbe0.1)> [symbolic]
// CHECK:STDOUT:   %U.4e4: %ImplicitAs.type.2af437.1 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.6aa8df.1: type = fn_type @Int.as.AddWith.impl.Op.2, @Int.as.AddWith.impl.304(%N, %U.4e4) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.fb3cc0.1: %Int.as.AddWith.impl.Op.type.6aa8df.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.6aa8df.2: type = fn_type @Int.as.AddWith.impl.Op.3, @Int.as.AddWith.impl.304(%N, %U.4e4) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.fb3cc0.2: %Int.as.AddWith.impl.Op.type.6aa8df.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fc6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0f1(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.998: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fc6 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.485: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.0dc, @Core.IntLiteral.as.ImplicitAs.impl.0f1(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d56: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.485) [concrete]
// CHECK:STDOUT:   %AddWith.impl_witness.863: <witness> = impl_witness imports.%AddWith.impl_witness_table.420, @Int.as.AddWith.impl.304(%int_32, %ImplicitAs.facet.d56) [concrete]
// CHECK:STDOUT:   %AddWith.facet.c9a: %AddWith.type.4f7 = facet_value %i32, (%AddWith.impl_witness.863) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.f5b: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(Core.IntLiteral, %AddWith.facet.c9a) [concrete]
// CHECK:STDOUT:   %.9a8: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.f5b, %AddWith.facet.c9a [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.1a2d2f.1: type = fn_type @Int.as.AddWith.impl.Op.3, @Int.as.AddWith.impl.304(%int_32, %ImplicitAs.facet.d56) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.6deb40.1: %Int.as.AddWith.impl.Op.type.1a2d2f.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.1a2d2f.2: type = fn_type @Int.as.AddWith.impl.Op.2, @Int.as.AddWith.impl.304(%int_32, %ImplicitAs.facet.d56) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.6deb40.2: %Int.as.AddWith.impl.Op.type.1a2d2f.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.09d426.1: <specific function> = specific_function %Int.as.AddWith.impl.Op.6deb40.2, @Int.as.AddWith.impl.Op.2(%int_32, %ImplicitAs.facet.d56) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.09d426.2: <specific function> = specific_function %Int.as.AddWith.impl.Op.6deb40.1, @Int.as.AddWith.impl.Op.3(%int_32, %ImplicitAs.facet.d56) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.035: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.d56) [concrete]
// CHECK:STDOUT:   %.bdd: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.035, %ImplicitAs.facet.d56 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.ce3: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0f1(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c2b: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.ce3 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.993: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c2b [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.e95: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.c2b, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.063: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.e95 [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %Optional.Some.specific_fn: <specific function> = specific_function %Optional.Some.e4d, @Optional.Some(%OptionalStorage.facet.7ee) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Optional = %Core.Optional
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .Try = %Core.Try
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     .EqWith = %Core.EqWith
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .AddWith = %Core.AddWith
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Optional: %Optional.type = import_ref Core//prelude/types/optional, Optional, loaded [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %Core.import_ref.ee66: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.074)]
// CHECK:STDOUT:   %Core.import_ref.45b: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None.type (%T.as_type.as.OptionalStorage.impl.None.type.68f) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None (constants.%T.as_type.as.OptionalStorage.impl.None.f6c)]
// CHECK:STDOUT:   %Core.import_ref.578: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some.type (%T.as_type.as.OptionalStorage.impl.Some.type.edf) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some (constants.%T.as_type.as.OptionalStorage.impl.Some.063)]
// CHECK:STDOUT:   %Core.import_ref.eb6: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.749) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.74f)]
// CHECK:STDOUT:   %Core.import_ref.ab92: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get.type (%T.as_type.as.OptionalStorage.impl.Get.type.9c5) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get (constants.%T.as_type.as.OptionalStorage.impl.Get.050)]
// CHECK:STDOUT:   %Core.import_ref.7ea = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.ed4 = impl_witness_table (%Core.import_ref.ee66, %Core.import_ref.45b, %Core.import_ref.578, %Core.import_ref.eb6, %Core.import_ref.ab92, %Core.import_ref.7ea), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.28e: @Optional.%Optional.Some.type (%Optional.Some.type.469) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.%Optional.Some (constants.%Optional.Some.dea)]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.543: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.846) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.495)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.c18 = impl_witness_table (%Core.import_ref.543), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.14b: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.14d) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.d86)]
// CHECK:STDOUT:   %Copy.impl_witness_table.936 = impl_witness_table (%Core.import_ref.14b), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.Try: type = import_ref Core//prelude/try, Try, loaded [concrete = constants.%Try.type]
// CHECK:STDOUT:   %Core.import_ref.727 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.f64 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.39a: @Optional.as.Try.impl.%Optional.as.Try.impl.Branch.type (%Optional.as.Try.impl.Branch.type.591) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.Try.impl.%Optional.as.Try.impl.Branch (constants.%Optional.as.Try.impl.Branch.50b)]
// CHECK:STDOUT:   %Core.import_ref.086: @Optional.as.Try.impl.%Optional.as.Try.impl.FromBreak.type (%Optional.as.Try.impl.FromBreak.type.a4d) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.Try.impl.%Optional.as.Try.impl.FromBreak (constants.%Optional.as.Try.impl.FromBreak.cde)]
// CHECK:STDOUT:   %Try.impl_witness_table = impl_witness_table (%Core.import_ref.727, %Core.import_ref.f64, %Core.import_ref.39a, %Core.import_ref.086), @Optional.as.Try.impl [concrete]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.import_ref.c34: @Core.IntLiteral.as.ImplicitAs.impl.5f2.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.035) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.5f2.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.973)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.1c3 = impl_witness_table (%Core.import_ref.c34), @Core.IntLiteral.as.ImplicitAs.impl.5f2 [concrete]
// CHECK:STDOUT:   %Core.EqWith: %EqWith.type.f77 = import_ref Core//prelude/operators/comparison, EqWith, loaded [concrete = constants.%EqWith.generic]
// CHECK:STDOUT:   %Core.import_ref.dcb: @UInt.as.EqWith.impl.9a2.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.8ae) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.9a2.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.b74)]
// CHECK:STDOUT:   %Core.import_ref.fff = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.0bb = impl_witness_table (%Core.import_ref.dcb, %Core.import_ref.fff), @UInt.as.EqWith.impl.9a2 [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.AddWith: %AddWith.type.2ef = import_ref Core//prelude/operators/arithmetic, AddWith, loaded [concrete = constants.%AddWith.generic]
// CHECK:STDOUT:   %Core.import_ref.dcfa65.2 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.664: @Int.as.AddWith.impl.304.%Int.as.AddWith.impl.Op.type.2 (%Int.as.AddWith.impl.Op.type.6aa8df.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.304.%Int.as.AddWith.impl.Op.2 (constants.%Int.as.AddWith.impl.Op.fb3cc0.1)]
// CHECK:STDOUT:   %AddWith.impl_witness_table.420 = impl_witness_table (%Core.import_ref.dcfa65.2, %Core.import_ref.664), @Int.as.AddWith.impl.304 [concrete]
// CHECK:STDOUT:   %Core.Op.627: @Int.as.AddWith.impl.304.%Int.as.AddWith.impl.Op.type.1 (%Int.as.AddWith.impl.Op.type.6aa8df.2) = import_ref Core//prelude/types/int, Op, loaded [symbolic = @Int.as.AddWith.impl.304.%Int.as.AddWith.impl.Op.1 (constants.%Int.as.AddWith.impl.Op.fb3cc0.2)]
// CHECK:STDOUT:   %Core.import_ref.c31: @Core.IntLiteral.as.ImplicitAs.impl.0f1.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fc6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0f1.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.998)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.0dc = impl_witness_table (%Core.import_ref.c31), @Core.IntLiteral.as.ImplicitAs.impl.0f1 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %o.param_patt: %pattern_type.270 = value_param_pattern [concrete = constants.%o.param_patt]
// CHECK:STDOUT:     %o.patt: %pattern_type.270 = wrapper_binding_pattern o, %o.param_patt [concrete = constants.%o.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.270 = out_param_pattern [concrete = constants.%return.param_patt.0ad]
// CHECK:STDOUT:     %return.patt: %pattern_type.270 = return_slot_pattern %return.param_patt, %Optional.loc4_49 [concrete = constants.%return.patt.3ee]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Core.ref.loc4_32: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Optional.ref.loc4_36: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:     %i32.loc4_46: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %OptionalStorage.facet.loc4_49: %OptionalStorage.type = facet_value %i32.loc4_46, (constants.%OptionalStorage.impl_witness.bfa) [concrete = constants.%OptionalStorage.facet.7ee]
// CHECK:STDOUT:     %.loc4_49.3: %OptionalStorage.type = converted %i32.loc4_46, %OptionalStorage.facet.loc4_49 [concrete = constants.%OptionalStorage.facet.7ee]
// CHECK:STDOUT:     %Optional.loc4_49: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.7ee) [concrete = constants.%Optional.47e]
// CHECK:STDOUT:     %.loc4_49.4: Core.Form = init_form %Optional.loc4_49 [concrete = constants.%.575]
// CHECK:STDOUT:     %o.param: %Optional.47e = value_param call_param0
// CHECK:STDOUT:     %.loc4_26.1: type = splice_block %Optional.loc4_26 [concrete = constants.%Optional.47e] {
// CHECK:STDOUT:       %Core.ref.loc4_9: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc4_13: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc4_23: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %OptionalStorage.facet.loc4_26: %OptionalStorage.type = facet_value %i32.loc4_23, (constants.%OptionalStorage.impl_witness.bfa) [concrete = constants.%OptionalStorage.facet.7ee]
// CHECK:STDOUT:       %.loc4_26.2: %OptionalStorage.type = converted %i32.loc4_23, %OptionalStorage.facet.loc4_26 [concrete = constants.%OptionalStorage.facet.7ee]
// CHECK:STDOUT:       %Optional.loc4_26: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.7ee) [concrete = constants.%Optional.47e]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %o: %Optional.47e = wrapper_binding o, %o.param
// CHECK:STDOUT:     %return.param: ref %Optional.47e = out_param call_param1
// CHECK:STDOUT:     %return: ref %Optional.47e = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc4_26.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc4_26.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%o.param: %Optional.47e) -> out %return.param: %Optional.47e {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Core.ref.loc5: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %Optional.ref.loc5: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %i32.loc5: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %OptionalStorage.facet.loc5: %OptionalStorage.type = facet_value %i32.loc5, (constants.%OptionalStorage.impl_witness.bfa) [concrete = constants.%OptionalStorage.facet.7ee]
// CHECK:STDOUT:   %.loc5_27: %OptionalStorage.type = converted %i32.loc5, %OptionalStorage.facet.loc5 [concrete = constants.%OptionalStorage.facet.7ee]
// CHECK:STDOUT:   %Optional.loc5: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.7ee) [concrete = constants.%Optional.47e]
// CHECK:STDOUT:   %.loc5_28: %Optional.Some.type.e00 = specific_constant imports.%Core.import_ref.28e, @Optional(constants.%OptionalStorage.facet.7ee) [concrete = constants.%Optional.Some.e4d]
// CHECK:STDOUT:   %Some.ref: %Optional.Some.type.e00 = name_ref Some, %.loc5_28 [concrete = constants.%Optional.Some.e4d]
// CHECK:STDOUT:   %o.ref: %Optional.47e = name_ref o, %o
// CHECK:STDOUT:   %impl.elem2: %.e4d = impl_witness_access constants.%Try.impl_witness.ce3, element2 [concrete = constants.%Optional.as.Try.impl.Branch.228]
// CHECK:STDOUT:   %bound_method.loc5_35.1: <bound method> = bound_method %o.ref, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc5_35.1: <specific function> = specific_function %impl.elem2, @Optional.as.Try.impl.Branch(constants.%facet_value.32c) [concrete = constants.%Optional.as.Try.impl.Branch.specific_fn]
// CHECK:STDOUT:   %bound_method.loc5_35.2: <bound method> = bound_method %o.ref, %specific_fn.loc5_35.1
// CHECK:STDOUT:   %.loc5_35.1: ref %ControlFlow.23b = temporary_storage
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.call: init %ControlFlow.23b to %.loc5_35.1 = call %bound_method.loc5_35.2(%o.ref)
// CHECK:STDOUT:   %.loc5_35.2: ref %ControlFlow.23b = temporary %.loc5_35.1, %Optional.as.Try.impl.Branch.call
// CHECK:STDOUT:   %int_1.loc5_35: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc5_35.1: %.1ac = impl_witness_access constants.%ImplicitAs.impl_witness.23c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.0ac]
// CHECK:STDOUT:   %bound_method.loc5_35.3: <bound method> = bound_method %int_1.loc5_35, %impl.elem0.loc5_35.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.b09]
// CHECK:STDOUT:   %specific_fn.loc5_35.2: <specific function> = specific_function %impl.elem0.loc5_35.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.ea6]
// CHECK:STDOUT:   %bound_method.loc5_35.4: <bound method> = bound_method %int_1.loc5_35, %specific_fn.loc5_35.2 [concrete = constants.%bound_method.ea0]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc5_35: init %u1 = call %bound_method.loc5_35.4(%int_1.loc5_35) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc5_35.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc5_35 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc5_35.4: %u1 = converted %int_1.loc5_35, %.loc5_35.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc5_35.5: ref %u1 = class_element_access %.loc5_35.2, element0
// CHECK:STDOUT:   %impl.elem0.loc5_35.2: %.f16 = impl_witness_access constants.%EqWith.impl_witness.eae, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.e1e]
// CHECK:STDOUT:   %bound_method.loc5_35.5: <bound method> = bound_method %.loc5_35.4, %impl.elem0.loc5_35.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc5_35.3: <specific function> = specific_function %impl.elem0.loc5_35.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.ddd]
// CHECK:STDOUT:   %bound_method.loc5_35.6: <bound method> = bound_method %.loc5_35.4, %specific_fn.loc5_35.3 [concrete = constants.%bound_method.3d7]
// CHECK:STDOUT:   %.loc5_35.6: %u1 = acquire_value %.loc5_35.5
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc5_35.6(%.loc5_35.4, %.loc5_35.6)
// CHECK:STDOUT:   %.loc5_35.7: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc5_35.8: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc5_35.7
// CHECK:STDOUT:   if %.loc5_35.8 br !.loc5_35.1 else br !.loc5_35.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc5_35.1:
// CHECK:STDOUT:   %.loc5_35.9: ref %.1ec = class_element_access %.loc5_35.2, element1
// CHECK:STDOUT:   %.loc5_35.10: ref %tuple.type.9fb = class_element_access %.loc5_35.9, element1
// CHECK:STDOUT:   %tuple.elem0.loc5_35.1: ref %empty_tuple.type = tuple_access %.loc5_35.10, element0
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %.loc5_35.11: %empty_tuple.type = converted %tuple.elem0.loc5_35.1, %empty_tuple [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %Try.facet: %Try.type = facet_value constants.%Optional.47e, (constants.%Try.impl_witness.ce3) [concrete = constants.%Try.facet]
// CHECK:STDOUT:   %.loc5_35.12: %Try.type = converted constants.%Optional.47e, %Try.facet [concrete = constants.%Try.facet]
// CHECK:STDOUT:   %impl.elem3: %.256 = impl_witness_access constants.%Try.impl_witness.ce3, element3 [concrete = constants.%Optional.as.Try.impl.FromBreak.e89]
// CHECK:STDOUT:   %specific_fn.loc5_35.4: <specific function> = specific_function %impl.elem3, @Optional.as.Try.impl.FromBreak(constants.%facet_value.32c) [concrete = constants.%Optional.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   %.loc4_49.1: ref %Optional.47e = splice_block %return.param {}
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.call: init %Optional.47e to %.loc4_49.1 = call %specific_fn.loc5_35.4(%.loc5_35.11)
// CHECK:STDOUT:   return %Optional.as.Try.impl.FromBreak.call to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc5_35.2:
// CHECK:STDOUT:   %.loc5_35.13: ref %.1ec = class_element_access %.loc5_35.2, element1
// CHECK:STDOUT:   %.loc5_35.14: ref %tuple.type.294 = class_element_access %.loc5_35.13, element0
// CHECK:STDOUT:   %tuple.elem0.loc5_35.2: ref %i32 = tuple_access %.loc5_35.14, element0
// CHECK:STDOUT:   %.loc5_35.15: %i32 = acquire_value %tuple.elem0.loc5_35.2
// CHECK:STDOUT:   %int_1.loc5_39: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem1: %.9a8 = impl_witness_access constants.%AddWith.impl_witness.863, element1 [concrete = constants.%Int.as.AddWith.impl.Op.6deb40.2]
// CHECK:STDOUT:   %bound_method.loc5_37.1: <bound method> = bound_method %.loc5_35.15, %impl.elem1
// CHECK:STDOUT:   %specific_fn.loc5_37: <specific function> = specific_function %impl.elem1, @Int.as.AddWith.impl.Op.2(constants.%int_32, constants.%ImplicitAs.facet.d56) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.09d426.1]
// CHECK:STDOUT:   %bound_method.loc5_37.2: <bound method> = bound_method %.loc5_35.15, %specific_fn.loc5_37
// CHECK:STDOUT:   %.loc5_37.1: %Int.as.AddWith.impl.Op.type.1a2d2f.1 = specific_constant imports.%Core.Op.627, @Int.as.AddWith.impl.304(constants.%int_32, constants.%ImplicitAs.facet.d56) [concrete = constants.%Int.as.AddWith.impl.Op.6deb40.1]
// CHECK:STDOUT:   %Op.ref: %Int.as.AddWith.impl.Op.type.1a2d2f.1 = name_ref Op, %.loc5_37.1 [concrete = constants.%Int.as.AddWith.impl.Op.6deb40.1]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.bound: <bound method> = bound_method %.loc5_35.15, %Op.ref
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn: <specific function> = specific_function %Op.ref, @Int.as.AddWith.impl.Op.3(constants.%int_32, constants.%ImplicitAs.facet.d56) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.09d426.2]
// CHECK:STDOUT:   %bound_method.loc5_37.3: <bound method> = bound_method %.loc5_35.15, %Int.as.AddWith.impl.Op.specific_fn
// CHECK:STDOUT:   %impl.elem0.loc5_39: %.bdd = impl_witness_access constants.%ImplicitAs.impl_witness.485, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c2b]
// CHECK:STDOUT:   %bound_method.loc5_39.1: <bound method> = bound_method %int_1.loc5_39, %impl.elem0.loc5_39 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.993]
// CHECK:STDOUT:   %specific_fn.loc5_39: <specific function> = specific_function %impl.elem0.loc5_39, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.e95]
// CHECK:STDOUT:   %bound_method.loc5_39.2: <bound method> = bound_method %int_1.loc5_39, %specific_fn.loc5_39 [concrete = constants.%bound_method.063]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc5_39: init %i32 = call %bound_method.loc5_39.2(%int_1.loc5_39) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc5_39.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc5_39 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc5_39.2: %i32 = converted %int_1.loc5_39, %.loc5_39.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call: init %i32 = call %bound_method.loc5_37.3(%.loc5_35.15, %.loc5_39.2)
// CHECK:STDOUT:   %Optional.Some.specific_fn: <specific function> = specific_function %Some.ref, @Optional.Some(constants.%OptionalStorage.facet.7ee) [concrete = constants.%Optional.Some.specific_fn]
// CHECK:STDOUT:   %.loc4_49.2: ref %Optional.47e = splice_block %return.param {}
// CHECK:STDOUT:   %.loc5_37.2: %i32 = value_of_initializer %Int.as.AddWith.impl.Op.call
// CHECK:STDOUT:   %.loc5_37.3: %i32 = converted %Int.as.AddWith.impl.Op.call, %.loc5_37.2
// CHECK:STDOUT:   %Optional.Some.call: init %Optional.47e to %.loc4_49.2 = call %Optional.Some.specific_fn(%.loc5_37.3)
// CHECK:STDOUT:   return %Optional.Some.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc5_35.1(%self.param: ref %u1.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc5_35.2(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc5_35.3(%self.param: ref %tuple.type.294) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc5_35.4(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc5_35.5(%self.param: ref %tuple.type.9fb) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc5_35.6(%self.param: ref %.1ec) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc5_35.7(%self.param: ref %struct_type.discriminant.payload.d8d) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc5_35.8(%self.param: ref %ControlFlow.23b) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- pointer_niche.carbon = $pointer_niche
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Optional.type: type = parameterized_class_name_type @Optional [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Optional.generic: %Optional.type = struct_value () [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %T.918: %OptionalStorage.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.Some.type.469: type = fn_type @Optional.Some, @Optional(%T.918) [symbolic]
// CHECK:STDOUT:   %Optional.Some.dea: %Optional.Some.type.469 = struct_value () [symbolic]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %T.ee8: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.7cc: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.type.edf: type = fn_type @T.as_type.as.OptionalStorage.impl.Some, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.063: %T.as_type.as.OptionalStorage.impl.Some.type.edf = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.type.68f: type = fn_type @T.as_type.as.OptionalStorage.impl.None, @T.as_type.as.OptionalStorage.impl(%T.ee8) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.f6c: %T.as_type.as.OptionalStorage.impl.None.type.68f = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.327: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.2b4: <witness> = lookup_impl_witness %DefaultOptionalStorage.7cc, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.074: %Destroy.type = facet_value %DefaultOptionalStorage.7cc, (%SubobjectDestroy.lookup_impl_witness.327, %DestroyImpl.lookup_impl_witness.2b4) [symbolic]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %ptr.e8f: type = ptr_type %T.67d [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.61e: <witness> = lookup_impl_witness %ptr.e8f, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.18b: <witness> = lookup_impl_witness %ptr.e8f, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.f86: %Destroy.type = facet_value %ptr.e8f, (%SubobjectDestroy.lookup_impl_witness.61e, %DestroyImpl.lookup_impl_witness.18b) [symbolic]
// CHECK:STDOUT:   %MaybeUnformed.3ba: type = class_type @MaybeUnformed, @MaybeUnformed(%Destroy.facet.f86) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Get.type.105: type = fn_type @ptr.as.OptionalStorage.impl.Get, @ptr.as.OptionalStorage.impl(%T.67d) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Get.582: %ptr.as.OptionalStorage.impl.Get.type.105 = struct_value () [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Has.type.8ee: type = fn_type @ptr.as.OptionalStorage.impl.Has, @ptr.as.OptionalStorage.impl(%T.67d) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Has.440: %ptr.as.OptionalStorage.impl.Has.type.8ee = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.4d5: <witness> = lookup_impl_witness %MaybeUnformed.3ba, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.43d: <witness> = lookup_impl_witness %MaybeUnformed.3ba, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.06d: %Destroy.type = facet_value %MaybeUnformed.3ba, (%SubobjectDestroy.lookup_impl_witness.4d5, %DestroyImpl.lookup_impl_witness.43d) [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.846: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.495: %T.as_type.as.DestroyImpl.impl.Op.type.846 = struct_value () [symbolic]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.1: type = fn_type @SubobjectDestroy.WithSelf.Op.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.1: %SubobjectDestroy.WithSelf.Op.type.2cb159.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.22f: %SubobjectDestroy.type = facet_value %ptr.a17, (%custom_witness.d60edf.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.7f6: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.22f) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.7a6: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.224, @ptr.as.OptionalStorage.impl(%i32) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.78e: %OptionalStorage.type = facet_value %ptr.a17, (%OptionalStorage.impl_witness.7a6) [concrete]
// CHECK:STDOUT:   %Optional.140: type = class_type @Optional, @Optional(%OptionalStorage.facet.78e) [concrete]
// CHECK:STDOUT:   %pattern_type.315: type = pattern_type %Optional.140 [concrete]
// CHECK:STDOUT:   %p.param_patt: %pattern_type.315 = value_param_pattern [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type.315 = wrapper_binding_pattern p, %p.param_patt [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.5: type = fn_type @SubobjectDestroy.WithSelf.Op.loc5_54.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.5: %SubobjectDestroy.WithSelf.Op.type.2cb159.5 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.5: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.5), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.6ec: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.d60edf.5) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.f89: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.6ec) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.14d: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.d86: %Int.as.Copy.impl.Op.type.14d = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.879: <witness> = impl_witness imports.%Copy.impl_witness_table.936, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value.b62: %facet_type.130 = facet_value %i32, (%custom_witness.d60edf.5, %DestroyImpl.impl_witness.f89, %Copy.impl_witness.879) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.bfa: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.ed4, @T.as_type.as.OptionalStorage.impl(%facet_value.b62) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.7ee: %OptionalStorage.type = facet_value %i32, (%OptionalStorage.impl_witness.bfa) [concrete]
// CHECK:STDOUT:   %Optional.47e: type = class_type @Optional, @Optional(%OptionalStorage.facet.7ee) [concrete]
// CHECK:STDOUT:   %.575: Core.Form = init_form %Optional.47e [concrete]
// CHECK:STDOUT:   %pattern_type.270: type = pattern_type %Optional.47e [concrete]
// CHECK:STDOUT:   %return.param_patt.0ad: %pattern_type.270 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.3ee: %pattern_type.270 = return_slot_pattern %return.param_patt.0ad, %Optional.47e [concrete]
// CHECK:STDOUT:   %Deref.type: type = fn_type @Deref [concrete]
// CHECK:STDOUT:   %Deref: %Deref.type = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.Some.type.e00: type = fn_type @Optional.Some, @Optional(%OptionalStorage.facet.7ee) [concrete]
// CHECK:STDOUT:   %Optional.Some.e4d: %Optional.Some.type.e00 = struct_value () [concrete]
// CHECK:STDOUT:   %Try.type: type = facet_type <@Try> [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %u1.builtin: type = int_type unsigned, %int_1.5b8 [concrete]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %facet_type.43d: type = facet_type <@OptionalStorage & @Destroy> [concrete]
// CHECK:STDOUT:   %T.5db: %facet_type.43d = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.type.a4d: type = fn_type @Optional.as.Try.impl.FromBreak, @Optional.as.Try.impl(%T.5db) [symbolic]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.cde: %Optional.as.Try.impl.FromBreak.type.a4d = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.type.591: type = fn_type @Optional.as.Try.impl.Branch, @Optional.as.Try.impl(%T.5db) [symbolic]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.50b: %Optional.as.Try.impl.Branch.type.591 = struct_value () [symbolic]
// CHECK:STDOUT:   %tuple.type.9fb: type = tuple_type (%empty_tuple.type) [concrete]
// CHECK:STDOUT:   %facet_value.32c: %facet_type.43d = facet_value %i32, (%OptionalStorage.impl_witness.bfa, %custom_witness.d60edf.5, %DestroyImpl.impl_witness.f89) [concrete]
// CHECK:STDOUT:   %Try.impl_witness.ce3: <witness> = impl_witness imports.%Try.impl_witness_table, @Optional.as.Try.impl(%facet_value.32c) [concrete]
// CHECK:STDOUT:   %facet_value.add: %facet_type.43d = facet_value %ptr.a17, (%OptionalStorage.impl_witness.7a6, %custom_witness.d60edf.1, %DestroyImpl.impl_witness.7f6) [concrete]
// CHECK:STDOUT:   %Try.impl_witness.4ed: <witness> = impl_witness imports.%Try.impl_witness_table, @Optional.as.Try.impl(%facet_value.add) [concrete]
// CHECK:STDOUT:   %Try.facet.45b: %Try.type = facet_value %Optional.140, (%Try.impl_witness.4ed) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.613: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet.45b) [concrete]
// CHECK:STDOUT:   %.ee8: type = fn_type_with_self_type %Try.WithSelf.Branch.type.613, %Try.facet.45b [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.type.365: type = fn_type @Optional.as.Try.impl.Branch, @Optional.as.Try.impl(%facet_value.add) [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.a42: %Optional.as.Try.impl.Branch.type.365 = struct_value () [concrete]
// CHECK:STDOUT:   %ControlFlow.250: type = class_type @ControlFlow, @ControlFlow(%ptr.a17, %empty_tuple.type) [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.specific_fn: <specific function> = specific_function %Optional.as.Try.impl.Branch.a42, @Optional.as.Try.impl.Branch(%facet_value.add) [concrete]
// CHECK:STDOUT:   %tuple.type.88e: type = tuple_type (%ptr.a17) [concrete]
// CHECK:STDOUT:   %.6ab: type = custom_layout_type {size=8, align=8, .Continue@0: %tuple.type.88e, .Break@0: %tuple.type.9fb} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.6be: type = struct_type {.discriminant: %u1, .payload: %.6ab} [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.aa2: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.035: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.5f2(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.973: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.035 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.23c: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.1c3, @Core.IntLiteral.as.ImplicitAs.impl.5f2(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.aa2 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.23c) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.c25: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.1ac: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.c25, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.249: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.5f2(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.0ac: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.249 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.0ac [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.0ac, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.ea0: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %EqWith.type.f77: type = generic_interface_type @EqWith [concrete]
// CHECK:STDOUT:   %EqWith.generic: %EqWith.type.f77 = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.ddb: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.8ae: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.9a2(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.b74: %UInt.as.EqWith.impl.Equal.type.8ae = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.eae: <witness> = impl_witness imports.%EqWith.impl_witness_table.0bb, @UInt.as.EqWith.impl.9a2(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.c93: %EqWith.type.ddb = facet_value %u1, (%EqWith.impl_witness.eae) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.85d: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.c93) [concrete]
// CHECK:STDOUT:   %.f16: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.85d, %EqWith.facet.c93 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.4a6: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.9a2(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.e1e: %UInt.as.EqWith.impl.Equal.type.4a6 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.e1e [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.ddd: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.e1e, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.3d7: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.ddd [concrete]
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %Try.facet.828: %Try.type = facet_value %Optional.47e, (%Try.impl_witness.ce3) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type.46e: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Try.facet.828) [concrete]
// CHECK:STDOUT:   %.256: type = fn_type_with_self_type %Try.WithSelf.FromBreak.type.46e, %Try.facet.828 [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.type.867: type = fn_type @Optional.as.Try.impl.FromBreak, @Optional.as.Try.impl(%facet_value.32c) [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.e89: %Optional.as.Try.impl.FromBreak.type.867 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.specific_fn: <specific function> = specific_function %Optional.as.Try.impl.FromBreak.e89, @Optional.as.Try.impl.FromBreak(%facet_value.32c) [concrete]
// CHECK:STDOUT:   %Optional.Some.specific_fn: <specific function> = specific_function %Optional.Some.e4d, @Optional.Some(%OptionalStorage.facet.7ee) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Optional = %Core.Optional
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .Try = %Core.Try
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     .EqWith = %Core.EqWith
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Optional: %Optional.type = import_ref Core//prelude/types/optional, Optional, loaded [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %Core.import_ref.ee66: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.074)]
// CHECK:STDOUT:   %Core.import_ref.45b: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None.type (%T.as_type.as.OptionalStorage.impl.None.type.68f) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None (constants.%T.as_type.as.OptionalStorage.impl.None.f6c)]
// CHECK:STDOUT:   %Core.import_ref.578: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some.type (%T.as_type.as.OptionalStorage.impl.Some.type.edf) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some (constants.%T.as_type.as.OptionalStorage.impl.Some.063)]
// CHECK:STDOUT:   %Core.import_ref.07d = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.331 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.7ea = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.ed4 = impl_witness_table (%Core.import_ref.ee66, %Core.import_ref.45b, %Core.import_ref.578, %Core.import_ref.07d, %Core.import_ref.331, %Core.import_ref.7ea), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.25a: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%Destroy.facet.2 (constants.%Destroy.facet.06d)]
// CHECK:STDOUT:   %Core.import_ref.2b6 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.f8f = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.05b: @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Has.type (%ptr.as.OptionalStorage.impl.Has.type.8ee) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Has (constants.%ptr.as.OptionalStorage.impl.Has.440)]
// CHECK:STDOUT:   %Core.import_ref.8f2: @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Get.type (%ptr.as.OptionalStorage.impl.Get.type.105) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Get (constants.%ptr.as.OptionalStorage.impl.Get.582)]
// CHECK:STDOUT:   %Core.import_ref.906 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.224 = impl_witness_table (%Core.import_ref.25a, %Core.import_ref.2b6, %Core.import_ref.f8f, %Core.import_ref.05b, %Core.import_ref.8f2, %Core.import_ref.906), @ptr.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.28e: @Optional.%Optional.Some.type (%Optional.Some.type.469) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.%Optional.Some (constants.%Optional.Some.dea)]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.import_ref.543: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.846) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.495)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.c18 = impl_witness_table (%Core.import_ref.543), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.14b: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.14d) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.d86)]
// CHECK:STDOUT:   %Copy.impl_witness_table.936 = impl_witness_table (%Core.import_ref.14b), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.Try: type = import_ref Core//prelude/try, Try, loaded [concrete = constants.%Try.type]
// CHECK:STDOUT:   %Core.import_ref.727 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.f64 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.39a: @Optional.as.Try.impl.%Optional.as.Try.impl.Branch.type (%Optional.as.Try.impl.Branch.type.591) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.Try.impl.%Optional.as.Try.impl.Branch (constants.%Optional.as.Try.impl.Branch.50b)]
// CHECK:STDOUT:   %Core.import_ref.086: @Optional.as.Try.impl.%Optional.as.Try.impl.FromBreak.type (%Optional.as.Try.impl.FromBreak.type.a4d) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.Try.impl.%Optional.as.Try.impl.FromBreak (constants.%Optional.as.Try.impl.FromBreak.cde)]
// CHECK:STDOUT:   %Try.impl_witness_table = impl_witness_table (%Core.import_ref.727, %Core.import_ref.f64, %Core.import_ref.39a, %Core.import_ref.086), @Optional.as.Try.impl [concrete]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.import_ref.c34: @Core.IntLiteral.as.ImplicitAs.impl.5f2.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.035) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.5f2.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.973)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.1c3 = impl_witness_table (%Core.import_ref.c34), @Core.IntLiteral.as.ImplicitAs.impl.5f2 [concrete]
// CHECK:STDOUT:   %Core.EqWith: %EqWith.type.f77 = import_ref Core//prelude/operators/comparison, EqWith, loaded [concrete = constants.%EqWith.generic]
// CHECK:STDOUT:   %Core.import_ref.dcb: @UInt.as.EqWith.impl.9a2.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.8ae) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.9a2.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.b74)]
// CHECK:STDOUT:   %Core.import_ref.fff = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.0bb = impl_witness_table (%Core.import_ref.dcb, %Core.import_ref.fff), @UInt.as.EqWith.impl.9a2 [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Deref.decl: %Deref.type = fn_decl @Deref [concrete = constants.%Deref] {
// CHECK:STDOUT:     %p.param_patt: %pattern_type.315 = value_param_pattern [concrete = constants.%p.param_patt]
// CHECK:STDOUT:     %p.patt: %pattern_type.315 = wrapper_binding_pattern p, %p.param_patt [concrete = constants.%p.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.270 = out_param_pattern [concrete = constants.%return.param_patt.0ad]
// CHECK:STDOUT:     %return.patt: %pattern_type.270 = return_slot_pattern %return.param_patt, %Optional.loc5_54 [concrete = constants.%return.patt.3ee]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Core.ref.loc5_37: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Optional.ref.loc5_41: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:     %i32.loc5_51: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %OptionalStorage.facet.loc5_54: %OptionalStorage.type = facet_value %i32.loc5_51, (constants.%OptionalStorage.impl_witness.bfa) [concrete = constants.%OptionalStorage.facet.7ee]
// CHECK:STDOUT:     %.loc5_54.3: %OptionalStorage.type = converted %i32.loc5_51, %OptionalStorage.facet.loc5_54 [concrete = constants.%OptionalStorage.facet.7ee]
// CHECK:STDOUT:     %Optional.loc5_54: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.7ee) [concrete = constants.%Optional.47e]
// CHECK:STDOUT:     %.loc5_54.4: Core.Form = init_form %Optional.loc5_54 [concrete = constants.%.575]
// CHECK:STDOUT:     %p.param: %Optional.140 = value_param call_param0
// CHECK:STDOUT:     %.loc5_31.1: type = splice_block %Optional.loc5_31 [concrete = constants.%Optional.140] {
// CHECK:STDOUT:       %Core.ref.loc5_13: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc5_17: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc5_27: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %ptr: type = ptr_type %i32.loc5_27 [concrete = constants.%ptr.a17]
// CHECK:STDOUT:       %OptionalStorage.facet.loc5_31: %OptionalStorage.type = facet_value %ptr, (constants.%OptionalStorage.impl_witness.7a6) [concrete = constants.%OptionalStorage.facet.78e]
// CHECK:STDOUT:       %.loc5_31.2: %OptionalStorage.type = converted %ptr, %OptionalStorage.facet.loc5_31 [concrete = constants.%OptionalStorage.facet.78e]
// CHECK:STDOUT:       %Optional.loc5_31: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.78e) [concrete = constants.%Optional.140]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: %Optional.140 = wrapper_binding p, %p.param
// CHECK:STDOUT:     %return.param: ref %Optional.47e = out_param call_param1
// CHECK:STDOUT:     %return: ref %Optional.47e = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc5_54.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc5_54.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Deref(%p.param: %Optional.140) -> out %return.param: %Optional.47e {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Core.ref.loc6: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %Optional.ref.loc6: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %i32.loc6: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %OptionalStorage.facet.loc6: %OptionalStorage.type = facet_value %i32.loc6, (constants.%OptionalStorage.impl_witness.bfa) [concrete = constants.%OptionalStorage.facet.7ee]
// CHECK:STDOUT:   %.loc6_27: %OptionalStorage.type = converted %i32.loc6, %OptionalStorage.facet.loc6 [concrete = constants.%OptionalStorage.facet.7ee]
// CHECK:STDOUT:   %Optional.loc6: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.7ee) [concrete = constants.%Optional.47e]
// CHECK:STDOUT:   %.loc6_28: %Optional.Some.type.e00 = specific_constant imports.%Core.import_ref.28e, @Optional(constants.%OptionalStorage.facet.7ee) [concrete = constants.%Optional.Some.e4d]
// CHECK:STDOUT:   %Some.ref: %Optional.Some.type.e00 = name_ref Some, %.loc6_28 [concrete = constants.%Optional.Some.e4d]
// CHECK:STDOUT:   %p.ref: %Optional.140 = name_ref p, %p
// CHECK:STDOUT:   %impl.elem2: %.ee8 = impl_witness_access constants.%Try.impl_witness.4ed, element2 [concrete = constants.%Optional.as.Try.impl.Branch.a42]
// CHECK:STDOUT:   %bound_method.loc6_37.1: <bound method> = bound_method %p.ref, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc6_37.1: <specific function> = specific_function %impl.elem2, @Optional.as.Try.impl.Branch(constants.%facet_value.add) [concrete = constants.%Optional.as.Try.impl.Branch.specific_fn]
// CHECK:STDOUT:   %bound_method.loc6_37.2: <bound method> = bound_method %p.ref, %specific_fn.loc6_37.1
// CHECK:STDOUT:   %.loc6_37.1: ref %ControlFlow.250 = temporary_storage
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.call: init %ControlFlow.250 to %.loc6_37.1 = call %bound_method.loc6_37.2(%p.ref)
// CHECK:STDOUT:   %.loc6_37.2: ref %ControlFlow.250 = temporary %.loc6_37.1, %Optional.as.Try.impl.Branch.call
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc6_37.1: %.1ac = impl_witness_access constants.%ImplicitAs.impl_witness.23c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.0ac]
// CHECK:STDOUT:   %bound_method.loc6_37.3: <bound method> = bound_method %int_1, %impl.elem0.loc6_37.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn.loc6_37.2: <specific function> = specific_function %impl.elem0.loc6_37.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc6_37.4: <bound method> = bound_method %int_1, %specific_fn.loc6_37.2 [concrete = constants.%bound_method.ea0]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u1 = call %bound_method.loc6_37.4(%int_1) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc6_37.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc6_37.4: %u1 = converted %int_1, %.loc6_37.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc6_37.5: ref %u1 = class_element_access %.loc6_37.2, element0
// CHECK:STDOUT:   %impl.elem0.loc6_37.2: %.f16 = impl_witness_access constants.%EqWith.impl_witness.eae, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.e1e]
// CHECK:STDOUT:   %bound_method.loc6_37.5: <bound method> = bound_method %.loc6_37.4, %impl.elem0.loc6_37.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc6_37.3: <specific function> = specific_function %impl.elem0.loc6_37.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.ddd]
// CHECK:STDOUT:   %bound_method.loc6_37.6: <bound method> = bound_method %.loc6_37.4, %specific_fn.loc6_37.3 [concrete = constants.%bound_method.3d7]
// CHECK:STDOUT:   %.loc6_37.6: %u1 = acquire_value %.loc6_37.5
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc6_37.6(%.loc6_37.4, %.loc6_37.6)
// CHECK:STDOUT:   %.loc6_37.7: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc6_37.8: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc6_37.7
// CHECK:STDOUT:   if %.loc6_37.8 br !.loc6_37.1 else br !.loc6_37.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc6_37.1:
// CHECK:STDOUT:   %.loc6_37.9: ref %.6ab = class_element_access %.loc6_37.2, element1
// CHECK:STDOUT:   %.loc6_37.10: ref %tuple.type.9fb = class_element_access %.loc6_37.9, element1
// CHECK:STDOUT:   %tuple.elem0.loc6_37.1: ref %empty_tuple.type = tuple_access %.loc6_37.10, element0
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %.loc6_37.11: %empty_tuple.type = converted %tuple.elem0.loc6_37.1, %empty_tuple [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %Try.facet: %Try.type = facet_value constants.%Optional.47e, (constants.%Try.impl_witness.ce3) [concrete = constants.%Try.facet.828]
// CHECK:STDOUT:   %.loc6_37.12: %Try.type = converted constants.%Optional.47e, %Try.facet [concrete = constants.%Try.facet.828]
// CHECK:STDOUT:   %impl.elem3: %.256 = impl_witness_access constants.%Try.impl_witness.ce3, element3 [concrete = constants.%Optional.as.Try.impl.FromBreak.e89]
// CHECK:STDOUT:   %specific_fn.loc6_37.4: <specific function> = specific_function %impl.elem3, @Optional.as.Try.impl.FromBreak(constants.%facet_value.32c) [concrete = constants.%Optional.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   %.loc5_54.1: ref %Optional.47e = splice_block %return.param {}
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.call: init %Optional.47e to %.loc5_54.1 = call %specific_fn.loc6_37.4(%.loc6_37.11)
// CHECK:STDOUT:   return %Optional.as.Try.impl.FromBreak.call to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc6_37.2:
// CHECK:STDOUT:   %.loc6_37.13: ref %.6ab = class_element_access %.loc6_37.2, element1
// CHECK:STDOUT:   %.loc6_37.14: ref %tuple.type.88e = class_element_access %.loc6_37.13, element0
// CHECK:STDOUT:   %tuple.elem0.loc6_37.2: ref %ptr.a17 = tuple_access %.loc6_37.14, element0
// CHECK:STDOUT:   %.loc6_37.15: %ptr.a17 = acquire_value %tuple.elem0.loc6_37.2
// CHECK:STDOUT:   %.loc6_34.1: ref %i32 = deref %.loc6_37.15
// CHECK:STDOUT:   %Optional.Some.specific_fn: <specific function> = specific_function %Some.ref, @Optional.Some(constants.%OptionalStorage.facet.7ee) [concrete = constants.%Optional.Some.specific_fn]
// CHECK:STDOUT:   %.loc5_54.2: ref %Optional.47e = splice_block %return.param {}
// CHECK:STDOUT:   %.loc6_34.2: %i32 = acquire_value %.loc6_34.1
// CHECK:STDOUT:   %Optional.Some.call: init %Optional.47e to %.loc5_54.2 = call %Optional.Some.specific_fn(%.loc6_34.2)
// CHECK:STDOUT:   return %Optional.Some.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc6_37.1(%self.param: ref %u1.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc6_37.2(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc6_37.3(%self.param: ref %tuple.type.88e) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc6_37.4(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc6_37.5(%self.param: ref %tuple.type.9fb) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc6_37.6(%self.param: ref %.6ab) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc6_37.7(%self.param: ref %struct_type.discriminant.payload.6be) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc6_37.8(%self.param: ref %ControlFlow.250) = "no_op";
// CHECK:STDOUT:
