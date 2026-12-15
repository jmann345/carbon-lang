// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/operators/question.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/operators/question.carbon

// Postfix `?` over user-defined generic choices (fork/b1/plan.md §3 B1b):
// the `Core.Try` desugar — Branch call, `Core.ControlFlow` discriminant
// dispatch, break-path `FromBreak` + early return, continue-path value.
// Impl bodies use the match-reconstruct style throughout (plan §2.6;
// reason re-derived 2026-08-18 per W-075's synthesized choice `Core.Copy`
// witness): `Branch` destructures `self` and rebuilds the carrier
// alternative because it returns the `ControlFlow` carrier, not `Self` —
// the historical no-`Core.Copy` bound is discharged, and the flipped
// tripwire pin is the return_choice_binding subfile below.

// --- propagate.carbon
library "[[@TEST_NAME]]";

choice MyResult(T: type, E: type) {
  Success(v: T),
  Failure(e: E)
}

// Returns a value of any type by never returning — the unreachable
// trailing-return helper for generic match-reconstruct bodies
// (fork/b1/plan.md §2.6, dated correction). The explicit generic type
// param + self-recursion is the arbiter-verified
// function/generic/deduce.carbon `ExplicitGenericParam` shape.
fn Diverge(generic T2: type) -> T2 { return Diverge(T2); }

impl forall [T: type, E: type] MyResult(T, E) as Core.Try
    where .ContinueType = T and .BreakType = E {
  fn Branch(self) -> Core.ControlFlow(T, E) {
    match (self) {
      case .Success(v: T) => { return Core.ControlFlow(T, E).Continue(v); }
      case .Failure(e: E) => { return Core.ControlFlow(T, E).Break(e); }
    }
    // Unreachable-terminator idiom (fork/b1/plan.md §2.6, W-073 dated
    // amendment): reachability doesn't consult match exhaustiveness; no
    // generic `ControlFlow(T, E)` value is conjurable, and through this
    // NON-final impl the interface-recursive call does not type-collapse
    // (upstream specialization soundness keeps its projections unreduced;
    // under `final` it does — question_final.carbon), so use the helper.
    return Diverge(Core.ControlFlow(T, E));
  }
  fn FromBreak(e: E) -> Self { return MyResult(T, E).Failure(e); }
}

fn Open(n: i32) -> MyResult(i32, i32) {
  if (n > 0) { return MyResult(i32, i32).Success(n); }
  return MyResult(i32, i32).Failure(n);
}

fn Callee(a: i32, b: i32) -> i32 { return a + b; }

//@dump-sem-ir-begin
// `?` in a `var` initializer: the region-position policy's over-fire
// falsifier (fork/b1/plan.md §2.4) — initializers run at region depth 1
// and must compile.
fn Basic(n: i32) -> MyResult(i32, i32) {
  var f: i32 = Open(n)?;
  return MyResult(i32, i32).Success(f + 1);
}

// `?` in statement position: the continue value is discarded.
fn Statement(n: i32) -> MyResult(i32, i32) {
  Open(n)?;
  return MyResult(i32, i32).Success(n);
}

// A `?` chain in one statement: the inner `?` is mid-expression — an
// argument of the pending outer call — when its break path returns
// (plan §2.8, risk R-2).
fn Chain(n: i32) -> MyResult(i32, i32) {
  var t: i32 = Open(Open(n)?)?;
  return MyResult(i32, i32).Success(t);
}

// `?` in argument position of an ordinary call (risk R-2's
// partially-built-expression falsifier).
fn Argument(n: i32) -> MyResult(i32, i32) {
  var v: i32 = Callee(n, Open(n)?);
  return MyResult(i32, i32).Success(v);
}

// `?` inside a `match` arm body: `GetCurrentFunctionForReturn` is
// scope-stack-based, so `?` targets the enclosing FUNCTION (D4), and the
// break path's discharge is the return's whole-function discharge, not the
// arm's (risk R-2).
fn InArm(r: MyResult(i32, i32)) -> MyResult(i32, i32) {
  match (r) {
    case .Success(v: i32) => {
      var w: i32 = Open(v)?;
      return MyResult(i32, i32).Success(w);
    }
    case .Failure(e: i32) => { return MyResult(i32, i32).Failure(e); }
  }
  // Unreachable trailing return (reachability doesn't consult match
  // exhaustiveness — fork/b1/plan.md §2.6): a dead constructible value.
  return MyResult(i32, i32).Failure(0);
}

// `?` inside both arms of an `if` expression: branched CFG at region
// depth 1 must compile (risk R-2). Each arm owns the desugar's two
// temporaries (the operand and the carrier) and destroys them at the end of
// the arm — in the continue block, before the branch to `if.expr.result` —
// because neither the other arm's blocks nor the convergence block is
// dominated by their creation (upstream's SSA verifier, PR 7771).
fn InIfExpr(n: i32, c: bool) -> MyResult(i32, i32) {
  var v: i32 = if c then Open(n)? else Open(n + 1)?;
  return MyResult(i32, i32).Success(v);
}

// `?` in the right-hand operand of a short-circuit operator: that operand is
// evaluated only when the left-hand one doesn't decide the result, so the
// desugar's two temporaries are destroyed at the end of the `and.rhs` block,
// before the branch to `and.result` — the same rule as the `if` expression
// arms above.
fn InShortCircuit(n: i32, c: bool) -> MyResult(i32, i32) {
  var v: bool = c and Open(n)? > 0;
  return MyResult(i32, i32).Success(if v then 1 else 0);
}
//@dump-sem-ir-end

// --- two_specifics.carbon
library "[[@TEST_NAME]]";

choice MyResult(T: type, E: type) {
  Success(v: T),
  Failure(e: E)
}

// Returns a value of any type by never returning — the unreachable
// trailing-return helper for generic match-reconstruct bodies
// (fork/b1/plan.md §2.6, dated correction). The explicit generic type
// param + self-recursion is the arbiter-verified
// function/generic/deduce.carbon `ExplicitGenericParam` shape.
fn Diverge(generic T2: type) -> T2 { return Diverge(T2); }

impl forall [T: type, E: type] MyResult(T, E) as Core.Try
    where .ContinueType = T and .BreakType = E {
  fn Branch(self) -> Core.ControlFlow(T, E) {
    match (self) {
      case .Success(v: T) => { return Core.ControlFlow(T, E).Continue(v); }
      case .Failure(e: E) => { return Core.ControlFlow(T, E).Break(e); }
    }
    // Unreachable-terminator idiom (fork/b1/plan.md §2.6, W-073 dated
    // amendment): reachability doesn't consult match exhaustiveness; no
    // generic `ControlFlow(T, E)` value is conjurable, and through this
    // NON-final impl the interface-recursive call does not type-collapse
    // (upstream specialization soundness keeps its projections unreduced;
    // under `final` it does — question_final.carbon), so use the helper.
    return Diverge(Core.ControlFlow(T, E));
  }
  fn FromBreak(e: E) -> Self { return MyResult(T, E).Failure(e); }
}

//@dump-sem-ir-begin
// Two specifics in one function (risk R-3's falsifier): the two Branch
// calls must resolve to DISTINCT `Core.ControlFlow` specifics —
// `ControlFlow(i32, i32)` and `ControlFlow(i64, i32)` — with the correct
// payload types; a shared or stale specific is the falsification.
fn Both(a: MyResult(i32, i32), b: MyResult(i64, i32)) -> MyResult(i64, i32) {
  var x: i32 = a?;
  var y: i64 = b?;
  return MyResult(i64, i32).Success(y + (x as i64));
}
//@dump-sem-ir-end

// --- repeat.carbon
library "[[@TEST_NAME]]";

// `x??`: repetition — the first `?`'s continue value itself implements
// `Core.Try`. Class-based impls (adapters over i32) keep the carrier
// payloads SF-6-scalar.
class Inner {
  adapt i32;
}

class Outer {
  adapt i32;
}

// Adapters do not inherit `Core.Copy` from their adapted type
// (class/adapter/adapt_copy.carbon), and `FromBreak`/`Twice` below return
// adapter VALUES into the return slot — a `Core.Copy` use.
impl Inner as Core.Copy {
  fn Op(self) -> Self = "primitive_copy";
}

impl Outer as Core.Copy {
  fn Op(self) -> Self = "primitive_copy";
}

impl Inner as Core.Try where .ContinueType = i32 and .BreakType = i32 {
  fn Branch(self) -> Core.ControlFlow(i32, i32) {
    if ((self as i32) < 0) {
      return Core.ControlFlow(i32, i32).Break(self as i32);
    }
    return Core.ControlFlow(i32, i32).Continue(self as i32);
  }
  fn FromBreak(b: i32) -> Self { return b as Inner; }
}

impl Outer as Core.Try where .ContinueType = Inner and .BreakType = i32 {
  fn Branch(self) -> Core.ControlFlow(Inner, i32) {
    if ((self as i32) < 0) {
      return Core.ControlFlow(Inner, i32).Break(self as i32);
    }
    return Core.ControlFlow(Inner, i32).Continue((self as i32) as Inner);
  }
  fn FromBreak(b: i32) -> Self { return b as Outer; }
}

//@dump-sem-ir-begin
fn Twice(x: Outer) -> Outer {
  var v: i32 = x??;
  return v as Outer;
}
//@dump-sem-ir-end

// --- generic.carbon
library "[[@TEST_NAME]]";

// The W-071 discharge test (fork/b2/plan.md §2.2-2.3), restored POSITIVE
// from the B1b fail_todo_generic TODO pin: `?` on a SYMBOLIC operand type is
// ungated. The symbolic `Core.ControlFlow` carrier specific's standard
// cleanup discharge resolves through `CanDestroyClass`'s choice clause
// (custom_witness.cpp) — destroyable-deferred `NonTrivial` on the strength
// of SF-6's per-specific payload guarantee, with each concrete
// monomorphization re-deriving its own witness.

choice MyResult(T: type, E: type) {
  Success(v: T),
  Failure(e: E)
}

// Returns a value of any type by never returning — the unreachable
// trailing-return helper for generic match-reconstruct bodies
// (fork/b1/plan.md §2.6, dated correction). The explicit generic type
// param + self-recursion is the arbiter-verified
// function/generic/deduce.carbon `ExplicitGenericParam` shape.
fn Diverge(generic T2: type) -> T2 { return Diverge(T2); }

impl forall [T: type, E: type] MyResult(T, E) as Core.Try
    where .ContinueType = T and .BreakType = E {
  fn Branch(self) -> Core.ControlFlow(T, E) {
    match (self) {
      case .Success(v: T) => { return Core.ControlFlow(T, E).Continue(v); }
      case .Failure(e: E) => { return Core.ControlFlow(T, E).Break(e); }
    }
    // Unreachable-terminator idiom (fork/b1/plan.md §2.6, W-073 dated
    // amendment): reachability doesn't consult match exhaustiveness; no
    // generic `ControlFlow(T, E)` value is conjurable, and through this
    // NON-final impl the interface-recursive call does not type-collapse
    // (upstream specialization soundness keeps its projections unreduced;
    // under `final` it does — question_final.carbon), so use the helper.
    return Diverge(Core.ControlFlow(T, E));
  }
  fn FromBreak(e: E) -> Self { return MyResult(T, E).Failure(e); }
}

// Maker for the scrutinee-temporary probe below; explicit `generic` params
// because `E2` is not deducible from the value arguments. Defined, not
// declaration-only: a GENERIC function must be defined to be callable
// (MissingGenericFunctionDefinition), unlike the non-generic
// declaration-only precedent.
fn MakeMR(generic T2: type, generic E2: type, x: T2) -> MyResult(T2, E2) {
  return MyResult(T2, E2).Success(x);
}

// Payload-binding sink (the match/choice_generic_payload_pattern.carbon
// `Discard` shape): consumes a symbolic-typed payload binding by value.
fn Discard[U: type](_: U) {}

//@dump-sem-ir-begin
// The recorded W-071 discharge body: a facet-bound operand `r: R`. The
// carrier is `Core.ControlFlow(R.ContinueType, i32)` — a symbolic specific
// whose payload projections carry no `Destroy` bound.
fn PropagateOnly[R: Core.Try where .BreakType = i32](r: R) -> R {
  let unused c: R.ContinueType = r?;
  return R.FromBreak(0);
}

// The second symbolic shape: the operand is itself a symbolic CHOICE
// specific (`mr: MyResult(T, E)`), not a facet binding — both the operand's
// own future discharges and the carrier's go through the choice clause.
fn PropagateChoice[T: type, E: type](mr: MyResult(T, E), e: E)
    -> MyResult(T, E) {
  // Deliberate NEGATIVE pin (W-072 dissolution — fork/w072/plan.md §3,
  // P-4): through this NON-final impl the continue value types as the
  // unreduced projection `MyResult(T, E).(Core.Try.ContinueType)`, so it
  // is consumed through the DEDUCED sink rather than a `T`-annotated
  // binding. That refusal is upstream-DESIGNED specialization soundness
  // (docs/design/generics/details.md, "`final` impl declarations"; the
  // fail_nonfinal pin in upstream's
  // impl/lookup/specialization_with_symbolic_rewrite.carbon), not a
  // compiler gap — a non-final parameterized impl may be specialized at
  // monomorphization, so its `where` rewrites cannot be assumed. The
  // sanctioned spelling for `T`-typed threading is the ratified doc's own
  // `final impl` (docs/design/error_handling.md's `Try` sketches):
  // question_final.carbon. Reduction firing HERE would mean
  // specialization soundness is broken (plan risk R-2: halt).
  Discard(mr?);
  return MyResult(T, E).Failure(e);
}

// The §2.2 widening is language-wide, pinned deliberately rather than
// incidentally: a plain `var` of a symbolic choice specific in a generic
// body compiles — its destroy is the same deferred-`NonTrivial` answer the
// `?` carrier gets.
fn WidenedVar[T: type, E: type](t: T, unused e: E) {
  var unused mr: MyResult(T, E) = MyResult(T, E).Success(t);
}

// ...and so does a `match` scrutinee TEMPORARY of a symbolic choice
// specific (the same discharge, registered by the scrutinee
// materialization; the arm shapes are the proven
// match/choice_generic_payload_pattern.carbon symbolic destructuring).
// `MyResult(T, i32)` is also the MIXED-specific edge pinned by §2.2: one
// symbolic argument makes the whole specific's constant symbolic, so the
// clause fires and the concrete monomorphization re-derives per specific.
fn WidenedScrutinee[T: type](t: T) -> i32 {
  match (MakeMR(T, i32, t)) {
    case .Success(v: T) => {
      Discard(v);
      return 1;
    }
    case .Failure(e: i32) => { return e; }
  }
  // Unreachable trailing return (reachability doesn't consult match
  // exhaustiveness — fork/b1/plan.md §2.6).
  return -1;
}
//@dump-sem-ir-end

// --- convert.carbon
library "[[@TEST_NAME]]";

choice MyResult(T: type, E: type) {
  Success(v: T),
  Failure(e: E)
}

// Returns a value of any type by never returning — the unreachable
// trailing-return helper for generic match-reconstruct bodies
// (fork/b1/plan.md §2.6, dated correction). The explicit generic type
// param + self-recursion is the arbiter-verified
// function/generic/deduce.carbon `ExplicitGenericParam` shape.
fn Diverge(generic T2: type) -> T2 { return Diverge(T2); }

impl forall [T: type, E: type] MyResult(T, E) as Core.Try
    where .ContinueType = T and .BreakType = E {
  fn Branch(self) -> Core.ControlFlow(T, E) {
    match (self) {
      case .Success(v: T) => { return Core.ControlFlow(T, E).Continue(v); }
      case .Failure(e: E) => { return Core.ControlFlow(T, E).Break(e); }
    }
    // Unreachable-terminator idiom (fork/b1/plan.md §2.6, W-073 dated
    // amendment): reachability doesn't consult match exhaustiveness; no
    // generic `ControlFlow(T, E)` value is conjurable, and through this
    // NON-final impl the interface-recursive call does not type-collapse
    // (upstream specialization soundness keeps its projections unreduced;
    // under `final` it does — question_final.carbon), so use the helper.
    return Diverge(Core.ControlFlow(T, E));
  }
  fn FromBreak(e: E) -> Self { return MyResult(T, E).Failure(e); }
}

// D3/F-006c: the break payload's conversion to the RETURN type's break type
// is the ordinary `ImplicitAs` argument conversion in the `FromBreak` call —
// no `?`-specific conversion machinery exists. `ErrA` and `ErrB` are
// adapters over `i32` (SF-6-admissible payloads) with a user `ImplicitAs`.
class ErrA {
  adapt i32;
}

class ErrB {
  adapt i32;
}

// `Convert` returns an `ErrB` VALUE into its return slot, which is a
// `Core.Copy` use; adapters do not inherit `Copy` from the adapted type.
impl ErrB as Core.Copy {
  fn Op(self) -> Self = "primitive_copy";
}

impl ErrA as Core.ImplicitAs(ErrB) {
  fn Convert(self) -> ErrB { return (self as i32) as ErrB; }
}

fn Inner(n: i32) -> MyResult(i32, ErrA) {
  if (n > 0) { return MyResult(i32, ErrA).Success(n); }
  return MyResult(i32, ErrA).Failure(n as ErrA);
}

//@dump-sem-ir-begin
fn Outer(n: i32) -> MyResult(i32, ErrB) {
  var v: i32 = Inner(n)?;
  return MyResult(i32, ErrB).Success(v);
}
//@dump-sem-ir-end

// --- return_choice_binding.carbon
library "[[@TEST_NAME]]";

choice MyResult(T: type, E: type) {
  Success(v: T),
  Failure(e: E)
}

// The §2.6 tripwire, FIRED as designed (W-075, fork/w075/plan.md P-2): this
// subfile lived in fail_question.carbon pinning that returning a
// choice-typed BINDING value-copies the choice and choices had no
// `Core.Copy`. With the W-075 synthesized choice copy witness the
// pass-through shape compiles, and §2.6 is re-derived: the match-reconstruct
// `Branch` bodies STAY — against the `ControlFlow` carrier a `return self;`
// body is a type mismatch regardless of copyability — but the copy bound
// they also relied on is discharged (docs/design/error_handling.md carries
// the dated amendment; rewriting the prelude `Try` sketches is not W75a
// scope).
//@dump-sem-ir-begin
fn Passthrough(r: MyResult(i32, i32)) -> MyResult(i32, i32) {
  return r;
}
//@dump-sem-ir-end

// CHECK:STDOUT: --- propagate.carbon = $propagate
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %E: type = symbolic_binding E, 1 [symbolic]
// CHECK:STDOUT:   %MyResult.type: type = parameterized_class_name_type @MyResult [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %MyResult.generic: %MyResult.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %MyResult.Success.type.375: type = fn_type @MyResult.Success, @MyResult(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %MyResult.Success.d8d: %MyResult.Success.type.375 = struct_value () [symbolic]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.2a3: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.60e: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.51b: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.79a, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d15: %ImplicitAs.type.2a3 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.51b) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.cbf: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.d15) [concrete]
// CHECK:STDOUT:   %.c58: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.cbf, %ImplicitAs.facet.d15 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.470: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.837: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.470 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.470, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.ff6: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3 [concrete]
// CHECK:STDOUT:   %int_0.97a: %u1 = int_value 0 [concrete]
// CHECK:STDOUT:   %MyResult.Failure.type.fc4: type = fn_type @MyResult.Failure, @MyResult(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %MyResult.Failure.fda: %MyResult.Failure.type.fc4 = struct_value () [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.470 [concrete]
// CHECK:STDOUT:   %bound_method.47f: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3 [concrete]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %Try.type: type = facet_type <@Try> [concrete]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %EqWith.type.ef7: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.11d: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.4ed(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.08c: %UInt.as.EqWith.impl.Equal.type.11d = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.d4bbe0.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.975: <witness> = impl_witness imports.%EqWith.impl_witness_table.2b8, @UInt.as.EqWith.impl.4ed(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.3a7: %EqWith.type.ef7 = facet_value %u1, (%EqWith.impl_witness.975) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.1b0: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.3a7) [concrete]
// CHECK:STDOUT:   %.cc4: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.1b0, %EqWith.facet.3a7 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.824: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.4ed(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.d82: %UInt.as.EqWith.impl.Equal.type.824 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.916: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.d82 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.3ce: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.d82, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.cee: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.specific_fn.3ce [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.b10: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.d82 [concrete]
// CHECK:STDOUT:   %bound_method.87c: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.3ce [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %n.param_patt: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %n.patt: %pattern_type.d94 = wrapper_binding_pattern n, %n.param_patt [concrete]
// CHECK:STDOUT:   %MyResult.0b0: type = class_type @MyResult, @MyResult(%i32, %i32) [concrete]
// CHECK:STDOUT:   %.109: Core.Form = init_form %MyResult.0b0 [concrete]
// CHECK:STDOUT:   %pattern_type.d55: type = pattern_type %MyResult.0b0 [concrete]
// CHECK:STDOUT:   %return.param_patt.942: %pattern_type.d55 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.ece: %pattern_type.d55 = return_slot_pattern %return.param_patt.942, %MyResult.0b0 [concrete]
// CHECK:STDOUT:   %Open.type: type = fn_type @Open [concrete]
// CHECK:STDOUT:   %Open: %Open.type = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %.145: type = custom_layout_type {size=4, align=4, .Success@0: %tuple.type.294, .Failure@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.6bc: type = struct_type {.discriminant: %u1, .payload: %.145} [concrete]
// CHECK:STDOUT:   %MyResult.Success.type.f75: type = fn_type @MyResult.Success, @MyResult(%i32, %i32) [concrete]
// CHECK:STDOUT:   %MyResult.Success.aac: %MyResult.Success.type.f75 = struct_value () [concrete]
// CHECK:STDOUT:   %MyResult.Failure.type.c63: type = fn_type @MyResult.Failure, @MyResult(%i32, %i32) [concrete]
// CHECK:STDOUT:   %MyResult.Failure.875: %MyResult.Failure.type.c63 = struct_value () [concrete]
// CHECK:STDOUT:   %OrderedWith.type.024: type = facet_type <@OrderedWith, @OrderedWith(Core.IntLiteral)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.81c7d0.1: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.d4bbe0.1)> [symbolic]
// CHECK:STDOUT:   %T.f16: %ImplicitAs.type.81c7d0.1 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.type.d91cf1.1: type = fn_type @Int.as.OrderedWith.impl.Greater.2, @Int.as.OrderedWith.impl.7f4(%N, %T.f16) [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.21aab6.1: %Int.as.OrderedWith.impl.Greater.type.d91cf1.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.type.d91cf1.2: type = fn_type @Int.as.OrderedWith.impl.Greater.3, @Int.as.OrderedWith.impl.7f4(%N, %T.f16) [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.21aab6.2: %Int.as.OrderedWith.impl.Greater.type.d91cf1.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.6b0: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.d73: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.fc6: %ImplicitAs.type.6b0 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.d73) [concrete]
// CHECK:STDOUT:   %OrderedWith.impl_witness.7d3: <witness> = impl_witness imports.%OrderedWith.impl_witness_table.c6a, @Int.as.OrderedWith.impl.7f4(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %OrderedWith.facet.0ce: %OrderedWith.type.024 = facet_value %i32, (%OrderedWith.impl_witness.7d3) [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Greater.type.438: type = fn_type @OrderedWith.WithSelf.Greater, @OrderedWith.WithSelf(Core.IntLiteral, %OrderedWith.facet.0ce) [concrete]
// CHECK:STDOUT:   %.006: type = fn_type_with_self_type %OrderedWith.WithSelf.Greater.type.438, %OrderedWith.facet.0ce [concrete]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.type.024fc9.1: type = fn_type @Int.as.OrderedWith.impl.Greater.3, @Int.as.OrderedWith.impl.7f4(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.38afb1.1: %Int.as.OrderedWith.impl.Greater.type.024fc9.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.type.024fc9.2: type = fn_type @Int.as.OrderedWith.impl.Greater.2, @Int.as.OrderedWith.impl.7f4(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.38afb1.2: %Int.as.OrderedWith.impl.Greater.type.024fc9.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.specific_fn.7d45e7.1: <specific function> = specific_function %Int.as.OrderedWith.impl.Greater.38afb1.2, @Int.as.OrderedWith.impl.Greater.2(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.specific_fn.7d45e7.2: <specific function> = specific_function %Int.as.OrderedWith.impl.Greater.38afb1.1, @Int.as.OrderedWith.impl.Greater.3(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.58f: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %.33a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.58f, %ImplicitAs.facet.fc6 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.762: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.036: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8 [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT:   %MyResult.Success.specific_fn: <specific function> = specific_function %MyResult.Success.aac, @MyResult.Success(%i32, %i32) [concrete]
// CHECK:STDOUT:   %MyResult.Failure.specific_fn.e7d: <specific function> = specific_function %MyResult.Failure.875, @MyResult.Failure(%i32, %i32) [concrete]
// CHECK:STDOUT:   %Callee.type: type = fn_type @Callee [concrete]
// CHECK:STDOUT:   %Callee: %Callee.type = struct_value () [concrete]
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
// CHECK:STDOUT:   %Try.impl_witness.a62: <witness> = impl_witness @MyResult.as.Try.impl.%Try.impl_witness_table, @MyResult.as.Try.impl(%i32, %i32) [concrete]
// CHECK:STDOUT:   %Try.facet.d13: %Try.type = facet_value %MyResult.0b0, (%Try.impl_witness.a62) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.bda: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet.d13) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type.708: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Try.facet.d13) [concrete]
// CHECK:STDOUT:   %.6f2: type = fn_type_with_self_type %Try.WithSelf.Branch.type.bda, %Try.facet.d13 [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.type.9a3: type = fn_type @MyResult.as.Try.impl.Branch, @MyResult.as.Try.impl(%i32, %i32) [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.aa7: %MyResult.as.Try.impl.Branch.type.9a3 = struct_value () [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.type.134: type = fn_type @MyResult.as.Try.impl.FromBreak, @MyResult.as.Try.impl(%i32, %i32) [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.50d: %MyResult.as.Try.impl.FromBreak.type.134 = struct_value () [concrete]
// CHECK:STDOUT:   %ControlFlow.dfc: type = class_type @ControlFlow, @ControlFlow(%i32, %i32) [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.specific_fn: <specific function> = specific_function %MyResult.as.Try.impl.Branch.aa7, @MyResult.as.Try.impl.Branch(%i32, %i32) [concrete]
// CHECK:STDOUT:   %.fbf: type = custom_layout_type {size=4, align=4, .Continue@0: %tuple.type.294, .Break@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.e33: type = struct_type {.discriminant: %u1, .payload: %.fbf} [concrete]
// CHECK:STDOUT:   %.d6a: type = fn_type_with_self_type %Try.WithSelf.FromBreak.type.708, %Try.facet.d13 [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.specific_fn: <specific function> = specific_function %MyResult.as.Try.impl.FromBreak.50d, @MyResult.as.Try.impl.FromBreak(%i32, %i32) [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc45_23.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc45_23.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %pattern_type.6e0: type = pattern_type %tuple.type.294 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c2b: %Destroy.type = facet_value %i32, (%DestroyImpl.impl_witness.077, %custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc45_23.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.4: %SubobjectDestroy.WithSelf.Op.type.6870fd.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.329: %SubobjectDestroy.type = facet_value %.fbf, (%custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d40: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.329) [concrete]
// CHECK:STDOUT:   %Destroy.facet.eb0: %Destroy.type = facet_value %.fbf, (%DestroyImpl.impl_witness.d40, %custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.b66: %SubobjectDestroy.type = facet_value %u1, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.1e5: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.b66) [concrete]
// CHECK:STDOUT:   %Destroy.facet.e08: %Destroy.type = facet_value %u1, (%DestroyImpl.impl_witness.1e5, %custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.6: type = fn_type @SubobjectDestroy.WithSelf.Op.loc45_23.6 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.6: %SubobjectDestroy.WithSelf.Op.type.6870fd.6 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.6: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.6), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.929: %SubobjectDestroy.type = facet_value %ControlFlow.dfc, (%custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.f67: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.929) [concrete]
// CHECK:STDOUT:   %Destroy.facet.7c5: %Destroy.type = facet_value %ControlFlow.dfc, (%DestroyImpl.impl_witness.f67, %custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.7: type = fn_type @SubobjectDestroy.WithSelf.Op.loc45_22.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.7: %SubobjectDestroy.WithSelf.Op.type.6870fd.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.7: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.7), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.7c6: %SubobjectDestroy.type = facet_value %.145, (%custom_witness.b80ef6.7) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.39f: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.7c6) [concrete]
// CHECK:STDOUT:   %Destroy.facet.937: %Destroy.type = facet_value %.145, (%DestroyImpl.impl_witness.39f, %custom_witness.b80ef6.7) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.9: type = fn_type @SubobjectDestroy.WithSelf.Op.loc45_22.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.9: %SubobjectDestroy.WithSelf.Op.type.6870fd.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.be8: %SubobjectDestroy.type = facet_value %MyResult.0b0, (%custom_witness.b80ef6.9) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.49d: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.be8) [concrete]
// CHECK:STDOUT:   %Destroy.facet.069: %Destroy.type = facet_value %MyResult.0b0, (%DestroyImpl.impl_witness.49d, %custom_witness.b80ef6.9) [concrete]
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
// CHECK:STDOUT:   %v.var_patt.afe: %pattern_type.d94 = var_pattern %v.patt.1f6 [concrete]
// CHECK:STDOUT:   %r.param_patt: %pattern_type.d55 = value_param_pattern [concrete]
// CHECK:STDOUT:   %r.patt: %pattern_type.d55 = wrapper_binding_pattern r, %r.param_patt [concrete]
// CHECK:STDOUT:   %InArm.type: type = fn_type @InArm [concrete]
// CHECK:STDOUT:   %InArm: %InArm.type = struct_value () [concrete]
// CHECK:STDOUT:   %v.patt.20f: %pattern_type.d94 = value_binding_pattern v [concrete]
// CHECK:STDOUT:   %.d4d: %pattern_type.6e0 = tuple_pattern (%v.patt.20f) [concrete]
// CHECK:STDOUT:   %w.patt: %pattern_type.d94 = ref_binding_pattern w [concrete]
// CHECK:STDOUT:   %w.var_patt: %pattern_type.d94 = var_pattern %w.patt [concrete]
// CHECK:STDOUT:   %e.patt.aa8: %pattern_type.d94 = value_binding_pattern e [concrete]
// CHECK:STDOUT:   %.12f: %pattern_type.6e0 = tuple_pattern (%e.patt.aa8) [concrete]
// CHECK:STDOUT:   %c.param_patt: %pattern_type.831 = value_param_pattern [concrete]
// CHECK:STDOUT:   %c.patt: %pattern_type.831 = wrapper_binding_pattern c, %c.param_patt [concrete]
// CHECK:STDOUT:   %InIfExpr.type: type = fn_type @InIfExpr [concrete]
// CHECK:STDOUT:   %InIfExpr: %InIfExpr.type = struct_value () [concrete]
// CHECK:STDOUT:   %InShortCircuit.type: type = fn_type @InShortCircuit [concrete]
// CHECK:STDOUT:   %InShortCircuit: %InShortCircuit.type = struct_value () [concrete]
// CHECK:STDOUT:   %v.patt.73c: %pattern_type.831 = ref_binding_pattern v [concrete]
// CHECK:STDOUT:   %v.var_patt.e6b: %pattern_type.831 = var_pattern %v.patt.73c [concrete]
// CHECK:STDOUT:   %false: bool = bool_literal false [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.10: type = fn_type @SubobjectDestroy.WithSelf.Op.loc104 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.10: %SubobjectDestroy.WithSelf.Op.type.6870fd.10 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.10: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.10), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.a87: %SubobjectDestroy.type = facet_value bool, (%custom_witness.b80ef6.10) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.778: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.a87) [concrete]
// CHECK:STDOUT:   %Destroy.facet.e68: %Destroy.type = facet_value bool, (%DestroyImpl.impl_witness.778, %custom_witness.b80ef6.10) [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.5e1: <witness> = impl_witness imports.%Copy.impl_witness_table.bda [concrete]
// CHECK:STDOUT:   %Copy.facet.7af: %Copy.type = facet_value bool, (%Copy.impl_witness.5e1) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.c98: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.7af) [concrete]
// CHECK:STDOUT:   %.68a: type = fn_type_with_self_type %Copy.WithSelf.Op.type.c98, %Copy.facet.7af [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.type: type = fn_type @bool.as.Copy.impl.Op [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op: %bool.as.Copy.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.685: @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.60e)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.79a = impl_witness_table (%Core.import_ref.685), @Core.IntLiteral.as.ImplicitAs.impl.bd8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.deb: @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.11d) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.08c)]
// CHECK:STDOUT:   %Core.import_ref.64b = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.2b8 = impl_witness_table (%Core.import_ref.deb, %Core.import_ref.64b), @UInt.as.EqWith.impl.4ed [concrete]
// CHECK:STDOUT:   %Core.import_ref.4d9 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.9d9 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.60c: @Int.as.OrderedWith.impl.7f4.%Int.as.OrderedWith.impl.Greater.type.2 (%Int.as.OrderedWith.impl.Greater.type.d91cf1.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.OrderedWith.impl.7f4.%Int.as.OrderedWith.impl.Greater.2 (constants.%Int.as.OrderedWith.impl.Greater.21aab6.1)]
// CHECK:STDOUT:   %Core.import_ref.2e9 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OrderedWith.impl_witness_table.c6a = impl_witness_table (%Core.import_ref.4d9, %Core.import_ref.9d9, %Core.import_ref.60c, %Core.import_ref.2e9), @Int.as.OrderedWith.impl.7f4 [concrete]
// CHECK:STDOUT:   %Core.Greater.72a: @Int.as.OrderedWith.impl.7f4.%Int.as.OrderedWith.impl.Greater.type.1 (%Int.as.OrderedWith.impl.Greater.type.d91cf1.2) = import_ref Core//prelude/types/int, Greater, loaded [symbolic = @Int.as.OrderedWith.impl.7f4.%Int.as.OrderedWith.impl.Greater.1 (constants.%Int.as.OrderedWith.impl.Greater.21aab6.2)]
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
// CHECK:STDOUT:   %Core.import_ref.dcfa65.2 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.b13: @Int.as.AddWith.impl.f3c.%Int.as.AddWith.impl.Op.type.2 (%Int.as.AddWith.impl.Op.type.ba6b2a.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.f3c.%Int.as.AddWith.impl.Op.2 (constants.%Int.as.AddWith.impl.Op.c699ec.1)]
// CHECK:STDOUT:   %AddWith.impl_witness_table.b4f = impl_witness_table (%Core.import_ref.dcfa65.2, %Core.import_ref.b13), @Int.as.AddWith.impl.f3c [concrete]
// CHECK:STDOUT:   %Core.Op.a06: @Int.as.AddWith.impl.f3c.%Int.as.AddWith.impl.Op.type.1 (%Int.as.AddWith.impl.Op.type.ba6b2a.2) = import_ref Core//prelude/types/int, Op, loaded [symbolic = @Int.as.AddWith.impl.f3c.%Int.as.AddWith.impl.Op.1 (constants.%Int.as.AddWith.impl.Op.c699ec.2)]
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.72f: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.a1d) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.3c1)]
// CHECK:STDOUT:   %Copy.impl_witness_table.f44 = impl_witness_table (%Core.import_ref.72f), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.9c3: %bool.as.Copy.impl.Op.type = import_ref Core//prelude/copy, loc{{\d+_\d+}}, loaded [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %Copy.impl_witness_table.bda = impl_witness_table (%Core.import_ref.9c3), @bool.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generated {
// CHECK:STDOUT:   %MyResult.Success.decl: @MyResult.%MyResult.Success.type (%MyResult.Success.type.375) = fn_decl @MyResult.Success [symbolic = @MyResult.%MyResult.Success (constants.%MyResult.Success.d8d)] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %MyResult.Failure.decl: @MyResult.%MyResult.Failure.type (%MyResult.Failure.type.fc4) = fn_decl @MyResult.Failure [symbolic = @MyResult.%MyResult.Failure (constants.%MyResult.Failure.fda)] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Basic.decl: %Basic.type = fn_decl @Basic [concrete = constants.%Basic] {
// CHECK:STDOUT:     %n.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%n.param_patt]
// CHECK:STDOUT:     %n.patt: %pattern_type.d94 = wrapper_binding_pattern n, %n.param_patt [concrete = constants.%n.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d55 = out_param_pattern [concrete = constants.%return.param_patt.942]
// CHECK:STDOUT:     %return.patt: %pattern_type.d55 = return_slot_pattern %return.param_patt, %MyResult.loc44 [concrete = constants.%return.patt.ece]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %MyResult.ref.loc44: %MyResult.type = name_ref MyResult, file.%MyResult.decl [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:     %i32.loc44_30: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %i32.loc44_35: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %MyResult.loc44: type = class_type @MyResult, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.0b0]
// CHECK:STDOUT:     %.loc44_38.3: Core.Form = init_form %MyResult.loc44 [concrete = constants.%.109]
// CHECK:STDOUT:     %n.param: %i32 = value_param call_param0
// CHECK:STDOUT:     %i32.loc44_13: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %n: %i32 = wrapper_binding n, %n.param
// CHECK:STDOUT:     %return.param: ref %MyResult.0b0 = out_param call_param1
// CHECK:STDOUT:     %return: ref %MyResult.0b0 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Statement.decl: %Statement.type = fn_decl @Statement [concrete = constants.%Statement] {
// CHECK:STDOUT:     %n.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%n.param_patt]
// CHECK:STDOUT:     %n.patt: %pattern_type.d94 = wrapper_binding_pattern n, %n.param_patt [concrete = constants.%n.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d55 = out_param_pattern [concrete = constants.%return.param_patt.942]
// CHECK:STDOUT:     %return.patt: %pattern_type.d55 = return_slot_pattern %return.param_patt, %MyResult.loc50 [concrete = constants.%return.patt.ece]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %MyResult.ref.loc50: %MyResult.type = name_ref MyResult, file.%MyResult.decl [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:     %i32.loc50_34: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %i32.loc50_39: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %MyResult.loc50: type = class_type @MyResult, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.0b0]
// CHECK:STDOUT:     %.loc50_42.3: Core.Form = init_form %MyResult.loc50 [concrete = constants.%.109]
// CHECK:STDOUT:     %n.param: %i32 = value_param call_param0
// CHECK:STDOUT:     %i32.loc50_17: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %n: %i32 = wrapper_binding n, %n.param
// CHECK:STDOUT:     %return.param: ref %MyResult.0b0 = out_param call_param1
// CHECK:STDOUT:     %return: ref %MyResult.0b0 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Chain.decl: %Chain.type = fn_decl @Chain [concrete = constants.%Chain] {
// CHECK:STDOUT:     %n.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%n.param_patt]
// CHECK:STDOUT:     %n.patt: %pattern_type.d94 = wrapper_binding_pattern n, %n.param_patt [concrete = constants.%n.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d55 = out_param_pattern [concrete = constants.%return.param_patt.942]
// CHECK:STDOUT:     %return.patt: %pattern_type.d55 = return_slot_pattern %return.param_patt, %MyResult.loc58 [concrete = constants.%return.patt.ece]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %MyResult.ref.loc58: %MyResult.type = name_ref MyResult, file.%MyResult.decl [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:     %i32.loc58_30: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %i32.loc58_35: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %MyResult.loc58: type = class_type @MyResult, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.0b0]
// CHECK:STDOUT:     %.loc58_38.4: Core.Form = init_form %MyResult.loc58 [concrete = constants.%.109]
// CHECK:STDOUT:     %n.param: %i32 = value_param call_param0
// CHECK:STDOUT:     %i32.loc58_13: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %n: %i32 = wrapper_binding n, %n.param
// CHECK:STDOUT:     %return.param: ref %MyResult.0b0 = out_param call_param1
// CHECK:STDOUT:     %return: ref %MyResult.0b0 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Argument.decl: %Argument.type = fn_decl @Argument [concrete = constants.%Argument] {
// CHECK:STDOUT:     %n.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%n.param_patt]
// CHECK:STDOUT:     %n.patt: %pattern_type.d94 = wrapper_binding_pattern n, %n.param_patt [concrete = constants.%n.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d55 = out_param_pattern [concrete = constants.%return.param_patt.942]
// CHECK:STDOUT:     %return.patt: %pattern_type.d55 = return_slot_pattern %return.param_patt, %MyResult.loc65 [concrete = constants.%return.patt.ece]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %MyResult.ref.loc65: %MyResult.type = name_ref MyResult, file.%MyResult.decl [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:     %i32.loc65_33: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %i32.loc65_38: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %MyResult.loc65: type = class_type @MyResult, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.0b0]
// CHECK:STDOUT:     %.loc65_41.3: Core.Form = init_form %MyResult.loc65 [concrete = constants.%.109]
// CHECK:STDOUT:     %n.param: %i32 = value_param call_param0
// CHECK:STDOUT:     %i32.loc65_16: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %n: %i32 = wrapper_binding n, %n.param
// CHECK:STDOUT:     %return.param: ref %MyResult.0b0 = out_param call_param1
// CHECK:STDOUT:     %return: ref %MyResult.0b0 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %InArm.decl: %InArm.type = fn_decl @InArm [concrete = constants.%InArm] {
// CHECK:STDOUT:     %r.param_patt: %pattern_type.d55 = value_param_pattern [concrete = constants.%r.param_patt]
// CHECK:STDOUT:     %r.patt: %pattern_type.d55 = wrapper_binding_pattern r, %r.param_patt [concrete = constants.%r.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d55 = out_param_pattern [concrete = constants.%return.param_patt.942]
// CHECK:STDOUT:     %return.patt: %pattern_type.d55 = return_slot_pattern %return.param_patt, %MyResult.loc74_53 [concrete = constants.%return.patt.ece]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %MyResult.ref.loc74_36: %MyResult.type = name_ref MyResult, file.%MyResult.decl [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:     %i32.loc74_45: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %i32.loc74_50: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %MyResult.loc74_53: type = class_type @MyResult, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.0b0]
// CHECK:STDOUT:     %.loc74_53.5: Core.Form = init_form %MyResult.loc74_53 [concrete = constants.%.109]
// CHECK:STDOUT:     %r.param: %MyResult.0b0 = value_param call_param0
// CHECK:STDOUT:     %.loc74_30: type = splice_block %MyResult.loc74_30 [concrete = constants.%MyResult.0b0] {
// CHECK:STDOUT:       %MyResult.ref.loc74_13: %MyResult.type = name_ref MyResult, file.%MyResult.decl [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:       %i32.loc74_22: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %i32.loc74_27: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %MyResult.loc74_30: type = class_type @MyResult, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.0b0]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %r: %MyResult.0b0 = wrapper_binding r, %r.param
// CHECK:STDOUT:     %return.param: ref %MyResult.0b0 = out_param call_param1
// CHECK:STDOUT:     %return: ref %MyResult.0b0 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %InIfExpr.decl: %InIfExpr.type = fn_decl @InIfExpr [concrete = constants.%InIfExpr] {
// CHECK:STDOUT:     %n.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%n.param_patt]
// CHECK:STDOUT:     %n.patt: %pattern_type.d94 = wrapper_binding_pattern n, %n.param_patt [concrete = constants.%n.patt]
// CHECK:STDOUT:     %c.param_patt: %pattern_type.831 = value_param_pattern [concrete = constants.%c.param_patt]
// CHECK:STDOUT:     %c.patt: %pattern_type.831 = wrapper_binding_pattern c, %c.param_patt [concrete = constants.%c.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d55 = out_param_pattern [concrete = constants.%return.param_patt.942]
// CHECK:STDOUT:     %return.patt: %pattern_type.d55 = return_slot_pattern %return.param_patt, %MyResult.loc93 [concrete = constants.%return.patt.ece]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %MyResult.ref.loc93: %MyResult.type = name_ref MyResult, file.%MyResult.decl [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:     %i32.loc93_42: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %i32.loc93_47: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %MyResult.loc93: type = class_type @MyResult, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.0b0]
// CHECK:STDOUT:     %.loc93_50.4: Core.Form = init_form %MyResult.loc93 [concrete = constants.%.109]
// CHECK:STDOUT:     %n.param: %i32 = value_param call_param0
// CHECK:STDOUT:     %i32.loc93_16: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %n: %i32 = wrapper_binding n, %n.param
// CHECK:STDOUT:     %c.param: bool = value_param call_param1
// CHECK:STDOUT:     %.loc93_24: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %c: bool = wrapper_binding c, %c.param
// CHECK:STDOUT:     %return.param: ref %MyResult.0b0 = out_param call_param2
// CHECK:STDOUT:     %return: ref %MyResult.0b0 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %InShortCircuit.decl: %InShortCircuit.type = fn_decl @InShortCircuit [concrete = constants.%InShortCircuit] {
// CHECK:STDOUT:     %n.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%n.param_patt]
// CHECK:STDOUT:     %n.patt: %pattern_type.d94 = wrapper_binding_pattern n, %n.param_patt [concrete = constants.%n.patt]
// CHECK:STDOUT:     %c.param_patt: %pattern_type.831 = value_param_pattern [concrete = constants.%c.param_patt]
// CHECK:STDOUT:     %c.patt: %pattern_type.831 = wrapper_binding_pattern c, %c.param_patt [concrete = constants.%c.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d55 = out_param_pattern [concrete = constants.%return.param_patt.942]
// CHECK:STDOUT:     %return.patt: %pattern_type.d55 = return_slot_pattern %return.param_patt, %MyResult.loc103 [concrete = constants.%return.patt.ece]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %MyResult.ref.loc103: %MyResult.type = name_ref MyResult, file.%MyResult.decl [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:     %i32.loc103_48: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %i32.loc103_53: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %MyResult.loc103: type = class_type @MyResult, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.0b0]
// CHECK:STDOUT:     %.loc103_56.3: Core.Form = init_form %MyResult.loc103 [concrete = constants.%.109]
// CHECK:STDOUT:     %n.param: %i32 = value_param call_param0
// CHECK:STDOUT:     %i32.loc103_22: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %n: %i32 = wrapper_binding n, %n.param
// CHECK:STDOUT:     %c.param: bool = value_param call_param1
// CHECK:STDOUT:     %.loc103_30: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %c: bool = wrapper_binding c, %c.param
// CHECK:STDOUT:     %return.param: ref %MyResult.0b0 = out_param call_param2
// CHECK:STDOUT:     %return: ref %MyResult.0b0 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Basic(%n.param: %i32) -> out %return.param: %MyResult.0b0 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %f.var: ref %i32 = var_storage %f.var_patt
// CHECK:STDOUT:   %Open.ref: %Open.type = name_ref Open, file.%Open.decl [concrete = constants.%Open]
// CHECK:STDOUT:   %n.ref: %i32 = name_ref n, %n
// CHECK:STDOUT:   %.loc45_22.1: ref %MyResult.0b0 = temporary_storage
// CHECK:STDOUT:   %Open.call: init %MyResult.0b0 to %.loc45_22.1 = call %Open.ref(%n.ref)
// CHECK:STDOUT:   %.loc45_22.2: ref %MyResult.0b0 = temporary %.loc45_22.1, %Open.call
// CHECK:STDOUT:   %impl.elem2: %.6f2 = impl_witness_access constants.%Try.impl_witness.a62, element2 [concrete = constants.%MyResult.as.Try.impl.Branch.aa7]
// CHECK:STDOUT:   %bound_method.loc45_23.1: <bound method> = bound_method %.loc45_22.2, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc45_23.1: <specific function> = specific_function %impl.elem2, @MyResult.as.Try.impl.Branch(constants.%i32, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.Branch.specific_fn]
// CHECK:STDOUT:   %bound_method.loc45_23.2: <bound method> = bound_method %.loc45_22.2, %specific_fn.loc45_23.1
// CHECK:STDOUT:   %.loc45_23.1: ref %ControlFlow.dfc = temporary_storage
// CHECK:STDOUT:   %.loc45_22.3: %MyResult.0b0 = acquire_value %.loc45_22.2
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.call: init %ControlFlow.dfc to %.loc45_23.1 = call %bound_method.loc45_23.2(%.loc45_22.3)
// CHECK:STDOUT:   %.loc45_23.2: ref %ControlFlow.dfc = temporary %.loc45_23.1, %MyResult.as.Try.impl.Branch.call
// CHECK:STDOUT:   %int_1.loc45: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc45_23.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc45_23.3: <bound method> = bound_method %int_1.loc45, %impl.elem0.loc45_23.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143]
// CHECK:STDOUT:   %specific_fn.loc45_23.2: <specific function> = specific_function %impl.elem0.loc45_23.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc45_23.4: <bound method> = bound_method %int_1.loc45, %specific_fn.loc45_23.2 [concrete = constants.%bound_method.47f]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc45: init %u1 = call %bound_method.loc45_23.4(%int_1.loc45) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc45_23.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc45 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc45_23.4: %u1 = converted %int_1.loc45, %.loc45_23.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc45_23.5: ref %u1 = class_element_access %.loc45_23.2, element0
// CHECK:STDOUT:   %impl.elem0.loc45_23.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc45_23.5: <bound method> = bound_method %.loc45_23.4, %impl.elem0.loc45_23.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.b10]
// CHECK:STDOUT:   %specific_fn.loc45_23.3: <specific function> = specific_function %impl.elem0.loc45_23.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc45_23.6: <bound method> = bound_method %.loc45_23.4, %specific_fn.loc45_23.3 [concrete = constants.%bound_method.87c]
// CHECK:STDOUT:   %.loc45_23.6: %u1 = acquire_value %.loc45_23.5
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc45_23.6(%.loc45_23.4, %.loc45_23.6)
// CHECK:STDOUT:   %.loc45_23.7: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc45_23.8: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc45_23.7
// CHECK:STDOUT:   if %.loc45_23.8 br !.loc45_23.1 else br !.loc45_23.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc45_23.1:
// CHECK:STDOUT:   %.loc45_23.9: ref %.fbf = class_element_access %.loc45_23.2, element1
// CHECK:STDOUT:   %.loc45_23.10: ref %tuple.type.294 = class_element_access %.loc45_23.9, element1
// CHECK:STDOUT:   %tuple.elem0.loc45_23.1: ref %i32 = tuple_access %.loc45_23.10, element0
// CHECK:STDOUT:   %.loc45_23.11: %i32 = acquire_value %tuple.elem0.loc45_23.1
// CHECK:STDOUT:   %Try.facet: %Try.type = facet_value constants.%MyResult.0b0, (constants.%Try.impl_witness.a62) [concrete = constants.%Try.facet.d13]
// CHECK:STDOUT:   %.loc45_23.12: %Try.type = converted constants.%MyResult.0b0, %Try.facet [concrete = constants.%Try.facet.d13]
// CHECK:STDOUT:   %impl.elem3: %.d6a = impl_witness_access constants.%Try.impl_witness.a62, element3 [concrete = constants.%MyResult.as.Try.impl.FromBreak.50d]
// CHECK:STDOUT:   %specific_fn.loc45_23.4: <specific function> = specific_function %impl.elem3, @MyResult.as.Try.impl.FromBreak(constants.%i32, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   %.loc44_38.1: ref %MyResult.0b0 = splice_block %return.param {}
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.call: init %MyResult.0b0 to %.loc44_38.1 = call %specific_fn.loc45_23.4(%.loc45_23.11)
// CHECK:STDOUT:   %Destroy.facet.loc45_23.1: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc45_23.13: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc45_23.1 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %Destroy.facet.loc45_23.2: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc45_23.14: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc45_23.2 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc45_23.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc45_23.2)
// CHECK:STDOUT:   %Destroy.facet.loc45_22.1: %Destroy.type = facet_value constants.%MyResult.0b0, (constants.%DestroyImpl.impl_witness.49d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %.loc45_22.4: %Destroy.type = converted constants.%MyResult.0b0, %Destroy.facet.loc45_22.1 [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %Destroy.facet.loc45_22.2: %Destroy.type = facet_value constants.%MyResult.0b0, (constants.%DestroyImpl.impl_witness.49d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %.loc45_22.5: %Destroy.type = converted constants.%MyResult.0b0, %Destroy.facet.loc45_22.2 [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc45_22.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc45_22.2)
// CHECK:STDOUT:   %Destroy.facet.loc45_3.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc45_3.1: %Destroy.type = converted constants.%i32, %Destroy.facet.loc45_3.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc45_3.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc45_3.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc45_3.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc45_3.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%f.var)
// CHECK:STDOUT:   return %MyResult.as.Try.impl.FromBreak.call to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc45_23.2:
// CHECK:STDOUT:   %.loc45_23.15: ref %.fbf = class_element_access %.loc45_23.2, element1
// CHECK:STDOUT:   %.loc45_23.16: ref %tuple.type.294 = class_element_access %.loc45_23.15, element0
// CHECK:STDOUT:   %tuple.elem0.loc45_23.2: ref %i32 = tuple_access %.loc45_23.16, element0
// CHECK:STDOUT:   %.loc45_23.17: %i32 = acquire_value %tuple.elem0.loc45_23.2
// CHECK:STDOUT:   %impl.elem0.loc45_23.3: %.2b9 = impl_witness_access constants.%Copy.impl_witness.8af, element0 [concrete = constants.%Int.as.Copy.impl.Op.cae]
// CHECK:STDOUT:   %bound_method.loc45_23.7: <bound method> = bound_method %.loc45_23.17, %impl.elem0.loc45_23.3
// CHECK:STDOUT:   %specific_fn.loc45_23.5: <specific function> = specific_function %impl.elem0.loc45_23.3, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc45_23.8: <bound method> = bound_method %.loc45_23.17, %specific_fn.loc45_23.5
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc45_23.8(%.loc45_23.17)
// CHECK:STDOUT:   assign %f.var, %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:   %i32.loc45: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %f: ref %i32 = wrapper_binding f, %f.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %f.patt: %pattern_type.d94 = ref_binding_pattern f [concrete = constants.%f.patt]
// CHECK:STDOUT:     %f.var_patt: %pattern_type.d94 = var_pattern %f.patt [concrete = constants.%f.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %MyResult.ref.loc46: %MyResult.type = name_ref MyResult, file.%MyResult.decl [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:   %i32.loc46_19: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %i32.loc46_24: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %MyResult.loc46: type = class_type @MyResult, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.0b0]
// CHECK:STDOUT:   %.loc46_28: %MyResult.Success.type.f75 = specific_constant generated.%MyResult.Success.decl, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Success.aac]
// CHECK:STDOUT:   %Success.ref: %MyResult.Success.type.f75 = name_ref Success, %.loc46_28 [concrete = constants.%MyResult.Success.aac]
// CHECK:STDOUT:   %f.ref: ref %i32 = name_ref f, %f
// CHECK:STDOUT:   %int_1.loc46: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem1: %.e3c = impl_witness_access constants.%AddWith.impl_witness.84c, element1 [concrete = constants.%Int.as.AddWith.impl.Op.6ce685.2]
// CHECK:STDOUT:   %bound_method.loc46_39.1: <bound method> = bound_method %f.ref, %impl.elem1
// CHECK:STDOUT:   %specific_fn.loc46_39: <specific function> = specific_function %impl.elem1, @Int.as.AddWith.impl.Op.2(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.187e55.1]
// CHECK:STDOUT:   %bound_method.loc46_39.2: <bound method> = bound_method %f.ref, %specific_fn.loc46_39
// CHECK:STDOUT:   %.loc46_37: %i32 = acquire_value %f.ref
// CHECK:STDOUT:   %.loc46_39.1: %Int.as.AddWith.impl.Op.type.b5eb5d.1 = specific_constant imports.%Core.Op.a06, @Int.as.AddWith.impl.f3c(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%Int.as.AddWith.impl.Op.6ce685.1]
// CHECK:STDOUT:   %Op.ref: %Int.as.AddWith.impl.Op.type.b5eb5d.1 = name_ref Op, %.loc46_39.1 [concrete = constants.%Int.as.AddWith.impl.Op.6ce685.1]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.bound: <bound method> = bound_method %.loc46_37, %Op.ref
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn: <specific function> = specific_function %Op.ref, @Int.as.AddWith.impl.Op.3(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.187e55.2]
// CHECK:STDOUT:   %bound_method.loc46_39.3: <bound method> = bound_method %.loc46_37, %Int.as.AddWith.impl.Op.specific_fn
// CHECK:STDOUT:   %impl.elem0.loc46: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc46_41.1: <bound method> = bound_method %int_1.loc46, %impl.elem0.loc46 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.282]
// CHECK:STDOUT:   %specific_fn.loc46_41: <specific function> = specific_function %impl.elem0.loc46, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc46_41.2: <bound method> = bound_method %int_1.loc46, %specific_fn.loc46_41 [concrete = constants.%bound_method.3bd]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc46: init %i32 = call %bound_method.loc46_41.2(%int_1.loc46) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc46_41.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc46 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc46_41.2: %i32 = converted %int_1.loc46, %.loc46_41.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call: init %i32 = call %bound_method.loc46_39.3(%.loc46_37, %.loc46_41.2)
// CHECK:STDOUT:   %MyResult.Success.specific_fn: <specific function> = specific_function %Success.ref, @MyResult.Success(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Success.specific_fn]
// CHECK:STDOUT:   %.loc44_38.2: ref %MyResult.0b0 = splice_block %return.param {}
// CHECK:STDOUT:   %.loc46_39.2: %i32 = value_of_initializer %Int.as.AddWith.impl.Op.call
// CHECK:STDOUT:   %.loc46_39.3: %i32 = converted %Int.as.AddWith.impl.Op.call, %.loc46_39.2
// CHECK:STDOUT:   %MyResult.Success.call: init %MyResult.0b0 to %.loc44_38.2 = call %MyResult.Success.specific_fn(%.loc46_39.3)
// CHECK:STDOUT:   %Destroy.facet.loc45_23.3: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc45_23.18: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc45_23.3 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %Destroy.facet.loc45_23.4: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc45_23.19: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc45_23.4 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc45_23.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%.loc45_23.2)
// CHECK:STDOUT:   %Destroy.facet.loc45_22.3: %Destroy.type = facet_value constants.%MyResult.0b0, (constants.%DestroyImpl.impl_witness.49d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %.loc45_22.6: %Destroy.type = converted constants.%MyResult.0b0, %Destroy.facet.loc45_22.3 [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %Destroy.facet.loc45_22.4: %Destroy.type = facet_value constants.%MyResult.0b0, (constants.%DestroyImpl.impl_witness.49d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %.loc45_22.7: %Destroy.type = converted constants.%MyResult.0b0, %Destroy.facet.loc45_22.4 [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc45_22.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.5(%.loc45_22.2)
// CHECK:STDOUT:   %Destroy.facet.loc45_3.3: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc45_3.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc45_3.3 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc45_3.4: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc45_3.4: %Destroy.type = converted constants.%i32, %Destroy.facet.loc45_3.4 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc45_3.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.6(%f.var)
// CHECK:STDOUT:   return %MyResult.Success.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc45_23.1(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc45_23.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc45_23.3(%self.param: ref %tuple.type.294) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %tuple.elem0: ref %i32 = tuple_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc45_23.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc45_23.1: %Destroy.type = converted constants.%i32, %Destroy.facet.loc45_23.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc45_23.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc45_23.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc45_23.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%tuple.elem0)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc45_23.4(%self.param: ref %.fbf) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc45_23.5(%self.param: ref %struct_type.discriminant.payload.e33) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc45_23.1: ref %.fbf = struct_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc45_23.1: %Destroy.type = facet_value constants.%.fbf, (constants.%DestroyImpl.impl_witness.d40, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.eb0]
// CHECK:STDOUT:   %.loc45_23.2: %Destroy.type = converted constants.%.fbf, %Destroy.facet.loc45_23.1 [concrete = constants.%Destroy.facet.eb0]
// CHECK:STDOUT:   %Destroy.facet.loc45_23.2: %Destroy.type = facet_value constants.%.fbf, (constants.%DestroyImpl.impl_witness.d40, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.eb0]
// CHECK:STDOUT:   %.loc45_23.3: %Destroy.type = converted constants.%.fbf, %Destroy.facet.loc45_23.2 [concrete = constants.%Destroy.facet.eb0]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc45_23.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc45_23.1)
// CHECK:STDOUT:   %.loc45_23.4: ref %u1 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc45_23.3: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc45_23.5: %Destroy.type = converted constants.%u1, %Destroy.facet.loc45_23.3 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %Destroy.facet.loc45_23.4: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc45_23.6: %Destroy.type = converted constants.%u1, %Destroy.facet.loc45_23.4 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc45_23.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc45_23.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc45_23.6(%self.param: ref %ControlFlow.dfc) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc45_22.1(%self.param: ref %.145) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc45_22.2(%self.param: ref %struct_type.discriminant.payload.6bc) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc45_22.1: ref %.145 = struct_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc45_22.1: %Destroy.type = facet_value constants.%.145, (constants.%DestroyImpl.impl_witness.39f, constants.%custom_witness.b80ef6.7) [concrete = constants.%Destroy.facet.937]
// CHECK:STDOUT:   %.loc45_22.2: %Destroy.type = converted constants.%.145, %Destroy.facet.loc45_22.1 [concrete = constants.%Destroy.facet.937]
// CHECK:STDOUT:   %Destroy.facet.loc45_22.2: %Destroy.type = facet_value constants.%.145, (constants.%DestroyImpl.impl_witness.39f, constants.%custom_witness.b80ef6.7) [concrete = constants.%Destroy.facet.937]
// CHECK:STDOUT:   %.loc45_22.3: %Destroy.type = converted constants.%.145, %Destroy.facet.loc45_22.2 [concrete = constants.%Destroy.facet.937]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc45_22.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc45_22.1)
// CHECK:STDOUT:   %.loc45_22.4: ref %u1 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc45_22.3: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc45_22.5: %Destroy.type = converted constants.%u1, %Destroy.facet.loc45_22.3 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %Destroy.facet.loc45_22.4: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc45_22.6: %Destroy.type = converted constants.%u1, %Destroy.facet.loc45_22.4 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc45_22.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc45_22.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc45_22.3(%self.param: ref %MyResult.0b0) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Statement(%n.param: %i32) -> out %return.param: %MyResult.0b0 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Open.ref: %Open.type = name_ref Open, file.%Open.decl [concrete = constants.%Open]
// CHECK:STDOUT:   %n.ref.loc51: %i32 = name_ref n, %n
// CHECK:STDOUT:   %.loc51_9.1: ref %MyResult.0b0 = temporary_storage
// CHECK:STDOUT:   %Open.call: init %MyResult.0b0 to %.loc51_9.1 = call %Open.ref(%n.ref.loc51)
// CHECK:STDOUT:   %.loc51_9.2: ref %MyResult.0b0 = temporary %.loc51_9.1, %Open.call
// CHECK:STDOUT:   %impl.elem2: %.6f2 = impl_witness_access constants.%Try.impl_witness.a62, element2 [concrete = constants.%MyResult.as.Try.impl.Branch.aa7]
// CHECK:STDOUT:   %bound_method.loc51_10.1: <bound method> = bound_method %.loc51_9.2, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc51_10.1: <specific function> = specific_function %impl.elem2, @MyResult.as.Try.impl.Branch(constants.%i32, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.Branch.specific_fn]
// CHECK:STDOUT:   %bound_method.loc51_10.2: <bound method> = bound_method %.loc51_9.2, %specific_fn.loc51_10.1
// CHECK:STDOUT:   %.loc51_10.1: ref %ControlFlow.dfc = temporary_storage
// CHECK:STDOUT:   %.loc51_9.3: %MyResult.0b0 = acquire_value %.loc51_9.2
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.call: init %ControlFlow.dfc to %.loc51_10.1 = call %bound_method.loc51_10.2(%.loc51_9.3)
// CHECK:STDOUT:   %.loc51_10.2: ref %ControlFlow.dfc = temporary %.loc51_10.1, %MyResult.as.Try.impl.Branch.call
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc51_10.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc51_10.3: <bound method> = bound_method %int_1, %impl.elem0.loc51_10.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143]
// CHECK:STDOUT:   %specific_fn.loc51_10.2: <specific function> = specific_function %impl.elem0.loc51_10.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc51_10.4: <bound method> = bound_method %int_1, %specific_fn.loc51_10.2 [concrete = constants.%bound_method.47f]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u1 = call %bound_method.loc51_10.4(%int_1) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc51_10.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc51_10.4: %u1 = converted %int_1, %.loc51_10.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc51_10.5: ref %u1 = class_element_access %.loc51_10.2, element0
// CHECK:STDOUT:   %impl.elem0.loc51_10.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc51_10.5: <bound method> = bound_method %.loc51_10.4, %impl.elem0.loc51_10.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.b10]
// CHECK:STDOUT:   %specific_fn.loc51_10.3: <specific function> = specific_function %impl.elem0.loc51_10.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc51_10.6: <bound method> = bound_method %.loc51_10.4, %specific_fn.loc51_10.3 [concrete = constants.%bound_method.87c]
// CHECK:STDOUT:   %.loc51_10.6: %u1 = acquire_value %.loc51_10.5
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc51_10.6(%.loc51_10.4, %.loc51_10.6)
// CHECK:STDOUT:   %.loc51_10.7: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc51_10.8: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc51_10.7
// CHECK:STDOUT:   if %.loc51_10.8 br !.loc51_10.1 else br !.loc51_10.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc51_10.1:
// CHECK:STDOUT:   %.loc51_10.9: ref %.fbf = class_element_access %.loc51_10.2, element1
// CHECK:STDOUT:   %.loc51_10.10: ref %tuple.type.294 = class_element_access %.loc51_10.9, element1
// CHECK:STDOUT:   %tuple.elem0.loc51_10.1: ref %i32 = tuple_access %.loc51_10.10, element0
// CHECK:STDOUT:   %.loc51_10.11: %i32 = acquire_value %tuple.elem0.loc51_10.1
// CHECK:STDOUT:   %Try.facet: %Try.type = facet_value constants.%MyResult.0b0, (constants.%Try.impl_witness.a62) [concrete = constants.%Try.facet.d13]
// CHECK:STDOUT:   %.loc51_10.12: %Try.type = converted constants.%MyResult.0b0, %Try.facet [concrete = constants.%Try.facet.d13]
// CHECK:STDOUT:   %impl.elem3: %.d6a = impl_witness_access constants.%Try.impl_witness.a62, element3 [concrete = constants.%MyResult.as.Try.impl.FromBreak.50d]
// CHECK:STDOUT:   %specific_fn.loc51_10.4: <specific function> = specific_function %impl.elem3, @MyResult.as.Try.impl.FromBreak(constants.%i32, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   %.loc50_42.1: ref %MyResult.0b0 = splice_block %return.param {}
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.call: init %MyResult.0b0 to %.loc50_42.1 = call %specific_fn.loc51_10.4(%.loc51_10.11)
// CHECK:STDOUT:   %Destroy.facet.loc51_10.1: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc51_10.13: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc51_10.1 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %Destroy.facet.loc51_10.2: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc51_10.14: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc51_10.2 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc51_10.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc51_10.2)
// CHECK:STDOUT:   %Destroy.facet.loc51_9.1: %Destroy.type = facet_value constants.%MyResult.0b0, (constants.%DestroyImpl.impl_witness.49d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %.loc51_9.4: %Destroy.type = converted constants.%MyResult.0b0, %Destroy.facet.loc51_9.1 [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %Destroy.facet.loc51_9.2: %Destroy.type = facet_value constants.%MyResult.0b0, (constants.%DestroyImpl.impl_witness.49d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %.loc51_9.5: %Destroy.type = converted constants.%MyResult.0b0, %Destroy.facet.loc51_9.2 [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc51_9.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc51_9.2)
// CHECK:STDOUT:   return %MyResult.as.Try.impl.FromBreak.call to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc51_10.2:
// CHECK:STDOUT:   %.loc51_10.15: ref %.fbf = class_element_access %.loc51_10.2, element1
// CHECK:STDOUT:   %.loc51_10.16: ref %tuple.type.294 = class_element_access %.loc51_10.15, element0
// CHECK:STDOUT:   %tuple.elem0.loc51_10.2: ref %i32 = tuple_access %.loc51_10.16, element0
// CHECK:STDOUT:   %.loc51_10.17: %i32 = acquire_value %tuple.elem0.loc51_10.2
// CHECK:STDOUT:   %Destroy.facet.loc51_10.3: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc51_10.18: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc51_10.3 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %Destroy.facet.loc51_10.4: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc51_10.19: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc51_10.4 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc51_10.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%.loc51_10.2)
// CHECK:STDOUT:   %Destroy.facet.loc51_9.3: %Destroy.type = facet_value constants.%MyResult.0b0, (constants.%DestroyImpl.impl_witness.49d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %.loc51_9.6: %Destroy.type = converted constants.%MyResult.0b0, %Destroy.facet.loc51_9.3 [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %Destroy.facet.loc51_9.4: %Destroy.type = facet_value constants.%MyResult.0b0, (constants.%DestroyImpl.impl_witness.49d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %.loc51_9.7: %Destroy.type = converted constants.%MyResult.0b0, %Destroy.facet.loc51_9.4 [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc51_9.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%.loc51_9.2)
// CHECK:STDOUT:   %MyResult.ref.loc52: %MyResult.type = name_ref MyResult, file.%MyResult.decl [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:   %i32.loc52_19: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %i32.loc52_24: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %MyResult.loc52: type = class_type @MyResult, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.0b0]
// CHECK:STDOUT:   %.loc52: %MyResult.Success.type.f75 = specific_constant generated.%MyResult.Success.decl, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Success.aac]
// CHECK:STDOUT:   %Success.ref: %MyResult.Success.type.f75 = name_ref Success, %.loc52 [concrete = constants.%MyResult.Success.aac]
// CHECK:STDOUT:   %n.ref.loc52: %i32 = name_ref n, %n
// CHECK:STDOUT:   %MyResult.Success.specific_fn: <specific function> = specific_function %Success.ref, @MyResult.Success(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Success.specific_fn]
// CHECK:STDOUT:   %.loc50_42.2: ref %MyResult.0b0 = splice_block %return.param {}
// CHECK:STDOUT:   %MyResult.Success.call: init %MyResult.0b0 to %.loc50_42.2 = call %MyResult.Success.specific_fn(%n.ref.loc52)
// CHECK:STDOUT:   return %MyResult.Success.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Chain(%n.param: %i32) -> out %return.param: %MyResult.0b0 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %t.var: ref %i32 = var_storage %t.var_patt
// CHECK:STDOUT:   %Open.ref.loc59_16: %Open.type = name_ref Open, file.%Open.decl [concrete = constants.%Open]
// CHECK:STDOUT:   %Open.ref.loc59_21: %Open.type = name_ref Open, file.%Open.decl [concrete = constants.%Open]
// CHECK:STDOUT:   %n.ref: %i32 = name_ref n, %n
// CHECK:STDOUT:   %.loc59_27.1: ref %MyResult.0b0 = temporary_storage
// CHECK:STDOUT:   %Open.call.loc59_27: init %MyResult.0b0 to %.loc59_27.1 = call %Open.ref.loc59_21(%n.ref)
// CHECK:STDOUT:   %.loc59_27.2: ref %MyResult.0b0 = temporary %.loc59_27.1, %Open.call.loc59_27
// CHECK:STDOUT:   %impl.elem2.loc59_28: %.6f2 = impl_witness_access constants.%Try.impl_witness.a62, element2 [concrete = constants.%MyResult.as.Try.impl.Branch.aa7]
// CHECK:STDOUT:   %bound_method.loc59_28.1: <bound method> = bound_method %.loc59_27.2, %impl.elem2.loc59_28
// CHECK:STDOUT:   %specific_fn.loc59_28.1: <specific function> = specific_function %impl.elem2.loc59_28, @MyResult.as.Try.impl.Branch(constants.%i32, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.Branch.specific_fn]
// CHECK:STDOUT:   %bound_method.loc59_28.2: <bound method> = bound_method %.loc59_27.2, %specific_fn.loc59_28.1
// CHECK:STDOUT:   %.loc59_28.1: ref %ControlFlow.dfc = temporary_storage
// CHECK:STDOUT:   %.loc59_27.3: %MyResult.0b0 = acquire_value %.loc59_27.2
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.call.loc59_28: init %ControlFlow.dfc to %.loc59_28.1 = call %bound_method.loc59_28.2(%.loc59_27.3)
// CHECK:STDOUT:   %.loc59_28.2: ref %ControlFlow.dfc = temporary %.loc59_28.1, %MyResult.as.Try.impl.Branch.call.loc59_28
// CHECK:STDOUT:   %int_1.loc59_28: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc59_28.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc59_28.3: <bound method> = bound_method %int_1.loc59_28, %impl.elem0.loc59_28.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143]
// CHECK:STDOUT:   %specific_fn.loc59_28.2: <specific function> = specific_function %impl.elem0.loc59_28.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc59_28.4: <bound method> = bound_method %int_1.loc59_28, %specific_fn.loc59_28.2 [concrete = constants.%bound_method.47f]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc59_28: init %u1 = call %bound_method.loc59_28.4(%int_1.loc59_28) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc59_28.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc59_28 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc59_28.4: %u1 = converted %int_1.loc59_28, %.loc59_28.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc59_28.5: ref %u1 = class_element_access %.loc59_28.2, element0
// CHECK:STDOUT:   %impl.elem0.loc59_28.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc59_28.5: <bound method> = bound_method %.loc59_28.4, %impl.elem0.loc59_28.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.b10]
// CHECK:STDOUT:   %specific_fn.loc59_28.3: <specific function> = specific_function %impl.elem0.loc59_28.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc59_28.6: <bound method> = bound_method %.loc59_28.4, %specific_fn.loc59_28.3 [concrete = constants.%bound_method.87c]
// CHECK:STDOUT:   %.loc59_28.6: %u1 = acquire_value %.loc59_28.5
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc59_28: init bool = call %bound_method.loc59_28.6(%.loc59_28.4, %.loc59_28.6)
// CHECK:STDOUT:   %.loc59_28.7: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc59_28
// CHECK:STDOUT:   %.loc59_28.8: bool = converted %UInt.as.EqWith.impl.Equal.call.loc59_28, %.loc59_28.7
// CHECK:STDOUT:   if %.loc59_28.8 br !.loc59_28.1 else br !.loc59_28.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc59_28.1:
// CHECK:STDOUT:   %.loc59_28.9: ref %.fbf = class_element_access %.loc59_28.2, element1
// CHECK:STDOUT:   %.loc59_28.10: ref %tuple.type.294 = class_element_access %.loc59_28.9, element1
// CHECK:STDOUT:   %tuple.elem0.loc59_28.1: ref %i32 = tuple_access %.loc59_28.10, element0
// CHECK:STDOUT:   %.loc59_28.11: %i32 = acquire_value %tuple.elem0.loc59_28.1
// CHECK:STDOUT:   %Try.facet.loc59_28: %Try.type = facet_value constants.%MyResult.0b0, (constants.%Try.impl_witness.a62) [concrete = constants.%Try.facet.d13]
// CHECK:STDOUT:   %.loc59_28.12: %Try.type = converted constants.%MyResult.0b0, %Try.facet.loc59_28 [concrete = constants.%Try.facet.d13]
// CHECK:STDOUT:   %impl.elem3.loc59_28: %.d6a = impl_witness_access constants.%Try.impl_witness.a62, element3 [concrete = constants.%MyResult.as.Try.impl.FromBreak.50d]
// CHECK:STDOUT:   %specific_fn.loc59_28.4: <specific function> = specific_function %impl.elem3.loc59_28, @MyResult.as.Try.impl.FromBreak(constants.%i32, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   %.loc58_38.1: ref %MyResult.0b0 = splice_block %return.param {}
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.call.loc59_28: init %MyResult.0b0 to %.loc58_38.1 = call %specific_fn.loc59_28.4(%.loc59_28.11)
// CHECK:STDOUT:   %Destroy.facet.loc59_28.1: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc59_28.13: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc59_28.1 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %Destroy.facet.loc59_28.2: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc59_28.14: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc59_28.2 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc59_28.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc59_28.2)
// CHECK:STDOUT:   %Destroy.facet.loc59_27.1: %Destroy.type = facet_value constants.%MyResult.0b0, (constants.%DestroyImpl.impl_witness.49d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %.loc59_27.4: %Destroy.type = converted constants.%MyResult.0b0, %Destroy.facet.loc59_27.1 [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %Destroy.facet.loc59_27.2: %Destroy.type = facet_value constants.%MyResult.0b0, (constants.%DestroyImpl.impl_witness.49d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %.loc59_27.5: %Destroy.type = converted constants.%MyResult.0b0, %Destroy.facet.loc59_27.2 [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc59_27.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc59_27.2)
// CHECK:STDOUT:   %Destroy.facet.loc59_3.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc59_3.1: %Destroy.type = converted constants.%i32, %Destroy.facet.loc59_3.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc59_3.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc59_3.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc59_3.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc59_3.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%t.var)
// CHECK:STDOUT:   return %MyResult.as.Try.impl.FromBreak.call.loc59_28 to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc59_28.2:
// CHECK:STDOUT:   %.loc59_28.15: ref %.fbf = class_element_access %.loc59_28.2, element1
// CHECK:STDOUT:   %.loc59_28.16: ref %tuple.type.294 = class_element_access %.loc59_28.15, element0
// CHECK:STDOUT:   %tuple.elem0.loc59_28.2: ref %i32 = tuple_access %.loc59_28.16, element0
// CHECK:STDOUT:   %.loc59_28.17: %i32 = acquire_value %tuple.elem0.loc59_28.2
// CHECK:STDOUT:   %.loc59_29.1: ref %MyResult.0b0 = temporary_storage
// CHECK:STDOUT:   %Open.call.loc59_29: init %MyResult.0b0 to %.loc59_29.1 = call %Open.ref.loc59_16(%.loc59_28.17)
// CHECK:STDOUT:   %.loc59_29.2: ref %MyResult.0b0 = temporary %.loc59_29.1, %Open.call.loc59_29
// CHECK:STDOUT:   %impl.elem2.loc59_30: %.6f2 = impl_witness_access constants.%Try.impl_witness.a62, element2 [concrete = constants.%MyResult.as.Try.impl.Branch.aa7]
// CHECK:STDOUT:   %bound_method.loc59_30.1: <bound method> = bound_method %.loc59_29.2, %impl.elem2.loc59_30
// CHECK:STDOUT:   %specific_fn.loc59_30.1: <specific function> = specific_function %impl.elem2.loc59_30, @MyResult.as.Try.impl.Branch(constants.%i32, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.Branch.specific_fn]
// CHECK:STDOUT:   %bound_method.loc59_30.2: <bound method> = bound_method %.loc59_29.2, %specific_fn.loc59_30.1
// CHECK:STDOUT:   %.loc59_30.1: ref %ControlFlow.dfc = temporary_storage
// CHECK:STDOUT:   %.loc59_29.3: %MyResult.0b0 = acquire_value %.loc59_29.2
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.call.loc59_30: init %ControlFlow.dfc to %.loc59_30.1 = call %bound_method.loc59_30.2(%.loc59_29.3)
// CHECK:STDOUT:   %.loc59_30.2: ref %ControlFlow.dfc = temporary %.loc59_30.1, %MyResult.as.Try.impl.Branch.call.loc59_30
// CHECK:STDOUT:   %int_1.loc59_30: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc59_30.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc59_30.3: <bound method> = bound_method %int_1.loc59_30, %impl.elem0.loc59_30.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143]
// CHECK:STDOUT:   %specific_fn.loc59_30.2: <specific function> = specific_function %impl.elem0.loc59_30.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc59_30.4: <bound method> = bound_method %int_1.loc59_30, %specific_fn.loc59_30.2 [concrete = constants.%bound_method.47f]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc59_30: init %u1 = call %bound_method.loc59_30.4(%int_1.loc59_30) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc59_30.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc59_30 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc59_30.4: %u1 = converted %int_1.loc59_30, %.loc59_30.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc59_30.5: ref %u1 = class_element_access %.loc59_30.2, element0
// CHECK:STDOUT:   %impl.elem0.loc59_30.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc59_30.5: <bound method> = bound_method %.loc59_30.4, %impl.elem0.loc59_30.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.b10]
// CHECK:STDOUT:   %specific_fn.loc59_30.3: <specific function> = specific_function %impl.elem0.loc59_30.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc59_30.6: <bound method> = bound_method %.loc59_30.4, %specific_fn.loc59_30.3 [concrete = constants.%bound_method.87c]
// CHECK:STDOUT:   %.loc59_30.6: %u1 = acquire_value %.loc59_30.5
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc59_30: init bool = call %bound_method.loc59_30.6(%.loc59_30.4, %.loc59_30.6)
// CHECK:STDOUT:   %.loc59_30.7: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc59_30
// CHECK:STDOUT:   %.loc59_30.8: bool = converted %UInt.as.EqWith.impl.Equal.call.loc59_30, %.loc59_30.7
// CHECK:STDOUT:   if %.loc59_30.8 br !.loc59_30.1 else br !.loc59_30.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc59_30.1:
// CHECK:STDOUT:   %.loc59_30.9: ref %.fbf = class_element_access %.loc59_30.2, element1
// CHECK:STDOUT:   %.loc59_30.10: ref %tuple.type.294 = class_element_access %.loc59_30.9, element1
// CHECK:STDOUT:   %tuple.elem0.loc59_30.1: ref %i32 = tuple_access %.loc59_30.10, element0
// CHECK:STDOUT:   %.loc59_30.11: %i32 = acquire_value %tuple.elem0.loc59_30.1
// CHECK:STDOUT:   %Try.facet.loc59_30: %Try.type = facet_value constants.%MyResult.0b0, (constants.%Try.impl_witness.a62) [concrete = constants.%Try.facet.d13]
// CHECK:STDOUT:   %.loc59_30.12: %Try.type = converted constants.%MyResult.0b0, %Try.facet.loc59_30 [concrete = constants.%Try.facet.d13]
// CHECK:STDOUT:   %impl.elem3.loc59_30: %.d6a = impl_witness_access constants.%Try.impl_witness.a62, element3 [concrete = constants.%MyResult.as.Try.impl.FromBreak.50d]
// CHECK:STDOUT:   %specific_fn.loc59_30.4: <specific function> = specific_function %impl.elem3.loc59_30, @MyResult.as.Try.impl.FromBreak(constants.%i32, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   %.loc58_38.2: ref %MyResult.0b0 = splice_block %return.param {}
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.call.loc59_30: init %MyResult.0b0 to %.loc58_38.2 = call %specific_fn.loc59_30.4(%.loc59_30.11)
// CHECK:STDOUT:   %Destroy.facet.loc59_30.1: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc59_30.13: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc59_30.1 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %Destroy.facet.loc59_30.2: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc59_30.14: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc59_30.2 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc59_30.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%.loc59_30.2)
// CHECK:STDOUT:   %Destroy.facet.loc59_29.1: %Destroy.type = facet_value constants.%MyResult.0b0, (constants.%DestroyImpl.impl_witness.49d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %.loc59_29.4: %Destroy.type = converted constants.%MyResult.0b0, %Destroy.facet.loc59_29.1 [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %Destroy.facet.loc59_29.2: %Destroy.type = facet_value constants.%MyResult.0b0, (constants.%DestroyImpl.impl_witness.49d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %.loc59_29.5: %Destroy.type = converted constants.%MyResult.0b0, %Destroy.facet.loc59_29.2 [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc59_29.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.5(%.loc59_29.2)
// CHECK:STDOUT:   %Destroy.facet.loc59_28.3: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc59_28.18: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc59_28.3 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %Destroy.facet.loc59_28.4: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc59_28.19: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc59_28.4 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc59_28.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.6(%.loc59_28.2)
// CHECK:STDOUT:   %Destroy.facet.loc59_27.3: %Destroy.type = facet_value constants.%MyResult.0b0, (constants.%DestroyImpl.impl_witness.49d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %.loc59_27.6: %Destroy.type = converted constants.%MyResult.0b0, %Destroy.facet.loc59_27.3 [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %Destroy.facet.loc59_27.4: %Destroy.type = facet_value constants.%MyResult.0b0, (constants.%DestroyImpl.impl_witness.49d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %.loc59_27.7: %Destroy.type = converted constants.%MyResult.0b0, %Destroy.facet.loc59_27.4 [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc59_27.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.7(%.loc59_27.2)
// CHECK:STDOUT:   %Destroy.facet.loc59_3.3: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc59_3.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc59_3.3 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc59_3.4: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc59_3.4: %Destroy.type = converted constants.%i32, %Destroy.facet.loc59_3.4 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc59_3.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.8(%t.var)
// CHECK:STDOUT:   return %MyResult.as.Try.impl.FromBreak.call.loc59_30 to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc59_30.2:
// CHECK:STDOUT:   %.loc59_30.15: ref %.fbf = class_element_access %.loc59_30.2, element1
// CHECK:STDOUT:   %.loc59_30.16: ref %tuple.type.294 = class_element_access %.loc59_30.15, element0
// CHECK:STDOUT:   %tuple.elem0.loc59_30.2: ref %i32 = tuple_access %.loc59_30.16, element0
// CHECK:STDOUT:   %.loc59_30.17: %i32 = acquire_value %tuple.elem0.loc59_30.2
// CHECK:STDOUT:   %impl.elem0.loc59_30.3: %.2b9 = impl_witness_access constants.%Copy.impl_witness.8af, element0 [concrete = constants.%Int.as.Copy.impl.Op.cae]
// CHECK:STDOUT:   %bound_method.loc59_30.7: <bound method> = bound_method %.loc59_30.17, %impl.elem0.loc59_30.3
// CHECK:STDOUT:   %specific_fn.loc59_30.5: <specific function> = specific_function %impl.elem0.loc59_30.3, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc59_30.8: <bound method> = bound_method %.loc59_30.17, %specific_fn.loc59_30.5
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc59_30.8(%.loc59_30.17)
// CHECK:STDOUT:   assign %t.var, %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:   %i32.loc59: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %t: ref %i32 = wrapper_binding t, %t.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %t.patt: %pattern_type.d94 = ref_binding_pattern t [concrete = constants.%t.patt.41d]
// CHECK:STDOUT:     %t.var_patt: %pattern_type.d94 = var_pattern %t.patt [concrete = constants.%t.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %MyResult.ref.loc60: %MyResult.type = name_ref MyResult, file.%MyResult.decl [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:   %i32.loc60_19: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %i32.loc60_24: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %MyResult.loc60: type = class_type @MyResult, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.0b0]
// CHECK:STDOUT:   %.loc60_28: %MyResult.Success.type.f75 = specific_constant generated.%MyResult.Success.decl, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Success.aac]
// CHECK:STDOUT:   %Success.ref: %MyResult.Success.type.f75 = name_ref Success, %.loc60_28 [concrete = constants.%MyResult.Success.aac]
// CHECK:STDOUT:   %t.ref: ref %i32 = name_ref t, %t
// CHECK:STDOUT:   %MyResult.Success.specific_fn: <specific function> = specific_function %Success.ref, @MyResult.Success(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Success.specific_fn]
// CHECK:STDOUT:   %.loc58_38.3: ref %MyResult.0b0 = splice_block %return.param {}
// CHECK:STDOUT:   %.loc60_37: %i32 = acquire_value %t.ref
// CHECK:STDOUT:   %MyResult.Success.call: init %MyResult.0b0 to %.loc58_38.3 = call %MyResult.Success.specific_fn(%.loc60_37)
// CHECK:STDOUT:   %Destroy.facet.loc59_30.3: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc59_30.18: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc59_30.3 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %Destroy.facet.loc59_30.4: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc59_30.19: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc59_30.4 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc59_30.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.9(%.loc59_30.2)
// CHECK:STDOUT:   %Destroy.facet.loc59_29.3: %Destroy.type = facet_value constants.%MyResult.0b0, (constants.%DestroyImpl.impl_witness.49d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %.loc59_29.6: %Destroy.type = converted constants.%MyResult.0b0, %Destroy.facet.loc59_29.3 [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %Destroy.facet.loc59_29.4: %Destroy.type = facet_value constants.%MyResult.0b0, (constants.%DestroyImpl.impl_witness.49d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %.loc59_29.7: %Destroy.type = converted constants.%MyResult.0b0, %Destroy.facet.loc59_29.4 [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc59_29.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.10(%.loc59_29.2)
// CHECK:STDOUT:   %Destroy.facet.loc59_28.5: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc59_28.20: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc59_28.5 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %Destroy.facet.loc59_28.6: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc59_28.21: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc59_28.6 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc59_28.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.11(%.loc59_28.2)
// CHECK:STDOUT:   %Destroy.facet.loc59_27.5: %Destroy.type = facet_value constants.%MyResult.0b0, (constants.%DestroyImpl.impl_witness.49d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %.loc59_27.8: %Destroy.type = converted constants.%MyResult.0b0, %Destroy.facet.loc59_27.5 [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %Destroy.facet.loc59_27.6: %Destroy.type = facet_value constants.%MyResult.0b0, (constants.%DestroyImpl.impl_witness.49d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %.loc59_27.9: %Destroy.type = converted constants.%MyResult.0b0, %Destroy.facet.loc59_27.6 [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc59_27.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.12(%.loc59_27.2)
// CHECK:STDOUT:   %Destroy.facet.loc59_3.5: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc59_3.5: %Destroy.type = converted constants.%i32, %Destroy.facet.loc59_3.5 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc59_3.6: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc59_3.6: %Destroy.type = converted constants.%i32, %Destroy.facet.loc59_3.6 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc59_3.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.13(%t.var)
// CHECK:STDOUT:   return %MyResult.Success.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Argument(%n.param: %i32) -> out %return.param: %MyResult.0b0 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %v.var: ref %i32 = var_storage %v.var_patt
// CHECK:STDOUT:   %Callee.ref: %Callee.type = name_ref Callee, file.%Callee.decl [concrete = constants.%Callee]
// CHECK:STDOUT:   %n.ref.loc66_23: %i32 = name_ref n, %n
// CHECK:STDOUT:   %Open.ref: %Open.type = name_ref Open, file.%Open.decl [concrete = constants.%Open]
// CHECK:STDOUT:   %n.ref.loc66_31: %i32 = name_ref n, %n
// CHECK:STDOUT:   %.loc66_32.1: ref %MyResult.0b0 = temporary_storage
// CHECK:STDOUT:   %Open.call: init %MyResult.0b0 to %.loc66_32.1 = call %Open.ref(%n.ref.loc66_31)
// CHECK:STDOUT:   %.loc66_32.2: ref %MyResult.0b0 = temporary %.loc66_32.1, %Open.call
// CHECK:STDOUT:   %impl.elem2: %.6f2 = impl_witness_access constants.%Try.impl_witness.a62, element2 [concrete = constants.%MyResult.as.Try.impl.Branch.aa7]
// CHECK:STDOUT:   %bound_method.loc66_33.1: <bound method> = bound_method %.loc66_32.2, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc66_33.1: <specific function> = specific_function %impl.elem2, @MyResult.as.Try.impl.Branch(constants.%i32, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.Branch.specific_fn]
// CHECK:STDOUT:   %bound_method.loc66_33.2: <bound method> = bound_method %.loc66_32.2, %specific_fn.loc66_33.1
// CHECK:STDOUT:   %.loc66_33.1: ref %ControlFlow.dfc = temporary_storage
// CHECK:STDOUT:   %.loc66_32.3: %MyResult.0b0 = acquire_value %.loc66_32.2
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.call: init %ControlFlow.dfc to %.loc66_33.1 = call %bound_method.loc66_33.2(%.loc66_32.3)
// CHECK:STDOUT:   %.loc66_33.2: ref %ControlFlow.dfc = temporary %.loc66_33.1, %MyResult.as.Try.impl.Branch.call
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc66_33.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc66_33.3: <bound method> = bound_method %int_1, %impl.elem0.loc66_33.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143]
// CHECK:STDOUT:   %specific_fn.loc66_33.2: <specific function> = specific_function %impl.elem0.loc66_33.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc66_33.4: <bound method> = bound_method %int_1, %specific_fn.loc66_33.2 [concrete = constants.%bound_method.47f]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u1 = call %bound_method.loc66_33.4(%int_1) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc66_33.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc66_33.4: %u1 = converted %int_1, %.loc66_33.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc66_33.5: ref %u1 = class_element_access %.loc66_33.2, element0
// CHECK:STDOUT:   %impl.elem0.loc66_33.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc66_33.5: <bound method> = bound_method %.loc66_33.4, %impl.elem0.loc66_33.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.b10]
// CHECK:STDOUT:   %specific_fn.loc66_33.3: <specific function> = specific_function %impl.elem0.loc66_33.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc66_33.6: <bound method> = bound_method %.loc66_33.4, %specific_fn.loc66_33.3 [concrete = constants.%bound_method.87c]
// CHECK:STDOUT:   %.loc66_33.6: %u1 = acquire_value %.loc66_33.5
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc66_33.6(%.loc66_33.4, %.loc66_33.6)
// CHECK:STDOUT:   %.loc66_33.7: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc66_33.8: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc66_33.7
// CHECK:STDOUT:   if %.loc66_33.8 br !.loc66_33.1 else br !.loc66_33.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc66_33.1:
// CHECK:STDOUT:   %.loc66_33.9: ref %.fbf = class_element_access %.loc66_33.2, element1
// CHECK:STDOUT:   %.loc66_33.10: ref %tuple.type.294 = class_element_access %.loc66_33.9, element1
// CHECK:STDOUT:   %tuple.elem0.loc66_33.1: ref %i32 = tuple_access %.loc66_33.10, element0
// CHECK:STDOUT:   %.loc66_33.11: %i32 = acquire_value %tuple.elem0.loc66_33.1
// CHECK:STDOUT:   %Try.facet: %Try.type = facet_value constants.%MyResult.0b0, (constants.%Try.impl_witness.a62) [concrete = constants.%Try.facet.d13]
// CHECK:STDOUT:   %.loc66_33.12: %Try.type = converted constants.%MyResult.0b0, %Try.facet [concrete = constants.%Try.facet.d13]
// CHECK:STDOUT:   %impl.elem3: %.d6a = impl_witness_access constants.%Try.impl_witness.a62, element3 [concrete = constants.%MyResult.as.Try.impl.FromBreak.50d]
// CHECK:STDOUT:   %specific_fn.loc66_33.4: <specific function> = specific_function %impl.elem3, @MyResult.as.Try.impl.FromBreak(constants.%i32, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   %.loc65_41.1: ref %MyResult.0b0 = splice_block %return.param {}
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.call: init %MyResult.0b0 to %.loc65_41.1 = call %specific_fn.loc66_33.4(%.loc66_33.11)
// CHECK:STDOUT:   %Destroy.facet.loc66_33.1: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc66_33.13: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc66_33.1 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %Destroy.facet.loc66_33.2: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc66_33.14: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc66_33.2 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc66_33.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc66_33.2)
// CHECK:STDOUT:   %Destroy.facet.loc66_32.1: %Destroy.type = facet_value constants.%MyResult.0b0, (constants.%DestroyImpl.impl_witness.49d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %.loc66_32.4: %Destroy.type = converted constants.%MyResult.0b0, %Destroy.facet.loc66_32.1 [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %Destroy.facet.loc66_32.2: %Destroy.type = facet_value constants.%MyResult.0b0, (constants.%DestroyImpl.impl_witness.49d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %.loc66_32.5: %Destroy.type = converted constants.%MyResult.0b0, %Destroy.facet.loc66_32.2 [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc66_32.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc66_32.2)
// CHECK:STDOUT:   %Destroy.facet.loc66_3.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc66_3.1: %Destroy.type = converted constants.%i32, %Destroy.facet.loc66_3.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc66_3.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc66_3.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc66_3.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc66_3.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%v.var)
// CHECK:STDOUT:   return %MyResult.as.Try.impl.FromBreak.call to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc66_33.2:
// CHECK:STDOUT:   %.loc66_33.15: ref %.fbf = class_element_access %.loc66_33.2, element1
// CHECK:STDOUT:   %.loc66_33.16: ref %tuple.type.294 = class_element_access %.loc66_33.15, element0
// CHECK:STDOUT:   %tuple.elem0.loc66_33.2: ref %i32 = tuple_access %.loc66_33.16, element0
// CHECK:STDOUT:   %.loc66_33.17: %i32 = acquire_value %tuple.elem0.loc66_33.2
// CHECK:STDOUT:   %Callee.call: init %i32 = call %Callee.ref(%n.ref.loc66_23, %.loc66_33.17)
// CHECK:STDOUT:   assign %v.var, %Callee.call
// CHECK:STDOUT:   %i32.loc66: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %v: ref %i32 = wrapper_binding v, %v.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %v.patt: %pattern_type.d94 = ref_binding_pattern v [concrete = constants.%v.patt.1f6]
// CHECK:STDOUT:     %v.var_patt: %pattern_type.d94 = var_pattern %v.patt [concrete = constants.%v.var_patt.afe]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %MyResult.ref.loc67: %MyResult.type = name_ref MyResult, file.%MyResult.decl [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:   %i32.loc67_19: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %i32.loc67_24: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %MyResult.loc67: type = class_type @MyResult, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.0b0]
// CHECK:STDOUT:   %.loc67_28: %MyResult.Success.type.f75 = specific_constant generated.%MyResult.Success.decl, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Success.aac]
// CHECK:STDOUT:   %Success.ref: %MyResult.Success.type.f75 = name_ref Success, %.loc67_28 [concrete = constants.%MyResult.Success.aac]
// CHECK:STDOUT:   %v.ref: ref %i32 = name_ref v, %v
// CHECK:STDOUT:   %MyResult.Success.specific_fn: <specific function> = specific_function %Success.ref, @MyResult.Success(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Success.specific_fn]
// CHECK:STDOUT:   %.loc65_41.2: ref %MyResult.0b0 = splice_block %return.param {}
// CHECK:STDOUT:   %.loc67_37: %i32 = acquire_value %v.ref
// CHECK:STDOUT:   %MyResult.Success.call: init %MyResult.0b0 to %.loc65_41.2 = call %MyResult.Success.specific_fn(%.loc67_37)
// CHECK:STDOUT:   %Destroy.facet.loc66_33.3: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc66_33.18: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc66_33.3 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %Destroy.facet.loc66_33.4: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc66_33.19: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc66_33.4 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc66_33.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%.loc66_33.2)
// CHECK:STDOUT:   %Destroy.facet.loc66_32.3: %Destroy.type = facet_value constants.%MyResult.0b0, (constants.%DestroyImpl.impl_witness.49d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %.loc66_32.6: %Destroy.type = converted constants.%MyResult.0b0, %Destroy.facet.loc66_32.3 [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %Destroy.facet.loc66_32.4: %Destroy.type = facet_value constants.%MyResult.0b0, (constants.%DestroyImpl.impl_witness.49d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %.loc66_32.7: %Destroy.type = converted constants.%MyResult.0b0, %Destroy.facet.loc66_32.4 [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc66_32.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.5(%.loc66_32.2)
// CHECK:STDOUT:   %Destroy.facet.loc66_3.3: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc66_3.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc66_3.3 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc66_3.4: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc66_3.4: %Destroy.type = converted constants.%i32, %Destroy.facet.loc66_3.4 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc66_3.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.6(%v.var)
// CHECK:STDOUT:   return %MyResult.Success.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @InArm(%r.param: %MyResult.0b0) -> out %return.param: %MyResult.0b0 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %r.ref: %MyResult.0b0 = name_ref r, %r
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %v.patt: %pattern_type.d94 = value_binding_pattern v [concrete = constants.%v.patt.20f]
// CHECK:STDOUT:     %.loc76_20: %pattern_type.6e0 = tuple_pattern (%v.patt) [concrete = constants.%.d4d]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_0.loc76: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc76_27.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc76_27.1: <bound method> = bound_method %int_0.loc76, %impl.elem0.loc76_27.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.837]
// CHECK:STDOUT:   %specific_fn.loc76_27.1: <specific function> = specific_function %impl.elem0.loc76_27.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc76_27.2: <bound method> = bound_method %int_0.loc76, %specific_fn.loc76_27.1 [concrete = constants.%bound_method.ff6]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc76: init %u1 = call %bound_method.loc76_27.2(%int_0.loc76) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc76_27.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc76 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc76_27.2: %u1 = converted %int_0.loc76, %.loc76_27.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc76_27.3: ref %u1 = class_element_access %r.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc76_27.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc76_27.3: <bound method> = bound_method %.loc76_27.2, %impl.elem0.loc76_27.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.916]
// CHECK:STDOUT:   %specific_fn.loc76_27.2: <specific function> = specific_function %impl.elem0.loc76_27.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc76_27.4: <bound method> = bound_method %.loc76_27.2, %specific_fn.loc76_27.2 [concrete = constants.%bound_method.cee]
// CHECK:STDOUT:   %.loc76_27.4: %u1 = acquire_value %.loc76_27.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc76: init bool = call %bound_method.loc76_27.4(%.loc76_27.2, %.loc76_27.4)
// CHECK:STDOUT:   %.loc76_27.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc76
// CHECK:STDOUT:   %.loc76_27.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc76, %.loc76_27.5
// CHECK:STDOUT:   if %.loc76_27.6 br !match.case.then.loc76 else br !match.case.else.loc76
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc76:
// CHECK:STDOUT:   %.loc76_27.7: ref %.145 = class_element_access %r.ref, element1
// CHECK:STDOUT:   %.loc76_27.8: ref %tuple.type.294 = class_element_access %.loc76_27.7, element0
// CHECK:STDOUT:   %tuple.elem0.loc76: ref %i32 = tuple_access %.loc76_27.8, element0
// CHECK:STDOUT:   %.loc76_27.9: %i32 = acquire_value %tuple.elem0.loc76
// CHECK:STDOUT:   %i32.loc76: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %v: %i32 = wrapper_binding v, %.loc76_27.9
// CHECK:STDOUT:   %w.var: ref %i32 = var_storage %w.var_patt
// CHECK:STDOUT:   %Open.ref: %Open.type = name_ref Open, file.%Open.decl [concrete = constants.%Open]
// CHECK:STDOUT:   %v.ref: %i32 = name_ref v, %v
// CHECK:STDOUT:   %.loc77_26.1: ref %MyResult.0b0 = temporary_storage
// CHECK:STDOUT:   %Open.call: init %MyResult.0b0 to %.loc77_26.1 = call %Open.ref(%v.ref)
// CHECK:STDOUT:   %.loc77_26.2: ref %MyResult.0b0 = temporary %.loc77_26.1, %Open.call
// CHECK:STDOUT:   %impl.elem2: %.6f2 = impl_witness_access constants.%Try.impl_witness.a62, element2 [concrete = constants.%MyResult.as.Try.impl.Branch.aa7]
// CHECK:STDOUT:   %bound_method.loc77_27.1: <bound method> = bound_method %.loc77_26.2, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc77_27.1: <specific function> = specific_function %impl.elem2, @MyResult.as.Try.impl.Branch(constants.%i32, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.Branch.specific_fn]
// CHECK:STDOUT:   %bound_method.loc77_27.2: <bound method> = bound_method %.loc77_26.2, %specific_fn.loc77_27.1
// CHECK:STDOUT:   %.loc77_27.1: ref %ControlFlow.dfc = temporary_storage
// CHECK:STDOUT:   %.loc77_26.3: %MyResult.0b0 = acquire_value %.loc77_26.2
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.call: init %ControlFlow.dfc to %.loc77_27.1 = call %bound_method.loc77_27.2(%.loc77_26.3)
// CHECK:STDOUT:   %.loc77_27.2: ref %ControlFlow.dfc = temporary %.loc77_27.1, %MyResult.as.Try.impl.Branch.call
// CHECK:STDOUT:   %int_1.loc77: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc77_27.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc77_27.3: <bound method> = bound_method %int_1.loc77, %impl.elem0.loc77_27.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143]
// CHECK:STDOUT:   %specific_fn.loc77_27.2: <specific function> = specific_function %impl.elem0.loc77_27.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc77_27.4: <bound method> = bound_method %int_1.loc77, %specific_fn.loc77_27.2 [concrete = constants.%bound_method.47f]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc77: init %u1 = call %bound_method.loc77_27.4(%int_1.loc77) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc77_27.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc77 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc77_27.4: %u1 = converted %int_1.loc77, %.loc77_27.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc77_27.5: ref %u1 = class_element_access %.loc77_27.2, element0
// CHECK:STDOUT:   %impl.elem0.loc77_27.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc77_27.5: <bound method> = bound_method %.loc77_27.4, %impl.elem0.loc77_27.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.b10]
// CHECK:STDOUT:   %specific_fn.loc77_27.3: <specific function> = specific_function %impl.elem0.loc77_27.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc77_27.6: <bound method> = bound_method %.loc77_27.4, %specific_fn.loc77_27.3 [concrete = constants.%bound_method.87c]
// CHECK:STDOUT:   %.loc77_27.6: %u1 = acquire_value %.loc77_27.5
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc77: init bool = call %bound_method.loc77_27.6(%.loc77_27.4, %.loc77_27.6)
// CHECK:STDOUT:   %.loc77_27.7: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc77
// CHECK:STDOUT:   %.loc77_27.8: bool = converted %UInt.as.EqWith.impl.Equal.call.loc77, %.loc77_27.7
// CHECK:STDOUT:   if %.loc77_27.8 br !.loc77_27.1 else br !.loc77_27.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc77_27.1:
// CHECK:STDOUT:   %.loc77_27.9: ref %.fbf = class_element_access %.loc77_27.2, element1
// CHECK:STDOUT:   %.loc77_27.10: ref %tuple.type.294 = class_element_access %.loc77_27.9, element1
// CHECK:STDOUT:   %tuple.elem0.loc77_27.1: ref %i32 = tuple_access %.loc77_27.10, element0
// CHECK:STDOUT:   %.loc77_27.11: %i32 = acquire_value %tuple.elem0.loc77_27.1
// CHECK:STDOUT:   %Try.facet: %Try.type = facet_value constants.%MyResult.0b0, (constants.%Try.impl_witness.a62) [concrete = constants.%Try.facet.d13]
// CHECK:STDOUT:   %.loc77_27.12: %Try.type = converted constants.%MyResult.0b0, %Try.facet [concrete = constants.%Try.facet.d13]
// CHECK:STDOUT:   %impl.elem3: %.d6a = impl_witness_access constants.%Try.impl_witness.a62, element3 [concrete = constants.%MyResult.as.Try.impl.FromBreak.50d]
// CHECK:STDOUT:   %specific_fn.loc77_27.4: <specific function> = specific_function %impl.elem3, @MyResult.as.Try.impl.FromBreak(constants.%i32, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   %.loc74_53.1: ref %MyResult.0b0 = splice_block %return.param {}
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.call: init %MyResult.0b0 to %.loc74_53.1 = call %specific_fn.loc77_27.4(%.loc77_27.11)
// CHECK:STDOUT:   %Destroy.facet.loc77_27.1: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc77_27.13: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc77_27.1 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %Destroy.facet.loc77_27.2: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc77_27.14: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc77_27.2 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc77_27.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc77_27.2)
// CHECK:STDOUT:   %Destroy.facet.loc77_26.1: %Destroy.type = facet_value constants.%MyResult.0b0, (constants.%DestroyImpl.impl_witness.49d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %.loc77_26.4: %Destroy.type = converted constants.%MyResult.0b0, %Destroy.facet.loc77_26.1 [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %Destroy.facet.loc77_26.2: %Destroy.type = facet_value constants.%MyResult.0b0, (constants.%DestroyImpl.impl_witness.49d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %.loc77_26.5: %Destroy.type = converted constants.%MyResult.0b0, %Destroy.facet.loc77_26.2 [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc77_26.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc77_26.2)
// CHECK:STDOUT:   %Destroy.facet.loc77_7.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc77_7.1: %Destroy.type = converted constants.%i32, %Destroy.facet.loc77_7.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc77_7.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc77_7.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc77_7.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc77_7.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%w.var)
// CHECK:STDOUT:   return %MyResult.as.Try.impl.FromBreak.call to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc77_27.2:
// CHECK:STDOUT:   %.loc77_27.15: ref %.fbf = class_element_access %.loc77_27.2, element1
// CHECK:STDOUT:   %.loc77_27.16: ref %tuple.type.294 = class_element_access %.loc77_27.15, element0
// CHECK:STDOUT:   %tuple.elem0.loc77_27.2: ref %i32 = tuple_access %.loc77_27.16, element0
// CHECK:STDOUT:   %.loc77_27.17: %i32 = acquire_value %tuple.elem0.loc77_27.2
// CHECK:STDOUT:   %impl.elem0.loc77_27.3: %.2b9 = impl_witness_access constants.%Copy.impl_witness.8af, element0 [concrete = constants.%Int.as.Copy.impl.Op.cae]
// CHECK:STDOUT:   %bound_method.loc77_27.7: <bound method> = bound_method %.loc77_27.17, %impl.elem0.loc77_27.3
// CHECK:STDOUT:   %specific_fn.loc77_27.5: <specific function> = specific_function %impl.elem0.loc77_27.3, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc77_27.8: <bound method> = bound_method %.loc77_27.17, %specific_fn.loc77_27.5
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc77_27.8(%.loc77_27.17)
// CHECK:STDOUT:   assign %w.var, %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:   %i32.loc77: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %w: ref %i32 = wrapper_binding w, %w.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %w.patt: %pattern_type.d94 = ref_binding_pattern w [concrete = constants.%w.patt]
// CHECK:STDOUT:     %w.var_patt: %pattern_type.d94 = var_pattern %w.patt [concrete = constants.%w.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %MyResult.ref.loc78: %MyResult.type = name_ref MyResult, file.%MyResult.decl [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:   %i32.loc78_23: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %i32.loc78_28: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %MyResult.loc78: type = class_type @MyResult, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.0b0]
// CHECK:STDOUT:   %.loc78_32: %MyResult.Success.type.f75 = specific_constant generated.%MyResult.Success.decl, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Success.aac]
// CHECK:STDOUT:   %Success.ref: %MyResult.Success.type.f75 = name_ref Success, %.loc78_32 [concrete = constants.%MyResult.Success.aac]
// CHECK:STDOUT:   %w.ref: ref %i32 = name_ref w, %w
// CHECK:STDOUT:   %MyResult.Success.specific_fn: <specific function> = specific_function %Success.ref, @MyResult.Success(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Success.specific_fn]
// CHECK:STDOUT:   %.loc74_53.2: ref %MyResult.0b0 = splice_block %return.param {}
// CHECK:STDOUT:   %.loc78_41: %i32 = acquire_value %w.ref
// CHECK:STDOUT:   %MyResult.Success.call: init %MyResult.0b0 to %.loc74_53.2 = call %MyResult.Success.specific_fn(%.loc78_41)
// CHECK:STDOUT:   %Destroy.facet.loc77_27.3: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc77_27.18: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc77_27.3 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %Destroy.facet.loc77_27.4: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc77_27.19: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc77_27.4 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc77_27.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%.loc77_27.2)
// CHECK:STDOUT:   %Destroy.facet.loc77_26.3: %Destroy.type = facet_value constants.%MyResult.0b0, (constants.%DestroyImpl.impl_witness.49d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %.loc77_26.6: %Destroy.type = converted constants.%MyResult.0b0, %Destroy.facet.loc77_26.3 [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %Destroy.facet.loc77_26.4: %Destroy.type = facet_value constants.%MyResult.0b0, (constants.%DestroyImpl.impl_witness.49d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %.loc77_26.7: %Destroy.type = converted constants.%MyResult.0b0, %Destroy.facet.loc77_26.4 [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc77_26.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.5(%.loc77_26.2)
// CHECK:STDOUT:   %Destroy.facet.loc77_7.3: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc77_7.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc77_7.3 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc77_7.4: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc77_7.4: %Destroy.type = converted constants.%i32, %Destroy.facet.loc77_7.4 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc77_7.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.6(%w.var)
// CHECK:STDOUT:   return %MyResult.Success.call to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc76:
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %e.patt: %pattern_type.d94 = value_binding_pattern e [concrete = constants.%e.patt.aa8]
// CHECK:STDOUT:     %.loc80_20: %pattern_type.6e0 = tuple_pattern (%e.patt) [concrete = constants.%.12f]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_1.loc80: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc80_27.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc80_27.1: <bound method> = bound_method %int_1.loc80, %impl.elem0.loc80_27.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143]
// CHECK:STDOUT:   %specific_fn.loc80_27.1: <specific function> = specific_function %impl.elem0.loc80_27.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc80_27.2: <bound method> = bound_method %int_1.loc80, %specific_fn.loc80_27.1 [concrete = constants.%bound_method.47f]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc80: init %u1 = call %bound_method.loc80_27.2(%int_1.loc80) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc80_27.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc80 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc80_27.2: %u1 = converted %int_1.loc80, %.loc80_27.1 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc80_27.3: ref %u1 = class_element_access %r.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc80_27.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc80_27.3: <bound method> = bound_method %.loc80_27.2, %impl.elem0.loc80_27.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.b10]
// CHECK:STDOUT:   %specific_fn.loc80_27.2: <specific function> = specific_function %impl.elem0.loc80_27.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc80_27.4: <bound method> = bound_method %.loc80_27.2, %specific_fn.loc80_27.2 [concrete = constants.%bound_method.87c]
// CHECK:STDOUT:   %.loc80_27.4: %u1 = acquire_value %.loc80_27.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc80: init bool = call %bound_method.loc80_27.4(%.loc80_27.2, %.loc80_27.4)
// CHECK:STDOUT:   %.loc80_27.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc80
// CHECK:STDOUT:   %.loc80_27.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc80, %.loc80_27.5
// CHECK:STDOUT:   if %.loc80_27.6 br !match.case.then.loc80 else br !match.case.else.loc80
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc80:
// CHECK:STDOUT:   %.loc80_27.7: ref %.145 = class_element_access %r.ref, element1
// CHECK:STDOUT:   %.loc80_27.8: ref %tuple.type.294 = class_element_access %.loc80_27.7, element1
// CHECK:STDOUT:   %tuple.elem0.loc80: ref %i32 = tuple_access %.loc80_27.8, element0
// CHECK:STDOUT:   %.loc80_27.9: %i32 = acquire_value %tuple.elem0.loc80
// CHECK:STDOUT:   %i32.loc80_22: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %e: %i32 = wrapper_binding e, %.loc80_27.9
// CHECK:STDOUT:   %MyResult.ref.loc80: %MyResult.type = name_ref MyResult, file.%MyResult.decl [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:   %i32.loc80_48: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %i32.loc80_53: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %MyResult.loc80: type = class_type @MyResult, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.0b0]
// CHECK:STDOUT:   %.loc80_57: %MyResult.Failure.type.c63 = specific_constant generated.%MyResult.Failure.decl, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Failure.875]
// CHECK:STDOUT:   %Failure.ref.loc80: %MyResult.Failure.type.c63 = name_ref Failure, %.loc80_57 [concrete = constants.%MyResult.Failure.875]
// CHECK:STDOUT:   %e.ref: %i32 = name_ref e, %e
// CHECK:STDOUT:   %MyResult.Failure.specific_fn.loc80: <specific function> = specific_function %Failure.ref.loc80, @MyResult.Failure(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Failure.specific_fn.e7d]
// CHECK:STDOUT:   %.loc74_53.3: ref %MyResult.0b0 = splice_block %return.param {}
// CHECK:STDOUT:   %MyResult.Failure.call.loc80: init %MyResult.0b0 to %.loc74_53.3 = call %MyResult.Failure.specific_fn.loc80(%e.ref)
// CHECK:STDOUT:   return %MyResult.Failure.call.loc80 to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc80:
// CHECK:STDOUT:   br !match.done
// CHECK:STDOUT:
// CHECK:STDOUT: !match.done:
// CHECK:STDOUT:   %MyResult.ref.loc84: %MyResult.type = name_ref MyResult, file.%MyResult.decl [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:   %i32.loc84_19: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %i32.loc84_24: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %MyResult.loc84: type = class_type @MyResult, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.0b0]
// CHECK:STDOUT:   %.loc84_28: %MyResult.Failure.type.c63 = specific_constant generated.%MyResult.Failure.decl, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Failure.875]
// CHECK:STDOUT:   %Failure.ref.loc84: %MyResult.Failure.type.c63 = name_ref Failure, %.loc84_28 [concrete = constants.%MyResult.Failure.875]
// CHECK:STDOUT:   %int_0.loc84: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %MyResult.Failure.specific_fn.loc84: <specific function> = specific_function %Failure.ref.loc84, @MyResult.Failure(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Failure.specific_fn.e7d]
// CHECK:STDOUT:   %.loc74_53.4: ref %MyResult.0b0 = splice_block %return.param {}
// CHECK:STDOUT:   %impl.elem0.loc84: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc84_37.1: <bound method> = bound_method %int_0.loc84, %impl.elem0.loc84 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.762]
// CHECK:STDOUT:   %specific_fn.loc84: <specific function> = specific_function %impl.elem0.loc84, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc84_37.2: <bound method> = bound_method %int_0.loc84, %specific_fn.loc84 [concrete = constants.%bound_method.036]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc84: init %i32 = call %bound_method.loc84_37.2(%int_0.loc84) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc84_37.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc84 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc84_37.2: %i32 = converted %int_0.loc84, %.loc84_37.1 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %MyResult.Failure.call.loc84: init %MyResult.0b0 to %.loc74_53.4 = call %MyResult.Failure.specific_fn.loc84(%.loc84_37.2)
// CHECK:STDOUT:   return %MyResult.Failure.call.loc84 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @InIfExpr(%n.param: %i32, %c.param: bool) -> out %return.param: %MyResult.0b0 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %v.var: ref %i32 = var_storage %v.var_patt
// CHECK:STDOUT:   %c.ref: bool = name_ref c, %c
// CHECK:STDOUT:   if %c.ref br !if.expr.then else br !if.expr.else
// CHECK:STDOUT:
// CHECK:STDOUT: !if.expr.then:
// CHECK:STDOUT:   %Open.ref.loc94_26: %Open.type = name_ref Open, file.%Open.decl [concrete = constants.%Open]
// CHECK:STDOUT:   %n.ref.loc94_31: %i32 = name_ref n, %n
// CHECK:STDOUT:   %.loc94_32.1: ref %MyResult.0b0 = temporary_storage
// CHECK:STDOUT:   %Open.call.loc94_32: init %MyResult.0b0 to %.loc94_32.1 = call %Open.ref.loc94_26(%n.ref.loc94_31)
// CHECK:STDOUT:   %.loc94_32.2: ref %MyResult.0b0 = temporary %.loc94_32.1, %Open.call.loc94_32
// CHECK:STDOUT:   %impl.elem2.loc94_33: %.6f2 = impl_witness_access constants.%Try.impl_witness.a62, element2 [concrete = constants.%MyResult.as.Try.impl.Branch.aa7]
// CHECK:STDOUT:   %bound_method.loc94_33.1: <bound method> = bound_method %.loc94_32.2, %impl.elem2.loc94_33
// CHECK:STDOUT:   %specific_fn.loc94_33.1: <specific function> = specific_function %impl.elem2.loc94_33, @MyResult.as.Try.impl.Branch(constants.%i32, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.Branch.specific_fn]
// CHECK:STDOUT:   %bound_method.loc94_33.2: <bound method> = bound_method %.loc94_32.2, %specific_fn.loc94_33.1
// CHECK:STDOUT:   %.loc94_33.1: ref %ControlFlow.dfc = temporary_storage
// CHECK:STDOUT:   %.loc94_32.3: %MyResult.0b0 = acquire_value %.loc94_32.2
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.call.loc94_33: init %ControlFlow.dfc to %.loc94_33.1 = call %bound_method.loc94_33.2(%.loc94_32.3)
// CHECK:STDOUT:   %.loc94_33.2: ref %ControlFlow.dfc = temporary %.loc94_33.1, %MyResult.as.Try.impl.Branch.call.loc94_33
// CHECK:STDOUT:   %int_1.loc94_33: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc94_33.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc94_33.3: <bound method> = bound_method %int_1.loc94_33, %impl.elem0.loc94_33.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143]
// CHECK:STDOUT:   %specific_fn.loc94_33.2: <specific function> = specific_function %impl.elem0.loc94_33.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc94_33.4: <bound method> = bound_method %int_1.loc94_33, %specific_fn.loc94_33.2 [concrete = constants.%bound_method.47f]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc94_33: init %u1 = call %bound_method.loc94_33.4(%int_1.loc94_33) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc94_33.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc94_33 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc94_33.4: %u1 = converted %int_1.loc94_33, %.loc94_33.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc94_33.5: ref %u1 = class_element_access %.loc94_33.2, element0
// CHECK:STDOUT:   %impl.elem0.loc94_33.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc94_33.5: <bound method> = bound_method %.loc94_33.4, %impl.elem0.loc94_33.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.b10]
// CHECK:STDOUT:   %specific_fn.loc94_33.3: <specific function> = specific_function %impl.elem0.loc94_33.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc94_33.6: <bound method> = bound_method %.loc94_33.4, %specific_fn.loc94_33.3 [concrete = constants.%bound_method.87c]
// CHECK:STDOUT:   %.loc94_33.6: %u1 = acquire_value %.loc94_33.5
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc94_33: init bool = call %bound_method.loc94_33.6(%.loc94_33.4, %.loc94_33.6)
// CHECK:STDOUT:   %.loc94_33.7: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc94_33
// CHECK:STDOUT:   %.loc94_33.8: bool = converted %UInt.as.EqWith.impl.Equal.call.loc94_33, %.loc94_33.7
// CHECK:STDOUT:   if %.loc94_33.8 br !.loc94_33.1 else br !.loc94_33.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc94_33.1:
// CHECK:STDOUT:   %.loc94_33.9: ref %.fbf = class_element_access %.loc94_33.2, element1
// CHECK:STDOUT:   %.loc94_33.10: ref %tuple.type.294 = class_element_access %.loc94_33.9, element1
// CHECK:STDOUT:   %tuple.elem0.loc94_33.1: ref %i32 = tuple_access %.loc94_33.10, element0
// CHECK:STDOUT:   %.loc94_33.11: %i32 = acquire_value %tuple.elem0.loc94_33.1
// CHECK:STDOUT:   %Try.facet.loc94_33: %Try.type = facet_value constants.%MyResult.0b0, (constants.%Try.impl_witness.a62) [concrete = constants.%Try.facet.d13]
// CHECK:STDOUT:   %.loc94_33.12: %Try.type = converted constants.%MyResult.0b0, %Try.facet.loc94_33 [concrete = constants.%Try.facet.d13]
// CHECK:STDOUT:   %impl.elem3.loc94_33: %.d6a = impl_witness_access constants.%Try.impl_witness.a62, element3 [concrete = constants.%MyResult.as.Try.impl.FromBreak.50d]
// CHECK:STDOUT:   %specific_fn.loc94_33.4: <specific function> = specific_function %impl.elem3.loc94_33, @MyResult.as.Try.impl.FromBreak(constants.%i32, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   %.loc93_50.1: ref %MyResult.0b0 = splice_block %return.param {}
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.call.loc94_33: init %MyResult.0b0 to %.loc93_50.1 = call %specific_fn.loc94_33.4(%.loc94_33.11)
// CHECK:STDOUT:   %Destroy.facet.loc94_33.1: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc94_33.13: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc94_33.1 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %Destroy.facet.loc94_33.2: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc94_33.14: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc94_33.2 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc94_33.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc94_33.2)
// CHECK:STDOUT:   %Destroy.facet.loc94_32.1: %Destroy.type = facet_value constants.%MyResult.0b0, (constants.%DestroyImpl.impl_witness.49d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %.loc94_32.4: %Destroy.type = converted constants.%MyResult.0b0, %Destroy.facet.loc94_32.1 [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %Destroy.facet.loc94_32.2: %Destroy.type = facet_value constants.%MyResult.0b0, (constants.%DestroyImpl.impl_witness.49d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %.loc94_32.5: %Destroy.type = converted constants.%MyResult.0b0, %Destroy.facet.loc94_32.2 [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc94_32.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc94_32.2)
// CHECK:STDOUT:   %Destroy.facet.loc94_3.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc94_3.1: %Destroy.type = converted constants.%i32, %Destroy.facet.loc94_3.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc94_3.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc94_3.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc94_3.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc94_3.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%v.var)
// CHECK:STDOUT:   return %MyResult.as.Try.impl.FromBreak.call.loc94_33 to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc94_33.2:
// CHECK:STDOUT:   %.loc94_33.15: ref %.fbf = class_element_access %.loc94_33.2, element1
// CHECK:STDOUT:   %.loc94_33.16: ref %tuple.type.294 = class_element_access %.loc94_33.15, element0
// CHECK:STDOUT:   %tuple.elem0.loc94_33.2: ref %i32 = tuple_access %.loc94_33.16, element0
// CHECK:STDOUT:   %.loc94_33.17: %i32 = acquire_value %tuple.elem0.loc94_33.2
// CHECK:STDOUT:   %Destroy.facet.loc94_33.3: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc94_33.18: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc94_33.3 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %Destroy.facet.loc94_33.4: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc94_33.19: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc94_33.4 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc94_33.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%.loc94_33.2)
// CHECK:STDOUT:   %Destroy.facet.loc94_32.3: %Destroy.type = facet_value constants.%MyResult.0b0, (constants.%DestroyImpl.impl_witness.49d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %.loc94_32.6: %Destroy.type = converted constants.%MyResult.0b0, %Destroy.facet.loc94_32.3 [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %Destroy.facet.loc94_32.4: %Destroy.type = facet_value constants.%MyResult.0b0, (constants.%DestroyImpl.impl_witness.49d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %.loc94_32.7: %Destroy.type = converted constants.%MyResult.0b0, %Destroy.facet.loc94_32.4 [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc94_32.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.5(%.loc94_32.2)
// CHECK:STDOUT:   br !if.expr.result(%.loc94_33.17)
// CHECK:STDOUT:
// CHECK:STDOUT: !if.expr.else:
// CHECK:STDOUT:   %Open.ref.loc94_40: %Open.type = name_ref Open, file.%Open.decl [concrete = constants.%Open]
// CHECK:STDOUT:   %n.ref.loc94_45: %i32 = name_ref n, %n
// CHECK:STDOUT:   %int_1.loc94_49: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem1: %.e3c = impl_witness_access constants.%AddWith.impl_witness.84c, element1 [concrete = constants.%Int.as.AddWith.impl.Op.6ce685.2]
// CHECK:STDOUT:   %bound_method.loc94_47.1: <bound method> = bound_method %n.ref.loc94_45, %impl.elem1
// CHECK:STDOUT:   %specific_fn.loc94_47: <specific function> = specific_function %impl.elem1, @Int.as.AddWith.impl.Op.2(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.187e55.1]
// CHECK:STDOUT:   %bound_method.loc94_47.2: <bound method> = bound_method %n.ref.loc94_45, %specific_fn.loc94_47
// CHECK:STDOUT:   %.loc94_47.1: %Int.as.AddWith.impl.Op.type.b5eb5d.1 = specific_constant imports.%Core.Op.a06, @Int.as.AddWith.impl.f3c(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%Int.as.AddWith.impl.Op.6ce685.1]
// CHECK:STDOUT:   %Op.ref: %Int.as.AddWith.impl.Op.type.b5eb5d.1 = name_ref Op, %.loc94_47.1 [concrete = constants.%Int.as.AddWith.impl.Op.6ce685.1]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.bound: <bound method> = bound_method %n.ref.loc94_45, %Op.ref
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn: <specific function> = specific_function %Op.ref, @Int.as.AddWith.impl.Op.3(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.187e55.2]
// CHECK:STDOUT:   %bound_method.loc94_47.3: <bound method> = bound_method %n.ref.loc94_45, %Int.as.AddWith.impl.Op.specific_fn
// CHECK:STDOUT:   %impl.elem0.loc94_49: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc94_49.1: <bound method> = bound_method %int_1.loc94_49, %impl.elem0.loc94_49 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.282]
// CHECK:STDOUT:   %specific_fn.loc94_49: <specific function> = specific_function %impl.elem0.loc94_49, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc94_49.2: <bound method> = bound_method %int_1.loc94_49, %specific_fn.loc94_49 [concrete = constants.%bound_method.3bd]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc94_49: init %i32 = call %bound_method.loc94_49.2(%int_1.loc94_49) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc94_49.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc94_49 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc94_49.2: %i32 = converted %int_1.loc94_49, %.loc94_49.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call: init %i32 = call %bound_method.loc94_47.3(%n.ref.loc94_45, %.loc94_49.2)
// CHECK:STDOUT:   %.loc94_50.1: ref %MyResult.0b0 = temporary_storage
// CHECK:STDOUT:   %.loc94_47.2: %i32 = value_of_initializer %Int.as.AddWith.impl.Op.call
// CHECK:STDOUT:   %.loc94_47.3: %i32 = converted %Int.as.AddWith.impl.Op.call, %.loc94_47.2
// CHECK:STDOUT:   %Open.call.loc94_50: init %MyResult.0b0 to %.loc94_50.1 = call %Open.ref.loc94_40(%.loc94_47.3)
// CHECK:STDOUT:   %.loc94_50.2: ref %MyResult.0b0 = temporary %.loc94_50.1, %Open.call.loc94_50
// CHECK:STDOUT:   %impl.elem2.loc94_51: %.6f2 = impl_witness_access constants.%Try.impl_witness.a62, element2 [concrete = constants.%MyResult.as.Try.impl.Branch.aa7]
// CHECK:STDOUT:   %bound_method.loc94_51.1: <bound method> = bound_method %.loc94_50.2, %impl.elem2.loc94_51
// CHECK:STDOUT:   %specific_fn.loc94_51.1: <specific function> = specific_function %impl.elem2.loc94_51, @MyResult.as.Try.impl.Branch(constants.%i32, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.Branch.specific_fn]
// CHECK:STDOUT:   %bound_method.loc94_51.2: <bound method> = bound_method %.loc94_50.2, %specific_fn.loc94_51.1
// CHECK:STDOUT:   %.loc94_51.1: ref %ControlFlow.dfc = temporary_storage
// CHECK:STDOUT:   %.loc94_50.3: %MyResult.0b0 = acquire_value %.loc94_50.2
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.call.loc94_51: init %ControlFlow.dfc to %.loc94_51.1 = call %bound_method.loc94_51.2(%.loc94_50.3)
// CHECK:STDOUT:   %.loc94_51.2: ref %ControlFlow.dfc = temporary %.loc94_51.1, %MyResult.as.Try.impl.Branch.call.loc94_51
// CHECK:STDOUT:   %int_1.loc94_51: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc94_51.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc94_51.3: <bound method> = bound_method %int_1.loc94_51, %impl.elem0.loc94_51.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143]
// CHECK:STDOUT:   %specific_fn.loc94_51.2: <specific function> = specific_function %impl.elem0.loc94_51.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc94_51.4: <bound method> = bound_method %int_1.loc94_51, %specific_fn.loc94_51.2 [concrete = constants.%bound_method.47f]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc94_51: init %u1 = call %bound_method.loc94_51.4(%int_1.loc94_51) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc94_51.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc94_51 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc94_51.4: %u1 = converted %int_1.loc94_51, %.loc94_51.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc94_51.5: ref %u1 = class_element_access %.loc94_51.2, element0
// CHECK:STDOUT:   %impl.elem0.loc94_51.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc94_51.5: <bound method> = bound_method %.loc94_51.4, %impl.elem0.loc94_51.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.b10]
// CHECK:STDOUT:   %specific_fn.loc94_51.3: <specific function> = specific_function %impl.elem0.loc94_51.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc94_51.6: <bound method> = bound_method %.loc94_51.4, %specific_fn.loc94_51.3 [concrete = constants.%bound_method.87c]
// CHECK:STDOUT:   %.loc94_51.6: %u1 = acquire_value %.loc94_51.5
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc94_51: init bool = call %bound_method.loc94_51.6(%.loc94_51.4, %.loc94_51.6)
// CHECK:STDOUT:   %.loc94_51.7: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc94_51
// CHECK:STDOUT:   %.loc94_51.8: bool = converted %UInt.as.EqWith.impl.Equal.call.loc94_51, %.loc94_51.7
// CHECK:STDOUT:   if %.loc94_51.8 br !.loc94_51.1 else br !.loc94_51.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc94_51.1:
// CHECK:STDOUT:   %.loc94_51.9: ref %.fbf = class_element_access %.loc94_51.2, element1
// CHECK:STDOUT:   %.loc94_51.10: ref %tuple.type.294 = class_element_access %.loc94_51.9, element1
// CHECK:STDOUT:   %tuple.elem0.loc94_51.1: ref %i32 = tuple_access %.loc94_51.10, element0
// CHECK:STDOUT:   %.loc94_51.11: %i32 = acquire_value %tuple.elem0.loc94_51.1
// CHECK:STDOUT:   %Try.facet.loc94_51: %Try.type = facet_value constants.%MyResult.0b0, (constants.%Try.impl_witness.a62) [concrete = constants.%Try.facet.d13]
// CHECK:STDOUT:   %.loc94_51.12: %Try.type = converted constants.%MyResult.0b0, %Try.facet.loc94_51 [concrete = constants.%Try.facet.d13]
// CHECK:STDOUT:   %impl.elem3.loc94_51: %.d6a = impl_witness_access constants.%Try.impl_witness.a62, element3 [concrete = constants.%MyResult.as.Try.impl.FromBreak.50d]
// CHECK:STDOUT:   %specific_fn.loc94_51.4: <specific function> = specific_function %impl.elem3.loc94_51, @MyResult.as.Try.impl.FromBreak(constants.%i32, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   %.loc93_50.2: ref %MyResult.0b0 = splice_block %return.param {}
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.call.loc94_51: init %MyResult.0b0 to %.loc93_50.2 = call %specific_fn.loc94_51.4(%.loc94_51.11)
// CHECK:STDOUT:   %Destroy.facet.loc94_51.1: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc94_51.13: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc94_51.1 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %Destroy.facet.loc94_51.2: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc94_51.14: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc94_51.2 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc94_51.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.6(%.loc94_51.2)
// CHECK:STDOUT:   %Destroy.facet.loc94_50.1: %Destroy.type = facet_value constants.%MyResult.0b0, (constants.%DestroyImpl.impl_witness.49d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %.loc94_50.4: %Destroy.type = converted constants.%MyResult.0b0, %Destroy.facet.loc94_50.1 [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %Destroy.facet.loc94_50.2: %Destroy.type = facet_value constants.%MyResult.0b0, (constants.%DestroyImpl.impl_witness.49d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %.loc94_50.5: %Destroy.type = converted constants.%MyResult.0b0, %Destroy.facet.loc94_50.2 [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc94_50.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.7(%.loc94_50.2)
// CHECK:STDOUT:   %Destroy.facet.loc94_3.3: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc94_3.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc94_3.3 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc94_3.4: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc94_3.4: %Destroy.type = converted constants.%i32, %Destroy.facet.loc94_3.4 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc94_3.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.8(%v.var)
// CHECK:STDOUT:   return %MyResult.as.Try.impl.FromBreak.call.loc94_51 to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc94_51.2:
// CHECK:STDOUT:   %.loc94_51.15: ref %.fbf = class_element_access %.loc94_51.2, element1
// CHECK:STDOUT:   %.loc94_51.16: ref %tuple.type.294 = class_element_access %.loc94_51.15, element0
// CHECK:STDOUT:   %tuple.elem0.loc94_51.2: ref %i32 = tuple_access %.loc94_51.16, element0
// CHECK:STDOUT:   %.loc94_51.17: %i32 = acquire_value %tuple.elem0.loc94_51.2
// CHECK:STDOUT:   %Destroy.facet.loc94_51.3: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc94_51.18: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc94_51.3 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %Destroy.facet.loc94_51.4: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc94_51.19: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc94_51.4 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc94_51.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.9(%.loc94_51.2)
// CHECK:STDOUT:   %Destroy.facet.loc94_50.3: %Destroy.type = facet_value constants.%MyResult.0b0, (constants.%DestroyImpl.impl_witness.49d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %.loc94_50.6: %Destroy.type = converted constants.%MyResult.0b0, %Destroy.facet.loc94_50.3 [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %Destroy.facet.loc94_50.4: %Destroy.type = facet_value constants.%MyResult.0b0, (constants.%DestroyImpl.impl_witness.49d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %.loc94_50.7: %Destroy.type = converted constants.%MyResult.0b0, %Destroy.facet.loc94_50.4 [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc94_50.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.10(%.loc94_50.2)
// CHECK:STDOUT:   br !if.expr.result(%.loc94_51.17)
// CHECK:STDOUT:
// CHECK:STDOUT: !if.expr.result:
// CHECK:STDOUT:   %.loc94_16: %i32 = block_arg !if.expr.result
// CHECK:STDOUT:   %impl.elem0.loc94_16: %.2b9 = impl_witness_access constants.%Copy.impl_witness.8af, element0 [concrete = constants.%Int.as.Copy.impl.Op.cae]
// CHECK:STDOUT:   %bound_method.loc94_16.1: <bound method> = bound_method %.loc94_16, %impl.elem0.loc94_16
// CHECK:STDOUT:   %specific_fn.loc94_16: <specific function> = specific_function %impl.elem0.loc94_16, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc94_16.2: <bound method> = bound_method %.loc94_16, %specific_fn.loc94_16
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc94_16.2(%.loc94_16)
// CHECK:STDOUT:   assign %v.var, %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:   %i32.loc94: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %v: ref %i32 = wrapper_binding v, %v.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %v.patt: %pattern_type.d94 = ref_binding_pattern v [concrete = constants.%v.patt.1f6]
// CHECK:STDOUT:     %v.var_patt: %pattern_type.d94 = var_pattern %v.patt [concrete = constants.%v.var_patt.afe]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %MyResult.ref.loc95: %MyResult.type = name_ref MyResult, file.%MyResult.decl [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:   %i32.loc95_19: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %i32.loc95_24: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %MyResult.loc95: type = class_type @MyResult, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.0b0]
// CHECK:STDOUT:   %.loc95_28: %MyResult.Success.type.f75 = specific_constant generated.%MyResult.Success.decl, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Success.aac]
// CHECK:STDOUT:   %Success.ref: %MyResult.Success.type.f75 = name_ref Success, %.loc95_28 [concrete = constants.%MyResult.Success.aac]
// CHECK:STDOUT:   %v.ref: ref %i32 = name_ref v, %v
// CHECK:STDOUT:   %MyResult.Success.specific_fn: <specific function> = specific_function %Success.ref, @MyResult.Success(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Success.specific_fn]
// CHECK:STDOUT:   %.loc93_50.3: ref %MyResult.0b0 = splice_block %return.param {}
// CHECK:STDOUT:   %.loc95_37: %i32 = acquire_value %v.ref
// CHECK:STDOUT:   %MyResult.Success.call: init %MyResult.0b0 to %.loc93_50.3 = call %MyResult.Success.specific_fn(%.loc95_37)
// CHECK:STDOUT:   %Destroy.facet.loc94_3.5: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc94_3.5: %Destroy.type = converted constants.%i32, %Destroy.facet.loc94_3.5 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc94_3.6: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc94_3.6: %Destroy.type = converted constants.%i32, %Destroy.facet.loc94_3.6 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc94_3.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.11(%v.var)
// CHECK:STDOUT:   return %MyResult.Success.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @InShortCircuit(%n.param: %i32, %c.param: bool) -> out %return.param: %MyResult.0b0 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %v.var: ref bool = var_storage %v.var_patt
// CHECK:STDOUT:   %c.ref: bool = name_ref c, %c
// CHECK:STDOUT:   %false: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:   if %c.ref br !and.rhs else br !and.result(%false)
// CHECK:STDOUT:
// CHECK:STDOUT: !and.rhs:
// CHECK:STDOUT:   %Open.ref: %Open.type = name_ref Open, file.%Open.decl [concrete = constants.%Open]
// CHECK:STDOUT:   %n.ref: %i32 = name_ref n, %n
// CHECK:STDOUT:   %.loc104_29.1: ref %MyResult.0b0 = temporary_storage
// CHECK:STDOUT:   %Open.call: init %MyResult.0b0 to %.loc104_29.1 = call %Open.ref(%n.ref)
// CHECK:STDOUT:   %.loc104_29.2: ref %MyResult.0b0 = temporary %.loc104_29.1, %Open.call
// CHECK:STDOUT:   %impl.elem2.loc104_30: %.6f2 = impl_witness_access constants.%Try.impl_witness.a62, element2 [concrete = constants.%MyResult.as.Try.impl.Branch.aa7]
// CHECK:STDOUT:   %bound_method.loc104_30.1: <bound method> = bound_method %.loc104_29.2, %impl.elem2.loc104_30
// CHECK:STDOUT:   %specific_fn.loc104_30.1: <specific function> = specific_function %impl.elem2.loc104_30, @MyResult.as.Try.impl.Branch(constants.%i32, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.Branch.specific_fn]
// CHECK:STDOUT:   %bound_method.loc104_30.2: <bound method> = bound_method %.loc104_29.2, %specific_fn.loc104_30.1
// CHECK:STDOUT:   %.loc104_30.1: ref %ControlFlow.dfc = temporary_storage
// CHECK:STDOUT:   %.loc104_29.3: %MyResult.0b0 = acquire_value %.loc104_29.2
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.call: init %ControlFlow.dfc to %.loc104_30.1 = call %bound_method.loc104_30.2(%.loc104_29.3)
// CHECK:STDOUT:   %.loc104_30.2: ref %ControlFlow.dfc = temporary %.loc104_30.1, %MyResult.as.Try.impl.Branch.call
// CHECK:STDOUT:   %int_1.loc104: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc104_30.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc104_30.3: <bound method> = bound_method %int_1.loc104, %impl.elem0.loc104_30.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143]
// CHECK:STDOUT:   %specific_fn.loc104_30.2: <specific function> = specific_function %impl.elem0.loc104_30.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc104_30.4: <bound method> = bound_method %int_1.loc104, %specific_fn.loc104_30.2 [concrete = constants.%bound_method.47f]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc104_30: init %u1 = call %bound_method.loc104_30.4(%int_1.loc104) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc104_30.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc104_30 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc104_30.4: %u1 = converted %int_1.loc104, %.loc104_30.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc104_30.5: ref %u1 = class_element_access %.loc104_30.2, element0
// CHECK:STDOUT:   %impl.elem0.loc104_30.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc104_30.5: <bound method> = bound_method %.loc104_30.4, %impl.elem0.loc104_30.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.b10]
// CHECK:STDOUT:   %specific_fn.loc104_30.3: <specific function> = specific_function %impl.elem0.loc104_30.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc104_30.6: <bound method> = bound_method %.loc104_30.4, %specific_fn.loc104_30.3 [concrete = constants.%bound_method.87c]
// CHECK:STDOUT:   %.loc104_30.6: %u1 = acquire_value %.loc104_30.5
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc104_30.6(%.loc104_30.4, %.loc104_30.6)
// CHECK:STDOUT:   %.loc104_30.7: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc104_30.8: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc104_30.7
// CHECK:STDOUT:   if %.loc104_30.8 br !.loc104_30.1 else br !.loc104_30.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc104_30.1:
// CHECK:STDOUT:   %.loc104_30.9: ref %.fbf = class_element_access %.loc104_30.2, element1
// CHECK:STDOUT:   %.loc104_30.10: ref %tuple.type.294 = class_element_access %.loc104_30.9, element1
// CHECK:STDOUT:   %tuple.elem0.loc104_30.1: ref %i32 = tuple_access %.loc104_30.10, element0
// CHECK:STDOUT:   %.loc104_30.11: %i32 = acquire_value %tuple.elem0.loc104_30.1
// CHECK:STDOUT:   %Try.facet: %Try.type = facet_value constants.%MyResult.0b0, (constants.%Try.impl_witness.a62) [concrete = constants.%Try.facet.d13]
// CHECK:STDOUT:   %.loc104_30.12: %Try.type = converted constants.%MyResult.0b0, %Try.facet [concrete = constants.%Try.facet.d13]
// CHECK:STDOUT:   %impl.elem3: %.d6a = impl_witness_access constants.%Try.impl_witness.a62, element3 [concrete = constants.%MyResult.as.Try.impl.FromBreak.50d]
// CHECK:STDOUT:   %specific_fn.loc104_30.4: <specific function> = specific_function %impl.elem3, @MyResult.as.Try.impl.FromBreak(constants.%i32, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   %.loc103_56.1: ref %MyResult.0b0 = splice_block %return.param {}
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.call: init %MyResult.0b0 to %.loc103_56.1 = call %specific_fn.loc104_30.4(%.loc104_30.11)
// CHECK:STDOUT:   %Destroy.facet.loc104_30.1: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc104_30.13: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc104_30.1 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %Destroy.facet.loc104_30.2: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc104_30.14: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc104_30.2 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc104_30.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc104_30.2)
// CHECK:STDOUT:   %Destroy.facet.loc104_29.1: %Destroy.type = facet_value constants.%MyResult.0b0, (constants.%DestroyImpl.impl_witness.49d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %.loc104_29.4: %Destroy.type = converted constants.%MyResult.0b0, %Destroy.facet.loc104_29.1 [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %Destroy.facet.loc104_29.2: %Destroy.type = facet_value constants.%MyResult.0b0, (constants.%DestroyImpl.impl_witness.49d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %.loc104_29.5: %Destroy.type = converted constants.%MyResult.0b0, %Destroy.facet.loc104_29.2 [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc104_29.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc104_29.2)
// CHECK:STDOUT:   %Destroy.facet.loc104_3.1: %Destroy.type = facet_value bool, (constants.%DestroyImpl.impl_witness.778, constants.%custom_witness.b80ef6.10) [concrete = constants.%Destroy.facet.e68]
// CHECK:STDOUT:   %.loc104_3.1: %Destroy.type = converted bool, %Destroy.facet.loc104_3.1 [concrete = constants.%Destroy.facet.e68]
// CHECK:STDOUT:   %Destroy.facet.loc104_3.2: %Destroy.type = facet_value bool, (constants.%DestroyImpl.impl_witness.778, constants.%custom_witness.b80ef6.10) [concrete = constants.%Destroy.facet.e68]
// CHECK:STDOUT:   %.loc104_3.2: %Destroy.type = converted bool, %Destroy.facet.loc104_3.2 [concrete = constants.%Destroy.facet.e68]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc104_3.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%v.var)
// CHECK:STDOUT:   return %MyResult.as.Try.impl.FromBreak.call to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc104_30.2:
// CHECK:STDOUT:   %.loc104_30.15: ref %.fbf = class_element_access %.loc104_30.2, element1
// CHECK:STDOUT:   %.loc104_30.16: ref %tuple.type.294 = class_element_access %.loc104_30.15, element0
// CHECK:STDOUT:   %tuple.elem0.loc104_30.2: ref %i32 = tuple_access %.loc104_30.16, element0
// CHECK:STDOUT:   %.loc104_30.17: %i32 = acquire_value %tuple.elem0.loc104_30.2
// CHECK:STDOUT:   %int_0.loc104: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem2.loc104_32: %.006 = impl_witness_access constants.%OrderedWith.impl_witness.7d3, element2 [concrete = constants.%Int.as.OrderedWith.impl.Greater.38afb1.2]
// CHECK:STDOUT:   %bound_method.loc104_32.1: <bound method> = bound_method %.loc104_30.17, %impl.elem2.loc104_32
// CHECK:STDOUT:   %specific_fn.loc104_32: <specific function> = specific_function %impl.elem2.loc104_32, @Int.as.OrderedWith.impl.Greater.2(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%Int.as.OrderedWith.impl.Greater.specific_fn.7d45e7.1]
// CHECK:STDOUT:   %bound_method.loc104_32.2: <bound method> = bound_method %.loc104_30.17, %specific_fn.loc104_32
// CHECK:STDOUT:   %.loc104_32: %Int.as.OrderedWith.impl.Greater.type.024fc9.1 = specific_constant imports.%Core.Greater.72a, @Int.as.OrderedWith.impl.7f4(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%Int.as.OrderedWith.impl.Greater.38afb1.1]
// CHECK:STDOUT:   %Greater.ref: %Int.as.OrderedWith.impl.Greater.type.024fc9.1 = name_ref Greater, %.loc104_32 [concrete = constants.%Int.as.OrderedWith.impl.Greater.38afb1.1]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.bound: <bound method> = bound_method %.loc104_30.17, %Greater.ref
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.specific_fn: <specific function> = specific_function %Greater.ref, @Int.as.OrderedWith.impl.Greater.3(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%Int.as.OrderedWith.impl.Greater.specific_fn.7d45e7.2]
// CHECK:STDOUT:   %bound_method.loc104_32.3: <bound method> = bound_method %.loc104_30.17, %Int.as.OrderedWith.impl.Greater.specific_fn
// CHECK:STDOUT:   %impl.elem0.loc104_34: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc104_34.1: <bound method> = bound_method %int_0.loc104, %impl.elem0.loc104_34 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.762]
// CHECK:STDOUT:   %specific_fn.loc104_34: <specific function> = specific_function %impl.elem0.loc104_34, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc104_34.2: <bound method> = bound_method %int_0.loc104, %specific_fn.loc104_34 [concrete = constants.%bound_method.036]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc104_34: init %i32 = call %bound_method.loc104_34.2(%int_0.loc104) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc104_34.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc104_34 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc104_34.2: %i32 = converted %int_0.loc104, %.loc104_34.1 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.call: init bool = call %bound_method.loc104_32.3(%.loc104_30.17, %.loc104_34.2)
// CHECK:STDOUT:   %.loc104_19.1: bool = value_of_initializer %Int.as.OrderedWith.impl.Greater.call
// CHECK:STDOUT:   %.loc104_19.2: bool = converted %Int.as.OrderedWith.impl.Greater.call, %.loc104_19.1
// CHECK:STDOUT:   %Destroy.facet.loc104_30.3: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc104_30.18: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc104_30.3 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %Destroy.facet.loc104_30.4: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc104_30.19: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc104_30.4 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc104_30.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%.loc104_30.2)
// CHECK:STDOUT:   %Destroy.facet.loc104_29.3: %Destroy.type = facet_value constants.%MyResult.0b0, (constants.%DestroyImpl.impl_witness.49d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %.loc104_29.6: %Destroy.type = converted constants.%MyResult.0b0, %Destroy.facet.loc104_29.3 [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %Destroy.facet.loc104_29.4: %Destroy.type = facet_value constants.%MyResult.0b0, (constants.%DestroyImpl.impl_witness.49d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %.loc104_29.7: %Destroy.type = converted constants.%MyResult.0b0, %Destroy.facet.loc104_29.4 [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc104_29.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.5(%.loc104_29.2)
// CHECK:STDOUT:   br !and.result(%.loc104_19.2)
// CHECK:STDOUT:
// CHECK:STDOUT: !and.result:
// CHECK:STDOUT:   %.loc104_19.3: bool = block_arg !and.result
// CHECK:STDOUT:   %impl.elem0.loc104_19: %.68a = impl_witness_access constants.%Copy.impl_witness.5e1, element0 [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %bound_method.loc104_19: <bound method> = bound_method %.loc104_19.3, %impl.elem0.loc104_19
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.call: init bool = call %bound_method.loc104_19(%.loc104_19.3)
// CHECK:STDOUT:   assign %v.var, %bool.as.Copy.impl.Op.call
// CHECK:STDOUT:   %.loc104_10: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:   %v: ref bool = wrapper_binding v, %v.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %v.patt: %pattern_type.831 = ref_binding_pattern v [concrete = constants.%v.patt.73c]
// CHECK:STDOUT:     %v.var_patt: %pattern_type.831 = var_pattern %v.patt [concrete = constants.%v.var_patt.e6b]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %MyResult.ref.loc105: %MyResult.type = name_ref MyResult, file.%MyResult.decl [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:   %i32.loc105_19: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %i32.loc105_24: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %MyResult.loc105: type = class_type @MyResult, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.0b0]
// CHECK:STDOUT:   %.loc105_28: %MyResult.Success.type.f75 = specific_constant generated.%MyResult.Success.decl, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Success.aac]
// CHECK:STDOUT:   %Success.ref: %MyResult.Success.type.f75 = name_ref Success, %.loc105_28 [concrete = constants.%MyResult.Success.aac]
// CHECK:STDOUT:   %v.ref: ref bool = name_ref v, %v
// CHECK:STDOUT:   %.loc105_40: bool = acquire_value %v.ref
// CHECK:STDOUT:   if %.loc105_40 br !if.expr.then else br !if.expr.else
// CHECK:STDOUT:
// CHECK:STDOUT: !if.expr.then:
// CHECK:STDOUT:   %int_1.loc105: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc105_42: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc105_42.1: <bound method> = bound_method %int_1.loc105, %impl.elem0.loc105_42 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.282]
// CHECK:STDOUT:   %specific_fn.loc105_42: <specific function> = specific_function %impl.elem0.loc105_42, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc105_42.2: <bound method> = bound_method %int_1.loc105, %specific_fn.loc105_42 [concrete = constants.%bound_method.3bd]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc105_42: init %i32 = call %bound_method.loc105_42.2(%int_1.loc105) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc105_42.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc105_42 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc105_42.2: %i32 = converted %int_1.loc105, %.loc105_42.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   br !if.expr.result(%.loc105_42.2)
// CHECK:STDOUT:
// CHECK:STDOUT: !if.expr.else:
// CHECK:STDOUT:   %int_0.loc105: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc105_49: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc105_49.1: <bound method> = bound_method %int_0.loc105, %impl.elem0.loc105_49 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.762]
// CHECK:STDOUT:   %specific_fn.loc105_49: <specific function> = specific_function %impl.elem0.loc105_49, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc105_49.2: <bound method> = bound_method %int_0.loc105, %specific_fn.loc105_49 [concrete = constants.%bound_method.036]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc105_49: init %i32 = call %bound_method.loc105_49.2(%int_0.loc105) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc105_49.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc105_49 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc105_49.2: %i32 = converted %int_0.loc105, %.loc105_49.1 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   br !if.expr.result(%.loc105_49.2)
// CHECK:STDOUT:
// CHECK:STDOUT: !if.expr.result:
// CHECK:STDOUT:   %.loc105_37: %i32 = block_arg !if.expr.result
// CHECK:STDOUT:   %MyResult.Success.specific_fn: <specific function> = specific_function %Success.ref, @MyResult.Success(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Success.specific_fn]
// CHECK:STDOUT:   %.loc103_56.2: ref %MyResult.0b0 = splice_block %return.param {}
// CHECK:STDOUT:   %MyResult.Success.call: init %MyResult.0b0 to %.loc103_56.2 = call %MyResult.Success.specific_fn(%.loc105_37)
// CHECK:STDOUT:   %Destroy.facet.loc104_3.3: %Destroy.type = facet_value bool, (constants.%DestroyImpl.impl_witness.778, constants.%custom_witness.b80ef6.10) [concrete = constants.%Destroy.facet.e68]
// CHECK:STDOUT:   %.loc104_3.3: %Destroy.type = converted bool, %Destroy.facet.loc104_3.3 [concrete = constants.%Destroy.facet.e68]
// CHECK:STDOUT:   %Destroy.facet.loc104_3.4: %Destroy.type = facet_value bool, (constants.%DestroyImpl.impl_witness.778, constants.%custom_witness.b80ef6.10) [concrete = constants.%Destroy.facet.e68]
// CHECK:STDOUT:   %.loc104_3.4: %Destroy.type = converted bool, %Destroy.facet.loc104_3.4 [concrete = constants.%Destroy.facet.e68]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc104_3.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.6(%v.var)
// CHECK:STDOUT:   return %MyResult.Success.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc104(%self.param: ref bool) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- two_specifics.carbon = $two_specifics
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %E: type = symbolic_binding E, 1 [symbolic]
// CHECK:STDOUT:   %MyResult.type: type = parameterized_class_name_type @MyResult [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %MyResult.generic: %MyResult.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %MyResult.Success.type.375: type = fn_type @MyResult.Success, @MyResult(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %MyResult.Success.d8d: %MyResult.Success.type.375 = struct_value () [symbolic]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.2a3: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.60e: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5 = struct_value () [symbolic]
// CHECK:STDOUT:   %From.fe9: Core.IntLiteral = symbolic_binding From, 0 [symbolic]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.51b: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.79a, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.2a3 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.51b) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.cbf: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.c58: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.cbf, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.470: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.470, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.470 [concrete]
// CHECK:STDOUT:   %bound_method.47f: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %Try.type: type = facet_type <@Try> [concrete]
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
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.3ce: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.d82, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.b10: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.d82 [concrete]
// CHECK:STDOUT:   %bound_method.87c: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.3ce [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %MyResult.0b0: type = class_type @MyResult, @MyResult(%i32, %i32) [concrete]
// CHECK:STDOUT:   %pattern_type.d55: type = pattern_type %MyResult.0b0 [concrete]
// CHECK:STDOUT:   %a.param_patt: %pattern_type.d55 = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.418: %pattern_type.d55 = wrapper_binding_pattern a, %a.param_patt [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %MyResult.98d: type = class_type @MyResult, @MyResult(%i64, %i32) [concrete]
// CHECK:STDOUT:   %pattern_type.78f: type = pattern_type %MyResult.98d [concrete]
// CHECK:STDOUT:   %b.param_patt.ec2: %pattern_type.78f = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.656: %pattern_type.78f = wrapper_binding_pattern b, %b.param_patt.ec2 [concrete]
// CHECK:STDOUT:   %.ff4: Core.Form = init_form %MyResult.98d [concrete]
// CHECK:STDOUT:   %return.param_patt.878: %pattern_type.78f = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.108: %pattern_type.78f = return_slot_pattern %return.param_patt.878, %MyResult.98d [concrete]
// CHECK:STDOUT:   %Both.type: type = fn_type @Both [concrete]
// CHECK:STDOUT:   %Both: %Both.type = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %pattern_type.c0e: type = pattern_type %i64 [concrete]
// CHECK:STDOUT:   %tuple.type.27c: type = tuple_type (%i64) [concrete]
// CHECK:STDOUT:   %MyResult.Success.type.b18: type = fn_type @MyResult.Success, @MyResult(%i64, %i32) [concrete]
// CHECK:STDOUT:   %MyResult.Success.866: %MyResult.Success.type.b18 = struct_value () [concrete]
// CHECK:STDOUT:   %x.patt.b20: %pattern_type.d94 = ref_binding_pattern x [concrete]
// CHECK:STDOUT:   %x.var_patt: %pattern_type.d94 = var_pattern %x.patt.b20 [concrete]
// CHECK:STDOUT:   %Try.impl_witness.b4b: <witness> = impl_witness @MyResult.as.Try.impl.%Try.impl_witness_table, @MyResult.as.Try.impl(%i64, %i32) [concrete]
// CHECK:STDOUT:   %Try.impl_witness.a62: <witness> = impl_witness @MyResult.as.Try.impl.%Try.impl_witness_table, @MyResult.as.Try.impl(%i32, %i32) [concrete]
// CHECK:STDOUT:   %Try.facet.d13: %Try.type = facet_value %MyResult.0b0, (%Try.impl_witness.a62) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.bda: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet.d13) [concrete]
// CHECK:STDOUT:   %.6f2: type = fn_type_with_self_type %Try.WithSelf.Branch.type.bda, %Try.facet.d13 [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.type.9a3: type = fn_type @MyResult.as.Try.impl.Branch, @MyResult.as.Try.impl(%i32, %i32) [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.aa7: %MyResult.as.Try.impl.Branch.type.9a3 = struct_value () [concrete]
// CHECK:STDOUT:   %ControlFlow.dfc: type = class_type @ControlFlow, @ControlFlow(%i32, %i32) [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.specific_fn.7f4: <specific function> = specific_function %MyResult.as.Try.impl.Branch.aa7, @MyResult.as.Try.impl.Branch(%i32, %i32) [concrete]
// CHECK:STDOUT:   %.fbf: type = custom_layout_type {size=4, align=4, .Continue@0: %tuple.type.294, .Break@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.e33: type = struct_type {.discriminant: %u1, .payload: %.fbf} [concrete]
// CHECK:STDOUT:   %Try.facet.16a: %Try.type = facet_value %MyResult.98d, (%Try.impl_witness.b4b) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.305: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet.16a) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type.a84: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Try.facet.16a) [concrete]
// CHECK:STDOUT:   %.781: type = fn_type_with_self_type %Try.WithSelf.FromBreak.type.a84, %Try.facet.16a [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.type.001: type = fn_type @MyResult.as.Try.impl.Branch, @MyResult.as.Try.impl(%i64, %i32) [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.aba: %MyResult.as.Try.impl.Branch.type.001 = struct_value () [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.type.157: type = fn_type @MyResult.as.Try.impl.FromBreak, @MyResult.as.Try.impl(%i64, %i32) [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.43d: %MyResult.as.Try.impl.FromBreak.type.157 = struct_value () [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.specific_fn: <specific function> = specific_function %MyResult.as.Try.impl.FromBreak.43d, @MyResult.as.Try.impl.FromBreak(%i64, %i32) [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc39_17.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc39_17.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c2b: %Destroy.type = facet_value %i32, (%DestroyImpl.impl_witness.077, %custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc39_17.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.4: %SubobjectDestroy.WithSelf.Op.type.6870fd.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.329: %SubobjectDestroy.type = facet_value %.fbf, (%custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d40: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.329) [concrete]
// CHECK:STDOUT:   %Destroy.facet.eb0: %Destroy.type = facet_value %.fbf, (%DestroyImpl.impl_witness.d40, %custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.b66: %SubobjectDestroy.type = facet_value %u1, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.1e5: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.b66) [concrete]
// CHECK:STDOUT:   %Destroy.facet.e08: %Destroy.type = facet_value %u1, (%DestroyImpl.impl_witness.1e5, %custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.6: type = fn_type @SubobjectDestroy.WithSelf.Op.loc39_17.6 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.6: %SubobjectDestroy.WithSelf.Op.type.6870fd.6 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.6: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.6), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.929: %SubobjectDestroy.type = facet_value %ControlFlow.dfc, (%custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.f67: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.929) [concrete]
// CHECK:STDOUT:   %Destroy.facet.7c5: %Destroy.type = facet_value %ControlFlow.dfc, (%DestroyImpl.impl_witness.f67, %custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.a1d: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.3c1: %Int.as.Copy.impl.Op.type.a1d = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.8af: <witness> = impl_witness imports.%Copy.impl_witness_table.f44, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.95d: %Copy.type = facet_value %i32, (%Copy.impl_witness.8af) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.f76: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.95d) [concrete]
// CHECK:STDOUT:   %.2b9: type = fn_type_with_self_type %Copy.WithSelf.Op.type.f76, %Copy.facet.95d [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.648: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.cae: %Int.as.Copy.impl.Op.type.648 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn.f84: <specific function> = specific_function %Int.as.Copy.impl.Op.cae, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %y.patt: %pattern_type.c0e = ref_binding_pattern y [concrete]
// CHECK:STDOUT:   %y.var_patt: %pattern_type.c0e = var_pattern %y.patt [concrete]
// CHECK:STDOUT:   %.eca: type = fn_type_with_self_type %Try.WithSelf.Branch.type.305, %Try.facet.16a [concrete]
// CHECK:STDOUT:   %ControlFlow.4c2: type = class_type @ControlFlow, @ControlFlow(%i64, %i32) [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.specific_fn.d5b: <specific function> = specific_function %MyResult.as.Try.impl.Branch.aba, @MyResult.as.Try.impl.Branch(%i64, %i32) [concrete]
// CHECK:STDOUT:   %.54e: type = custom_layout_type {size=8, align=8, .Continue@0: %tuple.type.27c, .Break@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.1d8: type = struct_type {.discriminant: %u1, .payload: %.54e} [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.7: type = fn_type @SubobjectDestroy.WithSelf.Op.loc40_17.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.7: %SubobjectDestroy.WithSelf.Op.type.6870fd.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.7: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.7), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.0fbb: %SubobjectDestroy.type = facet_value %i64, (%custom_witness.b80ef6.7) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.92e: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.0fbb) [concrete]
// CHECK:STDOUT:   %Destroy.facet.7f9: %Destroy.type = facet_value %i64, (%DestroyImpl.impl_witness.92e, %custom_witness.b80ef6.7) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.9: type = fn_type @SubobjectDestroy.WithSelf.Op.loc40_17.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.9: %SubobjectDestroy.WithSelf.Op.type.6870fd.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.5a4: %SubobjectDestroy.type = facet_value %.54e, (%custom_witness.b80ef6.9) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.3bf: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.5a4) [concrete]
// CHECK:STDOUT:   %Destroy.facet.77a: %Destroy.type = facet_value %.54e, (%DestroyImpl.impl_witness.3bf, %custom_witness.b80ef6.9) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.11: type = fn_type @SubobjectDestroy.WithSelf.Op.loc40_17.5 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.11: %SubobjectDestroy.WithSelf.Op.type.6870fd.11 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.11: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.11), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.e4a: %SubobjectDestroy.type = facet_value %ControlFlow.4c2, (%custom_witness.b80ef6.11) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.a51: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.e4a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.193: %Destroy.type = facet_value %ControlFlow.4c2, (%DestroyImpl.impl_witness.a51, %custom_witness.b80ef6.11) [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.ecc: <witness> = impl_witness imports.%Copy.impl_witness_table.f44, @Int.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Copy.facet.85f: %Copy.type = facet_value %i64, (%Copy.impl_witness.ecc) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.bb9: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.85f) [concrete]
// CHECK:STDOUT:   %.828: type = fn_type_with_self_type %Copy.WithSelf.Op.type.bb9, %Copy.facet.85f [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.92c: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.f9d: %Int.as.Copy.impl.Op.type.92c = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn.0e5: <specific function> = specific_function %Int.as.Copy.impl.Op.f9d, @Int.as.Copy.impl.Op(%int_64) [concrete]
// CHECK:STDOUT:   %As.type.074: type = facet_type <@As, @As(%i64)> [concrete]
// CHECK:STDOUT:   %To.d23: Core.IntLiteral = symbolic_binding To, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.As.impl.Convert.type.dfa: type = fn_type @Int.as.As.impl.Convert.2, @Int.as.As.impl.d5c(%From.fe9, %To.d23) [symbolic]
// CHECK:STDOUT:   %Int.as.As.impl.Convert.b6a: %Int.as.As.impl.Convert.type.dfa = struct_value () [symbolic]
// CHECK:STDOUT:   %As.impl_witness.638: <witness> = impl_witness imports.%As.impl_witness_table.09e, @Int.as.As.impl.d5c(%int_32, %int_64) [concrete]
// CHECK:STDOUT:   %As.facet: %As.type.074 = facet_value %i32, (%As.impl_witness.638) [concrete]
// CHECK:STDOUT:   %As.WithSelf.Convert.type.804: type = fn_type @As.WithSelf.Convert, @As.WithSelf(%i64, %As.facet) [concrete]
// CHECK:STDOUT:   %.db5: type = fn_type_with_self_type %As.WithSelf.Convert.type.804, %As.facet [concrete]
// CHECK:STDOUT:   %Int.as.As.impl.Convert.type.192: type = fn_type @Int.as.As.impl.Convert.2, @Int.as.As.impl.d5c(%int_32, %int_64) [concrete]
// CHECK:STDOUT:   %Int.as.As.impl.Convert.f96: %Int.as.As.impl.Convert.type.192 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.As.impl.Convert.specific_fn: <specific function> = specific_function %Int.as.As.impl.Convert.f96, @Int.as.As.impl.Convert.2(%int_32, %int_64) [concrete]
// CHECK:STDOUT:   %AddWith.type.c73: type = facet_type <@AddWith, @AddWith(%i64)> [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.543: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.d0c(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.9b8: %Int.as.AddWith.impl.Op.type.543 = struct_value () [symbolic]
// CHECK:STDOUT:   %AddWith.impl_witness.9ed: <witness> = impl_witness imports.%AddWith.impl_witness_table.174, @Int.as.AddWith.impl.d0c(%int_64) [concrete]
// CHECK:STDOUT:   %AddWith.facet.865: %AddWith.type.c73 = facet_value %i64, (%AddWith.impl_witness.9ed) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.869: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%i64, %AddWith.facet.865) [concrete]
// CHECK:STDOUT:   %.fbd: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.869, %AddWith.facet.865 [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.0bc: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.d0c(%int_64) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.36a: %Int.as.AddWith.impl.Op.type.0bc = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.fc0: <specific function> = specific_function %Int.as.AddWith.impl.Op.36a, @Int.as.AddWith.impl.Op.1(%int_64) [concrete]
// CHECK:STDOUT:   %MyResult.Success.specific_fn: <specific function> = specific_function %MyResult.Success.866, @MyResult.Success(%i64, %i32) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.685: @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.60e)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.79a = impl_witness_table (%Core.import_ref.685), @Core.IntLiteral.as.ImplicitAs.impl.bd8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.deb: @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.11d) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.08c)]
// CHECK:STDOUT:   %Core.import_ref.64b = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.2b8 = impl_witness_table (%Core.import_ref.deb, %Core.import_ref.64b), @UInt.as.EqWith.impl.4ed [concrete]
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.72f: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.a1d) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.3c1)]
// CHECK:STDOUT:   %Copy.impl_witness_table.f44 = impl_witness_table (%Core.import_ref.72f), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.355: @Int.as.As.impl.d5c.%Int.as.As.impl.Convert.type (%Int.as.As.impl.Convert.type.dfa) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.As.impl.d5c.%Int.as.As.impl.Convert (constants.%Int.as.As.impl.Convert.b6a)]
// CHECK:STDOUT:   %As.impl_witness_table.09e = impl_witness_table (%Core.import_ref.355), @Int.as.As.impl.d5c [concrete]
// CHECK:STDOUT:   %Core.import_ref.dcfa65.1 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.7d7: @Int.as.AddWith.impl.d0c.%Int.as.AddWith.impl.Op.type (%Int.as.AddWith.impl.Op.type.543) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.d0c.%Int.as.AddWith.impl.Op (constants.%Int.as.AddWith.impl.Op.9b8)]
// CHECK:STDOUT:   %AddWith.impl_witness_table.174 = impl_witness_table (%Core.import_ref.dcfa65.1, %Core.import_ref.7d7), @Int.as.AddWith.impl.d0c [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generated {
// CHECK:STDOUT:   %MyResult.Success.decl: @MyResult.%MyResult.Success.type (%MyResult.Success.type.375) = fn_decl @MyResult.Success [symbolic = @MyResult.%MyResult.Success (constants.%MyResult.Success.d8d)] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Both.decl: %Both.type = fn_decl @Both [concrete = constants.%Both] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.d55 = value_param_pattern [concrete = constants.%a.param_patt]
// CHECK:STDOUT:     %a.patt: %pattern_type.d55 = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt.418]
// CHECK:STDOUT:     %b.param_patt: %pattern_type.78f = value_param_pattern [concrete = constants.%b.param_patt.ec2]
// CHECK:STDOUT:     %b.patt: %pattern_type.78f = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt.656]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.78f = out_param_pattern [concrete = constants.%return.param_patt.878]
// CHECK:STDOUT:     %return.patt: %pattern_type.78f = return_slot_pattern %return.param_patt, %MyResult.loc38_75 [concrete = constants.%return.patt.108]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %MyResult.ref.loc38_58: %MyResult.type = name_ref MyResult, file.%MyResult.decl [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:     %i64.loc38_67: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:     %i32.loc38_72: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %MyResult.loc38_75: type = class_type @MyResult, @MyResult(constants.%i64, constants.%i32) [concrete = constants.%MyResult.98d]
// CHECK:STDOUT:     %.loc38_75.4: Core.Form = init_form %MyResult.loc38_75 [concrete = constants.%.ff4]
// CHECK:STDOUT:     %a.param: %MyResult.0b0 = value_param call_param0
// CHECK:STDOUT:     %.loc38_29: type = splice_block %MyResult.loc38_29 [concrete = constants.%MyResult.0b0] {
// CHECK:STDOUT:       %MyResult.ref.loc38_12: %MyResult.type = name_ref MyResult, file.%MyResult.decl [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:       %i32.loc38_21: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %i32.loc38_26: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %MyResult.loc38_29: type = class_type @MyResult, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.0b0]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: %MyResult.0b0 = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: %MyResult.98d = value_param call_param1
// CHECK:STDOUT:     %.loc38_52: type = splice_block %MyResult.loc38_52 [concrete = constants.%MyResult.98d] {
// CHECK:STDOUT:       %MyResult.ref.loc38_35: %MyResult.type = name_ref MyResult, file.%MyResult.decl [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:       %i64.loc38_44: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:       %i32.loc38_49: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %MyResult.loc38_52: type = class_type @MyResult, @MyResult(constants.%i64, constants.%i32) [concrete = constants.%MyResult.98d]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: %MyResult.98d = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref %MyResult.98d = out_param call_param2
// CHECK:STDOUT:     %return: ref %MyResult.98d = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Both(%a.param: %MyResult.0b0, %b.param: %MyResult.98d) -> out %return.param: %MyResult.98d {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %x.var: ref %i32 = var_storage %x.var_patt
// CHECK:STDOUT:   %a.ref: %MyResult.0b0 = name_ref a, %a
// CHECK:STDOUT:   %impl.elem2.loc39: %.6f2 = impl_witness_access constants.%Try.impl_witness.a62, element2 [concrete = constants.%MyResult.as.Try.impl.Branch.aa7]
// CHECK:STDOUT:   %bound_method.loc39_17.1: <bound method> = bound_method %a.ref, %impl.elem2.loc39
// CHECK:STDOUT:   %specific_fn.loc39_17.1: <specific function> = specific_function %impl.elem2.loc39, @MyResult.as.Try.impl.Branch(constants.%i32, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.Branch.specific_fn.7f4]
// CHECK:STDOUT:   %bound_method.loc39_17.2: <bound method> = bound_method %a.ref, %specific_fn.loc39_17.1
// CHECK:STDOUT:   %.loc39_17.1: ref %ControlFlow.dfc = temporary_storage
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.call.loc39: init %ControlFlow.dfc to %.loc39_17.1 = call %bound_method.loc39_17.2(%a.ref)
// CHECK:STDOUT:   %.loc39_17.2: ref %ControlFlow.dfc = temporary %.loc39_17.1, %MyResult.as.Try.impl.Branch.call.loc39
// CHECK:STDOUT:   %int_1.loc39: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc39_17.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc39_17.3: <bound method> = bound_method %int_1.loc39, %impl.elem0.loc39_17.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143]
// CHECK:STDOUT:   %specific_fn.loc39_17.2: <specific function> = specific_function %impl.elem0.loc39_17.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc39_17.4: <bound method> = bound_method %int_1.loc39, %specific_fn.loc39_17.2 [concrete = constants.%bound_method.47f]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc39: init %u1 = call %bound_method.loc39_17.4(%int_1.loc39) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc39_17.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc39 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc39_17.4: %u1 = converted %int_1.loc39, %.loc39_17.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc39_17.5: ref %u1 = class_element_access %.loc39_17.2, element0
// CHECK:STDOUT:   %impl.elem0.loc39_17.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc39_17.5: <bound method> = bound_method %.loc39_17.4, %impl.elem0.loc39_17.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.b10]
// CHECK:STDOUT:   %specific_fn.loc39_17.3: <specific function> = specific_function %impl.elem0.loc39_17.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc39_17.6: <bound method> = bound_method %.loc39_17.4, %specific_fn.loc39_17.3 [concrete = constants.%bound_method.87c]
// CHECK:STDOUT:   %.loc39_17.6: %u1 = acquire_value %.loc39_17.5
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc39: init bool = call %bound_method.loc39_17.6(%.loc39_17.4, %.loc39_17.6)
// CHECK:STDOUT:   %.loc39_17.7: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc39
// CHECK:STDOUT:   %.loc39_17.8: bool = converted %UInt.as.EqWith.impl.Equal.call.loc39, %.loc39_17.7
// CHECK:STDOUT:   if %.loc39_17.8 br !.loc39_17.1 else br !.loc39_17.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc39_17.1:
// CHECK:STDOUT:   %.loc39_17.9: ref %.fbf = class_element_access %.loc39_17.2, element1
// CHECK:STDOUT:   %.loc39_17.10: ref %tuple.type.294 = class_element_access %.loc39_17.9, element1
// CHECK:STDOUT:   %tuple.elem0.loc39_17.1: ref %i32 = tuple_access %.loc39_17.10, element0
// CHECK:STDOUT:   %.loc39_17.11: %i32 = acquire_value %tuple.elem0.loc39_17.1
// CHECK:STDOUT:   %Try.facet.loc39: %Try.type = facet_value constants.%MyResult.98d, (constants.%Try.impl_witness.b4b) [concrete = constants.%Try.facet.16a]
// CHECK:STDOUT:   %.loc39_17.12: %Try.type = converted constants.%MyResult.98d, %Try.facet.loc39 [concrete = constants.%Try.facet.16a]
// CHECK:STDOUT:   %impl.elem3.loc39: %.781 = impl_witness_access constants.%Try.impl_witness.b4b, element3 [concrete = constants.%MyResult.as.Try.impl.FromBreak.43d]
// CHECK:STDOUT:   %specific_fn.loc39_17.4: <specific function> = specific_function %impl.elem3.loc39, @MyResult.as.Try.impl.FromBreak(constants.%i64, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   %.loc38_75.1: ref %MyResult.98d = splice_block %return.param {}
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.call.loc39: init %MyResult.98d to %.loc38_75.1 = call %specific_fn.loc39_17.4(%.loc39_17.11)
// CHECK:STDOUT:   %Destroy.facet.loc39_17.1: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc39_17.13: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc39_17.1 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %Destroy.facet.loc39_17.2: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc39_17.14: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc39_17.2 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc39_17.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc39_17.2)
// CHECK:STDOUT:   %Destroy.facet.loc39_3.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc39_3.1: %Destroy.type = converted constants.%i32, %Destroy.facet.loc39_3.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc39_3.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc39_3.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc39_3.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc39_3.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%x.var)
// CHECK:STDOUT:   return %MyResult.as.Try.impl.FromBreak.call.loc39 to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc39_17.2:
// CHECK:STDOUT:   %.loc39_17.15: ref %.fbf = class_element_access %.loc39_17.2, element1
// CHECK:STDOUT:   %.loc39_17.16: ref %tuple.type.294 = class_element_access %.loc39_17.15, element0
// CHECK:STDOUT:   %tuple.elem0.loc39_17.2: ref %i32 = tuple_access %.loc39_17.16, element0
// CHECK:STDOUT:   %.loc39_17.17: %i32 = acquire_value %tuple.elem0.loc39_17.2
// CHECK:STDOUT:   %impl.elem0.loc39_17.3: %.2b9 = impl_witness_access constants.%Copy.impl_witness.8af, element0 [concrete = constants.%Int.as.Copy.impl.Op.cae]
// CHECK:STDOUT:   %bound_method.loc39_17.7: <bound method> = bound_method %.loc39_17.17, %impl.elem0.loc39_17.3
// CHECK:STDOUT:   %specific_fn.loc39_17.5: <specific function> = specific_function %impl.elem0.loc39_17.3, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn.f84]
// CHECK:STDOUT:   %bound_method.loc39_17.8: <bound method> = bound_method %.loc39_17.17, %specific_fn.loc39_17.5
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc39: init %i32 = call %bound_method.loc39_17.8(%.loc39_17.17)
// CHECK:STDOUT:   assign %x.var, %Int.as.Copy.impl.Op.call.loc39
// CHECK:STDOUT:   %i32.loc39: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %x: ref %i32 = wrapper_binding x, %x.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %x.patt: %pattern_type.d94 = ref_binding_pattern x [concrete = constants.%x.patt.b20]
// CHECK:STDOUT:     %x.var_patt: %pattern_type.d94 = var_pattern %x.patt [concrete = constants.%x.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %y.var: ref %i64 = var_storage %y.var_patt
// CHECK:STDOUT:   %b.ref: %MyResult.98d = name_ref b, %b
// CHECK:STDOUT:   %impl.elem2.loc40: %.eca = impl_witness_access constants.%Try.impl_witness.b4b, element2 [concrete = constants.%MyResult.as.Try.impl.Branch.aba]
// CHECK:STDOUT:   %bound_method.loc40_17.1: <bound method> = bound_method %b.ref, %impl.elem2.loc40
// CHECK:STDOUT:   %specific_fn.loc40_17.1: <specific function> = specific_function %impl.elem2.loc40, @MyResult.as.Try.impl.Branch(constants.%i64, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.Branch.specific_fn.d5b]
// CHECK:STDOUT:   %bound_method.loc40_17.2: <bound method> = bound_method %b.ref, %specific_fn.loc40_17.1
// CHECK:STDOUT:   %.loc40_17.1: ref %ControlFlow.4c2 = temporary_storage
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.call.loc40: init %ControlFlow.4c2 to %.loc40_17.1 = call %bound_method.loc40_17.2(%b.ref)
// CHECK:STDOUT:   %.loc40_17.2: ref %ControlFlow.4c2 = temporary %.loc40_17.1, %MyResult.as.Try.impl.Branch.call.loc40
// CHECK:STDOUT:   %int_1.loc40: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc40_17.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc40_17.3: <bound method> = bound_method %int_1.loc40, %impl.elem0.loc40_17.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143]
// CHECK:STDOUT:   %specific_fn.loc40_17.2: <specific function> = specific_function %impl.elem0.loc40_17.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc40_17.4: <bound method> = bound_method %int_1.loc40, %specific_fn.loc40_17.2 [concrete = constants.%bound_method.47f]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc40: init %u1 = call %bound_method.loc40_17.4(%int_1.loc40) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc40_17.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc40 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc40_17.4: %u1 = converted %int_1.loc40, %.loc40_17.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc40_17.5: ref %u1 = class_element_access %.loc40_17.2, element0
// CHECK:STDOUT:   %impl.elem0.loc40_17.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc40_17.5: <bound method> = bound_method %.loc40_17.4, %impl.elem0.loc40_17.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.b10]
// CHECK:STDOUT:   %specific_fn.loc40_17.3: <specific function> = specific_function %impl.elem0.loc40_17.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc40_17.6: <bound method> = bound_method %.loc40_17.4, %specific_fn.loc40_17.3 [concrete = constants.%bound_method.87c]
// CHECK:STDOUT:   %.loc40_17.6: %u1 = acquire_value %.loc40_17.5
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc40: init bool = call %bound_method.loc40_17.6(%.loc40_17.4, %.loc40_17.6)
// CHECK:STDOUT:   %.loc40_17.7: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc40
// CHECK:STDOUT:   %.loc40_17.8: bool = converted %UInt.as.EqWith.impl.Equal.call.loc40, %.loc40_17.7
// CHECK:STDOUT:   if %.loc40_17.8 br !.loc40_17.1 else br !.loc40_17.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc40_17.1:
// CHECK:STDOUT:   %.loc40_17.9: ref %.54e = class_element_access %.loc40_17.2, element1
// CHECK:STDOUT:   %.loc40_17.10: ref %tuple.type.294 = class_element_access %.loc40_17.9, element1
// CHECK:STDOUT:   %tuple.elem0.loc40_17.1: ref %i32 = tuple_access %.loc40_17.10, element0
// CHECK:STDOUT:   %.loc40_17.11: %i32 = acquire_value %tuple.elem0.loc40_17.1
// CHECK:STDOUT:   %Try.facet.loc40: %Try.type = facet_value constants.%MyResult.98d, (constants.%Try.impl_witness.b4b) [concrete = constants.%Try.facet.16a]
// CHECK:STDOUT:   %.loc40_17.12: %Try.type = converted constants.%MyResult.98d, %Try.facet.loc40 [concrete = constants.%Try.facet.16a]
// CHECK:STDOUT:   %impl.elem3.loc40: %.781 = impl_witness_access constants.%Try.impl_witness.b4b, element3 [concrete = constants.%MyResult.as.Try.impl.FromBreak.43d]
// CHECK:STDOUT:   %specific_fn.loc40_17.4: <specific function> = specific_function %impl.elem3.loc40, @MyResult.as.Try.impl.FromBreak(constants.%i64, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   %.loc38_75.2: ref %MyResult.98d = splice_block %return.param {}
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.call.loc40: init %MyResult.98d to %.loc38_75.2 = call %specific_fn.loc40_17.4(%.loc40_17.11)
// CHECK:STDOUT:   %Destroy.facet.loc40_17.1: %Destroy.type = facet_value constants.%ControlFlow.4c2, (constants.%DestroyImpl.impl_witness.a51, constants.%custom_witness.b80ef6.11) [concrete = constants.%Destroy.facet.193]
// CHECK:STDOUT:   %.loc40_17.13: %Destroy.type = converted constants.%ControlFlow.4c2, %Destroy.facet.loc40_17.1 [concrete = constants.%Destroy.facet.193]
// CHECK:STDOUT:   %Destroy.facet.loc40_17.2: %Destroy.type = facet_value constants.%ControlFlow.4c2, (constants.%DestroyImpl.impl_witness.a51, constants.%custom_witness.b80ef6.11) [concrete = constants.%Destroy.facet.193]
// CHECK:STDOUT:   %.loc40_17.14: %Destroy.type = converted constants.%ControlFlow.4c2, %Destroy.facet.loc40_17.2 [concrete = constants.%Destroy.facet.193]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc40_17.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%.loc40_17.2)
// CHECK:STDOUT:   %Destroy.facet.loc40_3.1: %Destroy.type = facet_value constants.%i64, (constants.%DestroyImpl.impl_witness.92e, constants.%custom_witness.b80ef6.7) [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   %.loc40_3.1: %Destroy.type = converted constants.%i64, %Destroy.facet.loc40_3.1 [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   %Destroy.facet.loc40_3.2: %Destroy.type = facet_value constants.%i64, (constants.%DestroyImpl.impl_witness.92e, constants.%custom_witness.b80ef6.7) [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   %.loc40_3.2: %Destroy.type = converted constants.%i64, %Destroy.facet.loc40_3.2 [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc40_3.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%y.var)
// CHECK:STDOUT:   %Destroy.facet.loc39_17.3: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc39_17.18: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc39_17.3 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %Destroy.facet.loc39_17.4: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc39_17.19: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc39_17.4 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc39_17.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.5(%.loc39_17.2)
// CHECK:STDOUT:   %Destroy.facet.loc39_3.3: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc39_3.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc39_3.3 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc39_3.4: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc39_3.4: %Destroy.type = converted constants.%i32, %Destroy.facet.loc39_3.4 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc39_3.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.6(%x.var)
// CHECK:STDOUT:   return %MyResult.as.Try.impl.FromBreak.call.loc40 to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc40_17.2:
// CHECK:STDOUT:   %.loc40_17.15: ref %.54e = class_element_access %.loc40_17.2, element1
// CHECK:STDOUT:   %.loc40_17.16: ref %tuple.type.27c = class_element_access %.loc40_17.15, element0
// CHECK:STDOUT:   %tuple.elem0.loc40_17.2: ref %i64 = tuple_access %.loc40_17.16, element0
// CHECK:STDOUT:   %.loc40_17.17: %i64 = acquire_value %tuple.elem0.loc40_17.2
// CHECK:STDOUT:   %impl.elem0.loc40_17.3: %.828 = impl_witness_access constants.%Copy.impl_witness.ecc, element0 [concrete = constants.%Int.as.Copy.impl.Op.f9d]
// CHECK:STDOUT:   %bound_method.loc40_17.7: <bound method> = bound_method %.loc40_17.17, %impl.elem0.loc40_17.3
// CHECK:STDOUT:   %specific_fn.loc40_17.5: <specific function> = specific_function %impl.elem0.loc40_17.3, @Int.as.Copy.impl.Op(constants.%int_64) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn.0e5]
// CHECK:STDOUT:   %bound_method.loc40_17.8: <bound method> = bound_method %.loc40_17.17, %specific_fn.loc40_17.5
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc40: init %i64 = call %bound_method.loc40_17.8(%.loc40_17.17)
// CHECK:STDOUT:   assign %y.var, %Int.as.Copy.impl.Op.call.loc40
// CHECK:STDOUT:   %i64.loc40: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:   %y: ref %i64 = wrapper_binding y, %y.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %y.patt: %pattern_type.c0e = ref_binding_pattern y [concrete = constants.%y.patt]
// CHECK:STDOUT:     %y.var_patt: %pattern_type.c0e = var_pattern %y.patt [concrete = constants.%y.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %MyResult.ref.loc41: %MyResult.type = name_ref MyResult, file.%MyResult.decl [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:   %i64.loc41_19: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:   %i32.loc41: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %MyResult.loc41: type = class_type @MyResult, @MyResult(constants.%i64, constants.%i32) [concrete = constants.%MyResult.98d]
// CHECK:STDOUT:   %.loc41_28: %MyResult.Success.type.b18 = specific_constant generated.%MyResult.Success.decl, @MyResult(constants.%i64, constants.%i32) [concrete = constants.%MyResult.Success.866]
// CHECK:STDOUT:   %Success.ref: %MyResult.Success.type.b18 = name_ref Success, %.loc41_28 [concrete = constants.%MyResult.Success.866]
// CHECK:STDOUT:   %y.ref: ref %i64 = name_ref y, %y
// CHECK:STDOUT:   %x.ref: ref %i32 = name_ref x, %x
// CHECK:STDOUT:   %i64.loc41_47: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:   %impl.elem0.loc41: %.db5 = impl_witness_access constants.%As.impl_witness.638, element0 [concrete = constants.%Int.as.As.impl.Convert.f96]
// CHECK:STDOUT:   %bound_method.loc41_44.1: <bound method> = bound_method %x.ref, %impl.elem0.loc41
// CHECK:STDOUT:   %specific_fn.loc41_44: <specific function> = specific_function %impl.elem0.loc41, @Int.as.As.impl.Convert.2(constants.%int_32, constants.%int_64) [concrete = constants.%Int.as.As.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc41_44.2: <bound method> = bound_method %x.ref, %specific_fn.loc41_44
// CHECK:STDOUT:   %.loc41_42: %i32 = acquire_value %x.ref
// CHECK:STDOUT:   %Int.as.As.impl.Convert.call: init %i64 = call %bound_method.loc41_44.2(%.loc41_42)
// CHECK:STDOUT:   %.loc41_44.1: %i64 = value_of_initializer %Int.as.As.impl.Convert.call
// CHECK:STDOUT:   %.loc41_44.2: %i64 = converted %x.ref, %.loc41_44.1
// CHECK:STDOUT:   %impl.elem1: %.fbd = impl_witness_access constants.%AddWith.impl_witness.9ed, element1 [concrete = constants.%Int.as.AddWith.impl.Op.36a]
// CHECK:STDOUT:   %bound_method.loc41_39.1: <bound method> = bound_method %y.ref, %impl.elem1
// CHECK:STDOUT:   %specific_fn.loc41_39: <specific function> = specific_function %impl.elem1, @Int.as.AddWith.impl.Op.1(constants.%int_64) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.fc0]
// CHECK:STDOUT:   %bound_method.loc41_39.2: <bound method> = bound_method %y.ref, %specific_fn.loc41_39
// CHECK:STDOUT:   %.loc41_37: %i64 = acquire_value %y.ref
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call: init %i64 = call %bound_method.loc41_39.2(%.loc41_37, %.loc41_44.2)
// CHECK:STDOUT:   %MyResult.Success.specific_fn: <specific function> = specific_function %Success.ref, @MyResult.Success(constants.%i64, constants.%i32) [concrete = constants.%MyResult.Success.specific_fn]
// CHECK:STDOUT:   %.loc38_75.3: ref %MyResult.98d = splice_block %return.param {}
// CHECK:STDOUT:   %.loc41_39.1: %i64 = value_of_initializer %Int.as.AddWith.impl.Op.call
// CHECK:STDOUT:   %.loc41_39.2: %i64 = converted %Int.as.AddWith.impl.Op.call, %.loc41_39.1
// CHECK:STDOUT:   %MyResult.Success.call: init %MyResult.98d to %.loc38_75.3 = call %MyResult.Success.specific_fn(%.loc41_39.2)
// CHECK:STDOUT:   %Destroy.facet.loc40_17.3: %Destroy.type = facet_value constants.%ControlFlow.4c2, (constants.%DestroyImpl.impl_witness.a51, constants.%custom_witness.b80ef6.11) [concrete = constants.%Destroy.facet.193]
// CHECK:STDOUT:   %.loc40_17.18: %Destroy.type = converted constants.%ControlFlow.4c2, %Destroy.facet.loc40_17.3 [concrete = constants.%Destroy.facet.193]
// CHECK:STDOUT:   %Destroy.facet.loc40_17.4: %Destroy.type = facet_value constants.%ControlFlow.4c2, (constants.%DestroyImpl.impl_witness.a51, constants.%custom_witness.b80ef6.11) [concrete = constants.%Destroy.facet.193]
// CHECK:STDOUT:   %.loc40_17.19: %Destroy.type = converted constants.%ControlFlow.4c2, %Destroy.facet.loc40_17.4 [concrete = constants.%Destroy.facet.193]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc40_17.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.7(%.loc40_17.2)
// CHECK:STDOUT:   %Destroy.facet.loc40_3.3: %Destroy.type = facet_value constants.%i64, (constants.%DestroyImpl.impl_witness.92e, constants.%custom_witness.b80ef6.7) [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   %.loc40_3.3: %Destroy.type = converted constants.%i64, %Destroy.facet.loc40_3.3 [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   %Destroy.facet.loc40_3.4: %Destroy.type = facet_value constants.%i64, (constants.%DestroyImpl.impl_witness.92e, constants.%custom_witness.b80ef6.7) [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   %.loc40_3.4: %Destroy.type = converted constants.%i64, %Destroy.facet.loc40_3.4 [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc40_3.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.8(%y.var)
// CHECK:STDOUT:   %Destroy.facet.loc39_17.5: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc39_17.20: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc39_17.5 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %Destroy.facet.loc39_17.6: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc39_17.21: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc39_17.6 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc39_17.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.9(%.loc39_17.2)
// CHECK:STDOUT:   %Destroy.facet.loc39_3.5: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc39_3.5: %Destroy.type = converted constants.%i32, %Destroy.facet.loc39_3.5 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc39_3.6: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc39_3.6: %Destroy.type = converted constants.%i32, %Destroy.facet.loc39_3.6 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc39_3.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.10(%x.var)
// CHECK:STDOUT:   return %MyResult.Success.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc39_17.1(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc39_17.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc39_17.3(%self.param: ref %tuple.type.294) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %tuple.elem0: ref %i32 = tuple_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc39_17.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc39_17.1: %Destroy.type = converted constants.%i32, %Destroy.facet.loc39_17.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc39_17.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc39_17.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc39_17.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%tuple.elem0)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc39_17.4(%self.param: ref %.fbf) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc39_17.5(%self.param: ref %struct_type.discriminant.payload.e33) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc39_17.1: ref %.fbf = struct_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc39_17.1: %Destroy.type = facet_value constants.%.fbf, (constants.%DestroyImpl.impl_witness.d40, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.eb0]
// CHECK:STDOUT:   %.loc39_17.2: %Destroy.type = converted constants.%.fbf, %Destroy.facet.loc39_17.1 [concrete = constants.%Destroy.facet.eb0]
// CHECK:STDOUT:   %Destroy.facet.loc39_17.2: %Destroy.type = facet_value constants.%.fbf, (constants.%DestroyImpl.impl_witness.d40, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.eb0]
// CHECK:STDOUT:   %.loc39_17.3: %Destroy.type = converted constants.%.fbf, %Destroy.facet.loc39_17.2 [concrete = constants.%Destroy.facet.eb0]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc39_17.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc39_17.1)
// CHECK:STDOUT:   %.loc39_17.4: ref %u1 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc39_17.3: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc39_17.5: %Destroy.type = converted constants.%u1, %Destroy.facet.loc39_17.3 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %Destroy.facet.loc39_17.4: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc39_17.6: %Destroy.type = converted constants.%u1, %Destroy.facet.loc39_17.4 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc39_17.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc39_17.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc39_17.6(%self.param: ref %ControlFlow.dfc) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc40_17.1(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc40_17.2(%self.param: ref %tuple.type.27c) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %tuple.elem0: ref %i64 = tuple_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc40_17.1: %Destroy.type = facet_value constants.%i64, (constants.%DestroyImpl.impl_witness.92e, constants.%custom_witness.b80ef6.7) [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   %.loc40_17.1: %Destroy.type = converted constants.%i64, %Destroy.facet.loc40_17.1 [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   %Destroy.facet.loc40_17.2: %Destroy.type = facet_value constants.%i64, (constants.%DestroyImpl.impl_witness.92e, constants.%custom_witness.b80ef6.7) [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   %.loc40_17.2: %Destroy.type = converted constants.%i64, %Destroy.facet.loc40_17.2 [concrete = constants.%Destroy.facet.7f9]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%tuple.elem0)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc40_17.3(%self.param: ref %.54e) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc40_17.4(%self.param: ref %struct_type.discriminant.payload.1d8) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc40_17.1: ref %.54e = struct_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc40_17.1: %Destroy.type = facet_value constants.%.54e, (constants.%DestroyImpl.impl_witness.3bf, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.77a]
// CHECK:STDOUT:   %.loc40_17.2: %Destroy.type = converted constants.%.54e, %Destroy.facet.loc40_17.1 [concrete = constants.%Destroy.facet.77a]
// CHECK:STDOUT:   %Destroy.facet.loc40_17.2: %Destroy.type = facet_value constants.%.54e, (constants.%DestroyImpl.impl_witness.3bf, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.77a]
// CHECK:STDOUT:   %.loc40_17.3: %Destroy.type = converted constants.%.54e, %Destroy.facet.loc40_17.2 [concrete = constants.%Destroy.facet.77a]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc40_17.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc40_17.1)
// CHECK:STDOUT:   %.loc40_17.4: ref %u1 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc40_17.3: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc40_17.5: %Destroy.type = converted constants.%u1, %Destroy.facet.loc40_17.3 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %Destroy.facet.loc40_17.4: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc40_17.6: %Destroy.type = converted constants.%u1, %Destroy.facet.loc40_17.4 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc40_17.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc40_17.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc40_17.5(%self.param: ref %ControlFlow.4c2) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- repeat.carbon = $repeat
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Inner: type = class_type @Inner [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Outer: type = class_type @Outer [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.228: <witness> = impl_witness @Outer.as.Copy.impl.%Copy.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.d6c: type = pattern_type %Outer [concrete]
// CHECK:STDOUT:   %.50e: Core.Form = init_form %Outer [concrete]
// CHECK:STDOUT:   %return.param_patt.756: %pattern_type.d6c = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.991: %pattern_type.d6c = return_slot_pattern %return.param_patt.756, %Outer [concrete]
// CHECK:STDOUT:   %Outer.as.Copy.impl.Op.type: type = fn_type @Outer.as.Copy.impl.Op [concrete]
// CHECK:STDOUT:   %Outer.as.Copy.impl.Op: %Outer.as.Copy.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %Copy.facet.aba: %Copy.type = facet_value %Outer, (%Copy.impl_witness.228) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.f4d: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.aba) [concrete]
// CHECK:STDOUT:   %Try.type: type = facet_type <@Try> [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %Try.impl_witness.f65: <witness> = impl_witness @Inner.as.Try.impl.%Try.impl_witness_table [concrete]
// CHECK:STDOUT:   %ControlFlow.dfc: type = class_type @ControlFlow, @ControlFlow(%i32, %i32) [concrete]
// CHECK:STDOUT:   %Inner.as.Try.impl.Branch.type: type = fn_type @Inner.as.Try.impl.Branch [concrete]
// CHECK:STDOUT:   %Inner.as.Try.impl.Branch: %Inner.as.Try.impl.Branch.type = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %Try.facet.5c9: %Try.type = facet_value %Inner, (%Try.impl_witness.f65) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.29e: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet.5c9) [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %.fbf: type = custom_layout_type {size=4, align=4, .Continue@0: %tuple.type.294, .Break@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.e33: type = struct_type {.discriminant: %u1, .payload: %.fbf} [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Try.impl_witness.edf: <witness> = impl_witness @Outer.as.Try.impl.%Try.impl_witness_table [concrete]
// CHECK:STDOUT:   %ControlFlow.9df: type = class_type @ControlFlow, @ControlFlow(%Inner, %i32) [concrete]
// CHECK:STDOUT:   %Outer.as.Try.impl.Branch.type: type = fn_type @Outer.as.Try.impl.Branch [concrete]
// CHECK:STDOUT:   %Outer.as.Try.impl.Branch: %Outer.as.Try.impl.Branch.type = struct_value () [concrete]
// CHECK:STDOUT:   %Outer.as.Try.impl.FromBreak.type: type = fn_type @Outer.as.Try.impl.FromBreak [concrete]
// CHECK:STDOUT:   %Outer.as.Try.impl.FromBreak: %Outer.as.Try.impl.FromBreak.type = struct_value () [concrete]
// CHECK:STDOUT:   %Try.facet.a46: %Try.type = facet_value %Outer, (%Try.impl_witness.edf) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.f8f: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet.a46) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type.f9e: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Try.facet.a46) [concrete]
// CHECK:STDOUT:   %tuple.type.c08: type = tuple_type (%Inner) [concrete]
// CHECK:STDOUT:   %.17c: type = custom_layout_type {size=4, align=4, .Continue@0: %tuple.type.c08, .Break@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.81f: type = struct_type {.discriminant: %u1, .payload: %.17c} [concrete]
// CHECK:STDOUT:   %.3b4: type = fn_type_with_self_type %Copy.WithSelf.Op.type.f4d, %Copy.facet.aba [concrete]
// CHECK:STDOUT:   %x.param_patt: %pattern_type.d6c = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.3db: %pattern_type.d6c = wrapper_binding_pattern x, %x.param_patt [concrete]
// CHECK:STDOUT:   %Twice.type: type = fn_type @Twice [concrete]
// CHECK:STDOUT:   %Twice: %Twice.type = struct_value () [concrete]
// CHECK:STDOUT:   %v.patt: %pattern_type.d94 = ref_binding_pattern v [concrete]
// CHECK:STDOUT:   %v.var_patt: %pattern_type.d94 = var_pattern %v.patt [concrete]
// CHECK:STDOUT:   %.3bb: type = fn_type_with_self_type %Try.WithSelf.Branch.type.f8f, %Try.facet.a46 [concrete]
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
// CHECK:STDOUT:   %.f86: type = fn_type_with_self_type %Try.WithSelf.FromBreak.type.f9e, %Try.facet.a46 [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc47_17.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc47_17.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc47_17.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.3: %SubobjectDestroy.WithSelf.Op.type.6870fd.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.3c6: %SubobjectDestroy.type = facet_value %Inner, (%custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.1c7: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.3c6) [concrete]
// CHECK:STDOUT:   %Destroy.facet.f1a: %Destroy.type = facet_value %Inner, (%DestroyImpl.impl_witness.1c7, %custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c2b: %Destroy.type = facet_value %i32, (%DestroyImpl.impl_witness.077, %custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.6: type = fn_type @SubobjectDestroy.WithSelf.Op.loc47_17.6 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.6: %SubobjectDestroy.WithSelf.Op.type.6870fd.6 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.6: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.6), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.f3b: %SubobjectDestroy.type = facet_value %.17c, (%custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.231: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.f3b) [concrete]
// CHECK:STDOUT:   %Destroy.facet.e24: %Destroy.type = facet_value %.17c, (%DestroyImpl.impl_witness.231, %custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.b66: %SubobjectDestroy.type = facet_value %u1, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.1e5: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.b66) [concrete]
// CHECK:STDOUT:   %Destroy.facet.e08: %Destroy.type = facet_value %u1, (%DestroyImpl.impl_witness.1e5, %custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.8: type = fn_type @SubobjectDestroy.WithSelf.Op.loc47_17.8 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.8: %SubobjectDestroy.WithSelf.Op.type.6870fd.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.52d: %SubobjectDestroy.type = facet_value %ControlFlow.9df, (%custom_witness.b80ef6.8) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.fef: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.52d) [concrete]
// CHECK:STDOUT:   %Destroy.facet.f6b: %Destroy.type = facet_value %ControlFlow.9df, (%DestroyImpl.impl_witness.fef, %custom_witness.b80ef6.8) [concrete]
// CHECK:STDOUT:   %.e61: type = fn_type_with_self_type %Try.WithSelf.Branch.type.29e, %Try.facet.5c9 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.9: type = fn_type @SubobjectDestroy.WithSelf.Op.loc47_18.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.9: %SubobjectDestroy.WithSelf.Op.type.6870fd.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.329: %SubobjectDestroy.type = facet_value %.fbf, (%custom_witness.b80ef6.9) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d40: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.329) [concrete]
// CHECK:STDOUT:   %Destroy.facet.eb0: %Destroy.type = facet_value %.fbf, (%DestroyImpl.impl_witness.d40, %custom_witness.b80ef6.9) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.11: type = fn_type @SubobjectDestroy.WithSelf.Op.loc47_18.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.11: %SubobjectDestroy.WithSelf.Op.type.6870fd.11 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.11: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.11), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.929: %SubobjectDestroy.type = facet_value %ControlFlow.dfc, (%custom_witness.b80ef6.11) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.f67: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.929) [concrete]
// CHECK:STDOUT:   %Destroy.facet.7c5: %Destroy.type = facet_value %ControlFlow.dfc, (%DestroyImpl.impl_witness.f67, %custom_witness.b80ef6.11) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.a1d: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.3c1: %Int.as.Copy.impl.Op.type.a1d = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.8af: <witness> = impl_witness imports.%Copy.impl_witness_table.f44, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.95d: %Copy.type = facet_value %i32, (%Copy.impl_witness.8af) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.f76: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.95d) [concrete]
// CHECK:STDOUT:   %.2b9: type = fn_type_with_self_type %Copy.WithSelf.Op.type.f76, %Copy.facet.95d [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.648: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.cae: %Int.as.Copy.impl.Op.type.648 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.cae, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.685: @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.60e)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.79a = impl_witness_table (%Core.import_ref.685), @Core.IntLiteral.as.ImplicitAs.impl.bd8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.deb: @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.11d) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.08c)]
// CHECK:STDOUT:   %Core.import_ref.64b = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.2b8 = impl_witness_table (%Core.import_ref.deb, %Core.import_ref.64b), @UInt.as.EqWith.impl.4ed [concrete]
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.72f: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.a1d) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.3c1)]
// CHECK:STDOUT:   %Copy.impl_witness_table.f44 = impl_witness_table (%Core.import_ref.72f), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Twice.decl: %Twice.type = fn_decl @Twice [concrete = constants.%Twice] {
// CHECK:STDOUT:     %x.param_patt: %pattern_type.d6c = value_param_pattern [concrete = constants.%x.param_patt]
// CHECK:STDOUT:     %x.patt: %pattern_type.d6c = wrapper_binding_pattern x, %x.param_patt [concrete = constants.%x.patt.3db]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d6c = out_param_pattern [concrete = constants.%return.param_patt.756]
// CHECK:STDOUT:     %return.patt: %pattern_type.d6c = return_slot_pattern %return.param_patt, %Outer.ref.loc46_23 [concrete = constants.%return.patt.991]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Outer.ref.loc46_23: type = name_ref Outer, file.%Outer.decl [concrete = constants.%Outer]
// CHECK:STDOUT:     %.loc46: Core.Form = init_form %Outer.ref.loc46_23 [concrete = constants.%.50e]
// CHECK:STDOUT:     %x.param: %Outer = value_param call_param0
// CHECK:STDOUT:     %Outer.ref.loc46_13: type = name_ref Outer, file.%Outer.decl [concrete = constants.%Outer]
// CHECK:STDOUT:     %x: %Outer = wrapper_binding x, %x.param
// CHECK:STDOUT:     %return.param: ref %Outer = out_param call_param1
// CHECK:STDOUT:     %return: ref %Outer = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Twice(%x.param: %Outer) -> out %return.param: %Outer {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %v.var: ref %i32 = var_storage %v.var_patt
// CHECK:STDOUT:   %x.ref: %Outer = name_ref x, %x
// CHECK:STDOUT:   %impl.elem2.loc47_17: %.3bb = impl_witness_access constants.%Try.impl_witness.edf, element2 [concrete = constants.%Outer.as.Try.impl.Branch]
// CHECK:STDOUT:   %bound_method.loc47_17.1: <bound method> = bound_method %x.ref, %impl.elem2.loc47_17
// CHECK:STDOUT:   %.loc47_17.1: ref %ControlFlow.9df = temporary_storage
// CHECK:STDOUT:   %Outer.as.Try.impl.Branch.call: init %ControlFlow.9df to %.loc47_17.1 = call %bound_method.loc47_17.1(%x.ref)
// CHECK:STDOUT:   %.loc47_17.2: ref %ControlFlow.9df = temporary %.loc47_17.1, %Outer.as.Try.impl.Branch.call
// CHECK:STDOUT:   %int_1.loc47_17: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc47_17.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc47_17.2: <bound method> = bound_method %int_1.loc47_17, %impl.elem0.loc47_17.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143]
// CHECK:STDOUT:   %specific_fn.loc47_17.1: <specific function> = specific_function %impl.elem0.loc47_17.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc47_17.3: <bound method> = bound_method %int_1.loc47_17, %specific_fn.loc47_17.1 [concrete = constants.%bound_method.47f]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc47_17: init %u1 = call %bound_method.loc47_17.3(%int_1.loc47_17) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc47_17.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc47_17 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc47_17.4: %u1 = converted %int_1.loc47_17, %.loc47_17.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc47_17.5: ref %u1 = class_element_access %.loc47_17.2, element0
// CHECK:STDOUT:   %impl.elem0.loc47_17.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc47_17.4: <bound method> = bound_method %.loc47_17.4, %impl.elem0.loc47_17.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc47_17.2: <specific function> = specific_function %impl.elem0.loc47_17.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc47_17.5: <bound method> = bound_method %.loc47_17.4, %specific_fn.loc47_17.2 [concrete = constants.%bound_method.87c]
// CHECK:STDOUT:   %.loc47_17.6: %u1 = acquire_value %.loc47_17.5
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc47_17: init bool = call %bound_method.loc47_17.5(%.loc47_17.4, %.loc47_17.6)
// CHECK:STDOUT:   %.loc47_17.7: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc47_17
// CHECK:STDOUT:   %.loc47_17.8: bool = converted %UInt.as.EqWith.impl.Equal.call.loc47_17, %.loc47_17.7
// CHECK:STDOUT:   if %.loc47_17.8 br !.loc47_17.1 else br !.loc47_17.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc47_17.1:
// CHECK:STDOUT:   %.loc47_17.9: ref %.17c = class_element_access %.loc47_17.2, element1
// CHECK:STDOUT:   %.loc47_17.10: ref %tuple.type.294 = class_element_access %.loc47_17.9, element1
// CHECK:STDOUT:   %tuple.elem0.loc47_17.1: ref %i32 = tuple_access %.loc47_17.10, element0
// CHECK:STDOUT:   %.loc47_17.11: %i32 = acquire_value %tuple.elem0.loc47_17.1
// CHECK:STDOUT:   %Try.facet.loc47_17: %Try.type = facet_value constants.%Outer, (constants.%Try.impl_witness.edf) [concrete = constants.%Try.facet.a46]
// CHECK:STDOUT:   %.loc47_17.12: %Try.type = converted constants.%Outer, %Try.facet.loc47_17 [concrete = constants.%Try.facet.a46]
// CHECK:STDOUT:   %impl.elem3.loc47_17: %.f86 = impl_witness_access constants.%Try.impl_witness.edf, element3 [concrete = constants.%Outer.as.Try.impl.FromBreak]
// CHECK:STDOUT:   %Outer.as.Try.impl.FromBreak.call.loc47_17: init %Outer = call %impl.elem3.loc47_17(%.loc47_17.11)
// CHECK:STDOUT:   %Destroy.facet.loc47_17.1: %Destroy.type = facet_value constants.%ControlFlow.9df, (constants.%DestroyImpl.impl_witness.fef, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.f6b]
// CHECK:STDOUT:   %.loc47_17.13: %Destroy.type = converted constants.%ControlFlow.9df, %Destroy.facet.loc47_17.1 [concrete = constants.%Destroy.facet.f6b]
// CHECK:STDOUT:   %Destroy.facet.loc47_17.2: %Destroy.type = facet_value constants.%ControlFlow.9df, (constants.%DestroyImpl.impl_witness.fef, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.f6b]
// CHECK:STDOUT:   %.loc47_17.14: %Destroy.type = converted constants.%ControlFlow.9df, %Destroy.facet.loc47_17.2 [concrete = constants.%Destroy.facet.f6b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc47_17.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc47_17.2)
// CHECK:STDOUT:   %Destroy.facet.loc47_3.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc47_3.1: %Destroy.type = converted constants.%i32, %Destroy.facet.loc47_3.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc47_3.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc47_3.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc47_3.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc47_3.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%v.var)
// CHECK:STDOUT:   return %Outer.as.Try.impl.FromBreak.call.loc47_17
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc47_17.2:
// CHECK:STDOUT:   %.loc47_17.15: ref %.17c = class_element_access %.loc47_17.2, element1
// CHECK:STDOUT:   %.loc47_17.16: ref %tuple.type.c08 = class_element_access %.loc47_17.15, element0
// CHECK:STDOUT:   %tuple.elem0.loc47_17.2: ref %Inner = tuple_access %.loc47_17.16, element0
// CHECK:STDOUT:   %.loc47_17.17: %Inner = acquire_value %tuple.elem0.loc47_17.2
// CHECK:STDOUT:   %impl.elem2.loc47_18: %.e61 = impl_witness_access constants.%Try.impl_witness.f65, element2 [concrete = constants.%Inner.as.Try.impl.Branch]
// CHECK:STDOUT:   %bound_method.loc47_18.1: <bound method> = bound_method %.loc47_17.17, %impl.elem2.loc47_18
// CHECK:STDOUT:   %.loc47_18.1: ref %ControlFlow.dfc = temporary_storage
// CHECK:STDOUT:   %Inner.as.Try.impl.Branch.call: init %ControlFlow.dfc to %.loc47_18.1 = call %bound_method.loc47_18.1(%.loc47_17.17)
// CHECK:STDOUT:   %.loc47_18.2: ref %ControlFlow.dfc = temporary %.loc47_18.1, %Inner.as.Try.impl.Branch.call
// CHECK:STDOUT:   %int_1.loc47_18: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc47_18.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc47_18.2: <bound method> = bound_method %int_1.loc47_18, %impl.elem0.loc47_18.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143]
// CHECK:STDOUT:   %specific_fn.loc47_18.1: <specific function> = specific_function %impl.elem0.loc47_18.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc47_18.3: <bound method> = bound_method %int_1.loc47_18, %specific_fn.loc47_18.1 [concrete = constants.%bound_method.47f]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc47_18: init %u1 = call %bound_method.loc47_18.3(%int_1.loc47_18) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc47_18.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc47_18 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc47_18.4: %u1 = converted %int_1.loc47_18, %.loc47_18.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc47_18.5: ref %u1 = class_element_access %.loc47_18.2, element0
// CHECK:STDOUT:   %impl.elem0.loc47_18.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc47_18.4: <bound method> = bound_method %.loc47_18.4, %impl.elem0.loc47_18.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc47_18.2: <specific function> = specific_function %impl.elem0.loc47_18.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc47_18.5: <bound method> = bound_method %.loc47_18.4, %specific_fn.loc47_18.2 [concrete = constants.%bound_method.87c]
// CHECK:STDOUT:   %.loc47_18.6: %u1 = acquire_value %.loc47_18.5
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc47_18: init bool = call %bound_method.loc47_18.5(%.loc47_18.4, %.loc47_18.6)
// CHECK:STDOUT:   %.loc47_18.7: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc47_18
// CHECK:STDOUT:   %.loc47_18.8: bool = converted %UInt.as.EqWith.impl.Equal.call.loc47_18, %.loc47_18.7
// CHECK:STDOUT:   if %.loc47_18.8 br !.loc47_18.1 else br !.loc47_18.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc47_18.1:
// CHECK:STDOUT:   %.loc47_18.9: ref %.fbf = class_element_access %.loc47_18.2, element1
// CHECK:STDOUT:   %.loc47_18.10: ref %tuple.type.294 = class_element_access %.loc47_18.9, element1
// CHECK:STDOUT:   %tuple.elem0.loc47_18.1: ref %i32 = tuple_access %.loc47_18.10, element0
// CHECK:STDOUT:   %.loc47_18.11: %i32 = acquire_value %tuple.elem0.loc47_18.1
// CHECK:STDOUT:   %Try.facet.loc47_18: %Try.type = facet_value constants.%Outer, (constants.%Try.impl_witness.edf) [concrete = constants.%Try.facet.a46]
// CHECK:STDOUT:   %.loc47_18.12: %Try.type = converted constants.%Outer, %Try.facet.loc47_18 [concrete = constants.%Try.facet.a46]
// CHECK:STDOUT:   %impl.elem3.loc47_18: %.f86 = impl_witness_access constants.%Try.impl_witness.edf, element3 [concrete = constants.%Outer.as.Try.impl.FromBreak]
// CHECK:STDOUT:   %Outer.as.Try.impl.FromBreak.call.loc47_18: init %Outer = call %impl.elem3.loc47_18(%.loc47_18.11)
// CHECK:STDOUT:   %Destroy.facet.loc47_18.1: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.11) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc47_18.13: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc47_18.1 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %Destroy.facet.loc47_18.2: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.11) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc47_18.14: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc47_18.2 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc47_18.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%.loc47_18.2)
// CHECK:STDOUT:   %Destroy.facet.loc47_17.3: %Destroy.type = facet_value constants.%ControlFlow.9df, (constants.%DestroyImpl.impl_witness.fef, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.f6b]
// CHECK:STDOUT:   %.loc47_17.18: %Destroy.type = converted constants.%ControlFlow.9df, %Destroy.facet.loc47_17.3 [concrete = constants.%Destroy.facet.f6b]
// CHECK:STDOUT:   %Destroy.facet.loc47_17.4: %Destroy.type = facet_value constants.%ControlFlow.9df, (constants.%DestroyImpl.impl_witness.fef, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.f6b]
// CHECK:STDOUT:   %.loc47_17.19: %Destroy.type = converted constants.%ControlFlow.9df, %Destroy.facet.loc47_17.4 [concrete = constants.%Destroy.facet.f6b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc47_17.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%.loc47_17.2)
// CHECK:STDOUT:   %Destroy.facet.loc47_3.3: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc47_3.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc47_3.3 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc47_3.4: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc47_3.4: %Destroy.type = converted constants.%i32, %Destroy.facet.loc47_3.4 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc47_3.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.5(%v.var)
// CHECK:STDOUT:   return %Outer.as.Try.impl.FromBreak.call.loc47_18
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc47_18.2:
// CHECK:STDOUT:   %.loc47_18.15: ref %.fbf = class_element_access %.loc47_18.2, element1
// CHECK:STDOUT:   %.loc47_18.16: ref %tuple.type.294 = class_element_access %.loc47_18.15, element0
// CHECK:STDOUT:   %tuple.elem0.loc47_18.2: ref %i32 = tuple_access %.loc47_18.16, element0
// CHECK:STDOUT:   %.loc47_18.17: %i32 = acquire_value %tuple.elem0.loc47_18.2
// CHECK:STDOUT:   %impl.elem0.loc47_18.3: %.2b9 = impl_witness_access constants.%Copy.impl_witness.8af, element0 [concrete = constants.%Int.as.Copy.impl.Op.cae]
// CHECK:STDOUT:   %bound_method.loc47_18.6: <bound method> = bound_method %.loc47_18.17, %impl.elem0.loc47_18.3
// CHECK:STDOUT:   %specific_fn.loc47_18.3: <specific function> = specific_function %impl.elem0.loc47_18.3, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc47_18.7: <bound method> = bound_method %.loc47_18.17, %specific_fn.loc47_18.3
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc47_18.7(%.loc47_18.17)
// CHECK:STDOUT:   assign %v.var, %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:   %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %v: ref %i32 = wrapper_binding v, %v.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %v.patt: %pattern_type.d94 = ref_binding_pattern v [concrete = constants.%v.patt]
// CHECK:STDOUT:     %v.var_patt: %pattern_type.d94 = var_pattern %v.patt [concrete = constants.%v.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %v.ref: ref %i32 = name_ref v, %v
// CHECK:STDOUT:   %Outer.ref.loc48: type = name_ref Outer, file.%Outer.decl [concrete = constants.%Outer]
// CHECK:STDOUT:   %.loc48_12.1: ref %Outer = as_compatible %v.ref
// CHECK:STDOUT:   %.loc48_12.2: ref %Outer = converted %v.ref, %.loc48_12.1
// CHECK:STDOUT:   %.loc48_12.3: %Outer = acquire_value %.loc48_12.2
// CHECK:STDOUT:   %impl.elem0.loc48: %.3b4 = impl_witness_access constants.%Copy.impl_witness.228, element0 [concrete = constants.%Outer.as.Copy.impl.Op]
// CHECK:STDOUT:   %bound_method.loc48: <bound method> = bound_method %.loc48_12.3, %impl.elem0.loc48
// CHECK:STDOUT:   %Outer.as.Copy.impl.Op.call: init %Outer = call %bound_method.loc48(%.loc48_12.3)
// CHECK:STDOUT:   %Destroy.facet.loc47_18.3: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.11) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc47_18.18: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc47_18.3 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %Destroy.facet.loc47_18.4: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.11) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc47_18.19: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc47_18.4 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc47_18.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.6(%.loc47_18.2)
// CHECK:STDOUT:   %Destroy.facet.loc47_17.5: %Destroy.type = facet_value constants.%ControlFlow.9df, (constants.%DestroyImpl.impl_witness.fef, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.f6b]
// CHECK:STDOUT:   %.loc47_17.20: %Destroy.type = converted constants.%ControlFlow.9df, %Destroy.facet.loc47_17.5 [concrete = constants.%Destroy.facet.f6b]
// CHECK:STDOUT:   %Destroy.facet.loc47_17.6: %Destroy.type = facet_value constants.%ControlFlow.9df, (constants.%DestroyImpl.impl_witness.fef, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.f6b]
// CHECK:STDOUT:   %.loc47_17.21: %Destroy.type = converted constants.%ControlFlow.9df, %Destroy.facet.loc47_17.6 [concrete = constants.%Destroy.facet.f6b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc47_17.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.7(%.loc47_17.2)
// CHECK:STDOUT:   %Destroy.facet.loc47_3.5: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc47_3.5: %Destroy.type = converted constants.%i32, %Destroy.facet.loc47_3.5 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc47_3.6: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc47_3.6: %Destroy.type = converted constants.%i32, %Destroy.facet.loc47_3.6 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc47_3.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.8(%v.var)
// CHECK:STDOUT:   return %Outer.as.Copy.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc47_17.1(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc47_17.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc47_17.3(%self.param: ref %Inner) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc47_17.4(%self.param: ref %tuple.type.c08) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %tuple.elem0: ref %Inner = tuple_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc47_17.1: %Destroy.type = facet_value constants.%Inner, (constants.%DestroyImpl.impl_witness.1c7, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.f1a]
// CHECK:STDOUT:   %.loc47_17.1: %Destroy.type = converted constants.%Inner, %Destroy.facet.loc47_17.1 [concrete = constants.%Destroy.facet.f1a]
// CHECK:STDOUT:   %Destroy.facet.loc47_17.2: %Destroy.type = facet_value constants.%Inner, (constants.%DestroyImpl.impl_witness.1c7, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.f1a]
// CHECK:STDOUT:   %.loc47_17.2: %Destroy.type = converted constants.%Inner, %Destroy.facet.loc47_17.2 [concrete = constants.%Destroy.facet.f1a]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%tuple.elem0)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc47_17.5(%self.param: ref %tuple.type.294) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %tuple.elem0: ref %i32 = tuple_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc47_17.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc47_17.1: %Destroy.type = converted constants.%i32, %Destroy.facet.loc47_17.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc47_17.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc47_17.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc47_17.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%tuple.elem0)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc47_17.6(%self.param: ref %.17c) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc47_17.7(%self.param: ref %struct_type.discriminant.payload.81f) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc47_17.1: ref %.17c = struct_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc47_17.1: %Destroy.type = facet_value constants.%.17c, (constants.%DestroyImpl.impl_witness.231, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.e24]
// CHECK:STDOUT:   %.loc47_17.2: %Destroy.type = converted constants.%.17c, %Destroy.facet.loc47_17.1 [concrete = constants.%Destroy.facet.e24]
// CHECK:STDOUT:   %Destroy.facet.loc47_17.2: %Destroy.type = facet_value constants.%.17c, (constants.%DestroyImpl.impl_witness.231, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.e24]
// CHECK:STDOUT:   %.loc47_17.3: %Destroy.type = converted constants.%.17c, %Destroy.facet.loc47_17.2 [concrete = constants.%Destroy.facet.e24]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc47_17.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc47_17.1)
// CHECK:STDOUT:   %.loc47_17.4: ref %u1 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc47_17.3: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc47_17.5: %Destroy.type = converted constants.%u1, %Destroy.facet.loc47_17.3 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %Destroy.facet.loc47_17.4: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc47_17.6: %Destroy.type = converted constants.%u1, %Destroy.facet.loc47_17.4 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc47_17.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc47_17.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc47_17.8(%self.param: ref %ControlFlow.9df) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc47_18.1(%self.param: ref %.fbf) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc47_18.2(%self.param: ref %struct_type.discriminant.payload.e33) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc47_18.1: ref %.fbf = struct_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc47_18.1: %Destroy.type = facet_value constants.%.fbf, (constants.%DestroyImpl.impl_witness.d40, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.eb0]
// CHECK:STDOUT:   %.loc47_18.2: %Destroy.type = converted constants.%.fbf, %Destroy.facet.loc47_18.1 [concrete = constants.%Destroy.facet.eb0]
// CHECK:STDOUT:   %Destroy.facet.loc47_18.2: %Destroy.type = facet_value constants.%.fbf, (constants.%DestroyImpl.impl_witness.d40, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.eb0]
// CHECK:STDOUT:   %.loc47_18.3: %Destroy.type = converted constants.%.fbf, %Destroy.facet.loc47_18.2 [concrete = constants.%Destroy.facet.eb0]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc47_18.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc47_18.1)
// CHECK:STDOUT:   %.loc47_18.4: ref %u1 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc47_18.3: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc47_18.5: %Destroy.type = converted constants.%u1, %Destroy.facet.loc47_18.3 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %Destroy.facet.loc47_18.4: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc47_18.6: %Destroy.type = converted constants.%u1, %Destroy.facet.loc47_18.4 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc47_18.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc47_18.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc47_18.3(%self.param: ref %ControlFlow.dfc) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- generic.carbon = $generic
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen.e58: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.9a587c.1: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.3a0592.1: %pattern_type.9a587c.1 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %E.patt: %pattern_type.9a587c.1 = symbolic_binding_pattern E, 1 [symbolic]
// CHECK:STDOUT:   %E: type = symbolic_binding E, 1 [symbolic]
// CHECK:STDOUT:   %MyResult.type: type = parameterized_class_name_type @MyResult [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %MyResult.generic: %MyResult.type = struct_value () [concrete]
// CHECK:STDOUT:   %MyResult.e2e93f.1: type = class_type @MyResult, @MyResult(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %pattern_type.51d1c4.1: type = pattern_type %T.67d [symbolic]
// CHECK:STDOUT:   %pattern_type.946bb9.1: type = pattern_type %E [symbolic]
// CHECK:STDOUT:   %e.param_patt.92c2b1.1: %pattern_type.946bb9.1 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %e.patt.814478.1: %pattern_type.946bb9.1 = wrapper_binding_pattern e, %e.param_patt.92c2b1.1 [symbolic]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %UInt.type: type = parameterized_class_name_type @UInt [concrete]
// CHECK:STDOUT:   %UInt.generic: %UInt.type = struct_value () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %require_complete.9443dd.1: <witness> = require_complete_type %T.67d [symbolic]
// CHECK:STDOUT:   %tuple.type.026b76.1: type = tuple_type (%T.67d) [symbolic]
// CHECK:STDOUT:   %require_complete.441886.1: <witness> = require_complete_type %E [symbolic]
// CHECK:STDOUT:   %.a536d7.1: Core.Form = init_form %MyResult.e2e93f.1 [symbolic]
// CHECK:STDOUT:   %pattern_type.070479.1: type = pattern_type %MyResult.e2e93f.1 [symbolic]
// CHECK:STDOUT:   %return.param_patt.598e41.1: %pattern_type.070479.1 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.68e102.1: %pattern_type.070479.1 = return_slot_pattern %return.param_patt.598e41.1, %MyResult.e2e93f.1 [symbolic]
// CHECK:STDOUT:   %MyResult.Success.type.375942.1: type = fn_type @MyResult.Success, @MyResult(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %MyResult.Success.d8de1c.1: %MyResult.Success.type.375942.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %require_complete.ba86d3.1: <witness> = require_complete_type %MyResult.e2e93f.1 [symbolic]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.2a3: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.60e: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.51b: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.79a, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d15: %ImplicitAs.type.2a3 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.51b) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.cbf: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.d15) [concrete]
// CHECK:STDOUT:   %.c58: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.cbf, %ImplicitAs.facet.d15 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.470: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.837: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.470 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.470, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.ff6: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3 [concrete]
// CHECK:STDOUT:   %int_0.97a: %u1 = int_value 0 [concrete]
// CHECK:STDOUT:   %MyResult.Failure.type.fc4a92.1: type = fn_type @MyResult.Failure, @MyResult(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %MyResult.Failure.fdaeb7.1: %MyResult.Failure.type.fc4a92.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.470 [concrete]
// CHECK:STDOUT:   %bound_method.47f: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3 [concrete]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %Try.type: type = facet_type <@Try> [concrete]
// CHECK:STDOUT:   %Self.cc4: %Try.type = symbolic_binding Self, 0 [symbolic]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type.c8a: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Self.cc4) [symbolic]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.e6e: %Try.WithSelf.FromBreak.type.c8a = struct_value () [symbolic]
// CHECK:STDOUT:   %ControlFlow.type: type = parameterized_class_name_type @ControlFlow [concrete]
// CHECK:STDOUT:   %ControlFlow.generic: %ControlFlow.type = struct_value () [concrete]
// CHECK:STDOUT:   %.Self.frozen.5e9: %Try.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %.Self.frozen.as_type: type = facet_access_type %.Self.frozen.5e9 [symbolic_self]
// CHECK:STDOUT:   %Try.assoc_type: type = assoc_entity_type @Try [concrete]
// CHECK:STDOUT:   %assoc0.de3: %Try.assoc_type = assoc_entity element0, imports.%Core.import_ref.c56 [concrete]
// CHECK:STDOUT:   %assoc1.f63: %Try.assoc_type = assoc_entity element1, imports.%Core.import_ref.9a99 [concrete]
// CHECK:STDOUT:   %.Self.8f4: %Try.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %v.patt.291: %pattern_type.51d1c4.1 = value_binding_pattern v [symbolic]
// CHECK:STDOUT:   %pattern_type.b26: type = pattern_type %tuple.type.026b76.1 [symbolic]
// CHECK:STDOUT:   %.946: %pattern_type.b26 = tuple_pattern (%v.patt.291) [symbolic]
// CHECK:STDOUT:   %EqWith.type.f77: type = generic_interface_type @EqWith [concrete]
// CHECK:STDOUT:   %EqWith.generic: %EqWith.type.f77 = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.ef7: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.11d: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.4ed(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.08c: %UInt.as.EqWith.impl.Equal.type.11d = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.975: <witness> = impl_witness imports.%EqWith.impl_witness_table.2b8, @UInt.as.EqWith.impl.4ed(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.3a7: %EqWith.type.ef7 = facet_value %u1, (%EqWith.impl_witness.975) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.1b0: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.3a7) [concrete]
// CHECK:STDOUT:   %.cc4: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.1b0, %EqWith.facet.3a7 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.824: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.4ed(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.d82: %UInt.as.EqWith.impl.Equal.type.824 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.916: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.d82 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.3ce: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.d82, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.cee: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.specific_fn.3ce [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.b10: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.d82 [concrete]
// CHECK:STDOUT:   %bound_method.87c: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.3ce [concrete]
// CHECK:STDOUT:   %MyResult.Failure.specific_fn: <specific function> = specific_function %MyResult.Failure.fdaeb7.1, @MyResult.Failure(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %MakeMR.type: type = fn_type @MakeMR [concrete]
// CHECK:STDOUT:   %MakeMR: %MakeMR.type = struct_value () [concrete]
// CHECK:STDOUT:   %Discard.type: type = fn_type @Discard [concrete]
// CHECK:STDOUT:   %Discard: %Discard.type = struct_value () [concrete]
// CHECK:STDOUT:   %Try.lookup_impl_witness.73a: <witness> = lookup_impl_witness %.Self.frozen.5e9, @Try [symbolic_self]
// CHECK:STDOUT:   %impl.elem1.660: type = impl_witness_access %Try.lookup_impl_witness.73a, element1 [symbolic_self]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Try.lookup_impl_witness.775: <witness> = lookup_impl_witness %.Self.8f4, @Try [symbolic_self]
// CHECK:STDOUT:   %impl.elem1.d8a: type = impl_witness_access %Try.lookup_impl_witness.775, element1 [symbolic_self]
// CHECK:STDOUT:   %Try_where.type.9c1: type = facet_type <@Try where %impl.elem1.d8a = %i32> [concrete]
// CHECK:STDOUT:   %pattern_type.4ca: type = pattern_type %Try_where.type.9c1 [concrete]
// CHECK:STDOUT:   %R.patt: %pattern_type.4ca = symbolic_binding_pattern R, 0 [symbolic]
// CHECK:STDOUT:   %R: %Try_where.type.9c1 = symbolic_binding R, 0 [symbolic]
// CHECK:STDOUT:   %R.as_type: type = facet_access_type %R [symbolic]
// CHECK:STDOUT:   %pattern_type.b9a: type = pattern_type %R.as_type [symbolic]
// CHECK:STDOUT:   %r.param_patt: %pattern_type.b9a = value_param_pattern [symbolic]
// CHECK:STDOUT:   %r.patt: %pattern_type.b9a = wrapper_binding_pattern r, %r.param_patt [symbolic]
// CHECK:STDOUT:   %.b27: Core.Form = init_form %R.as_type [symbolic]
// CHECK:STDOUT:   %return.param_patt.71c: %pattern_type.b9a = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.c2e: %pattern_type.b9a = return_slot_pattern %return.param_patt.71c, %R.as_type [symbolic]
// CHECK:STDOUT:   %PropagateOnly.type: type = fn_type @PropagateOnly [concrete]
// CHECK:STDOUT:   %PropagateOnly: %PropagateOnly.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.201: <witness> = require_complete_type %R.as_type [symbolic]
// CHECK:STDOUT:   %Try.lookup_impl_witness.529: <witness> = lookup_impl_witness %R, @Try [symbolic]
// CHECK:STDOUT:   %Try.facet.f66: %Try.type = facet_value %R.as_type, (%Try.lookup_impl_witness.529) [symbolic]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.9a8: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet.f66) [symbolic]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type.ab4: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Try.facet.f66) [symbolic]
// CHECK:STDOUT:   %impl.elem0.39c: type = impl_witness_access %Try.lookup_impl_witness.529, element0 [symbolic]
// CHECK:STDOUT:   %require_complete.fde: <witness> = require_complete_type %impl.elem0.39c [symbolic]
// CHECK:STDOUT:   %pattern_type.747: type = pattern_type %impl.elem0.39c [symbolic]
// CHECK:STDOUT:   %c.patt: %pattern_type.747 = value_binding_pattern c [symbolic]
// CHECK:STDOUT:   %.00d: type = fn_type_with_self_type %Try.WithSelf.Branch.type.9a8, %Try.facet.f66 [symbolic]
// CHECK:STDOUT:   %impl.elem2.e8d: %.00d = impl_witness_access %Try.lookup_impl_witness.529, element2 [symbolic]
// CHECK:STDOUT:   %ControlFlow.402: type = class_type @ControlFlow, @ControlFlow(%impl.elem0.39c, %i32) [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.10c: <specific function> = specific_impl_function %impl.elem2.e8d, @Try.WithSelf.Branch(%Try.facet.f66) [symbolic]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %tuple.type.db0: type = tuple_type (%impl.elem0.39c) [symbolic]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %.47b: type = custom_layout_type {size=0, align=0, .Continue@0: %tuple.type.db0, .Break@0: %tuple.type.294} [symbolic]
// CHECK:STDOUT:   %assoc3: %Try.assoc_type = assoc_entity element3, imports.%Core.import_ref.547 [concrete]
// CHECK:STDOUT:   %.b7a: type = fn_type_with_self_type %Try.WithSelf.FromBreak.type.ab4, %Try.facet.f66 [symbolic]
// CHECK:STDOUT:   %impl.elem3.e5c: %.b7a = impl_witness_access %Try.lookup_impl_witness.529, element3 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.bb1: <specific function> = specific_impl_function %impl.elem3.e5c, @Try.WithSelf.FromBreak(%Try.facet.f66) [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.cd7: <witness> = lookup_impl_witness %ControlFlow.402, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.74f: <witness> = lookup_impl_witness %ControlFlow.402, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %Destroy.facet.8ad: %Destroy.type = facet_value %ControlFlow.402, (%DestroyImpl.lookup_impl_witness.cd7, %SubobjectDestroy.lookup_impl_witness.74f) [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.6b0: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.d73: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.fc6: %ImplicitAs.type.6b0 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.d73) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.58f: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %.33a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.58f, %ImplicitAs.facet.fc6 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.762: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.036: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8 [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT:   %mr.param_patt: %pattern_type.070479.1 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %mr.patt.ee7: %pattern_type.070479.1 = wrapper_binding_pattern mr, %mr.param_patt [symbolic]
// CHECK:STDOUT:   %PropagateChoice.type: type = fn_type @PropagateChoice [concrete]
// CHECK:STDOUT:   %PropagateChoice: %PropagateChoice.type = struct_value () [concrete]
// CHECK:STDOUT:   %Try.lookup_impl_witness.54a: <witness> = lookup_impl_witness %MyResult.e2e93f.1, @Try [symbolic]
// CHECK:STDOUT:   %Try.facet.4b2: %Try.type = facet_value %MyResult.e2e93f.1, (%Try.lookup_impl_witness.54a) [symbolic]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.f7b: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet.4b2) [symbolic]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type.56a: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Try.facet.4b2) [symbolic]
// CHECK:STDOUT:   %.2f0: type = fn_type_with_self_type %Try.WithSelf.Branch.type.f7b, %Try.facet.4b2 [symbolic]
// CHECK:STDOUT:   %impl.elem2.2a1: %.2f0 = impl_witness_access %Try.lookup_impl_witness.54a, element2 [symbolic]
// CHECK:STDOUT:   %impl.elem0.517: type = impl_witness_access %Try.lookup_impl_witness.54a, element0 [symbolic]
// CHECK:STDOUT:   %impl.elem1.e40: type = impl_witness_access %Try.lookup_impl_witness.54a, element1 [symbolic]
// CHECK:STDOUT:   %ControlFlow.4a8: type = class_type @ControlFlow, @ControlFlow(%impl.elem0.517, %impl.elem1.e40) [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.7e7: <specific function> = specific_impl_function %impl.elem2.2a1, @Try.WithSelf.Branch(%Try.facet.4b2) [symbolic]
// CHECK:STDOUT:   %require_complete.724: <witness> = require_complete_type %impl.elem0.517 [symbolic]
// CHECK:STDOUT:   %require_complete.a74: <witness> = require_complete_type %impl.elem1.e40 [symbolic]
// CHECK:STDOUT:   %tuple.type.168: type = tuple_type (%impl.elem0.517) [symbolic]
// CHECK:STDOUT:   %tuple.type.89e: type = tuple_type (%impl.elem1.e40) [symbolic]
// CHECK:STDOUT:   %.9f5: type = custom_layout_type {size=0, align=0, .Continue@0: %tuple.type.168, .Break@0: %tuple.type.89e} [symbolic]
// CHECK:STDOUT:   %.c61: type = fn_type_with_self_type %Try.WithSelf.FromBreak.type.56a, %Try.facet.4b2 [symbolic]
// CHECK:STDOUT:   %impl.elem3.cd9: %.c61 = impl_witness_access %Try.lookup_impl_witness.54a, element3 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.5fa: <specific function> = specific_impl_function %impl.elem3.cd9, @Try.WithSelf.FromBreak(%Try.facet.4b2) [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.b51: <witness> = lookup_impl_witness %ControlFlow.4a8, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.5fd: <witness> = lookup_impl_witness %ControlFlow.4a8, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %Destroy.facet.3e4: %Destroy.type = facet_value %ControlFlow.4a8, (%DestroyImpl.lookup_impl_witness.b51, %SubobjectDestroy.lookup_impl_witness.5fd) [symbolic]
// CHECK:STDOUT:   %Discard.specific_fn.dab: <specific function> = specific_function %Discard, @Discard(%impl.elem0.517) [symbolic]
// CHECK:STDOUT:   %t.param_patt.513: %pattern_type.51d1c4.1 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %t.patt.c64: %pattern_type.51d1c4.1 = wrapper_binding_pattern t, %t.param_patt.513 [symbolic]
// CHECK:STDOUT:   %WidenedVar.type: type = fn_type @WidenedVar [concrete]
// CHECK:STDOUT:   %WidenedVar: %WidenedVar.type = struct_value () [concrete]
// CHECK:STDOUT:   %mr.patt.cf1: %pattern_type.070479.1 = ref_binding_pattern mr [symbolic]
// CHECK:STDOUT:   %mr.var_patt: %pattern_type.070479.1 = var_pattern %mr.patt.cf1 [symbolic]
// CHECK:STDOUT:   %MyResult.Success.specific_fn.b3fddd.2: <specific function> = specific_function %MyResult.Success.d8de1c.1, @MyResult.Success(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.17b: <witness> = lookup_impl_witness %MyResult.e2e93f.1, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.824: <witness> = lookup_impl_witness %MyResult.e2e93f.1, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %Destroy.facet.5c2: %Destroy.type = facet_value %MyResult.e2e93f.1, (%DestroyImpl.lookup_impl_witness.17b, %SubobjectDestroy.lookup_impl_witness.824) [symbolic]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %WidenedScrutinee.type: type = fn_type @WidenedScrutinee [concrete]
// CHECK:STDOUT:   %WidenedScrutinee: %WidenedScrutinee.type = struct_value () [concrete]
// CHECK:STDOUT:   %MyResult.1ad: type = class_type @MyResult, @MyResult(%T.67d, %i32) [symbolic]
// CHECK:STDOUT:   %MakeMR.specific_fn: <specific function> = specific_function %MakeMR, @MakeMR(%T.67d, %i32) [symbolic]
// CHECK:STDOUT:   %.462: type = custom_layout_type {size=0, align=0, .Success@0: %tuple.type.026b76.1, .Failure@0: %tuple.type.294} [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.48b: <witness> = lookup_impl_witness %MyResult.1ad, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.e2f: <witness> = lookup_impl_witness %MyResult.1ad, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %Destroy.facet.d49: %Destroy.type = facet_value %MyResult.1ad, (%DestroyImpl.lookup_impl_witness.48b, %SubobjectDestroy.lookup_impl_witness.e2f) [symbolic]
// CHECK:STDOUT:   %Discard.specific_fn.4e5: <specific function> = specific_function %Discard, @Discard(%T.67d) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.282: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %bound_method.3bd: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8 [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %e.patt.aa8: %pattern_type.d94 = value_binding_pattern e [concrete]
// CHECK:STDOUT:   %pattern_type.6e0: type = pattern_type %tuple.type.294 [concrete]
// CHECK:STDOUT:   %.12f: %pattern_type.6e0 = tuple_pattern (%e.patt.aa8) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.a1d: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.3c1: %Int.as.Copy.impl.Op.type.a1d = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.8af: <witness> = impl_witness imports.%Copy.impl_witness_table.f44, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.95d: %Copy.type = facet_value %i32, (%Copy.impl_witness.8af) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.f76: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.95d) [concrete]
// CHECK:STDOUT:   %.2b9: type = fn_type_with_self_type %Copy.WithSelf.Op.type.f76, %Copy.facet.95d [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.648: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.cae: %Int.as.Copy.impl.Op.type.648 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.cae, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %Negate.type: type = facet_type <@Negate> [concrete]
// CHECK:STDOUT:   %Negate.impl_witness: <witness> = impl_witness imports.%Negate.impl_witness_table [concrete]
// CHECK:STDOUT:   %Negate.facet: %Negate.type = facet_value Core.IntLiteral, (%Negate.impl_witness) [concrete]
// CHECK:STDOUT:   %Negate.WithSelf.Op.type.02e: type = fn_type @Negate.WithSelf.Op, @Negate.WithSelf(%Negate.facet) [concrete]
// CHECK:STDOUT:   %.2ac: type = fn_type_with_self_type %Negate.WithSelf.Op.type.02e, %Negate.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.type: type = fn_type @Core.IntLiteral.as.Negate.impl.Op [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op: %Core.IntLiteral.as.Negate.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.bound: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.Negate.impl.Op [concrete]
// CHECK:STDOUT:   %int_-1.638: Core.IntLiteral = int_value -1 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.6bf: <bound method> = bound_method %int_-1.638, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %bound_method.b4c: <bound method> = bound_method %int_-1.638, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8 [concrete]
// CHECK:STDOUT:   %int_-1.782: %i32 = int_value -1 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .UInt = %Core.UInt
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     .Try = %Core.Try
// CHECK:STDOUT:     .ControlFlow = %Core.ControlFlow
// CHECK:STDOUT:     .EqWith = %Core.EqWith
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     .Copy = %Core.Copy
// CHECK:STDOUT:     .Negate = %Core.Negate
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.UInt: %UInt.type = import_ref Core//prelude/types/uint, UInt, loaded [concrete = constants.%UInt.generic]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.import_ref.685: @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.60e)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.79a = impl_witness_table (%Core.import_ref.685), @Core.IntLiteral.as.ImplicitAs.impl.bd8 [concrete]
// CHECK:STDOUT:   %Core.Try: type = import_ref Core//prelude/try, Try, loaded [concrete = constants.%Try.type]
// CHECK:STDOUT:   %Core.import_ref.baf: %Try.assoc_type = import_ref Core//prelude/try, loc{{\d+_\d+}}, loaded [concrete = constants.%assoc0.de3]
// CHECK:STDOUT:   %Core.import_ref.814: %Try.assoc_type = import_ref Core//prelude/try, loc{{\d+_\d+}}, loaded [concrete = constants.%assoc1.f63]
// CHECK:STDOUT:   %Core.import_ref.556b: %Try.assoc_type = import_ref Core//prelude/try, loc{{\d+_\d+}}, loaded [concrete = constants.%assoc3]
// CHECK:STDOUT:   %Core.import_ref.c56: type = import_ref Core//prelude/try, loc{{\d+_\d+}}, loaded [concrete = %ContinueType]
// CHECK:STDOUT:   %ContinueType: type = assoc_const_decl @ContinueType [concrete] {}
// CHECK:STDOUT:   %Core.import_ref.9a99: type = import_ref Core//prelude/try, loc{{\d+_\d+}}, loaded [concrete = %BreakType]
// CHECK:STDOUT:   %BreakType: type = assoc_const_decl @BreakType [concrete] {}
// CHECK:STDOUT:   %Core.ControlFlow: %ControlFlow.type = import_ref Core//prelude/try, ControlFlow, loaded [concrete = constants.%ControlFlow.generic]
// CHECK:STDOUT:   %Core.EqWith: %EqWith.type.f77 = import_ref Core//prelude/operators/comparison, EqWith, loaded [concrete = constants.%EqWith.generic]
// CHECK:STDOUT:   %Core.import_ref.deb: @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.11d) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.08c)]
// CHECK:STDOUT:   %Core.import_ref.64b = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.2b8 = impl_witness_table (%Core.import_ref.deb, %Core.import_ref.64b), @UInt.as.EqWith.impl.4ed [concrete]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.import_ref.547: @Try.WithSelf.%Try.WithSelf.FromBreak.type (%Try.WithSelf.FromBreak.type.c8a) = import_ref Core//prelude/try, loc{{\d+_\d+}}, loaded [symbolic = @Try.WithSelf.%Try.WithSelf.FromBreak (constants.%Try.WithSelf.FromBreak.e6e)]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
// CHECK:STDOUT:   %Core.Copy: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.import_ref.72f: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.a1d) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.3c1)]
// CHECK:STDOUT:   %Copy.impl_witness_table.f44 = impl_witness_table (%Core.import_ref.72f), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.Negate: type = import_ref Core//prelude/operators/arithmetic, Negate, loaded [concrete = constants.%Negate.type]
// CHECK:STDOUT:   %Core.import_ref.abd9 = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.9c3: %Core.IntLiteral.as.Negate.impl.Op.type = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, loaded [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:   %Negate.impl_witness_table = impl_witness_table (%Core.import_ref.abd9, %Core.import_ref.9c3), @Core.IntLiteral.as.Negate.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generated {
// CHECK:STDOUT:   %MyResult.Success.decl: @MyResult.%MyResult.Success.type (%MyResult.Success.type.375942.1) = fn_decl @MyResult.Success [symbolic = @MyResult.%MyResult.Success (constants.%MyResult.Success.d8de1c.1)] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %MyResult.Failure.decl: @MyResult.%MyResult.Failure.type (%MyResult.Failure.type.fc4a92.1) = fn_decl @MyResult.Failure [symbolic = @MyResult.%MyResult.Failure (constants.%MyResult.Failure.fdaeb7.1)] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %PropagateOnly.decl: %PropagateOnly.type = fn_decl @PropagateOnly [concrete = constants.%PropagateOnly] {
// CHECK:STDOUT:     %R.patt.loc58_19.1: %pattern_type.4ca = symbolic_binding_pattern R, 0 [symbolic = %R.patt.loc58_19.2 (constants.%R.patt)]
// CHECK:STDOUT:     %r.param_patt.loc58_55.1: @PropagateOnly.%pattern_type.loc58 (%pattern_type.b9a) = value_param_pattern [symbolic = %r.param_patt.loc58_55.2 (constants.%r.param_patt)]
// CHECK:STDOUT:     %r.patt.loc58_55.1: @PropagateOnly.%pattern_type.loc58 (%pattern_type.b9a) = wrapper_binding_pattern r, %r.param_patt.loc58_55.1 [symbolic = %r.patt.loc58_55.2 (constants.%r.patt)]
// CHECK:STDOUT:     %return.param_patt.loc58_63.1: @PropagateOnly.%pattern_type.loc58 (%pattern_type.b9a) = out_param_pattern [symbolic = %return.param_patt.loc58_63.2 (constants.%return.param_patt.71c)]
// CHECK:STDOUT:     %return.patt.loc58_60.1: @PropagateOnly.%pattern_type.loc58 (%pattern_type.b9a) = return_slot_pattern %return.param_patt.loc58_63.1, %.loc58_63.4 [symbolic = %return.patt.loc58_60.2 (constants.%return.patt.c2e)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %R.ref.loc58_63: %Try_where.type.9c1 = name_ref R, %R.loc58_19.2 [symbolic = %R.loc58_19.1 (constants.%R)]
// CHECK:STDOUT:     %R.as_type.loc58_63: type = facet_access_type %R.ref.loc58_63 [symbolic = %R.as_type.loc58_57.1 (constants.%R.as_type)]
// CHECK:STDOUT:     %.loc58_63.4: type = converted %R.ref.loc58_63, %R.as_type.loc58_63 [symbolic = %R.as_type.loc58_57.1 (constants.%R.as_type)]
// CHECK:STDOUT:     %.loc58_63.5: Core.Form = init_form %.loc58_63.4 [symbolic = %.loc58_63.3 (constants.%.b27)]
// CHECK:STDOUT:     %.loc58_30.1: type = splice_block %.loc58_30.2 [concrete = constants.%Try_where.type.9c1] {
// CHECK:STDOUT:       %.Self.frozen.loc58_19: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen.e58]
// CHECK:STDOUT:       %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Try.ref: type = name_ref Try, imports.%Core.Try [concrete = constants.%Try.type]
// CHECK:STDOUT:       %.Self.frozen.loc58_30: %Try.type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen.5e9]
// CHECK:STDOUT:       %base_facet_type = requirement_base_facet_type %Try.ref [concrete]
// CHECK:STDOUT:       %.Self.ref: %Try.type = name_ref .Self, %.Self.frozen.loc58_30 [symbolic_self = constants.%.Self.frozen.5e9]
// CHECK:STDOUT:       %.Self.as_type: type = facet_access_type %.Self.ref [symbolic_self = constants.%.Self.frozen.as_type]
// CHECK:STDOUT:       %.loc58_36: type = converted %.Self.ref, %.Self.as_type [symbolic_self = constants.%.Self.frozen.as_type]
// CHECK:STDOUT:       %BreakType.ref: %Try.assoc_type = name_ref BreakType, imports.%Core.import_ref.814 [concrete = constants.%assoc1.f63]
// CHECK:STDOUT:       %impl.elem1.loc58_36.1: type = impl_witness_access constants.%Try.lookup_impl_witness.73a, element1 [symbolic_self = constants.%impl.elem1.660]
// CHECK:STDOUT:       %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %rewrite.loc58_47.1 = requirement_rewrite %impl.elem1.loc58_36.1, %i32 [concrete]
// CHECK:STDOUT:       %impl.elem1.loc58_36.2: type = impl_witness_access constants.%Try.lookup_impl_witness.775, element1 [symbolic_self = constants.%impl.elem1.d8a]
// CHECK:STDOUT:       %rewrite.loc58_47.2 = requirement_rewrite %impl.elem1.loc58_36.2, %i32 [concrete]
// CHECK:STDOUT:       %.loc58_30.2: type = where_expr [concrete = constants.%Try_where.type.9c1] {
// CHECK:STDOUT:         %base_facet_type = requirement_base_facet_type %Try.ref [concrete]
// CHECK:STDOUT:         %rewrite.loc58_47.2 = requirement_rewrite %impl.elem1.loc58_36.2, %i32 [concrete]
// CHECK:STDOUT:       }
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %R.loc58_19.2: %Try_where.type.9c1 = symbolic_binding R, 0 [symbolic = %R.loc58_19.1 (constants.%R)]
// CHECK:STDOUT:     %r.param: @PropagateOnly.%R.as_type.loc58_57.1 (%R.as_type) = value_param call_param0
// CHECK:STDOUT:     %.loc58_57.1: type = splice_block %.loc58_57.2 [symbolic = %R.as_type.loc58_57.1 (constants.%R.as_type)] {
// CHECK:STDOUT:       %R.ref.loc58_57: %Try_where.type.9c1 = name_ref R, %R.loc58_19.2 [symbolic = %R.loc58_19.1 (constants.%R)]
// CHECK:STDOUT:       %R.as_type.loc58_57.2: type = facet_access_type %R.ref.loc58_57 [symbolic = %R.as_type.loc58_57.1 (constants.%R.as_type)]
// CHECK:STDOUT:       %.loc58_57.2: type = converted %R.ref.loc58_57, %R.as_type.loc58_57.2 [symbolic = %R.as_type.loc58_57.1 (constants.%R.as_type)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %r: @PropagateOnly.%R.as_type.loc58_57.1 (%R.as_type) = wrapper_binding r, %r.param
// CHECK:STDOUT:     %return.param: ref @PropagateOnly.%R.as_type.loc58_57.1 (%R.as_type) = out_param call_param1
// CHECK:STDOUT:     %return: ref @PropagateOnly.%R.as_type.loc58_57.1 (%R.as_type) = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %PropagateChoice.decl: %PropagateChoice.type = fn_decl @PropagateChoice [concrete = constants.%PropagateChoice] {
// CHECK:STDOUT:     %T.patt.loc66_21.1: %pattern_type.9a587c.1 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc66_21.2 (constants.%T.patt.3a0592.1)]
// CHECK:STDOUT:     %E.patt.loc66_30.1: %pattern_type.9a587c.1 = symbolic_binding_pattern E, 1 [symbolic = %E.patt.loc66_30.2 (constants.%E.patt)]
// CHECK:STDOUT:     %mr.param_patt.loc66_40.1: @PropagateChoice.%pattern_type.loc66_40 (%pattern_type.070479.1) = value_param_pattern [symbolic = %mr.param_patt.loc66_40.2 (constants.%mr.param_patt)]
// CHECK:STDOUT:     %mr.patt.loc66_40.1: @PropagateChoice.%pattern_type.loc66_40 (%pattern_type.070479.1) = wrapper_binding_pattern mr, %mr.param_patt.loc66_40.1 [symbolic = %mr.patt.loc66_40.2 (constants.%mr.patt.ee7)]
// CHECK:STDOUT:     %e.param_patt.loc66_59.1: @PropagateChoice.%pattern_type.loc66_59 (%pattern_type.946bb9.1) = value_param_pattern [symbolic = %e.param_patt.loc66_59.2 (constants.%e.param_patt.92c2b1.1)]
// CHECK:STDOUT:     %e.patt.loc66_59.1: @PropagateChoice.%pattern_type.loc66_59 (%pattern_type.946bb9.1) = wrapper_binding_pattern e, %e.param_patt.loc66_59.1 [symbolic = %e.patt.loc66_59.2 (constants.%e.patt.814478.1)]
// CHECK:STDOUT:     %return.param_patt.loc67_21.1: @PropagateChoice.%pattern_type.loc66_40 (%pattern_type.070479.1) = out_param_pattern [symbolic = %return.param_patt.loc67_21.2 (constants.%return.param_patt.598e41.1)]
// CHECK:STDOUT:     %return.patt.loc67_5.1: @PropagateChoice.%pattern_type.loc66_40 (%pattern_type.070479.1) = return_slot_pattern %return.param_patt.loc67_21.1, %MyResult.loc67 [symbolic = %return.patt.loc67_5.2 (constants.%return.patt.68e102.1)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %MyResult.ref.loc67: %MyResult.type = name_ref MyResult, file.%MyResult.decl [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:     %T.ref.loc67: type = name_ref T, %T.loc66_21.2 [symbolic = %T.loc66_21.1 (constants.%T.67d)]
// CHECK:STDOUT:     %E.ref.loc67: type = name_ref E, %E.loc66_30.2 [symbolic = %E.loc66_30.1 (constants.%E)]
// CHECK:STDOUT:     %MyResult.loc67: type = class_type @MyResult, @MyResult(constants.%T.67d, constants.%E) [symbolic = %MyResult.loc66_55.1 (constants.%MyResult.e2e93f.1)]
// CHECK:STDOUT:     %.loc67_21.4: Core.Form = init_form %MyResult.loc67 [symbolic = %.loc67_21.3 (constants.%.a536d7.1)]
// CHECK:STDOUT:     %.loc66_23.1: type = splice_block %.loc66_23.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen.loc66_21: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen.e58]
// CHECK:STDOUT:       %.loc66_23.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc66_21.2: type = symbolic_binding T, 0 [symbolic = %T.loc66_21.1 (constants.%T.67d)]
// CHECK:STDOUT:     %.loc66_32.1: type = splice_block %.loc66_32.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen.loc66_30: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen.e58]
// CHECK:STDOUT:       %.loc66_32.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %E.loc66_30.2: type = symbolic_binding E, 1 [symbolic = %E.loc66_30.1 (constants.%E)]
// CHECK:STDOUT:     %mr.param: @PropagateChoice.%MyResult.loc66_55.1 (%MyResult.e2e93f.1) = value_param call_param0
// CHECK:STDOUT:     %.loc66_55: type = splice_block %MyResult.loc66_55.2 [symbolic = %MyResult.loc66_55.1 (constants.%MyResult.e2e93f.1)] {
// CHECK:STDOUT:       %MyResult.ref.loc66: %MyResult.type = name_ref MyResult, file.%MyResult.decl [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:       %T.ref.loc66: type = name_ref T, %T.loc66_21.2 [symbolic = %T.loc66_21.1 (constants.%T.67d)]
// CHECK:STDOUT:       %E.ref.loc66_54: type = name_ref E, %E.loc66_30.2 [symbolic = %E.loc66_30.1 (constants.%E)]
// CHECK:STDOUT:       %MyResult.loc66_55.2: type = class_type @MyResult, @MyResult(constants.%T.67d, constants.%E) [symbolic = %MyResult.loc66_55.1 (constants.%MyResult.e2e93f.1)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %mr: @PropagateChoice.%MyResult.loc66_55.1 (%MyResult.e2e93f.1) = wrapper_binding mr, %mr.param
// CHECK:STDOUT:     %e.param: @PropagateChoice.%E.loc66_30.1 (%E) = value_param call_param1
// CHECK:STDOUT:     %E.ref.loc66_61: type = name_ref E, %E.loc66_30.2 [symbolic = %E.loc66_30.1 (constants.%E)]
// CHECK:STDOUT:     %e: @PropagateChoice.%E.loc66_30.1 (%E) = wrapper_binding e, %e.param
// CHECK:STDOUT:     %return.param: ref @PropagateChoice.%MyResult.loc66_55.1 (%MyResult.e2e93f.1) = out_param call_param2
// CHECK:STDOUT:     %return: ref @PropagateChoice.%MyResult.loc66_55.1 (%MyResult.e2e93f.1) = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %WidenedVar.decl: %WidenedVar.type = fn_decl @WidenedVar [concrete = constants.%WidenedVar] {
// CHECK:STDOUT:     %T.patt.loc90_16.1: %pattern_type.9a587c.1 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc90_16.2 (constants.%T.patt.3a0592.1)]
// CHECK:STDOUT:     %E.patt.loc90_25.1: %pattern_type.9a587c.1 = symbolic_binding_pattern E, 1 [symbolic = %E.patt.loc90_25.2 (constants.%E.patt)]
// CHECK:STDOUT:     %t.param_patt.loc90_34.1: @WidenedVar.%pattern_type.loc90_34 (%pattern_type.51d1c4.1) = value_param_pattern [symbolic = %t.param_patt.loc90_34.2 (constants.%t.param_patt.513)]
// CHECK:STDOUT:     %t.patt.loc90_34.1: @WidenedVar.%pattern_type.loc90_34 (%pattern_type.51d1c4.1) = wrapper_binding_pattern t, %t.param_patt.loc90_34.1 [symbolic = %t.patt.loc90_34.2 (constants.%t.patt.c64)]
// CHECK:STDOUT:     %e.param_patt.loc90_47.1: @WidenedVar.%pattern_type.loc90_47 (%pattern_type.946bb9.1) = value_param_pattern [symbolic = %e.param_patt.loc90_47.2 (constants.%e.param_patt.92c2b1.1)]
// CHECK:STDOUT:     %e.patt.loc90_47.1: @WidenedVar.%pattern_type.loc90_47 (%pattern_type.946bb9.1) = wrapper_binding_pattern e, %e.param_patt.loc90_47.1 [symbolic = %e.patt.loc90_47.2 (constants.%e.patt.814478.1)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc90_18.1: type = splice_block %.loc90_18.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen.loc90_16: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen.e58]
// CHECK:STDOUT:       %.loc90_18.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc90_16.2: type = symbolic_binding T, 0 [symbolic = %T.loc90_16.1 (constants.%T.67d)]
// CHECK:STDOUT:     %.loc90_27.1: type = splice_block %.loc90_27.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen.loc90_25: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen.e58]
// CHECK:STDOUT:       %.loc90_27.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %E.loc90_25.2: type = symbolic_binding E, 1 [symbolic = %E.loc90_25.1 (constants.%E)]
// CHECK:STDOUT:     %t.param: @WidenedVar.%T.loc90_16.1 (%T.67d) = value_param call_param0
// CHECK:STDOUT:     %T.ref.loc90: type = name_ref T, %T.loc90_16.2 [symbolic = %T.loc90_16.1 (constants.%T.67d)]
// CHECK:STDOUT:     %t: @WidenedVar.%T.loc90_16.1 (%T.67d) = wrapper_binding t, %t.param
// CHECK:STDOUT:     %e.param: @WidenedVar.%E.loc90_25.1 (%E) = value_param call_param1
// CHECK:STDOUT:     %E.ref.loc90: type = name_ref E, %E.loc90_25.2 [symbolic = %E.loc90_25.1 (constants.%E)]
// CHECK:STDOUT:     %e: @WidenedVar.%E.loc90_25.1 (%E) = wrapper_binding e, %e.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %WidenedScrutinee.decl: %WidenedScrutinee.type = fn_decl @WidenedScrutinee [concrete = constants.%WidenedScrutinee] {
// CHECK:STDOUT:     %T.patt.loc101_22.1: %pattern_type.9a587c.1 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc101_22.2 (constants.%T.patt.3a0592.1)]
// CHECK:STDOUT:     %t.param_patt.loc101_31.1: @WidenedScrutinee.%pattern_type.loc101 (%pattern_type.51d1c4.1) = value_param_pattern [symbolic = %t.param_patt.loc101_31.2 (constants.%t.param_patt.513)]
// CHECK:STDOUT:     %t.patt.loc101_31.1: @WidenedScrutinee.%pattern_type.loc101 (%pattern_type.51d1c4.1) = wrapper_binding_pattern t, %t.param_patt.loc101_31.1 [symbolic = %t.patt.loc101_31.2 (constants.%t.patt.c64)]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc101 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc101: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc101_39: Core.Form = init_form %i32.loc101 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %.loc101_24.1: type = splice_block %.loc101_24.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen.e58]
// CHECK:STDOUT:       %.loc101_24.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc101_22.2: type = symbolic_binding T, 0 [symbolic = %T.loc101_22.1 (constants.%T.67d)]
// CHECK:STDOUT:     %t.param: @WidenedScrutinee.%T.loc101_22.1 (%T.67d) = value_param call_param0
// CHECK:STDOUT:     %T.ref.loc101: type = name_ref T, %T.loc101_22.2 [symbolic = %T.loc101_22.1 (constants.%T.67d)]
// CHECK:STDOUT:     %t: @WidenedScrutinee.%T.loc101_22.1 (%T.67d) = wrapper_binding t, %t.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @PropagateOnly(%R.loc58_19.2: %Try_where.type.9c1) {
// CHECK:STDOUT:   %R.patt.loc58_19.2: %pattern_type.4ca = symbolic_binding_pattern R, 0 [symbolic = %R.patt.loc58_19.2 (constants.%R.patt)]
// CHECK:STDOUT:   %R.loc58_19.1: %Try_where.type.9c1 = symbolic_binding R, 0 [symbolic = %R.loc58_19.1 (constants.%R)]
// CHECK:STDOUT:   %R.as_type.loc58_57.1: type = facet_access_type %R.loc58_19.1 [symbolic = %R.as_type.loc58_57.1 (constants.%R.as_type)]
// CHECK:STDOUT:   %pattern_type.loc58: type = pattern_type %R.as_type.loc58_57.1 [symbolic = %pattern_type.loc58 (constants.%pattern_type.b9a)]
// CHECK:STDOUT:   %r.param_patt.loc58_55.2: @PropagateOnly.%pattern_type.loc58 (%pattern_type.b9a) = value_param_pattern [symbolic = %r.param_patt.loc58_55.2 (constants.%r.param_patt)]
// CHECK:STDOUT:   %r.patt.loc58_55.2: @PropagateOnly.%pattern_type.loc58 (%pattern_type.b9a) = wrapper_binding_pattern r, %r.param_patt.loc58_55.2 [symbolic = %r.patt.loc58_55.2 (constants.%r.patt)]
// CHECK:STDOUT:   %.loc58_63.3: Core.Form = init_form %R.as_type.loc58_57.1 [symbolic = %.loc58_63.3 (constants.%.b27)]
// CHECK:STDOUT:   %return.param_patt.loc58_63.2: @PropagateOnly.%pattern_type.loc58 (%pattern_type.b9a) = out_param_pattern [symbolic = %return.param_patt.loc58_63.2 (constants.%return.param_patt.71c)]
// CHECK:STDOUT:   %return.patt.loc58_60.2: @PropagateOnly.%pattern_type.loc58 (%pattern_type.b9a) = return_slot_pattern %return.param_patt.loc58_63.2, %R.as_type.loc58_57.1 [symbolic = %return.patt.loc58_60.2 (constants.%return.patt.c2e)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc58: <witness> = require_complete_type %R.as_type.loc58_57.1 [symbolic = %require_complete.loc58 (constants.%require_complete.201)]
// CHECK:STDOUT:   %Try.lookup_impl_witness: <witness> = lookup_impl_witness %R.loc58_19.1, @Try [symbolic = %Try.lookup_impl_witness (constants.%Try.lookup_impl_witness.529)]
// CHECK:STDOUT:   %impl.elem0.loc59_18.2: type = impl_witness_access %Try.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc59_18.2 (constants.%impl.elem0.39c)]
// CHECK:STDOUT:   %require_complete.loc59: <witness> = require_complete_type %impl.elem0.loc59_18.2 [symbolic = %require_complete.loc59 (constants.%require_complete.fde)]
// CHECK:STDOUT:   %pattern_type.loc59: type = pattern_type %impl.elem0.loc59_18.2 [symbolic = %pattern_type.loc59 (constants.%pattern_type.747)]
// CHECK:STDOUT:   %c.patt.loc59_15.2: @PropagateOnly.%pattern_type.loc59 (%pattern_type.747) = value_binding_pattern c [symbolic = %c.patt.loc59_15.2 (constants.%c.patt)]
// CHECK:STDOUT:   %Try.facet.loc59_35.4: %Try.type = facet_value %R.as_type.loc58_57.1, (%Try.lookup_impl_witness) [symbolic = %Try.facet.loc59_35.4 (constants.%Try.facet.f66)]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet.loc59_35.4) [symbolic = %Try.WithSelf.Branch.type (constants.%Try.WithSelf.Branch.type.9a8)]
// CHECK:STDOUT:   %.loc59_35.22: type = fn_type_with_self_type %Try.WithSelf.Branch.type, %Try.facet.loc59_35.4 [symbolic = %.loc59_35.22 (constants.%.00d)]
// CHECK:STDOUT:   %impl.elem2.loc59_35.2: @PropagateOnly.%.loc59_35.22 (%.00d) = impl_witness_access %Try.lookup_impl_witness, element2 [symbolic = %impl.elem2.loc59_35.2 (constants.%impl.elem2.e8d)]
// CHECK:STDOUT:   %specific_impl_fn.loc59_35.3: <specific function> = specific_impl_function %impl.elem2.loc59_35.2, @Try.WithSelf.Branch(%Try.facet.loc59_35.4) [symbolic = %specific_impl_fn.loc59_35.3 (constants.%specific_impl_fn.10c)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%impl.elem0.loc59_18.2) [symbolic = %tuple.type (constants.%tuple.type.db0)]
// CHECK:STDOUT:   %.loc59_35.23: type = custom_layout_type {size=0, align=0, .Continue@0: @PropagateOnly.%tuple.type (%tuple.type.db0), .Break@0: %tuple.type.294} [symbolic = %.loc59_35.23 (constants.%.47b)]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Try.facet.loc59_35.4) [symbolic = %Try.WithSelf.FromBreak.type (constants.%Try.WithSelf.FromBreak.type.ab4)]
// CHECK:STDOUT:   %.loc59_35.24: type = fn_type_with_self_type %Try.WithSelf.FromBreak.type, %Try.facet.loc59_35.4 [symbolic = %.loc59_35.24 (constants.%.b7a)]
// CHECK:STDOUT:   %impl.elem3.loc59_35.2: @PropagateOnly.%.loc59_35.24 (%.b7a) = impl_witness_access %Try.lookup_impl_witness, element3 [symbolic = %impl.elem3.loc59_35.2 (constants.%impl.elem3.e5c)]
// CHECK:STDOUT:   %specific_impl_fn.loc59_35.4: <specific function> = specific_impl_function %impl.elem3.loc59_35.2, @Try.WithSelf.FromBreak(%Try.facet.loc59_35.4) [symbolic = %specific_impl_fn.loc59_35.4 (constants.%specific_impl_fn.bb1)]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness: <witness> = lookup_impl_witness %ControlFlow, @DestroyImpl [symbolic = %DestroyImpl.lookup_impl_witness (constants.%DestroyImpl.lookup_impl_witness.cd7)]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness: <witness> = lookup_impl_witness %ControlFlow, @SubobjectDestroy [symbolic = %SubobjectDestroy.lookup_impl_witness (constants.%SubobjectDestroy.lookup_impl_witness.74f)]
// CHECK:STDOUT:   %Destroy.facet.loc59_35.5: %Destroy.type = facet_value %ControlFlow, (%DestroyImpl.lookup_impl_witness, %SubobjectDestroy.lookup_impl_witness) [symbolic = %Destroy.facet.loc59_35.5 (constants.%Destroy.facet.8ad)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%r.param: @PropagateOnly.%R.as_type.loc58_57.1 (%R.as_type)) -> out %return.param: @PropagateOnly.%R.as_type.loc58_57.1 (%R.as_type) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %r.ref: @PropagateOnly.%R.as_type.loc58_57.1 (%R.as_type) = name_ref r, %r
// CHECK:STDOUT:     %impl.elem2.loc59_35.1: @PropagateOnly.%.loc59_35.22 (%.00d) = impl_witness_access constants.%Try.lookup_impl_witness.529, element2 [symbolic = %impl.elem2.loc59_35.2 (constants.%impl.elem2.e8d)]
// CHECK:STDOUT:     %bound_method.loc59_35.1: <bound method> = bound_method %r.ref, %impl.elem2.loc59_35.1
// CHECK:STDOUT:     %Try.facet.loc59_35.1: %Try.type = facet_value constants.%R.as_type, (constants.%Try.lookup_impl_witness.529) [symbolic = %Try.facet.loc59_35.4 (constants.%Try.facet.f66)]
// CHECK:STDOUT:     %.loc59_35.1: %Try.type = converted constants.%R.as_type, %Try.facet.loc59_35.1 [symbolic = %Try.facet.loc59_35.4 (constants.%Try.facet.f66)]
// CHECK:STDOUT:     %Try.facet.loc59_35.2: %Try.type = facet_value constants.%R.as_type, (constants.%Try.lookup_impl_witness.529) [symbolic = %Try.facet.loc59_35.4 (constants.%Try.facet.f66)]
// CHECK:STDOUT:     %.loc59_35.2: %Try.type = converted constants.%R.as_type, %Try.facet.loc59_35.2 [symbolic = %Try.facet.loc59_35.4 (constants.%Try.facet.f66)]
// CHECK:STDOUT:     %specific_impl_fn.loc59_35.1: <specific function> = specific_impl_function %impl.elem2.loc59_35.1, @Try.WithSelf.Branch(constants.%Try.facet.f66) [symbolic = %specific_impl_fn.loc59_35.3 (constants.%specific_impl_fn.10c)]
// CHECK:STDOUT:     %bound_method.loc59_35.2: <bound method> = bound_method %r.ref, %specific_impl_fn.loc59_35.1
// CHECK:STDOUT:     %.loc59_35.3: ref @PropagateOnly.%ControlFlow (%ControlFlow.402) = temporary_storage
// CHECK:STDOUT:     %Try.WithSelf.Branch.call: init @PropagateOnly.%ControlFlow (%ControlFlow.402) to %.loc59_35.3 = call %bound_method.loc59_35.2(%r.ref)
// CHECK:STDOUT:     %.loc59_35.4: ref @PropagateOnly.%ControlFlow (%ControlFlow.402) = temporary %.loc59_35.3, %Try.WithSelf.Branch.call
// CHECK:STDOUT:     %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:     %impl.elem0.loc59_35.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:     %bound_method.loc59_35.3: <bound method> = bound_method %int_1, %impl.elem0.loc59_35.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143]
// CHECK:STDOUT:     %specific_fn.loc59_35.1: <specific function> = specific_function %impl.elem0.loc59_35.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:     %bound_method.loc59_35.4: <bound method> = bound_method %int_1, %specific_fn.loc59_35.1 [concrete = constants.%bound_method.47f]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc59: init %u1 = call %bound_method.loc59_35.4(%int_1) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc59_35.5: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc59 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc59_35.6: %u1 = converted %int_1, %.loc59_35.5 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc59_35.7: ref %u1 = class_element_access %.loc59_35.4, element0
// CHECK:STDOUT:     %impl.elem0.loc59_35.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:     %bound_method.loc59_35.5: <bound method> = bound_method %.loc59_35.6, %impl.elem0.loc59_35.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.b10]
// CHECK:STDOUT:     %specific_fn.loc59_35.2: <specific function> = specific_function %impl.elem0.loc59_35.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:     %bound_method.loc59_35.6: <bound method> = bound_method %.loc59_35.6, %specific_fn.loc59_35.2 [concrete = constants.%bound_method.87c]
// CHECK:STDOUT:     %.loc59_35.8: %u1 = acquire_value %.loc59_35.7
// CHECK:STDOUT:     %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc59_35.6(%.loc59_35.6, %.loc59_35.8)
// CHECK:STDOUT:     %.loc59_35.9: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:     %.loc59_35.10: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc59_35.9
// CHECK:STDOUT:     if %.loc59_35.10 br !.loc59_35.1 else br !.loc59_35.2
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc59_35.1:
// CHECK:STDOUT:     %.loc59_35.11: ref @PropagateOnly.%.loc59_35.23 (%.47b) = class_element_access %.loc59_35.4, element1
// CHECK:STDOUT:     %.loc59_35.12: ref %tuple.type.294 = class_element_access %.loc59_35.11, element1
// CHECK:STDOUT:     %tuple.elem0.loc59_35.1: ref %i32 = tuple_access %.loc59_35.12, element0
// CHECK:STDOUT:     %.loc59_35.13: %i32 = acquire_value %tuple.elem0.loc59_35.1
// CHECK:STDOUT:     %Try.facet.loc59_35.3: %Try.type = facet_value constants.%R.as_type, (constants.%Try.lookup_impl_witness.529) [symbolic = %Try.facet.loc59_35.4 (constants.%Try.facet.f66)]
// CHECK:STDOUT:     %.loc59_35.14: %Try.type = converted constants.%R.as_type, %Try.facet.loc59_35.3 [symbolic = %Try.facet.loc59_35.4 (constants.%Try.facet.f66)]
// CHECK:STDOUT:     %impl.elem3.loc59_35.1: @PropagateOnly.%.loc59_35.24 (%.b7a) = impl_witness_access constants.%Try.lookup_impl_witness.529, element3 [symbolic = %impl.elem3.loc59_35.2 (constants.%impl.elem3.e5c)]
// CHECK:STDOUT:     %specific_impl_fn.loc59_35.2: <specific function> = specific_impl_function %impl.elem3.loc59_35.1, @Try.WithSelf.FromBreak(constants.%Try.facet.f66) [symbolic = %specific_impl_fn.loc59_35.4 (constants.%specific_impl_fn.bb1)]
// CHECK:STDOUT:     %.loc58_63.1: ref @PropagateOnly.%R.as_type.loc58_57.1 (%R.as_type) = splice_block %return.param {}
// CHECK:STDOUT:     %Try.WithSelf.FromBreak.call.loc59: init @PropagateOnly.%R.as_type.loc58_57.1 (%R.as_type) to %.loc58_63.1 = call %specific_impl_fn.loc59_35.2(%.loc59_35.13)
// CHECK:STDOUT:     %Destroy.facet.loc59_35.1: %Destroy.type = facet_value constants.%ControlFlow.402, (constants.%DestroyImpl.lookup_impl_witness.cd7, constants.%SubobjectDestroy.lookup_impl_witness.74f) [symbolic = %Destroy.facet.loc59_35.5 (constants.%Destroy.facet.8ad)]
// CHECK:STDOUT:     %.loc59_35.15: %Destroy.type = converted constants.%ControlFlow.402, %Destroy.facet.loc59_35.1 [symbolic = %Destroy.facet.loc59_35.5 (constants.%Destroy.facet.8ad)]
// CHECK:STDOUT:     %Destroy.facet.loc59_35.2: %Destroy.type = facet_value constants.%ControlFlow.402, (constants.%DestroyImpl.lookup_impl_witness.cd7, constants.%SubobjectDestroy.lookup_impl_witness.74f) [symbolic = %Destroy.facet.loc59_35.5 (constants.%Destroy.facet.8ad)]
// CHECK:STDOUT:     %.loc59_35.16: %Destroy.type = converted constants.%ControlFlow.402, %Destroy.facet.loc59_35.2 [symbolic = %Destroy.facet.loc59_35.5 (constants.%Destroy.facet.8ad)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc59_35.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc59_35.4)
// CHECK:STDOUT:     return %Try.WithSelf.FromBreak.call.loc59 to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc59_35.2:
// CHECK:STDOUT:     %.loc59_35.17: ref @PropagateOnly.%.loc59_35.23 (%.47b) = class_element_access %.loc59_35.4, element1
// CHECK:STDOUT:     %.loc59_35.18: ref @PropagateOnly.%tuple.type (%tuple.type.db0) = class_element_access %.loc59_35.17, element0
// CHECK:STDOUT:     %tuple.elem0.loc59_35.2: ref @PropagateOnly.%impl.elem0.loc59_18.2 (%impl.elem0.39c) = tuple_access %.loc59_35.18, element0
// CHECK:STDOUT:     %.loc59_35.19: @PropagateOnly.%impl.elem0.loc59_18.2 (%impl.elem0.39c) = acquire_value %tuple.elem0.loc59_35.2
// CHECK:STDOUT:     %.loc59_18.1: type = splice_block %impl.elem0.loc59_18.1 [symbolic = %impl.elem0.loc59_18.2 (constants.%impl.elem0.39c)] {
// CHECK:STDOUT:       %R.ref.loc59: %Try_where.type.9c1 = name_ref R, %R.loc58_19.2 [symbolic = %R.loc58_19.1 (constants.%R)]
// CHECK:STDOUT:       %R.as_type.loc59: type = facet_access_type %R.ref.loc59 [symbolic = %R.as_type.loc58_57.1 (constants.%R.as_type)]
// CHECK:STDOUT:       %.loc59_18.2: type = converted %R.ref.loc59, %R.as_type.loc59 [symbolic = %R.as_type.loc58_57.1 (constants.%R.as_type)]
// CHECK:STDOUT:       %ContinueType.ref: %Try.assoc_type = name_ref ContinueType, imports.%Core.import_ref.baf [concrete = constants.%assoc0.de3]
// CHECK:STDOUT:       %impl.elem0.loc59_18.1: type = impl_witness_access constants.%Try.lookup_impl_witness.529, element0 [symbolic = %impl.elem0.loc59_18.2 (constants.%impl.elem0.39c)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %c: @PropagateOnly.%impl.elem0.loc59_18.2 (%impl.elem0.39c) = wrapper_binding c, %.loc59_35.19
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %c.patt.loc59_15.1: @PropagateOnly.%pattern_type.loc59 (%pattern_type.747) = value_binding_pattern c [symbolic = %c.patt.loc59_15.2 (constants.%c.patt)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %R.ref.loc60: %Try_where.type.9c1 = name_ref R, %R.loc58_19.2 [symbolic = %R.loc58_19.1 (constants.%R)]
// CHECK:STDOUT:     %R.as_type.loc60: type = facet_access_type %R.ref.loc60 [symbolic = %R.as_type.loc58_57.1 (constants.%R.as_type)]
// CHECK:STDOUT:     %.loc60_11: type = converted %R.ref.loc60, %R.as_type.loc60 [symbolic = %R.as_type.loc58_57.1 (constants.%R.as_type)]
// CHECK:STDOUT:     %FromBreak.ref: %Try.assoc_type = name_ref FromBreak, imports.%Core.import_ref.556b [concrete = constants.%assoc3]
// CHECK:STDOUT:     %impl.elem3.loc60: @PropagateOnly.%.loc59_35.24 (%.b7a) = impl_witness_access constants.%Try.lookup_impl_witness.529, element3 [symbolic = %impl.elem3.loc59_35.2 (constants.%impl.elem3.e5c)]
// CHECK:STDOUT:     %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:     %specific_impl_fn.loc60: <specific function> = specific_impl_function %impl.elem3.loc60, @Try.WithSelf.FromBreak(constants.%Try.facet.f66) [symbolic = %specific_impl_fn.loc59_35.4 (constants.%specific_impl_fn.bb1)]
// CHECK:STDOUT:     %.loc58_63.2: ref @PropagateOnly.%R.as_type.loc58_57.1 (%R.as_type) = splice_block %return.param {}
// CHECK:STDOUT:     %impl.elem0.loc60: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:     %bound_method.loc60_22.1: <bound method> = bound_method %int_0, %impl.elem0.loc60 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.762]
// CHECK:STDOUT:     %specific_fn.loc60: <specific function> = specific_function %impl.elem0.loc60, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:     %bound_method.loc60_22.2: <bound method> = bound_method %int_0, %specific_fn.loc60 [concrete = constants.%bound_method.036]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc60: init %i32 = call %bound_method.loc60_22.2(%int_0) [concrete = constants.%int_0.753]
// CHECK:STDOUT:     %.loc60_22.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc60 [concrete = constants.%int_0.753]
// CHECK:STDOUT:     %.loc60_22.2: %i32 = converted %int_0, %.loc60_22.1 [concrete = constants.%int_0.753]
// CHECK:STDOUT:     %Try.WithSelf.FromBreak.call.loc60: init @PropagateOnly.%R.as_type.loc58_57.1 (%R.as_type) to %.loc58_63.2 = call %specific_impl_fn.loc60(%.loc60_22.2)
// CHECK:STDOUT:     %Destroy.facet.loc59_35.3: %Destroy.type = facet_value constants.%ControlFlow.402, (constants.%DestroyImpl.lookup_impl_witness.cd7, constants.%SubobjectDestroy.lookup_impl_witness.74f) [symbolic = %Destroy.facet.loc59_35.5 (constants.%Destroy.facet.8ad)]
// CHECK:STDOUT:     %.loc59_35.20: %Destroy.type = converted constants.%ControlFlow.402, %Destroy.facet.loc59_35.3 [symbolic = %Destroy.facet.loc59_35.5 (constants.%Destroy.facet.8ad)]
// CHECK:STDOUT:     %Destroy.facet.loc59_35.4: %Destroy.type = facet_value constants.%ControlFlow.402, (constants.%DestroyImpl.lookup_impl_witness.cd7, constants.%SubobjectDestroy.lookup_impl_witness.74f) [symbolic = %Destroy.facet.loc59_35.5 (constants.%Destroy.facet.8ad)]
// CHECK:STDOUT:     %.loc59_35.21: %Destroy.type = converted constants.%ControlFlow.402, %Destroy.facet.loc59_35.4 [symbolic = %Destroy.facet.loc59_35.5 (constants.%Destroy.facet.8ad)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc59_35.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc59_35.4)
// CHECK:STDOUT:     return %Try.WithSelf.FromBreak.call.loc60 to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @PropagateChoice(%T.loc66_21.2: type, %E.loc66_30.2: type) {
// CHECK:STDOUT:   %T.patt.loc66_21.2: %pattern_type.9a587c.1 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc66_21.2 (constants.%T.patt.3a0592.1)]
// CHECK:STDOUT:   %T.loc66_21.1: type = symbolic_binding T, 0 [symbolic = %T.loc66_21.1 (constants.%T.67d)]
// CHECK:STDOUT:   %E.patt.loc66_30.2: %pattern_type.9a587c.1 = symbolic_binding_pattern E, 1 [symbolic = %E.patt.loc66_30.2 (constants.%E.patt)]
// CHECK:STDOUT:   %E.loc66_30.1: type = symbolic_binding E, 1 [symbolic = %E.loc66_30.1 (constants.%E)]
// CHECK:STDOUT:   %MyResult.loc66_55.1: type = class_type @MyResult, @MyResult(%T.loc66_21.1, %E.loc66_30.1) [symbolic = %MyResult.loc66_55.1 (constants.%MyResult.e2e93f.1)]
// CHECK:STDOUT:   %pattern_type.loc66_40: type = pattern_type %MyResult.loc66_55.1 [symbolic = %pattern_type.loc66_40 (constants.%pattern_type.070479.1)]
// CHECK:STDOUT:   %mr.param_patt.loc66_40.2: @PropagateChoice.%pattern_type.loc66_40 (%pattern_type.070479.1) = value_param_pattern [symbolic = %mr.param_patt.loc66_40.2 (constants.%mr.param_patt)]
// CHECK:STDOUT:   %mr.patt.loc66_40.2: @PropagateChoice.%pattern_type.loc66_40 (%pattern_type.070479.1) = wrapper_binding_pattern mr, %mr.param_patt.loc66_40.2 [symbolic = %mr.patt.loc66_40.2 (constants.%mr.patt.ee7)]
// CHECK:STDOUT:   %pattern_type.loc66_59: type = pattern_type %E.loc66_30.1 [symbolic = %pattern_type.loc66_59 (constants.%pattern_type.946bb9.1)]
// CHECK:STDOUT:   %e.param_patt.loc66_59.2: @PropagateChoice.%pattern_type.loc66_59 (%pattern_type.946bb9.1) = value_param_pattern [symbolic = %e.param_patt.loc66_59.2 (constants.%e.param_patt.92c2b1.1)]
// CHECK:STDOUT:   %e.patt.loc66_59.2: @PropagateChoice.%pattern_type.loc66_59 (%pattern_type.946bb9.1) = wrapper_binding_pattern e, %e.param_patt.loc66_59.2 [symbolic = %e.patt.loc66_59.2 (constants.%e.patt.814478.1)]
// CHECK:STDOUT:   %.loc67_21.3: Core.Form = init_form %MyResult.loc66_55.1 [symbolic = %.loc67_21.3 (constants.%.a536d7.1)]
// CHECK:STDOUT:   %return.param_patt.loc67_21.2: @PropagateChoice.%pattern_type.loc66_40 (%pattern_type.070479.1) = out_param_pattern [symbolic = %return.param_patt.loc67_21.2 (constants.%return.param_patt.598e41.1)]
// CHECK:STDOUT:   %return.patt.loc67_5.2: @PropagateChoice.%pattern_type.loc66_40 (%pattern_type.070479.1) = return_slot_pattern %return.param_patt.loc67_21.2, %MyResult.loc66_55.1 [symbolic = %return.patt.loc67_5.2 (constants.%return.patt.68e102.1)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc66_40: <witness> = require_complete_type %MyResult.loc66_55.1 [symbolic = %require_complete.loc66_40 (constants.%require_complete.ba86d3.1)]
// CHECK:STDOUT:   %require_complete.loc66_59: <witness> = require_complete_type %E.loc66_30.1 [symbolic = %require_complete.loc66_59 (constants.%require_complete.441886.1)]
// CHECK:STDOUT:   %Try.lookup_impl_witness: <witness> = lookup_impl_witness %MyResult.loc66_55.1, @Try [symbolic = %Try.lookup_impl_witness (constants.%Try.lookup_impl_witness.54a)]
// CHECK:STDOUT:   %Try.facet.loc82_13.4: %Try.type = facet_value %MyResult.loc66_55.1, (%Try.lookup_impl_witness) [symbolic = %Try.facet.loc82_13.4 (constants.%Try.facet.4b2)]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet.loc82_13.4) [symbolic = %Try.WithSelf.Branch.type (constants.%Try.WithSelf.Branch.type.f7b)]
// CHECK:STDOUT:   %.loc82_13.22: type = fn_type_with_self_type %Try.WithSelf.Branch.type, %Try.facet.loc82_13.4 [symbolic = %.loc82_13.22 (constants.%.2f0)]
// CHECK:STDOUT:   %impl.elem2.loc82_13.2: @PropagateChoice.%.loc82_13.22 (%.2f0) = impl_witness_access %Try.lookup_impl_witness, element2 [symbolic = %impl.elem2.loc82_13.2 (constants.%impl.elem2.2a1)]
// CHECK:STDOUT:   %specific_impl_fn.loc82_13.3: <specific function> = specific_impl_function %impl.elem2.loc82_13.2, @Try.WithSelf.Branch(%Try.facet.loc82_13.4) [symbolic = %specific_impl_fn.loc82_13.3 (constants.%specific_impl_fn.7e7)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %tuple.type.loc82_13.1: type = tuple_type (%impl.elem0.1) [symbolic = %tuple.type.loc82_13.1 (constants.%tuple.type.168)]
// CHECK:STDOUT:   %tuple.type.loc82_13.2: type = tuple_type (%impl.elem1) [symbolic = %tuple.type.loc82_13.2 (constants.%tuple.type.89e)]
// CHECK:STDOUT:   %.loc82_13.23: type = custom_layout_type {size=0, align=0, .Continue@0: @PropagateChoice.%tuple.type.loc82_13.1 (%tuple.type.168), .Break@0: @PropagateChoice.%tuple.type.loc82_13.2 (%tuple.type.89e)} [symbolic = %.loc82_13.23 (constants.%.9f5)]
// CHECK:STDOUT:   %require_complete.loc82_13.1: <witness> = require_complete_type %impl.elem1 [symbolic = %require_complete.loc82_13.1 (constants.%require_complete.a74)]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Try.facet.loc82_13.4) [symbolic = %Try.WithSelf.FromBreak.type (constants.%Try.WithSelf.FromBreak.type.56a)]
// CHECK:STDOUT:   %.loc82_13.24: type = fn_type_with_self_type %Try.WithSelf.FromBreak.type, %Try.facet.loc82_13.4 [symbolic = %.loc82_13.24 (constants.%.c61)]
// CHECK:STDOUT:   %impl.elem3.loc82_13.2: @PropagateChoice.%.loc82_13.24 (%.c61) = impl_witness_access %Try.lookup_impl_witness, element3 [symbolic = %impl.elem3.loc82_13.2 (constants.%impl.elem3.cd9)]
// CHECK:STDOUT:   %specific_impl_fn.loc82_13.4: <specific function> = specific_impl_function %impl.elem3.loc82_13.2, @Try.WithSelf.FromBreak(%Try.facet.loc82_13.4) [symbolic = %specific_impl_fn.loc82_13.4 (constants.%specific_impl_fn.5fa)]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness: <witness> = lookup_impl_witness %ControlFlow, @DestroyImpl [symbolic = %DestroyImpl.lookup_impl_witness (constants.%DestroyImpl.lookup_impl_witness.b51)]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness: <witness> = lookup_impl_witness %ControlFlow, @SubobjectDestroy [symbolic = %SubobjectDestroy.lookup_impl_witness (constants.%SubobjectDestroy.lookup_impl_witness.5fd)]
// CHECK:STDOUT:   %Destroy.facet.loc82_13.5: %Destroy.type = facet_value %ControlFlow, (%DestroyImpl.lookup_impl_witness, %SubobjectDestroy.lookup_impl_witness) [symbolic = %Destroy.facet.loc82_13.5 (constants.%Destroy.facet.3e4)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %require_complete.loc82_13.2: <witness> = require_complete_type %impl.elem0.1 [symbolic = %require_complete.loc82_13.2 (constants.%require_complete.724)]
// CHECK:STDOUT:   %Discard.specific_fn.loc82_3.2: <specific function> = specific_function constants.%Discard, @Discard(%impl.elem0.1) [symbolic = %Discard.specific_fn.loc82_3.2 (constants.%Discard.specific_fn.dab)]
// CHECK:STDOUT:   %MyResult.Failure.type: type = fn_type @MyResult.Failure, @MyResult(%T.loc66_21.1, %E.loc66_30.1) [symbolic = %MyResult.Failure.type (constants.%MyResult.Failure.type.fc4a92.1)]
// CHECK:STDOUT:   %MyResult.Failure: @PropagateChoice.%MyResult.Failure.type (%MyResult.Failure.type.fc4a92.1) = struct_value () [symbolic = %MyResult.Failure (constants.%MyResult.Failure.fdaeb7.1)]
// CHECK:STDOUT:   %MyResult.Failure.specific_fn.loc83_24.2: <specific function> = specific_function %MyResult.Failure, @MyResult.Failure(%T.loc66_21.1, %E.loc66_30.1) [symbolic = %MyResult.Failure.specific_fn.loc83_24.2 (constants.%MyResult.Failure.specific_fn)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%mr.param: @PropagateChoice.%MyResult.loc66_55.1 (%MyResult.e2e93f.1), %e.param: @PropagateChoice.%E.loc66_30.1 (%E)) -> out %return.param: @PropagateChoice.%MyResult.loc66_55.1 (%MyResult.e2e93f.1) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %Discard.ref: %Discard.type = name_ref Discard, file.%Discard.decl [concrete = constants.%Discard]
// CHECK:STDOUT:     %mr.ref: @PropagateChoice.%MyResult.loc66_55.1 (%MyResult.e2e93f.1) = name_ref mr, %mr
// CHECK:STDOUT:     %impl.elem2.loc82_13.1: @PropagateChoice.%.loc82_13.22 (%.2f0) = impl_witness_access constants.%Try.lookup_impl_witness.54a, element2 [symbolic = %impl.elem2.loc82_13.2 (constants.%impl.elem2.2a1)]
// CHECK:STDOUT:     %bound_method.loc82_13.1: <bound method> = bound_method %mr.ref, %impl.elem2.loc82_13.1
// CHECK:STDOUT:     %Try.facet.loc82_13.1: %Try.type = facet_value constants.%MyResult.e2e93f.1, (constants.%Try.lookup_impl_witness.54a) [symbolic = %Try.facet.loc82_13.4 (constants.%Try.facet.4b2)]
// CHECK:STDOUT:     %.loc82_13.1: %Try.type = converted constants.%MyResult.e2e93f.1, %Try.facet.loc82_13.1 [symbolic = %Try.facet.loc82_13.4 (constants.%Try.facet.4b2)]
// CHECK:STDOUT:     %Try.facet.loc82_13.2: %Try.type = facet_value constants.%MyResult.e2e93f.1, (constants.%Try.lookup_impl_witness.54a) [symbolic = %Try.facet.loc82_13.4 (constants.%Try.facet.4b2)]
// CHECK:STDOUT:     %.loc82_13.2: %Try.type = converted constants.%MyResult.e2e93f.1, %Try.facet.loc82_13.2 [symbolic = %Try.facet.loc82_13.4 (constants.%Try.facet.4b2)]
// CHECK:STDOUT:     %specific_impl_fn.loc82_13.1: <specific function> = specific_impl_function %impl.elem2.loc82_13.1, @Try.WithSelf.Branch(constants.%Try.facet.4b2) [symbolic = %specific_impl_fn.loc82_13.3 (constants.%specific_impl_fn.7e7)]
// CHECK:STDOUT:     %bound_method.loc82_13.2: <bound method> = bound_method %mr.ref, %specific_impl_fn.loc82_13.1
// CHECK:STDOUT:     %.loc82_13.3: ref @PropagateChoice.%ControlFlow (%ControlFlow.4a8) = temporary_storage
// CHECK:STDOUT:     %Try.WithSelf.Branch.call: init @PropagateChoice.%ControlFlow (%ControlFlow.4a8) to %.loc82_13.3 = call %bound_method.loc82_13.2(%mr.ref)
// CHECK:STDOUT:     %.loc82_13.4: ref @PropagateChoice.%ControlFlow (%ControlFlow.4a8) = temporary %.loc82_13.3, %Try.WithSelf.Branch.call
// CHECK:STDOUT:     %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:     %impl.elem0.loc82_13.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:     %bound_method.loc82_13.3: <bound method> = bound_method %int_1, %impl.elem0.loc82_13.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143]
// CHECK:STDOUT:     %specific_fn.loc82_13.1: <specific function> = specific_function %impl.elem0.loc82_13.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:     %bound_method.loc82_13.4: <bound method> = bound_method %int_1, %specific_fn.loc82_13.1 [concrete = constants.%bound_method.47f]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u1 = call %bound_method.loc82_13.4(%int_1) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc82_13.5: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc82_13.6: %u1 = converted %int_1, %.loc82_13.5 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc82_13.7: ref %u1 = class_element_access %.loc82_13.4, element0
// CHECK:STDOUT:     %impl.elem0.loc82_13.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:     %bound_method.loc82_13.5: <bound method> = bound_method %.loc82_13.6, %impl.elem0.loc82_13.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.b10]
// CHECK:STDOUT:     %specific_fn.loc82_13.2: <specific function> = specific_function %impl.elem0.loc82_13.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:     %bound_method.loc82_13.6: <bound method> = bound_method %.loc82_13.6, %specific_fn.loc82_13.2 [concrete = constants.%bound_method.87c]
// CHECK:STDOUT:     %.loc82_13.8: %u1 = acquire_value %.loc82_13.7
// CHECK:STDOUT:     %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc82_13.6(%.loc82_13.6, %.loc82_13.8)
// CHECK:STDOUT:     %.loc82_13.9: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:     %.loc82_13.10: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc82_13.9
// CHECK:STDOUT:     if %.loc82_13.10 br !.loc82_13.1 else br !.loc82_13.2
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc82_13.1:
// CHECK:STDOUT:     %.loc82_13.11: ref @PropagateChoice.%.loc82_13.23 (%.9f5) = class_element_access %.loc82_13.4, element1
// CHECK:STDOUT:     %.loc82_13.12: ref @PropagateChoice.%tuple.type.loc82_13.2 (%tuple.type.89e) = class_element_access %.loc82_13.11, element1
// CHECK:STDOUT:     %tuple.elem0.loc82_13.1: ref @PropagateChoice.%impl.elem1 (%impl.elem1.e40) = tuple_access %.loc82_13.12, element0
// CHECK:STDOUT:     %.loc82_13.13: @PropagateChoice.%impl.elem1 (%impl.elem1.e40) = acquire_value %tuple.elem0.loc82_13.1
// CHECK:STDOUT:     %Try.facet.loc82_13.3: %Try.type = facet_value constants.%MyResult.e2e93f.1, (constants.%Try.lookup_impl_witness.54a) [symbolic = %Try.facet.loc82_13.4 (constants.%Try.facet.4b2)]
// CHECK:STDOUT:     %.loc82_13.14: %Try.type = converted constants.%MyResult.e2e93f.1, %Try.facet.loc82_13.3 [symbolic = %Try.facet.loc82_13.4 (constants.%Try.facet.4b2)]
// CHECK:STDOUT:     %impl.elem3.loc82_13.1: @PropagateChoice.%.loc82_13.24 (%.c61) = impl_witness_access constants.%Try.lookup_impl_witness.54a, element3 [symbolic = %impl.elem3.loc82_13.2 (constants.%impl.elem3.cd9)]
// CHECK:STDOUT:     %specific_impl_fn.loc82_13.2: <specific function> = specific_impl_function %impl.elem3.loc82_13.1, @Try.WithSelf.FromBreak(constants.%Try.facet.4b2) [symbolic = %specific_impl_fn.loc82_13.4 (constants.%specific_impl_fn.5fa)]
// CHECK:STDOUT:     %.loc67_21.1: ref @PropagateChoice.%MyResult.loc66_55.1 (%MyResult.e2e93f.1) = splice_block %return.param {}
// CHECK:STDOUT:     %Try.WithSelf.FromBreak.call: init @PropagateChoice.%MyResult.loc66_55.1 (%MyResult.e2e93f.1) to %.loc67_21.1 = call %specific_impl_fn.loc82_13.2(%.loc82_13.13)
// CHECK:STDOUT:     %Destroy.facet.loc82_13.1: %Destroy.type = facet_value constants.%ControlFlow.4a8, (constants.%DestroyImpl.lookup_impl_witness.b51, constants.%SubobjectDestroy.lookup_impl_witness.5fd) [symbolic = %Destroy.facet.loc82_13.5 (constants.%Destroy.facet.3e4)]
// CHECK:STDOUT:     %.loc82_13.15: %Destroy.type = converted constants.%ControlFlow.4a8, %Destroy.facet.loc82_13.1 [symbolic = %Destroy.facet.loc82_13.5 (constants.%Destroy.facet.3e4)]
// CHECK:STDOUT:     %Destroy.facet.loc82_13.2: %Destroy.type = facet_value constants.%ControlFlow.4a8, (constants.%DestroyImpl.lookup_impl_witness.b51, constants.%SubobjectDestroy.lookup_impl_witness.5fd) [symbolic = %Destroy.facet.loc82_13.5 (constants.%Destroy.facet.3e4)]
// CHECK:STDOUT:     %.loc82_13.16: %Destroy.type = converted constants.%ControlFlow.4a8, %Destroy.facet.loc82_13.2 [symbolic = %Destroy.facet.loc82_13.5 (constants.%Destroy.facet.3e4)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc82_13.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc82_13.4)
// CHECK:STDOUT:     return %Try.WithSelf.FromBreak.call to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc82_13.2:
// CHECK:STDOUT:     %.loc82_13.17: ref @PropagateChoice.%.loc82_13.23 (%.9f5) = class_element_access %.loc82_13.4, element1
// CHECK:STDOUT:     %.loc82_13.18: ref @PropagateChoice.%tuple.type.loc82_13.1 (%tuple.type.168) = class_element_access %.loc82_13.17, element0
// CHECK:STDOUT:     %tuple.elem0.loc82_13.2: ref @PropagateChoice.%impl.elem0.1 (%impl.elem0.517) = tuple_access %.loc82_13.18, element0
// CHECK:STDOUT:     %.loc82_13.19: @PropagateChoice.%impl.elem0.1 (%impl.elem0.517) = acquire_value %tuple.elem0.loc82_13.2
// CHECK:STDOUT:     %Discard.specific_fn.loc82_3.1: <specific function> = specific_function %Discard.ref, @Discard(constants.%impl.elem0.517) [symbolic = %Discard.specific_fn.loc82_3.2 (constants.%Discard.specific_fn.dab)]
// CHECK:STDOUT:     %Discard.call: init %empty_tuple.type = call %Discard.specific_fn.loc82_3.1(%.loc82_13.19)
// CHECK:STDOUT:     %Destroy.facet.loc82_13.3: %Destroy.type = facet_value constants.%ControlFlow.4a8, (constants.%DestroyImpl.lookup_impl_witness.b51, constants.%SubobjectDestroy.lookup_impl_witness.5fd) [symbolic = %Destroy.facet.loc82_13.5 (constants.%Destroy.facet.3e4)]
// CHECK:STDOUT:     %.loc82_13.20: %Destroy.type = converted constants.%ControlFlow.4a8, %Destroy.facet.loc82_13.3 [symbolic = %Destroy.facet.loc82_13.5 (constants.%Destroy.facet.3e4)]
// CHECK:STDOUT:     %Destroy.facet.loc82_13.4: %Destroy.type = facet_value constants.%ControlFlow.4a8, (constants.%DestroyImpl.lookup_impl_witness.b51, constants.%SubobjectDestroy.lookup_impl_witness.5fd) [symbolic = %Destroy.facet.loc82_13.5 (constants.%Destroy.facet.3e4)]
// CHECK:STDOUT:     %.loc82_13.21: %Destroy.type = converted constants.%ControlFlow.4a8, %Destroy.facet.loc82_13.4 [symbolic = %Destroy.facet.loc82_13.5 (constants.%Destroy.facet.3e4)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc82_13.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc82_13.4)
// CHECK:STDOUT:     %MyResult.ref.loc83: %MyResult.type = name_ref MyResult, file.%MyResult.decl [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:     %T.ref.loc83: type = name_ref T, %T.loc66_21.2 [symbolic = %T.loc66_21.1 (constants.%T.67d)]
// CHECK:STDOUT:     %E.ref.loc83: type = name_ref E, %E.loc66_30.2 [symbolic = %E.loc66_30.1 (constants.%E)]
// CHECK:STDOUT:     %MyResult.loc83: type = class_type @MyResult, @MyResult(constants.%T.67d, constants.%E) [symbolic = %MyResult.loc66_55.1 (constants.%MyResult.e2e93f.1)]
// CHECK:STDOUT:     %.loc83: @PropagateChoice.%MyResult.Failure.type (%MyResult.Failure.type.fc4a92.1) = specific_constant generated.%MyResult.Failure.decl, @MyResult(constants.%T.67d, constants.%E) [symbolic = %MyResult.Failure (constants.%MyResult.Failure.fdaeb7.1)]
// CHECK:STDOUT:     %Failure.ref: @PropagateChoice.%MyResult.Failure.type (%MyResult.Failure.type.fc4a92.1) = name_ref Failure, %.loc83 [symbolic = %MyResult.Failure (constants.%MyResult.Failure.fdaeb7.1)]
// CHECK:STDOUT:     %e.ref: @PropagateChoice.%E.loc66_30.1 (%E) = name_ref e, %e
// CHECK:STDOUT:     %MyResult.Failure.specific_fn.loc83_24.1: <specific function> = specific_function %Failure.ref, @MyResult.Failure(constants.%T.67d, constants.%E) [symbolic = %MyResult.Failure.specific_fn.loc83_24.2 (constants.%MyResult.Failure.specific_fn)]
// CHECK:STDOUT:     %.loc67_21.2: ref @PropagateChoice.%MyResult.loc66_55.1 (%MyResult.e2e93f.1) = splice_block %return.param {}
// CHECK:STDOUT:     %MyResult.Failure.call: init @PropagateChoice.%MyResult.loc66_55.1 (%MyResult.e2e93f.1) to %.loc67_21.2 = call %MyResult.Failure.specific_fn.loc83_24.1(%e.ref)
// CHECK:STDOUT:     return %MyResult.Failure.call to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @WidenedVar(%T.loc90_16.2: type, %E.loc90_25.2: type) {
// CHECK:STDOUT:   %T.patt.loc90_16.2: %pattern_type.9a587c.1 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc90_16.2 (constants.%T.patt.3a0592.1)]
// CHECK:STDOUT:   %T.loc90_16.1: type = symbolic_binding T, 0 [symbolic = %T.loc90_16.1 (constants.%T.67d)]
// CHECK:STDOUT:   %E.patt.loc90_25.2: %pattern_type.9a587c.1 = symbolic_binding_pattern E, 1 [symbolic = %E.patt.loc90_25.2 (constants.%E.patt)]
// CHECK:STDOUT:   %E.loc90_25.1: type = symbolic_binding E, 1 [symbolic = %E.loc90_25.1 (constants.%E)]
// CHECK:STDOUT:   %pattern_type.loc90_34: type = pattern_type %T.loc90_16.1 [symbolic = %pattern_type.loc90_34 (constants.%pattern_type.51d1c4.1)]
// CHECK:STDOUT:   %t.param_patt.loc90_34.2: @WidenedVar.%pattern_type.loc90_34 (%pattern_type.51d1c4.1) = value_param_pattern [symbolic = %t.param_patt.loc90_34.2 (constants.%t.param_patt.513)]
// CHECK:STDOUT:   %t.patt.loc90_34.2: @WidenedVar.%pattern_type.loc90_34 (%pattern_type.51d1c4.1) = wrapper_binding_pattern t, %t.param_patt.loc90_34.2 [symbolic = %t.patt.loc90_34.2 (constants.%t.patt.c64)]
// CHECK:STDOUT:   %pattern_type.loc90_47: type = pattern_type %E.loc90_25.1 [symbolic = %pattern_type.loc90_47 (constants.%pattern_type.946bb9.1)]
// CHECK:STDOUT:   %e.param_patt.loc90_47.2: @WidenedVar.%pattern_type.loc90_47 (%pattern_type.946bb9.1) = value_param_pattern [symbolic = %e.param_patt.loc90_47.2 (constants.%e.param_patt.92c2b1.1)]
// CHECK:STDOUT:   %e.patt.loc90_47.2: @WidenedVar.%pattern_type.loc90_47 (%pattern_type.946bb9.1) = wrapper_binding_pattern e, %e.param_patt.loc90_47.2 [symbolic = %e.patt.loc90_47.2 (constants.%e.patt.814478.1)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc90_34: <witness> = require_complete_type %T.loc90_16.1 [symbolic = %require_complete.loc90_34 (constants.%require_complete.9443dd.1)]
// CHECK:STDOUT:   %require_complete.loc90_47: <witness> = require_complete_type %E.loc90_25.1 [symbolic = %require_complete.loc90_47 (constants.%require_complete.441886.1)]
// CHECK:STDOUT:   %MyResult.loc91_31.2: type = class_type @MyResult, @MyResult(%T.loc90_16.1, %E.loc90_25.1) [symbolic = %MyResult.loc91_31.2 (constants.%MyResult.e2e93f.1)]
// CHECK:STDOUT:   %require_complete.loc91: <witness> = require_complete_type %MyResult.loc91_31.2 [symbolic = %require_complete.loc91 (constants.%require_complete.ba86d3.1)]
// CHECK:STDOUT:   %pattern_type.loc91: type = pattern_type %MyResult.loc91_31.2 [symbolic = %pattern_type.loc91 (constants.%pattern_type.070479.1)]
// CHECK:STDOUT:   %mr.patt.loc91_16.2: @WidenedVar.%pattern_type.loc91 (%pattern_type.070479.1) = ref_binding_pattern mr [symbolic = %mr.patt.loc91_16.2 (constants.%mr.patt.cf1)]
// CHECK:STDOUT:   %mr.var_patt.loc91_3.2: @WidenedVar.%pattern_type.loc91 (%pattern_type.070479.1) = var_pattern %mr.patt.loc91_16.2 [symbolic = %mr.var_patt.loc91_3.2 (constants.%mr.var_patt)]
// CHECK:STDOUT:   %MyResult.Success.type: type = fn_type @MyResult.Success, @MyResult(%T.loc90_16.1, %E.loc90_25.1) [symbolic = %MyResult.Success.type (constants.%MyResult.Success.type.375942.1)]
// CHECK:STDOUT:   %MyResult.Success: @WidenedVar.%MyResult.Success.type (%MyResult.Success.type.375942.1) = struct_value () [symbolic = %MyResult.Success (constants.%MyResult.Success.d8de1c.1)]
// CHECK:STDOUT:   %MyResult.Success.specific_fn.loc91_49.2: <specific function> = specific_function %MyResult.Success, @MyResult.Success(%T.loc90_16.1, %E.loc90_25.1) [symbolic = %MyResult.Success.specific_fn.loc91_49.2 (constants.%MyResult.Success.specific_fn.b3fddd.2)]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness: <witness> = lookup_impl_witness %MyResult.loc91_31.2, @DestroyImpl [symbolic = %DestroyImpl.lookup_impl_witness (constants.%DestroyImpl.lookup_impl_witness.17b)]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness: <witness> = lookup_impl_witness %MyResult.loc91_31.2, @SubobjectDestroy [symbolic = %SubobjectDestroy.lookup_impl_witness (constants.%SubobjectDestroy.lookup_impl_witness.824)]
// CHECK:STDOUT:   %Destroy.facet.loc91_3.3: %Destroy.type = facet_value %MyResult.loc91_31.2, (%DestroyImpl.lookup_impl_witness, %SubobjectDestroy.lookup_impl_witness) [symbolic = %Destroy.facet.loc91_3.3 (constants.%Destroy.facet.5c2)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%t.param: @WidenedVar.%T.loc90_16.1 (%T.67d), %e.param: @WidenedVar.%E.loc90_25.1 (%E)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %mr.var: ref @WidenedVar.%MyResult.loc91_31.2 (%MyResult.e2e93f.1) = var_storage %mr.var_patt.loc91_3.1
// CHECK:STDOUT:     %MyResult.ref.loc91_35: %MyResult.type = name_ref MyResult, file.%MyResult.decl [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:     %T.ref.loc91_44: type = name_ref T, %T.loc90_16.2 [symbolic = %T.loc90_16.1 (constants.%T.67d)]
// CHECK:STDOUT:     %E.ref.loc91_47: type = name_ref E, %E.loc90_25.2 [symbolic = %E.loc90_25.1 (constants.%E)]
// CHECK:STDOUT:     %MyResult.loc91_48: type = class_type @MyResult, @MyResult(constants.%T.67d, constants.%E) [symbolic = %MyResult.loc91_31.2 (constants.%MyResult.e2e93f.1)]
// CHECK:STDOUT:     %.loc91_49: @WidenedVar.%MyResult.Success.type (%MyResult.Success.type.375942.1) = specific_constant generated.%MyResult.Success.decl, @MyResult(constants.%T.67d, constants.%E) [symbolic = %MyResult.Success (constants.%MyResult.Success.d8de1c.1)]
// CHECK:STDOUT:     %Success.ref: @WidenedVar.%MyResult.Success.type (%MyResult.Success.type.375942.1) = name_ref Success, %.loc91_49 [symbolic = %MyResult.Success (constants.%MyResult.Success.d8de1c.1)]
// CHECK:STDOUT:     %t.ref: @WidenedVar.%T.loc90_16.1 (%T.67d) = name_ref t, %t
// CHECK:STDOUT:     %MyResult.Success.specific_fn.loc91_49.1: <specific function> = specific_function %Success.ref, @MyResult.Success(constants.%T.67d, constants.%E) [symbolic = %MyResult.Success.specific_fn.loc91_49.2 (constants.%MyResult.Success.specific_fn.b3fddd.2)]
// CHECK:STDOUT:     %.loc91_3.1: ref @WidenedVar.%MyResult.loc91_31.2 (%MyResult.e2e93f.1) = splice_block %mr.var {}
// CHECK:STDOUT:     %MyResult.Success.call: init @WidenedVar.%MyResult.loc91_31.2 (%MyResult.e2e93f.1) to %.loc91_3.1 = call %MyResult.Success.specific_fn.loc91_49.1(%t.ref)
// CHECK:STDOUT:     assign %mr.var, %MyResult.Success.call
// CHECK:STDOUT:     %.loc91_31: type = splice_block %MyResult.loc91_31.1 [symbolic = %MyResult.loc91_31.2 (constants.%MyResult.e2e93f.1)] {
// CHECK:STDOUT:       %MyResult.ref.loc91_18: %MyResult.type = name_ref MyResult, file.%MyResult.decl [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:       %T.ref.loc91_27: type = name_ref T, %T.loc90_16.2 [symbolic = %T.loc90_16.1 (constants.%T.67d)]
// CHECK:STDOUT:       %E.ref.loc91_30: type = name_ref E, %E.loc90_25.2 [symbolic = %E.loc90_25.1 (constants.%E)]
// CHECK:STDOUT:       %MyResult.loc91_31.1: type = class_type @MyResult, @MyResult(constants.%T.67d, constants.%E) [symbolic = %MyResult.loc91_31.2 (constants.%MyResult.e2e93f.1)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %mr: ref @WidenedVar.%MyResult.loc91_31.2 (%MyResult.e2e93f.1) = wrapper_binding mr, %mr.var
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %mr.patt.loc91_16.1: @WidenedVar.%pattern_type.loc91 (%pattern_type.070479.1) = ref_binding_pattern mr [symbolic = %mr.patt.loc91_16.2 (constants.%mr.patt.cf1)]
// CHECK:STDOUT:       %mr.var_patt.loc91_3.1: @WidenedVar.%pattern_type.loc91 (%pattern_type.070479.1) = var_pattern %mr.patt.loc91_16.1 [symbolic = %mr.var_patt.loc91_3.2 (constants.%mr.var_patt)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %Destroy.facet.loc91_3.1: %Destroy.type = facet_value constants.%MyResult.e2e93f.1, (constants.%DestroyImpl.lookup_impl_witness.17b, constants.%SubobjectDestroy.lookup_impl_witness.824) [symbolic = %Destroy.facet.loc91_3.3 (constants.%Destroy.facet.5c2)]
// CHECK:STDOUT:     %.loc91_3.2: %Destroy.type = converted constants.%MyResult.e2e93f.1, %Destroy.facet.loc91_3.1 [symbolic = %Destroy.facet.loc91_3.3 (constants.%Destroy.facet.5c2)]
// CHECK:STDOUT:     %Destroy.facet.loc91_3.2: %Destroy.type = facet_value constants.%MyResult.e2e93f.1, (constants.%DestroyImpl.lookup_impl_witness.17b, constants.%SubobjectDestroy.lookup_impl_witness.824) [symbolic = %Destroy.facet.loc91_3.3 (constants.%Destroy.facet.5c2)]
// CHECK:STDOUT:     %.loc91_3.3: %Destroy.type = converted constants.%MyResult.e2e93f.1, %Destroy.facet.loc91_3.2 [symbolic = %Destroy.facet.loc91_3.3 (constants.%Destroy.facet.5c2)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%mr.var)
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @WidenedScrutinee(%T.loc101_22.2: type) {
// CHECK:STDOUT:   %T.patt.loc101_22.2: %pattern_type.9a587c.1 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc101_22.2 (constants.%T.patt.3a0592.1)]
// CHECK:STDOUT:   %T.loc101_22.1: type = symbolic_binding T, 0 [symbolic = %T.loc101_22.1 (constants.%T.67d)]
// CHECK:STDOUT:   %pattern_type.loc101: type = pattern_type %T.loc101_22.1 [symbolic = %pattern_type.loc101 (constants.%pattern_type.51d1c4.1)]
// CHECK:STDOUT:   %t.param_patt.loc101_31.2: @WidenedScrutinee.%pattern_type.loc101 (%pattern_type.51d1c4.1) = value_param_pattern [symbolic = %t.param_patt.loc101_31.2 (constants.%t.param_patt.513)]
// CHECK:STDOUT:   %t.patt.loc101_31.2: @WidenedScrutinee.%pattern_type.loc101 (%pattern_type.51d1c4.1) = wrapper_binding_pattern t, %t.param_patt.loc101_31.2 [symbolic = %t.patt.loc101_31.2 (constants.%t.patt.c64)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc101: <witness> = require_complete_type %T.loc101_22.1 [symbolic = %require_complete.loc101 (constants.%require_complete.9443dd.1)]
// CHECK:STDOUT:   %MakeMR.specific_fn.loc102_10.2: <specific function> = specific_function constants.%MakeMR, @MakeMR(%T.loc101_22.1, constants.%i32) [symbolic = %MakeMR.specific_fn.loc102_10.2 (constants.%MakeMR.specific_fn)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness: <witness> = lookup_impl_witness %MyResult, @DestroyImpl [symbolic = %DestroyImpl.lookup_impl_witness (constants.%DestroyImpl.lookup_impl_witness.48b)]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness: <witness> = lookup_impl_witness %MyResult, @SubobjectDestroy [symbolic = %SubobjectDestroy.lookup_impl_witness (constants.%SubobjectDestroy.lookup_impl_witness.e2f)]
// CHECK:STDOUT:   %Destroy.facet.loc102_26.3: %Destroy.type = facet_value %MyResult, (%DestroyImpl.lookup_impl_witness, %SubobjectDestroy.lookup_impl_witness) [symbolic = %Destroy.facet.loc102_26.3 (constants.%Destroy.facet.d49)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %v.patt.loc103_20.2: @WidenedScrutinee.%pattern_type.loc101 (%pattern_type.51d1c4.1) = value_binding_pattern v [symbolic = %v.patt.loc103_20.2 (constants.%v.patt.291)]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%T.loc101_22.1) [symbolic = %tuple.type (constants.%tuple.type.026b76.1)]
// CHECK:STDOUT:   %pattern_type.loc103: type = pattern_type %tuple.type [symbolic = %pattern_type.loc103 (constants.%pattern_type.b26)]
// CHECK:STDOUT:   %.loc103_20.2: @WidenedScrutinee.%pattern_type.loc103 (%pattern_type.b26) = tuple_pattern (%v.patt.loc103_20.2) [symbolic = %.loc103_20.2 (constants.%.946)]
// CHECK:STDOUT:   %.loc103_25.10: type = custom_layout_type {size=0, align=0, .Success@0: @WidenedScrutinee.%tuple.type (%tuple.type.026b76.1), .Failure@0: %tuple.type.294} [symbolic = %.loc103_25.10 (constants.%.462)]
// CHECK:STDOUT:   %Discard.specific_fn.loc104_7.2: <specific function> = specific_function constants.%Discard, @Discard(%T.loc101_22.1) [symbolic = %Discard.specific_fn.loc104_7.2 (constants.%Discard.specific_fn.4e5)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%t.param: @WidenedScrutinee.%T.loc101_22.1 (%T.67d)) -> out %return.param: %i32 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %MakeMR.ref: %MakeMR.type = name_ref MakeMR, file.%MakeMR.decl [concrete = constants.%MakeMR]
// CHECK:STDOUT:     %T.ref.loc102: type = name_ref T, %T.loc101_22.2 [symbolic = %T.loc101_22.1 (constants.%T.67d)]
// CHECK:STDOUT:     %i32.loc102: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %t.ref: @WidenedScrutinee.%T.loc101_22.1 (%T.67d) = name_ref t, %t
// CHECK:STDOUT:     %MakeMR.specific_fn.loc102_10.1: <specific function> = specific_function %MakeMR.ref, @MakeMR(constants.%T.67d, constants.%i32) [symbolic = %MakeMR.specific_fn.loc102_10.2 (constants.%MakeMR.specific_fn)]
// CHECK:STDOUT:     %.loc102_26.1: ref @WidenedScrutinee.%MyResult (%MyResult.1ad) = temporary_storage
// CHECK:STDOUT:     %MakeMR.call: init @WidenedScrutinee.%MyResult (%MyResult.1ad) to %.loc102_26.1 = call %MakeMR.specific_fn.loc102_10.1(%t.ref)
// CHECK:STDOUT:     %.loc102_26.2: ref @WidenedScrutinee.%MyResult (%MyResult.1ad) = temporary %.loc102_26.1, %MakeMR.call
// CHECK:STDOUT:     %Destroy.facet.loc102_26.1: %Destroy.type = facet_value constants.%MyResult.1ad, (constants.%DestroyImpl.lookup_impl_witness.48b, constants.%SubobjectDestroy.lookup_impl_witness.e2f) [symbolic = %Destroy.facet.loc102_26.3 (constants.%Destroy.facet.d49)]
// CHECK:STDOUT:     %.loc102_26.3: %Destroy.type = converted constants.%MyResult.1ad, %Destroy.facet.loc102_26.1 [symbolic = %Destroy.facet.loc102_26.3 (constants.%Destroy.facet.d49)]
// CHECK:STDOUT:     %Destroy.facet.loc102_26.2: %Destroy.type = facet_value constants.%MyResult.1ad, (constants.%DestroyImpl.lookup_impl_witness.48b, constants.%SubobjectDestroy.lookup_impl_witness.e2f) [symbolic = %Destroy.facet.loc102_26.3 (constants.%Destroy.facet.d49)]
// CHECK:STDOUT:     %.loc102_26.4: %Destroy.type = converted constants.%MyResult.1ad, %Destroy.facet.loc102_26.2 [symbolic = %Destroy.facet.loc102_26.3 (constants.%Destroy.facet.d49)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc102_26.2)
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %v.patt.loc103_20.1: @WidenedScrutinee.%pattern_type.loc101 (%pattern_type.51d1c4.1) = value_binding_pattern v [symbolic = %v.patt.loc103_20.2 (constants.%v.patt.291)]
// CHECK:STDOUT:       %.loc103_20.1: @WidenedScrutinee.%pattern_type.loc103 (%pattern_type.b26) = tuple_pattern (%v.patt.loc103_20.1) [symbolic = %.loc103_20.2 (constants.%.946)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:     %impl.elem0.loc103_25.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:     %bound_method.loc103_25.1: <bound method> = bound_method %int_0, %impl.elem0.loc103_25.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.837]
// CHECK:STDOUT:     %specific_fn.loc103_25.1: <specific function> = specific_function %impl.elem0.loc103_25.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:     %bound_method.loc103_25.2: <bound method> = bound_method %int_0, %specific_fn.loc103_25.1 [concrete = constants.%bound_method.ff6]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc103: init %u1 = call %bound_method.loc103_25.2(%int_0) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:     %.loc103_25.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc103 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:     %.loc103_25.2: %u1 = converted %int_0, %.loc103_25.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:     %.loc103_25.3: ref %u1 = class_element_access %.loc102_26.2, element0
// CHECK:STDOUT:     %impl.elem0.loc103_25.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:     %bound_method.loc103_25.3: <bound method> = bound_method %.loc103_25.2, %impl.elem0.loc103_25.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.916]
// CHECK:STDOUT:     %specific_fn.loc103_25.2: <specific function> = specific_function %impl.elem0.loc103_25.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:     %bound_method.loc103_25.4: <bound method> = bound_method %.loc103_25.2, %specific_fn.loc103_25.2 [concrete = constants.%bound_method.cee]
// CHECK:STDOUT:     %.loc103_25.4: %u1 = acquire_value %.loc103_25.3
// CHECK:STDOUT:     %UInt.as.EqWith.impl.Equal.call.loc103: init bool = call %bound_method.loc103_25.4(%.loc103_25.2, %.loc103_25.4)
// CHECK:STDOUT:     %.loc103_25.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc103
// CHECK:STDOUT:     %.loc103_25.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc103, %.loc103_25.5
// CHECK:STDOUT:     if %.loc103_25.6 br !match.case.then.loc103 else br !match.case.else.loc103
// CHECK:STDOUT:
// CHECK:STDOUT:   !match.case.then.loc103:
// CHECK:STDOUT:     %.loc103_25.7: ref @WidenedScrutinee.%.loc103_25.10 (%.462) = class_element_access %.loc102_26.2, element1
// CHECK:STDOUT:     %.loc103_25.8: ref @WidenedScrutinee.%tuple.type (%tuple.type.026b76.1) = class_element_access %.loc103_25.7, element0
// CHECK:STDOUT:     %tuple.elem0.loc103: ref @WidenedScrutinee.%T.loc101_22.1 (%T.67d) = tuple_access %.loc103_25.8, element0
// CHECK:STDOUT:     %.loc103_25.9: @WidenedScrutinee.%T.loc101_22.1 (%T.67d) = acquire_value %tuple.elem0.loc103
// CHECK:STDOUT:     %T.ref.loc103: type = name_ref T, %T.loc101_22.2 [symbolic = %T.loc101_22.1 (constants.%T.67d)]
// CHECK:STDOUT:     %v: @WidenedScrutinee.%T.loc101_22.1 (%T.67d) = wrapper_binding v, %.loc103_25.9
// CHECK:STDOUT:     %Discard.ref: %Discard.type = name_ref Discard, file.%Discard.decl [concrete = constants.%Discard]
// CHECK:STDOUT:     %v.ref: @WidenedScrutinee.%T.loc101_22.1 (%T.67d) = name_ref v, %v
// CHECK:STDOUT:     %Discard.specific_fn.loc104_7.1: <specific function> = specific_function %Discard.ref, @Discard(constants.%T.67d) [symbolic = %Discard.specific_fn.loc104_7.2 (constants.%Discard.specific_fn.4e5)]
// CHECK:STDOUT:     %Discard.call: init %empty_tuple.type = call %Discard.specific_fn.loc104_7.1(%v.ref)
// CHECK:STDOUT:     %int_1.loc105: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:     %impl.elem0.loc105: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:     %bound_method.loc105_15.1: <bound method> = bound_method %int_1.loc105, %impl.elem0.loc105 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.282]
// CHECK:STDOUT:     %specific_fn.loc105: <specific function> = specific_function %impl.elem0.loc105, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:     %bound_method.loc105_15.2: <bound method> = bound_method %int_1.loc105, %specific_fn.loc105 [concrete = constants.%bound_method.3bd]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc105: init %i32 = call %bound_method.loc105_15.2(%int_1.loc105) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:     %.loc105: init %i32 = converted %int_1.loc105, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc105 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:     return %.loc105
// CHECK:STDOUT:
// CHECK:STDOUT:   !match.case.else.loc103:
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %e.patt: %pattern_type.d94 = value_binding_pattern e [concrete = constants.%e.patt.aa8]
// CHECK:STDOUT:       %.loc107_20: %pattern_type.6e0 = tuple_pattern (%e.patt) [concrete = constants.%.12f]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %int_1.loc107: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:     %impl.elem0.loc107_27.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:     %bound_method.loc107_27.1: <bound method> = bound_method %int_1.loc107, %impl.elem0.loc107_27.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143]
// CHECK:STDOUT:     %specific_fn.loc107_27.1: <specific function> = specific_function %impl.elem0.loc107_27.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:     %bound_method.loc107_27.2: <bound method> = bound_method %int_1.loc107, %specific_fn.loc107_27.1 [concrete = constants.%bound_method.47f]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc107: init %u1 = call %bound_method.loc107_27.2(%int_1.loc107) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc107_27.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc107 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc107_27.2: %u1 = converted %int_1.loc107, %.loc107_27.1 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc107_27.3: ref %u1 = class_element_access %.loc102_26.2, element0
// CHECK:STDOUT:     %impl.elem0.loc107_27.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:     %bound_method.loc107_27.3: <bound method> = bound_method %.loc107_27.2, %impl.elem0.loc107_27.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.b10]
// CHECK:STDOUT:     %specific_fn.loc107_27.2: <specific function> = specific_function %impl.elem0.loc107_27.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:     %bound_method.loc107_27.4: <bound method> = bound_method %.loc107_27.2, %specific_fn.loc107_27.2 [concrete = constants.%bound_method.87c]
// CHECK:STDOUT:     %.loc107_27.4: %u1 = acquire_value %.loc107_27.3
// CHECK:STDOUT:     %UInt.as.EqWith.impl.Equal.call.loc107: init bool = call %bound_method.loc107_27.4(%.loc107_27.2, %.loc107_27.4)
// CHECK:STDOUT:     %.loc107_27.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc107
// CHECK:STDOUT:     %.loc107_27.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc107, %.loc107_27.5
// CHECK:STDOUT:     if %.loc107_27.6 br !match.case.then.loc107 else br !match.case.else.loc107
// CHECK:STDOUT:
// CHECK:STDOUT:   !match.case.then.loc107:
// CHECK:STDOUT:     %.loc107_27.7: ref @WidenedScrutinee.%.loc103_25.10 (%.462) = class_element_access %.loc102_26.2, element1
// CHECK:STDOUT:     %.loc107_27.8: ref %tuple.type.294 = class_element_access %.loc107_27.7, element1
// CHECK:STDOUT:     %tuple.elem0.loc107: ref %i32 = tuple_access %.loc107_27.8, element0
// CHECK:STDOUT:     %.loc107_27.9: %i32 = acquire_value %tuple.elem0.loc107
// CHECK:STDOUT:     %i32.loc107: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %e: %i32 = wrapper_binding e, %.loc107_27.9
// CHECK:STDOUT:     %e.ref: %i32 = name_ref e, %e
// CHECK:STDOUT:     %impl.elem0.loc107_39: %.2b9 = impl_witness_access constants.%Copy.impl_witness.8af, element0 [concrete = constants.%Int.as.Copy.impl.Op.cae]
// CHECK:STDOUT:     %bound_method.loc107_39.1: <bound method> = bound_method %e.ref, %impl.elem0.loc107_39
// CHECK:STDOUT:     %specific_fn.loc107_39: <specific function> = specific_function %impl.elem0.loc107_39, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:     %bound_method.loc107_39.2: <bound method> = bound_method %e.ref, %specific_fn.loc107_39
// CHECK:STDOUT:     %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc107_39.2(%e.ref)
// CHECK:STDOUT:     return %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:
// CHECK:STDOUT:   !match.case.else.loc107:
// CHECK:STDOUT:     br !match.done
// CHECK:STDOUT:
// CHECK:STDOUT:   !match.done:
// CHECK:STDOUT:     %int_1.loc111: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:     %impl.elem1: %.2ac = impl_witness_access constants.%Negate.impl_witness, element1 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:     %bound_method.loc111_10: <bound method> = bound_method %int_1.loc111, %impl.elem1 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op.bound]
// CHECK:STDOUT:     %Core.IntLiteral.as.Negate.impl.Op.call: init Core.IntLiteral = call %bound_method.loc111_10(%int_1.loc111) [concrete = constants.%int_-1.638]
// CHECK:STDOUT:     %impl.elem0.loc111: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:     %bound_method.loc111_12.1: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call, %impl.elem0.loc111 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.6bf]
// CHECK:STDOUT:     %specific_fn.loc111: <specific function> = specific_function %impl.elem0.loc111, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:     %bound_method.loc111_12.2: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call, %specific_fn.loc111 [concrete = constants.%bound_method.b4c]
// CHECK:STDOUT:     %.loc111_10.1: Core.IntLiteral = value_of_initializer %Core.IntLiteral.as.Negate.impl.Op.call [concrete = constants.%int_-1.638]
// CHECK:STDOUT:     %.loc111_10.2: Core.IntLiteral = converted %Core.IntLiteral.as.Negate.impl.Op.call, %.loc111_10.1 [concrete = constants.%int_-1.638]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc111: init %i32 = call %bound_method.loc111_12.2(%.loc111_10.2) [concrete = constants.%int_-1.782]
// CHECK:STDOUT:     %.loc111_12: init %i32 = converted %Core.IntLiteral.as.Negate.impl.Op.call, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc111 [concrete = constants.%int_-1.782]
// CHECK:STDOUT:     return %.loc111_12
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @PropagateOnly(constants.%R) {
// CHECK:STDOUT:   %R.patt.loc58_19.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc58_19.1 => constants.%R
// CHECK:STDOUT:   %R.as_type.loc58_57.1 => constants.%R.as_type
// CHECK:STDOUT:   %pattern_type.loc58 => constants.%pattern_type.b9a
// CHECK:STDOUT:   %r.param_patt.loc58_55.2 => constants.%r.param_patt
// CHECK:STDOUT:   %r.patt.loc58_55.2 => constants.%r.patt
// CHECK:STDOUT:   %.loc58_63.3 => constants.%.b27
// CHECK:STDOUT:   %return.param_patt.loc58_63.2 => constants.%return.param_patt.71c
// CHECK:STDOUT:   %return.patt.loc58_60.2 => constants.%return.patt.c2e
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @PropagateChoice(constants.%T.67d, constants.%E) {
// CHECK:STDOUT:   %T.patt.loc66_21.2 => constants.%T.patt.3a0592.1
// CHECK:STDOUT:   %T.loc66_21.1 => constants.%T.67d
// CHECK:STDOUT:   %E.patt.loc66_30.2 => constants.%E.patt
// CHECK:STDOUT:   %E.loc66_30.1 => constants.%E
// CHECK:STDOUT:   %MyResult.loc66_55.1 => constants.%MyResult.e2e93f.1
// CHECK:STDOUT:   %pattern_type.loc66_40 => constants.%pattern_type.070479.1
// CHECK:STDOUT:   %mr.param_patt.loc66_40.2 => constants.%mr.param_patt
// CHECK:STDOUT:   %mr.patt.loc66_40.2 => constants.%mr.patt.ee7
// CHECK:STDOUT:   %pattern_type.loc66_59 => constants.%pattern_type.946bb9.1
// CHECK:STDOUT:   %e.param_patt.loc66_59.2 => constants.%e.param_patt.92c2b1.1
// CHECK:STDOUT:   %e.patt.loc66_59.2 => constants.%e.patt.814478.1
// CHECK:STDOUT:   %.loc67_21.3 => constants.%.a536d7.1
// CHECK:STDOUT:   %return.param_patt.loc67_21.2 => constants.%return.param_patt.598e41.1
// CHECK:STDOUT:   %return.patt.loc67_5.2 => constants.%return.patt.68e102.1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @WidenedVar(constants.%T.67d, constants.%E) {
// CHECK:STDOUT:   %T.patt.loc90_16.2 => constants.%T.patt.3a0592.1
// CHECK:STDOUT:   %T.loc90_16.1 => constants.%T.67d
// CHECK:STDOUT:   %E.patt.loc90_25.2 => constants.%E.patt
// CHECK:STDOUT:   %E.loc90_25.1 => constants.%E
// CHECK:STDOUT:   %pattern_type.loc90_34 => constants.%pattern_type.51d1c4.1
// CHECK:STDOUT:   %t.param_patt.loc90_34.2 => constants.%t.param_patt.513
// CHECK:STDOUT:   %t.patt.loc90_34.2 => constants.%t.patt.c64
// CHECK:STDOUT:   %pattern_type.loc90_47 => constants.%pattern_type.946bb9.1
// CHECK:STDOUT:   %e.param_patt.loc90_47.2 => constants.%e.param_patt.92c2b1.1
// CHECK:STDOUT:   %e.patt.loc90_47.2 => constants.%e.patt.814478.1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @WidenedScrutinee(constants.%T.67d) {
// CHECK:STDOUT:   %T.patt.loc101_22.2 => constants.%T.patt.3a0592.1
// CHECK:STDOUT:   %T.loc101_22.1 => constants.%T.67d
// CHECK:STDOUT:   %pattern_type.loc101 => constants.%pattern_type.51d1c4.1
// CHECK:STDOUT:   %t.param_patt.loc101_31.2 => constants.%t.param_patt.513
// CHECK:STDOUT:   %t.patt.loc101_31.2 => constants.%t.patt.c64
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- convert.carbon = $convert
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %E: type = symbolic_binding E, 1 [symbolic]
// CHECK:STDOUT:   %MyResult.type: type = parameterized_class_name_type @MyResult [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %MyResult.generic: %MyResult.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %MyResult.Success.type.375: type = fn_type @MyResult.Success, @MyResult(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %MyResult.Success.d8d: %MyResult.Success.type.375 = struct_value () [symbolic]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.2a3: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.60e: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.51b: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.79a, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d15: %ImplicitAs.type.2a3 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.51b) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.cbf: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.d15) [concrete]
// CHECK:STDOUT:   %.c58: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.cbf, %ImplicitAs.facet.d15 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.470: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.470, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.470 [concrete]
// CHECK:STDOUT:   %bound_method.47f: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3 [concrete]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %Try.type: type = facet_type <@Try> [concrete]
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
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.3ce: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.d82, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.b10: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.d82 [concrete]
// CHECK:STDOUT:   %bound_method.87c: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.3ce [concrete]
// CHECK:STDOUT:   %ErrA: type = class_type @ErrA [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %ErrB: type = class_type @ErrB [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.4b1: type = facet_type <@ImplicitAs, @ImplicitAs(%ErrB)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.5b9: <witness> = impl_witness @ErrA.as.ImplicitAs.impl.%ImplicitAs.impl_witness_table [concrete]
// CHECK:STDOUT:   %ErrA.as.ImplicitAs.impl.Convert.type: type = fn_type @ErrA.as.ImplicitAs.impl.Convert [concrete]
// CHECK:STDOUT:   %ErrA.as.ImplicitAs.impl.Convert: %ErrA.as.ImplicitAs.impl.Convert.type = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.37a: %ImplicitAs.type.4b1 = facet_value %ErrA, (%ImplicitAs.impl_witness.5b9) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.759: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%ErrB, %ImplicitAs.facet.37a) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %n.param_patt: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %n.patt: %pattern_type.d94 = wrapper_binding_pattern n, %n.param_patt [concrete]
// CHECK:STDOUT:   %MyResult.762: type = class_type @MyResult, @MyResult(%i32, %ErrA) [concrete]
// CHECK:STDOUT:   %Inner.type: type = fn_type @Inner [concrete]
// CHECK:STDOUT:   %Inner: %Inner.type = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %tuple.type.bb7: type = tuple_type (%ErrA) [concrete]
// CHECK:STDOUT:   %.f8d: type = custom_layout_type {size=4, align=4, .Success@0: %tuple.type.294, .Failure@0: %tuple.type.bb7} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.5f4: type = struct_type {.discriminant: %u1, .payload: %.f8d} [concrete]
// CHECK:STDOUT:   %MyResult.a91: type = class_type @MyResult, @MyResult(%i32, %ErrB) [concrete]
// CHECK:STDOUT:   %.be8: Core.Form = init_form %MyResult.a91 [concrete]
// CHECK:STDOUT:   %pattern_type.80d: type = pattern_type %MyResult.a91 [concrete]
// CHECK:STDOUT:   %return.param_patt.632: %pattern_type.80d = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.7ea: %pattern_type.80d = return_slot_pattern %return.param_patt.632, %MyResult.a91 [concrete]
// CHECK:STDOUT:   %Outer.type: type = fn_type @Outer [concrete]
// CHECK:STDOUT:   %Outer: %Outer.type = struct_value () [concrete]
// CHECK:STDOUT:   %MyResult.Success.type.791: type = fn_type @MyResult.Success, @MyResult(%i32, %ErrB) [concrete]
// CHECK:STDOUT:   %MyResult.Success.1e2: %MyResult.Success.type.791 = struct_value () [concrete]
// CHECK:STDOUT:   %v.patt.1f6: %pattern_type.d94 = ref_binding_pattern v [concrete]
// CHECK:STDOUT:   %v.var_patt: %pattern_type.d94 = var_pattern %v.patt.1f6 [concrete]
// CHECK:STDOUT:   %Try.impl_witness.b55: <witness> = impl_witness @MyResult.as.Try.impl.%Try.impl_witness_table, @MyResult.as.Try.impl(%i32, %ErrB) [concrete]
// CHECK:STDOUT:   %Try.impl_witness.fd6: <witness> = impl_witness @MyResult.as.Try.impl.%Try.impl_witness_table, @MyResult.as.Try.impl(%i32, %ErrA) [concrete]
// CHECK:STDOUT:   %Try.facet.940: %Try.type = facet_value %MyResult.762, (%Try.impl_witness.fd6) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.44c: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet.940) [concrete]
// CHECK:STDOUT:   %.650: type = fn_type_with_self_type %Try.WithSelf.Branch.type.44c, %Try.facet.940 [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.type.95b: type = fn_type @MyResult.as.Try.impl.Branch, @MyResult.as.Try.impl(%i32, %ErrA) [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.31d: %MyResult.as.Try.impl.Branch.type.95b = struct_value () [concrete]
// CHECK:STDOUT:   %ControlFlow.0ce: type = class_type @ControlFlow, @ControlFlow(%i32, %ErrA) [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.specific_fn: <specific function> = specific_function %MyResult.as.Try.impl.Branch.31d, @MyResult.as.Try.impl.Branch(%i32, %ErrA) [concrete]
// CHECK:STDOUT:   %.3a6: type = custom_layout_type {size=4, align=4, .Continue@0: %tuple.type.294, .Break@0: %tuple.type.bb7} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.630: type = struct_type {.discriminant: %u1, .payload: %.3a6} [concrete]
// CHECK:STDOUT:   %Try.facet.6ff: %Try.type = facet_value %MyResult.a91, (%Try.impl_witness.b55) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type.7ff: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Try.facet.6ff) [concrete]
// CHECK:STDOUT:   %.6ce: type = fn_type_with_self_type %Try.WithSelf.FromBreak.type.7ff, %Try.facet.6ff [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.type.16e: type = fn_type @MyResult.as.Try.impl.FromBreak, @MyResult.as.Try.impl(%i32, %ErrB) [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.127: %MyResult.as.Try.impl.FromBreak.type.16e = struct_value () [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.specific_fn: <specific function> = specific_function %MyResult.as.Try.impl.FromBreak.127, @MyResult.as.Try.impl.FromBreak(%i32, %ErrB) [concrete]
// CHECK:STDOUT:   %.cfc: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.759, %ImplicitAs.facet.37a [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc62_24.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc62_24.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c2b: %Destroy.type = facet_value %i32, (%DestroyImpl.impl_witness.077, %custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc62_24.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.4: %SubobjectDestroy.WithSelf.Op.type.6870fd.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.017: %SubobjectDestroy.type = facet_value %ErrA, (%custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.7d7: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.017) [concrete]
// CHECK:STDOUT:   %Destroy.facet.7cf: %Destroy.type = facet_value %ErrA, (%DestroyImpl.impl_witness.7d7, %custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.6: type = fn_type @SubobjectDestroy.WithSelf.Op.loc62_24.6 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.6: %SubobjectDestroy.WithSelf.Op.type.6870fd.6 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.6: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.6), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.cee: %SubobjectDestroy.type = facet_value %.3a6, (%custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.be0: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.cee) [concrete]
// CHECK:STDOUT:   %Destroy.facet.f33: %Destroy.type = facet_value %.3a6, (%DestroyImpl.impl_witness.be0, %custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.b66: %SubobjectDestroy.type = facet_value %u1, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.1e5: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.b66) [concrete]
// CHECK:STDOUT:   %Destroy.facet.e08: %Destroy.type = facet_value %u1, (%DestroyImpl.impl_witness.1e5, %custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.8: type = fn_type @SubobjectDestroy.WithSelf.Op.loc62_24.8 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.8: %SubobjectDestroy.WithSelf.Op.type.6870fd.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.001: %SubobjectDestroy.type = facet_value %ControlFlow.0ce, (%custom_witness.b80ef6.8) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.ff3: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.001) [concrete]
// CHECK:STDOUT:   %Destroy.facet.d14: %Destroy.type = facet_value %ControlFlow.0ce, (%DestroyImpl.impl_witness.ff3, %custom_witness.b80ef6.8) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.9: type = fn_type @SubobjectDestroy.WithSelf.Op.loc62_23.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.9: %SubobjectDestroy.WithSelf.Op.type.6870fd.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.cf2: %SubobjectDestroy.type = facet_value %.f8d, (%custom_witness.b80ef6.9) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.153: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.cf2) [concrete]
// CHECK:STDOUT:   %Destroy.facet.5be: %Destroy.type = facet_value %.f8d, (%DestroyImpl.impl_witness.153, %custom_witness.b80ef6.9) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.11: type = fn_type @SubobjectDestroy.WithSelf.Op.loc62_23.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.11: %SubobjectDestroy.WithSelf.Op.type.6870fd.11 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.11: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.11), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.66e: %SubobjectDestroy.type = facet_value %MyResult.762, (%custom_witness.b80ef6.11) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.886: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.66e) [concrete]
// CHECK:STDOUT:   %Destroy.facet.cfd: %Destroy.type = facet_value %MyResult.762, (%DestroyImpl.impl_witness.886, %custom_witness.b80ef6.11) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.a1d: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.3c1: %Int.as.Copy.impl.Op.type.a1d = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.8af: <witness> = impl_witness imports.%Copy.impl_witness_table.f44, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.95d: %Copy.type = facet_value %i32, (%Copy.impl_witness.8af) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.f76: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.95d) [concrete]
// CHECK:STDOUT:   %.2b9: type = fn_type_with_self_type %Copy.WithSelf.Op.type.f76, %Copy.facet.95d [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.648: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.cae: %Int.as.Copy.impl.Op.type.648 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.cae, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %MyResult.Success.specific_fn.c30: <specific function> = specific_function %MyResult.Success.1e2, @MyResult.Success(%i32, %ErrB) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.685: @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.60e)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.79a = impl_witness_table (%Core.import_ref.685), @Core.IntLiteral.as.ImplicitAs.impl.bd8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.deb: @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.11d) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.08c)]
// CHECK:STDOUT:   %Core.import_ref.64b = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.2b8 = impl_witness_table (%Core.import_ref.deb, %Core.import_ref.64b), @UInt.as.EqWith.impl.4ed [concrete]
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.72f: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.a1d) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.3c1)]
// CHECK:STDOUT:   %Copy.impl_witness_table.f44 = impl_witness_table (%Core.import_ref.72f), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generated {
// CHECK:STDOUT:   %MyResult.Success.decl: @MyResult.%MyResult.Success.type (%MyResult.Success.type.375) = fn_decl @MyResult.Success [symbolic = @MyResult.%MyResult.Success (constants.%MyResult.Success.d8d)] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Outer.decl: %Outer.type = fn_decl @Outer [concrete = constants.%Outer] {
// CHECK:STDOUT:     %n.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%n.param_patt]
// CHECK:STDOUT:     %n.patt: %pattern_type.d94 = wrapper_binding_pattern n, %n.param_patt [concrete = constants.%n.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.80d = out_param_pattern [concrete = constants.%return.param_patt.632]
// CHECK:STDOUT:     %return.patt: %pattern_type.80d = return_slot_pattern %return.param_patt, %MyResult.loc61 [concrete = constants.%return.patt.7ea]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %MyResult.ref.loc61: %MyResult.type = name_ref MyResult, file.%MyResult.decl [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:     %i32.loc61_30: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %ErrB.ref.loc61: type = name_ref ErrB, file.%ErrB.decl [concrete = constants.%ErrB]
// CHECK:STDOUT:     %MyResult.loc61: type = class_type @MyResult, @MyResult(constants.%i32, constants.%ErrB) [concrete = constants.%MyResult.a91]
// CHECK:STDOUT:     %.loc61_39.3: Core.Form = init_form %MyResult.loc61 [concrete = constants.%.be8]
// CHECK:STDOUT:     %n.param: %i32 = value_param call_param0
// CHECK:STDOUT:     %i32.loc61_13: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %n: %i32 = wrapper_binding n, %n.param
// CHECK:STDOUT:     %return.param: ref %MyResult.a91 = out_param call_param1
// CHECK:STDOUT:     %return: ref %MyResult.a91 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Outer(%n.param: %i32) -> out %return.param: %MyResult.a91 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %v.var: ref %i32 = var_storage %v.var_patt
// CHECK:STDOUT:   %Inner.ref: %Inner.type = name_ref Inner, file.%Inner.decl [concrete = constants.%Inner]
// CHECK:STDOUT:   %n.ref: %i32 = name_ref n, %n
// CHECK:STDOUT:   %.loc62_23.1: ref %MyResult.762 = temporary_storage
// CHECK:STDOUT:   %Inner.call: init %MyResult.762 to %.loc62_23.1 = call %Inner.ref(%n.ref)
// CHECK:STDOUT:   %.loc62_23.2: ref %MyResult.762 = temporary %.loc62_23.1, %Inner.call
// CHECK:STDOUT:   %impl.elem2: %.650 = impl_witness_access constants.%Try.impl_witness.fd6, element2 [concrete = constants.%MyResult.as.Try.impl.Branch.31d]
// CHECK:STDOUT:   %bound_method.loc62_24.1: <bound method> = bound_method %.loc62_23.2, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc62_24.1: <specific function> = specific_function %impl.elem2, @MyResult.as.Try.impl.Branch(constants.%i32, constants.%ErrA) [concrete = constants.%MyResult.as.Try.impl.Branch.specific_fn]
// CHECK:STDOUT:   %bound_method.loc62_24.2: <bound method> = bound_method %.loc62_23.2, %specific_fn.loc62_24.1
// CHECK:STDOUT:   %.loc62_24.1: ref %ControlFlow.0ce = temporary_storage
// CHECK:STDOUT:   %.loc62_23.3: %MyResult.762 = acquire_value %.loc62_23.2
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.call: init %ControlFlow.0ce to %.loc62_24.1 = call %bound_method.loc62_24.2(%.loc62_23.3)
// CHECK:STDOUT:   %.loc62_24.2: ref %ControlFlow.0ce = temporary %.loc62_24.1, %MyResult.as.Try.impl.Branch.call
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc62_24.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc62_24.3: <bound method> = bound_method %int_1, %impl.elem0.loc62_24.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143]
// CHECK:STDOUT:   %specific_fn.loc62_24.2: <specific function> = specific_function %impl.elem0.loc62_24.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc62_24.4: <bound method> = bound_method %int_1, %specific_fn.loc62_24.2 [concrete = constants.%bound_method.47f]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u1 = call %bound_method.loc62_24.4(%int_1) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc62_24.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc62_24.4: %u1 = converted %int_1, %.loc62_24.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc62_24.5: ref %u1 = class_element_access %.loc62_24.2, element0
// CHECK:STDOUT:   %impl.elem0.loc62_24.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc62_24.5: <bound method> = bound_method %.loc62_24.4, %impl.elem0.loc62_24.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.b10]
// CHECK:STDOUT:   %specific_fn.loc62_24.3: <specific function> = specific_function %impl.elem0.loc62_24.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc62_24.6: <bound method> = bound_method %.loc62_24.4, %specific_fn.loc62_24.3 [concrete = constants.%bound_method.87c]
// CHECK:STDOUT:   %.loc62_24.6: %u1 = acquire_value %.loc62_24.5
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc62_24.6(%.loc62_24.4, %.loc62_24.6)
// CHECK:STDOUT:   %.loc62_24.7: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc62_24.8: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc62_24.7
// CHECK:STDOUT:   if %.loc62_24.8 br !.loc62_24.1 else br !.loc62_24.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc62_24.1:
// CHECK:STDOUT:   %.loc62_24.9: ref %.3a6 = class_element_access %.loc62_24.2, element1
// CHECK:STDOUT:   %.loc62_24.10: ref %tuple.type.bb7 = class_element_access %.loc62_24.9, element1
// CHECK:STDOUT:   %tuple.elem0.loc62_24.1: ref %ErrA = tuple_access %.loc62_24.10, element0
// CHECK:STDOUT:   %.loc62_24.11: %ErrA = acquire_value %tuple.elem0.loc62_24.1
// CHECK:STDOUT:   %Try.facet: %Try.type = facet_value constants.%MyResult.a91, (constants.%Try.impl_witness.b55) [concrete = constants.%Try.facet.6ff]
// CHECK:STDOUT:   %.loc62_24.12: %Try.type = converted constants.%MyResult.a91, %Try.facet [concrete = constants.%Try.facet.6ff]
// CHECK:STDOUT:   %impl.elem3: %.6ce = impl_witness_access constants.%Try.impl_witness.b55, element3 [concrete = constants.%MyResult.as.Try.impl.FromBreak.127]
// CHECK:STDOUT:   %specific_fn.loc62_24.4: <specific function> = specific_function %impl.elem3, @MyResult.as.Try.impl.FromBreak(constants.%i32, constants.%ErrB) [concrete = constants.%MyResult.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   %.loc61_39.1: ref %MyResult.a91 = splice_block %return.param {}
// CHECK:STDOUT:   %impl.elem0.loc62_24.3: %.cfc = impl_witness_access constants.%ImplicitAs.impl_witness.5b9, element0 [concrete = constants.%ErrA.as.ImplicitAs.impl.Convert]
// CHECK:STDOUT:   %bound_method.loc62_24.7: <bound method> = bound_method %.loc62_24.11, %impl.elem0.loc62_24.3
// CHECK:STDOUT:   %ErrA.as.ImplicitAs.impl.Convert.call: init %ErrB = call %bound_method.loc62_24.7(%.loc62_24.11)
// CHECK:STDOUT:   %.loc62_24.13: %ErrB = value_of_initializer %ErrA.as.ImplicitAs.impl.Convert.call
// CHECK:STDOUT:   %.loc62_24.14: %ErrB = converted %.loc62_24.11, %.loc62_24.13
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.call: init %MyResult.a91 to %.loc61_39.1 = call %specific_fn.loc62_24.4(%.loc62_24.14)
// CHECK:STDOUT:   %Destroy.facet.loc62_24.1: %Destroy.type = facet_value constants.%ControlFlow.0ce, (constants.%DestroyImpl.impl_witness.ff3, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.d14]
// CHECK:STDOUT:   %.loc62_24.15: %Destroy.type = converted constants.%ControlFlow.0ce, %Destroy.facet.loc62_24.1 [concrete = constants.%Destroy.facet.d14]
// CHECK:STDOUT:   %Destroy.facet.loc62_24.2: %Destroy.type = facet_value constants.%ControlFlow.0ce, (constants.%DestroyImpl.impl_witness.ff3, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.d14]
// CHECK:STDOUT:   %.loc62_24.16: %Destroy.type = converted constants.%ControlFlow.0ce, %Destroy.facet.loc62_24.2 [concrete = constants.%Destroy.facet.d14]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc62_24.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc62_24.2)
// CHECK:STDOUT:   %Destroy.facet.loc62_23.1: %Destroy.type = facet_value constants.%MyResult.762, (constants.%DestroyImpl.impl_witness.886, constants.%custom_witness.b80ef6.11) [concrete = constants.%Destroy.facet.cfd]
// CHECK:STDOUT:   %.loc62_23.4: %Destroy.type = converted constants.%MyResult.762, %Destroy.facet.loc62_23.1 [concrete = constants.%Destroy.facet.cfd]
// CHECK:STDOUT:   %Destroy.facet.loc62_23.2: %Destroy.type = facet_value constants.%MyResult.762, (constants.%DestroyImpl.impl_witness.886, constants.%custom_witness.b80ef6.11) [concrete = constants.%Destroy.facet.cfd]
// CHECK:STDOUT:   %.loc62_23.5: %Destroy.type = converted constants.%MyResult.762, %Destroy.facet.loc62_23.2 [concrete = constants.%Destroy.facet.cfd]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc62_23.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc62_23.2)
// CHECK:STDOUT:   %Destroy.facet.loc62_3.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc62_3.1: %Destroy.type = converted constants.%i32, %Destroy.facet.loc62_3.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc62_3.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc62_3.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc62_3.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc62_3.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%v.var)
// CHECK:STDOUT:   return %MyResult.as.Try.impl.FromBreak.call to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc62_24.2:
// CHECK:STDOUT:   %.loc62_24.17: ref %.3a6 = class_element_access %.loc62_24.2, element1
// CHECK:STDOUT:   %.loc62_24.18: ref %tuple.type.294 = class_element_access %.loc62_24.17, element0
// CHECK:STDOUT:   %tuple.elem0.loc62_24.2: ref %i32 = tuple_access %.loc62_24.18, element0
// CHECK:STDOUT:   %.loc62_24.19: %i32 = acquire_value %tuple.elem0.loc62_24.2
// CHECK:STDOUT:   %impl.elem0.loc62_24.4: %.2b9 = impl_witness_access constants.%Copy.impl_witness.8af, element0 [concrete = constants.%Int.as.Copy.impl.Op.cae]
// CHECK:STDOUT:   %bound_method.loc62_24.8: <bound method> = bound_method %.loc62_24.19, %impl.elem0.loc62_24.4
// CHECK:STDOUT:   %specific_fn.loc62_24.5: <specific function> = specific_function %impl.elem0.loc62_24.4, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc62_24.9: <bound method> = bound_method %.loc62_24.19, %specific_fn.loc62_24.5
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc62_24.9(%.loc62_24.19)
// CHECK:STDOUT:   assign %v.var, %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:   %i32.loc62: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %v: ref %i32 = wrapper_binding v, %v.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %v.patt: %pattern_type.d94 = ref_binding_pattern v [concrete = constants.%v.patt.1f6]
// CHECK:STDOUT:     %v.var_patt: %pattern_type.d94 = var_pattern %v.patt [concrete = constants.%v.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %MyResult.ref.loc63: %MyResult.type = name_ref MyResult, file.%MyResult.decl [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:   %i32.loc63: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %ErrB.ref.loc63: type = name_ref ErrB, file.%ErrB.decl [concrete = constants.%ErrB]
// CHECK:STDOUT:   %MyResult.loc63: type = class_type @MyResult, @MyResult(constants.%i32, constants.%ErrB) [concrete = constants.%MyResult.a91]
// CHECK:STDOUT:   %.loc63_29: %MyResult.Success.type.791 = specific_constant generated.%MyResult.Success.decl, @MyResult(constants.%i32, constants.%ErrB) [concrete = constants.%MyResult.Success.1e2]
// CHECK:STDOUT:   %Success.ref: %MyResult.Success.type.791 = name_ref Success, %.loc63_29 [concrete = constants.%MyResult.Success.1e2]
// CHECK:STDOUT:   %v.ref: ref %i32 = name_ref v, %v
// CHECK:STDOUT:   %MyResult.Success.specific_fn: <specific function> = specific_function %Success.ref, @MyResult.Success(constants.%i32, constants.%ErrB) [concrete = constants.%MyResult.Success.specific_fn.c30]
// CHECK:STDOUT:   %.loc61_39.2: ref %MyResult.a91 = splice_block %return.param {}
// CHECK:STDOUT:   %.loc63_38: %i32 = acquire_value %v.ref
// CHECK:STDOUT:   %MyResult.Success.call: init %MyResult.a91 to %.loc61_39.2 = call %MyResult.Success.specific_fn(%.loc63_38)
// CHECK:STDOUT:   %Destroy.facet.loc62_24.3: %Destroy.type = facet_value constants.%ControlFlow.0ce, (constants.%DestroyImpl.impl_witness.ff3, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.d14]
// CHECK:STDOUT:   %.loc62_24.20: %Destroy.type = converted constants.%ControlFlow.0ce, %Destroy.facet.loc62_24.3 [concrete = constants.%Destroy.facet.d14]
// CHECK:STDOUT:   %Destroy.facet.loc62_24.4: %Destroy.type = facet_value constants.%ControlFlow.0ce, (constants.%DestroyImpl.impl_witness.ff3, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.d14]
// CHECK:STDOUT:   %.loc62_24.21: %Destroy.type = converted constants.%ControlFlow.0ce, %Destroy.facet.loc62_24.4 [concrete = constants.%Destroy.facet.d14]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc62_24.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%.loc62_24.2)
// CHECK:STDOUT:   %Destroy.facet.loc62_23.3: %Destroy.type = facet_value constants.%MyResult.762, (constants.%DestroyImpl.impl_witness.886, constants.%custom_witness.b80ef6.11) [concrete = constants.%Destroy.facet.cfd]
// CHECK:STDOUT:   %.loc62_23.6: %Destroy.type = converted constants.%MyResult.762, %Destroy.facet.loc62_23.3 [concrete = constants.%Destroy.facet.cfd]
// CHECK:STDOUT:   %Destroy.facet.loc62_23.4: %Destroy.type = facet_value constants.%MyResult.762, (constants.%DestroyImpl.impl_witness.886, constants.%custom_witness.b80ef6.11) [concrete = constants.%Destroy.facet.cfd]
// CHECK:STDOUT:   %.loc62_23.7: %Destroy.type = converted constants.%MyResult.762, %Destroy.facet.loc62_23.4 [concrete = constants.%Destroy.facet.cfd]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc62_23.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.5(%.loc62_23.2)
// CHECK:STDOUT:   %Destroy.facet.loc62_3.3: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc62_3.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc62_3.3 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc62_3.4: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc62_3.4: %Destroy.type = converted constants.%i32, %Destroy.facet.loc62_3.4 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc62_3.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.6(%v.var)
// CHECK:STDOUT:   return %MyResult.Success.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc62_24.1(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc62_24.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc62_24.3(%self.param: ref %tuple.type.294) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %tuple.elem0: ref %i32 = tuple_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc62_24.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc62_24.1: %Destroy.type = converted constants.%i32, %Destroy.facet.loc62_24.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc62_24.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc62_24.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc62_24.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%tuple.elem0)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc62_24.4(%self.param: ref %ErrA) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc62_24.5(%self.param: ref %tuple.type.bb7) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %tuple.elem0: ref %ErrA = tuple_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc62_24.1: %Destroy.type = facet_value constants.%ErrA, (constants.%DestroyImpl.impl_witness.7d7, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.7cf]
// CHECK:STDOUT:   %.loc62_24.1: %Destroy.type = converted constants.%ErrA, %Destroy.facet.loc62_24.1 [concrete = constants.%Destroy.facet.7cf]
// CHECK:STDOUT:   %Destroy.facet.loc62_24.2: %Destroy.type = facet_value constants.%ErrA, (constants.%DestroyImpl.impl_witness.7d7, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.7cf]
// CHECK:STDOUT:   %.loc62_24.2: %Destroy.type = converted constants.%ErrA, %Destroy.facet.loc62_24.2 [concrete = constants.%Destroy.facet.7cf]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%tuple.elem0)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc62_24.6(%self.param: ref %.3a6) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc62_24.7(%self.param: ref %struct_type.discriminant.payload.630) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc62_24.1: ref %.3a6 = struct_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc62_24.1: %Destroy.type = facet_value constants.%.3a6, (constants.%DestroyImpl.impl_witness.be0, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.f33]
// CHECK:STDOUT:   %.loc62_24.2: %Destroy.type = converted constants.%.3a6, %Destroy.facet.loc62_24.1 [concrete = constants.%Destroy.facet.f33]
// CHECK:STDOUT:   %Destroy.facet.loc62_24.2: %Destroy.type = facet_value constants.%.3a6, (constants.%DestroyImpl.impl_witness.be0, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.f33]
// CHECK:STDOUT:   %.loc62_24.3: %Destroy.type = converted constants.%.3a6, %Destroy.facet.loc62_24.2 [concrete = constants.%Destroy.facet.f33]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc62_24.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc62_24.1)
// CHECK:STDOUT:   %.loc62_24.4: ref %u1 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc62_24.3: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc62_24.5: %Destroy.type = converted constants.%u1, %Destroy.facet.loc62_24.3 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %Destroy.facet.loc62_24.4: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc62_24.6: %Destroy.type = converted constants.%u1, %Destroy.facet.loc62_24.4 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc62_24.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc62_24.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc62_24.8(%self.param: ref %ControlFlow.0ce) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc62_23.1(%self.param: ref %.f8d) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc62_23.2(%self.param: ref %struct_type.discriminant.payload.5f4) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc62_23.1: ref %.f8d = struct_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc62_23.1: %Destroy.type = facet_value constants.%.f8d, (constants.%DestroyImpl.impl_witness.153, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.5be]
// CHECK:STDOUT:   %.loc62_23.2: %Destroy.type = converted constants.%.f8d, %Destroy.facet.loc62_23.1 [concrete = constants.%Destroy.facet.5be]
// CHECK:STDOUT:   %Destroy.facet.loc62_23.2: %Destroy.type = facet_value constants.%.f8d, (constants.%DestroyImpl.impl_witness.153, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.5be]
// CHECK:STDOUT:   %.loc62_23.3: %Destroy.type = converted constants.%.f8d, %Destroy.facet.loc62_23.2 [concrete = constants.%Destroy.facet.5be]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc62_23.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc62_23.1)
// CHECK:STDOUT:   %.loc62_23.4: ref %u1 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc62_23.3: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc62_23.5: %Destroy.type = converted constants.%u1, %Destroy.facet.loc62_23.3 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %Destroy.facet.loc62_23.4: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc62_23.6: %Destroy.type = converted constants.%u1, %Destroy.facet.loc62_23.4 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc62_23.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc62_23.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc62_23.3(%self.param: ref %MyResult.762) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- return_choice_binding.carbon = $return_choice_binding
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %MyResult.type: type = parameterized_class_name_type @MyResult [concrete]
// CHECK:STDOUT:   %MyResult.generic: %MyResult.type = struct_value () [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %MyResult.0b0: type = class_type @MyResult, @MyResult(%i32, %i32) [concrete]
// CHECK:STDOUT:   %pattern_type.d55: type = pattern_type %MyResult.0b0 [concrete]
// CHECK:STDOUT:   %r.param_patt: %pattern_type.d55 = value_param_pattern [concrete]
// CHECK:STDOUT:   %r.patt: %pattern_type.d55 = wrapper_binding_pattern r, %r.param_patt [concrete]
// CHECK:STDOUT:   %.109: Core.Form = init_form %MyResult.0b0 [concrete]
// CHECK:STDOUT:   %return.param_patt.942: %pattern_type.d55 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.ece: %pattern_type.d55 = return_slot_pattern %return.param_patt.942, %MyResult.0b0 [concrete]
// CHECK:STDOUT:   %Passthrough.type: type = fn_type @Passthrough [concrete]
// CHECK:STDOUT:   %Passthrough: %Passthrough.type = struct_value () [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.7f5: type = fn_type @Copy.WithSelf.Op.2 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.416: %Copy.WithSelf.Op.type.7f5 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.bab: <witness> = custom_witness (%Copy.WithSelf.Op.416), @Copy [concrete]
// CHECK:STDOUT:   %Copy.facet.1d1: %Copy.type = facet_value %MyResult.0b0, (%custom_witness.bab) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.017: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.1d1) [concrete]
// CHECK:STDOUT:   %.b88: type = fn_type_with_self_type %Copy.WithSelf.Op.type.017, %Copy.facet.1d1 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Passthrough.decl: %Passthrough.type = fn_decl @Passthrough [concrete = constants.%Passthrough] {
// CHECK:STDOUT:     %r.param_patt: %pattern_type.d55 = value_param_pattern [concrete = constants.%r.param_patt]
// CHECK:STDOUT:     %r.patt: %pattern_type.d55 = wrapper_binding_pattern r, %r.param_patt [concrete = constants.%r.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d55 = out_param_pattern [concrete = constants.%return.param_patt.942]
// CHECK:STDOUT:     %return.patt: %pattern_type.d55 = return_slot_pattern %return.param_patt, %MyResult.loc19_59 [concrete = constants.%return.patt.ece]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %MyResult.ref.loc19_42: %MyResult.type = name_ref MyResult, file.%MyResult.decl [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:     %i32.loc19_51: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %i32.loc19_56: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %MyResult.loc19_59: type = class_type @MyResult, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.0b0]
// CHECK:STDOUT:     %.loc19_59.2: Core.Form = init_form %MyResult.loc19_59 [concrete = constants.%.109]
// CHECK:STDOUT:     %r.param: %MyResult.0b0 = value_param call_param0
// CHECK:STDOUT:     %.loc19_36: type = splice_block %MyResult.loc19_36 [concrete = constants.%MyResult.0b0] {
// CHECK:STDOUT:       %MyResult.ref.loc19_19: %MyResult.type = name_ref MyResult, file.%MyResult.decl [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:       %i32.loc19_28: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %i32.loc19_33: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %MyResult.loc19_36: type = class_type @MyResult, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.0b0]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %r: %MyResult.0b0 = wrapper_binding r, %r.param
// CHECK:STDOUT:     %return.param: ref %MyResult.0b0 = out_param call_param1
// CHECK:STDOUT:     %return: ref %MyResult.0b0 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Passthrough(%r.param: %MyResult.0b0) -> out %return.param: %MyResult.0b0 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %r.ref: %MyResult.0b0 = name_ref r, %r
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %impl.elem0: %.b88 = impl_witness_access constants.%custom_witness.bab, element0 [concrete = constants.%Copy.WithSelf.Op.416]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %r.ref, %impl.elem0
// CHECK:STDOUT:   %.loc19_59.1: ref %MyResult.0b0 = splice_block %return.param {}
// CHECK:STDOUT:   %Copy.WithSelf.Op.call: init %MyResult.0b0 to %.loc19_59.1 = call %bound_method(%r.ref)
// CHECK:STDOUT:   return %Copy.WithSelf.Op.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
