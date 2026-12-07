// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/operators/question_result.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/operators/question_result.carbon

// Postfix `?` over the prelude's `Core.Result(T, E)` (fork/eh/plan.md §4.A;
// docs/design/error_handling.md, "The `Core.Result` type" and "The
// `Core.Try` interface"): the question.carbon subfile shapes, which pinned
// the desugar over a user `MyResult`, replayed over the prelude choice and
// its `final impl ... as Try` in core/prelude/types/result.carbon. No user
// impl exists in this file — every `Branch`/`FromBreak` resolves to the
// prelude impl — and the `generic` subfile pins the `final`-impl
// type-collapse at that impl (`r?` binds `: T`). `fail_class_payload` pins
// the SF-6 payload bound against the prelude type: it belongs to the Sum
// types bullet (W-010's residue), not to `Result`.

// --- propagate.carbon
library "[[@TEST_NAME]]";

fn Open(n: i32) -> Core.Result(i32, i32) {
  if (n > 0) { return Core.Result(i32, i32).Success(n); }
  return Core.Result(i32, i32).Failure(n);
}

fn Callee(a: i32, b: i32) -> i32 { return a + b; }

//@dump-sem-ir-begin
// `?` in a `var` initializer.
fn Basic(n: i32) -> Core.Result(i32, i32) {
  var f: i32 = Open(n)?;
  return Core.Result(i32, i32).Success(f + 1);
}

// `?` in statement position: the continue value is discarded.
fn Statement(n: i32) -> Core.Result(i32, i32) {
  Open(n)?;
  return Core.Result(i32, i32).Success(n);
}

// A `?` chain in one statement: the inner `?` is mid-expression when its
// break path returns.
fn Chain(n: i32) -> Core.Result(i32, i32) {
  var t: i32 = Open(Open(n)?)?;
  return Core.Result(i32, i32).Success(t);
}

// `?` in argument position of an ordinary call.
fn Argument(n: i32) -> Core.Result(i32, i32) {
  var v: i32 = Callee(n, Open(n)?);
  return Core.Result(i32, i32).Success(v);
}
//@dump-sem-ir-end

// --- convert.carbon
library "[[@TEST_NAME]]";

// D3/F-006c: the break payload's conversion to the return type's break type
// is the ordinary `ImplicitAs` argument conversion in the prelude impl's
// `FromBreak` call. `ErrA` and `ErrB` are adapters over `i32`
// (SF-6-admissible payloads) with a user `ImplicitAs`.
class ErrA {
  adapt i32;
}

class ErrB {
  adapt i32;
}

// `Convert` returns an `ErrB` value into its return slot, which is a
// `Core.Copy` use; adapters do not inherit `Copy` from the adapted type.
impl ErrB as Core.Copy {
  fn Op(self) -> Self = "primitive_copy";
}

impl ErrA as Core.ImplicitAs(ErrB) {
  fn Convert(self) -> ErrB { return (self as i32) as ErrB; }
}

fn Inner(n: i32) -> Core.Result(i32, ErrA) {
  if (n > 0) { return Core.Result(i32, ErrA).Success(n); }
  return Core.Result(i32, ErrA).Failure(n as ErrA);
}

//@dump-sem-ir-begin
fn Outer(n: i32) -> Core.Result(i32, ErrB) {
  var v: i32 = Inner(n)?;
  return Core.Result(i32, ErrB).Success(v);
}
//@dump-sem-ir-end

// --- unit_success.carbon
library "[[@TEST_NAME]]";

// `Core.Result((), E)`: the `()` payload on the `Success` side (D-EH-2's
// admission of the zero-sized empty tuple), the conventional shape for an
// operation with no interesting success value.
fn Check(n: i32) -> Core.Result((), i32) {
  if (n > 0) { return Core.Result((), i32).Success(()); }
  return Core.Result((), i32).Failure(n);
}

//@dump-sem-ir-begin
fn Both(n: i32) -> Core.Result((), i32) {
  Check(n)?;
  Check(n + 1)?;
  return Core.Result((), i32).Success(());
}
//@dump-sem-ir-end

// --- generic.carbon
library "[[@TEST_NAME]]";

// The prelude impl is `final`, so impl lookup under a symbolic query applies
// its `where` rewrites and the continue value of `r?` on a symbolic
// `Core.Result(T, E)` operand binds `: T` (the question_final.carbon P-1
// shape, now at the PRELUDE impl).
//@dump-sem-ir-begin
fn Passthrough[T: type, E: type](r: Core.Result(T, E)) -> Core.Result(T, E) {
  let v: T = r?;
  return Core.Result(T, E).Success(v);
}
//@dump-sem-ir-end

// --- fail_class_payload.carbon
library "[[@TEST_NAME]]";

// The SF-6 bound, inherited not widened: a payload type must be a scalar
// after adapters (toolchain/check/type.cpp `IsInSliceChoicePayloadType`), so
// a `Core.Result(SomeClass, E)` specific is diagnosed at its forcing use
// exactly as a user `MyResult(SomeClass, E)` is today.
class SomeClass {
  var x: i32;
}

// CHECK:STDERR:        ╭─┤ fail_class_payload.carbon:[[@LINE+15]]:15
// CHECK:STDERR: ->     │ fn Use(unused r: Core.Result(SomeClass, i32)) {}
// CHECK:STDERR:        ·               ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·               ┗━━┫ error: parameter has incomplete type
// CHECK:STDERR:        ·                  ┃        `Core.Result(SomeClass, i32)` in function definition
// CHECK:STDERR:        ·                  ┃        [IncompleteTypeInFunctionParam]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ {{.*}}/prelude/types/result.carbon
// CHECK:STDERR:        │ choice Result(T: type, E: type) {
// CHECK:STDERR:        · ┬────────────────────────────────
// CHECK:STDERR:        · ╰──┤ choice alternative payload type `SomeClass` is not trivially copyable and
// CHECK:STDERR:        ·    │ destructible in this specific
// CHECK:STDERR:        ·    │ [ChoicePayloadNotTrivialInSpecific]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Use(unused r: Core.Result(SomeClass, i32)) {}

// --- fail_old_names.carbon
library "[[@TEST_NAME]]";

// EH-C (W-346; fork/eh/ehc-plan.md D-EHC-3): the alternatives are spelled
// `Success` and `Failure`, as upstream's docs/design/README.md spells a result
// choice's; the former spelling `Ok`/`Err` is an ordinary unknown member, with
// no alias and no note. The constructor form and the pattern form both get
// `MemberNameNotFoundInSpecificScope`.
fn Make() -> Core.Result(i32, i32) {
  // CHECK:STDERR:        ╭─┤ fail_old_names.carbon:[[@LINE+7]]:10
  // CHECK:STDERR: ->     │   return Core.Result(i32, i32).Ok(1);
  // CHECK:STDERR:        ·          ━━━━━━┳━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·                ┗━━┫ error: member name `Ok` not found in `Core.Result(i32, i32)`
  // CHECK:STDERR:        ·                   ┃        [MemberNameNotFoundInSpecificScope]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Core.Result(i32, i32).Ok(1);
}

fn Read(r: Core.Result(i32, i32)) -> i32 {
  match (r) {
    case .Success(v: i32) => { return v; }
    // CHECK:STDERR:        ╭─┤ fail_old_names.carbon:[[@LINE+7]]:10
    // CHECK:STDERR: ->     │     case .Err(e: i32) => { return e; }
    // CHECK:STDERR:        ·          ━━━━━┳━━━━━━
    // CHECK:STDERR:        ·               ┗━━┫ error: member name `Err` not found in `Core.Result(i32, i32)`
    // CHECK:STDERR:        ·                  ┃        [MemberNameNotFoundInSpecificScope]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    case .Err(e: i32) => { return e; }
  }
  return 0;
}

// CHECK:STDOUT: --- propagate.carbon = $propagate
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Int.d4bbe0.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %n.param_patt: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %n.patt: %pattern_type.d94 = wrapper_binding_pattern n, %n.param_patt [concrete]
// CHECK:STDOUT:   %Result.type: type = parameterized_class_name_type @Result [concrete]
// CHECK:STDOUT:   %Result.generic: %Result.type = struct_value () [concrete]
// CHECK:STDOUT:   %E: type = symbolic_binding E, 1 [symbolic]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Result.Success.type.1d4: type = fn_type @Result.Success, @Result(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %Result.Success.4c8: %Result.Success.type.1d4 = struct_value () [symbolic]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %Result.355: type = class_type @Result, @Result(%i32, %i32) [concrete]
// CHECK:STDOUT:   %.170: Core.Form = init_form %Result.355 [concrete]
// CHECK:STDOUT:   %pattern_type.af3: type = pattern_type %Result.355 [concrete]
// CHECK:STDOUT:   %return.param_patt.eff: %pattern_type.af3 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.432: %pattern_type.af3 = return_slot_pattern %return.param_patt.eff, %Result.355 [concrete]
// CHECK:STDOUT:   %Open.type: type = fn_type @Open [concrete]
// CHECK:STDOUT:   %Open: %Open.type = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %.145: type = custom_layout_type {size=4, align=4, .Success@0: %tuple.type.294, .Failure@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.6bc: type = struct_type {.discriminant: %u1, .payload: %.145} [concrete]
// CHECK:STDOUT:   %Result.Success.type.fd8: type = fn_type @Result.Success, @Result(%i32, %i32) [concrete]
// CHECK:STDOUT:   %Result.Success.4f7: %Result.Success.type.fd8 = struct_value () [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %OrderedWith.type.ad8: type = generic_interface_type @OrderedWith [concrete]
// CHECK:STDOUT:   %OrderedWith.generic: %OrderedWith.type.ad8 = struct_value () [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.81c7d0.1: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.d4bbe0.1)> [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.6b0: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.d73: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.fc6: %ImplicitAs.type.6b0 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.d73) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.58f: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %.33a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.58f, %ImplicitAs.facet.fc6 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_32) [concrete]
// CHECK:STDOUT:   %Result.Success.specific_fn: <specific function> = specific_function %Result.Success.4f7, @Result.Success(%i32, %i32) [concrete]
// CHECK:STDOUT:   %Callee.type: type = fn_type @Callee [concrete]
// CHECK:STDOUT:   %Callee: %Callee.type = struct_value () [concrete]
// CHECK:STDOUT:   %AddWith.type.2ef: type = generic_interface_type @AddWith [concrete]
// CHECK:STDOUT:   %AddWith.generic: %AddWith.type.2ef = struct_value () [concrete]
// CHECK:STDOUT:   %U.f16: %ImplicitAs.type.81c7d0.1 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.ba6b2a.1: type = fn_type @Int.as.AddWith.impl.Op.2, @Int.as.AddWith.impl.f3c(%N, %U.f16) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.c699ec.1: %Int.as.AddWith.impl.Op.type.ba6b2a.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.ba6b2a.2: type = fn_type @Int.as.AddWith.impl.Op.3, @Int.as.AddWith.impl.f3c(%N, %U.f16) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.c699ec.2: %Int.as.AddWith.impl.Op.type.ba6b2a.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %AddWith.type.195: type = facet_type <@AddWith, @AddWith(Core.IntLiteral)> [concrete]
// CHECK:STDOUT:   %Basic.type: type = fn_type @Basic [concrete]
// CHECK:STDOUT:   %Basic: %Basic.type = struct_value () [concrete]
// CHECK:STDOUT:   %f.patt: %pattern_type.d94 = ref_binding_pattern f [concrete]
// CHECK:STDOUT:   %f.var_patt: %pattern_type.d94 = var_pattern %f.patt [concrete]
// CHECK:STDOUT:   %Try.type: type = facet_type <@Try> [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.type.a33: type = fn_type @Result.as.Try.impl.FromBreak, @Result.as.Try.impl(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.ec5: %Result.as.Try.impl.FromBreak.type.a33 = struct_value () [symbolic]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.type.0b5: type = fn_type @Result.as.Try.impl.Branch, @Result.as.Try.impl(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.a20: %Result.as.Try.impl.Branch.type.0b5 = struct_value () [symbolic]
// CHECK:STDOUT:   %Try.impl_witness.673: <witness> = impl_witness imports.%Try.impl_witness_table, @Result.as.Try.impl(%i32, %i32) [concrete]
// CHECK:STDOUT:   %Try.facet.105: %Try.type = facet_value %Result.355, (%Try.impl_witness.673) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.0c2: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet.105) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type.581: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Try.facet.105) [concrete]
// CHECK:STDOUT:   %.a2c: type = fn_type_with_self_type %Try.WithSelf.Branch.type.0c2, %Try.facet.105 [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.type.d8c: type = fn_type @Result.as.Try.impl.Branch, @Result.as.Try.impl(%i32, %i32) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.77b: %Result.as.Try.impl.Branch.type.d8c = struct_value () [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.type.c02: type = fn_type @Result.as.Try.impl.FromBreak, @Result.as.Try.impl(%i32, %i32) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.daf: %Result.as.Try.impl.FromBreak.type.c02 = struct_value () [concrete]
// CHECK:STDOUT:   %ControlFlow.dfc: type = class_type @ControlFlow, @ControlFlow(%i32, %i32) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.specific_fn.eda: <specific function> = specific_function %Result.as.Try.impl.Branch.77b, @Result.as.Try.impl.Branch(%i32, %i32) [concrete]
// CHECK:STDOUT:   %.fbf: type = custom_layout_type {size=4, align=4, .Continue@0: %tuple.type.294, .Break@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.e33: type = struct_type {.discriminant: %u1, .payload: %.fbf} [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.2a3: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.60e: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.51b: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.79a, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d15: %ImplicitAs.type.2a3 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.51b) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.cbf: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.d15) [concrete]
// CHECK:STDOUT:   %.c58: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.cbf, %ImplicitAs.facet.d15 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.470: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.470 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.470, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.47f: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3 [concrete]
// CHECK:STDOUT:   %EqWith.type.f77: type = generic_interface_type @EqWith [concrete]
// CHECK:STDOUT:   %EqWith.generic: %EqWith.type.f77 = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.ef7: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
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
// CHECK:STDOUT:   %.807: type = fn_type_with_self_type %Try.WithSelf.FromBreak.type.581, %Try.facet.105 [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.specific_fn: <specific function> = specific_function %Result.as.Try.impl.FromBreak.daf, @Result.as.Try.impl.FromBreak(%i32, %i32) [concrete]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc13_23.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc13_23.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c2b: %Destroy.type = facet_value %i32, (%DestroyImpl.impl_witness.077, %custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc13_23.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.4: %SubobjectDestroy.WithSelf.Op.type.6870fd.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.329: %SubobjectDestroy.type = facet_value %.fbf, (%custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d40: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.329) [concrete]
// CHECK:STDOUT:   %Destroy.facet.eb0: %Destroy.type = facet_value %.fbf, (%DestroyImpl.impl_witness.d40, %custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.b66: %SubobjectDestroy.type = facet_value %u1, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.1e5: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.b66) [concrete]
// CHECK:STDOUT:   %Destroy.facet.e08: %Destroy.type = facet_value %u1, (%DestroyImpl.impl_witness.1e5, %custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.6: type = fn_type @SubobjectDestroy.WithSelf.Op.loc13_23.6 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.6: %SubobjectDestroy.WithSelf.Op.type.6870fd.6 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.6: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.6), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.929: %SubobjectDestroy.type = facet_value %ControlFlow.dfc, (%custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.f67: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.929) [concrete]
// CHECK:STDOUT:   %Destroy.facet.7c5: %Destroy.type = facet_value %ControlFlow.dfc, (%DestroyImpl.impl_witness.f67, %custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.7: type = fn_type @SubobjectDestroy.WithSelf.Op.loc13_22.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.7: %SubobjectDestroy.WithSelf.Op.type.6870fd.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.7: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.7), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.7c6: %SubobjectDestroy.type = facet_value %.145, (%custom_witness.b80ef6.7) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.39f: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.7c6) [concrete]
// CHECK:STDOUT:   %Destroy.facet.937: %Destroy.type = facet_value %.145, (%DestroyImpl.impl_witness.39f, %custom_witness.b80ef6.7) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.9: type = fn_type @SubobjectDestroy.WithSelf.Op.loc13_22.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.9: %SubobjectDestroy.WithSelf.Op.type.6870fd.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.945: %SubobjectDestroy.type = facet_value %Result.355, (%custom_witness.b80ef6.9) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d7d: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.945) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c95: %Destroy.type = facet_value %Result.355, (%DestroyImpl.impl_witness.d7d, %custom_witness.b80ef6.9) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.a1d: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.3c1: %Int.as.Copy.impl.Op.type.a1d = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.8af: <witness> = impl_witness imports.%Copy.impl_witness_table.f44, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.95d: %Copy.type = facet_value %i32, (%Copy.impl_witness.8af) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.f76: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.95d) [concrete]
// CHECK:STDOUT:   %.2b9: type = fn_type_with_self_type %Copy.WithSelf.Op.type.f76, %Copy.facet.95d [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.648: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.cae: %Int.as.Copy.impl.Op.type.648 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.cae, @Int.as.Copy.impl.Op(%int_32) [concrete]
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
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.282: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %bound_method.3bd: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8 [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %Statement.type: type = fn_type @Statement [concrete]
// CHECK:STDOUT:   %Statement: %Statement.type = struct_value () [concrete]
// CHECK:STDOUT:   %Chain.type: type = fn_type @Chain [concrete]
// CHECK:STDOUT:   %Chain: %Chain.type = struct_value () [concrete]
// CHECK:STDOUT:   %t.patt.41d: %pattern_type.d94 = ref_binding_pattern t [concrete]
// CHECK:STDOUT:   %t.var_patt: %pattern_type.d94 = var_pattern %t.patt.41d [concrete]
// CHECK:STDOUT:   %Argument.type: type = fn_type @Argument [concrete]
// CHECK:STDOUT:   %Argument: %Argument.type = struct_value () [concrete]
// CHECK:STDOUT:   %v.patt.1f6: %pattern_type.d94 = ref_binding_pattern v [concrete]
// CHECK:STDOUT:   %v.var_patt: %pattern_type.d94 = var_pattern %v.patt.1f6 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .Result = %Core.Result.6a4
// CHECK:STDOUT:     .OrderedWith = %Core.OrderedWith
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     .AddWith = %Core.AddWith
// CHECK:STDOUT:     .Try = %Core.Try
// CHECK:STDOUT:     .EqWith = %Core.EqWith
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     .Copy = %Core.Copy
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.Result.6a4: %Result.type = import_ref Core//prelude/types/result, Result, loaded [concrete = constants.%Result.generic]
// CHECK:STDOUT:   %Core.import_ref.5a4: @Result.%Result.Success.type (%Result.Success.type.1d4) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.%Result.Success (constants.%Result.Success.4c8)]
// CHECK:STDOUT:   %Core.OrderedWith: %OrderedWith.type.ad8 = import_ref Core//prelude/operators/comparison, OrderedWith, loaded [concrete = constants.%OrderedWith.generic]
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.AddWith: %AddWith.type.2ef = import_ref Core//prelude/operators/arithmetic, AddWith, loaded [concrete = constants.%AddWith.generic]
// CHECK:STDOUT:   %Core.import_ref.dcfa65.2 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.b13: @Int.as.AddWith.impl.f3c.%Int.as.AddWith.impl.Op.type.2 (%Int.as.AddWith.impl.Op.type.ba6b2a.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.f3c.%Int.as.AddWith.impl.Op.2 (constants.%Int.as.AddWith.impl.Op.c699ec.1)]
// CHECK:STDOUT:   %AddWith.impl_witness_table.b4f = impl_witness_table (%Core.import_ref.dcfa65.2, %Core.import_ref.b13), @Int.as.AddWith.impl.f3c [concrete]
// CHECK:STDOUT:   %Core.Op.a06: @Int.as.AddWith.impl.f3c.%Int.as.AddWith.impl.Op.type.1 (%Int.as.AddWith.impl.Op.type.ba6b2a.2) = import_ref Core//prelude/types/int, Op, loaded [symbolic = @Int.as.AddWith.impl.f3c.%Int.as.AddWith.impl.Op.1 (constants.%Int.as.AddWith.impl.Op.c699ec.2)]
// CHECK:STDOUT:   %Core.Try: type = import_ref Core//prelude/try, Try, loaded [concrete = constants.%Try.type]
// CHECK:STDOUT:   %Core.import_ref.0b3 = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.6e9 = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.f1b: @Result.as.Try.impl.%Result.as.Try.impl.Branch.type (%Result.as.Try.impl.Branch.type.0b5) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.as.Try.impl.%Result.as.Try.impl.Branch (constants.%Result.as.Try.impl.Branch.a20)]
// CHECK:STDOUT:   %Core.import_ref.98d: @Result.as.Try.impl.%Result.as.Try.impl.FromBreak.type (%Result.as.Try.impl.FromBreak.type.a33) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.as.Try.impl.%Result.as.Try.impl.FromBreak (constants.%Result.as.Try.impl.FromBreak.ec5)]
// CHECK:STDOUT:   %Try.impl_witness_table = impl_witness_table (%Core.import_ref.0b3, %Core.import_ref.6e9, %Core.import_ref.f1b, %Core.import_ref.98d), @Result.as.Try.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.685: @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.60e)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.79a = impl_witness_table (%Core.import_ref.685), @Core.IntLiteral.as.ImplicitAs.impl.bd8 [concrete]
// CHECK:STDOUT:   %Core.EqWith: %EqWith.type.f77 = import_ref Core//prelude/operators/comparison, EqWith, loaded [concrete = constants.%EqWith.generic]
// CHECK:STDOUT:   %Core.import_ref.deb: @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.11d) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.08c)]
// CHECK:STDOUT:   %Core.import_ref.64b = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.2b8 = impl_witness_table (%Core.import_ref.deb, %Core.import_ref.64b), @UInt.as.EqWith.impl.4ed [concrete]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.Copy: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.import_ref.72f: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.a1d) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.3c1)]
// CHECK:STDOUT:   %Copy.impl_witness_table.f44 = impl_witness_table (%Core.import_ref.72f), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Basic.decl: %Basic.type = fn_decl @Basic [concrete = constants.%Basic] {
// CHECK:STDOUT:     %n.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%n.param_patt]
// CHECK:STDOUT:     %n.patt: %pattern_type.d94 = wrapper_binding_pattern n, %n.param_patt [concrete = constants.%n.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.af3 = out_param_pattern [concrete = constants.%return.param_patt.eff]
// CHECK:STDOUT:     %return.patt: %pattern_type.af3 = return_slot_pattern %return.param_patt, %Result.loc12 [concrete = constants.%return.patt.432]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Core.ref.loc12: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Result.ref.loc12: %Result.type = name_ref Result, imports.%Core.Result.6a4 [concrete = constants.%Result.generic]
// CHECK:STDOUT:     %i32.loc12_33: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %i32.loc12_38: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %Result.loc12: type = class_type @Result, @Result(constants.%i32, constants.%i32) [concrete = constants.%Result.355]
// CHECK:STDOUT:     %.loc12_41.3: Core.Form = init_form %Result.loc12 [concrete = constants.%.170]
// CHECK:STDOUT:     %n.param: %i32 = value_param call_param0
// CHECK:STDOUT:     %i32.loc12_13: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %n: %i32 = wrapper_binding n, %n.param
// CHECK:STDOUT:     %return.param: ref %Result.355 = out_param call_param1
// CHECK:STDOUT:     %return: ref %Result.355 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Statement.decl: %Statement.type = fn_decl @Statement [concrete = constants.%Statement] {
// CHECK:STDOUT:     %n.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%n.param_patt]
// CHECK:STDOUT:     %n.patt: %pattern_type.d94 = wrapper_binding_pattern n, %n.param_patt [concrete = constants.%n.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.af3 = out_param_pattern [concrete = constants.%return.param_patt.eff]
// CHECK:STDOUT:     %return.patt: %pattern_type.af3 = return_slot_pattern %return.param_patt, %Result.loc18 [concrete = constants.%return.patt.432]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Core.ref.loc18: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Result.ref.loc18: %Result.type = name_ref Result, imports.%Core.Result.6a4 [concrete = constants.%Result.generic]
// CHECK:STDOUT:     %i32.loc18_37: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %i32.loc18_42: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %Result.loc18: type = class_type @Result, @Result(constants.%i32, constants.%i32) [concrete = constants.%Result.355]
// CHECK:STDOUT:     %.loc18_45.3: Core.Form = init_form %Result.loc18 [concrete = constants.%.170]
// CHECK:STDOUT:     %n.param: %i32 = value_param call_param0
// CHECK:STDOUT:     %i32.loc18_17: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %n: %i32 = wrapper_binding n, %n.param
// CHECK:STDOUT:     %return.param: ref %Result.355 = out_param call_param1
// CHECK:STDOUT:     %return: ref %Result.355 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Chain.decl: %Chain.type = fn_decl @Chain [concrete = constants.%Chain] {
// CHECK:STDOUT:     %n.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%n.param_patt]
// CHECK:STDOUT:     %n.patt: %pattern_type.d94 = wrapper_binding_pattern n, %n.param_patt [concrete = constants.%n.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.af3 = out_param_pattern [concrete = constants.%return.param_patt.eff]
// CHECK:STDOUT:     %return.patt: %pattern_type.af3 = return_slot_pattern %return.param_patt, %Result.loc25 [concrete = constants.%return.patt.432]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Core.ref.loc25: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Result.ref.loc25: %Result.type = name_ref Result, imports.%Core.Result.6a4 [concrete = constants.%Result.generic]
// CHECK:STDOUT:     %i32.loc25_33: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %i32.loc25_38: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %Result.loc25: type = class_type @Result, @Result(constants.%i32, constants.%i32) [concrete = constants.%Result.355]
// CHECK:STDOUT:     %.loc25_41.4: Core.Form = init_form %Result.loc25 [concrete = constants.%.170]
// CHECK:STDOUT:     %n.param: %i32 = value_param call_param0
// CHECK:STDOUT:     %i32.loc25_13: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %n: %i32 = wrapper_binding n, %n.param
// CHECK:STDOUT:     %return.param: ref %Result.355 = out_param call_param1
// CHECK:STDOUT:     %return: ref %Result.355 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Argument.decl: %Argument.type = fn_decl @Argument [concrete = constants.%Argument] {
// CHECK:STDOUT:     %n.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%n.param_patt]
// CHECK:STDOUT:     %n.patt: %pattern_type.d94 = wrapper_binding_pattern n, %n.param_patt [concrete = constants.%n.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.af3 = out_param_pattern [concrete = constants.%return.param_patt.eff]
// CHECK:STDOUT:     %return.patt: %pattern_type.af3 = return_slot_pattern %return.param_patt, %Result.loc31 [concrete = constants.%return.patt.432]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Core.ref.loc31: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Result.ref.loc31: %Result.type = name_ref Result, imports.%Core.Result.6a4 [concrete = constants.%Result.generic]
// CHECK:STDOUT:     %i32.loc31_36: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %i32.loc31_41: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %Result.loc31: type = class_type @Result, @Result(constants.%i32, constants.%i32) [concrete = constants.%Result.355]
// CHECK:STDOUT:     %.loc31_44.3: Core.Form = init_form %Result.loc31 [concrete = constants.%.170]
// CHECK:STDOUT:     %n.param: %i32 = value_param call_param0
// CHECK:STDOUT:     %i32.loc31_16: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %n: %i32 = wrapper_binding n, %n.param
// CHECK:STDOUT:     %return.param: ref %Result.355 = out_param call_param1
// CHECK:STDOUT:     %return: ref %Result.355 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Basic(%n.param: %i32) -> out %return.param: %Result.355 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %f.var: ref %i32 = var_storage %f.var_patt
// CHECK:STDOUT:   %Open.ref: %Open.type = name_ref Open, file.%Open.decl [concrete = constants.%Open]
// CHECK:STDOUT:   %n.ref: %i32 = name_ref n, %n
// CHECK:STDOUT:   %.loc13_22.1: ref %Result.355 = temporary_storage
// CHECK:STDOUT:   %Open.call: init %Result.355 to %.loc13_22.1 = call %Open.ref(%n.ref)
// CHECK:STDOUT:   %.loc13_22.2: ref %Result.355 = temporary %.loc13_22.1, %Open.call
// CHECK:STDOUT:   %impl.elem2: %.a2c = impl_witness_access constants.%Try.impl_witness.673, element2 [concrete = constants.%Result.as.Try.impl.Branch.77b]
// CHECK:STDOUT:   %bound_method.loc13_23.1: <bound method> = bound_method %.loc13_22.2, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc13_23.1: <specific function> = specific_function %impl.elem2, @Result.as.Try.impl.Branch(constants.%i32, constants.%i32) [concrete = constants.%Result.as.Try.impl.Branch.specific_fn.eda]
// CHECK:STDOUT:   %bound_method.loc13_23.2: <bound method> = bound_method %.loc13_22.2, %specific_fn.loc13_23.1
// CHECK:STDOUT:   %.loc13_23.1: ref %ControlFlow.dfc = temporary_storage
// CHECK:STDOUT:   %.loc13_22.3: %Result.355 = acquire_value %.loc13_22.2
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.call: init %ControlFlow.dfc to %.loc13_23.1 = call %bound_method.loc13_23.2(%.loc13_22.3)
// CHECK:STDOUT:   %.loc13_23.2: ref %ControlFlow.dfc = temporary %.loc13_23.1, %Result.as.Try.impl.Branch.call
// CHECK:STDOUT:   %int_1.loc13: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc13_23.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc13_23.3: <bound method> = bound_method %int_1.loc13, %impl.elem0.loc13_23.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143]
// CHECK:STDOUT:   %specific_fn.loc13_23.2: <specific function> = specific_function %impl.elem0.loc13_23.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc13_23.4: <bound method> = bound_method %int_1.loc13, %specific_fn.loc13_23.2 [concrete = constants.%bound_method.47f]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13: init %u1 = call %bound_method.loc13_23.4(%int_1.loc13) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc13_23.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc13_23.4: %u1 = converted %int_1.loc13, %.loc13_23.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc13_23.5: ref %u1 = class_element_access %.loc13_23.2, element0
// CHECK:STDOUT:   %impl.elem0.loc13_23.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc13_23.5: <bound method> = bound_method %.loc13_23.4, %impl.elem0.loc13_23.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc13_23.3: <specific function> = specific_function %impl.elem0.loc13_23.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc13_23.6: <bound method> = bound_method %.loc13_23.4, %specific_fn.loc13_23.3 [concrete = constants.%bound_method.87c]
// CHECK:STDOUT:   %.loc13_23.6: %u1 = acquire_value %.loc13_23.5
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc13_23.6(%.loc13_23.4, %.loc13_23.6)
// CHECK:STDOUT:   %.loc13_23.7: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc13_23.8: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc13_23.7
// CHECK:STDOUT:   if %.loc13_23.8 br !.loc13_23.1 else br !.loc13_23.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc13_23.1:
// CHECK:STDOUT:   %.loc13_23.9: ref %.fbf = class_element_access %.loc13_23.2, element1
// CHECK:STDOUT:   %.loc13_23.10: ref %tuple.type.294 = class_element_access %.loc13_23.9, element1
// CHECK:STDOUT:   %tuple.elem0.loc13_23.1: ref %i32 = tuple_access %.loc13_23.10, element0
// CHECK:STDOUT:   %.loc13_23.11: %i32 = acquire_value %tuple.elem0.loc13_23.1
// CHECK:STDOUT:   %Try.facet: %Try.type = facet_value constants.%Result.355, (constants.%Try.impl_witness.673) [concrete = constants.%Try.facet.105]
// CHECK:STDOUT:   %.loc13_23.12: %Try.type = converted constants.%Result.355, %Try.facet [concrete = constants.%Try.facet.105]
// CHECK:STDOUT:   %impl.elem3: %.807 = impl_witness_access constants.%Try.impl_witness.673, element3 [concrete = constants.%Result.as.Try.impl.FromBreak.daf]
// CHECK:STDOUT:   %specific_fn.loc13_23.4: <specific function> = specific_function %impl.elem3, @Result.as.Try.impl.FromBreak(constants.%i32, constants.%i32) [concrete = constants.%Result.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   %.loc12_41.1: ref %Result.355 = splice_block %return.param {}
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.call: init %Result.355 to %.loc12_41.1 = call %specific_fn.loc13_23.4(%.loc13_23.11)
// CHECK:STDOUT:   %Destroy.facet.loc13_23.1: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc13_23.13: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc13_23.1 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %Destroy.facet.loc13_23.2: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc13_23.14: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc13_23.2 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc13_23.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc13_23.2)
// CHECK:STDOUT:   %Destroy.facet.loc13_22.1: %Destroy.type = facet_value constants.%Result.355, (constants.%DestroyImpl.impl_witness.d7d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.c95]
// CHECK:STDOUT:   %.loc13_22.4: %Destroy.type = converted constants.%Result.355, %Destroy.facet.loc13_22.1 [concrete = constants.%Destroy.facet.c95]
// CHECK:STDOUT:   %Destroy.facet.loc13_22.2: %Destroy.type = facet_value constants.%Result.355, (constants.%DestroyImpl.impl_witness.d7d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.c95]
// CHECK:STDOUT:   %.loc13_22.5: %Destroy.type = converted constants.%Result.355, %Destroy.facet.loc13_22.2 [concrete = constants.%Destroy.facet.c95]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc13_22.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc13_22.2)
// CHECK:STDOUT:   %Destroy.facet.loc13_3.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc13_3.1: %Destroy.type = converted constants.%i32, %Destroy.facet.loc13_3.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc13_3.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc13_3.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc13_3.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc13_3.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%f.var)
// CHECK:STDOUT:   return %Result.as.Try.impl.FromBreak.call to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc13_23.2:
// CHECK:STDOUT:   %.loc13_23.15: ref %.fbf = class_element_access %.loc13_23.2, element1
// CHECK:STDOUT:   %.loc13_23.16: ref %tuple.type.294 = class_element_access %.loc13_23.15, element0
// CHECK:STDOUT:   %tuple.elem0.loc13_23.2: ref %i32 = tuple_access %.loc13_23.16, element0
// CHECK:STDOUT:   %.loc13_23.17: %i32 = acquire_value %tuple.elem0.loc13_23.2
// CHECK:STDOUT:   %impl.elem0.loc13_23.3: %.2b9 = impl_witness_access constants.%Copy.impl_witness.8af, element0 [concrete = constants.%Int.as.Copy.impl.Op.cae]
// CHECK:STDOUT:   %bound_method.loc13_23.7: <bound method> = bound_method %.loc13_23.17, %impl.elem0.loc13_23.3
// CHECK:STDOUT:   %specific_fn.loc13_23.5: <specific function> = specific_function %impl.elem0.loc13_23.3, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc13_23.8: <bound method> = bound_method %.loc13_23.17, %specific_fn.loc13_23.5
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc13_23.8(%.loc13_23.17)
// CHECK:STDOUT:   assign %f.var, %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:   %i32.loc13: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %f: ref %i32 = wrapper_binding f, %f.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %f.patt: %pattern_type.d94 = ref_binding_pattern f [concrete = constants.%f.patt]
// CHECK:STDOUT:     %f.var_patt: %pattern_type.d94 = var_pattern %f.patt [concrete = constants.%f.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.ref.loc14: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %Result.ref.loc14: %Result.type = name_ref Result, imports.%Core.Result.6a4 [concrete = constants.%Result.generic]
// CHECK:STDOUT:   %i32.loc14_22: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %i32.loc14_27: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %Result.loc14: type = class_type @Result, @Result(constants.%i32, constants.%i32) [concrete = constants.%Result.355]
// CHECK:STDOUT:   %.loc14_31: %Result.Success.type.fd8 = specific_constant imports.%Core.import_ref.5a4, @Result(constants.%i32, constants.%i32) [concrete = constants.%Result.Success.4f7]
// CHECK:STDOUT:   %Success.ref: %Result.Success.type.fd8 = name_ref Success, %.loc14_31 [concrete = constants.%Result.Success.4f7]
// CHECK:STDOUT:   %f.ref: ref %i32 = name_ref f, %f
// CHECK:STDOUT:   %int_1.loc14: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem1: %.e3c = impl_witness_access constants.%AddWith.impl_witness.84c, element1 [concrete = constants.%Int.as.AddWith.impl.Op.6ce685.2]
// CHECK:STDOUT:   %bound_method.loc14_42.1: <bound method> = bound_method %f.ref, %impl.elem1
// CHECK:STDOUT:   %specific_fn.loc14_42: <specific function> = specific_function %impl.elem1, @Int.as.AddWith.impl.Op.2(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.187e55.1]
// CHECK:STDOUT:   %bound_method.loc14_42.2: <bound method> = bound_method %f.ref, %specific_fn.loc14_42
// CHECK:STDOUT:   %.loc14_40: %i32 = acquire_value %f.ref
// CHECK:STDOUT:   %.loc14_42.1: %Int.as.AddWith.impl.Op.type.b5eb5d.1 = specific_constant imports.%Core.Op.a06, @Int.as.AddWith.impl.f3c(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%Int.as.AddWith.impl.Op.6ce685.1]
// CHECK:STDOUT:   %Op.ref: %Int.as.AddWith.impl.Op.type.b5eb5d.1 = name_ref Op, %.loc14_42.1 [concrete = constants.%Int.as.AddWith.impl.Op.6ce685.1]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.bound: <bound method> = bound_method %.loc14_40, %Op.ref
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn: <specific function> = specific_function %Op.ref, @Int.as.AddWith.impl.Op.3(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.187e55.2]
// CHECK:STDOUT:   %bound_method.loc14_42.3: <bound method> = bound_method %.loc14_40, %Int.as.AddWith.impl.Op.specific_fn
// CHECK:STDOUT:   %impl.elem0.loc14: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc14_44.1: <bound method> = bound_method %int_1.loc14, %impl.elem0.loc14 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.282]
// CHECK:STDOUT:   %specific_fn.loc14_44: <specific function> = specific_function %impl.elem0.loc14, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc14_44.2: <bound method> = bound_method %int_1.loc14, %specific_fn.loc14_44 [concrete = constants.%bound_method.3bd]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc14: init %i32 = call %bound_method.loc14_44.2(%int_1.loc14) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc14_44.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc14 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc14_44.2: %i32 = converted %int_1.loc14, %.loc14_44.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call: init %i32 = call %bound_method.loc14_42.3(%.loc14_40, %.loc14_44.2)
// CHECK:STDOUT:   %Result.Success.specific_fn: <specific function> = specific_function %Success.ref, @Result.Success(constants.%i32, constants.%i32) [concrete = constants.%Result.Success.specific_fn]
// CHECK:STDOUT:   %.loc12_41.2: ref %Result.355 = splice_block %return.param {}
// CHECK:STDOUT:   %.loc14_42.2: %i32 = value_of_initializer %Int.as.AddWith.impl.Op.call
// CHECK:STDOUT:   %.loc14_42.3: %i32 = converted %Int.as.AddWith.impl.Op.call, %.loc14_42.2
// CHECK:STDOUT:   %Result.Success.call: init %Result.355 to %.loc12_41.2 = call %Result.Success.specific_fn(%.loc14_42.3)
// CHECK:STDOUT:   %Destroy.facet.loc13_23.3: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc13_23.18: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc13_23.3 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %Destroy.facet.loc13_23.4: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc13_23.19: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc13_23.4 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc13_23.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%.loc13_23.2)
// CHECK:STDOUT:   %Destroy.facet.loc13_22.3: %Destroy.type = facet_value constants.%Result.355, (constants.%DestroyImpl.impl_witness.d7d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.c95]
// CHECK:STDOUT:   %.loc13_22.6: %Destroy.type = converted constants.%Result.355, %Destroy.facet.loc13_22.3 [concrete = constants.%Destroy.facet.c95]
// CHECK:STDOUT:   %Destroy.facet.loc13_22.4: %Destroy.type = facet_value constants.%Result.355, (constants.%DestroyImpl.impl_witness.d7d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.c95]
// CHECK:STDOUT:   %.loc13_22.7: %Destroy.type = converted constants.%Result.355, %Destroy.facet.loc13_22.4 [concrete = constants.%Destroy.facet.c95]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc13_22.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.5(%.loc13_22.2)
// CHECK:STDOUT:   %Destroy.facet.loc13_3.3: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc13_3.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc13_3.3 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc13_3.4: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc13_3.4: %Destroy.type = converted constants.%i32, %Destroy.facet.loc13_3.4 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc13_3.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.6(%f.var)
// CHECK:STDOUT:   return %Result.Success.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_23.1(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_23.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_23.3(%self.param: ref %tuple.type.294) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %tuple.elem0: ref %i32 = tuple_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc13_23.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc13_23.1: %Destroy.type = converted constants.%i32, %Destroy.facet.loc13_23.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc13_23.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc13_23.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc13_23.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%tuple.elem0)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_23.4(%self.param: ref %.fbf) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_23.5(%self.param: ref %struct_type.discriminant.payload.e33) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc13_23.1: ref %.fbf = struct_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc13_23.1: %Destroy.type = facet_value constants.%.fbf, (constants.%DestroyImpl.impl_witness.d40, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.eb0]
// CHECK:STDOUT:   %.loc13_23.2: %Destroy.type = converted constants.%.fbf, %Destroy.facet.loc13_23.1 [concrete = constants.%Destroy.facet.eb0]
// CHECK:STDOUT:   %Destroy.facet.loc13_23.2: %Destroy.type = facet_value constants.%.fbf, (constants.%DestroyImpl.impl_witness.d40, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.eb0]
// CHECK:STDOUT:   %.loc13_23.3: %Destroy.type = converted constants.%.fbf, %Destroy.facet.loc13_23.2 [concrete = constants.%Destroy.facet.eb0]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc13_23.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc13_23.1)
// CHECK:STDOUT:   %.loc13_23.4: ref %u1 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc13_23.3: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc13_23.5: %Destroy.type = converted constants.%u1, %Destroy.facet.loc13_23.3 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %Destroy.facet.loc13_23.4: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc13_23.6: %Destroy.type = converted constants.%u1, %Destroy.facet.loc13_23.4 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc13_23.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc13_23.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_23.6(%self.param: ref %ControlFlow.dfc) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_22.1(%self.param: ref %.145) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_22.2(%self.param: ref %struct_type.discriminant.payload.6bc) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc13_22.1: ref %.145 = struct_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc13_22.1: %Destroy.type = facet_value constants.%.145, (constants.%DestroyImpl.impl_witness.39f, constants.%custom_witness.b80ef6.7) [concrete = constants.%Destroy.facet.937]
// CHECK:STDOUT:   %.loc13_22.2: %Destroy.type = converted constants.%.145, %Destroy.facet.loc13_22.1 [concrete = constants.%Destroy.facet.937]
// CHECK:STDOUT:   %Destroy.facet.loc13_22.2: %Destroy.type = facet_value constants.%.145, (constants.%DestroyImpl.impl_witness.39f, constants.%custom_witness.b80ef6.7) [concrete = constants.%Destroy.facet.937]
// CHECK:STDOUT:   %.loc13_22.3: %Destroy.type = converted constants.%.145, %Destroy.facet.loc13_22.2 [concrete = constants.%Destroy.facet.937]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc13_22.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc13_22.1)
// CHECK:STDOUT:   %.loc13_22.4: ref %u1 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc13_22.3: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc13_22.5: %Destroy.type = converted constants.%u1, %Destroy.facet.loc13_22.3 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %Destroy.facet.loc13_22.4: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc13_22.6: %Destroy.type = converted constants.%u1, %Destroy.facet.loc13_22.4 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc13_22.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc13_22.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_22.3(%self.param: ref %Result.355) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Statement(%n.param: %i32) -> out %return.param: %Result.355 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Open.ref: %Open.type = name_ref Open, file.%Open.decl [concrete = constants.%Open]
// CHECK:STDOUT:   %n.ref.loc19: %i32 = name_ref n, %n
// CHECK:STDOUT:   %.loc19_9.1: ref %Result.355 = temporary_storage
// CHECK:STDOUT:   %Open.call: init %Result.355 to %.loc19_9.1 = call %Open.ref(%n.ref.loc19)
// CHECK:STDOUT:   %.loc19_9.2: ref %Result.355 = temporary %.loc19_9.1, %Open.call
// CHECK:STDOUT:   %impl.elem2: %.a2c = impl_witness_access constants.%Try.impl_witness.673, element2 [concrete = constants.%Result.as.Try.impl.Branch.77b]
// CHECK:STDOUT:   %bound_method.loc19_10.1: <bound method> = bound_method %.loc19_9.2, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc19_10.1: <specific function> = specific_function %impl.elem2, @Result.as.Try.impl.Branch(constants.%i32, constants.%i32) [concrete = constants.%Result.as.Try.impl.Branch.specific_fn.eda]
// CHECK:STDOUT:   %bound_method.loc19_10.2: <bound method> = bound_method %.loc19_9.2, %specific_fn.loc19_10.1
// CHECK:STDOUT:   %.loc19_10.1: ref %ControlFlow.dfc = temporary_storage
// CHECK:STDOUT:   %.loc19_9.3: %Result.355 = acquire_value %.loc19_9.2
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.call: init %ControlFlow.dfc to %.loc19_10.1 = call %bound_method.loc19_10.2(%.loc19_9.3)
// CHECK:STDOUT:   %.loc19_10.2: ref %ControlFlow.dfc = temporary %.loc19_10.1, %Result.as.Try.impl.Branch.call
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc19_10.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc19_10.3: <bound method> = bound_method %int_1, %impl.elem0.loc19_10.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143]
// CHECK:STDOUT:   %specific_fn.loc19_10.2: <specific function> = specific_function %impl.elem0.loc19_10.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc19_10.4: <bound method> = bound_method %int_1, %specific_fn.loc19_10.2 [concrete = constants.%bound_method.47f]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u1 = call %bound_method.loc19_10.4(%int_1) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc19_10.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc19_10.4: %u1 = converted %int_1, %.loc19_10.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc19_10.5: ref %u1 = class_element_access %.loc19_10.2, element0
// CHECK:STDOUT:   %impl.elem0.loc19_10.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc19_10.5: <bound method> = bound_method %.loc19_10.4, %impl.elem0.loc19_10.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc19_10.3: <specific function> = specific_function %impl.elem0.loc19_10.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc19_10.6: <bound method> = bound_method %.loc19_10.4, %specific_fn.loc19_10.3 [concrete = constants.%bound_method.87c]
// CHECK:STDOUT:   %.loc19_10.6: %u1 = acquire_value %.loc19_10.5
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc19_10.6(%.loc19_10.4, %.loc19_10.6)
// CHECK:STDOUT:   %.loc19_10.7: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc19_10.8: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc19_10.7
// CHECK:STDOUT:   if %.loc19_10.8 br !.loc19_10.1 else br !.loc19_10.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc19_10.1:
// CHECK:STDOUT:   %.loc19_10.9: ref %.fbf = class_element_access %.loc19_10.2, element1
// CHECK:STDOUT:   %.loc19_10.10: ref %tuple.type.294 = class_element_access %.loc19_10.9, element1
// CHECK:STDOUT:   %tuple.elem0.loc19_10.1: ref %i32 = tuple_access %.loc19_10.10, element0
// CHECK:STDOUT:   %.loc19_10.11: %i32 = acquire_value %tuple.elem0.loc19_10.1
// CHECK:STDOUT:   %Try.facet: %Try.type = facet_value constants.%Result.355, (constants.%Try.impl_witness.673) [concrete = constants.%Try.facet.105]
// CHECK:STDOUT:   %.loc19_10.12: %Try.type = converted constants.%Result.355, %Try.facet [concrete = constants.%Try.facet.105]
// CHECK:STDOUT:   %impl.elem3: %.807 = impl_witness_access constants.%Try.impl_witness.673, element3 [concrete = constants.%Result.as.Try.impl.FromBreak.daf]
// CHECK:STDOUT:   %specific_fn.loc19_10.4: <specific function> = specific_function %impl.elem3, @Result.as.Try.impl.FromBreak(constants.%i32, constants.%i32) [concrete = constants.%Result.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   %.loc18_45.1: ref %Result.355 = splice_block %return.param {}
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.call: init %Result.355 to %.loc18_45.1 = call %specific_fn.loc19_10.4(%.loc19_10.11)
// CHECK:STDOUT:   %Destroy.facet.loc19_10.1: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc19_10.13: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc19_10.1 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %Destroy.facet.loc19_10.2: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc19_10.14: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc19_10.2 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc19_10.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc19_10.2)
// CHECK:STDOUT:   %Destroy.facet.loc19_9.1: %Destroy.type = facet_value constants.%Result.355, (constants.%DestroyImpl.impl_witness.d7d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.c95]
// CHECK:STDOUT:   %.loc19_9.4: %Destroy.type = converted constants.%Result.355, %Destroy.facet.loc19_9.1 [concrete = constants.%Destroy.facet.c95]
// CHECK:STDOUT:   %Destroy.facet.loc19_9.2: %Destroy.type = facet_value constants.%Result.355, (constants.%DestroyImpl.impl_witness.d7d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.c95]
// CHECK:STDOUT:   %.loc19_9.5: %Destroy.type = converted constants.%Result.355, %Destroy.facet.loc19_9.2 [concrete = constants.%Destroy.facet.c95]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc19_9.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc19_9.2)
// CHECK:STDOUT:   return %Result.as.Try.impl.FromBreak.call to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc19_10.2:
// CHECK:STDOUT:   %.loc19_10.15: ref %.fbf = class_element_access %.loc19_10.2, element1
// CHECK:STDOUT:   %.loc19_10.16: ref %tuple.type.294 = class_element_access %.loc19_10.15, element0
// CHECK:STDOUT:   %tuple.elem0.loc19_10.2: ref %i32 = tuple_access %.loc19_10.16, element0
// CHECK:STDOUT:   %.loc19_10.17: %i32 = acquire_value %tuple.elem0.loc19_10.2
// CHECK:STDOUT:   %Destroy.facet.loc19_10.3: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc19_10.18: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc19_10.3 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %Destroy.facet.loc19_10.4: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc19_10.19: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc19_10.4 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc19_10.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%.loc19_10.2)
// CHECK:STDOUT:   %Destroy.facet.loc19_9.3: %Destroy.type = facet_value constants.%Result.355, (constants.%DestroyImpl.impl_witness.d7d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.c95]
// CHECK:STDOUT:   %.loc19_9.6: %Destroy.type = converted constants.%Result.355, %Destroy.facet.loc19_9.3 [concrete = constants.%Destroy.facet.c95]
// CHECK:STDOUT:   %Destroy.facet.loc19_9.4: %Destroy.type = facet_value constants.%Result.355, (constants.%DestroyImpl.impl_witness.d7d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.c95]
// CHECK:STDOUT:   %.loc19_9.7: %Destroy.type = converted constants.%Result.355, %Destroy.facet.loc19_9.4 [concrete = constants.%Destroy.facet.c95]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc19_9.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%.loc19_9.2)
// CHECK:STDOUT:   %Core.ref.loc20: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %Result.ref.loc20: %Result.type = name_ref Result, imports.%Core.Result.6a4 [concrete = constants.%Result.generic]
// CHECK:STDOUT:   %i32.loc20_22: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %i32.loc20_27: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %Result.loc20: type = class_type @Result, @Result(constants.%i32, constants.%i32) [concrete = constants.%Result.355]
// CHECK:STDOUT:   %.loc20: %Result.Success.type.fd8 = specific_constant imports.%Core.import_ref.5a4, @Result(constants.%i32, constants.%i32) [concrete = constants.%Result.Success.4f7]
// CHECK:STDOUT:   %Success.ref: %Result.Success.type.fd8 = name_ref Success, %.loc20 [concrete = constants.%Result.Success.4f7]
// CHECK:STDOUT:   %n.ref.loc20: %i32 = name_ref n, %n
// CHECK:STDOUT:   %Result.Success.specific_fn: <specific function> = specific_function %Success.ref, @Result.Success(constants.%i32, constants.%i32) [concrete = constants.%Result.Success.specific_fn]
// CHECK:STDOUT:   %.loc18_45.2: ref %Result.355 = splice_block %return.param {}
// CHECK:STDOUT:   %Result.Success.call: init %Result.355 to %.loc18_45.2 = call %Result.Success.specific_fn(%n.ref.loc20)
// CHECK:STDOUT:   return %Result.Success.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Chain(%n.param: %i32) -> out %return.param: %Result.355 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %t.var: ref %i32 = var_storage %t.var_patt
// CHECK:STDOUT:   %Open.ref.loc26_16: %Open.type = name_ref Open, file.%Open.decl [concrete = constants.%Open]
// CHECK:STDOUT:   %Open.ref.loc26_21: %Open.type = name_ref Open, file.%Open.decl [concrete = constants.%Open]
// CHECK:STDOUT:   %n.ref: %i32 = name_ref n, %n
// CHECK:STDOUT:   %.loc26_27.1: ref %Result.355 = temporary_storage
// CHECK:STDOUT:   %Open.call.loc26_27: init %Result.355 to %.loc26_27.1 = call %Open.ref.loc26_21(%n.ref)
// CHECK:STDOUT:   %.loc26_27.2: ref %Result.355 = temporary %.loc26_27.1, %Open.call.loc26_27
// CHECK:STDOUT:   %impl.elem2.loc26_28: %.a2c = impl_witness_access constants.%Try.impl_witness.673, element2 [concrete = constants.%Result.as.Try.impl.Branch.77b]
// CHECK:STDOUT:   %bound_method.loc26_28.1: <bound method> = bound_method %.loc26_27.2, %impl.elem2.loc26_28
// CHECK:STDOUT:   %specific_fn.loc26_28.1: <specific function> = specific_function %impl.elem2.loc26_28, @Result.as.Try.impl.Branch(constants.%i32, constants.%i32) [concrete = constants.%Result.as.Try.impl.Branch.specific_fn.eda]
// CHECK:STDOUT:   %bound_method.loc26_28.2: <bound method> = bound_method %.loc26_27.2, %specific_fn.loc26_28.1
// CHECK:STDOUT:   %.loc26_28.1: ref %ControlFlow.dfc = temporary_storage
// CHECK:STDOUT:   %.loc26_27.3: %Result.355 = acquire_value %.loc26_27.2
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.call.loc26_28: init %ControlFlow.dfc to %.loc26_28.1 = call %bound_method.loc26_28.2(%.loc26_27.3)
// CHECK:STDOUT:   %.loc26_28.2: ref %ControlFlow.dfc = temporary %.loc26_28.1, %Result.as.Try.impl.Branch.call.loc26_28
// CHECK:STDOUT:   %int_1.loc26_28: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc26_28.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc26_28.3: <bound method> = bound_method %int_1.loc26_28, %impl.elem0.loc26_28.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143]
// CHECK:STDOUT:   %specific_fn.loc26_28.2: <specific function> = specific_function %impl.elem0.loc26_28.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc26_28.4: <bound method> = bound_method %int_1.loc26_28, %specific_fn.loc26_28.2 [concrete = constants.%bound_method.47f]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc26_28: init %u1 = call %bound_method.loc26_28.4(%int_1.loc26_28) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc26_28.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc26_28 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc26_28.4: %u1 = converted %int_1.loc26_28, %.loc26_28.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc26_28.5: ref %u1 = class_element_access %.loc26_28.2, element0
// CHECK:STDOUT:   %impl.elem0.loc26_28.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc26_28.5: <bound method> = bound_method %.loc26_28.4, %impl.elem0.loc26_28.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc26_28.3: <specific function> = specific_function %impl.elem0.loc26_28.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc26_28.6: <bound method> = bound_method %.loc26_28.4, %specific_fn.loc26_28.3 [concrete = constants.%bound_method.87c]
// CHECK:STDOUT:   %.loc26_28.6: %u1 = acquire_value %.loc26_28.5
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc26_28: init bool = call %bound_method.loc26_28.6(%.loc26_28.4, %.loc26_28.6)
// CHECK:STDOUT:   %.loc26_28.7: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc26_28
// CHECK:STDOUT:   %.loc26_28.8: bool = converted %UInt.as.EqWith.impl.Equal.call.loc26_28, %.loc26_28.7
// CHECK:STDOUT:   if %.loc26_28.8 br !.loc26_28.1 else br !.loc26_28.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc26_28.1:
// CHECK:STDOUT:   %.loc26_28.9: ref %.fbf = class_element_access %.loc26_28.2, element1
// CHECK:STDOUT:   %.loc26_28.10: ref %tuple.type.294 = class_element_access %.loc26_28.9, element1
// CHECK:STDOUT:   %tuple.elem0.loc26_28.1: ref %i32 = tuple_access %.loc26_28.10, element0
// CHECK:STDOUT:   %.loc26_28.11: %i32 = acquire_value %tuple.elem0.loc26_28.1
// CHECK:STDOUT:   %Try.facet.loc26_28: %Try.type = facet_value constants.%Result.355, (constants.%Try.impl_witness.673) [concrete = constants.%Try.facet.105]
// CHECK:STDOUT:   %.loc26_28.12: %Try.type = converted constants.%Result.355, %Try.facet.loc26_28 [concrete = constants.%Try.facet.105]
// CHECK:STDOUT:   %impl.elem3.loc26_28: %.807 = impl_witness_access constants.%Try.impl_witness.673, element3 [concrete = constants.%Result.as.Try.impl.FromBreak.daf]
// CHECK:STDOUT:   %specific_fn.loc26_28.4: <specific function> = specific_function %impl.elem3.loc26_28, @Result.as.Try.impl.FromBreak(constants.%i32, constants.%i32) [concrete = constants.%Result.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   %.loc25_41.1: ref %Result.355 = splice_block %return.param {}
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.call.loc26_28: init %Result.355 to %.loc25_41.1 = call %specific_fn.loc26_28.4(%.loc26_28.11)
// CHECK:STDOUT:   %Destroy.facet.loc26_28.1: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc26_28.13: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc26_28.1 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %Destroy.facet.loc26_28.2: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc26_28.14: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc26_28.2 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc26_28.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc26_28.2)
// CHECK:STDOUT:   %Destroy.facet.loc26_27.1: %Destroy.type = facet_value constants.%Result.355, (constants.%DestroyImpl.impl_witness.d7d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.c95]
// CHECK:STDOUT:   %.loc26_27.4: %Destroy.type = converted constants.%Result.355, %Destroy.facet.loc26_27.1 [concrete = constants.%Destroy.facet.c95]
// CHECK:STDOUT:   %Destroy.facet.loc26_27.2: %Destroy.type = facet_value constants.%Result.355, (constants.%DestroyImpl.impl_witness.d7d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.c95]
// CHECK:STDOUT:   %.loc26_27.5: %Destroy.type = converted constants.%Result.355, %Destroy.facet.loc26_27.2 [concrete = constants.%Destroy.facet.c95]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc26_27.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc26_27.2)
// CHECK:STDOUT:   %Destroy.facet.loc26_3.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc26_3.1: %Destroy.type = converted constants.%i32, %Destroy.facet.loc26_3.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc26_3.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc26_3.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc26_3.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc26_3.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%t.var)
// CHECK:STDOUT:   return %Result.as.Try.impl.FromBreak.call.loc26_28 to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc26_28.2:
// CHECK:STDOUT:   %.loc26_28.15: ref %.fbf = class_element_access %.loc26_28.2, element1
// CHECK:STDOUT:   %.loc26_28.16: ref %tuple.type.294 = class_element_access %.loc26_28.15, element0
// CHECK:STDOUT:   %tuple.elem0.loc26_28.2: ref %i32 = tuple_access %.loc26_28.16, element0
// CHECK:STDOUT:   %.loc26_28.17: %i32 = acquire_value %tuple.elem0.loc26_28.2
// CHECK:STDOUT:   %.loc26_29.1: ref %Result.355 = temporary_storage
// CHECK:STDOUT:   %Open.call.loc26_29: init %Result.355 to %.loc26_29.1 = call %Open.ref.loc26_16(%.loc26_28.17)
// CHECK:STDOUT:   %.loc26_29.2: ref %Result.355 = temporary %.loc26_29.1, %Open.call.loc26_29
// CHECK:STDOUT:   %impl.elem2.loc26_30: %.a2c = impl_witness_access constants.%Try.impl_witness.673, element2 [concrete = constants.%Result.as.Try.impl.Branch.77b]
// CHECK:STDOUT:   %bound_method.loc26_30.1: <bound method> = bound_method %.loc26_29.2, %impl.elem2.loc26_30
// CHECK:STDOUT:   %specific_fn.loc26_30.1: <specific function> = specific_function %impl.elem2.loc26_30, @Result.as.Try.impl.Branch(constants.%i32, constants.%i32) [concrete = constants.%Result.as.Try.impl.Branch.specific_fn.eda]
// CHECK:STDOUT:   %bound_method.loc26_30.2: <bound method> = bound_method %.loc26_29.2, %specific_fn.loc26_30.1
// CHECK:STDOUT:   %.loc26_30.1: ref %ControlFlow.dfc = temporary_storage
// CHECK:STDOUT:   %.loc26_29.3: %Result.355 = acquire_value %.loc26_29.2
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.call.loc26_30: init %ControlFlow.dfc to %.loc26_30.1 = call %bound_method.loc26_30.2(%.loc26_29.3)
// CHECK:STDOUT:   %.loc26_30.2: ref %ControlFlow.dfc = temporary %.loc26_30.1, %Result.as.Try.impl.Branch.call.loc26_30
// CHECK:STDOUT:   %int_1.loc26_30: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc26_30.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc26_30.3: <bound method> = bound_method %int_1.loc26_30, %impl.elem0.loc26_30.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143]
// CHECK:STDOUT:   %specific_fn.loc26_30.2: <specific function> = specific_function %impl.elem0.loc26_30.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc26_30.4: <bound method> = bound_method %int_1.loc26_30, %specific_fn.loc26_30.2 [concrete = constants.%bound_method.47f]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc26_30: init %u1 = call %bound_method.loc26_30.4(%int_1.loc26_30) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc26_30.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc26_30 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc26_30.4: %u1 = converted %int_1.loc26_30, %.loc26_30.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc26_30.5: ref %u1 = class_element_access %.loc26_30.2, element0
// CHECK:STDOUT:   %impl.elem0.loc26_30.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc26_30.5: <bound method> = bound_method %.loc26_30.4, %impl.elem0.loc26_30.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc26_30.3: <specific function> = specific_function %impl.elem0.loc26_30.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc26_30.6: <bound method> = bound_method %.loc26_30.4, %specific_fn.loc26_30.3 [concrete = constants.%bound_method.87c]
// CHECK:STDOUT:   %.loc26_30.6: %u1 = acquire_value %.loc26_30.5
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc26_30: init bool = call %bound_method.loc26_30.6(%.loc26_30.4, %.loc26_30.6)
// CHECK:STDOUT:   %.loc26_30.7: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc26_30
// CHECK:STDOUT:   %.loc26_30.8: bool = converted %UInt.as.EqWith.impl.Equal.call.loc26_30, %.loc26_30.7
// CHECK:STDOUT:   if %.loc26_30.8 br !.loc26_30.1 else br !.loc26_30.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc26_30.1:
// CHECK:STDOUT:   %.loc26_30.9: ref %.fbf = class_element_access %.loc26_30.2, element1
// CHECK:STDOUT:   %.loc26_30.10: ref %tuple.type.294 = class_element_access %.loc26_30.9, element1
// CHECK:STDOUT:   %tuple.elem0.loc26_30.1: ref %i32 = tuple_access %.loc26_30.10, element0
// CHECK:STDOUT:   %.loc26_30.11: %i32 = acquire_value %tuple.elem0.loc26_30.1
// CHECK:STDOUT:   %Try.facet.loc26_30: %Try.type = facet_value constants.%Result.355, (constants.%Try.impl_witness.673) [concrete = constants.%Try.facet.105]
// CHECK:STDOUT:   %.loc26_30.12: %Try.type = converted constants.%Result.355, %Try.facet.loc26_30 [concrete = constants.%Try.facet.105]
// CHECK:STDOUT:   %impl.elem3.loc26_30: %.807 = impl_witness_access constants.%Try.impl_witness.673, element3 [concrete = constants.%Result.as.Try.impl.FromBreak.daf]
// CHECK:STDOUT:   %specific_fn.loc26_30.4: <specific function> = specific_function %impl.elem3.loc26_30, @Result.as.Try.impl.FromBreak(constants.%i32, constants.%i32) [concrete = constants.%Result.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   %.loc25_41.2: ref %Result.355 = splice_block %return.param {}
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.call.loc26_30: init %Result.355 to %.loc25_41.2 = call %specific_fn.loc26_30.4(%.loc26_30.11)
// CHECK:STDOUT:   %Destroy.facet.loc26_30.1: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc26_30.13: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc26_30.1 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %Destroy.facet.loc26_30.2: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc26_30.14: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc26_30.2 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc26_30.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%.loc26_30.2)
// CHECK:STDOUT:   %Destroy.facet.loc26_29.1: %Destroy.type = facet_value constants.%Result.355, (constants.%DestroyImpl.impl_witness.d7d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.c95]
// CHECK:STDOUT:   %.loc26_29.4: %Destroy.type = converted constants.%Result.355, %Destroy.facet.loc26_29.1 [concrete = constants.%Destroy.facet.c95]
// CHECK:STDOUT:   %Destroy.facet.loc26_29.2: %Destroy.type = facet_value constants.%Result.355, (constants.%DestroyImpl.impl_witness.d7d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.c95]
// CHECK:STDOUT:   %.loc26_29.5: %Destroy.type = converted constants.%Result.355, %Destroy.facet.loc26_29.2 [concrete = constants.%Destroy.facet.c95]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc26_29.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.5(%.loc26_29.2)
// CHECK:STDOUT:   %Destroy.facet.loc26_28.3: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc26_28.18: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc26_28.3 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %Destroy.facet.loc26_28.4: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc26_28.19: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc26_28.4 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc26_28.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.6(%.loc26_28.2)
// CHECK:STDOUT:   %Destroy.facet.loc26_27.3: %Destroy.type = facet_value constants.%Result.355, (constants.%DestroyImpl.impl_witness.d7d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.c95]
// CHECK:STDOUT:   %.loc26_27.6: %Destroy.type = converted constants.%Result.355, %Destroy.facet.loc26_27.3 [concrete = constants.%Destroy.facet.c95]
// CHECK:STDOUT:   %Destroy.facet.loc26_27.4: %Destroy.type = facet_value constants.%Result.355, (constants.%DestroyImpl.impl_witness.d7d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.c95]
// CHECK:STDOUT:   %.loc26_27.7: %Destroy.type = converted constants.%Result.355, %Destroy.facet.loc26_27.4 [concrete = constants.%Destroy.facet.c95]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc26_27.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.7(%.loc26_27.2)
// CHECK:STDOUT:   %Destroy.facet.loc26_3.3: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc26_3.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc26_3.3 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc26_3.4: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc26_3.4: %Destroy.type = converted constants.%i32, %Destroy.facet.loc26_3.4 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc26_3.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.8(%t.var)
// CHECK:STDOUT:   return %Result.as.Try.impl.FromBreak.call.loc26_30 to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc26_30.2:
// CHECK:STDOUT:   %.loc26_30.15: ref %.fbf = class_element_access %.loc26_30.2, element1
// CHECK:STDOUT:   %.loc26_30.16: ref %tuple.type.294 = class_element_access %.loc26_30.15, element0
// CHECK:STDOUT:   %tuple.elem0.loc26_30.2: ref %i32 = tuple_access %.loc26_30.16, element0
// CHECK:STDOUT:   %.loc26_30.17: %i32 = acquire_value %tuple.elem0.loc26_30.2
// CHECK:STDOUT:   %impl.elem0.loc26_30.3: %.2b9 = impl_witness_access constants.%Copy.impl_witness.8af, element0 [concrete = constants.%Int.as.Copy.impl.Op.cae]
// CHECK:STDOUT:   %bound_method.loc26_30.7: <bound method> = bound_method %.loc26_30.17, %impl.elem0.loc26_30.3
// CHECK:STDOUT:   %specific_fn.loc26_30.5: <specific function> = specific_function %impl.elem0.loc26_30.3, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc26_30.8: <bound method> = bound_method %.loc26_30.17, %specific_fn.loc26_30.5
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc26_30.8(%.loc26_30.17)
// CHECK:STDOUT:   assign %t.var, %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:   %i32.loc26: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %t: ref %i32 = wrapper_binding t, %t.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %t.patt: %pattern_type.d94 = ref_binding_pattern t [concrete = constants.%t.patt.41d]
// CHECK:STDOUT:     %t.var_patt: %pattern_type.d94 = var_pattern %t.patt [concrete = constants.%t.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.ref.loc27: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %Result.ref.loc27: %Result.type = name_ref Result, imports.%Core.Result.6a4 [concrete = constants.%Result.generic]
// CHECK:STDOUT:   %i32.loc27_22: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %i32.loc27_27: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %Result.loc27: type = class_type @Result, @Result(constants.%i32, constants.%i32) [concrete = constants.%Result.355]
// CHECK:STDOUT:   %.loc27_31: %Result.Success.type.fd8 = specific_constant imports.%Core.import_ref.5a4, @Result(constants.%i32, constants.%i32) [concrete = constants.%Result.Success.4f7]
// CHECK:STDOUT:   %Success.ref: %Result.Success.type.fd8 = name_ref Success, %.loc27_31 [concrete = constants.%Result.Success.4f7]
// CHECK:STDOUT:   %t.ref: ref %i32 = name_ref t, %t
// CHECK:STDOUT:   %Result.Success.specific_fn: <specific function> = specific_function %Success.ref, @Result.Success(constants.%i32, constants.%i32) [concrete = constants.%Result.Success.specific_fn]
// CHECK:STDOUT:   %.loc25_41.3: ref %Result.355 = splice_block %return.param {}
// CHECK:STDOUT:   %.loc27_40: %i32 = acquire_value %t.ref
// CHECK:STDOUT:   %Result.Success.call: init %Result.355 to %.loc25_41.3 = call %Result.Success.specific_fn(%.loc27_40)
// CHECK:STDOUT:   %Destroy.facet.loc26_30.3: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc26_30.18: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc26_30.3 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %Destroy.facet.loc26_30.4: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc26_30.19: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc26_30.4 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc26_30.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.9(%.loc26_30.2)
// CHECK:STDOUT:   %Destroy.facet.loc26_29.3: %Destroy.type = facet_value constants.%Result.355, (constants.%DestroyImpl.impl_witness.d7d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.c95]
// CHECK:STDOUT:   %.loc26_29.6: %Destroy.type = converted constants.%Result.355, %Destroy.facet.loc26_29.3 [concrete = constants.%Destroy.facet.c95]
// CHECK:STDOUT:   %Destroy.facet.loc26_29.4: %Destroy.type = facet_value constants.%Result.355, (constants.%DestroyImpl.impl_witness.d7d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.c95]
// CHECK:STDOUT:   %.loc26_29.7: %Destroy.type = converted constants.%Result.355, %Destroy.facet.loc26_29.4 [concrete = constants.%Destroy.facet.c95]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc26_29.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.10(%.loc26_29.2)
// CHECK:STDOUT:   %Destroy.facet.loc26_28.5: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc26_28.20: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc26_28.5 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %Destroy.facet.loc26_28.6: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc26_28.21: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc26_28.6 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc26_28.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.11(%.loc26_28.2)
// CHECK:STDOUT:   %Destroy.facet.loc26_27.5: %Destroy.type = facet_value constants.%Result.355, (constants.%DestroyImpl.impl_witness.d7d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.c95]
// CHECK:STDOUT:   %.loc26_27.8: %Destroy.type = converted constants.%Result.355, %Destroy.facet.loc26_27.5 [concrete = constants.%Destroy.facet.c95]
// CHECK:STDOUT:   %Destroy.facet.loc26_27.6: %Destroy.type = facet_value constants.%Result.355, (constants.%DestroyImpl.impl_witness.d7d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.c95]
// CHECK:STDOUT:   %.loc26_27.9: %Destroy.type = converted constants.%Result.355, %Destroy.facet.loc26_27.6 [concrete = constants.%Destroy.facet.c95]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc26_27.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.12(%.loc26_27.2)
// CHECK:STDOUT:   %Destroy.facet.loc26_3.5: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc26_3.5: %Destroy.type = converted constants.%i32, %Destroy.facet.loc26_3.5 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc26_3.6: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc26_3.6: %Destroy.type = converted constants.%i32, %Destroy.facet.loc26_3.6 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc26_3.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.13(%t.var)
// CHECK:STDOUT:   return %Result.Success.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Argument(%n.param: %i32) -> out %return.param: %Result.355 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %v.var: ref %i32 = var_storage %v.var_patt
// CHECK:STDOUT:   %Callee.ref: %Callee.type = name_ref Callee, file.%Callee.decl [concrete = constants.%Callee]
// CHECK:STDOUT:   %n.ref.loc32_23: %i32 = name_ref n, %n
// CHECK:STDOUT:   %Open.ref: %Open.type = name_ref Open, file.%Open.decl [concrete = constants.%Open]
// CHECK:STDOUT:   %n.ref.loc32_31: %i32 = name_ref n, %n
// CHECK:STDOUT:   %.loc32_32.1: ref %Result.355 = temporary_storage
// CHECK:STDOUT:   %Open.call: init %Result.355 to %.loc32_32.1 = call %Open.ref(%n.ref.loc32_31)
// CHECK:STDOUT:   %.loc32_32.2: ref %Result.355 = temporary %.loc32_32.1, %Open.call
// CHECK:STDOUT:   %impl.elem2: %.a2c = impl_witness_access constants.%Try.impl_witness.673, element2 [concrete = constants.%Result.as.Try.impl.Branch.77b]
// CHECK:STDOUT:   %bound_method.loc32_33.1: <bound method> = bound_method %.loc32_32.2, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc32_33.1: <specific function> = specific_function %impl.elem2, @Result.as.Try.impl.Branch(constants.%i32, constants.%i32) [concrete = constants.%Result.as.Try.impl.Branch.specific_fn.eda]
// CHECK:STDOUT:   %bound_method.loc32_33.2: <bound method> = bound_method %.loc32_32.2, %specific_fn.loc32_33.1
// CHECK:STDOUT:   %.loc32_33.1: ref %ControlFlow.dfc = temporary_storage
// CHECK:STDOUT:   %.loc32_32.3: %Result.355 = acquire_value %.loc32_32.2
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.call: init %ControlFlow.dfc to %.loc32_33.1 = call %bound_method.loc32_33.2(%.loc32_32.3)
// CHECK:STDOUT:   %.loc32_33.2: ref %ControlFlow.dfc = temporary %.loc32_33.1, %Result.as.Try.impl.Branch.call
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc32_33.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc32_33.3: <bound method> = bound_method %int_1, %impl.elem0.loc32_33.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143]
// CHECK:STDOUT:   %specific_fn.loc32_33.2: <specific function> = specific_function %impl.elem0.loc32_33.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc32_33.4: <bound method> = bound_method %int_1, %specific_fn.loc32_33.2 [concrete = constants.%bound_method.47f]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u1 = call %bound_method.loc32_33.4(%int_1) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc32_33.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc32_33.4: %u1 = converted %int_1, %.loc32_33.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc32_33.5: ref %u1 = class_element_access %.loc32_33.2, element0
// CHECK:STDOUT:   %impl.elem0.loc32_33.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc32_33.5: <bound method> = bound_method %.loc32_33.4, %impl.elem0.loc32_33.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc32_33.3: <specific function> = specific_function %impl.elem0.loc32_33.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc32_33.6: <bound method> = bound_method %.loc32_33.4, %specific_fn.loc32_33.3 [concrete = constants.%bound_method.87c]
// CHECK:STDOUT:   %.loc32_33.6: %u1 = acquire_value %.loc32_33.5
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc32_33.6(%.loc32_33.4, %.loc32_33.6)
// CHECK:STDOUT:   %.loc32_33.7: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc32_33.8: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc32_33.7
// CHECK:STDOUT:   if %.loc32_33.8 br !.loc32_33.1 else br !.loc32_33.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc32_33.1:
// CHECK:STDOUT:   %.loc32_33.9: ref %.fbf = class_element_access %.loc32_33.2, element1
// CHECK:STDOUT:   %.loc32_33.10: ref %tuple.type.294 = class_element_access %.loc32_33.9, element1
// CHECK:STDOUT:   %tuple.elem0.loc32_33.1: ref %i32 = tuple_access %.loc32_33.10, element0
// CHECK:STDOUT:   %.loc32_33.11: %i32 = acquire_value %tuple.elem0.loc32_33.1
// CHECK:STDOUT:   %Try.facet: %Try.type = facet_value constants.%Result.355, (constants.%Try.impl_witness.673) [concrete = constants.%Try.facet.105]
// CHECK:STDOUT:   %.loc32_33.12: %Try.type = converted constants.%Result.355, %Try.facet [concrete = constants.%Try.facet.105]
// CHECK:STDOUT:   %impl.elem3: %.807 = impl_witness_access constants.%Try.impl_witness.673, element3 [concrete = constants.%Result.as.Try.impl.FromBreak.daf]
// CHECK:STDOUT:   %specific_fn.loc32_33.4: <specific function> = specific_function %impl.elem3, @Result.as.Try.impl.FromBreak(constants.%i32, constants.%i32) [concrete = constants.%Result.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   %.loc31_44.1: ref %Result.355 = splice_block %return.param {}
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.call: init %Result.355 to %.loc31_44.1 = call %specific_fn.loc32_33.4(%.loc32_33.11)
// CHECK:STDOUT:   %Destroy.facet.loc32_33.1: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc32_33.13: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc32_33.1 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %Destroy.facet.loc32_33.2: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc32_33.14: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc32_33.2 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc32_33.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc32_33.2)
// CHECK:STDOUT:   %Destroy.facet.loc32_32.1: %Destroy.type = facet_value constants.%Result.355, (constants.%DestroyImpl.impl_witness.d7d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.c95]
// CHECK:STDOUT:   %.loc32_32.4: %Destroy.type = converted constants.%Result.355, %Destroy.facet.loc32_32.1 [concrete = constants.%Destroy.facet.c95]
// CHECK:STDOUT:   %Destroy.facet.loc32_32.2: %Destroy.type = facet_value constants.%Result.355, (constants.%DestroyImpl.impl_witness.d7d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.c95]
// CHECK:STDOUT:   %.loc32_32.5: %Destroy.type = converted constants.%Result.355, %Destroy.facet.loc32_32.2 [concrete = constants.%Destroy.facet.c95]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc32_32.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc32_32.2)
// CHECK:STDOUT:   %Destroy.facet.loc32_3.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc32_3.1: %Destroy.type = converted constants.%i32, %Destroy.facet.loc32_3.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc32_3.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc32_3.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc32_3.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc32_3.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%v.var)
// CHECK:STDOUT:   return %Result.as.Try.impl.FromBreak.call to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc32_33.2:
// CHECK:STDOUT:   %.loc32_33.15: ref %.fbf = class_element_access %.loc32_33.2, element1
// CHECK:STDOUT:   %.loc32_33.16: ref %tuple.type.294 = class_element_access %.loc32_33.15, element0
// CHECK:STDOUT:   %tuple.elem0.loc32_33.2: ref %i32 = tuple_access %.loc32_33.16, element0
// CHECK:STDOUT:   %.loc32_33.17: %i32 = acquire_value %tuple.elem0.loc32_33.2
// CHECK:STDOUT:   %Callee.call: init %i32 = call %Callee.ref(%n.ref.loc32_23, %.loc32_33.17)
// CHECK:STDOUT:   assign %v.var, %Callee.call
// CHECK:STDOUT:   %i32.loc32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %v: ref %i32 = wrapper_binding v, %v.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %v.patt: %pattern_type.d94 = ref_binding_pattern v [concrete = constants.%v.patt.1f6]
// CHECK:STDOUT:     %v.var_patt: %pattern_type.d94 = var_pattern %v.patt [concrete = constants.%v.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.ref.loc33: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %Result.ref.loc33: %Result.type = name_ref Result, imports.%Core.Result.6a4 [concrete = constants.%Result.generic]
// CHECK:STDOUT:   %i32.loc33_22: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %i32.loc33_27: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %Result.loc33: type = class_type @Result, @Result(constants.%i32, constants.%i32) [concrete = constants.%Result.355]
// CHECK:STDOUT:   %.loc33_31: %Result.Success.type.fd8 = specific_constant imports.%Core.import_ref.5a4, @Result(constants.%i32, constants.%i32) [concrete = constants.%Result.Success.4f7]
// CHECK:STDOUT:   %Success.ref: %Result.Success.type.fd8 = name_ref Success, %.loc33_31 [concrete = constants.%Result.Success.4f7]
// CHECK:STDOUT:   %v.ref: ref %i32 = name_ref v, %v
// CHECK:STDOUT:   %Result.Success.specific_fn: <specific function> = specific_function %Success.ref, @Result.Success(constants.%i32, constants.%i32) [concrete = constants.%Result.Success.specific_fn]
// CHECK:STDOUT:   %.loc31_44.2: ref %Result.355 = splice_block %return.param {}
// CHECK:STDOUT:   %.loc33_40: %i32 = acquire_value %v.ref
// CHECK:STDOUT:   %Result.Success.call: init %Result.355 to %.loc31_44.2 = call %Result.Success.specific_fn(%.loc33_40)
// CHECK:STDOUT:   %Destroy.facet.loc32_33.3: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc32_33.18: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc32_33.3 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %Destroy.facet.loc32_33.4: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc32_33.19: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc32_33.4 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc32_33.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%.loc32_33.2)
// CHECK:STDOUT:   %Destroy.facet.loc32_32.3: %Destroy.type = facet_value constants.%Result.355, (constants.%DestroyImpl.impl_witness.d7d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.c95]
// CHECK:STDOUT:   %.loc32_32.6: %Destroy.type = converted constants.%Result.355, %Destroy.facet.loc32_32.3 [concrete = constants.%Destroy.facet.c95]
// CHECK:STDOUT:   %Destroy.facet.loc32_32.4: %Destroy.type = facet_value constants.%Result.355, (constants.%DestroyImpl.impl_witness.d7d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.c95]
// CHECK:STDOUT:   %.loc32_32.7: %Destroy.type = converted constants.%Result.355, %Destroy.facet.loc32_32.4 [concrete = constants.%Destroy.facet.c95]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc32_32.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.5(%.loc32_32.2)
// CHECK:STDOUT:   %Destroy.facet.loc32_3.3: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc32_3.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc32_3.3 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc32_3.4: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc32_3.4: %Destroy.type = converted constants.%i32, %Destroy.facet.loc32_3.4 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc32_3.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.6(%v.var)
// CHECK:STDOUT:   return %Result.Success.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- convert.carbon = $convert
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %ErrA: type = class_type @ErrA [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %ErrB: type = class_type @ErrB [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.4b1: type = facet_type <@ImplicitAs, @ImplicitAs(%ErrB)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.5b9: <witness> = impl_witness @ErrA.as.ImplicitAs.impl.%ImplicitAs.impl_witness_table [concrete]
// CHECK:STDOUT:   %ErrA.as.ImplicitAs.impl.Convert.type: type = fn_type @ErrA.as.ImplicitAs.impl.Convert [concrete]
// CHECK:STDOUT:   %ErrA.as.ImplicitAs.impl.Convert: %ErrA.as.ImplicitAs.impl.Convert.type = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.37a: %ImplicitAs.type.4b1 = facet_value %ErrA, (%ImplicitAs.impl_witness.5b9) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.759: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%ErrB, %ImplicitAs.facet.37a) [concrete]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %n.param_patt: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %n.patt: %pattern_type.d94 = wrapper_binding_pattern n, %n.param_patt [concrete]
// CHECK:STDOUT:   %Result.type: type = parameterized_class_name_type @Result [concrete]
// CHECK:STDOUT:   %Result.generic: %Result.type = struct_value () [concrete]
// CHECK:STDOUT:   %E: type = symbolic_binding E, 1 [symbolic]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Result.Success.type.1d4: type = fn_type @Result.Success, @Result(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %Result.Success.4c8: %Result.Success.type.1d4 = struct_value () [symbolic]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %Result.d9f: type = class_type @Result, @Result(%i32, %ErrA) [concrete]
// CHECK:STDOUT:   %Inner.type: type = fn_type @Inner [concrete]
// CHECK:STDOUT:   %Inner: %Inner.type = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %tuple.type.bb7: type = tuple_type (%ErrA) [concrete]
// CHECK:STDOUT:   %.f8d: type = custom_layout_type {size=4, align=4, .Success@0: %tuple.type.294, .Failure@0: %tuple.type.bb7} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.5f4: type = struct_type {.discriminant: %u1, .payload: %.f8d} [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %OrderedWith.type.ad8: type = generic_interface_type @OrderedWith [concrete]
// CHECK:STDOUT:   %OrderedWith.generic: %OrderedWith.type.ad8 = struct_value () [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Result.ce7: type = class_type @Result, @Result(%i32, %ErrB) [concrete]
// CHECK:STDOUT:   %.5b5: Core.Form = init_form %Result.ce7 [concrete]
// CHECK:STDOUT:   %pattern_type.05c: type = pattern_type %Result.ce7 [concrete]
// CHECK:STDOUT:   %return.param_patt.bca: %pattern_type.05c = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.85f: %pattern_type.05c = return_slot_pattern %return.param_patt.bca, %Result.ce7 [concrete]
// CHECK:STDOUT:   %Outer.type: type = fn_type @Outer [concrete]
// CHECK:STDOUT:   %Outer: %Outer.type = struct_value () [concrete]
// CHECK:STDOUT:   %Result.Success.type.eb2: type = fn_type @Result.Success, @Result(%i32, %ErrB) [concrete]
// CHECK:STDOUT:   %Result.Success.24b: %Result.Success.type.eb2 = struct_value () [concrete]
// CHECK:STDOUT:   %v.patt.1f6: %pattern_type.d94 = ref_binding_pattern v [concrete]
// CHECK:STDOUT:   %v.var_patt: %pattern_type.d94 = var_pattern %v.patt.1f6 [concrete]
// CHECK:STDOUT:   %Try.type: type = facet_type <@Try> [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.type.a33: type = fn_type @Result.as.Try.impl.FromBreak, @Result.as.Try.impl(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.ec5: %Result.as.Try.impl.FromBreak.type.a33 = struct_value () [symbolic]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.type.0b5: type = fn_type @Result.as.Try.impl.Branch, @Result.as.Try.impl(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.a20: %Result.as.Try.impl.Branch.type.0b5 = struct_value () [symbolic]
// CHECK:STDOUT:   %Try.impl_witness.255: <witness> = impl_witness imports.%Try.impl_witness_table, @Result.as.Try.impl(%i32, %ErrB) [concrete]
// CHECK:STDOUT:   %Try.impl_witness.f3b: <witness> = impl_witness imports.%Try.impl_witness_table, @Result.as.Try.impl(%i32, %ErrA) [concrete]
// CHECK:STDOUT:   %Try.facet.8fc: %Try.type = facet_value %Result.d9f, (%Try.impl_witness.f3b) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.72e: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet.8fc) [concrete]
// CHECK:STDOUT:   %.112: type = fn_type_with_self_type %Try.WithSelf.Branch.type.72e, %Try.facet.8fc [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.type.60a: type = fn_type @Result.as.Try.impl.Branch, @Result.as.Try.impl(%i32, %ErrA) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.e40: %Result.as.Try.impl.Branch.type.60a = struct_value () [concrete]
// CHECK:STDOUT:   %ControlFlow.0ce: type = class_type @ControlFlow, @ControlFlow(%i32, %ErrA) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.specific_fn.e21: <specific function> = specific_function %Result.as.Try.impl.Branch.e40, @Result.as.Try.impl.Branch(%i32, %ErrA) [concrete]
// CHECK:STDOUT:   %.3a6: type = custom_layout_type {size=4, align=4, .Continue@0: %tuple.type.294, .Break@0: %tuple.type.bb7} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.630: type = struct_type {.discriminant: %u1, .payload: %.3a6} [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.2a3: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.60e: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.51b: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.79a, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d15: %ImplicitAs.type.2a3 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.51b) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.cbf: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.d15) [concrete]
// CHECK:STDOUT:   %.c58: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.cbf, %ImplicitAs.facet.d15 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.470: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.470 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.470, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.47f: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3 [concrete]
// CHECK:STDOUT:   %EqWith.type.f77: type = generic_interface_type @EqWith [concrete]
// CHECK:STDOUT:   %EqWith.generic: %EqWith.type.f77 = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.ef7: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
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
// CHECK:STDOUT:   %Try.facet.48b: %Try.type = facet_value %Result.ce7, (%Try.impl_witness.255) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type.1a5: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Try.facet.48b) [concrete]
// CHECK:STDOUT:   %.ed4: type = fn_type_with_self_type %Try.WithSelf.FromBreak.type.1a5, %Try.facet.48b [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.type.b5e: type = fn_type @Result.as.Try.impl.FromBreak, @Result.as.Try.impl(%i32, %ErrB) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.9c6: %Result.as.Try.impl.FromBreak.type.b5e = struct_value () [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.specific_fn: <specific function> = specific_function %Result.as.Try.impl.FromBreak.9c6, @Result.as.Try.impl.FromBreak(%i32, %ErrB) [concrete]
// CHECK:STDOUT:   %.cfc: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.759, %ImplicitAs.facet.37a [concrete]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc32_24.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc32_24.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c2b: %Destroy.type = facet_value %i32, (%DestroyImpl.impl_witness.077, %custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc32_24.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.4: %SubobjectDestroy.WithSelf.Op.type.6870fd.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.017: %SubobjectDestroy.type = facet_value %ErrA, (%custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.7d7: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.017) [concrete]
// CHECK:STDOUT:   %Destroy.facet.7cf: %Destroy.type = facet_value %ErrA, (%DestroyImpl.impl_witness.7d7, %custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.6: type = fn_type @SubobjectDestroy.WithSelf.Op.loc32_24.6 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.6: %SubobjectDestroy.WithSelf.Op.type.6870fd.6 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.6: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.6), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.cee: %SubobjectDestroy.type = facet_value %.3a6, (%custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.be0: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.cee) [concrete]
// CHECK:STDOUT:   %Destroy.facet.f33: %Destroy.type = facet_value %.3a6, (%DestroyImpl.impl_witness.be0, %custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.b66: %SubobjectDestroy.type = facet_value %u1, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.1e5: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.b66) [concrete]
// CHECK:STDOUT:   %Destroy.facet.e08: %Destroy.type = facet_value %u1, (%DestroyImpl.impl_witness.1e5, %custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.8: type = fn_type @SubobjectDestroy.WithSelf.Op.loc32_24.8 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.8: %SubobjectDestroy.WithSelf.Op.type.6870fd.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.001: %SubobjectDestroy.type = facet_value %ControlFlow.0ce, (%custom_witness.b80ef6.8) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.ff3: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.001) [concrete]
// CHECK:STDOUT:   %Destroy.facet.d14: %Destroy.type = facet_value %ControlFlow.0ce, (%DestroyImpl.impl_witness.ff3, %custom_witness.b80ef6.8) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.9: type = fn_type @SubobjectDestroy.WithSelf.Op.loc32_23.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.9: %SubobjectDestroy.WithSelf.Op.type.6870fd.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.cf2: %SubobjectDestroy.type = facet_value %.f8d, (%custom_witness.b80ef6.9) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.153: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.cf2) [concrete]
// CHECK:STDOUT:   %Destroy.facet.5be: %Destroy.type = facet_value %.f8d, (%DestroyImpl.impl_witness.153, %custom_witness.b80ef6.9) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.11: type = fn_type @SubobjectDestroy.WithSelf.Op.loc32_23.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.11: %SubobjectDestroy.WithSelf.Op.type.6870fd.11 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.11: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.11), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.13a: %SubobjectDestroy.type = facet_value %Result.d9f, (%custom_witness.b80ef6.11) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.1b1: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.13a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.356: %Destroy.type = facet_value %Result.d9f, (%DestroyImpl.impl_witness.1b1, %custom_witness.b80ef6.11) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.a1d: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.3c1: %Int.as.Copy.impl.Op.type.a1d = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.8af: <witness> = impl_witness imports.%Copy.impl_witness_table.f44, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.95d: %Copy.type = facet_value %i32, (%Copy.impl_witness.8af) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.f76: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.95d) [concrete]
// CHECK:STDOUT:   %.2b9: type = fn_type_with_self_type %Copy.WithSelf.Op.type.f76, %Copy.facet.95d [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.648: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.cae: %Int.as.Copy.impl.Op.type.648 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.cae, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %Result.Success.specific_fn.647: <specific function> = specific_function %Result.Success.24b, @Result.Success(%i32, %ErrB) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .Copy = %Core.Copy
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     .Result = %Core.Result
// CHECK:STDOUT:     .OrderedWith = %Core.OrderedWith
// CHECK:STDOUT:     .Try = %Core.Try
// CHECK:STDOUT:     .EqWith = %Core.EqWith
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.Copy: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.Result: %Result.type = import_ref Core//prelude/types/result, Result, loaded [concrete = constants.%Result.generic]
// CHECK:STDOUT:   %Core.import_ref.5a4: @Result.%Result.Success.type (%Result.Success.type.1d4) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.%Result.Success (constants.%Result.Success.4c8)]
// CHECK:STDOUT:   %Core.OrderedWith: %OrderedWith.type.ad8 = import_ref Core//prelude/operators/comparison, OrderedWith, loaded [concrete = constants.%OrderedWith.generic]
// CHECK:STDOUT:   %Core.Try: type = import_ref Core//prelude/try, Try, loaded [concrete = constants.%Try.type]
// CHECK:STDOUT:   %Core.import_ref.0b3 = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.6e9 = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.f1b: @Result.as.Try.impl.%Result.as.Try.impl.Branch.type (%Result.as.Try.impl.Branch.type.0b5) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.as.Try.impl.%Result.as.Try.impl.Branch (constants.%Result.as.Try.impl.Branch.a20)]
// CHECK:STDOUT:   %Core.import_ref.98d: @Result.as.Try.impl.%Result.as.Try.impl.FromBreak.type (%Result.as.Try.impl.FromBreak.type.a33) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.as.Try.impl.%Result.as.Try.impl.FromBreak (constants.%Result.as.Try.impl.FromBreak.ec5)]
// CHECK:STDOUT:   %Try.impl_witness_table = impl_witness_table (%Core.import_ref.0b3, %Core.import_ref.6e9, %Core.import_ref.f1b, %Core.import_ref.98d), @Result.as.Try.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.685: @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.60e)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.79a = impl_witness_table (%Core.import_ref.685), @Core.IntLiteral.as.ImplicitAs.impl.bd8 [concrete]
// CHECK:STDOUT:   %Core.EqWith: %EqWith.type.f77 = import_ref Core//prelude/operators/comparison, EqWith, loaded [concrete = constants.%EqWith.generic]
// CHECK:STDOUT:   %Core.import_ref.deb: @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.11d) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.08c)]
// CHECK:STDOUT:   %Core.import_ref.64b = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.2b8 = impl_witness_table (%Core.import_ref.deb, %Core.import_ref.64b), @UInt.as.EqWith.impl.4ed [concrete]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.72f: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.a1d) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.3c1)]
// CHECK:STDOUT:   %Copy.impl_witness_table.f44 = impl_witness_table (%Core.import_ref.72f), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Outer.decl: %Outer.type = fn_decl @Outer [concrete = constants.%Outer] {
// CHECK:STDOUT:     %n.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%n.param_patt]
// CHECK:STDOUT:     %n.patt: %pattern_type.d94 = wrapper_binding_pattern n, %n.param_patt [concrete = constants.%n.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.05c = out_param_pattern [concrete = constants.%return.param_patt.bca]
// CHECK:STDOUT:     %return.patt: %pattern_type.05c = return_slot_pattern %return.param_patt, %Result.loc31 [concrete = constants.%return.patt.85f]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Core.ref.loc31: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Result.ref.loc31: %Result.type = name_ref Result, imports.%Core.Result [concrete = constants.%Result.generic]
// CHECK:STDOUT:     %i32.loc31_33: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %ErrB.ref.loc31: type = name_ref ErrB, file.%ErrB.decl [concrete = constants.%ErrB]
// CHECK:STDOUT:     %Result.loc31: type = class_type @Result, @Result(constants.%i32, constants.%ErrB) [concrete = constants.%Result.ce7]
// CHECK:STDOUT:     %.loc31_42.3: Core.Form = init_form %Result.loc31 [concrete = constants.%.5b5]
// CHECK:STDOUT:     %n.param: %i32 = value_param call_param0
// CHECK:STDOUT:     %i32.loc31_13: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %n: %i32 = wrapper_binding n, %n.param
// CHECK:STDOUT:     %return.param: ref %Result.ce7 = out_param call_param1
// CHECK:STDOUT:     %return: ref %Result.ce7 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Outer(%n.param: %i32) -> out %return.param: %Result.ce7 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %v.var: ref %i32 = var_storage %v.var_patt
// CHECK:STDOUT:   %Inner.ref: %Inner.type = name_ref Inner, file.%Inner.decl [concrete = constants.%Inner]
// CHECK:STDOUT:   %n.ref: %i32 = name_ref n, %n
// CHECK:STDOUT:   %.loc32_23.1: ref %Result.d9f = temporary_storage
// CHECK:STDOUT:   %Inner.call: init %Result.d9f to %.loc32_23.1 = call %Inner.ref(%n.ref)
// CHECK:STDOUT:   %.loc32_23.2: ref %Result.d9f = temporary %.loc32_23.1, %Inner.call
// CHECK:STDOUT:   %impl.elem2: %.112 = impl_witness_access constants.%Try.impl_witness.f3b, element2 [concrete = constants.%Result.as.Try.impl.Branch.e40]
// CHECK:STDOUT:   %bound_method.loc32_24.1: <bound method> = bound_method %.loc32_23.2, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc32_24.1: <specific function> = specific_function %impl.elem2, @Result.as.Try.impl.Branch(constants.%i32, constants.%ErrA) [concrete = constants.%Result.as.Try.impl.Branch.specific_fn.e21]
// CHECK:STDOUT:   %bound_method.loc32_24.2: <bound method> = bound_method %.loc32_23.2, %specific_fn.loc32_24.1
// CHECK:STDOUT:   %.loc32_24.1: ref %ControlFlow.0ce = temporary_storage
// CHECK:STDOUT:   %.loc32_23.3: %Result.d9f = acquire_value %.loc32_23.2
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.call: init %ControlFlow.0ce to %.loc32_24.1 = call %bound_method.loc32_24.2(%.loc32_23.3)
// CHECK:STDOUT:   %.loc32_24.2: ref %ControlFlow.0ce = temporary %.loc32_24.1, %Result.as.Try.impl.Branch.call
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc32_24.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc32_24.3: <bound method> = bound_method %int_1, %impl.elem0.loc32_24.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143]
// CHECK:STDOUT:   %specific_fn.loc32_24.2: <specific function> = specific_function %impl.elem0.loc32_24.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc32_24.4: <bound method> = bound_method %int_1, %specific_fn.loc32_24.2 [concrete = constants.%bound_method.47f]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u1 = call %bound_method.loc32_24.4(%int_1) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc32_24.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc32_24.4: %u1 = converted %int_1, %.loc32_24.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc32_24.5: ref %u1 = class_element_access %.loc32_24.2, element0
// CHECK:STDOUT:   %impl.elem0.loc32_24.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc32_24.5: <bound method> = bound_method %.loc32_24.4, %impl.elem0.loc32_24.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc32_24.3: <specific function> = specific_function %impl.elem0.loc32_24.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc32_24.6: <bound method> = bound_method %.loc32_24.4, %specific_fn.loc32_24.3 [concrete = constants.%bound_method.87c]
// CHECK:STDOUT:   %.loc32_24.6: %u1 = acquire_value %.loc32_24.5
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc32_24.6(%.loc32_24.4, %.loc32_24.6)
// CHECK:STDOUT:   %.loc32_24.7: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc32_24.8: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc32_24.7
// CHECK:STDOUT:   if %.loc32_24.8 br !.loc32_24.1 else br !.loc32_24.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc32_24.1:
// CHECK:STDOUT:   %.loc32_24.9: ref %.3a6 = class_element_access %.loc32_24.2, element1
// CHECK:STDOUT:   %.loc32_24.10: ref %tuple.type.bb7 = class_element_access %.loc32_24.9, element1
// CHECK:STDOUT:   %tuple.elem0.loc32_24.1: ref %ErrA = tuple_access %.loc32_24.10, element0
// CHECK:STDOUT:   %.loc32_24.11: %ErrA = acquire_value %tuple.elem0.loc32_24.1
// CHECK:STDOUT:   %Try.facet: %Try.type = facet_value constants.%Result.ce7, (constants.%Try.impl_witness.255) [concrete = constants.%Try.facet.48b]
// CHECK:STDOUT:   %.loc32_24.12: %Try.type = converted constants.%Result.ce7, %Try.facet [concrete = constants.%Try.facet.48b]
// CHECK:STDOUT:   %impl.elem3: %.ed4 = impl_witness_access constants.%Try.impl_witness.255, element3 [concrete = constants.%Result.as.Try.impl.FromBreak.9c6]
// CHECK:STDOUT:   %specific_fn.loc32_24.4: <specific function> = specific_function %impl.elem3, @Result.as.Try.impl.FromBreak(constants.%i32, constants.%ErrB) [concrete = constants.%Result.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   %.loc31_42.1: ref %Result.ce7 = splice_block %return.param {}
// CHECK:STDOUT:   %impl.elem0.loc32_24.3: %.cfc = impl_witness_access constants.%ImplicitAs.impl_witness.5b9, element0 [concrete = constants.%ErrA.as.ImplicitAs.impl.Convert]
// CHECK:STDOUT:   %bound_method.loc32_24.7: <bound method> = bound_method %.loc32_24.11, %impl.elem0.loc32_24.3
// CHECK:STDOUT:   %ErrA.as.ImplicitAs.impl.Convert.call: init %ErrB = call %bound_method.loc32_24.7(%.loc32_24.11)
// CHECK:STDOUT:   %.loc32_24.13: %ErrB = value_of_initializer %ErrA.as.ImplicitAs.impl.Convert.call
// CHECK:STDOUT:   %.loc32_24.14: %ErrB = converted %.loc32_24.11, %.loc32_24.13
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.call: init %Result.ce7 to %.loc31_42.1 = call %specific_fn.loc32_24.4(%.loc32_24.14)
// CHECK:STDOUT:   %Destroy.facet.loc32_24.1: %Destroy.type = facet_value constants.%ControlFlow.0ce, (constants.%DestroyImpl.impl_witness.ff3, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.d14]
// CHECK:STDOUT:   %.loc32_24.15: %Destroy.type = converted constants.%ControlFlow.0ce, %Destroy.facet.loc32_24.1 [concrete = constants.%Destroy.facet.d14]
// CHECK:STDOUT:   %Destroy.facet.loc32_24.2: %Destroy.type = facet_value constants.%ControlFlow.0ce, (constants.%DestroyImpl.impl_witness.ff3, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.d14]
// CHECK:STDOUT:   %.loc32_24.16: %Destroy.type = converted constants.%ControlFlow.0ce, %Destroy.facet.loc32_24.2 [concrete = constants.%Destroy.facet.d14]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc32_24.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc32_24.2)
// CHECK:STDOUT:   %Destroy.facet.loc32_23.1: %Destroy.type = facet_value constants.%Result.d9f, (constants.%DestroyImpl.impl_witness.1b1, constants.%custom_witness.b80ef6.11) [concrete = constants.%Destroy.facet.356]
// CHECK:STDOUT:   %.loc32_23.4: %Destroy.type = converted constants.%Result.d9f, %Destroy.facet.loc32_23.1 [concrete = constants.%Destroy.facet.356]
// CHECK:STDOUT:   %Destroy.facet.loc32_23.2: %Destroy.type = facet_value constants.%Result.d9f, (constants.%DestroyImpl.impl_witness.1b1, constants.%custom_witness.b80ef6.11) [concrete = constants.%Destroy.facet.356]
// CHECK:STDOUT:   %.loc32_23.5: %Destroy.type = converted constants.%Result.d9f, %Destroy.facet.loc32_23.2 [concrete = constants.%Destroy.facet.356]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc32_23.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc32_23.2)
// CHECK:STDOUT:   %Destroy.facet.loc32_3.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc32_3.1: %Destroy.type = converted constants.%i32, %Destroy.facet.loc32_3.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc32_3.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc32_3.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc32_3.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc32_3.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%v.var)
// CHECK:STDOUT:   return %Result.as.Try.impl.FromBreak.call to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc32_24.2:
// CHECK:STDOUT:   %.loc32_24.17: ref %.3a6 = class_element_access %.loc32_24.2, element1
// CHECK:STDOUT:   %.loc32_24.18: ref %tuple.type.294 = class_element_access %.loc32_24.17, element0
// CHECK:STDOUT:   %tuple.elem0.loc32_24.2: ref %i32 = tuple_access %.loc32_24.18, element0
// CHECK:STDOUT:   %.loc32_24.19: %i32 = acquire_value %tuple.elem0.loc32_24.2
// CHECK:STDOUT:   %impl.elem0.loc32_24.4: %.2b9 = impl_witness_access constants.%Copy.impl_witness.8af, element0 [concrete = constants.%Int.as.Copy.impl.Op.cae]
// CHECK:STDOUT:   %bound_method.loc32_24.8: <bound method> = bound_method %.loc32_24.19, %impl.elem0.loc32_24.4
// CHECK:STDOUT:   %specific_fn.loc32_24.5: <specific function> = specific_function %impl.elem0.loc32_24.4, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc32_24.9: <bound method> = bound_method %.loc32_24.19, %specific_fn.loc32_24.5
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc32_24.9(%.loc32_24.19)
// CHECK:STDOUT:   assign %v.var, %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:   %i32.loc32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %v: ref %i32 = wrapper_binding v, %v.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %v.patt: %pattern_type.d94 = ref_binding_pattern v [concrete = constants.%v.patt.1f6]
// CHECK:STDOUT:     %v.var_patt: %pattern_type.d94 = var_pattern %v.patt [concrete = constants.%v.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.ref.loc33: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %Result.ref.loc33: %Result.type = name_ref Result, imports.%Core.Result [concrete = constants.%Result.generic]
// CHECK:STDOUT:   %i32.loc33: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %ErrB.ref.loc33: type = name_ref ErrB, file.%ErrB.decl [concrete = constants.%ErrB]
// CHECK:STDOUT:   %Result.loc33: type = class_type @Result, @Result(constants.%i32, constants.%ErrB) [concrete = constants.%Result.ce7]
// CHECK:STDOUT:   %.loc33_32: %Result.Success.type.eb2 = specific_constant imports.%Core.import_ref.5a4, @Result(constants.%i32, constants.%ErrB) [concrete = constants.%Result.Success.24b]
// CHECK:STDOUT:   %Success.ref: %Result.Success.type.eb2 = name_ref Success, %.loc33_32 [concrete = constants.%Result.Success.24b]
// CHECK:STDOUT:   %v.ref: ref %i32 = name_ref v, %v
// CHECK:STDOUT:   %Result.Success.specific_fn: <specific function> = specific_function %Success.ref, @Result.Success(constants.%i32, constants.%ErrB) [concrete = constants.%Result.Success.specific_fn.647]
// CHECK:STDOUT:   %.loc31_42.2: ref %Result.ce7 = splice_block %return.param {}
// CHECK:STDOUT:   %.loc33_41: %i32 = acquire_value %v.ref
// CHECK:STDOUT:   %Result.Success.call: init %Result.ce7 to %.loc31_42.2 = call %Result.Success.specific_fn(%.loc33_41)
// CHECK:STDOUT:   %Destroy.facet.loc32_24.3: %Destroy.type = facet_value constants.%ControlFlow.0ce, (constants.%DestroyImpl.impl_witness.ff3, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.d14]
// CHECK:STDOUT:   %.loc32_24.20: %Destroy.type = converted constants.%ControlFlow.0ce, %Destroy.facet.loc32_24.3 [concrete = constants.%Destroy.facet.d14]
// CHECK:STDOUT:   %Destroy.facet.loc32_24.4: %Destroy.type = facet_value constants.%ControlFlow.0ce, (constants.%DestroyImpl.impl_witness.ff3, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.d14]
// CHECK:STDOUT:   %.loc32_24.21: %Destroy.type = converted constants.%ControlFlow.0ce, %Destroy.facet.loc32_24.4 [concrete = constants.%Destroy.facet.d14]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc32_24.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%.loc32_24.2)
// CHECK:STDOUT:   %Destroy.facet.loc32_23.3: %Destroy.type = facet_value constants.%Result.d9f, (constants.%DestroyImpl.impl_witness.1b1, constants.%custom_witness.b80ef6.11) [concrete = constants.%Destroy.facet.356]
// CHECK:STDOUT:   %.loc32_23.6: %Destroy.type = converted constants.%Result.d9f, %Destroy.facet.loc32_23.3 [concrete = constants.%Destroy.facet.356]
// CHECK:STDOUT:   %Destroy.facet.loc32_23.4: %Destroy.type = facet_value constants.%Result.d9f, (constants.%DestroyImpl.impl_witness.1b1, constants.%custom_witness.b80ef6.11) [concrete = constants.%Destroy.facet.356]
// CHECK:STDOUT:   %.loc32_23.7: %Destroy.type = converted constants.%Result.d9f, %Destroy.facet.loc32_23.4 [concrete = constants.%Destroy.facet.356]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc32_23.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.5(%.loc32_23.2)
// CHECK:STDOUT:   %Destroy.facet.loc32_3.3: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc32_3.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc32_3.3 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc32_3.4: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc32_3.4: %Destroy.type = converted constants.%i32, %Destroy.facet.loc32_3.4 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc32_3.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.6(%v.var)
// CHECK:STDOUT:   return %Result.Success.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc32_24.1(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc32_24.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc32_24.3(%self.param: ref %tuple.type.294) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %tuple.elem0: ref %i32 = tuple_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc32_24.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc32_24.1: %Destroy.type = converted constants.%i32, %Destroy.facet.loc32_24.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc32_24.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc32_24.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc32_24.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%tuple.elem0)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc32_24.4(%self.param: ref %ErrA) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc32_24.5(%self.param: ref %tuple.type.bb7) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %tuple.elem0: ref %ErrA = tuple_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc32_24.1: %Destroy.type = facet_value constants.%ErrA, (constants.%DestroyImpl.impl_witness.7d7, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.7cf]
// CHECK:STDOUT:   %.loc32_24.1: %Destroy.type = converted constants.%ErrA, %Destroy.facet.loc32_24.1 [concrete = constants.%Destroy.facet.7cf]
// CHECK:STDOUT:   %Destroy.facet.loc32_24.2: %Destroy.type = facet_value constants.%ErrA, (constants.%DestroyImpl.impl_witness.7d7, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.7cf]
// CHECK:STDOUT:   %.loc32_24.2: %Destroy.type = converted constants.%ErrA, %Destroy.facet.loc32_24.2 [concrete = constants.%Destroy.facet.7cf]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%tuple.elem0)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc32_24.6(%self.param: ref %.3a6) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc32_24.7(%self.param: ref %struct_type.discriminant.payload.630) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc32_24.1: ref %.3a6 = struct_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc32_24.1: %Destroy.type = facet_value constants.%.3a6, (constants.%DestroyImpl.impl_witness.be0, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.f33]
// CHECK:STDOUT:   %.loc32_24.2: %Destroy.type = converted constants.%.3a6, %Destroy.facet.loc32_24.1 [concrete = constants.%Destroy.facet.f33]
// CHECK:STDOUT:   %Destroy.facet.loc32_24.2: %Destroy.type = facet_value constants.%.3a6, (constants.%DestroyImpl.impl_witness.be0, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.f33]
// CHECK:STDOUT:   %.loc32_24.3: %Destroy.type = converted constants.%.3a6, %Destroy.facet.loc32_24.2 [concrete = constants.%Destroy.facet.f33]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc32_24.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc32_24.1)
// CHECK:STDOUT:   %.loc32_24.4: ref %u1 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc32_24.3: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc32_24.5: %Destroy.type = converted constants.%u1, %Destroy.facet.loc32_24.3 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %Destroy.facet.loc32_24.4: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc32_24.6: %Destroy.type = converted constants.%u1, %Destroy.facet.loc32_24.4 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc32_24.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc32_24.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc32_24.8(%self.param: ref %ControlFlow.0ce) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc32_23.1(%self.param: ref %.f8d) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc32_23.2(%self.param: ref %struct_type.discriminant.payload.5f4) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc32_23.1: ref %.f8d = struct_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc32_23.1: %Destroy.type = facet_value constants.%.f8d, (constants.%DestroyImpl.impl_witness.153, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.5be]
// CHECK:STDOUT:   %.loc32_23.2: %Destroy.type = converted constants.%.f8d, %Destroy.facet.loc32_23.1 [concrete = constants.%Destroy.facet.5be]
// CHECK:STDOUT:   %Destroy.facet.loc32_23.2: %Destroy.type = facet_value constants.%.f8d, (constants.%DestroyImpl.impl_witness.153, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.5be]
// CHECK:STDOUT:   %.loc32_23.3: %Destroy.type = converted constants.%.f8d, %Destroy.facet.loc32_23.2 [concrete = constants.%Destroy.facet.5be]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc32_23.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc32_23.1)
// CHECK:STDOUT:   %.loc32_23.4: ref %u1 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc32_23.3: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc32_23.5: %Destroy.type = converted constants.%u1, %Destroy.facet.loc32_23.3 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %Destroy.facet.loc32_23.4: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc32_23.6: %Destroy.type = converted constants.%u1, %Destroy.facet.loc32_23.4 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc32_23.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc32_23.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc32_23.3(%self.param: ref %Result.d9f) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- unit_success.carbon = $unit_success
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Int.d4bbe0.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %n.param_patt: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %n.patt: %pattern_type.d94 = wrapper_binding_pattern n, %n.param_patt [concrete]
// CHECK:STDOUT:   %Result.type: type = parameterized_class_name_type @Result [concrete]
// CHECK:STDOUT:   %Result.generic: %Result.type = struct_value () [concrete]
// CHECK:STDOUT:   %E: type = symbolic_binding E, 1 [symbolic]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Result.Success.type.1d4: type = fn_type @Result.Success, @Result(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %Result.Success.4c8: %Result.Success.type.1d4 = struct_value () [symbolic]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %Result.1fb: type = class_type @Result, @Result(%empty_tuple.type, %i32) [concrete]
// CHECK:STDOUT:   %.e99: Core.Form = init_form %Result.1fb [concrete]
// CHECK:STDOUT:   %pattern_type.14a: type = pattern_type %Result.1fb [concrete]
// CHECK:STDOUT:   %return.param_patt.ecf: %pattern_type.14a = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.486: %pattern_type.14a = return_slot_pattern %return.param_patt.ecf, %Result.1fb [concrete]
// CHECK:STDOUT:   %Check.type: type = fn_type @Check [concrete]
// CHECK:STDOUT:   %Check: %Check.type = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.9fb: type = tuple_type (%empty_tuple.type) [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %.9f5: type = custom_layout_type {size=4, align=4, .Success@0: %tuple.type.9fb, .Failure@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.7a5: type = struct_type {.discriminant: %u1, .payload: %.9f5} [concrete]
// CHECK:STDOUT:   %Result.Success.type.634: type = fn_type @Result.Success, @Result(%empty_tuple.type, %i32) [concrete]
// CHECK:STDOUT:   %Result.Success.91d: %Result.Success.type.634 = struct_value () [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %OrderedWith.type.ad8: type = generic_interface_type @OrderedWith [concrete]
// CHECK:STDOUT:   %OrderedWith.generic: %OrderedWith.type.ad8 = struct_value () [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.81c7d0.1: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.d4bbe0.1)> [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.6b0: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.d73: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.fc6: %ImplicitAs.type.6b0 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.d73) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.58f: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %.33a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.58f, %ImplicitAs.facet.fc6 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_32) [concrete]
// CHECK:STDOUT:   %Result.Success.specific_fn: <specific function> = specific_function %Result.Success.91d, @Result.Success(%empty_tuple.type, %i32) [concrete]
// CHECK:STDOUT:   %Both.type: type = fn_type @Both [concrete]
// CHECK:STDOUT:   %Both: %Both.type = struct_value () [concrete]
// CHECK:STDOUT:   %Try.type: type = facet_type <@Try> [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.type.a33: type = fn_type @Result.as.Try.impl.FromBreak, @Result.as.Try.impl(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.ec5: %Result.as.Try.impl.FromBreak.type.a33 = struct_value () [symbolic]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.type.0b5: type = fn_type @Result.as.Try.impl.Branch, @Result.as.Try.impl(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.a20: %Result.as.Try.impl.Branch.type.0b5 = struct_value () [symbolic]
// CHECK:STDOUT:   %Try.impl_witness.d4b: <witness> = impl_witness imports.%Try.impl_witness_table, @Result.as.Try.impl(%empty_tuple.type, %i32) [concrete]
// CHECK:STDOUT:   %Try.facet.af3: %Try.type = facet_value %Result.1fb, (%Try.impl_witness.d4b) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.4c0: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet.af3) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type.699: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Try.facet.af3) [concrete]
// CHECK:STDOUT:   %.201: type = fn_type_with_self_type %Try.WithSelf.Branch.type.4c0, %Try.facet.af3 [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.type.3a1: type = fn_type @Result.as.Try.impl.Branch, @Result.as.Try.impl(%empty_tuple.type, %i32) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.014: %Result.as.Try.impl.Branch.type.3a1 = struct_value () [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.type.ee0: type = fn_type @Result.as.Try.impl.FromBreak, @Result.as.Try.impl(%empty_tuple.type, %i32) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.021: %Result.as.Try.impl.FromBreak.type.ee0 = struct_value () [concrete]
// CHECK:STDOUT:   %ControlFlow.794: type = class_type @ControlFlow, @ControlFlow(%empty_tuple.type, %i32) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.specific_fn.b5c: <specific function> = specific_function %Result.as.Try.impl.Branch.014, @Result.as.Try.impl.Branch(%empty_tuple.type, %i32) [concrete]
// CHECK:STDOUT:   %.a9b6: type = custom_layout_type {size=4, align=4, .Continue@0: %tuple.type.9fb, .Break@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.6e4: type = struct_type {.discriminant: %u1, .payload: %.a9b6} [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.2a3: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.60e: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.51b: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.79a, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d15: %ImplicitAs.type.2a3 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.51b) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.cbf: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.d15) [concrete]
// CHECK:STDOUT:   %.c58: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.cbf, %ImplicitAs.facet.d15 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.470: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.470 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.470, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.47f: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3 [concrete]
// CHECK:STDOUT:   %EqWith.type.f77: type = generic_interface_type @EqWith [concrete]
// CHECK:STDOUT:   %EqWith.generic: %EqWith.type.f77 = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.ef7: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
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
// CHECK:STDOUT:   %.55c: type = fn_type_with_self_type %Try.WithSelf.FromBreak.type.699, %Try.facet.af3 [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.specific_fn: <specific function> = specific_function %Result.as.Try.impl.FromBreak.021, @Result.as.Try.impl.FromBreak(%empty_tuple.type, %i32) [concrete]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc13_11.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc13_11.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.f89: %SubobjectDestroy.type = facet_value %empty_tuple.type, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.674: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.f89) [concrete]
// CHECK:STDOUT:   %Destroy.facet.939: %Destroy.type = facet_value %empty_tuple.type, (%DestroyImpl.impl_witness.674, %custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc13_11.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.4: %SubobjectDestroy.WithSelf.Op.type.6870fd.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c2b: %Destroy.type = facet_value %i32, (%DestroyImpl.impl_witness.077, %custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.6: type = fn_type @SubobjectDestroy.WithSelf.Op.loc13_11.6 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.6: %SubobjectDestroy.WithSelf.Op.type.6870fd.6 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.6: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.6), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.6fc: %SubobjectDestroy.type = facet_value %.a9b6, (%custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.c2d: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.6fc) [concrete]
// CHECK:STDOUT:   %Destroy.facet.b29: %Destroy.type = facet_value %.a9b6, (%DestroyImpl.impl_witness.c2d, %custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.b66: %SubobjectDestroy.type = facet_value %u1, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.1e5: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.b66) [concrete]
// CHECK:STDOUT:   %Destroy.facet.e08: %Destroy.type = facet_value %u1, (%DestroyImpl.impl_witness.1e5, %custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.8: type = fn_type @SubobjectDestroy.WithSelf.Op.loc13_11.8 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.8: %SubobjectDestroy.WithSelf.Op.type.6870fd.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.330: %SubobjectDestroy.type = facet_value %ControlFlow.794, (%custom_witness.b80ef6.8) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.a20: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.330) [concrete]
// CHECK:STDOUT:   %Destroy.facet.783: %Destroy.type = facet_value %ControlFlow.794, (%DestroyImpl.impl_witness.a20, %custom_witness.b80ef6.8) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.9: type = fn_type @SubobjectDestroy.WithSelf.Op.loc13_10.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.9: %SubobjectDestroy.WithSelf.Op.type.6870fd.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.810: %SubobjectDestroy.type = facet_value %.9f5, (%custom_witness.b80ef6.9) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.737: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.810) [concrete]
// CHECK:STDOUT:   %Destroy.facet.f83: %Destroy.type = facet_value %.9f5, (%DestroyImpl.impl_witness.737, %custom_witness.b80ef6.9) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.11: type = fn_type @SubobjectDestroy.WithSelf.Op.loc13_10.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.11: %SubobjectDestroy.WithSelf.Op.type.6870fd.11 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.11: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.11), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.0ee: %SubobjectDestroy.type = facet_value %Result.1fb, (%custom_witness.b80ef6.11) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.ac7: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.0ee) [concrete]
// CHECK:STDOUT:   %Destroy.facet.38a: %Destroy.type = facet_value %Result.1fb, (%DestroyImpl.impl_witness.ac7, %custom_witness.b80ef6.11) [concrete]
// CHECK:STDOUT:   %AddWith.type.2ef: type = generic_interface_type @AddWith [concrete]
// CHECK:STDOUT:   %AddWith.generic: %AddWith.type.2ef = struct_value () [concrete]
// CHECK:STDOUT:   %AddWith.type.195: type = facet_type <@AddWith, @AddWith(Core.IntLiteral)> [concrete]
// CHECK:STDOUT:   %U.f16: %ImplicitAs.type.81c7d0.1 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.ba6b2a.1: type = fn_type @Int.as.AddWith.impl.Op.2, @Int.as.AddWith.impl.f3c(%N, %U.f16) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.c699ec.1: %Int.as.AddWith.impl.Op.type.ba6b2a.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.ba6b2a.2: type = fn_type @Int.as.AddWith.impl.Op.3, @Int.as.AddWith.impl.f3c(%N, %U.f16) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.c699ec.2: %Int.as.AddWith.impl.Op.type.ba6b2a.2 = struct_value () [symbolic]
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
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.282: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %bound_method.3bd: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8 [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .Result = %Core.Result.6a4
// CHECK:STDOUT:     .OrderedWith = %Core.OrderedWith
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     .Try = %Core.Try
// CHECK:STDOUT:     .EqWith = %Core.EqWith
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     .AddWith = %Core.AddWith
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.Result.6a4: %Result.type = import_ref Core//prelude/types/result, Result, loaded [concrete = constants.%Result.generic]
// CHECK:STDOUT:   %Core.import_ref.5a4: @Result.%Result.Success.type (%Result.Success.type.1d4) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.%Result.Success (constants.%Result.Success.4c8)]
// CHECK:STDOUT:   %Core.OrderedWith: %OrderedWith.type.ad8 = import_ref Core//prelude/operators/comparison, OrderedWith, loaded [concrete = constants.%OrderedWith.generic]
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.Try: type = import_ref Core//prelude/try, Try, loaded [concrete = constants.%Try.type]
// CHECK:STDOUT:   %Core.import_ref.0b3 = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.6e9 = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.f1b: @Result.as.Try.impl.%Result.as.Try.impl.Branch.type (%Result.as.Try.impl.Branch.type.0b5) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.as.Try.impl.%Result.as.Try.impl.Branch (constants.%Result.as.Try.impl.Branch.a20)]
// CHECK:STDOUT:   %Core.import_ref.98d: @Result.as.Try.impl.%Result.as.Try.impl.FromBreak.type (%Result.as.Try.impl.FromBreak.type.a33) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.as.Try.impl.%Result.as.Try.impl.FromBreak (constants.%Result.as.Try.impl.FromBreak.ec5)]
// CHECK:STDOUT:   %Try.impl_witness_table = impl_witness_table (%Core.import_ref.0b3, %Core.import_ref.6e9, %Core.import_ref.f1b, %Core.import_ref.98d), @Result.as.Try.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.685: @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.60e)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.79a = impl_witness_table (%Core.import_ref.685), @Core.IntLiteral.as.ImplicitAs.impl.bd8 [concrete]
// CHECK:STDOUT:   %Core.EqWith: %EqWith.type.f77 = import_ref Core//prelude/operators/comparison, EqWith, loaded [concrete = constants.%EqWith.generic]
// CHECK:STDOUT:   %Core.import_ref.deb: @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.11d) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.08c)]
// CHECK:STDOUT:   %Core.import_ref.64b = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.2b8 = impl_witness_table (%Core.import_ref.deb, %Core.import_ref.64b), @UInt.as.EqWith.impl.4ed [concrete]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.AddWith: %AddWith.type.2ef = import_ref Core//prelude/operators/arithmetic, AddWith, loaded [concrete = constants.%AddWith.generic]
// CHECK:STDOUT:   %Core.import_ref.dcfa65.2 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.b13: @Int.as.AddWith.impl.f3c.%Int.as.AddWith.impl.Op.type.2 (%Int.as.AddWith.impl.Op.type.ba6b2a.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.f3c.%Int.as.AddWith.impl.Op.2 (constants.%Int.as.AddWith.impl.Op.c699ec.1)]
// CHECK:STDOUT:   %AddWith.impl_witness_table.b4f = impl_witness_table (%Core.import_ref.dcfa65.2, %Core.import_ref.b13), @Int.as.AddWith.impl.f3c [concrete]
// CHECK:STDOUT:   %Core.Op.a06: @Int.as.AddWith.impl.f3c.%Int.as.AddWith.impl.Op.type.1 (%Int.as.AddWith.impl.Op.type.ba6b2a.2) = import_ref Core//prelude/types/int, Op, loaded [symbolic = @Int.as.AddWith.impl.f3c.%Int.as.AddWith.impl.Op.1 (constants.%Int.as.AddWith.impl.Op.c699ec.2)]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Both.decl: %Both.type = fn_decl @Both [concrete = constants.%Both] {
// CHECK:STDOUT:     %n.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%n.param_patt]
// CHECK:STDOUT:     %n.patt: %pattern_type.d94 = wrapper_binding_pattern n, %n.param_patt [concrete = constants.%n.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.14a = out_param_pattern [concrete = constants.%return.param_patt.ecf]
// CHECK:STDOUT:     %return.patt: %pattern_type.14a = return_slot_pattern %return.param_patt, %Result.loc12 [concrete = constants.%return.patt.486]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Core.ref.loc12: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Result.ref.loc12: %Result.type = name_ref Result, imports.%Core.Result.6a4 [concrete = constants.%Result.generic]
// CHECK:STDOUT:     %.loc12_33: %empty_tuple.type = tuple_literal () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:     %i32.loc12_36: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc12_39.4: type = converted %.loc12_33, constants.%empty_tuple.type [concrete = constants.%empty_tuple.type]
// CHECK:STDOUT:     %Result.loc12: type = class_type @Result, @Result(constants.%empty_tuple.type, constants.%i32) [concrete = constants.%Result.1fb]
// CHECK:STDOUT:     %.loc12_39.5: Core.Form = init_form %Result.loc12 [concrete = constants.%.e99]
// CHECK:STDOUT:     %n.param: %i32 = value_param call_param0
// CHECK:STDOUT:     %i32.loc12_12: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %n: %i32 = wrapper_binding n, %n.param
// CHECK:STDOUT:     %return.param: ref %Result.1fb = out_param call_param1
// CHECK:STDOUT:     %return: ref %Result.1fb = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Both(%n.param: %i32) -> out %return.param: %Result.1fb {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Check.ref.loc13: %Check.type = name_ref Check, file.%Check.decl [concrete = constants.%Check]
// CHECK:STDOUT:   %n.ref.loc13: %i32 = name_ref n, %n
// CHECK:STDOUT:   %.loc13_10.1: ref %Result.1fb = temporary_storage
// CHECK:STDOUT:   %Check.call.loc13: init %Result.1fb to %.loc13_10.1 = call %Check.ref.loc13(%n.ref.loc13)
// CHECK:STDOUT:   %.loc13_10.2: ref %Result.1fb = temporary %.loc13_10.1, %Check.call.loc13
// CHECK:STDOUT:   %impl.elem2.loc13: %.201 = impl_witness_access constants.%Try.impl_witness.d4b, element2 [concrete = constants.%Result.as.Try.impl.Branch.014]
// CHECK:STDOUT:   %bound_method.loc13_11.1: <bound method> = bound_method %.loc13_10.2, %impl.elem2.loc13
// CHECK:STDOUT:   %specific_fn.loc13_11.1: <specific function> = specific_function %impl.elem2.loc13, @Result.as.Try.impl.Branch(constants.%empty_tuple.type, constants.%i32) [concrete = constants.%Result.as.Try.impl.Branch.specific_fn.b5c]
// CHECK:STDOUT:   %bound_method.loc13_11.2: <bound method> = bound_method %.loc13_10.2, %specific_fn.loc13_11.1
// CHECK:STDOUT:   %.loc13_11.1: ref %ControlFlow.794 = temporary_storage
// CHECK:STDOUT:   %.loc13_10.3: %Result.1fb = acquire_value %.loc13_10.2
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.call.loc13: init %ControlFlow.794 to %.loc13_11.1 = call %bound_method.loc13_11.2(%.loc13_10.3)
// CHECK:STDOUT:   %.loc13_11.2: ref %ControlFlow.794 = temporary %.loc13_11.1, %Result.as.Try.impl.Branch.call.loc13
// CHECK:STDOUT:   %int_1.loc13: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc13_11.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc13_11.3: <bound method> = bound_method %int_1.loc13, %impl.elem0.loc13_11.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143]
// CHECK:STDOUT:   %specific_fn.loc13_11.2: <specific function> = specific_function %impl.elem0.loc13_11.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc13_11.4: <bound method> = bound_method %int_1.loc13, %specific_fn.loc13_11.2 [concrete = constants.%bound_method.47f]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13: init %u1 = call %bound_method.loc13_11.4(%int_1.loc13) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc13_11.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc13_11.4: %u1 = converted %int_1.loc13, %.loc13_11.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc13_11.5: ref %u1 = class_element_access %.loc13_11.2, element0
// CHECK:STDOUT:   %impl.elem0.loc13_11.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc13_11.5: <bound method> = bound_method %.loc13_11.4, %impl.elem0.loc13_11.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc13_11.3: <specific function> = specific_function %impl.elem0.loc13_11.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc13_11.6: <bound method> = bound_method %.loc13_11.4, %specific_fn.loc13_11.3 [concrete = constants.%bound_method.87c]
// CHECK:STDOUT:   %.loc13_11.6: %u1 = acquire_value %.loc13_11.5
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc13: init bool = call %bound_method.loc13_11.6(%.loc13_11.4, %.loc13_11.6)
// CHECK:STDOUT:   %.loc13_11.7: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc13
// CHECK:STDOUT:   %.loc13_11.8: bool = converted %UInt.as.EqWith.impl.Equal.call.loc13, %.loc13_11.7
// CHECK:STDOUT:   if %.loc13_11.8 br !.loc13_11.1 else br !.loc13_11.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc13_11.1:
// CHECK:STDOUT:   %.loc13_11.9: ref %.a9b6 = class_element_access %.loc13_11.2, element1
// CHECK:STDOUT:   %.loc13_11.10: ref %tuple.type.294 = class_element_access %.loc13_11.9, element1
// CHECK:STDOUT:   %tuple.elem0.loc13_11.1: ref %i32 = tuple_access %.loc13_11.10, element0
// CHECK:STDOUT:   %.loc13_11.11: %i32 = acquire_value %tuple.elem0.loc13_11.1
// CHECK:STDOUT:   %Try.facet.loc13: %Try.type = facet_value constants.%Result.1fb, (constants.%Try.impl_witness.d4b) [concrete = constants.%Try.facet.af3]
// CHECK:STDOUT:   %.loc13_11.12: %Try.type = converted constants.%Result.1fb, %Try.facet.loc13 [concrete = constants.%Try.facet.af3]
// CHECK:STDOUT:   %impl.elem3.loc13: %.55c = impl_witness_access constants.%Try.impl_witness.d4b, element3 [concrete = constants.%Result.as.Try.impl.FromBreak.021]
// CHECK:STDOUT:   %specific_fn.loc13_11.4: <specific function> = specific_function %impl.elem3.loc13, @Result.as.Try.impl.FromBreak(constants.%empty_tuple.type, constants.%i32) [concrete = constants.%Result.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   %.loc12_39.1: ref %Result.1fb = splice_block %return.param {}
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.call.loc13: init %Result.1fb to %.loc12_39.1 = call %specific_fn.loc13_11.4(%.loc13_11.11)
// CHECK:STDOUT:   %Destroy.facet.loc13_11.1: %Destroy.type = facet_value constants.%ControlFlow.794, (constants.%DestroyImpl.impl_witness.a20, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.783]
// CHECK:STDOUT:   %.loc13_11.13: %Destroy.type = converted constants.%ControlFlow.794, %Destroy.facet.loc13_11.1 [concrete = constants.%Destroy.facet.783]
// CHECK:STDOUT:   %Destroy.facet.loc13_11.2: %Destroy.type = facet_value constants.%ControlFlow.794, (constants.%DestroyImpl.impl_witness.a20, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.783]
// CHECK:STDOUT:   %.loc13_11.14: %Destroy.type = converted constants.%ControlFlow.794, %Destroy.facet.loc13_11.2 [concrete = constants.%Destroy.facet.783]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc13_11.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc13_11.2)
// CHECK:STDOUT:   %Destroy.facet.loc13_10.1: %Destroy.type = facet_value constants.%Result.1fb, (constants.%DestroyImpl.impl_witness.ac7, constants.%custom_witness.b80ef6.11) [concrete = constants.%Destroy.facet.38a]
// CHECK:STDOUT:   %.loc13_10.4: %Destroy.type = converted constants.%Result.1fb, %Destroy.facet.loc13_10.1 [concrete = constants.%Destroy.facet.38a]
// CHECK:STDOUT:   %Destroy.facet.loc13_10.2: %Destroy.type = facet_value constants.%Result.1fb, (constants.%DestroyImpl.impl_witness.ac7, constants.%custom_witness.b80ef6.11) [concrete = constants.%Destroy.facet.38a]
// CHECK:STDOUT:   %.loc13_10.5: %Destroy.type = converted constants.%Result.1fb, %Destroy.facet.loc13_10.2 [concrete = constants.%Destroy.facet.38a]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc13_10.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc13_10.2)
// CHECK:STDOUT:   return %Result.as.Try.impl.FromBreak.call.loc13 to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc13_11.2:
// CHECK:STDOUT:   %.loc13_11.15: ref %.a9b6 = class_element_access %.loc13_11.2, element1
// CHECK:STDOUT:   %.loc13_11.16: ref %tuple.type.9fb = class_element_access %.loc13_11.15, element0
// CHECK:STDOUT:   %tuple.elem0.loc13_11.2: ref %empty_tuple.type = tuple_access %.loc13_11.16, element0
// CHECK:STDOUT:   %empty_tuple.loc13: %empty_tuple.type = tuple_value () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %.loc13_11.17: %empty_tuple.type = converted %tuple.elem0.loc13_11.2, %empty_tuple.loc13 [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %Destroy.facet.loc13_11.3: %Destroy.type = facet_value constants.%ControlFlow.794, (constants.%DestroyImpl.impl_witness.a20, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.783]
// CHECK:STDOUT:   %.loc13_11.18: %Destroy.type = converted constants.%ControlFlow.794, %Destroy.facet.loc13_11.3 [concrete = constants.%Destroy.facet.783]
// CHECK:STDOUT:   %Destroy.facet.loc13_11.4: %Destroy.type = facet_value constants.%ControlFlow.794, (constants.%DestroyImpl.impl_witness.a20, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.783]
// CHECK:STDOUT:   %.loc13_11.19: %Destroy.type = converted constants.%ControlFlow.794, %Destroy.facet.loc13_11.4 [concrete = constants.%Destroy.facet.783]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc13_11.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%.loc13_11.2)
// CHECK:STDOUT:   %Destroy.facet.loc13_10.3: %Destroy.type = facet_value constants.%Result.1fb, (constants.%DestroyImpl.impl_witness.ac7, constants.%custom_witness.b80ef6.11) [concrete = constants.%Destroy.facet.38a]
// CHECK:STDOUT:   %.loc13_10.6: %Destroy.type = converted constants.%Result.1fb, %Destroy.facet.loc13_10.3 [concrete = constants.%Destroy.facet.38a]
// CHECK:STDOUT:   %Destroy.facet.loc13_10.4: %Destroy.type = facet_value constants.%Result.1fb, (constants.%DestroyImpl.impl_witness.ac7, constants.%custom_witness.b80ef6.11) [concrete = constants.%Destroy.facet.38a]
// CHECK:STDOUT:   %.loc13_10.7: %Destroy.type = converted constants.%Result.1fb, %Destroy.facet.loc13_10.4 [concrete = constants.%Destroy.facet.38a]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc13_10.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%.loc13_10.2)
// CHECK:STDOUT:   %Check.ref.loc14: %Check.type = name_ref Check, file.%Check.decl [concrete = constants.%Check]
// CHECK:STDOUT:   %n.ref.loc14: %i32 = name_ref n, %n
// CHECK:STDOUT:   %int_1.loc14_13: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem1: %.e3c = impl_witness_access constants.%AddWith.impl_witness.84c, element1 [concrete = constants.%Int.as.AddWith.impl.Op.6ce685.2]
// CHECK:STDOUT:   %bound_method.loc14_11.1: <bound method> = bound_method %n.ref.loc14, %impl.elem1
// CHECK:STDOUT:   %specific_fn.loc14_11: <specific function> = specific_function %impl.elem1, @Int.as.AddWith.impl.Op.2(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.187e55.1]
// CHECK:STDOUT:   %bound_method.loc14_11.2: <bound method> = bound_method %n.ref.loc14, %specific_fn.loc14_11
// CHECK:STDOUT:   %.loc14_11.1: %Int.as.AddWith.impl.Op.type.b5eb5d.1 = specific_constant imports.%Core.Op.a06, @Int.as.AddWith.impl.f3c(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%Int.as.AddWith.impl.Op.6ce685.1]
// CHECK:STDOUT:   %Op.ref: %Int.as.AddWith.impl.Op.type.b5eb5d.1 = name_ref Op, %.loc14_11.1 [concrete = constants.%Int.as.AddWith.impl.Op.6ce685.1]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.bound: <bound method> = bound_method %n.ref.loc14, %Op.ref
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn: <specific function> = specific_function %Op.ref, @Int.as.AddWith.impl.Op.3(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.187e55.2]
// CHECK:STDOUT:   %bound_method.loc14_11.3: <bound method> = bound_method %n.ref.loc14, %Int.as.AddWith.impl.Op.specific_fn
// CHECK:STDOUT:   %impl.elem0.loc14_13: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc14_13.1: <bound method> = bound_method %int_1.loc14_13, %impl.elem0.loc14_13 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.282]
// CHECK:STDOUT:   %specific_fn.loc14_13: <specific function> = specific_function %impl.elem0.loc14_13, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc14_13.2: <bound method> = bound_method %int_1.loc14_13, %specific_fn.loc14_13 [concrete = constants.%bound_method.3bd]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc14_13: init %i32 = call %bound_method.loc14_13.2(%int_1.loc14_13) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc14_13.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc14_13 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc14_13.2: %i32 = converted %int_1.loc14_13, %.loc14_13.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call: init %i32 = call %bound_method.loc14_11.3(%n.ref.loc14, %.loc14_13.2)
// CHECK:STDOUT:   %.loc14_14.1: ref %Result.1fb = temporary_storage
// CHECK:STDOUT:   %.loc14_11.2: %i32 = value_of_initializer %Int.as.AddWith.impl.Op.call
// CHECK:STDOUT:   %.loc14_11.3: %i32 = converted %Int.as.AddWith.impl.Op.call, %.loc14_11.2
// CHECK:STDOUT:   %Check.call.loc14: init %Result.1fb to %.loc14_14.1 = call %Check.ref.loc14(%.loc14_11.3)
// CHECK:STDOUT:   %.loc14_14.2: ref %Result.1fb = temporary %.loc14_14.1, %Check.call.loc14
// CHECK:STDOUT:   %impl.elem2.loc14: %.201 = impl_witness_access constants.%Try.impl_witness.d4b, element2 [concrete = constants.%Result.as.Try.impl.Branch.014]
// CHECK:STDOUT:   %bound_method.loc14_15.1: <bound method> = bound_method %.loc14_14.2, %impl.elem2.loc14
// CHECK:STDOUT:   %specific_fn.loc14_15.1: <specific function> = specific_function %impl.elem2.loc14, @Result.as.Try.impl.Branch(constants.%empty_tuple.type, constants.%i32) [concrete = constants.%Result.as.Try.impl.Branch.specific_fn.b5c]
// CHECK:STDOUT:   %bound_method.loc14_15.2: <bound method> = bound_method %.loc14_14.2, %specific_fn.loc14_15.1
// CHECK:STDOUT:   %.loc14_15.1: ref %ControlFlow.794 = temporary_storage
// CHECK:STDOUT:   %.loc14_14.3: %Result.1fb = acquire_value %.loc14_14.2
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.call.loc14: init %ControlFlow.794 to %.loc14_15.1 = call %bound_method.loc14_15.2(%.loc14_14.3)
// CHECK:STDOUT:   %.loc14_15.2: ref %ControlFlow.794 = temporary %.loc14_15.1, %Result.as.Try.impl.Branch.call.loc14
// CHECK:STDOUT:   %int_1.loc14_15: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc14_15.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc14_15.3: <bound method> = bound_method %int_1.loc14_15, %impl.elem0.loc14_15.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143]
// CHECK:STDOUT:   %specific_fn.loc14_15.2: <specific function> = specific_function %impl.elem0.loc14_15.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc14_15.4: <bound method> = bound_method %int_1.loc14_15, %specific_fn.loc14_15.2 [concrete = constants.%bound_method.47f]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc14_15: init %u1 = call %bound_method.loc14_15.4(%int_1.loc14_15) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc14_15.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc14_15 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc14_15.4: %u1 = converted %int_1.loc14_15, %.loc14_15.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc14_15.5: ref %u1 = class_element_access %.loc14_15.2, element0
// CHECK:STDOUT:   %impl.elem0.loc14_15.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc14_15.5: <bound method> = bound_method %.loc14_15.4, %impl.elem0.loc14_15.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc14_15.3: <specific function> = specific_function %impl.elem0.loc14_15.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc14_15.6: <bound method> = bound_method %.loc14_15.4, %specific_fn.loc14_15.3 [concrete = constants.%bound_method.87c]
// CHECK:STDOUT:   %.loc14_15.6: %u1 = acquire_value %.loc14_15.5
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc14: init bool = call %bound_method.loc14_15.6(%.loc14_15.4, %.loc14_15.6)
// CHECK:STDOUT:   %.loc14_15.7: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc14
// CHECK:STDOUT:   %.loc14_15.8: bool = converted %UInt.as.EqWith.impl.Equal.call.loc14, %.loc14_15.7
// CHECK:STDOUT:   if %.loc14_15.8 br !.loc14_15.1 else br !.loc14_15.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc14_15.1:
// CHECK:STDOUT:   %.loc14_15.9: ref %.a9b6 = class_element_access %.loc14_15.2, element1
// CHECK:STDOUT:   %.loc14_15.10: ref %tuple.type.294 = class_element_access %.loc14_15.9, element1
// CHECK:STDOUT:   %tuple.elem0.loc14_15.1: ref %i32 = tuple_access %.loc14_15.10, element0
// CHECK:STDOUT:   %.loc14_15.11: %i32 = acquire_value %tuple.elem0.loc14_15.1
// CHECK:STDOUT:   %Try.facet.loc14: %Try.type = facet_value constants.%Result.1fb, (constants.%Try.impl_witness.d4b) [concrete = constants.%Try.facet.af3]
// CHECK:STDOUT:   %.loc14_15.12: %Try.type = converted constants.%Result.1fb, %Try.facet.loc14 [concrete = constants.%Try.facet.af3]
// CHECK:STDOUT:   %impl.elem3.loc14: %.55c = impl_witness_access constants.%Try.impl_witness.d4b, element3 [concrete = constants.%Result.as.Try.impl.FromBreak.021]
// CHECK:STDOUT:   %specific_fn.loc14_15.4: <specific function> = specific_function %impl.elem3.loc14, @Result.as.Try.impl.FromBreak(constants.%empty_tuple.type, constants.%i32) [concrete = constants.%Result.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   %.loc12_39.2: ref %Result.1fb = splice_block %return.param {}
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.call.loc14: init %Result.1fb to %.loc12_39.2 = call %specific_fn.loc14_15.4(%.loc14_15.11)
// CHECK:STDOUT:   %Destroy.facet.loc14_15.1: %Destroy.type = facet_value constants.%ControlFlow.794, (constants.%DestroyImpl.impl_witness.a20, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.783]
// CHECK:STDOUT:   %.loc14_15.13: %Destroy.type = converted constants.%ControlFlow.794, %Destroy.facet.loc14_15.1 [concrete = constants.%Destroy.facet.783]
// CHECK:STDOUT:   %Destroy.facet.loc14_15.2: %Destroy.type = facet_value constants.%ControlFlow.794, (constants.%DestroyImpl.impl_witness.a20, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.783]
// CHECK:STDOUT:   %.loc14_15.14: %Destroy.type = converted constants.%ControlFlow.794, %Destroy.facet.loc14_15.2 [concrete = constants.%Destroy.facet.783]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc14_15.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.5(%.loc14_15.2)
// CHECK:STDOUT:   %Destroy.facet.loc14_14.1: %Destroy.type = facet_value constants.%Result.1fb, (constants.%DestroyImpl.impl_witness.ac7, constants.%custom_witness.b80ef6.11) [concrete = constants.%Destroy.facet.38a]
// CHECK:STDOUT:   %.loc14_14.4: %Destroy.type = converted constants.%Result.1fb, %Destroy.facet.loc14_14.1 [concrete = constants.%Destroy.facet.38a]
// CHECK:STDOUT:   %Destroy.facet.loc14_14.2: %Destroy.type = facet_value constants.%Result.1fb, (constants.%DestroyImpl.impl_witness.ac7, constants.%custom_witness.b80ef6.11) [concrete = constants.%Destroy.facet.38a]
// CHECK:STDOUT:   %.loc14_14.5: %Destroy.type = converted constants.%Result.1fb, %Destroy.facet.loc14_14.2 [concrete = constants.%Destroy.facet.38a]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc14_14.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.6(%.loc14_14.2)
// CHECK:STDOUT:   return %Result.as.Try.impl.FromBreak.call.loc14 to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc14_15.2:
// CHECK:STDOUT:   %.loc14_15.15: ref %.a9b6 = class_element_access %.loc14_15.2, element1
// CHECK:STDOUT:   %.loc14_15.16: ref %tuple.type.9fb = class_element_access %.loc14_15.15, element0
// CHECK:STDOUT:   %tuple.elem0.loc14_15.2: ref %empty_tuple.type = tuple_access %.loc14_15.16, element0
// CHECK:STDOUT:   %empty_tuple.loc14: %empty_tuple.type = tuple_value () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %.loc14_15.17: %empty_tuple.type = converted %tuple.elem0.loc14_15.2, %empty_tuple.loc14 [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %Destroy.facet.loc14_15.3: %Destroy.type = facet_value constants.%ControlFlow.794, (constants.%DestroyImpl.impl_witness.a20, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.783]
// CHECK:STDOUT:   %.loc14_15.18: %Destroy.type = converted constants.%ControlFlow.794, %Destroy.facet.loc14_15.3 [concrete = constants.%Destroy.facet.783]
// CHECK:STDOUT:   %Destroy.facet.loc14_15.4: %Destroy.type = facet_value constants.%ControlFlow.794, (constants.%DestroyImpl.impl_witness.a20, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.783]
// CHECK:STDOUT:   %.loc14_15.19: %Destroy.type = converted constants.%ControlFlow.794, %Destroy.facet.loc14_15.4 [concrete = constants.%Destroy.facet.783]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc14_15.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.7(%.loc14_15.2)
// CHECK:STDOUT:   %Destroy.facet.loc14_14.3: %Destroy.type = facet_value constants.%Result.1fb, (constants.%DestroyImpl.impl_witness.ac7, constants.%custom_witness.b80ef6.11) [concrete = constants.%Destroy.facet.38a]
// CHECK:STDOUT:   %.loc14_14.6: %Destroy.type = converted constants.%Result.1fb, %Destroy.facet.loc14_14.3 [concrete = constants.%Destroy.facet.38a]
// CHECK:STDOUT:   %Destroy.facet.loc14_14.4: %Destroy.type = facet_value constants.%Result.1fb, (constants.%DestroyImpl.impl_witness.ac7, constants.%custom_witness.b80ef6.11) [concrete = constants.%Destroy.facet.38a]
// CHECK:STDOUT:   %.loc14_14.7: %Destroy.type = converted constants.%Result.1fb, %Destroy.facet.loc14_14.4 [concrete = constants.%Destroy.facet.38a]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc14_14.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.8(%.loc14_14.2)
// CHECK:STDOUT:   %Core.ref.loc15: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %Result.ref.loc15: %Result.type = name_ref Result, imports.%Core.Result.6a4 [concrete = constants.%Result.generic]
// CHECK:STDOUT:   %.loc15_23: %empty_tuple.type = tuple_literal () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %i32.loc15: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %.loc15_29: type = converted %.loc15_23, constants.%empty_tuple.type [concrete = constants.%empty_tuple.type]
// CHECK:STDOUT:   %Result.loc15: type = class_type @Result, @Result(constants.%empty_tuple.type, constants.%i32) [concrete = constants.%Result.1fb]
// CHECK:STDOUT:   %.loc15_30: %Result.Success.type.634 = specific_constant imports.%Core.import_ref.5a4, @Result(constants.%empty_tuple.type, constants.%i32) [concrete = constants.%Result.Success.91d]
// CHECK:STDOUT:   %Success.ref: %Result.Success.type.634 = name_ref Success, %.loc15_30 [concrete = constants.%Result.Success.91d]
// CHECK:STDOUT:   %.loc15_40.1: %empty_tuple.type = tuple_literal () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %Result.Success.specific_fn: <specific function> = specific_function %Success.ref, @Result.Success(constants.%empty_tuple.type, constants.%i32) [concrete = constants.%Result.Success.specific_fn]
// CHECK:STDOUT:   %.loc12_39.3: ref %Result.1fb = splice_block %return.param {}
// CHECK:STDOUT:   %empty_tuple.loc15: %empty_tuple.type = tuple_value () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %.loc15_40.2: %empty_tuple.type = converted %.loc15_40.1, %empty_tuple.loc15 [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %Result.Success.call: init %Result.1fb to %.loc12_39.3 = call %Result.Success.specific_fn(%.loc15_40.2)
// CHECK:STDOUT:   return %Result.Success.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_11.1(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_11.2(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_11.3(%self.param: ref %tuple.type.9fb) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %tuple.elem0: ref %empty_tuple.type = tuple_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc13_11.1: %Destroy.type = facet_value constants.%empty_tuple.type, (constants.%DestroyImpl.impl_witness.674, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.939]
// CHECK:STDOUT:   %.loc13_11.1: %Destroy.type = converted constants.%empty_tuple.type, %Destroy.facet.loc13_11.1 [concrete = constants.%Destroy.facet.939]
// CHECK:STDOUT:   %Destroy.facet.loc13_11.2: %Destroy.type = facet_value constants.%empty_tuple.type, (constants.%DestroyImpl.impl_witness.674, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.939]
// CHECK:STDOUT:   %.loc13_11.2: %Destroy.type = converted constants.%empty_tuple.type, %Destroy.facet.loc13_11.2 [concrete = constants.%Destroy.facet.939]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%tuple.elem0)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_11.4(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_11.5(%self.param: ref %tuple.type.294) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %tuple.elem0: ref %i32 = tuple_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc13_11.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc13_11.1: %Destroy.type = converted constants.%i32, %Destroy.facet.loc13_11.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc13_11.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc13_11.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc13_11.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%tuple.elem0)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_11.6(%self.param: ref %.a9b6) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_11.7(%self.param: ref %struct_type.discriminant.payload.6e4) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc13_11.1: ref %.a9b6 = struct_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc13_11.1: %Destroy.type = facet_value constants.%.a9b6, (constants.%DestroyImpl.impl_witness.c2d, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.b29]
// CHECK:STDOUT:   %.loc13_11.2: %Destroy.type = converted constants.%.a9b6, %Destroy.facet.loc13_11.1 [concrete = constants.%Destroy.facet.b29]
// CHECK:STDOUT:   %Destroy.facet.loc13_11.2: %Destroy.type = facet_value constants.%.a9b6, (constants.%DestroyImpl.impl_witness.c2d, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.b29]
// CHECK:STDOUT:   %.loc13_11.3: %Destroy.type = converted constants.%.a9b6, %Destroy.facet.loc13_11.2 [concrete = constants.%Destroy.facet.b29]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc13_11.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc13_11.1)
// CHECK:STDOUT:   %.loc13_11.4: ref %u1 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc13_11.3: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc13_11.5: %Destroy.type = converted constants.%u1, %Destroy.facet.loc13_11.3 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %Destroy.facet.loc13_11.4: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc13_11.6: %Destroy.type = converted constants.%u1, %Destroy.facet.loc13_11.4 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc13_11.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc13_11.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_11.8(%self.param: ref %ControlFlow.794) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_10.1(%self.param: ref %.9f5) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_10.2(%self.param: ref %struct_type.discriminant.payload.7a5) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc13_10.1: ref %.9f5 = struct_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc13_10.1: %Destroy.type = facet_value constants.%.9f5, (constants.%DestroyImpl.impl_witness.737, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.f83]
// CHECK:STDOUT:   %.loc13_10.2: %Destroy.type = converted constants.%.9f5, %Destroy.facet.loc13_10.1 [concrete = constants.%Destroy.facet.f83]
// CHECK:STDOUT:   %Destroy.facet.loc13_10.2: %Destroy.type = facet_value constants.%.9f5, (constants.%DestroyImpl.impl_witness.737, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.f83]
// CHECK:STDOUT:   %.loc13_10.3: %Destroy.type = converted constants.%.9f5, %Destroy.facet.loc13_10.2 [concrete = constants.%Destroy.facet.f83]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc13_10.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc13_10.1)
// CHECK:STDOUT:   %.loc13_10.4: ref %u1 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc13_10.3: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc13_10.5: %Destroy.type = converted constants.%u1, %Destroy.facet.loc13_10.3 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %Destroy.facet.loc13_10.4: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc13_10.6: %Destroy.type = converted constants.%u1, %Destroy.facet.loc13_10.4 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc13_10.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc13_10.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_10.3(%self.param: ref %Result.1fb) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- generic.carbon = $generic
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.9a587c.1: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.3a0592.1: %pattern_type.9a587c.1 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %E.patt: %pattern_type.9a587c.1 = symbolic_binding_pattern E, 1 [symbolic]
// CHECK:STDOUT:   %E: type = symbolic_binding E, 1 [symbolic]
// CHECK:STDOUT:   %Result.type: type = parameterized_class_name_type @Result [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Result.generic: %Result.type = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.17989b.1: type = tuple_type (%E) [symbolic]
// CHECK:STDOUT:   %tuple.type.026b76.1: type = tuple_type (%T.67d) [symbolic]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Result: type = class_type @Result, @Result(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %pattern_type.a94: type = pattern_type %Result [symbolic]
// CHECK:STDOUT:   %return.param_patt.688: %pattern_type.a94 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %Result.Success.type: type = fn_type @Result.Success, @Result(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %Result.Success: %Result.Success.type = struct_value () [symbolic]
// CHECK:STDOUT:   %require_complete.441886.1: <witness> = require_complete_type %E [symbolic]
// CHECK:STDOUT:   %require_complete.9443dd.1: <witness> = require_complete_type %T.67d [symbolic]
// CHECK:STDOUT:   %pattern_type.51d1c4.1: type = pattern_type %T.67d [symbolic]
// CHECK:STDOUT:   %.ed2: Core.Form = init_form %Result [symbolic]
// CHECK:STDOUT:   %require_complete.732: <witness> = require_complete_type %Result [symbolic]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %r.param_patt: %pattern_type.a94 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %r.patt: %pattern_type.a94 = wrapper_binding_pattern r, %r.param_patt [symbolic]
// CHECK:STDOUT:   %return.patt.1d4: %pattern_type.a94 = return_slot_pattern %return.param_patt.688, %Result [symbolic]
// CHECK:STDOUT:   %Passthrough.type: type = fn_type @Passthrough [concrete]
// CHECK:STDOUT:   %Passthrough: %Passthrough.type = struct_value () [concrete]
// CHECK:STDOUT:   %v.patt: %pattern_type.51d1c4.1 = value_binding_pattern v [symbolic]
// CHECK:STDOUT:   %Try.type: type = facet_type <@Try> [concrete]
// CHECK:STDOUT:   %Try.impl_witness: <witness> = impl_witness imports.%Try.impl_witness_table, @Result.as.Try.impl(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.type: type = fn_type @Result.as.Try.impl.FromBreak, @Result.as.Try.impl(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak: %Result.as.Try.impl.FromBreak.type = struct_value () [symbolic]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.type: type = fn_type @Result.as.Try.impl.Branch, @Result.as.Try.impl(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch: %Result.as.Try.impl.Branch.type = struct_value () [symbolic]
// CHECK:STDOUT:   %ControlFlow.0d7e6a.2: type = class_type @ControlFlow, @ControlFlow(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %.bef625.2: type = custom_layout_type {size=0, align=0, .Continue@0: %tuple.type.026b76.1, .Break@0: %tuple.type.17989b.1} [symbolic]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.specific_fn: <specific function> = specific_function %Result.as.Try.impl.Branch, @Result.as.Try.impl.Branch(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %Try.facet: %Try.type = facet_value %Result, (%Try.impl_witness) [symbolic]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.941: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet) [symbolic]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type.7a8: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Try.facet) [symbolic]
// CHECK:STDOUT:   %.f8e: type = fn_type_with_self_type %Try.WithSelf.Branch.type.941, %Try.facet [symbolic]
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
// CHECK:STDOUT:   %.678: type = fn_type_with_self_type %Try.WithSelf.FromBreak.type.7a8, %Try.facet [symbolic]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.specific_fn: <specific function> = specific_function %Result.as.Try.impl.FromBreak, @Result.as.Try.impl.FromBreak(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.4da: <witness> = lookup_impl_witness %ControlFlow.0d7e6a.2, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.2dd: <witness> = lookup_impl_witness %ControlFlow.0d7e6a.2, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %Destroy.facet: %Destroy.type = facet_value %ControlFlow.0d7e6a.2, (%DestroyImpl.lookup_impl_witness.4da, %SubobjectDestroy.lookup_impl_witness.2dd) [symbolic]
// CHECK:STDOUT:   %Result.Success.specific_fn: <specific function> = specific_function %Result.Success, @Result.Success(%T.67d, %E) [symbolic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Result = %Core.Result
// CHECK:STDOUT:     .Try = %Core.Try
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     .EqWith = %Core.EqWith
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Result: %Result.type = import_ref Core//prelude/types/result, Result, loaded [concrete = constants.%Result.generic]
// CHECK:STDOUT:   %Core.import_ref.5a4: @Result.%Result.Success.type (%Result.Success.type) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.%Result.Success (constants.%Result.Success)]
// CHECK:STDOUT:   %Core.Try: type = import_ref Core//prelude/try, Try, loaded [concrete = constants.%Try.type]
// CHECK:STDOUT:   %Core.import_ref.0b3 = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.6e9 = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.f1b: @Result.as.Try.impl.%Result.as.Try.impl.Branch.type (%Result.as.Try.impl.Branch.type) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.as.Try.impl.%Result.as.Try.impl.Branch (constants.%Result.as.Try.impl.Branch)]
// CHECK:STDOUT:   %Core.import_ref.98d: @Result.as.Try.impl.%Result.as.Try.impl.FromBreak.type (%Result.as.Try.impl.FromBreak.type) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.as.Try.impl.%Result.as.Try.impl.FromBreak (constants.%Result.as.Try.impl.FromBreak)]
// CHECK:STDOUT:   %Try.impl_witness_table = impl_witness_table (%Core.import_ref.0b3, %Core.import_ref.6e9, %Core.import_ref.f1b, %Core.import_ref.98d), @Result.as.Try.impl [concrete]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.import_ref.685: @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.60e)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.79a = impl_witness_table (%Core.import_ref.685), @Core.IntLiteral.as.ImplicitAs.impl.bd8 [concrete]
// CHECK:STDOUT:   %Core.EqWith: %EqWith.type.f77 = import_ref Core//prelude/operators/comparison, EqWith, loaded [concrete = constants.%EqWith.generic]
// CHECK:STDOUT:   %Core.import_ref.deb: @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.11d) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.08c)]
// CHECK:STDOUT:   %Core.import_ref.64b = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.2b8 = impl_witness_table (%Core.import_ref.deb, %Core.import_ref.64b), @UInt.as.EqWith.impl.4ed [concrete]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Passthrough.decl: %Passthrough.type = fn_decl @Passthrough [concrete = constants.%Passthrough] {
// CHECK:STDOUT:     %T.patt.loc8_17.1: %pattern_type.9a587c.1 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc8_17.2 (constants.%T.patt.3a0592.1)]
// CHECK:STDOUT:     %E.patt.loc8_26.1: %pattern_type.9a587c.1 = symbolic_binding_pattern E, 1 [symbolic = %E.patt.loc8_26.2 (constants.%E.patt)]
// CHECK:STDOUT:     %r.param_patt.loc8_35.1: @Passthrough.%pattern_type.loc8 (%pattern_type.a94) = value_param_pattern [symbolic = %r.param_patt.loc8_35.2 (constants.%r.param_patt)]
// CHECK:STDOUT:     %r.patt.loc8_35.1: @Passthrough.%pattern_type.loc8 (%pattern_type.a94) = wrapper_binding_pattern r, %r.param_patt.loc8_35.1 [symbolic = %r.patt.loc8_35.2 (constants.%r.patt)]
// CHECK:STDOUT:     %return.param_patt.loc8_75.1: @Passthrough.%pattern_type.loc8 (%pattern_type.a94) = out_param_pattern [symbolic = %return.param_patt.loc8_75.2 (constants.%return.param_patt.688)]
// CHECK:STDOUT:     %return.patt.loc8_56.1: @Passthrough.%pattern_type.loc8 (%pattern_type.a94) = return_slot_pattern %return.param_patt.loc8_75.1, %Result.loc8_75 [symbolic = %return.patt.loc8_56.2 (constants.%return.patt.1d4)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Core.ref.loc8_59: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Result.ref.loc8_63: %Result.type = name_ref Result, imports.%Core.Result [concrete = constants.%Result.generic]
// CHECK:STDOUT:     %T.ref.loc8_71: type = name_ref T, %T.loc8_17.2 [symbolic = %T.loc8_17.1 (constants.%T.67d)]
// CHECK:STDOUT:     %E.ref.loc8_74: type = name_ref E, %E.loc8_26.2 [symbolic = %E.loc8_26.1 (constants.%E)]
// CHECK:STDOUT:     %Result.loc8_75: type = class_type @Result, @Result(constants.%T.67d, constants.%E) [symbolic = %Result.loc8_53.1 (constants.%Result)]
// CHECK:STDOUT:     %.loc8_75.4: Core.Form = init_form %Result.loc8_75 [symbolic = %.loc8_75.3 (constants.%.ed2)]
// CHECK:STDOUT:     %.loc8_19.1: type = splice_block %.loc8_19.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen.loc8_17: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc8_19.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc8_17.2: type = symbolic_binding T, 0 [symbolic = %T.loc8_17.1 (constants.%T.67d)]
// CHECK:STDOUT:     %.loc8_28.1: type = splice_block %.loc8_28.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen.loc8_26: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc8_28.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %E.loc8_26.2: type = symbolic_binding E, 1 [symbolic = %E.loc8_26.1 (constants.%E)]
// CHECK:STDOUT:     %r.param: @Passthrough.%Result.loc8_53.1 (%Result) = value_param call_param0
// CHECK:STDOUT:     %.loc8_53: type = splice_block %Result.loc8_53.2 [symbolic = %Result.loc8_53.1 (constants.%Result)] {
// CHECK:STDOUT:       %Core.ref.loc8_37: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Result.ref.loc8_41: %Result.type = name_ref Result, imports.%Core.Result [concrete = constants.%Result.generic]
// CHECK:STDOUT:       %T.ref.loc8_49: type = name_ref T, %T.loc8_17.2 [symbolic = %T.loc8_17.1 (constants.%T.67d)]
// CHECK:STDOUT:       %E.ref.loc8_52: type = name_ref E, %E.loc8_26.2 [symbolic = %E.loc8_26.1 (constants.%E)]
// CHECK:STDOUT:       %Result.loc8_53.2: type = class_type @Result, @Result(constants.%T.67d, constants.%E) [symbolic = %Result.loc8_53.1 (constants.%Result)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %r: @Passthrough.%Result.loc8_53.1 (%Result) = wrapper_binding r, %r.param
// CHECK:STDOUT:     %return.param: ref @Passthrough.%Result.loc8_53.1 (%Result) = out_param call_param1
// CHECK:STDOUT:     %return: ref @Passthrough.%Result.loc8_53.1 (%Result) = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Passthrough(%T.loc8_17.2: type, %E.loc8_26.2: type) {
// CHECK:STDOUT:   %T.patt.loc8_17.2: %pattern_type.9a587c.1 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc8_17.2 (constants.%T.patt.3a0592.1)]
// CHECK:STDOUT:   %T.loc8_17.1: type = symbolic_binding T, 0 [symbolic = %T.loc8_17.1 (constants.%T.67d)]
// CHECK:STDOUT:   %E.patt.loc8_26.2: %pattern_type.9a587c.1 = symbolic_binding_pattern E, 1 [symbolic = %E.patt.loc8_26.2 (constants.%E.patt)]
// CHECK:STDOUT:   %E.loc8_26.1: type = symbolic_binding E, 1 [symbolic = %E.loc8_26.1 (constants.%E)]
// CHECK:STDOUT:   %Result.loc8_53.1: type = class_type @Result, @Result(%T.loc8_17.1, %E.loc8_26.1) [symbolic = %Result.loc8_53.1 (constants.%Result)]
// CHECK:STDOUT:   %pattern_type.loc8: type = pattern_type %Result.loc8_53.1 [symbolic = %pattern_type.loc8 (constants.%pattern_type.a94)]
// CHECK:STDOUT:   %r.param_patt.loc8_35.2: @Passthrough.%pattern_type.loc8 (%pattern_type.a94) = value_param_pattern [symbolic = %r.param_patt.loc8_35.2 (constants.%r.param_patt)]
// CHECK:STDOUT:   %r.patt.loc8_35.2: @Passthrough.%pattern_type.loc8 (%pattern_type.a94) = wrapper_binding_pattern r, %r.param_patt.loc8_35.2 [symbolic = %r.patt.loc8_35.2 (constants.%r.patt)]
// CHECK:STDOUT:   %.loc8_75.3: Core.Form = init_form %Result.loc8_53.1 [symbolic = %.loc8_75.3 (constants.%.ed2)]
// CHECK:STDOUT:   %return.param_patt.loc8_75.2: @Passthrough.%pattern_type.loc8 (%pattern_type.a94) = out_param_pattern [symbolic = %return.param_patt.loc8_75.2 (constants.%return.param_patt.688)]
// CHECK:STDOUT:   %return.patt.loc8_56.2: @Passthrough.%pattern_type.loc8 (%pattern_type.a94) = return_slot_pattern %return.param_patt.loc8_75.2, %Result.loc8_53.1 [symbolic = %return.patt.loc8_56.2 (constants.%return.patt.1d4)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc8: <witness> = require_complete_type %Result.loc8_53.1 [symbolic = %require_complete.loc8 (constants.%require_complete.732)]
// CHECK:STDOUT:   %require_complete.loc9_10: <witness> = require_complete_type %T.loc8_17.1 [symbolic = %require_complete.loc9_10 (constants.%require_complete.9443dd.1)]
// CHECK:STDOUT:   %pattern_type.loc9: type = pattern_type %T.loc8_17.1 [symbolic = %pattern_type.loc9 (constants.%pattern_type.51d1c4.1)]
// CHECK:STDOUT:   %v.patt.loc9_8.2: @Passthrough.%pattern_type.loc9 (%pattern_type.51d1c4.1) = value_binding_pattern v [symbolic = %v.patt.loc9_8.2 (constants.%v.patt)]
// CHECK:STDOUT:   %Try.impl_witness: <witness> = impl_witness imports.%Try.impl_witness_table, @Result.as.Try.impl(%T.loc8_17.1, %E.loc8_26.1) [symbolic = %Try.impl_witness (constants.%Try.impl_witness)]
// CHECK:STDOUT:   %Try.facet.loc9_15.2: %Try.type = facet_value %Result.loc8_53.1, (%Try.impl_witness) [symbolic = %Try.facet.loc9_15.2 (constants.%Try.facet)]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet.loc9_15.2) [symbolic = %Try.WithSelf.Branch.type (constants.%Try.WithSelf.Branch.type.941)]
// CHECK:STDOUT:   %.loc9_15.20: type = fn_type_with_self_type %Try.WithSelf.Branch.type, %Try.facet.loc9_15.2 [symbolic = %.loc9_15.20 (constants.%.f8e)]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.type: type = fn_type @Result.as.Try.impl.Branch, @Result.as.Try.impl(%T.loc8_17.1, %E.loc8_26.1) [symbolic = %Result.as.Try.impl.Branch.type (constants.%Result.as.Try.impl.Branch.type)]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch: @Passthrough.%Result.as.Try.impl.Branch.type (%Result.as.Try.impl.Branch.type) = struct_value () [symbolic = %Result.as.Try.impl.Branch (constants.%Result.as.Try.impl.Branch)]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.specific_fn: <specific function> = specific_function %Result.as.Try.impl.Branch, @Result.as.Try.impl.Branch(%T.loc8_17.1, %E.loc8_26.1) [symbolic = %Result.as.Try.impl.Branch.specific_fn (constants.%Result.as.Try.impl.Branch.specific_fn)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %tuple.type.loc9_15.1: type = tuple_type (%T.loc8_17.1) [symbolic = %tuple.type.loc9_15.1 (constants.%tuple.type.026b76.1)]
// CHECK:STDOUT:   %tuple.type.loc9_15.2: type = tuple_type (%E.loc8_26.1) [symbolic = %tuple.type.loc9_15.2 (constants.%tuple.type.17989b.1)]
// CHECK:STDOUT:   %.loc9_15.21: type = custom_layout_type {size=0, align=0, .Continue@0: @Passthrough.%tuple.type.loc9_15.1 (%tuple.type.026b76.1), .Break@0: @Passthrough.%tuple.type.loc9_15.2 (%tuple.type.17989b.1)} [symbolic = %.loc9_15.21 (constants.%.bef625.2)]
// CHECK:STDOUT:   %require_complete.loc9_15: <witness> = require_complete_type %E.loc8_26.1 [symbolic = %require_complete.loc9_15 (constants.%require_complete.441886.1)]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Try.facet.loc9_15.2) [symbolic = %Try.WithSelf.FromBreak.type (constants.%Try.WithSelf.FromBreak.type.7a8)]
// CHECK:STDOUT:   %.loc9_15.22: type = fn_type_with_self_type %Try.WithSelf.FromBreak.type, %Try.facet.loc9_15.2 [symbolic = %.loc9_15.22 (constants.%.678)]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.type: type = fn_type @Result.as.Try.impl.FromBreak, @Result.as.Try.impl(%T.loc8_17.1, %E.loc8_26.1) [symbolic = %Result.as.Try.impl.FromBreak.type (constants.%Result.as.Try.impl.FromBreak.type)]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak: @Passthrough.%Result.as.Try.impl.FromBreak.type (%Result.as.Try.impl.FromBreak.type) = struct_value () [symbolic = %Result.as.Try.impl.FromBreak (constants.%Result.as.Try.impl.FromBreak)]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.specific_fn: <specific function> = specific_function %Result.as.Try.impl.FromBreak, @Result.as.Try.impl.FromBreak(%T.loc8_17.1, %E.loc8_26.1) [symbolic = %Result.as.Try.impl.FromBreak.specific_fn (constants.%Result.as.Try.impl.FromBreak.specific_fn)]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness: <witness> = lookup_impl_witness %ControlFlow, @DestroyImpl [symbolic = %DestroyImpl.lookup_impl_witness (constants.%DestroyImpl.lookup_impl_witness.4da)]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness: <witness> = lookup_impl_witness %ControlFlow, @SubobjectDestroy [symbolic = %SubobjectDestroy.lookup_impl_witness (constants.%SubobjectDestroy.lookup_impl_witness.2dd)]
// CHECK:STDOUT:   %Destroy.facet.loc9_15.5: %Destroy.type = facet_value %ControlFlow, (%DestroyImpl.lookup_impl_witness, %SubobjectDestroy.lookup_impl_witness) [symbolic = %Destroy.facet.loc9_15.5 (constants.%Destroy.facet)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Result.Success.type: type = fn_type @Result.Success, @Result(%T.loc8_17.1, %E.loc8_26.1) [symbolic = %Result.Success.type (constants.%Result.Success.type)]
// CHECK:STDOUT:   %Result.Success: @Passthrough.%Result.Success.type (%Result.Success.type) = struct_value () [symbolic = %Result.Success (constants.%Result.Success)]
// CHECK:STDOUT:   %Result.Success.specific_fn.loc10_27.2: <specific function> = specific_function %Result.Success, @Result.Success(%T.loc8_17.1, %E.loc8_26.1) [symbolic = %Result.Success.specific_fn.loc10_27.2 (constants.%Result.Success.specific_fn)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%r.param: @Passthrough.%Result.loc8_53.1 (%Result)) -> out %return.param: @Passthrough.%Result.loc8_53.1 (%Result) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %r.ref: @Passthrough.%Result.loc8_53.1 (%Result) = name_ref r, %r
// CHECK:STDOUT:     %impl.elem2: @Passthrough.%.loc9_15.20 (%.f8e) = impl_witness_access constants.%Try.impl_witness, element2 [symbolic = %Result.as.Try.impl.Branch (constants.%Result.as.Try.impl.Branch)]
// CHECK:STDOUT:     %bound_method.loc9_15.1: <bound method> = bound_method %r.ref, %impl.elem2
// CHECK:STDOUT:     %specific_fn.loc9_15.1: <specific function> = specific_function %impl.elem2, @Result.as.Try.impl.Branch(constants.%T.67d, constants.%E) [symbolic = %Result.as.Try.impl.Branch.specific_fn (constants.%Result.as.Try.impl.Branch.specific_fn)]
// CHECK:STDOUT:     %bound_method.loc9_15.2: <bound method> = bound_method %r.ref, %specific_fn.loc9_15.1
// CHECK:STDOUT:     %.loc9_15.1: ref @Passthrough.%ControlFlow (%ControlFlow.0d7e6a.2) = temporary_storage
// CHECK:STDOUT:     %Result.as.Try.impl.Branch.call: init @Passthrough.%ControlFlow (%ControlFlow.0d7e6a.2) to %.loc9_15.1 = call %bound_method.loc9_15.2(%r.ref)
// CHECK:STDOUT:     %.loc9_15.2: ref @Passthrough.%ControlFlow (%ControlFlow.0d7e6a.2) = temporary %.loc9_15.1, %Result.as.Try.impl.Branch.call
// CHECK:STDOUT:     %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:     %impl.elem0.loc9_15.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:     %bound_method.loc9_15.3: <bound method> = bound_method %int_1, %impl.elem0.loc9_15.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:     %specific_fn.loc9_15.2: <specific function> = specific_function %impl.elem0.loc9_15.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:     %bound_method.loc9_15.4: <bound method> = bound_method %int_1, %specific_fn.loc9_15.2 [concrete = constants.%bound_method.47f]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u1 = call %bound_method.loc9_15.4(%int_1) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc9_15.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc9_15.4: %u1 = converted %int_1, %.loc9_15.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc9_15.5: ref %u1 = class_element_access %.loc9_15.2, element0
// CHECK:STDOUT:     %impl.elem0.loc9_15.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:     %bound_method.loc9_15.5: <bound method> = bound_method %.loc9_15.4, %impl.elem0.loc9_15.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:     %specific_fn.loc9_15.3: <specific function> = specific_function %impl.elem0.loc9_15.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:     %bound_method.loc9_15.6: <bound method> = bound_method %.loc9_15.4, %specific_fn.loc9_15.3 [concrete = constants.%bound_method.87c]
// CHECK:STDOUT:     %.loc9_15.6: %u1 = acquire_value %.loc9_15.5
// CHECK:STDOUT:     %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc9_15.6(%.loc9_15.4, %.loc9_15.6)
// CHECK:STDOUT:     %.loc9_15.7: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:     %.loc9_15.8: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc9_15.7
// CHECK:STDOUT:     if %.loc9_15.8 br !.loc9_15.1 else br !.loc9_15.2
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc9_15.1:
// CHECK:STDOUT:     %.loc9_15.9: ref @Passthrough.%.loc9_15.21 (%.bef625.2) = class_element_access %.loc9_15.2, element1
// CHECK:STDOUT:     %.loc9_15.10: ref @Passthrough.%tuple.type.loc9_15.2 (%tuple.type.17989b.1) = class_element_access %.loc9_15.9, element1
// CHECK:STDOUT:     %tuple.elem0.loc9_15.1: ref @Passthrough.%E.loc8_26.1 (%E) = tuple_access %.loc9_15.10, element0
// CHECK:STDOUT:     %.loc9_15.11: @Passthrough.%E.loc8_26.1 (%E) = acquire_value %tuple.elem0.loc9_15.1
// CHECK:STDOUT:     %Try.facet.loc9_15.1: %Try.type = facet_value constants.%Result, (constants.%Try.impl_witness) [symbolic = %Try.facet.loc9_15.2 (constants.%Try.facet)]
// CHECK:STDOUT:     %.loc9_15.12: %Try.type = converted constants.%Result, %Try.facet.loc9_15.1 [symbolic = %Try.facet.loc9_15.2 (constants.%Try.facet)]
// CHECK:STDOUT:     %impl.elem3: @Passthrough.%.loc9_15.22 (%.678) = impl_witness_access constants.%Try.impl_witness, element3 [symbolic = %Result.as.Try.impl.FromBreak (constants.%Result.as.Try.impl.FromBreak)]
// CHECK:STDOUT:     %specific_fn.loc9_15.4: <specific function> = specific_function %impl.elem3, @Result.as.Try.impl.FromBreak(constants.%T.67d, constants.%E) [symbolic = %Result.as.Try.impl.FromBreak.specific_fn (constants.%Result.as.Try.impl.FromBreak.specific_fn)]
// CHECK:STDOUT:     %.loc8_75.1: ref @Passthrough.%Result.loc8_53.1 (%Result) = splice_block %return.param {}
// CHECK:STDOUT:     %Result.as.Try.impl.FromBreak.call: init @Passthrough.%Result.loc8_53.1 (%Result) to %.loc8_75.1 = call %specific_fn.loc9_15.4(%.loc9_15.11)
// CHECK:STDOUT:     %Destroy.facet.loc9_15.1: %Destroy.type = facet_value constants.%ControlFlow.0d7e6a.2, (constants.%DestroyImpl.lookup_impl_witness.4da, constants.%SubobjectDestroy.lookup_impl_witness.2dd) [symbolic = %Destroy.facet.loc9_15.5 (constants.%Destroy.facet)]
// CHECK:STDOUT:     %.loc9_15.13: %Destroy.type = converted constants.%ControlFlow.0d7e6a.2, %Destroy.facet.loc9_15.1 [symbolic = %Destroy.facet.loc9_15.5 (constants.%Destroy.facet)]
// CHECK:STDOUT:     %Destroy.facet.loc9_15.2: %Destroy.type = facet_value constants.%ControlFlow.0d7e6a.2, (constants.%DestroyImpl.lookup_impl_witness.4da, constants.%SubobjectDestroy.lookup_impl_witness.2dd) [symbolic = %Destroy.facet.loc9_15.5 (constants.%Destroy.facet)]
// CHECK:STDOUT:     %.loc9_15.14: %Destroy.type = converted constants.%ControlFlow.0d7e6a.2, %Destroy.facet.loc9_15.2 [symbolic = %Destroy.facet.loc9_15.5 (constants.%Destroy.facet)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc9_15.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc9_15.2)
// CHECK:STDOUT:     return %Result.as.Try.impl.FromBreak.call to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc9_15.2:
// CHECK:STDOUT:     %.loc9_15.15: ref @Passthrough.%.loc9_15.21 (%.bef625.2) = class_element_access %.loc9_15.2, element1
// CHECK:STDOUT:     %.loc9_15.16: ref @Passthrough.%tuple.type.loc9_15.1 (%tuple.type.026b76.1) = class_element_access %.loc9_15.15, element0
// CHECK:STDOUT:     %tuple.elem0.loc9_15.2: ref @Passthrough.%T.loc8_17.1 (%T.67d) = tuple_access %.loc9_15.16, element0
// CHECK:STDOUT:     %.loc9_15.17: @Passthrough.%T.loc8_17.1 (%T.67d) = acquire_value %tuple.elem0.loc9_15.2
// CHECK:STDOUT:     %T.ref.loc9: type = name_ref T, %T.loc8_17.2 [symbolic = %T.loc8_17.1 (constants.%T.67d)]
// CHECK:STDOUT:     %v: @Passthrough.%T.loc8_17.1 (%T.67d) = wrapper_binding v, %.loc9_15.17
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %v.patt.loc9_8.1: @Passthrough.%pattern_type.loc9 (%pattern_type.51d1c4.1) = value_binding_pattern v [symbolic = %v.patt.loc9_8.2 (constants.%v.patt)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %Core.ref.loc10: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Result.ref.loc10: %Result.type = name_ref Result, imports.%Core.Result [concrete = constants.%Result.generic]
// CHECK:STDOUT:     %T.ref.loc10: type = name_ref T, %T.loc8_17.2 [symbolic = %T.loc8_17.1 (constants.%T.67d)]
// CHECK:STDOUT:     %E.ref.loc10: type = name_ref E, %E.loc8_26.2 [symbolic = %E.loc8_26.1 (constants.%E)]
// CHECK:STDOUT:     %Result.loc10: type = class_type @Result, @Result(constants.%T.67d, constants.%E) [symbolic = %Result.loc8_53.1 (constants.%Result)]
// CHECK:STDOUT:     %.loc10: @Passthrough.%Result.Success.type (%Result.Success.type) = specific_constant imports.%Core.import_ref.5a4, @Result(constants.%T.67d, constants.%E) [symbolic = %Result.Success (constants.%Result.Success)]
// CHECK:STDOUT:     %Success.ref: @Passthrough.%Result.Success.type (%Result.Success.type) = name_ref Success, %.loc10 [symbolic = %Result.Success (constants.%Result.Success)]
// CHECK:STDOUT:     %v.ref: @Passthrough.%T.loc8_17.1 (%T.67d) = name_ref v, %v
// CHECK:STDOUT:     %Result.Success.specific_fn.loc10_27.1: <specific function> = specific_function %Success.ref, @Result.Success(constants.%T.67d, constants.%E) [symbolic = %Result.Success.specific_fn.loc10_27.2 (constants.%Result.Success.specific_fn)]
// CHECK:STDOUT:     %.loc8_75.2: ref @Passthrough.%Result.loc8_53.1 (%Result) = splice_block %return.param {}
// CHECK:STDOUT:     %Result.Success.call: init @Passthrough.%Result.loc8_53.1 (%Result) to %.loc8_75.2 = call %Result.Success.specific_fn.loc10_27.1(%v.ref)
// CHECK:STDOUT:     %Destroy.facet.loc9_15.3: %Destroy.type = facet_value constants.%ControlFlow.0d7e6a.2, (constants.%DestroyImpl.lookup_impl_witness.4da, constants.%SubobjectDestroy.lookup_impl_witness.2dd) [symbolic = %Destroy.facet.loc9_15.5 (constants.%Destroy.facet)]
// CHECK:STDOUT:     %.loc9_15.18: %Destroy.type = converted constants.%ControlFlow.0d7e6a.2, %Destroy.facet.loc9_15.3 [symbolic = %Destroy.facet.loc9_15.5 (constants.%Destroy.facet)]
// CHECK:STDOUT:     %Destroy.facet.loc9_15.4: %Destroy.type = facet_value constants.%ControlFlow.0d7e6a.2, (constants.%DestroyImpl.lookup_impl_witness.4da, constants.%SubobjectDestroy.lookup_impl_witness.2dd) [symbolic = %Destroy.facet.loc9_15.5 (constants.%Destroy.facet)]
// CHECK:STDOUT:     %.loc9_15.19: %Destroy.type = converted constants.%ControlFlow.0d7e6a.2, %Destroy.facet.loc9_15.4 [symbolic = %Destroy.facet.loc9_15.5 (constants.%Destroy.facet)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc9_15.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc9_15.2)
// CHECK:STDOUT:     return %Result.Success.call to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Passthrough(constants.%T.67d, constants.%E) {
// CHECK:STDOUT:   %T.patt.loc8_17.2 => constants.%T.patt.3a0592.1
// CHECK:STDOUT:   %T.loc8_17.1 => constants.%T.67d
// CHECK:STDOUT:   %E.patt.loc8_26.2 => constants.%E.patt
// CHECK:STDOUT:   %E.loc8_26.1 => constants.%E
// CHECK:STDOUT:   %Result.loc8_53.1 => constants.%Result
// CHECK:STDOUT:   %pattern_type.loc8 => constants.%pattern_type.a94
// CHECK:STDOUT:   %r.param_patt.loc8_35.2 => constants.%r.param_patt
// CHECK:STDOUT:   %r.patt.loc8_35.2 => constants.%r.patt
// CHECK:STDOUT:   %.loc8_75.3 => constants.%.ed2
// CHECK:STDOUT:   %return.param_patt.loc8_75.2 => constants.%return.param_patt.688
// CHECK:STDOUT:   %return.patt.loc8_56.2 => constants.%return.patt.1d4
// CHECK:STDOUT: }
// CHECK:STDOUT:
