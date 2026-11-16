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
  // CHECK:STDERR:        ╭─┤ fail_optional_in_result.carbon:[[@LINE+17]]:40
  // CHECK:STDERR: ->     │   return Core.Result(i32, i32).Success(o?);
  // CHECK:STDERR:        ·                                        ┳━
  // CHECK:STDERR:        ·                                        ┗━━┫ error: cannot implicitly convert
  // CHECK:STDERR:        ·                                        │  ┃        expression of type `()` to
  // CHECK:STDERR:        ·                                        │  ┃        `i32`
  // CHECK:STDERR:        ·                                        │  ┃        [ConversionFailure]
  // CHECK:STDERR:        ·                                        ╰────┤ type `()` does not implement
  // CHECK:STDERR:        ·                                             │ interface `Core.ImplicitAs(i32)`
  // CHECK:STDERR:        ·                                             │ [MissingImplInMemberAccessInContext]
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
  // CHECK:STDERR:        ╭─┤ fail_result_in_optional.carbon:[[@LINE+17]]:34
  // CHECK:STDERR: ->     │   return Core.Optional(i32).Some(r?);
  // CHECK:STDERR:        ·                                  ┳━
  // CHECK:STDERR:        ·                                  ┗━━┫ error: cannot implicitly convert
  // CHECK:STDERR:        ·                                  │  ┃        expression of type `i32` to `()`
  // CHECK:STDERR:        ·                                  │  ┃        [ConversionFailure]
  // CHECK:STDERR:        ·                                  ╰────┤ type `i32` does not implement interface
  // CHECK:STDERR:        ·                                       │ `Core.ImplicitAs(())`
  // CHECK:STDERR:        ·                                       │ [MissingImplInMemberAccessInContext]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/types/optional.carbon
  // CHECK:STDERR:        │   fn FromBreak(unused b: ()) -> Self { return Optional(T).None(); }
  // CHECK:STDERR:        ·                       ──┬──
  // CHECK:STDERR:        ·                         ╰──┤ initializing function parameter
  // CHECK:STDERR:        ·                            │ [InCallToFunctionParam]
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
  // CHECK:STDERR:        ╭─┤ fail_class_element.carbon:[[@LINE+49]]:34
  // CHECK:STDERR: ->     │   return Core.Optional(str).Some(s?);
  // CHECK:STDERR:        ·                                  ┳━
  // CHECK:STDERR:        ·                                  ┗━━┫ error: function returns incomplete type
  // CHECK:STDERR:        ·                                     ┃        `Core.ControlFlow(str, ())`
  // CHECK:STDERR:        ·                                     ┃        [IncompleteTypeInFunctionReturnType]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/try.carbon
  // CHECK:STDERR:        │ choice ControlFlow(C: type, B: type) {
  // CHECK:STDERR:        · ┬─────────────────────────────────────
  // CHECK:STDERR:        · ╰──┤ choice alternative payload type `str` is not trivially copyable and
  // CHECK:STDERR:        ·    │ destructible in this specific
  // CHECK:STDERR:        ·    │ [ChoicePayloadNotTrivialInSpecific]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/types/optional.carbon
  // CHECK:STDERR:        │   fn Branch(self) -> ControlFlow(T, ()) {
  // CHECK:STDERR:        ·                   ──────────┬──────────
  // CHECK:STDERR:        ·                             ╰──┤ return type declared here
  // CHECK:STDERR:        ·                                │ [IncompleteReturnTypeHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ {{.*}}/prelude/types/optional.carbon:73:14
  // CHECK:STDERR: ->     │       return ControlFlow(T, ()).Continue(self.Get());
  // CHECK:STDERR:        ·              ━━━━┳━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·                  ┗━━┫ error: unable to monomorphize specific `Core.Continue(())`
  // CHECK:STDERR:        ·                     ┃        [ResolvingSpecificHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/try.carbon
  // CHECK:STDERR:        │ choice ControlFlow(C: type, B: type) {
  // CHECK:STDERR:        · ┬─────────────────────────────────────
  // CHECK:STDERR:        · ╰──┤ choice alternative payload type `str` is not trivially copyable and
  // CHECK:STDERR:        ·    │ destructible in this specific
  // CHECK:STDERR:        ·    │ [ChoicePayloadNotTrivialInSpecific]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ {{.*}}/prelude/types/optional.carbon:75:12
  // CHECK:STDERR: ->     │     return ControlFlow(T, ()).Break(());
  // CHECK:STDERR:        ·            ━━━━━━━━━┳━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·                     ┗━━┫ error: unable to monomorphize specific `Core.Break(())`
  // CHECK:STDERR:        ·                        ┃        [ResolvingSpecificHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/try.carbon
  // CHECK:STDERR:        │ choice ControlFlow(C: type, B: type) {
  // CHECK:STDERR:        · ┬─────────────────────────────────────
  // CHECK:STDERR:        · ╰──┤ choice alternative payload type `str` is not trivially copyable and
  // CHECK:STDERR:        ·    │ destructible in this specific
  // CHECK:STDERR:        ·    │ [ChoicePayloadNotTrivialInSpecific]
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
// CHECK:STDOUT:   %T.220e40.1: %OptionalStorage.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.Some.type.63b: type = fn_type @Optional.Some, @Optional(%T.220e40.1) [symbolic]
// CHECK:STDOUT:   %Optional.Some.792: %Optional.Some.type.63b = struct_value () [symbolic]
// CHECK:STDOUT:   %facet_type.bd0: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %T.f84392.1: %facet_type.bd0 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.476: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%T.f84392.1) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.type.f27: type = fn_type @T.as_type.as.OptionalStorage.impl.Get, @T.as_type.as.OptionalStorage.impl(%T.f84392.1) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.e40: %T.as_type.as.OptionalStorage.impl.Get.type.f27 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.18e: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.f84392.1) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.463: %T.as_type.as.OptionalStorage.impl.Has.type.18e = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.type.292: type = fn_type @T.as_type.as.OptionalStorage.impl.Some, @T.as_type.as.OptionalStorage.impl(%T.f84392.1) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.ae9: %T.as_type.as.OptionalStorage.impl.Some.type.292 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.type.b57: type = fn_type @T.as_type.as.OptionalStorage.impl.None, @T.as_type.as.OptionalStorage.impl(%T.f84392.1) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.791: %T.as_type.as.OptionalStorage.impl.None.type.b57 = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.74b: <witness> = lookup_impl_witness %DefaultOptionalStorage.476, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.5f7: <witness> = lookup_impl_witness %DefaultOptionalStorage.476, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.34d: %Destroy.type = facet_value %DefaultOptionalStorage.476, (%SubobjectDestroy.lookup_impl_witness.74b, %DestroyImpl.lookup_impl_witness.5f7) [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Int.d4bbe0.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a5e, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.a1d: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.3c1: %Int.as.Copy.impl.Op.type.a1d = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.8af: <witness> = impl_witness imports.%Copy.impl_witness_table.f44, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value.521: %facet_type.bd0 = facet_value %i32, (%custom_witness.b80ef6.1, %DestroyImpl.impl_witness.077, %Copy.impl_witness.8af) [concrete]
// CHECK:STDOUT:   %Destroy.facet.046: %Destroy.type = facet_value %i32, (%custom_witness.b80ef6.1, %DestroyImpl.impl_witness.077) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.78c: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.1c4, @T.as_type.as.OptionalStorage.impl(%facet_value.521) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.072: %OptionalStorage.type = facet_value %i32, (%OptionalStorage.impl_witness.78c) [concrete]
// CHECK:STDOUT:   %Optional.561: type = class_type @Optional, @Optional(%OptionalStorage.facet.072) [concrete]
// CHECK:STDOUT:   %pattern_type.ac2: type = pattern_type %Optional.561 [concrete]
// CHECK:STDOUT:   %o.param_patt: %pattern_type.ac2 = value_param_pattern [concrete]
// CHECK:STDOUT:   %o.patt: %pattern_type.ac2 = wrapper_binding_pattern o, %o.param_patt [concrete]
// CHECK:STDOUT:   %.c86: Core.Form = init_form %Optional.561 [concrete]
// CHECK:STDOUT:   %return.param_patt.016: %pattern_type.ac2 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.2a5: %pattern_type.ac2 = return_slot_pattern %return.param_patt.016, %Optional.561 [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.Some.type.34d: type = fn_type @Optional.Some, @Optional(%OptionalStorage.facet.072) [concrete]
// CHECK:STDOUT:   %Optional.Some.5ca: %Optional.Some.type.34d = struct_value () [concrete]
// CHECK:STDOUT:   %Try.type: type = facet_type <@Try> [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %facet_type.c2f: type = facet_type <@OptionalStorage & @Destroy> [concrete]
// CHECK:STDOUT:   %T.220e40.2: %facet_type.c2f = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.type.171: type = fn_type @Optional.as.Try.impl.FromBreak, @Optional.as.Try.impl(%T.220e40.2) [symbolic]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.528: %Optional.as.Try.impl.FromBreak.type.171 = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.type.a55: type = fn_type @Optional.as.Try.impl.Branch, @Optional.as.Try.impl(%T.220e40.2) [symbolic]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.a1e: %Optional.as.Try.impl.Branch.type.a55 = struct_value () [symbolic]
// CHECK:STDOUT:   %tuple.type.9fb: type = tuple_type (%empty_tuple.type) [concrete]
// CHECK:STDOUT:   %facet_value.c81: %facet_type.c2f = facet_value %i32, (%OptionalStorage.impl_witness.78c, %custom_witness.b80ef6.1, %DestroyImpl.impl_witness.077) [concrete]
// CHECK:STDOUT:   %Try.impl_witness.430: <witness> = impl_witness imports.%Try.impl_witness_table, @Optional.as.Try.impl(%facet_value.c81) [concrete]
// CHECK:STDOUT:   %Try.facet: %Try.type = facet_value %Optional.561, (%Try.impl_witness.430) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.b8e: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type.3d6: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Try.facet) [concrete]
// CHECK:STDOUT:   %.56a: type = fn_type_with_self_type %Try.WithSelf.Branch.type.b8e, %Try.facet [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.type.737: type = fn_type @Optional.as.Try.impl.Branch, @Optional.as.Try.impl(%facet_value.c81) [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.9ec: %Optional.as.Try.impl.Branch.type.737 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.type.c1f: type = fn_type @Optional.as.Try.impl.FromBreak, @Optional.as.Try.impl(%facet_value.c81) [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.d3f: %Optional.as.Try.impl.FromBreak.type.c1f = struct_value () [concrete]
// CHECK:STDOUT:   %ControlFlow.23b: type = class_type @ControlFlow, @ControlFlow(%i32, %empty_tuple.type) [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.specific_fn: <specific function> = specific_function %Optional.as.Try.impl.Branch.9ec, @Optional.as.Try.impl.Branch(%facet_value.c81) [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %.1ec: type = custom_layout_type {size=4, align=4, .Continue@0: %tuple.type.294, .Break@0: %tuple.type.9fb} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.d8d: type = struct_type {.discriminant: %u1, .payload: %.1ec} [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.2a3: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.60e: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.51b: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.79a, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d15: %ImplicitAs.type.2a3 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.51b) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.cbf: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.d15) [concrete]
// CHECK:STDOUT:   %.c58: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.cbf, %ImplicitAs.facet.d15 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.470: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.470 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.470, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.47f: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3 [concrete]
// CHECK:STDOUT:   %EqWith.type.f77: type = generic_interface_type @EqWith [concrete]
// CHECK:STDOUT:   %EqWith.generic: %EqWith.type.f77 = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.ef7: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.11d: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.4ed(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.08c: %UInt.as.EqWith.impl.Equal.type.11d = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.975: <witness> = impl_witness imports.%EqWith.impl_witness_table.2b8, @UInt.as.EqWith.impl.4ed(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.3a7: %EqWith.type.ef7 = facet_value %u1, (%EqWith.impl_witness.975) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.1b0: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.3a7) [concrete]
// CHECK:STDOUT:   %.cc4: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.1b0, %EqWith.facet.3a7 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.824: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.4ed(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.d82: %UInt.as.EqWith.impl.Equal.type.824 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.d82 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.3ce: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.d82, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.87c: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.3ce [concrete]
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %.d97: type = fn_type_with_self_type %Try.WithSelf.FromBreak.type.3d6, %Try.facet [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.specific_fn: <specific function> = specific_function %Optional.as.Try.impl.FromBreak.d3f, @Optional.as.Try.impl.FromBreak(%facet_value.c81) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.7: type = fn_type @SubobjectDestroy.WithSelf.Op.loc5_35.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.7: %SubobjectDestroy.WithSelf.Op.type.6870fd.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.7: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.7), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.9: type = fn_type @SubobjectDestroy.WithSelf.Op.loc5_35.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.9: %SubobjectDestroy.WithSelf.Op.type.6870fd.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.f89: %SubobjectDestroy.type = facet_value %empty_tuple.type, (%custom_witness.b80ef6.9) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.674: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a5e, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.f89) [concrete]
// CHECK:STDOUT:   %Destroy.facet.867: %Destroy.type = facet_value %empty_tuple.type, (%custom_witness.b80ef6.9, %DestroyImpl.impl_witness.674) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.11: type = fn_type @SubobjectDestroy.WithSelf.Op.loc5_35.5 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.11: %SubobjectDestroy.WithSelf.Op.type.6870fd.11 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.11: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.11), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.9ed: %SubobjectDestroy.type = facet_value %.1ec, (%custom_witness.b80ef6.11) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.efb: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a5e, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.9ed) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c5f: %Destroy.type = facet_value %.1ec, (%custom_witness.b80ef6.11, %DestroyImpl.impl_witness.efb) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.b66: %SubobjectDestroy.type = facet_value %u1, (%custom_witness.b80ef6.7) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.1e5: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a5e, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.b66) [concrete]
// CHECK:STDOUT:   %Destroy.facet.42b: %Destroy.type = facet_value %u1, (%custom_witness.b80ef6.7, %DestroyImpl.impl_witness.1e5) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.13: type = fn_type @SubobjectDestroy.WithSelf.Op.loc5_35.7 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.13: %SubobjectDestroy.WithSelf.Op.type.6870fd.13 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.13: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.13), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.0a3: %SubobjectDestroy.type = facet_value %ControlFlow.23b, (%custom_witness.b80ef6.13) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.b6a: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a5e, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.0a3) [concrete]
// CHECK:STDOUT:   %Destroy.facet.10f: %Destroy.type = facet_value %ControlFlow.23b, (%custom_witness.b80ef6.13, %DestroyImpl.impl_witness.b6a) [concrete]
// CHECK:STDOUT:   %AddWith.type.2ef: type = generic_interface_type @AddWith [concrete]
// CHECK:STDOUT:   %AddWith.generic: %AddWith.type.2ef = struct_value () [concrete]
// CHECK:STDOUT:   %AddWith.type.195: type = facet_type <@AddWith, @AddWith(Core.IntLiteral)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.81c7d0.1: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.d4bbe0.1)> [symbolic]
// CHECK:STDOUT:   %U.f16: %ImplicitAs.type.81c7d0.1 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.ba6b2a.1: type = fn_type @Int.as.AddWith.impl.Op.2, @Int.as.AddWith.impl.f3c(%N, %U.f16) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.c699ec.1: %Int.as.AddWith.impl.Op.type.ba6b2a.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.ba6b2a.2: type = fn_type @Int.as.AddWith.impl.Op.3, @Int.as.AddWith.impl.f3c(%N, %U.f16) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.c699ec.2: %Int.as.AddWith.impl.Op.type.ba6b2a.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.6b0: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.d73: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.fc6: %ImplicitAs.type.6b0 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.d73) [concrete]
// CHECK:STDOUT:   %AddWith.impl_witness.84c: <witness> = impl_witness imports.%AddWith.impl_witness_table.b4f, @Int.as.AddWith.impl.f3c(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %AddWith.facet.b3b: %AddWith.type.195 = facet_value %i32, (%AddWith.impl_witness.84c) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.98c: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(Core.IntLiteral, %AddWith.facet.b3b) [concrete]
// CHECK:STDOUT:   %.e3c: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.98c, %AddWith.facet.b3b [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.b5eb5d.1: type = fn_type @Int.as.AddWith.impl.Op.3, @Int.as.AddWith.impl.f3c(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.6ce685.1: %Int.as.AddWith.impl.Op.type.b5eb5d.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.b5eb5d.2: type = fn_type @Int.as.AddWith.impl.Op.2, @Int.as.AddWith.impl.f3c(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.6ce685.2: %Int.as.AddWith.impl.Op.type.b5eb5d.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.187e55.1: <specific function> = specific_function %Int.as.AddWith.impl.Op.6ce685.2, @Int.as.AddWith.impl.Op.2(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.187e55.2: <specific function> = specific_function %Int.as.AddWith.impl.Op.6ce685.1, @Int.as.AddWith.impl.Op.3(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.58f: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %.33a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.58f, %ImplicitAs.facet.fc6 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.282: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.3bd: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8 [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %Optional.Some.specific_fn: <specific function> = specific_function %Optional.Some.5ca, @Optional.Some(%OptionalStorage.facet.072) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Optional = %Core.Optional
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     .Try = %Core.Try
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     .EqWith = %Core.EqWith
// CHECK:STDOUT:     .AddWith = %Core.AddWith
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Optional: %Optional.type = import_ref Core//prelude/types/optional, Optional, loaded [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %Core.import_ref.e6b: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.34d)]
// CHECK:STDOUT:   %Core.import_ref.66d: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None.type (%T.as_type.as.OptionalStorage.impl.None.type.b57) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None (constants.%T.as_type.as.OptionalStorage.impl.None.791)]
// CHECK:STDOUT:   %Core.import_ref.32c2: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some.type (%T.as_type.as.OptionalStorage.impl.Some.type.292) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some (constants.%T.as_type.as.OptionalStorage.impl.Some.ae9)]
// CHECK:STDOUT:   %Core.import_ref.801: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.18e) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.463)]
// CHECK:STDOUT:   %Core.import_ref.eec: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get.type (%T.as_type.as.OptionalStorage.impl.Get.type.f27) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get (constants.%T.as_type.as.OptionalStorage.impl.Get.e40)]
// CHECK:STDOUT:   %Core.import_ref.a6a = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.1c4 = impl_witness_table (%Core.import_ref.e6b, %Core.import_ref.66d, %Core.import_ref.32c2, %Core.import_ref.801, %Core.import_ref.eec, %Core.import_ref.a6a), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.9b4: @Optional.%Optional.Some.type (%Optional.Some.type.63b) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.%Optional.Some (constants.%Optional.Some.792)]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.import_ref.74d0: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a5e = impl_witness_table (%Core.import_ref.74d0), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.72f: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.a1d) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.3c1)]
// CHECK:STDOUT:   %Copy.impl_witness_table.f44 = impl_witness_table (%Core.import_ref.72f), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Core.Try: type = import_ref Core//prelude/try, Try, loaded [concrete = constants.%Try.type]
// CHECK:STDOUT:   %Core.import_ref.c113 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.f64 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.1ea: @Optional.as.Try.impl.%Optional.as.Try.impl.Branch.type (%Optional.as.Try.impl.Branch.type.a55) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.Try.impl.%Optional.as.Try.impl.Branch (constants.%Optional.as.Try.impl.Branch.a1e)]
// CHECK:STDOUT:   %Core.import_ref.c08: @Optional.as.Try.impl.%Optional.as.Try.impl.FromBreak.type (%Optional.as.Try.impl.FromBreak.type.171) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.Try.impl.%Optional.as.Try.impl.FromBreak (constants.%Optional.as.Try.impl.FromBreak.528)]
// CHECK:STDOUT:   %Try.impl_witness_table = impl_witness_table (%Core.import_ref.c113, %Core.import_ref.f64, %Core.import_ref.1ea, %Core.import_ref.c08), @Optional.as.Try.impl [concrete]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.import_ref.685: @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.60e)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.79a = impl_witness_table (%Core.import_ref.685), @Core.IntLiteral.as.ImplicitAs.impl.bd8 [concrete]
// CHECK:STDOUT:   %Core.EqWith: %EqWith.type.f77 = import_ref Core//prelude/operators/comparison, EqWith, loaded [concrete = constants.%EqWith.generic]
// CHECK:STDOUT:   %Core.import_ref.deb: @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.11d) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.08c)]
// CHECK:STDOUT:   %Core.import_ref.64b = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.2b8 = impl_witness_table (%Core.import_ref.deb, %Core.import_ref.64b), @UInt.as.EqWith.impl.4ed [concrete]
// CHECK:STDOUT:   %Core.AddWith: %AddWith.type.2ef = import_ref Core//prelude/operators/arithmetic, AddWith, loaded [concrete = constants.%AddWith.generic]
// CHECK:STDOUT:   %Core.import_ref.dcfa65.2 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.b13: @Int.as.AddWith.impl.f3c.%Int.as.AddWith.impl.Op.type.2 (%Int.as.AddWith.impl.Op.type.ba6b2a.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.f3c.%Int.as.AddWith.impl.Op.2 (constants.%Int.as.AddWith.impl.Op.c699ec.1)]
// CHECK:STDOUT:   %AddWith.impl_witness_table.b4f = impl_witness_table (%Core.import_ref.dcfa65.2, %Core.import_ref.b13), @Int.as.AddWith.impl.f3c [concrete]
// CHECK:STDOUT:   %Core.Op.a06: @Int.as.AddWith.impl.f3c.%Int.as.AddWith.impl.Op.type.1 (%Int.as.AddWith.impl.Op.type.ba6b2a.2) = import_ref Core//prelude/types/int, Op, loaded [symbolic = @Int.as.AddWith.impl.f3c.%Int.as.AddWith.impl.Op.1 (constants.%Int.as.AddWith.impl.Op.c699ec.2)]
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %o.param_patt: %pattern_type.ac2 = value_param_pattern [concrete = constants.%o.param_patt]
// CHECK:STDOUT:     %o.patt: %pattern_type.ac2 = wrapper_binding_pattern o, %o.param_patt [concrete = constants.%o.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.ac2 = out_param_pattern [concrete = constants.%return.param_patt.016]
// CHECK:STDOUT:     %return.patt: %pattern_type.ac2 = return_slot_pattern %return.param_patt, %Optional.loc4_49 [concrete = constants.%return.patt.2a5]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Core.ref.loc4_32: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Optional.ref.loc4_36: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:     %i32.loc4_46: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %OptionalStorage.facet.loc4_49: %OptionalStorage.type = facet_value %i32.loc4_46, (constants.%OptionalStorage.impl_witness.78c) [concrete = constants.%OptionalStorage.facet.072]
// CHECK:STDOUT:     %.loc4_49.3: %OptionalStorage.type = converted %i32.loc4_46, %OptionalStorage.facet.loc4_49 [concrete = constants.%OptionalStorage.facet.072]
// CHECK:STDOUT:     %Optional.loc4_49: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.072) [concrete = constants.%Optional.561]
// CHECK:STDOUT:     %.loc4_49.4: Core.Form = init_form %Optional.loc4_49 [concrete = constants.%.c86]
// CHECK:STDOUT:     %o.param: %Optional.561 = value_param call_param0
// CHECK:STDOUT:     %.loc4_26.1: type = splice_block %Optional.loc4_26 [concrete = constants.%Optional.561] {
// CHECK:STDOUT:       %Core.ref.loc4_9: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc4_13: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc4_23: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %OptionalStorage.facet.loc4_26: %OptionalStorage.type = facet_value %i32.loc4_23, (constants.%OptionalStorage.impl_witness.78c) [concrete = constants.%OptionalStorage.facet.072]
// CHECK:STDOUT:       %.loc4_26.2: %OptionalStorage.type = converted %i32.loc4_23, %OptionalStorage.facet.loc4_26 [concrete = constants.%OptionalStorage.facet.072]
// CHECK:STDOUT:       %Optional.loc4_26: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.072) [concrete = constants.%Optional.561]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %o: %Optional.561 = wrapper_binding o, %o.param
// CHECK:STDOUT:     %return.param: ref %Optional.561 = out_param call_param1
// CHECK:STDOUT:     %return: ref %Optional.561 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc4(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%o.param: %Optional.561) -> out %return.param: %Optional.561 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Core.ref.loc5: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %Optional.ref.loc5: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %i32.loc5: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %OptionalStorage.facet.loc5_27: %OptionalStorage.type = facet_value %i32.loc5, (constants.%OptionalStorage.impl_witness.78c) [concrete = constants.%OptionalStorage.facet.072]
// CHECK:STDOUT:   %.loc5_27: %OptionalStorage.type = converted %i32.loc5, %OptionalStorage.facet.loc5_27 [concrete = constants.%OptionalStorage.facet.072]
// CHECK:STDOUT:   %Optional.loc5: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.072) [concrete = constants.%Optional.561]
// CHECK:STDOUT:   %.loc5_28: %Optional.Some.type.34d = specific_constant imports.%Core.import_ref.9b4, @Optional(constants.%OptionalStorage.facet.072) [concrete = constants.%Optional.Some.5ca]
// CHECK:STDOUT:   %Some.ref: %Optional.Some.type.34d = name_ref Some, %.loc5_28 [concrete = constants.%Optional.Some.5ca]
// CHECK:STDOUT:   %o.ref: %Optional.561 = name_ref o, %o
// CHECK:STDOUT:   %impl.elem2: %.56a = impl_witness_access constants.%Try.impl_witness.430, element2 [concrete = constants.%Optional.as.Try.impl.Branch.9ec]
// CHECK:STDOUT:   %bound_method.loc5_35.1: <bound method> = bound_method %o.ref, %impl.elem2
// CHECK:STDOUT:   %facet_value.loc5_35.1: %facet_type.c2f = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.78c, constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.077) [concrete = constants.%facet_value.c81]
// CHECK:STDOUT:   %.loc5_35.1: %facet_type.c2f = converted constants.%i32, %facet_value.loc5_35.1 [concrete = constants.%facet_value.c81]
// CHECK:STDOUT:   %facet_value.loc5_35.2: %facet_type.c2f = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.78c, constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.077) [concrete = constants.%facet_value.c81]
// CHECK:STDOUT:   %.loc5_35.2: %facet_type.c2f = converted constants.%i32, %facet_value.loc5_35.2 [concrete = constants.%facet_value.c81]
// CHECK:STDOUT:   %specific_fn.loc5_35.1: <specific function> = specific_function %impl.elem2, @Optional.as.Try.impl.Branch(constants.%facet_value.c81) [concrete = constants.%Optional.as.Try.impl.Branch.specific_fn]
// CHECK:STDOUT:   %bound_method.loc5_35.2: <bound method> = bound_method %o.ref, %specific_fn.loc5_35.1
// CHECK:STDOUT:   %.loc5_35.3: ref %ControlFlow.23b = temporary_storage
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.call: init %ControlFlow.23b to %.loc5_35.3 = call %bound_method.loc5_35.2(%o.ref)
// CHECK:STDOUT:   %.loc5_35.4: ref %ControlFlow.23b = temporary %.loc5_35.3, %Optional.as.Try.impl.Branch.call
// CHECK:STDOUT:   %int_1.loc5_35: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc5_35.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc5_35.3: <bound method> = bound_method %int_1.loc5_35, %impl.elem0.loc5_35.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143]
// CHECK:STDOUT:   %specific_fn.loc5_35.2: <specific function> = specific_function %impl.elem0.loc5_35.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc5_35.4: <bound method> = bound_method %int_1.loc5_35, %specific_fn.loc5_35.2 [concrete = constants.%bound_method.47f]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc5_35: init %u1 = call %bound_method.loc5_35.4(%int_1.loc5_35) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc5_35.5: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc5_35 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc5_35.6: %u1 = converted %int_1.loc5_35, %.loc5_35.5 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc5_35.7: ref %u1 = class_element_access %.loc5_35.4, element0
// CHECK:STDOUT:   %impl.elem0.loc5_35.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc5_35.5: <bound method> = bound_method %.loc5_35.6, %impl.elem0.loc5_35.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc5_35.3: <specific function> = specific_function %impl.elem0.loc5_35.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc5_35.6: <bound method> = bound_method %.loc5_35.6, %specific_fn.loc5_35.3 [concrete = constants.%bound_method.87c]
// CHECK:STDOUT:   %.loc5_35.8: %u1 = acquire_value %.loc5_35.7
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc5_35.6(%.loc5_35.6, %.loc5_35.8)
// CHECK:STDOUT:   %.loc5_35.9: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc5_35.10: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc5_35.9
// CHECK:STDOUT:   if %.loc5_35.10 br !.loc5_35.1 else br !.loc5_35.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc5_35.1:
// CHECK:STDOUT:   %.loc5_35.11: ref %.1ec = class_element_access %.loc5_35.4, element1
// CHECK:STDOUT:   %.loc5_35.12: ref %tuple.type.9fb = class_element_access %.loc5_35.11, element1
// CHECK:STDOUT:   %tuple.elem0.loc5_35.1: ref %empty_tuple.type = tuple_access %.loc5_35.12, element0
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %.loc5_35.13: %empty_tuple.type = converted %tuple.elem0.loc5_35.1, %empty_tuple [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %Try.facet: %Try.type = facet_value constants.%Optional.561, (constants.%Try.impl_witness.430) [concrete = constants.%Try.facet]
// CHECK:STDOUT:   %.loc5_35.14: %Try.type = converted constants.%Optional.561, %Try.facet [concrete = constants.%Try.facet]
// CHECK:STDOUT:   %impl.elem3: %.d97 = impl_witness_access constants.%Try.impl_witness.430, element3 [concrete = constants.%Optional.as.Try.impl.FromBreak.d3f]
// CHECK:STDOUT:   %specific_fn.loc5_35.4: <specific function> = specific_function %impl.elem3, @Optional.as.Try.impl.FromBreak(constants.%facet_value.c81) [concrete = constants.%Optional.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   %.loc4_49.1: ref %Optional.561 = splice_block %return.param {}
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.call: init %Optional.561 to %.loc4_49.1 = call %specific_fn.loc5_35.4(%.loc5_35.13)
// CHECK:STDOUT:   %Destroy.facet.loc5_35.1: %Destroy.type = facet_value constants.%ControlFlow.23b, (constants.%custom_witness.b80ef6.13, constants.%DestroyImpl.impl_witness.b6a) [concrete = constants.%Destroy.facet.10f]
// CHECK:STDOUT:   %.loc5_35.15: %Destroy.type = converted constants.%ControlFlow.23b, %Destroy.facet.loc5_35.1 [concrete = constants.%Destroy.facet.10f]
// CHECK:STDOUT:   %Destroy.facet.loc5_35.2: %Destroy.type = facet_value constants.%ControlFlow.23b, (constants.%custom_witness.b80ef6.13, constants.%DestroyImpl.impl_witness.b6a) [concrete = constants.%Destroy.facet.10f]
// CHECK:STDOUT:   %.loc5_35.16: %Destroy.type = converted constants.%ControlFlow.23b, %Destroy.facet.loc5_35.2 [concrete = constants.%Destroy.facet.10f]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc5_35.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc5_35.4)
// CHECK:STDOUT:   return %Optional.as.Try.impl.FromBreak.call to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc5_35.2:
// CHECK:STDOUT:   %.loc5_35.17: ref %.1ec = class_element_access %.loc5_35.4, element1
// CHECK:STDOUT:   %.loc5_35.18: ref %tuple.type.294 = class_element_access %.loc5_35.17, element0
// CHECK:STDOUT:   %tuple.elem0.loc5_35.2: ref %i32 = tuple_access %.loc5_35.18, element0
// CHECK:STDOUT:   %.loc5_35.19: %i32 = acquire_value %tuple.elem0.loc5_35.2
// CHECK:STDOUT:   %int_1.loc5_39: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem1: %.e3c = impl_witness_access constants.%AddWith.impl_witness.84c, element1 [concrete = constants.%Int.as.AddWith.impl.Op.6ce685.2]
// CHECK:STDOUT:   %bound_method.loc5_37.1: <bound method> = bound_method %.loc5_35.19, %impl.elem1
// CHECK:STDOUT:   %specific_fn.loc5_37: <specific function> = specific_function %impl.elem1, @Int.as.AddWith.impl.Op.2(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.187e55.1]
// CHECK:STDOUT:   %bound_method.loc5_37.2: <bound method> = bound_method %.loc5_35.19, %specific_fn.loc5_37
// CHECK:STDOUT:   %.loc5_37.1: %Int.as.AddWith.impl.Op.type.b5eb5d.1 = specific_constant imports.%Core.Op.a06, @Int.as.AddWith.impl.f3c(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%Int.as.AddWith.impl.Op.6ce685.1]
// CHECK:STDOUT:   %Op.ref: %Int.as.AddWith.impl.Op.type.b5eb5d.1 = name_ref Op, %.loc5_37.1 [concrete = constants.%Int.as.AddWith.impl.Op.6ce685.1]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.bound: <bound method> = bound_method %.loc5_35.19, %Op.ref
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn: <specific function> = specific_function %Op.ref, @Int.as.AddWith.impl.Op.3(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.187e55.2]
// CHECK:STDOUT:   %bound_method.loc5_37.3: <bound method> = bound_method %.loc5_35.19, %Int.as.AddWith.impl.Op.specific_fn
// CHECK:STDOUT:   %impl.elem0.loc5_39: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc5_39.1: <bound method> = bound_method %int_1.loc5_39, %impl.elem0.loc5_39 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.282]
// CHECK:STDOUT:   %specific_fn.loc5_39: <specific function> = specific_function %impl.elem0.loc5_39, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc5_39.2: <bound method> = bound_method %int_1.loc5_39, %specific_fn.loc5_39 [concrete = constants.%bound_method.3bd]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc5_39: init %i32 = call %bound_method.loc5_39.2(%int_1.loc5_39) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc5_39.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc5_39 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc5_39.2: %i32 = converted %int_1.loc5_39, %.loc5_39.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call: init %i32 = call %bound_method.loc5_37.3(%.loc5_35.19, %.loc5_39.2)
// CHECK:STDOUT:   %OptionalStorage.facet.loc5_40.1: %OptionalStorage.type = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.78c) [concrete = constants.%OptionalStorage.facet.072]
// CHECK:STDOUT:   %.loc5_40.1: %OptionalStorage.type = converted constants.%i32, %OptionalStorage.facet.loc5_40.1 [concrete = constants.%OptionalStorage.facet.072]
// CHECK:STDOUT:   %OptionalStorage.facet.loc5_40.2: %OptionalStorage.type = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.78c) [concrete = constants.%OptionalStorage.facet.072]
// CHECK:STDOUT:   %.loc5_40.2: %OptionalStorage.type = converted constants.%i32, %OptionalStorage.facet.loc5_40.2 [concrete = constants.%OptionalStorage.facet.072]
// CHECK:STDOUT:   %Optional.Some.specific_fn: <specific function> = specific_function %Some.ref, @Optional.Some(constants.%OptionalStorage.facet.072) [concrete = constants.%Optional.Some.specific_fn]
// CHECK:STDOUT:   %.loc4_49.2: ref %Optional.561 = splice_block %return.param {}
// CHECK:STDOUT:   %.loc5_37.2: %i32 = value_of_initializer %Int.as.AddWith.impl.Op.call
// CHECK:STDOUT:   %.loc5_37.3: %i32 = converted %Int.as.AddWith.impl.Op.call, %.loc5_37.2
// CHECK:STDOUT:   %Optional.Some.call: init %Optional.561 to %.loc4_49.2 = call %Optional.Some.specific_fn(%.loc5_37.3)
// CHECK:STDOUT:   %Destroy.facet.loc5_35.3: %Destroy.type = facet_value constants.%ControlFlow.23b, (constants.%custom_witness.b80ef6.13, constants.%DestroyImpl.impl_witness.b6a) [concrete = constants.%Destroy.facet.10f]
// CHECK:STDOUT:   %.loc5_35.20: %Destroy.type = converted constants.%ControlFlow.23b, %Destroy.facet.loc5_35.3 [concrete = constants.%Destroy.facet.10f]
// CHECK:STDOUT:   %Destroy.facet.loc5_35.4: %Destroy.type = facet_value constants.%ControlFlow.23b, (constants.%custom_witness.b80ef6.13, constants.%DestroyImpl.impl_witness.b6a) [concrete = constants.%Destroy.facet.10f]
// CHECK:STDOUT:   %.loc5_35.21: %Destroy.type = converted constants.%ControlFlow.23b, %Destroy.facet.loc5_35.4 [concrete = constants.%Destroy.facet.10f]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc5_35.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc5_35.4)
// CHECK:STDOUT:   return %Optional.Some.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc5_35.1(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc5_35.2(%self.param: ref %tuple.type.294) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %tuple.elem0: ref %i32 = tuple_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc5_35.1: %Destroy.type = facet_value constants.%i32, (constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.077) [concrete = constants.%Destroy.facet.046]
// CHECK:STDOUT:   %.loc5_35.1: %Destroy.type = converted constants.%i32, %Destroy.facet.loc5_35.1 [concrete = constants.%Destroy.facet.046]
// CHECK:STDOUT:   %Destroy.facet.loc5_35.2: %Destroy.type = facet_value constants.%i32, (constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.077) [concrete = constants.%Destroy.facet.046]
// CHECK:STDOUT:   %.loc5_35.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc5_35.2 [concrete = constants.%Destroy.facet.046]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%tuple.elem0)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc5_35.3(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc5_35.4(%self.param: ref %tuple.type.9fb) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %tuple.elem0: ref %empty_tuple.type = tuple_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc5_35.1: %Destroy.type = facet_value constants.%empty_tuple.type, (constants.%custom_witness.b80ef6.9, constants.%DestroyImpl.impl_witness.674) [concrete = constants.%Destroy.facet.867]
// CHECK:STDOUT:   %.loc5_35.1: %Destroy.type = converted constants.%empty_tuple.type, %Destroy.facet.loc5_35.1 [concrete = constants.%Destroy.facet.867]
// CHECK:STDOUT:   %Destroy.facet.loc5_35.2: %Destroy.type = facet_value constants.%empty_tuple.type, (constants.%custom_witness.b80ef6.9, constants.%DestroyImpl.impl_witness.674) [concrete = constants.%Destroy.facet.867]
// CHECK:STDOUT:   %.loc5_35.2: %Destroy.type = converted constants.%empty_tuple.type, %Destroy.facet.loc5_35.2 [concrete = constants.%Destroy.facet.867]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%tuple.elem0)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc5_35.5(%self.param: ref %.1ec) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc5_35.6(%self.param: ref %struct_type.discriminant.payload.d8d) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc5_35.1: ref %.1ec = struct_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc5_35.1: %Destroy.type = facet_value constants.%.1ec, (constants.%custom_witness.b80ef6.11, constants.%DestroyImpl.impl_witness.efb) [concrete = constants.%Destroy.facet.c5f]
// CHECK:STDOUT:   %.loc5_35.2: %Destroy.type = converted constants.%.1ec, %Destroy.facet.loc5_35.1 [concrete = constants.%Destroy.facet.c5f]
// CHECK:STDOUT:   %Destroy.facet.loc5_35.2: %Destroy.type = facet_value constants.%.1ec, (constants.%custom_witness.b80ef6.11, constants.%DestroyImpl.impl_witness.efb) [concrete = constants.%Destroy.facet.c5f]
// CHECK:STDOUT:   %.loc5_35.3: %Destroy.type = converted constants.%.1ec, %Destroy.facet.loc5_35.2 [concrete = constants.%Destroy.facet.c5f]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc5_35.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc5_35.1)
// CHECK:STDOUT:   %.loc5_35.4: ref %u1 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc5_35.3: %Destroy.type = facet_value constants.%u1, (constants.%custom_witness.b80ef6.7, constants.%DestroyImpl.impl_witness.1e5) [concrete = constants.%Destroy.facet.42b]
// CHECK:STDOUT:   %.loc5_35.5: %Destroy.type = converted constants.%u1, %Destroy.facet.loc5_35.3 [concrete = constants.%Destroy.facet.42b]
// CHECK:STDOUT:   %Destroy.facet.loc5_35.4: %Destroy.type = facet_value constants.%u1, (constants.%custom_witness.b80ef6.7, constants.%DestroyImpl.impl_witness.1e5) [concrete = constants.%Destroy.facet.42b]
// CHECK:STDOUT:   %.loc5_35.6: %Destroy.type = converted constants.%u1, %Destroy.facet.loc5_35.4 [concrete = constants.%Destroy.facet.42b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc5_35.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc5_35.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc5_35.7(%self.param: ref %ControlFlow.23b) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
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
// CHECK:STDOUT:   %T.220e40.1: %OptionalStorage.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.Some.type.63b: type = fn_type @Optional.Some, @Optional(%T.220e40.1) [symbolic]
// CHECK:STDOUT:   %Optional.Some.792: %Optional.Some.type.63b = struct_value () [symbolic]
// CHECK:STDOUT:   %facet_type.bd0: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %T.f84392.1: %facet_type.bd0 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.476: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%T.f84392.1) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.type.292: type = fn_type @T.as_type.as.OptionalStorage.impl.Some, @T.as_type.as.OptionalStorage.impl(%T.f84392.1) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.ae9: %T.as_type.as.OptionalStorage.impl.Some.type.292 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.type.b57: type = fn_type @T.as_type.as.OptionalStorage.impl.None, @T.as_type.as.OptionalStorage.impl(%T.f84392.1) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.791: %T.as_type.as.OptionalStorage.impl.None.type.b57 = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.74b: <witness> = lookup_impl_witness %DefaultOptionalStorage.476, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.5f7: <witness> = lookup_impl_witness %DefaultOptionalStorage.476, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.34d: %Destroy.type = facet_value %DefaultOptionalStorage.476, (%SubobjectDestroy.lookup_impl_witness.74b, %DestroyImpl.lookup_impl_witness.5f7) [symbolic]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %ptr.e8f: type = ptr_type %T.67d [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.61e: <witness> = lookup_impl_witness %ptr.e8f, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.18b: <witness> = lookup_impl_witness %ptr.e8f, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.5f3: %Destroy.type = facet_value %ptr.e8f, (%SubobjectDestroy.lookup_impl_witness.61e, %DestroyImpl.lookup_impl_witness.18b) [symbolic]
// CHECK:STDOUT:   %MaybeUnformed.dac: type = class_type @MaybeUnformed, @MaybeUnformed(%Destroy.facet.5f3) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Get.type.790: type = fn_type @ptr.as.OptionalStorage.impl.Get, @ptr.as.OptionalStorage.impl(%T.67d) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Get.50b: %ptr.as.OptionalStorage.impl.Get.type.790 = struct_value () [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Has.type.be6: type = fn_type @ptr.as.OptionalStorage.impl.Has, @ptr.as.OptionalStorage.impl(%T.67d) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Has.bff: %ptr.as.OptionalStorage.impl.Has.type.be6 = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.b24: <witness> = lookup_impl_witness %MaybeUnformed.dac, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.9d7: <witness> = lookup_impl_witness %MaybeUnformed.dac, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.3db: %Destroy.type = facet_value %MaybeUnformed.dac, (%SubobjectDestroy.lookup_impl_witness.b24, %DestroyImpl.lookup_impl_witness.9d7) [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.d4d: %SubobjectDestroy.type = facet_value %ptr.a17, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.b8f: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a5e, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.d4d) [concrete]
// CHECK:STDOUT:   %Destroy.facet.553: %Destroy.type = facet_value %ptr.a17, (%custom_witness.b80ef6.1, %DestroyImpl.impl_witness.b8f) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.d72: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.110, @ptr.as.OptionalStorage.impl(%i32) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.3c0: %OptionalStorage.type = facet_value %ptr.a17, (%OptionalStorage.impl_witness.d72) [concrete]
// CHECK:STDOUT:   %Optional.785: type = class_type @Optional, @Optional(%OptionalStorage.facet.3c0) [concrete]
// CHECK:STDOUT:   %pattern_type.f33: type = pattern_type %Optional.785 [concrete]
// CHECK:STDOUT:   %p.param_patt: %pattern_type.f33 = value_param_pattern [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type.f33 = wrapper_binding_pattern p, %p.param_patt [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc5 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.4: %SubobjectDestroy.WithSelf.Op.type.6870fd.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a5e, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.a1d: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.3c1: %Int.as.Copy.impl.Op.type.a1d = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.8af: <witness> = impl_witness imports.%Copy.impl_witness_table.f44, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value.521: %facet_type.bd0 = facet_value %i32, (%custom_witness.b80ef6.4, %DestroyImpl.impl_witness.077, %Copy.impl_witness.8af) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.78c: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.1c4, @T.as_type.as.OptionalStorage.impl(%facet_value.521) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.072: %OptionalStorage.type = facet_value %i32, (%OptionalStorage.impl_witness.78c) [concrete]
// CHECK:STDOUT:   %Optional.561: type = class_type @Optional, @Optional(%OptionalStorage.facet.072) [concrete]
// CHECK:STDOUT:   %.c86: Core.Form = init_form %Optional.561 [concrete]
// CHECK:STDOUT:   %pattern_type.ac2: type = pattern_type %Optional.561 [concrete]
// CHECK:STDOUT:   %return.param_patt.016: %pattern_type.ac2 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.2a5: %pattern_type.ac2 = return_slot_pattern %return.param_patt.016, %Optional.561 [concrete]
// CHECK:STDOUT:   %Deref.type: type = fn_type @Deref [concrete]
// CHECK:STDOUT:   %Deref: %Deref.type = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.Some.type.34d: type = fn_type @Optional.Some, @Optional(%OptionalStorage.facet.072) [concrete]
// CHECK:STDOUT:   %Optional.Some.5ca: %Optional.Some.type.34d = struct_value () [concrete]
// CHECK:STDOUT:   %Try.type: type = facet_type <@Try> [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %facet_type.c2f: type = facet_type <@OptionalStorage & @Destroy> [concrete]
// CHECK:STDOUT:   %T.220e40.2: %facet_type.c2f = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.type.171: type = fn_type @Optional.as.Try.impl.FromBreak, @Optional.as.Try.impl(%T.220e40.2) [symbolic]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.528: %Optional.as.Try.impl.FromBreak.type.171 = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.type.a55: type = fn_type @Optional.as.Try.impl.Branch, @Optional.as.Try.impl(%T.220e40.2) [symbolic]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.a1e: %Optional.as.Try.impl.Branch.type.a55 = struct_value () [symbolic]
// CHECK:STDOUT:   %tuple.type.9fb: type = tuple_type (%empty_tuple.type) [concrete]
// CHECK:STDOUT:   %facet_value.c81: %facet_type.c2f = facet_value %i32, (%OptionalStorage.impl_witness.78c, %custom_witness.b80ef6.4, %DestroyImpl.impl_witness.077) [concrete]
// CHECK:STDOUT:   %Try.impl_witness.430: <witness> = impl_witness imports.%Try.impl_witness_table, @Optional.as.Try.impl(%facet_value.c81) [concrete]
// CHECK:STDOUT:   %facet_value.8eb: %facet_type.c2f = facet_value %ptr.a17, (%OptionalStorage.impl_witness.d72, %custom_witness.b80ef6.1, %DestroyImpl.impl_witness.b8f) [concrete]
// CHECK:STDOUT:   %Try.impl_witness.ba5: <witness> = impl_witness imports.%Try.impl_witness_table, @Optional.as.Try.impl(%facet_value.8eb) [concrete]
// CHECK:STDOUT:   %Try.facet.7a9: %Try.type = facet_value %Optional.785, (%Try.impl_witness.ba5) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.eaa: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet.7a9) [concrete]
// CHECK:STDOUT:   %.231: type = fn_type_with_self_type %Try.WithSelf.Branch.type.eaa, %Try.facet.7a9 [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.type.634: type = fn_type @Optional.as.Try.impl.Branch, @Optional.as.Try.impl(%facet_value.8eb) [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.2b4: %Optional.as.Try.impl.Branch.type.634 = struct_value () [concrete]
// CHECK:STDOUT:   %ControlFlow.250: type = class_type @ControlFlow, @ControlFlow(%ptr.a17, %empty_tuple.type) [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.specific_fn: <specific function> = specific_function %Optional.as.Try.impl.Branch.2b4, @Optional.as.Try.impl.Branch(%facet_value.8eb) [concrete]
// CHECK:STDOUT:   %tuple.type.88e: type = tuple_type (%ptr.a17) [concrete]
// CHECK:STDOUT:   %.6ab: type = custom_layout_type {size=8, align=8, .Continue@0: %tuple.type.88e, .Break@0: %tuple.type.9fb} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.6be: type = struct_type {.discriminant: %u1, .payload: %.6ab} [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.2a3: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.60e: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.51b: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.79a, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.2a3 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.51b) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.cbf: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.c58: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.cbf, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.470: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.470 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.470, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.47f: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %EqWith.type.f77: type = generic_interface_type @EqWith [concrete]
// CHECK:STDOUT:   %EqWith.generic: %EqWith.type.f77 = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.ef7: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.11d: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.4ed(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.08c: %UInt.as.EqWith.impl.Equal.type.11d = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.975: <witness> = impl_witness imports.%EqWith.impl_witness_table.2b8, @UInt.as.EqWith.impl.4ed(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.3a7: %EqWith.type.ef7 = facet_value %u1, (%EqWith.impl_witness.975) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.1b0: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.3a7) [concrete]
// CHECK:STDOUT:   %.cc4: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.1b0, %EqWith.facet.3a7 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.824: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.4ed(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.d82: %UInt.as.EqWith.impl.Equal.type.824 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.d82 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.3ce: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.d82, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.87c: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.3ce [concrete]
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %Try.facet.edc: %Try.type = facet_value %Optional.561, (%Try.impl_witness.430) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type.3d6: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Try.facet.edc) [concrete]
// CHECK:STDOUT:   %.d97: type = fn_type_with_self_type %Try.WithSelf.FromBreak.type.3d6, %Try.facet.edc [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.type.c1f: type = fn_type @Optional.as.Try.impl.FromBreak, @Optional.as.Try.impl(%facet_value.c81) [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.d3f: %Optional.as.Try.impl.FromBreak.type.c1f = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.specific_fn: <specific function> = specific_function %Optional.as.Try.impl.FromBreak.d3f, @Optional.as.Try.impl.FromBreak(%facet_value.c81) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.10: type = fn_type @SubobjectDestroy.WithSelf.Op.loc6_37.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.10: %SubobjectDestroy.WithSelf.Op.type.6870fd.10 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.10: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.10), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.12: type = fn_type @SubobjectDestroy.WithSelf.Op.loc6_37.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.12: %SubobjectDestroy.WithSelf.Op.type.6870fd.12 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.12: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.12), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.f89: %SubobjectDestroy.type = facet_value %empty_tuple.type, (%custom_witness.b80ef6.12) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.674: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a5e, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.f89) [concrete]
// CHECK:STDOUT:   %Destroy.facet.867: %Destroy.type = facet_value %empty_tuple.type, (%custom_witness.b80ef6.12, %DestroyImpl.impl_witness.674) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.14: type = fn_type @SubobjectDestroy.WithSelf.Op.loc6_37.5 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.14: %SubobjectDestroy.WithSelf.Op.type.6870fd.14 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.14: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.14), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.c4c: %SubobjectDestroy.type = facet_value %.6ab, (%custom_witness.b80ef6.14) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.a94: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a5e, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.c4c) [concrete]
// CHECK:STDOUT:   %Destroy.facet.6ff: %Destroy.type = facet_value %.6ab, (%custom_witness.b80ef6.14, %DestroyImpl.impl_witness.a94) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.b66: %SubobjectDestroy.type = facet_value %u1, (%custom_witness.b80ef6.10) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.1e5: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a5e, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.b66) [concrete]
// CHECK:STDOUT:   %Destroy.facet.42b: %Destroy.type = facet_value %u1, (%custom_witness.b80ef6.10, %DestroyImpl.impl_witness.1e5) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.16: type = fn_type @SubobjectDestroy.WithSelf.Op.loc6_37.7 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.16: %SubobjectDestroy.WithSelf.Op.type.6870fd.16 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.16: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.16), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.b4c: %SubobjectDestroy.type = facet_value %ControlFlow.250, (%custom_witness.b80ef6.16) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.30d: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a5e, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.b4c) [concrete]
// CHECK:STDOUT:   %Destroy.facet.af8: %Destroy.type = facet_value %ControlFlow.250, (%custom_witness.b80ef6.16, %DestroyImpl.impl_witness.30d) [concrete]
// CHECK:STDOUT:   %Optional.Some.specific_fn: <specific function> = specific_function %Optional.Some.5ca, @Optional.Some(%OptionalStorage.facet.072) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Optional = %Core.Optional
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     .Try = %Core.Try
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     .EqWith = %Core.EqWith
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Optional: %Optional.type = import_ref Core//prelude/types/optional, Optional, loaded [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %Core.import_ref.e6b: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.34d)]
// CHECK:STDOUT:   %Core.import_ref.66d: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None.type (%T.as_type.as.OptionalStorage.impl.None.type.b57) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None (constants.%T.as_type.as.OptionalStorage.impl.None.791)]
// CHECK:STDOUT:   %Core.import_ref.32c2: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some.type (%T.as_type.as.OptionalStorage.impl.Some.type.292) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some (constants.%T.as_type.as.OptionalStorage.impl.Some.ae9)]
// CHECK:STDOUT:   %Core.import_ref.bd0 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.79d = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.a6a = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.1c4 = impl_witness_table (%Core.import_ref.e6b, %Core.import_ref.66d, %Core.import_ref.32c2, %Core.import_ref.bd0, %Core.import_ref.79d, %Core.import_ref.a6a), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.11c: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%Destroy.facet.2 (constants.%Destroy.facet.3db)]
// CHECK:STDOUT:   %Core.import_ref.814 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.a1a = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.8ea: @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Has.type (%ptr.as.OptionalStorage.impl.Has.type.be6) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Has (constants.%ptr.as.OptionalStorage.impl.Has.bff)]
// CHECK:STDOUT:   %Core.import_ref.5c0: @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Get.type (%ptr.as.OptionalStorage.impl.Get.type.790) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Get (constants.%ptr.as.OptionalStorage.impl.Get.50b)]
// CHECK:STDOUT:   %Core.import_ref.713 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.110 = impl_witness_table (%Core.import_ref.11c, %Core.import_ref.814, %Core.import_ref.a1a, %Core.import_ref.8ea, %Core.import_ref.5c0, %Core.import_ref.713), @ptr.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.9b4: @Optional.%Optional.Some.type (%Optional.Some.type.63b) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.%Optional.Some (constants.%Optional.Some.792)]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.import_ref.74d0: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a5e = impl_witness_table (%Core.import_ref.74d0), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.72f: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.a1d) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.3c1)]
// CHECK:STDOUT:   %Copy.impl_witness_table.f44 = impl_witness_table (%Core.import_ref.72f), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Core.Try: type = import_ref Core//prelude/try, Try, loaded [concrete = constants.%Try.type]
// CHECK:STDOUT:   %Core.import_ref.c11 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.f64 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.1ea: @Optional.as.Try.impl.%Optional.as.Try.impl.Branch.type (%Optional.as.Try.impl.Branch.type.a55) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.Try.impl.%Optional.as.Try.impl.Branch (constants.%Optional.as.Try.impl.Branch.a1e)]
// CHECK:STDOUT:   %Core.import_ref.c08: @Optional.as.Try.impl.%Optional.as.Try.impl.FromBreak.type (%Optional.as.Try.impl.FromBreak.type.171) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.Try.impl.%Optional.as.Try.impl.FromBreak (constants.%Optional.as.Try.impl.FromBreak.528)]
// CHECK:STDOUT:   %Try.impl_witness_table = impl_witness_table (%Core.import_ref.c11, %Core.import_ref.f64, %Core.import_ref.1ea, %Core.import_ref.c08), @Optional.as.Try.impl [concrete]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.import_ref.685: @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.60e)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.79a = impl_witness_table (%Core.import_ref.685), @Core.IntLiteral.as.ImplicitAs.impl.bd8 [concrete]
// CHECK:STDOUT:   %Core.EqWith: %EqWith.type.f77 = import_ref Core//prelude/operators/comparison, EqWith, loaded [concrete = constants.%EqWith.generic]
// CHECK:STDOUT:   %Core.import_ref.deb: @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.11d) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.08c)]
// CHECK:STDOUT:   %Core.import_ref.64b = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.2b8 = impl_witness_table (%Core.import_ref.deb, %Core.import_ref.64b), @UInt.as.EqWith.impl.4ed [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Deref.decl: %Deref.type = fn_decl @Deref [concrete = constants.%Deref] {
// CHECK:STDOUT:     %p.param_patt: %pattern_type.f33 = value_param_pattern [concrete = constants.%p.param_patt]
// CHECK:STDOUT:     %p.patt: %pattern_type.f33 = wrapper_binding_pattern p, %p.param_patt [concrete = constants.%p.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.ac2 = out_param_pattern [concrete = constants.%return.param_patt.016]
// CHECK:STDOUT:     %return.patt: %pattern_type.ac2 = return_slot_pattern %return.param_patt, %Optional.loc5_54 [concrete = constants.%return.patt.2a5]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Core.ref.loc5_37: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Optional.ref.loc5_41: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:     %i32.loc5_51: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %OptionalStorage.facet.loc5_54: %OptionalStorage.type = facet_value %i32.loc5_51, (constants.%OptionalStorage.impl_witness.78c) [concrete = constants.%OptionalStorage.facet.072]
// CHECK:STDOUT:     %.loc5_54.3: %OptionalStorage.type = converted %i32.loc5_51, %OptionalStorage.facet.loc5_54 [concrete = constants.%OptionalStorage.facet.072]
// CHECK:STDOUT:     %Optional.loc5_54: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.072) [concrete = constants.%Optional.561]
// CHECK:STDOUT:     %.loc5_54.4: Core.Form = init_form %Optional.loc5_54 [concrete = constants.%.c86]
// CHECK:STDOUT:     %p.param: %Optional.785 = value_param call_param0
// CHECK:STDOUT:     %.loc5_31.1: type = splice_block %Optional.loc5_31 [concrete = constants.%Optional.785] {
// CHECK:STDOUT:       %Core.ref.loc5_13: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc5_17: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc5_27: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %ptr: type = ptr_type %i32.loc5_27 [concrete = constants.%ptr.a17]
// CHECK:STDOUT:       %OptionalStorage.facet.loc5_31: %OptionalStorage.type = facet_value %ptr, (constants.%OptionalStorage.impl_witness.d72) [concrete = constants.%OptionalStorage.facet.3c0]
// CHECK:STDOUT:       %.loc5_31.2: %OptionalStorage.type = converted %ptr, %OptionalStorage.facet.loc5_31 [concrete = constants.%OptionalStorage.facet.3c0]
// CHECK:STDOUT:       %Optional.loc5_31: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.3c0) [concrete = constants.%Optional.785]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: %Optional.785 = wrapper_binding p, %p.param
// CHECK:STDOUT:     %return.param: ref %Optional.561 = out_param call_param1
// CHECK:STDOUT:     %return: ref %Optional.561 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc5(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Deref(%p.param: %Optional.785) -> out %return.param: %Optional.561 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Core.ref.loc6: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %Optional.ref.loc6: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %i32.loc6: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %OptionalStorage.facet.loc6_27: %OptionalStorage.type = facet_value %i32.loc6, (constants.%OptionalStorage.impl_witness.78c) [concrete = constants.%OptionalStorage.facet.072]
// CHECK:STDOUT:   %.loc6_27: %OptionalStorage.type = converted %i32.loc6, %OptionalStorage.facet.loc6_27 [concrete = constants.%OptionalStorage.facet.072]
// CHECK:STDOUT:   %Optional.loc6: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.072) [concrete = constants.%Optional.561]
// CHECK:STDOUT:   %.loc6_28: %Optional.Some.type.34d = specific_constant imports.%Core.import_ref.9b4, @Optional(constants.%OptionalStorage.facet.072) [concrete = constants.%Optional.Some.5ca]
// CHECK:STDOUT:   %Some.ref: %Optional.Some.type.34d = name_ref Some, %.loc6_28 [concrete = constants.%Optional.Some.5ca]
// CHECK:STDOUT:   %p.ref: %Optional.785 = name_ref p, %p
// CHECK:STDOUT:   %impl.elem2: %.231 = impl_witness_access constants.%Try.impl_witness.ba5, element2 [concrete = constants.%Optional.as.Try.impl.Branch.2b4]
// CHECK:STDOUT:   %bound_method.loc6_37.1: <bound method> = bound_method %p.ref, %impl.elem2
// CHECK:STDOUT:   %facet_value.loc6_37.1: %facet_type.c2f = facet_value constants.%ptr.a17, (constants.%OptionalStorage.impl_witness.d72, constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.b8f) [concrete = constants.%facet_value.8eb]
// CHECK:STDOUT:   %.loc6_37.1: %facet_type.c2f = converted constants.%ptr.a17, %facet_value.loc6_37.1 [concrete = constants.%facet_value.8eb]
// CHECK:STDOUT:   %facet_value.loc6_37.2: %facet_type.c2f = facet_value constants.%ptr.a17, (constants.%OptionalStorage.impl_witness.d72, constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.b8f) [concrete = constants.%facet_value.8eb]
// CHECK:STDOUT:   %.loc6_37.2: %facet_type.c2f = converted constants.%ptr.a17, %facet_value.loc6_37.2 [concrete = constants.%facet_value.8eb]
// CHECK:STDOUT:   %specific_fn.loc6_37.1: <specific function> = specific_function %impl.elem2, @Optional.as.Try.impl.Branch(constants.%facet_value.8eb) [concrete = constants.%Optional.as.Try.impl.Branch.specific_fn]
// CHECK:STDOUT:   %bound_method.loc6_37.2: <bound method> = bound_method %p.ref, %specific_fn.loc6_37.1
// CHECK:STDOUT:   %.loc6_37.3: ref %ControlFlow.250 = temporary_storage
// CHECK:STDOUT:   %Optional.as.Try.impl.Branch.call: init %ControlFlow.250 to %.loc6_37.3 = call %bound_method.loc6_37.2(%p.ref)
// CHECK:STDOUT:   %.loc6_37.4: ref %ControlFlow.250 = temporary %.loc6_37.3, %Optional.as.Try.impl.Branch.call
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc6_37.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc6_37.3: <bound method> = bound_method %int_1, %impl.elem0.loc6_37.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn.loc6_37.2: <specific function> = specific_function %impl.elem0.loc6_37.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc6_37.4: <bound method> = bound_method %int_1, %specific_fn.loc6_37.2 [concrete = constants.%bound_method.47f]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u1 = call %bound_method.loc6_37.4(%int_1) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc6_37.5: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc6_37.6: %u1 = converted %int_1, %.loc6_37.5 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc6_37.7: ref %u1 = class_element_access %.loc6_37.4, element0
// CHECK:STDOUT:   %impl.elem0.loc6_37.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc6_37.5: <bound method> = bound_method %.loc6_37.6, %impl.elem0.loc6_37.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc6_37.3: <specific function> = specific_function %impl.elem0.loc6_37.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc6_37.6: <bound method> = bound_method %.loc6_37.6, %specific_fn.loc6_37.3 [concrete = constants.%bound_method.87c]
// CHECK:STDOUT:   %.loc6_37.8: %u1 = acquire_value %.loc6_37.7
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc6_37.6(%.loc6_37.6, %.loc6_37.8)
// CHECK:STDOUT:   %.loc6_37.9: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc6_37.10: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc6_37.9
// CHECK:STDOUT:   if %.loc6_37.10 br !.loc6_37.1 else br !.loc6_37.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc6_37.1:
// CHECK:STDOUT:   %.loc6_37.11: ref %.6ab = class_element_access %.loc6_37.4, element1
// CHECK:STDOUT:   %.loc6_37.12: ref %tuple.type.9fb = class_element_access %.loc6_37.11, element1
// CHECK:STDOUT:   %tuple.elem0.loc6_37.1: ref %empty_tuple.type = tuple_access %.loc6_37.12, element0
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %.loc6_37.13: %empty_tuple.type = converted %tuple.elem0.loc6_37.1, %empty_tuple [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %Try.facet: %Try.type = facet_value constants.%Optional.561, (constants.%Try.impl_witness.430) [concrete = constants.%Try.facet.edc]
// CHECK:STDOUT:   %.loc6_37.14: %Try.type = converted constants.%Optional.561, %Try.facet [concrete = constants.%Try.facet.edc]
// CHECK:STDOUT:   %impl.elem3: %.d97 = impl_witness_access constants.%Try.impl_witness.430, element3 [concrete = constants.%Optional.as.Try.impl.FromBreak.d3f]
// CHECK:STDOUT:   %specific_fn.loc6_37.4: <specific function> = specific_function %impl.elem3, @Optional.as.Try.impl.FromBreak(constants.%facet_value.c81) [concrete = constants.%Optional.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   %.loc5_54.1: ref %Optional.561 = splice_block %return.param {}
// CHECK:STDOUT:   %Optional.as.Try.impl.FromBreak.call: init %Optional.561 to %.loc5_54.1 = call %specific_fn.loc6_37.4(%.loc6_37.13)
// CHECK:STDOUT:   %Destroy.facet.loc6_37.1: %Destroy.type = facet_value constants.%ControlFlow.250, (constants.%custom_witness.b80ef6.16, constants.%DestroyImpl.impl_witness.30d) [concrete = constants.%Destroy.facet.af8]
// CHECK:STDOUT:   %.loc6_37.15: %Destroy.type = converted constants.%ControlFlow.250, %Destroy.facet.loc6_37.1 [concrete = constants.%Destroy.facet.af8]
// CHECK:STDOUT:   %Destroy.facet.loc6_37.2: %Destroy.type = facet_value constants.%ControlFlow.250, (constants.%custom_witness.b80ef6.16, constants.%DestroyImpl.impl_witness.30d) [concrete = constants.%Destroy.facet.af8]
// CHECK:STDOUT:   %.loc6_37.16: %Destroy.type = converted constants.%ControlFlow.250, %Destroy.facet.loc6_37.2 [concrete = constants.%Destroy.facet.af8]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc6_37.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc6_37.4)
// CHECK:STDOUT:   return %Optional.as.Try.impl.FromBreak.call to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc6_37.2:
// CHECK:STDOUT:   %.loc6_37.17: ref %.6ab = class_element_access %.loc6_37.4, element1
// CHECK:STDOUT:   %.loc6_37.18: ref %tuple.type.88e = class_element_access %.loc6_37.17, element0
// CHECK:STDOUT:   %tuple.elem0.loc6_37.2: ref %ptr.a17 = tuple_access %.loc6_37.18, element0
// CHECK:STDOUT:   %.loc6_37.19: %ptr.a17 = acquire_value %tuple.elem0.loc6_37.2
// CHECK:STDOUT:   %.loc6_34.1: ref %i32 = deref %.loc6_37.19
// CHECK:STDOUT:   %OptionalStorage.facet.loc6_39.1: %OptionalStorage.type = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.78c) [concrete = constants.%OptionalStorage.facet.072]
// CHECK:STDOUT:   %.loc6_39.1: %OptionalStorage.type = converted constants.%i32, %OptionalStorage.facet.loc6_39.1 [concrete = constants.%OptionalStorage.facet.072]
// CHECK:STDOUT:   %OptionalStorage.facet.loc6_39.2: %OptionalStorage.type = facet_value constants.%i32, (constants.%OptionalStorage.impl_witness.78c) [concrete = constants.%OptionalStorage.facet.072]
// CHECK:STDOUT:   %.loc6_39.2: %OptionalStorage.type = converted constants.%i32, %OptionalStorage.facet.loc6_39.2 [concrete = constants.%OptionalStorage.facet.072]
// CHECK:STDOUT:   %Optional.Some.specific_fn: <specific function> = specific_function %Some.ref, @Optional.Some(constants.%OptionalStorage.facet.072) [concrete = constants.%Optional.Some.specific_fn]
// CHECK:STDOUT:   %.loc5_54.2: ref %Optional.561 = splice_block %return.param {}
// CHECK:STDOUT:   %.loc6_34.2: %i32 = acquire_value %.loc6_34.1
// CHECK:STDOUT:   %Optional.Some.call: init %Optional.561 to %.loc5_54.2 = call %Optional.Some.specific_fn(%.loc6_34.2)
// CHECK:STDOUT:   %Destroy.facet.loc6_37.3: %Destroy.type = facet_value constants.%ControlFlow.250, (constants.%custom_witness.b80ef6.16, constants.%DestroyImpl.impl_witness.30d) [concrete = constants.%Destroy.facet.af8]
// CHECK:STDOUT:   %.loc6_37.20: %Destroy.type = converted constants.%ControlFlow.250, %Destroy.facet.loc6_37.3 [concrete = constants.%Destroy.facet.af8]
// CHECK:STDOUT:   %Destroy.facet.loc6_37.4: %Destroy.type = facet_value constants.%ControlFlow.250, (constants.%custom_witness.b80ef6.16, constants.%DestroyImpl.impl_witness.30d) [concrete = constants.%Destroy.facet.af8]
// CHECK:STDOUT:   %.loc6_37.21: %Destroy.type = converted constants.%ControlFlow.250, %Destroy.facet.loc6_37.4 [concrete = constants.%Destroy.facet.af8]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc6_37.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc6_37.4)
// CHECK:STDOUT:   return %Optional.Some.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc6_37.1(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc6_37.2(%self.param: ref %tuple.type.88e) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %tuple.elem0: ref %ptr.a17 = tuple_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc6_37.1: %Destroy.type = facet_value constants.%ptr.a17, (constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.b8f) [concrete = constants.%Destroy.facet.553]
// CHECK:STDOUT:   %.loc6_37.1: %Destroy.type = converted constants.%ptr.a17, %Destroy.facet.loc6_37.1 [concrete = constants.%Destroy.facet.553]
// CHECK:STDOUT:   %Destroy.facet.loc6_37.2: %Destroy.type = facet_value constants.%ptr.a17, (constants.%custom_witness.b80ef6.1, constants.%DestroyImpl.impl_witness.b8f) [concrete = constants.%Destroy.facet.553]
// CHECK:STDOUT:   %.loc6_37.2: %Destroy.type = converted constants.%ptr.a17, %Destroy.facet.loc6_37.2 [concrete = constants.%Destroy.facet.553]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%tuple.elem0)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc6_37.3(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc6_37.4(%self.param: ref %tuple.type.9fb) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %tuple.elem0: ref %empty_tuple.type = tuple_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc6_37.1: %Destroy.type = facet_value constants.%empty_tuple.type, (constants.%custom_witness.b80ef6.12, constants.%DestroyImpl.impl_witness.674) [concrete = constants.%Destroy.facet.867]
// CHECK:STDOUT:   %.loc6_37.1: %Destroy.type = converted constants.%empty_tuple.type, %Destroy.facet.loc6_37.1 [concrete = constants.%Destroy.facet.867]
// CHECK:STDOUT:   %Destroy.facet.loc6_37.2: %Destroy.type = facet_value constants.%empty_tuple.type, (constants.%custom_witness.b80ef6.12, constants.%DestroyImpl.impl_witness.674) [concrete = constants.%Destroy.facet.867]
// CHECK:STDOUT:   %.loc6_37.2: %Destroy.type = converted constants.%empty_tuple.type, %Destroy.facet.loc6_37.2 [concrete = constants.%Destroy.facet.867]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%tuple.elem0)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc6_37.5(%self.param: ref %.6ab) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc6_37.6(%self.param: ref %struct_type.discriminant.payload.6be) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc6_37.1: ref %.6ab = struct_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc6_37.1: %Destroy.type = facet_value constants.%.6ab, (constants.%custom_witness.b80ef6.14, constants.%DestroyImpl.impl_witness.a94) [concrete = constants.%Destroy.facet.6ff]
// CHECK:STDOUT:   %.loc6_37.2: %Destroy.type = converted constants.%.6ab, %Destroy.facet.loc6_37.1 [concrete = constants.%Destroy.facet.6ff]
// CHECK:STDOUT:   %Destroy.facet.loc6_37.2: %Destroy.type = facet_value constants.%.6ab, (constants.%custom_witness.b80ef6.14, constants.%DestroyImpl.impl_witness.a94) [concrete = constants.%Destroy.facet.6ff]
// CHECK:STDOUT:   %.loc6_37.3: %Destroy.type = converted constants.%.6ab, %Destroy.facet.loc6_37.2 [concrete = constants.%Destroy.facet.6ff]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc6_37.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc6_37.1)
// CHECK:STDOUT:   %.loc6_37.4: ref %u1 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc6_37.3: %Destroy.type = facet_value constants.%u1, (constants.%custom_witness.b80ef6.10, constants.%DestroyImpl.impl_witness.1e5) [concrete = constants.%Destroy.facet.42b]
// CHECK:STDOUT:   %.loc6_37.5: %Destroy.type = converted constants.%u1, %Destroy.facet.loc6_37.3 [concrete = constants.%Destroy.facet.42b]
// CHECK:STDOUT:   %Destroy.facet.loc6_37.4: %Destroy.type = facet_value constants.%u1, (constants.%custom_witness.b80ef6.10, constants.%DestroyImpl.impl_witness.1e5) [concrete = constants.%Destroy.facet.42b]
// CHECK:STDOUT:   %.loc6_37.6: %Destroy.type = converted constants.%u1, %Destroy.facet.loc6_37.4 [concrete = constants.%Destroy.facet.42b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc6_37.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc6_37.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc6_37.7(%self.param: ref %ControlFlow.250) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
