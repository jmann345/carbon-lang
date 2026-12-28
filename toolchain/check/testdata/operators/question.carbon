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
// cleanup discharge resolves through `GetClassDestroyFormat`'s choice clause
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

// --- operand_with_destructor.carbon
library "[[@TEST_NAME]]";

// The temporaries of the splits above have trivial destruction, so nothing is
// called for them. Here the operand has a destructor. It is called on the path
// that returns and at the end of the arm or right-hand operand that holds the
// `?`.
class MyResult {
  var ok: bool;
  var n: i32;

  fn Make(n: i32) -> MyResult { return {.ok = n > 0, .n = n}; }

  impl as Core.DestroyImpl {
    fn Op(unused ref self) {}
  }
}

impl MyResult as Core.Try
    where .ContinueType = i32 and .BreakType = i32 {
  fn Branch(self) -> Core.ControlFlow(i32, i32) {
    if (self.ok) {
      return Core.ControlFlow(i32, i32).Continue(self.n);
    }
    return Core.ControlFlow(i32, i32).Break(self.n);
  }
  fn FromBreak(e: i32) -> Self { return {.ok = false, .n = e}; }
}

//@dump-sem-ir-begin
fn InIfExpr(n: i32, c: bool) -> MyResult {
  let v: i32 = if c then MyResult.Make(n)? else MyResult.Make(n + 1)?;
  return MyResult.Make(v);
}

fn InShortCircuit(n: i32, c: bool) -> MyResult {
  let v: bool = c and MyResult.Make(n)? > 0;
  return MyResult.Make(if v then 1 else 0);
}
//@dump-sem-ir-end

// CHECK:STDOUT: --- propagate.carbon = $propagate
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %E: type = symbolic_binding E, 1 [symbolic]
// CHECK:STDOUT:   %MyResult.type: type = parameterized_class_name_type @MyResult [concrete]
// CHECK:STDOUT:   %MyResult.generic: %MyResult.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %MyResult.Success.type.750: type = fn_type @MyResult.Success, @MyResult(%T.d9f, %E) [symbolic]
// CHECK:STDOUT:   %MyResult.Success.38d: %MyResult.Success.type.750 = struct_value () [symbolic]
// CHECK:STDOUT:   %u1.builtin: type = int_type unsigned, %int_1.5b8 [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.aa2: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %To.586: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%To.586) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.bab: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.7d7, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.f70: %ImplicitAs.type.aa2 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.bab) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.d2c: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.f70) [concrete]
// CHECK:STDOUT:   %.771: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.d2c, %ImplicitAs.facet.f70 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.b55: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.b55 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.43a: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.ba0: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264 [concrete]
// CHECK:STDOUT:   %int_0.97a: %u1 = int_value 0 [concrete]
// CHECK:STDOUT:   %MyResult.Failure.type.d64: type = fn_type @MyResult.Failure, @MyResult(%T.d9f, %E) [symbolic]
// CHECK:STDOUT:   %MyResult.Failure.279: %MyResult.Failure.type.d64 = struct_value () [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5 [concrete]
// CHECK:STDOUT:   %bound_method.86b: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264 [concrete]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %Try.type: type = facet_type <@Try> [concrete]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %EqWith.type.ddb: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.002: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.b90(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.65a: %UInt.as.EqWith.impl.Equal.type.002 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.f670f2.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.356: <witness> = impl_witness imports.%EqWith.impl_witness_table.fe4, @UInt.as.EqWith.impl.b90(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.a57: %EqWith.type.ddb = facet_value %u1, (%EqWith.impl_witness.356) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.ed9: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.a57) [concrete]
// CHECK:STDOUT:   %.b6b: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.ed9, %EqWith.facet.a57 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.9d7: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.b90(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.310: %UInt.as.EqWith.impl.Equal.type.9d7 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.fd1: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.310 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.c9f: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.310, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.c5d: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.specific_fn.c9f [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.aad: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.310 [concrete]
// CHECK:STDOUT:   %bound_method.6e8: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.c9f [concrete]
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
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %.145: type = custom_layout_type {size=4, align=4, .Success@0: %tuple.type.294, .Failure@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.6bc: type = struct_type {.discriminant: %u1, .payload: %.145} [concrete]
// CHECK:STDOUT:   %MyResult.Success.type.a4f: type = fn_type @MyResult.Success, @MyResult(%i32, %i32) [concrete]
// CHECK:STDOUT:   %MyResult.Success.8c5: %MyResult.Success.type.a4f = struct_value () [concrete]
// CHECK:STDOUT:   %MyResult.Failure.type.f59: type = fn_type @MyResult.Failure, @MyResult(%i32, %i32) [concrete]
// CHECK:STDOUT:   %MyResult.Failure.696: %MyResult.Failure.type.f59 = struct_value () [concrete]
// CHECK:STDOUT:   %OrderedWith.type.d71: type = facet_type <@OrderedWith, @OrderedWith(Core.IntLiteral)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.7163d0.1: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.f670f2.1)> [symbolic]
// CHECK:STDOUT:   %T.51d: %ImplicitAs.type.7163d0.1 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.type.7167b7.1: type = fn_type @Int.as.OrderedWith.impl.Greater.2, @Int.as.OrderedWith.impl.e36(%N, %T.51d) [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.c5d858.1: %Int.as.OrderedWith.impl.Greater.type.7167b7.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.type.7167b7.2: type = fn_type @Int.as.OrderedWith.impl.Greater.3, @Int.as.OrderedWith.impl.e36(%N, %T.51d) [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.c5d858.2: %Int.as.OrderedWith.impl.Greater.type.7167b7.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0da(%To.586) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.196: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d40: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.196) [concrete]
// CHECK:STDOUT:   %OrderedWith.impl_witness.42d: <witness> = impl_witness imports.%OrderedWith.impl_witness_table.435, @Int.as.OrderedWith.impl.e36(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %OrderedWith.facet.802: %OrderedWith.type.d71 = facet_value %i32, (%OrderedWith.impl_witness.42d) [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Greater.type.63f: type = fn_type @OrderedWith.WithSelf.Greater, @OrderedWith.WithSelf(Core.IntLiteral, %OrderedWith.facet.802) [concrete]
// CHECK:STDOUT:   %.67e: type = fn_type_with_self_type %OrderedWith.WithSelf.Greater.type.63f, %OrderedWith.facet.802 [concrete]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.type.812bb6.1: type = fn_type @Int.as.OrderedWith.impl.Greater.3, @Int.as.OrderedWith.impl.e36(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.6a3833.1: %Int.as.OrderedWith.impl.Greater.type.812bb6.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.type.812bb6.2: type = fn_type @Int.as.OrderedWith.impl.Greater.2, @Int.as.OrderedWith.impl.e36(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.6a3833.2: %Int.as.OrderedWith.impl.Greater.type.812bb6.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.specific_fn.2462f0.1: <specific function> = specific_function %Int.as.OrderedWith.impl.Greater.6a3833.2, @Int.as.OrderedWith.impl.Greater.2(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.specific_fn.2462f0.2: <specific function> = specific_function %Int.as.OrderedWith.impl.Greater.6a3833.1, @Int.as.OrderedWith.impl.Greater.3(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.3a0: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %.be9: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.3a0, %ImplicitAs.facet.d40 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.98b: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT:   %MyResult.Success.specific_fn: <specific function> = specific_function %MyResult.Success.8c5, @MyResult.Success(%i32, %i32) [concrete]
// CHECK:STDOUT:   %MyResult.Failure.specific_fn.2a6: <specific function> = specific_function %MyResult.Failure.696, @MyResult.Failure(%i32, %i32) [concrete]
// CHECK:STDOUT:   %Callee.type: type = fn_type @Callee [concrete]
// CHECK:STDOUT:   %Callee: %Callee.type = struct_value () [concrete]
// CHECK:STDOUT:   %U.51d: %ImplicitAs.type.7163d0.1 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.029bbd.1: type = fn_type @Int.as.AddWith.impl.Op.2, @Int.as.AddWith.impl.3bc(%N, %U.51d) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.c90407.1: %Int.as.AddWith.impl.Op.type.029bbd.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.029bbd.2: type = fn_type @Int.as.AddWith.impl.Op.3, @Int.as.AddWith.impl.3bc(%N, %U.51d) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.c90407.2: %Int.as.AddWith.impl.Op.type.029bbd.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %AddWith.type.4f7: type = facet_type <@AddWith, @AddWith(Core.IntLiteral)> [concrete]
// CHECK:STDOUT:   %Basic.type: type = fn_type @Basic [concrete]
// CHECK:STDOUT:   %Basic: %Basic.type = struct_value () [concrete]
// CHECK:STDOUT:   %f.patt: %pattern_type.d94 = ref_binding_pattern f [concrete]
// CHECK:STDOUT:   %f.var_patt: %pattern_type.d94 = var_pattern %f.patt [concrete]
// CHECK:STDOUT:   %Try.impl_witness.80a: <witness> = impl_witness @MyResult.as.Try.impl.%Try.impl_witness_table, @MyResult.as.Try.impl(%i32, %i32) [concrete]
// CHECK:STDOUT:   %Try.facet.534: %Try.type = facet_value %MyResult.0b0, (%Try.impl_witness.80a) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.159: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet.534) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type.b7e: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Try.facet.534) [concrete]
// CHECK:STDOUT:   %.573: type = fn_type_with_self_type %Try.WithSelf.Branch.type.159, %Try.facet.534 [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.type.b93: type = fn_type @MyResult.as.Try.impl.Branch, @MyResult.as.Try.impl(%i32, %i32) [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.09a: %MyResult.as.Try.impl.Branch.type.b93 = struct_value () [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.type.262: type = fn_type @MyResult.as.Try.impl.FromBreak, @MyResult.as.Try.impl(%i32, %i32) [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.9be: %MyResult.as.Try.impl.FromBreak.type.262 = struct_value () [concrete]
// CHECK:STDOUT:   %ControlFlow.dfc: type = class_type @ControlFlow, @ControlFlow(%i32, %i32) [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.specific_fn: <specific function> = specific_function %MyResult.as.Try.impl.Branch.09a, @MyResult.as.Try.impl.Branch(%i32, %i32) [concrete]
// CHECK:STDOUT:   %.fbf: type = custom_layout_type {size=4, align=4, .Continue@0: %tuple.type.294, .Break@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.e33: type = struct_type {.discriminant: %u1, .payload: %.fbf} [concrete]
// CHECK:STDOUT:   %.864: type = fn_type_with_self_type %Try.WithSelf.FromBreak.type.b7e, %Try.facet.534 [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.specific_fn: <specific function> = specific_function %MyResult.as.Try.impl.FromBreak.9be, @MyResult.as.Try.impl.FromBreak(%i32, %i32) [concrete]
// CHECK:STDOUT:   %pattern_type.6e0: type = pattern_type %tuple.type.294 [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.b73: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.40d: %Int.as.Copy.impl.Op.type.b73 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.2b9: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.35a: %Copy.type = facet_value %i32, (%Copy.impl_witness.2b9) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.0a9: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.35a) [concrete]
// CHECK:STDOUT:   %.14c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.0a9, %Copy.facet.35a [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.54f: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.429: %Int.as.Copy.impl.Op.type.54f = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.429, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %AddWith.impl_witness.de3: <witness> = impl_witness imports.%AddWith.impl_witness_table.add, @Int.as.AddWith.impl.3bc(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %AddWith.facet.9d2: %AddWith.type.4f7 = facet_value %i32, (%AddWith.impl_witness.de3) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.e0a: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(Core.IntLiteral, %AddWith.facet.9d2) [concrete]
// CHECK:STDOUT:   %.e2d: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.e0a, %AddWith.facet.9d2 [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.333992.1: type = fn_type @Int.as.AddWith.impl.Op.3, @Int.as.AddWith.impl.3bc(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.cfeb39.1: %Int.as.AddWith.impl.Op.type.333992.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.333992.2: type = fn_type @Int.as.AddWith.impl.Op.2, @Int.as.AddWith.impl.3bc(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.cfeb39.2: %Int.as.AddWith.impl.Op.type.333992.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.9c7ea8.1: <specific function> = specific_function %Int.as.AddWith.impl.Op.cfeb39.2, @Int.as.AddWith.impl.Op.2(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.9c7ea8.2: <specific function> = specific_function %Int.as.AddWith.impl.Op.cfeb39.1, @Int.as.AddWith.impl.Op.3(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.121: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %Statement.type: type = fn_type @Statement [concrete]
// CHECK:STDOUT:   %Statement: %Statement.type = struct_value () [concrete]
// CHECK:STDOUT:   %Chain.type: type = fn_type @Chain [concrete]
// CHECK:STDOUT:   %Chain: %Chain.type = struct_value () [concrete]
// CHECK:STDOUT:   %t.patt: %pattern_type.d94 = ref_binding_pattern t [concrete]
// CHECK:STDOUT:   %t.var_patt: %pattern_type.d94 = var_pattern %t.patt [concrete]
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
// CHECK:STDOUT:   %Copy.impl_witness.d17: <witness> = impl_witness imports.%Copy.impl_witness_table.99c [concrete]
// CHECK:STDOUT:   %Copy.facet.ed3: %Copy.type = facet_value bool, (%Copy.impl_witness.d17) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.8ad: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.ed3) [concrete]
// CHECK:STDOUT:   %.690: type = fn_type_with_self_type %Copy.WithSelf.Op.type.8ad, %Copy.facet.ed3 [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.type: type = fn_type @bool.as.Copy.impl.Op [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op: %bool.as.Copy.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.dae: @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.7d7 = impl_witness_table (%Core.import_ref.dae), @Core.IntLiteral.as.ImplicitAs.impl.4c8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.ebc: @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.002) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.65a)]
// CHECK:STDOUT:   %Core.import_ref.ee1 = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.fe4 = impl_witness_table (%Core.import_ref.ebc, %Core.import_ref.ee1), @UInt.as.EqWith.impl.b90 [concrete]
// CHECK:STDOUT:   %Core.import_ref.6b0 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.bc4c = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.43b: @Int.as.OrderedWith.impl.e36.%Int.as.OrderedWith.impl.Greater.type.2 (%Int.as.OrderedWith.impl.Greater.type.7167b7.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.OrderedWith.impl.e36.%Int.as.OrderedWith.impl.Greater.2 (constants.%Int.as.OrderedWith.impl.Greater.c5d858.1)]
// CHECK:STDOUT:   %Core.import_ref.61a = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OrderedWith.impl_witness_table.435 = impl_witness_table (%Core.import_ref.6b0, %Core.import_ref.bc4c, %Core.import_ref.43b, %Core.import_ref.61a), @Int.as.OrderedWith.impl.e36 [concrete]
// CHECK:STDOUT:   %Core.Greater.598: @Int.as.OrderedWith.impl.e36.%Int.as.OrderedWith.impl.Greater.type.1 (%Int.as.OrderedWith.impl.Greater.type.7167b7.2) = import_ref Core//prelude/types/int, Greater, loaded [symbolic = @Int.as.OrderedWith.impl.e36.%Int.as.OrderedWith.impl.Greater.1 (constants.%Int.as.OrderedWith.impl.Greater.c5d858.2)]
// CHECK:STDOUT:   %Core.import_ref.6f5: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
// CHECK:STDOUT:   %Core.import_ref.770450.2 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.4ee: @Int.as.AddWith.impl.3bc.%Int.as.AddWith.impl.Op.type.2 (%Int.as.AddWith.impl.Op.type.029bbd.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.3bc.%Int.as.AddWith.impl.Op.2 (constants.%Int.as.AddWith.impl.Op.c90407.1)]
// CHECK:STDOUT:   %AddWith.impl_witness_table.add = impl_witness_table (%Core.import_ref.770450.2, %Core.import_ref.4ee), @Int.as.AddWith.impl.3bc [concrete]
// CHECK:STDOUT:   %Core.Op.b91: @Int.as.AddWith.impl.3bc.%Int.as.AddWith.impl.Op.type.1 (%Int.as.AddWith.impl.Op.type.029bbd.2) = import_ref Core//prelude/types/int, Op, loaded [symbolic = @Int.as.AddWith.impl.3bc.%Int.as.AddWith.impl.Op.1 (constants.%Int.as.AddWith.impl.Op.c90407.2)]
// CHECK:STDOUT:   %Core.import_ref.ffdb: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffdb), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.613: %bool.as.Copy.impl.Op.type = import_ref Core//prelude/copy, loc{{\d+_\d+}}, loaded [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %Copy.impl_witness_table.99c = impl_witness_table (%Core.import_ref.613), @bool.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generated {
// CHECK:STDOUT:   %MyResult.Success.decl: @MyResult.%MyResult.Success.type (%MyResult.Success.type.750) = fn_decl @MyResult.Success [symbolic = @MyResult.%MyResult.Success (constants.%MyResult.Success.38d)] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %MyResult.Failure.decl: @MyResult.%MyResult.Failure.type (%MyResult.Failure.type.d64) = fn_decl @MyResult.Failure [symbolic = @MyResult.%MyResult.Failure (constants.%MyResult.Failure.279)] {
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
// CHECK:STDOUT:   %impl.elem2: %.573 = impl_witness_access constants.%Try.impl_witness.80a, element2 [concrete = constants.%MyResult.as.Try.impl.Branch.09a]
// CHECK:STDOUT:   %bound_method.loc45_23.1: <bound method> = bound_method %.loc45_22.2, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc45_23.1: <specific function> = specific_function %impl.elem2, @MyResult.as.Try.impl.Branch(constants.%i32, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.Branch.specific_fn]
// CHECK:STDOUT:   %bound_method.loc45_23.2: <bound method> = bound_method %.loc45_22.2, %specific_fn.loc45_23.1
// CHECK:STDOUT:   %.loc45_23.1: ref %ControlFlow.dfc = temporary_storage
// CHECK:STDOUT:   %.loc45_22.3: %MyResult.0b0 = acquire_value %.loc45_22.2
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.call: init %ControlFlow.dfc to %.loc45_23.1 = call %bound_method.loc45_23.2(%.loc45_22.3)
// CHECK:STDOUT:   %.loc45_23.2: ref %ControlFlow.dfc = temporary %.loc45_23.1, %MyResult.as.Try.impl.Branch.call
// CHECK:STDOUT:   %int_1.loc45: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc45_23.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc45_23.3: <bound method> = bound_method %int_1.loc45, %impl.elem0.loc45_23.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f]
// CHECK:STDOUT:   %specific_fn.loc45_23.2: <specific function> = specific_function %impl.elem0.loc45_23.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc45_23.4: <bound method> = bound_method %int_1.loc45, %specific_fn.loc45_23.2 [concrete = constants.%bound_method.86b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc45: init %u1 = call %bound_method.loc45_23.4(%int_1.loc45) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc45_23.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc45 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc45_23.4: %u1 = converted %int_1.loc45, %.loc45_23.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc45_23.5: ref %u1 = class_element_access %.loc45_23.2, element0
// CHECK:STDOUT:   %impl.elem0.loc45_23.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc45_23.5: <bound method> = bound_method %.loc45_23.4, %impl.elem0.loc45_23.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.aad]
// CHECK:STDOUT:   %specific_fn.loc45_23.3: <specific function> = specific_function %impl.elem0.loc45_23.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc45_23.6: <bound method> = bound_method %.loc45_23.4, %specific_fn.loc45_23.3 [concrete = constants.%bound_method.6e8]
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
// CHECK:STDOUT:   %Try.facet: %Try.type = facet_value constants.%MyResult.0b0, (constants.%Try.impl_witness.80a) [concrete = constants.%Try.facet.534]
// CHECK:STDOUT:   %.loc45_23.12: %Try.type = converted constants.%MyResult.0b0, %Try.facet [concrete = constants.%Try.facet.534]
// CHECK:STDOUT:   %impl.elem3: %.864 = impl_witness_access constants.%Try.impl_witness.80a, element3 [concrete = constants.%MyResult.as.Try.impl.FromBreak.9be]
// CHECK:STDOUT:   %specific_fn.loc45_23.4: <specific function> = specific_function %impl.elem3, @MyResult.as.Try.impl.FromBreak(constants.%i32, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   %.loc44_38.1: ref %MyResult.0b0 = splice_block %return.param {}
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.call: init %MyResult.0b0 to %.loc44_38.1 = call %specific_fn.loc45_23.4(%.loc45_23.11)
// CHECK:STDOUT:   return %MyResult.as.Try.impl.FromBreak.call to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc45_23.2:
// CHECK:STDOUT:   %.loc45_23.13: ref %.fbf = class_element_access %.loc45_23.2, element1
// CHECK:STDOUT:   %.loc45_23.14: ref %tuple.type.294 = class_element_access %.loc45_23.13, element0
// CHECK:STDOUT:   %tuple.elem0.loc45_23.2: ref %i32 = tuple_access %.loc45_23.14, element0
// CHECK:STDOUT:   %.loc45_23.15: %i32 = acquire_value %tuple.elem0.loc45_23.2
// CHECK:STDOUT:   %impl.elem0.loc45_23.3: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:   %bound_method.loc45_23.7: <bound method> = bound_method %.loc45_23.15, %impl.elem0.loc45_23.3
// CHECK:STDOUT:   %specific_fn.loc45_23.5: <specific function> = specific_function %impl.elem0.loc45_23.3, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc45_23.8: <bound method> = bound_method %.loc45_23.15, %specific_fn.loc45_23.5
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc45_23.8(%.loc45_23.15)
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
// CHECK:STDOUT:   %.loc46_28: %MyResult.Success.type.a4f = specific_constant generated.%MyResult.Success.decl, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Success.8c5]
// CHECK:STDOUT:   %Success.ref: %MyResult.Success.type.a4f = name_ref Success, %.loc46_28 [concrete = constants.%MyResult.Success.8c5]
// CHECK:STDOUT:   %f.ref: ref %i32 = name_ref f, %f
// CHECK:STDOUT:   %int_1.loc46: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem1: %.e2d = impl_witness_access constants.%AddWith.impl_witness.de3, element1 [concrete = constants.%Int.as.AddWith.impl.Op.cfeb39.2]
// CHECK:STDOUT:   %bound_method.loc46_39.1: <bound method> = bound_method %f.ref, %impl.elem1
// CHECK:STDOUT:   %specific_fn.loc46_39: <specific function> = specific_function %impl.elem1, @Int.as.AddWith.impl.Op.2(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.9c7ea8.1]
// CHECK:STDOUT:   %bound_method.loc46_39.2: <bound method> = bound_method %f.ref, %specific_fn.loc46_39
// CHECK:STDOUT:   %.loc46_37: %i32 = acquire_value %f.ref
// CHECK:STDOUT:   %.loc46_39.1: %Int.as.AddWith.impl.Op.type.333992.1 = specific_constant imports.%Core.Op.b91, @Int.as.AddWith.impl.3bc(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.AddWith.impl.Op.cfeb39.1]
// CHECK:STDOUT:   %Op.ref: %Int.as.AddWith.impl.Op.type.333992.1 = name_ref Op, %.loc46_39.1 [concrete = constants.%Int.as.AddWith.impl.Op.cfeb39.1]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.bound: <bound method> = bound_method %.loc46_37, %Op.ref
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn: <specific function> = specific_function %Op.ref, @Int.as.AddWith.impl.Op.3(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.9c7ea8.2]
// CHECK:STDOUT:   %bound_method.loc46_39.3: <bound method> = bound_method %.loc46_37, %Int.as.AddWith.impl.Op.specific_fn
// CHECK:STDOUT:   %impl.elem0.loc46: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc46_41.1: <bound method> = bound_method %int_1.loc46, %impl.elem0.loc46 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21]
// CHECK:STDOUT:   %specific_fn.loc46_41: <specific function> = specific_function %impl.elem0.loc46, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc46_41.2: <bound method> = bound_method %int_1.loc46, %specific_fn.loc46_41 [concrete = constants.%bound_method.121]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc46: init %i32 = call %bound_method.loc46_41.2(%int_1.loc46) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc46_41.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc46 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc46_41.2: %i32 = converted %int_1.loc46, %.loc46_41.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call: init %i32 = call %bound_method.loc46_39.3(%.loc46_37, %.loc46_41.2)
// CHECK:STDOUT:   %MyResult.Success.specific_fn: <specific function> = specific_function %Success.ref, @MyResult.Success(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Success.specific_fn]
// CHECK:STDOUT:   %.loc44_38.2: ref %MyResult.0b0 = splice_block %return.param {}
// CHECK:STDOUT:   %.loc46_39.2: %i32 = value_of_initializer %Int.as.AddWith.impl.Op.call
// CHECK:STDOUT:   %.loc46_39.3: %i32 = converted %Int.as.AddWith.impl.Op.call, %.loc46_39.2
// CHECK:STDOUT:   %MyResult.Success.call: init %MyResult.0b0 to %.loc44_38.2 = call %MyResult.Success.specific_fn(%.loc46_39.3)
// CHECK:STDOUT:   return %MyResult.Success.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc45_23.1(%self.param: ref %u1.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc45_23.2(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc45_23.3(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc45_23.4(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc45_23.5(%self.param: ref %tuple.type.294) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc45_23.6(%self.param: ref %.fbf) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc45_23.7(%self.param: ref %struct_type.discriminant.payload.e33) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc45_23.8(%self.param: ref %ControlFlow.dfc) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc45_22.1(%self.param: ref %.145) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc45_22.2(%self.param: ref %struct_type.discriminant.payload.6bc) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc45_22.3(%self.param: ref %MyResult.0b0) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Statement(%n.param: %i32) -> out %return.param: %MyResult.0b0 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Open.ref: %Open.type = name_ref Open, file.%Open.decl [concrete = constants.%Open]
// CHECK:STDOUT:   %n.ref.loc51: %i32 = name_ref n, %n
// CHECK:STDOUT:   %.loc51_9.1: ref %MyResult.0b0 = temporary_storage
// CHECK:STDOUT:   %Open.call: init %MyResult.0b0 to %.loc51_9.1 = call %Open.ref(%n.ref.loc51)
// CHECK:STDOUT:   %.loc51_9.2: ref %MyResult.0b0 = temporary %.loc51_9.1, %Open.call
// CHECK:STDOUT:   %impl.elem2: %.573 = impl_witness_access constants.%Try.impl_witness.80a, element2 [concrete = constants.%MyResult.as.Try.impl.Branch.09a]
// CHECK:STDOUT:   %bound_method.loc51_10.1: <bound method> = bound_method %.loc51_9.2, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc51_10.1: <specific function> = specific_function %impl.elem2, @MyResult.as.Try.impl.Branch(constants.%i32, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.Branch.specific_fn]
// CHECK:STDOUT:   %bound_method.loc51_10.2: <bound method> = bound_method %.loc51_9.2, %specific_fn.loc51_10.1
// CHECK:STDOUT:   %.loc51_10.1: ref %ControlFlow.dfc = temporary_storage
// CHECK:STDOUT:   %.loc51_9.3: %MyResult.0b0 = acquire_value %.loc51_9.2
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.call: init %ControlFlow.dfc to %.loc51_10.1 = call %bound_method.loc51_10.2(%.loc51_9.3)
// CHECK:STDOUT:   %.loc51_10.2: ref %ControlFlow.dfc = temporary %.loc51_10.1, %MyResult.as.Try.impl.Branch.call
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc51_10.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc51_10.3: <bound method> = bound_method %int_1, %impl.elem0.loc51_10.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f]
// CHECK:STDOUT:   %specific_fn.loc51_10.2: <specific function> = specific_function %impl.elem0.loc51_10.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc51_10.4: <bound method> = bound_method %int_1, %specific_fn.loc51_10.2 [concrete = constants.%bound_method.86b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u1 = call %bound_method.loc51_10.4(%int_1) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc51_10.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc51_10.4: %u1 = converted %int_1, %.loc51_10.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc51_10.5: ref %u1 = class_element_access %.loc51_10.2, element0
// CHECK:STDOUT:   %impl.elem0.loc51_10.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc51_10.5: <bound method> = bound_method %.loc51_10.4, %impl.elem0.loc51_10.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.aad]
// CHECK:STDOUT:   %specific_fn.loc51_10.3: <specific function> = specific_function %impl.elem0.loc51_10.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc51_10.6: <bound method> = bound_method %.loc51_10.4, %specific_fn.loc51_10.3 [concrete = constants.%bound_method.6e8]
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
// CHECK:STDOUT:   %Try.facet: %Try.type = facet_value constants.%MyResult.0b0, (constants.%Try.impl_witness.80a) [concrete = constants.%Try.facet.534]
// CHECK:STDOUT:   %.loc51_10.12: %Try.type = converted constants.%MyResult.0b0, %Try.facet [concrete = constants.%Try.facet.534]
// CHECK:STDOUT:   %impl.elem3: %.864 = impl_witness_access constants.%Try.impl_witness.80a, element3 [concrete = constants.%MyResult.as.Try.impl.FromBreak.9be]
// CHECK:STDOUT:   %specific_fn.loc51_10.4: <specific function> = specific_function %impl.elem3, @MyResult.as.Try.impl.FromBreak(constants.%i32, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   %.loc50_42.1: ref %MyResult.0b0 = splice_block %return.param {}
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.call: init %MyResult.0b0 to %.loc50_42.1 = call %specific_fn.loc51_10.4(%.loc51_10.11)
// CHECK:STDOUT:   return %MyResult.as.Try.impl.FromBreak.call to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc51_10.2:
// CHECK:STDOUT:   %.loc51_10.13: ref %.fbf = class_element_access %.loc51_10.2, element1
// CHECK:STDOUT:   %.loc51_10.14: ref %tuple.type.294 = class_element_access %.loc51_10.13, element0
// CHECK:STDOUT:   %tuple.elem0.loc51_10.2: ref %i32 = tuple_access %.loc51_10.14, element0
// CHECK:STDOUT:   %.loc51_10.15: %i32 = acquire_value %tuple.elem0.loc51_10.2
// CHECK:STDOUT:   %MyResult.ref.loc52: %MyResult.type = name_ref MyResult, file.%MyResult.decl [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:   %i32.loc52_19: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %i32.loc52_24: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %MyResult.loc52: type = class_type @MyResult, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.0b0]
// CHECK:STDOUT:   %.loc52: %MyResult.Success.type.a4f = specific_constant generated.%MyResult.Success.decl, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Success.8c5]
// CHECK:STDOUT:   %Success.ref: %MyResult.Success.type.a4f = name_ref Success, %.loc52 [concrete = constants.%MyResult.Success.8c5]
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
// CHECK:STDOUT:   %impl.elem2.loc59_28: %.573 = impl_witness_access constants.%Try.impl_witness.80a, element2 [concrete = constants.%MyResult.as.Try.impl.Branch.09a]
// CHECK:STDOUT:   %bound_method.loc59_28.1: <bound method> = bound_method %.loc59_27.2, %impl.elem2.loc59_28
// CHECK:STDOUT:   %specific_fn.loc59_28.1: <specific function> = specific_function %impl.elem2.loc59_28, @MyResult.as.Try.impl.Branch(constants.%i32, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.Branch.specific_fn]
// CHECK:STDOUT:   %bound_method.loc59_28.2: <bound method> = bound_method %.loc59_27.2, %specific_fn.loc59_28.1
// CHECK:STDOUT:   %.loc59_28.1: ref %ControlFlow.dfc = temporary_storage
// CHECK:STDOUT:   %.loc59_27.3: %MyResult.0b0 = acquire_value %.loc59_27.2
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.call.loc59_28: init %ControlFlow.dfc to %.loc59_28.1 = call %bound_method.loc59_28.2(%.loc59_27.3)
// CHECK:STDOUT:   %.loc59_28.2: ref %ControlFlow.dfc = temporary %.loc59_28.1, %MyResult.as.Try.impl.Branch.call.loc59_28
// CHECK:STDOUT:   %int_1.loc59_28: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc59_28.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc59_28.3: <bound method> = bound_method %int_1.loc59_28, %impl.elem0.loc59_28.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f]
// CHECK:STDOUT:   %specific_fn.loc59_28.2: <specific function> = specific_function %impl.elem0.loc59_28.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc59_28.4: <bound method> = bound_method %int_1.loc59_28, %specific_fn.loc59_28.2 [concrete = constants.%bound_method.86b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc59_28: init %u1 = call %bound_method.loc59_28.4(%int_1.loc59_28) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc59_28.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc59_28 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc59_28.4: %u1 = converted %int_1.loc59_28, %.loc59_28.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc59_28.5: ref %u1 = class_element_access %.loc59_28.2, element0
// CHECK:STDOUT:   %impl.elem0.loc59_28.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc59_28.5: <bound method> = bound_method %.loc59_28.4, %impl.elem0.loc59_28.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.aad]
// CHECK:STDOUT:   %specific_fn.loc59_28.3: <specific function> = specific_function %impl.elem0.loc59_28.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc59_28.6: <bound method> = bound_method %.loc59_28.4, %specific_fn.loc59_28.3 [concrete = constants.%bound_method.6e8]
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
// CHECK:STDOUT:   %Try.facet.loc59_28: %Try.type = facet_value constants.%MyResult.0b0, (constants.%Try.impl_witness.80a) [concrete = constants.%Try.facet.534]
// CHECK:STDOUT:   %.loc59_28.12: %Try.type = converted constants.%MyResult.0b0, %Try.facet.loc59_28 [concrete = constants.%Try.facet.534]
// CHECK:STDOUT:   %impl.elem3.loc59_28: %.864 = impl_witness_access constants.%Try.impl_witness.80a, element3 [concrete = constants.%MyResult.as.Try.impl.FromBreak.9be]
// CHECK:STDOUT:   %specific_fn.loc59_28.4: <specific function> = specific_function %impl.elem3.loc59_28, @MyResult.as.Try.impl.FromBreak(constants.%i32, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   %.loc58_38.1: ref %MyResult.0b0 = splice_block %return.param {}
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.call.loc59_28: init %MyResult.0b0 to %.loc58_38.1 = call %specific_fn.loc59_28.4(%.loc59_28.11)
// CHECK:STDOUT:   return %MyResult.as.Try.impl.FromBreak.call.loc59_28 to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc59_28.2:
// CHECK:STDOUT:   %.loc59_28.13: ref %.fbf = class_element_access %.loc59_28.2, element1
// CHECK:STDOUT:   %.loc59_28.14: ref %tuple.type.294 = class_element_access %.loc59_28.13, element0
// CHECK:STDOUT:   %tuple.elem0.loc59_28.2: ref %i32 = tuple_access %.loc59_28.14, element0
// CHECK:STDOUT:   %.loc59_28.15: %i32 = acquire_value %tuple.elem0.loc59_28.2
// CHECK:STDOUT:   %.loc59_29.1: ref %MyResult.0b0 = temporary_storage
// CHECK:STDOUT:   %Open.call.loc59_29: init %MyResult.0b0 to %.loc59_29.1 = call %Open.ref.loc59_16(%.loc59_28.15)
// CHECK:STDOUT:   %.loc59_29.2: ref %MyResult.0b0 = temporary %.loc59_29.1, %Open.call.loc59_29
// CHECK:STDOUT:   %impl.elem2.loc59_30: %.573 = impl_witness_access constants.%Try.impl_witness.80a, element2 [concrete = constants.%MyResult.as.Try.impl.Branch.09a]
// CHECK:STDOUT:   %bound_method.loc59_30.1: <bound method> = bound_method %.loc59_29.2, %impl.elem2.loc59_30
// CHECK:STDOUT:   %specific_fn.loc59_30.1: <specific function> = specific_function %impl.elem2.loc59_30, @MyResult.as.Try.impl.Branch(constants.%i32, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.Branch.specific_fn]
// CHECK:STDOUT:   %bound_method.loc59_30.2: <bound method> = bound_method %.loc59_29.2, %specific_fn.loc59_30.1
// CHECK:STDOUT:   %.loc59_30.1: ref %ControlFlow.dfc = temporary_storage
// CHECK:STDOUT:   %.loc59_29.3: %MyResult.0b0 = acquire_value %.loc59_29.2
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.call.loc59_30: init %ControlFlow.dfc to %.loc59_30.1 = call %bound_method.loc59_30.2(%.loc59_29.3)
// CHECK:STDOUT:   %.loc59_30.2: ref %ControlFlow.dfc = temporary %.loc59_30.1, %MyResult.as.Try.impl.Branch.call.loc59_30
// CHECK:STDOUT:   %int_1.loc59_30: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc59_30.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc59_30.3: <bound method> = bound_method %int_1.loc59_30, %impl.elem0.loc59_30.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f]
// CHECK:STDOUT:   %specific_fn.loc59_30.2: <specific function> = specific_function %impl.elem0.loc59_30.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc59_30.4: <bound method> = bound_method %int_1.loc59_30, %specific_fn.loc59_30.2 [concrete = constants.%bound_method.86b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc59_30: init %u1 = call %bound_method.loc59_30.4(%int_1.loc59_30) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc59_30.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc59_30 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc59_30.4: %u1 = converted %int_1.loc59_30, %.loc59_30.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc59_30.5: ref %u1 = class_element_access %.loc59_30.2, element0
// CHECK:STDOUT:   %impl.elem0.loc59_30.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc59_30.5: <bound method> = bound_method %.loc59_30.4, %impl.elem0.loc59_30.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.aad]
// CHECK:STDOUT:   %specific_fn.loc59_30.3: <specific function> = specific_function %impl.elem0.loc59_30.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc59_30.6: <bound method> = bound_method %.loc59_30.4, %specific_fn.loc59_30.3 [concrete = constants.%bound_method.6e8]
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
// CHECK:STDOUT:   %Try.facet.loc59_30: %Try.type = facet_value constants.%MyResult.0b0, (constants.%Try.impl_witness.80a) [concrete = constants.%Try.facet.534]
// CHECK:STDOUT:   %.loc59_30.12: %Try.type = converted constants.%MyResult.0b0, %Try.facet.loc59_30 [concrete = constants.%Try.facet.534]
// CHECK:STDOUT:   %impl.elem3.loc59_30: %.864 = impl_witness_access constants.%Try.impl_witness.80a, element3 [concrete = constants.%MyResult.as.Try.impl.FromBreak.9be]
// CHECK:STDOUT:   %specific_fn.loc59_30.4: <specific function> = specific_function %impl.elem3.loc59_30, @MyResult.as.Try.impl.FromBreak(constants.%i32, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   %.loc58_38.2: ref %MyResult.0b0 = splice_block %return.param {}
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.call.loc59_30: init %MyResult.0b0 to %.loc58_38.2 = call %specific_fn.loc59_30.4(%.loc59_30.11)
// CHECK:STDOUT:   return %MyResult.as.Try.impl.FromBreak.call.loc59_30 to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc59_30.2:
// CHECK:STDOUT:   %.loc59_30.13: ref %.fbf = class_element_access %.loc59_30.2, element1
// CHECK:STDOUT:   %.loc59_30.14: ref %tuple.type.294 = class_element_access %.loc59_30.13, element0
// CHECK:STDOUT:   %tuple.elem0.loc59_30.2: ref %i32 = tuple_access %.loc59_30.14, element0
// CHECK:STDOUT:   %.loc59_30.15: %i32 = acquire_value %tuple.elem0.loc59_30.2
// CHECK:STDOUT:   %impl.elem0.loc59_30.3: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:   %bound_method.loc59_30.7: <bound method> = bound_method %.loc59_30.15, %impl.elem0.loc59_30.3
// CHECK:STDOUT:   %specific_fn.loc59_30.5: <specific function> = specific_function %impl.elem0.loc59_30.3, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc59_30.8: <bound method> = bound_method %.loc59_30.15, %specific_fn.loc59_30.5
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc59_30.8(%.loc59_30.15)
// CHECK:STDOUT:   assign %t.var, %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:   %i32.loc59: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %t: ref %i32 = wrapper_binding t, %t.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %t.patt: %pattern_type.d94 = ref_binding_pattern t [concrete = constants.%t.patt]
// CHECK:STDOUT:     %t.var_patt: %pattern_type.d94 = var_pattern %t.patt [concrete = constants.%t.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %MyResult.ref.loc60: %MyResult.type = name_ref MyResult, file.%MyResult.decl [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:   %i32.loc60_19: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %i32.loc60_24: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %MyResult.loc60: type = class_type @MyResult, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.0b0]
// CHECK:STDOUT:   %.loc60_28: %MyResult.Success.type.a4f = specific_constant generated.%MyResult.Success.decl, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Success.8c5]
// CHECK:STDOUT:   %Success.ref: %MyResult.Success.type.a4f = name_ref Success, %.loc60_28 [concrete = constants.%MyResult.Success.8c5]
// CHECK:STDOUT:   %t.ref: ref %i32 = name_ref t, %t
// CHECK:STDOUT:   %MyResult.Success.specific_fn: <specific function> = specific_function %Success.ref, @MyResult.Success(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Success.specific_fn]
// CHECK:STDOUT:   %.loc58_38.3: ref %MyResult.0b0 = splice_block %return.param {}
// CHECK:STDOUT:   %.loc60_37: %i32 = acquire_value %t.ref
// CHECK:STDOUT:   %MyResult.Success.call: init %MyResult.0b0 to %.loc58_38.3 = call %MyResult.Success.specific_fn(%.loc60_37)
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
// CHECK:STDOUT:   %impl.elem2: %.573 = impl_witness_access constants.%Try.impl_witness.80a, element2 [concrete = constants.%MyResult.as.Try.impl.Branch.09a]
// CHECK:STDOUT:   %bound_method.loc66_33.1: <bound method> = bound_method %.loc66_32.2, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc66_33.1: <specific function> = specific_function %impl.elem2, @MyResult.as.Try.impl.Branch(constants.%i32, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.Branch.specific_fn]
// CHECK:STDOUT:   %bound_method.loc66_33.2: <bound method> = bound_method %.loc66_32.2, %specific_fn.loc66_33.1
// CHECK:STDOUT:   %.loc66_33.1: ref %ControlFlow.dfc = temporary_storage
// CHECK:STDOUT:   %.loc66_32.3: %MyResult.0b0 = acquire_value %.loc66_32.2
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.call: init %ControlFlow.dfc to %.loc66_33.1 = call %bound_method.loc66_33.2(%.loc66_32.3)
// CHECK:STDOUT:   %.loc66_33.2: ref %ControlFlow.dfc = temporary %.loc66_33.1, %MyResult.as.Try.impl.Branch.call
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc66_33.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc66_33.3: <bound method> = bound_method %int_1, %impl.elem0.loc66_33.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f]
// CHECK:STDOUT:   %specific_fn.loc66_33.2: <specific function> = specific_function %impl.elem0.loc66_33.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc66_33.4: <bound method> = bound_method %int_1, %specific_fn.loc66_33.2 [concrete = constants.%bound_method.86b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u1 = call %bound_method.loc66_33.4(%int_1) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc66_33.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc66_33.4: %u1 = converted %int_1, %.loc66_33.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc66_33.5: ref %u1 = class_element_access %.loc66_33.2, element0
// CHECK:STDOUT:   %impl.elem0.loc66_33.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc66_33.5: <bound method> = bound_method %.loc66_33.4, %impl.elem0.loc66_33.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.aad]
// CHECK:STDOUT:   %specific_fn.loc66_33.3: <specific function> = specific_function %impl.elem0.loc66_33.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc66_33.6: <bound method> = bound_method %.loc66_33.4, %specific_fn.loc66_33.3 [concrete = constants.%bound_method.6e8]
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
// CHECK:STDOUT:   %Try.facet: %Try.type = facet_value constants.%MyResult.0b0, (constants.%Try.impl_witness.80a) [concrete = constants.%Try.facet.534]
// CHECK:STDOUT:   %.loc66_33.12: %Try.type = converted constants.%MyResult.0b0, %Try.facet [concrete = constants.%Try.facet.534]
// CHECK:STDOUT:   %impl.elem3: %.864 = impl_witness_access constants.%Try.impl_witness.80a, element3 [concrete = constants.%MyResult.as.Try.impl.FromBreak.9be]
// CHECK:STDOUT:   %specific_fn.loc66_33.4: <specific function> = specific_function %impl.elem3, @MyResult.as.Try.impl.FromBreak(constants.%i32, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   %.loc65_41.1: ref %MyResult.0b0 = splice_block %return.param {}
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.call: init %MyResult.0b0 to %.loc65_41.1 = call %specific_fn.loc66_33.4(%.loc66_33.11)
// CHECK:STDOUT:   return %MyResult.as.Try.impl.FromBreak.call to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc66_33.2:
// CHECK:STDOUT:   %.loc66_33.13: ref %.fbf = class_element_access %.loc66_33.2, element1
// CHECK:STDOUT:   %.loc66_33.14: ref %tuple.type.294 = class_element_access %.loc66_33.13, element0
// CHECK:STDOUT:   %tuple.elem0.loc66_33.2: ref %i32 = tuple_access %.loc66_33.14, element0
// CHECK:STDOUT:   %.loc66_33.15: %i32 = acquire_value %tuple.elem0.loc66_33.2
// CHECK:STDOUT:   %Callee.call: init %i32 = call %Callee.ref(%n.ref.loc66_23, %.loc66_33.15)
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
// CHECK:STDOUT:   %.loc67_28: %MyResult.Success.type.a4f = specific_constant generated.%MyResult.Success.decl, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Success.8c5]
// CHECK:STDOUT:   %Success.ref: %MyResult.Success.type.a4f = name_ref Success, %.loc67_28 [concrete = constants.%MyResult.Success.8c5]
// CHECK:STDOUT:   %v.ref: ref %i32 = name_ref v, %v
// CHECK:STDOUT:   %MyResult.Success.specific_fn: <specific function> = specific_function %Success.ref, @MyResult.Success(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Success.specific_fn]
// CHECK:STDOUT:   %.loc65_41.2: ref %MyResult.0b0 = splice_block %return.param {}
// CHECK:STDOUT:   %.loc67_37: %i32 = acquire_value %v.ref
// CHECK:STDOUT:   %MyResult.Success.call: init %MyResult.0b0 to %.loc65_41.2 = call %MyResult.Success.specific_fn(%.loc67_37)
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
// CHECK:STDOUT:   %impl.elem0.loc76_27.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc76_27.1: <bound method> = bound_method %int_0.loc76, %impl.elem0.loc76_27.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.43a]
// CHECK:STDOUT:   %specific_fn.loc76_27.1: <specific function> = specific_function %impl.elem0.loc76_27.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc76_27.2: <bound method> = bound_method %int_0.loc76, %specific_fn.loc76_27.1 [concrete = constants.%bound_method.ba0]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc76: init %u1 = call %bound_method.loc76_27.2(%int_0.loc76) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc76_27.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc76 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc76_27.2: %u1 = converted %int_0.loc76, %.loc76_27.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc76_27.3: ref %u1 = class_element_access %r.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc76_27.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc76_27.3: <bound method> = bound_method %.loc76_27.2, %impl.elem0.loc76_27.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.fd1]
// CHECK:STDOUT:   %specific_fn.loc76_27.2: <specific function> = specific_function %impl.elem0.loc76_27.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc76_27.4: <bound method> = bound_method %.loc76_27.2, %specific_fn.loc76_27.2 [concrete = constants.%bound_method.c5d]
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
// CHECK:STDOUT:   %impl.elem2: %.573 = impl_witness_access constants.%Try.impl_witness.80a, element2 [concrete = constants.%MyResult.as.Try.impl.Branch.09a]
// CHECK:STDOUT:   %bound_method.loc77_27.1: <bound method> = bound_method %.loc77_26.2, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc77_27.1: <specific function> = specific_function %impl.elem2, @MyResult.as.Try.impl.Branch(constants.%i32, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.Branch.specific_fn]
// CHECK:STDOUT:   %bound_method.loc77_27.2: <bound method> = bound_method %.loc77_26.2, %specific_fn.loc77_27.1
// CHECK:STDOUT:   %.loc77_27.1: ref %ControlFlow.dfc = temporary_storage
// CHECK:STDOUT:   %.loc77_26.3: %MyResult.0b0 = acquire_value %.loc77_26.2
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.call: init %ControlFlow.dfc to %.loc77_27.1 = call %bound_method.loc77_27.2(%.loc77_26.3)
// CHECK:STDOUT:   %.loc77_27.2: ref %ControlFlow.dfc = temporary %.loc77_27.1, %MyResult.as.Try.impl.Branch.call
// CHECK:STDOUT:   %int_1.loc77: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc77_27.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc77_27.3: <bound method> = bound_method %int_1.loc77, %impl.elem0.loc77_27.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f]
// CHECK:STDOUT:   %specific_fn.loc77_27.2: <specific function> = specific_function %impl.elem0.loc77_27.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc77_27.4: <bound method> = bound_method %int_1.loc77, %specific_fn.loc77_27.2 [concrete = constants.%bound_method.86b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc77: init %u1 = call %bound_method.loc77_27.4(%int_1.loc77) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc77_27.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc77 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc77_27.4: %u1 = converted %int_1.loc77, %.loc77_27.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc77_27.5: ref %u1 = class_element_access %.loc77_27.2, element0
// CHECK:STDOUT:   %impl.elem0.loc77_27.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc77_27.5: <bound method> = bound_method %.loc77_27.4, %impl.elem0.loc77_27.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.aad]
// CHECK:STDOUT:   %specific_fn.loc77_27.3: <specific function> = specific_function %impl.elem0.loc77_27.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc77_27.6: <bound method> = bound_method %.loc77_27.4, %specific_fn.loc77_27.3 [concrete = constants.%bound_method.6e8]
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
// CHECK:STDOUT:   %Try.facet: %Try.type = facet_value constants.%MyResult.0b0, (constants.%Try.impl_witness.80a) [concrete = constants.%Try.facet.534]
// CHECK:STDOUT:   %.loc77_27.12: %Try.type = converted constants.%MyResult.0b0, %Try.facet [concrete = constants.%Try.facet.534]
// CHECK:STDOUT:   %impl.elem3: %.864 = impl_witness_access constants.%Try.impl_witness.80a, element3 [concrete = constants.%MyResult.as.Try.impl.FromBreak.9be]
// CHECK:STDOUT:   %specific_fn.loc77_27.4: <specific function> = specific_function %impl.elem3, @MyResult.as.Try.impl.FromBreak(constants.%i32, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   %.loc74_53.1: ref %MyResult.0b0 = splice_block %return.param {}
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.call: init %MyResult.0b0 to %.loc74_53.1 = call %specific_fn.loc77_27.4(%.loc77_27.11)
// CHECK:STDOUT:   return %MyResult.as.Try.impl.FromBreak.call to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc77_27.2:
// CHECK:STDOUT:   %.loc77_27.13: ref %.fbf = class_element_access %.loc77_27.2, element1
// CHECK:STDOUT:   %.loc77_27.14: ref %tuple.type.294 = class_element_access %.loc77_27.13, element0
// CHECK:STDOUT:   %tuple.elem0.loc77_27.2: ref %i32 = tuple_access %.loc77_27.14, element0
// CHECK:STDOUT:   %.loc77_27.15: %i32 = acquire_value %tuple.elem0.loc77_27.2
// CHECK:STDOUT:   %impl.elem0.loc77_27.3: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:   %bound_method.loc77_27.7: <bound method> = bound_method %.loc77_27.15, %impl.elem0.loc77_27.3
// CHECK:STDOUT:   %specific_fn.loc77_27.5: <specific function> = specific_function %impl.elem0.loc77_27.3, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc77_27.8: <bound method> = bound_method %.loc77_27.15, %specific_fn.loc77_27.5
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc77_27.8(%.loc77_27.15)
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
// CHECK:STDOUT:   %.loc78_32: %MyResult.Success.type.a4f = specific_constant generated.%MyResult.Success.decl, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Success.8c5]
// CHECK:STDOUT:   %Success.ref: %MyResult.Success.type.a4f = name_ref Success, %.loc78_32 [concrete = constants.%MyResult.Success.8c5]
// CHECK:STDOUT:   %w.ref: ref %i32 = name_ref w, %w
// CHECK:STDOUT:   %MyResult.Success.specific_fn: <specific function> = specific_function %Success.ref, @MyResult.Success(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Success.specific_fn]
// CHECK:STDOUT:   %.loc74_53.2: ref %MyResult.0b0 = splice_block %return.param {}
// CHECK:STDOUT:   %.loc78_41: %i32 = acquire_value %w.ref
// CHECK:STDOUT:   %MyResult.Success.call: init %MyResult.0b0 to %.loc74_53.2 = call %MyResult.Success.specific_fn(%.loc78_41)
// CHECK:STDOUT:   return %MyResult.Success.call to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc76:
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %e.patt: %pattern_type.d94 = value_binding_pattern e [concrete = constants.%e.patt.aa8]
// CHECK:STDOUT:     %.loc80_20: %pattern_type.6e0 = tuple_pattern (%e.patt) [concrete = constants.%.12f]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_1.loc80: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc80_27.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc80_27.1: <bound method> = bound_method %int_1.loc80, %impl.elem0.loc80_27.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f]
// CHECK:STDOUT:   %specific_fn.loc80_27.1: <specific function> = specific_function %impl.elem0.loc80_27.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc80_27.2: <bound method> = bound_method %int_1.loc80, %specific_fn.loc80_27.1 [concrete = constants.%bound_method.86b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc80: init %u1 = call %bound_method.loc80_27.2(%int_1.loc80) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc80_27.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc80 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc80_27.2: %u1 = converted %int_1.loc80, %.loc80_27.1 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc80_27.3: ref %u1 = class_element_access %r.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc80_27.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc80_27.3: <bound method> = bound_method %.loc80_27.2, %impl.elem0.loc80_27.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.aad]
// CHECK:STDOUT:   %specific_fn.loc80_27.2: <specific function> = specific_function %impl.elem0.loc80_27.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc80_27.4: <bound method> = bound_method %.loc80_27.2, %specific_fn.loc80_27.2 [concrete = constants.%bound_method.6e8]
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
// CHECK:STDOUT:   %.loc80_57: %MyResult.Failure.type.f59 = specific_constant generated.%MyResult.Failure.decl, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Failure.696]
// CHECK:STDOUT:   %Failure.ref.loc80: %MyResult.Failure.type.f59 = name_ref Failure, %.loc80_57 [concrete = constants.%MyResult.Failure.696]
// CHECK:STDOUT:   %e.ref: %i32 = name_ref e, %e
// CHECK:STDOUT:   %MyResult.Failure.specific_fn.loc80: <specific function> = specific_function %Failure.ref.loc80, @MyResult.Failure(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Failure.specific_fn.2a6]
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
// CHECK:STDOUT:   %.loc84_28: %MyResult.Failure.type.f59 = specific_constant generated.%MyResult.Failure.decl, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Failure.696]
// CHECK:STDOUT:   %Failure.ref.loc84: %MyResult.Failure.type.f59 = name_ref Failure, %.loc84_28 [concrete = constants.%MyResult.Failure.696]
// CHECK:STDOUT:   %int_0.loc84: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %MyResult.Failure.specific_fn.loc84: <specific function> = specific_function %Failure.ref.loc84, @MyResult.Failure(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Failure.specific_fn.2a6]
// CHECK:STDOUT:   %.loc74_53.4: ref %MyResult.0b0 = splice_block %return.param {}
// CHECK:STDOUT:   %impl.elem0.loc84: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc84_37.1: <bound method> = bound_method %int_0.loc84, %impl.elem0.loc84 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f]
// CHECK:STDOUT:   %specific_fn.loc84: <specific function> = specific_function %impl.elem0.loc84, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc84_37.2: <bound method> = bound_method %int_0.loc84, %specific_fn.loc84 [concrete = constants.%bound_method.98b]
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
// CHECK:STDOUT:   %impl.elem2.loc94_33: %.573 = impl_witness_access constants.%Try.impl_witness.80a, element2 [concrete = constants.%MyResult.as.Try.impl.Branch.09a]
// CHECK:STDOUT:   %bound_method.loc94_33.1: <bound method> = bound_method %.loc94_32.2, %impl.elem2.loc94_33
// CHECK:STDOUT:   %specific_fn.loc94_33.1: <specific function> = specific_function %impl.elem2.loc94_33, @MyResult.as.Try.impl.Branch(constants.%i32, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.Branch.specific_fn]
// CHECK:STDOUT:   %bound_method.loc94_33.2: <bound method> = bound_method %.loc94_32.2, %specific_fn.loc94_33.1
// CHECK:STDOUT:   %.loc94_33.1: ref %ControlFlow.dfc = temporary_storage
// CHECK:STDOUT:   %.loc94_32.3: %MyResult.0b0 = acquire_value %.loc94_32.2
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.call.loc94_33: init %ControlFlow.dfc to %.loc94_33.1 = call %bound_method.loc94_33.2(%.loc94_32.3)
// CHECK:STDOUT:   %.loc94_33.2: ref %ControlFlow.dfc = temporary %.loc94_33.1, %MyResult.as.Try.impl.Branch.call.loc94_33
// CHECK:STDOUT:   %int_1.loc94_33: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc94_33.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc94_33.3: <bound method> = bound_method %int_1.loc94_33, %impl.elem0.loc94_33.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f]
// CHECK:STDOUT:   %specific_fn.loc94_33.2: <specific function> = specific_function %impl.elem0.loc94_33.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc94_33.4: <bound method> = bound_method %int_1.loc94_33, %specific_fn.loc94_33.2 [concrete = constants.%bound_method.86b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc94_33: init %u1 = call %bound_method.loc94_33.4(%int_1.loc94_33) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc94_33.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc94_33 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc94_33.4: %u1 = converted %int_1.loc94_33, %.loc94_33.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc94_33.5: ref %u1 = class_element_access %.loc94_33.2, element0
// CHECK:STDOUT:   %impl.elem0.loc94_33.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc94_33.5: <bound method> = bound_method %.loc94_33.4, %impl.elem0.loc94_33.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.aad]
// CHECK:STDOUT:   %specific_fn.loc94_33.3: <specific function> = specific_function %impl.elem0.loc94_33.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc94_33.6: <bound method> = bound_method %.loc94_33.4, %specific_fn.loc94_33.3 [concrete = constants.%bound_method.6e8]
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
// CHECK:STDOUT:   %Try.facet.loc94_33: %Try.type = facet_value constants.%MyResult.0b0, (constants.%Try.impl_witness.80a) [concrete = constants.%Try.facet.534]
// CHECK:STDOUT:   %.loc94_33.12: %Try.type = converted constants.%MyResult.0b0, %Try.facet.loc94_33 [concrete = constants.%Try.facet.534]
// CHECK:STDOUT:   %impl.elem3.loc94_33: %.864 = impl_witness_access constants.%Try.impl_witness.80a, element3 [concrete = constants.%MyResult.as.Try.impl.FromBreak.9be]
// CHECK:STDOUT:   %specific_fn.loc94_33.4: <specific function> = specific_function %impl.elem3.loc94_33, @MyResult.as.Try.impl.FromBreak(constants.%i32, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   %.loc93_50.1: ref %MyResult.0b0 = splice_block %return.param {}
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.call.loc94_33: init %MyResult.0b0 to %.loc93_50.1 = call %specific_fn.loc94_33.4(%.loc94_33.11)
// CHECK:STDOUT:   return %MyResult.as.Try.impl.FromBreak.call.loc94_33 to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc94_33.2:
// CHECK:STDOUT:   %.loc94_33.13: ref %.fbf = class_element_access %.loc94_33.2, element1
// CHECK:STDOUT:   %.loc94_33.14: ref %tuple.type.294 = class_element_access %.loc94_33.13, element0
// CHECK:STDOUT:   %tuple.elem0.loc94_33.2: ref %i32 = tuple_access %.loc94_33.14, element0
// CHECK:STDOUT:   %.loc94_33.15: %i32 = acquire_value %tuple.elem0.loc94_33.2
// CHECK:STDOUT:   br !if.expr.result(%.loc94_33.15)
// CHECK:STDOUT:
// CHECK:STDOUT: !if.expr.else:
// CHECK:STDOUT:   %Open.ref.loc94_40: %Open.type = name_ref Open, file.%Open.decl [concrete = constants.%Open]
// CHECK:STDOUT:   %n.ref.loc94_45: %i32 = name_ref n, %n
// CHECK:STDOUT:   %int_1.loc94_49: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem1: %.e2d = impl_witness_access constants.%AddWith.impl_witness.de3, element1 [concrete = constants.%Int.as.AddWith.impl.Op.cfeb39.2]
// CHECK:STDOUT:   %bound_method.loc94_47.1: <bound method> = bound_method %n.ref.loc94_45, %impl.elem1
// CHECK:STDOUT:   %specific_fn.loc94_47: <specific function> = specific_function %impl.elem1, @Int.as.AddWith.impl.Op.2(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.9c7ea8.1]
// CHECK:STDOUT:   %bound_method.loc94_47.2: <bound method> = bound_method %n.ref.loc94_45, %specific_fn.loc94_47
// CHECK:STDOUT:   %.loc94_47.1: %Int.as.AddWith.impl.Op.type.333992.1 = specific_constant imports.%Core.Op.b91, @Int.as.AddWith.impl.3bc(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.AddWith.impl.Op.cfeb39.1]
// CHECK:STDOUT:   %Op.ref: %Int.as.AddWith.impl.Op.type.333992.1 = name_ref Op, %.loc94_47.1 [concrete = constants.%Int.as.AddWith.impl.Op.cfeb39.1]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.bound: <bound method> = bound_method %n.ref.loc94_45, %Op.ref
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn: <specific function> = specific_function %Op.ref, @Int.as.AddWith.impl.Op.3(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.9c7ea8.2]
// CHECK:STDOUT:   %bound_method.loc94_47.3: <bound method> = bound_method %n.ref.loc94_45, %Int.as.AddWith.impl.Op.specific_fn
// CHECK:STDOUT:   %impl.elem0.loc94_49: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc94_49.1: <bound method> = bound_method %int_1.loc94_49, %impl.elem0.loc94_49 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21]
// CHECK:STDOUT:   %specific_fn.loc94_49: <specific function> = specific_function %impl.elem0.loc94_49, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc94_49.2: <bound method> = bound_method %int_1.loc94_49, %specific_fn.loc94_49 [concrete = constants.%bound_method.121]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc94_49: init %i32 = call %bound_method.loc94_49.2(%int_1.loc94_49) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc94_49.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc94_49 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc94_49.2: %i32 = converted %int_1.loc94_49, %.loc94_49.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call: init %i32 = call %bound_method.loc94_47.3(%n.ref.loc94_45, %.loc94_49.2)
// CHECK:STDOUT:   %.loc94_50.1: ref %MyResult.0b0 = temporary_storage
// CHECK:STDOUT:   %.loc94_47.2: %i32 = value_of_initializer %Int.as.AddWith.impl.Op.call
// CHECK:STDOUT:   %.loc94_47.3: %i32 = converted %Int.as.AddWith.impl.Op.call, %.loc94_47.2
// CHECK:STDOUT:   %Open.call.loc94_50: init %MyResult.0b0 to %.loc94_50.1 = call %Open.ref.loc94_40(%.loc94_47.3)
// CHECK:STDOUT:   %.loc94_50.2: ref %MyResult.0b0 = temporary %.loc94_50.1, %Open.call.loc94_50
// CHECK:STDOUT:   %impl.elem2.loc94_51: %.573 = impl_witness_access constants.%Try.impl_witness.80a, element2 [concrete = constants.%MyResult.as.Try.impl.Branch.09a]
// CHECK:STDOUT:   %bound_method.loc94_51.1: <bound method> = bound_method %.loc94_50.2, %impl.elem2.loc94_51
// CHECK:STDOUT:   %specific_fn.loc94_51.1: <specific function> = specific_function %impl.elem2.loc94_51, @MyResult.as.Try.impl.Branch(constants.%i32, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.Branch.specific_fn]
// CHECK:STDOUT:   %bound_method.loc94_51.2: <bound method> = bound_method %.loc94_50.2, %specific_fn.loc94_51.1
// CHECK:STDOUT:   %.loc94_51.1: ref %ControlFlow.dfc = temporary_storage
// CHECK:STDOUT:   %.loc94_50.3: %MyResult.0b0 = acquire_value %.loc94_50.2
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.call.loc94_51: init %ControlFlow.dfc to %.loc94_51.1 = call %bound_method.loc94_51.2(%.loc94_50.3)
// CHECK:STDOUT:   %.loc94_51.2: ref %ControlFlow.dfc = temporary %.loc94_51.1, %MyResult.as.Try.impl.Branch.call.loc94_51
// CHECK:STDOUT:   %int_1.loc94_51: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc94_51.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc94_51.3: <bound method> = bound_method %int_1.loc94_51, %impl.elem0.loc94_51.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f]
// CHECK:STDOUT:   %specific_fn.loc94_51.2: <specific function> = specific_function %impl.elem0.loc94_51.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc94_51.4: <bound method> = bound_method %int_1.loc94_51, %specific_fn.loc94_51.2 [concrete = constants.%bound_method.86b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc94_51: init %u1 = call %bound_method.loc94_51.4(%int_1.loc94_51) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc94_51.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc94_51 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc94_51.4: %u1 = converted %int_1.loc94_51, %.loc94_51.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc94_51.5: ref %u1 = class_element_access %.loc94_51.2, element0
// CHECK:STDOUT:   %impl.elem0.loc94_51.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc94_51.5: <bound method> = bound_method %.loc94_51.4, %impl.elem0.loc94_51.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.aad]
// CHECK:STDOUT:   %specific_fn.loc94_51.3: <specific function> = specific_function %impl.elem0.loc94_51.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc94_51.6: <bound method> = bound_method %.loc94_51.4, %specific_fn.loc94_51.3 [concrete = constants.%bound_method.6e8]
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
// CHECK:STDOUT:   %Try.facet.loc94_51: %Try.type = facet_value constants.%MyResult.0b0, (constants.%Try.impl_witness.80a) [concrete = constants.%Try.facet.534]
// CHECK:STDOUT:   %.loc94_51.12: %Try.type = converted constants.%MyResult.0b0, %Try.facet.loc94_51 [concrete = constants.%Try.facet.534]
// CHECK:STDOUT:   %impl.elem3.loc94_51: %.864 = impl_witness_access constants.%Try.impl_witness.80a, element3 [concrete = constants.%MyResult.as.Try.impl.FromBreak.9be]
// CHECK:STDOUT:   %specific_fn.loc94_51.4: <specific function> = specific_function %impl.elem3.loc94_51, @MyResult.as.Try.impl.FromBreak(constants.%i32, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   %.loc93_50.2: ref %MyResult.0b0 = splice_block %return.param {}
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.call.loc94_51: init %MyResult.0b0 to %.loc93_50.2 = call %specific_fn.loc94_51.4(%.loc94_51.11)
// CHECK:STDOUT:   return %MyResult.as.Try.impl.FromBreak.call.loc94_51 to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc94_51.2:
// CHECK:STDOUT:   %.loc94_51.13: ref %.fbf = class_element_access %.loc94_51.2, element1
// CHECK:STDOUT:   %.loc94_51.14: ref %tuple.type.294 = class_element_access %.loc94_51.13, element0
// CHECK:STDOUT:   %tuple.elem0.loc94_51.2: ref %i32 = tuple_access %.loc94_51.14, element0
// CHECK:STDOUT:   %.loc94_51.15: %i32 = acquire_value %tuple.elem0.loc94_51.2
// CHECK:STDOUT:   br !if.expr.result(%.loc94_51.15)
// CHECK:STDOUT:
// CHECK:STDOUT: !if.expr.result:
// CHECK:STDOUT:   %.loc94_16: %i32 = block_arg !if.expr.result
// CHECK:STDOUT:   %impl.elem0.loc94_16: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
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
// CHECK:STDOUT:   %.loc95_28: %MyResult.Success.type.a4f = specific_constant generated.%MyResult.Success.decl, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Success.8c5]
// CHECK:STDOUT:   %Success.ref: %MyResult.Success.type.a4f = name_ref Success, %.loc95_28 [concrete = constants.%MyResult.Success.8c5]
// CHECK:STDOUT:   %v.ref: ref %i32 = name_ref v, %v
// CHECK:STDOUT:   %MyResult.Success.specific_fn: <specific function> = specific_function %Success.ref, @MyResult.Success(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Success.specific_fn]
// CHECK:STDOUT:   %.loc93_50.3: ref %MyResult.0b0 = splice_block %return.param {}
// CHECK:STDOUT:   %.loc95_37: %i32 = acquire_value %v.ref
// CHECK:STDOUT:   %MyResult.Success.call: init %MyResult.0b0 to %.loc93_50.3 = call %MyResult.Success.specific_fn(%.loc95_37)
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
// CHECK:STDOUT:   %impl.elem2.loc104_30: %.573 = impl_witness_access constants.%Try.impl_witness.80a, element2 [concrete = constants.%MyResult.as.Try.impl.Branch.09a]
// CHECK:STDOUT:   %bound_method.loc104_30.1: <bound method> = bound_method %.loc104_29.2, %impl.elem2.loc104_30
// CHECK:STDOUT:   %specific_fn.loc104_30.1: <specific function> = specific_function %impl.elem2.loc104_30, @MyResult.as.Try.impl.Branch(constants.%i32, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.Branch.specific_fn]
// CHECK:STDOUT:   %bound_method.loc104_30.2: <bound method> = bound_method %.loc104_29.2, %specific_fn.loc104_30.1
// CHECK:STDOUT:   %.loc104_30.1: ref %ControlFlow.dfc = temporary_storage
// CHECK:STDOUT:   %.loc104_29.3: %MyResult.0b0 = acquire_value %.loc104_29.2
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.call: init %ControlFlow.dfc to %.loc104_30.1 = call %bound_method.loc104_30.2(%.loc104_29.3)
// CHECK:STDOUT:   %.loc104_30.2: ref %ControlFlow.dfc = temporary %.loc104_30.1, %MyResult.as.Try.impl.Branch.call
// CHECK:STDOUT:   %int_1.loc104: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc104_30.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc104_30.3: <bound method> = bound_method %int_1.loc104, %impl.elem0.loc104_30.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f]
// CHECK:STDOUT:   %specific_fn.loc104_30.2: <specific function> = specific_function %impl.elem0.loc104_30.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc104_30.4: <bound method> = bound_method %int_1.loc104, %specific_fn.loc104_30.2 [concrete = constants.%bound_method.86b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc104_30: init %u1 = call %bound_method.loc104_30.4(%int_1.loc104) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc104_30.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc104_30 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc104_30.4: %u1 = converted %int_1.loc104, %.loc104_30.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc104_30.5: ref %u1 = class_element_access %.loc104_30.2, element0
// CHECK:STDOUT:   %impl.elem0.loc104_30.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc104_30.5: <bound method> = bound_method %.loc104_30.4, %impl.elem0.loc104_30.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.aad]
// CHECK:STDOUT:   %specific_fn.loc104_30.3: <specific function> = specific_function %impl.elem0.loc104_30.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc104_30.6: <bound method> = bound_method %.loc104_30.4, %specific_fn.loc104_30.3 [concrete = constants.%bound_method.6e8]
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
// CHECK:STDOUT:   %Try.facet: %Try.type = facet_value constants.%MyResult.0b0, (constants.%Try.impl_witness.80a) [concrete = constants.%Try.facet.534]
// CHECK:STDOUT:   %.loc104_30.12: %Try.type = converted constants.%MyResult.0b0, %Try.facet [concrete = constants.%Try.facet.534]
// CHECK:STDOUT:   %impl.elem3: %.864 = impl_witness_access constants.%Try.impl_witness.80a, element3 [concrete = constants.%MyResult.as.Try.impl.FromBreak.9be]
// CHECK:STDOUT:   %specific_fn.loc104_30.4: <specific function> = specific_function %impl.elem3, @MyResult.as.Try.impl.FromBreak(constants.%i32, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   %.loc103_56.1: ref %MyResult.0b0 = splice_block %return.param {}
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.call: init %MyResult.0b0 to %.loc103_56.1 = call %specific_fn.loc104_30.4(%.loc104_30.11)
// CHECK:STDOUT:   return %MyResult.as.Try.impl.FromBreak.call to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc104_30.2:
// CHECK:STDOUT:   %.loc104_30.13: ref %.fbf = class_element_access %.loc104_30.2, element1
// CHECK:STDOUT:   %.loc104_30.14: ref %tuple.type.294 = class_element_access %.loc104_30.13, element0
// CHECK:STDOUT:   %tuple.elem0.loc104_30.2: ref %i32 = tuple_access %.loc104_30.14, element0
// CHECK:STDOUT:   %.loc104_30.15: %i32 = acquire_value %tuple.elem0.loc104_30.2
// CHECK:STDOUT:   %int_0.loc104: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem2.loc104_32: %.67e = impl_witness_access constants.%OrderedWith.impl_witness.42d, element2 [concrete = constants.%Int.as.OrderedWith.impl.Greater.6a3833.2]
// CHECK:STDOUT:   %bound_method.loc104_32.1: <bound method> = bound_method %.loc104_30.15, %impl.elem2.loc104_32
// CHECK:STDOUT:   %specific_fn.loc104_32: <specific function> = specific_function %impl.elem2.loc104_32, @Int.as.OrderedWith.impl.Greater.2(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.OrderedWith.impl.Greater.specific_fn.2462f0.1]
// CHECK:STDOUT:   %bound_method.loc104_32.2: <bound method> = bound_method %.loc104_30.15, %specific_fn.loc104_32
// CHECK:STDOUT:   %.loc104_32: %Int.as.OrderedWith.impl.Greater.type.812bb6.1 = specific_constant imports.%Core.Greater.598, @Int.as.OrderedWith.impl.e36(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.OrderedWith.impl.Greater.6a3833.1]
// CHECK:STDOUT:   %Greater.ref: %Int.as.OrderedWith.impl.Greater.type.812bb6.1 = name_ref Greater, %.loc104_32 [concrete = constants.%Int.as.OrderedWith.impl.Greater.6a3833.1]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.bound: <bound method> = bound_method %.loc104_30.15, %Greater.ref
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.specific_fn: <specific function> = specific_function %Greater.ref, @Int.as.OrderedWith.impl.Greater.3(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.OrderedWith.impl.Greater.specific_fn.2462f0.2]
// CHECK:STDOUT:   %bound_method.loc104_32.3: <bound method> = bound_method %.loc104_30.15, %Int.as.OrderedWith.impl.Greater.specific_fn
// CHECK:STDOUT:   %impl.elem0.loc104_34: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc104_34.1: <bound method> = bound_method %int_0.loc104, %impl.elem0.loc104_34 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f]
// CHECK:STDOUT:   %specific_fn.loc104_34: <specific function> = specific_function %impl.elem0.loc104_34, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc104_34.2: <bound method> = bound_method %int_0.loc104, %specific_fn.loc104_34 [concrete = constants.%bound_method.98b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc104_34: init %i32 = call %bound_method.loc104_34.2(%int_0.loc104) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc104_34.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc104_34 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc104_34.2: %i32 = converted %int_0.loc104, %.loc104_34.1 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.call: init bool = call %bound_method.loc104_32.3(%.loc104_30.15, %.loc104_34.2)
// CHECK:STDOUT:   %.loc104_19.1: bool = value_of_initializer %Int.as.OrderedWith.impl.Greater.call
// CHECK:STDOUT:   %.loc104_19.2: bool = converted %Int.as.OrderedWith.impl.Greater.call, %.loc104_19.1
// CHECK:STDOUT:   br !and.result(%.loc104_19.2)
// CHECK:STDOUT:
// CHECK:STDOUT: !and.result:
// CHECK:STDOUT:   %.loc104_19.3: bool = block_arg !and.result
// CHECK:STDOUT:   %impl.elem0.loc104_19: %.690 = impl_witness_access constants.%Copy.impl_witness.d17, element0 [concrete = constants.%bool.as.Copy.impl.Op]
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
// CHECK:STDOUT:   %.loc105_28: %MyResult.Success.type.a4f = specific_constant generated.%MyResult.Success.decl, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Success.8c5]
// CHECK:STDOUT:   %Success.ref: %MyResult.Success.type.a4f = name_ref Success, %.loc105_28 [concrete = constants.%MyResult.Success.8c5]
// CHECK:STDOUT:   %v.ref: ref bool = name_ref v, %v
// CHECK:STDOUT:   %.loc105_40: bool = acquire_value %v.ref
// CHECK:STDOUT:   if %.loc105_40 br !if.expr.then else br !if.expr.else
// CHECK:STDOUT:
// CHECK:STDOUT: !if.expr.then:
// CHECK:STDOUT:   %int_1.loc105: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc105_42: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc105_42.1: <bound method> = bound_method %int_1.loc105, %impl.elem0.loc105_42 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21]
// CHECK:STDOUT:   %specific_fn.loc105_42: <specific function> = specific_function %impl.elem0.loc105_42, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc105_42.2: <bound method> = bound_method %int_1.loc105, %specific_fn.loc105_42 [concrete = constants.%bound_method.121]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc105_42: init %i32 = call %bound_method.loc105_42.2(%int_1.loc105) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc105_42.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc105_42 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc105_42.2: %i32 = converted %int_1.loc105, %.loc105_42.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   br !if.expr.result(%.loc105_42.2)
// CHECK:STDOUT:
// CHECK:STDOUT: !if.expr.else:
// CHECK:STDOUT:   %int_0.loc105: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc105_49: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc105_49.1: <bound method> = bound_method %int_0.loc105, %impl.elem0.loc105_49 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f]
// CHECK:STDOUT:   %specific_fn.loc105_49: <specific function> = specific_function %impl.elem0.loc105_49, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc105_49.2: <bound method> = bound_method %int_0.loc105, %specific_fn.loc105_49 [concrete = constants.%bound_method.98b]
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
// CHECK:STDOUT:   return %MyResult.Success.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc104(%self.param: ref bool) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- two_specifics.carbon = $two_specifics
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %E: type = symbolic_binding E, 1 [symbolic]
// CHECK:STDOUT:   %MyResult.type: type = parameterized_class_name_type @MyResult [concrete]
// CHECK:STDOUT:   %MyResult.generic: %MyResult.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %MyResult.Success.type.750: type = fn_type @MyResult.Success, @MyResult(%T.d9f, %E) [symbolic]
// CHECK:STDOUT:   %MyResult.Success.38d: %MyResult.Success.type.750 = struct_value () [symbolic]
// CHECK:STDOUT:   %u1.builtin: type = int_type unsigned, %int_1.5b8 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.aa2: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %To.586: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%To.586) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67 = struct_value () [symbolic]
// CHECK:STDOUT:   %From.586: Core.IntLiteral = symbolic_binding From, 0 [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.bab: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.7d7, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.aa2 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.bab) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.d2c: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.771: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.d2c, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.b55: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.b55 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5 [concrete]
// CHECK:STDOUT:   %bound_method.86b: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %Try.type: type = facet_type <@Try> [concrete]
// CHECK:STDOUT:   %EqWith.type.ddb: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.002: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.b90(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.65a: %UInt.as.EqWith.impl.Equal.type.002 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.356: <witness> = impl_witness imports.%EqWith.impl_witness_table.fe4, @UInt.as.EqWith.impl.b90(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.a57: %EqWith.type.ddb = facet_value %u1, (%EqWith.impl_witness.356) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.ed9: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.a57) [concrete]
// CHECK:STDOUT:   %.b6b: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.ed9, %EqWith.facet.a57 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.9d7: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.b90(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.310: %UInt.as.EqWith.impl.Equal.type.9d7 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.c9f: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.310, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.aad: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.310 [concrete]
// CHECK:STDOUT:   %bound_method.6e8: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.c9f [concrete]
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
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %pattern_type.c0e: type = pattern_type %i64 [concrete]
// CHECK:STDOUT:   %i64.builtin: type = int_type signed, %int_64 [concrete]
// CHECK:STDOUT:   %tuple.type.27c: type = tuple_type (%i64) [concrete]
// CHECK:STDOUT:   %MyResult.Success.type.6d4: type = fn_type @MyResult.Success, @MyResult(%i64, %i32) [concrete]
// CHECK:STDOUT:   %MyResult.Success.e4a: %MyResult.Success.type.6d4 = struct_value () [concrete]
// CHECK:STDOUT:   %x.patt.b20: %pattern_type.d94 = ref_binding_pattern x [concrete]
// CHECK:STDOUT:   %x.var_patt: %pattern_type.d94 = var_pattern %x.patt.b20 [concrete]
// CHECK:STDOUT:   %Try.impl_witness.c5a: <witness> = impl_witness @MyResult.as.Try.impl.%Try.impl_witness_table, @MyResult.as.Try.impl(%i64, %i32) [concrete]
// CHECK:STDOUT:   %Try.impl_witness.80a: <witness> = impl_witness @MyResult.as.Try.impl.%Try.impl_witness_table, @MyResult.as.Try.impl(%i32, %i32) [concrete]
// CHECK:STDOUT:   %Try.facet.534: %Try.type = facet_value %MyResult.0b0, (%Try.impl_witness.80a) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.159: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet.534) [concrete]
// CHECK:STDOUT:   %.573: type = fn_type_with_self_type %Try.WithSelf.Branch.type.159, %Try.facet.534 [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.type.b93: type = fn_type @MyResult.as.Try.impl.Branch, @MyResult.as.Try.impl(%i32, %i32) [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.09a: %MyResult.as.Try.impl.Branch.type.b93 = struct_value () [concrete]
// CHECK:STDOUT:   %ControlFlow.dfc: type = class_type @ControlFlow, @ControlFlow(%i32, %i32) [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.specific_fn.ab1: <specific function> = specific_function %MyResult.as.Try.impl.Branch.09a, @MyResult.as.Try.impl.Branch(%i32, %i32) [concrete]
// CHECK:STDOUT:   %.fbf: type = custom_layout_type {size=4, align=4, .Continue@0: %tuple.type.294, .Break@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.e33: type = struct_type {.discriminant: %u1, .payload: %.fbf} [concrete]
// CHECK:STDOUT:   %Try.facet.bef: %Try.type = facet_value %MyResult.98d, (%Try.impl_witness.c5a) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.f3b: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet.bef) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type.810: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Try.facet.bef) [concrete]
// CHECK:STDOUT:   %.650: type = fn_type_with_self_type %Try.WithSelf.FromBreak.type.810, %Try.facet.bef [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.type.013: type = fn_type @MyResult.as.Try.impl.Branch, @MyResult.as.Try.impl(%i64, %i32) [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.8f6: %MyResult.as.Try.impl.Branch.type.013 = struct_value () [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.type.cf5: type = fn_type @MyResult.as.Try.impl.FromBreak, @MyResult.as.Try.impl(%i64, %i32) [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.454: %MyResult.as.Try.impl.FromBreak.type.cf5 = struct_value () [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.specific_fn: <specific function> = specific_function %MyResult.as.Try.impl.FromBreak.454, @MyResult.as.Try.impl.FromBreak(%i64, %i32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.b73: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.40d: %Int.as.Copy.impl.Op.type.b73 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.2b9: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.35a: %Copy.type = facet_value %i32, (%Copy.impl_witness.2b9) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.0a9: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.35a) [concrete]
// CHECK:STDOUT:   %.14c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.0a9, %Copy.facet.35a [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.54f: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.429: %Int.as.Copy.impl.Op.type.54f = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn.e71: <specific function> = specific_function %Int.as.Copy.impl.Op.429, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %y.patt: %pattern_type.c0e = ref_binding_pattern y [concrete]
// CHECK:STDOUT:   %y.var_patt: %pattern_type.c0e = var_pattern %y.patt [concrete]
// CHECK:STDOUT:   %.724: type = fn_type_with_self_type %Try.WithSelf.Branch.type.f3b, %Try.facet.bef [concrete]
// CHECK:STDOUT:   %ControlFlow.4c2: type = class_type @ControlFlow, @ControlFlow(%i64, %i32) [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.specific_fn.3d3: <specific function> = specific_function %MyResult.as.Try.impl.Branch.8f6, @MyResult.as.Try.impl.Branch(%i64, %i32) [concrete]
// CHECK:STDOUT:   %.54e: type = custom_layout_type {size=8, align=8, .Continue@0: %tuple.type.27c, .Break@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.1d8: type = struct_type {.discriminant: %u1, .payload: %.54e} [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.705: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Copy.facet.46e: %Copy.type = facet_value %i64, (%Copy.impl_witness.705) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.751: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.46e) [concrete]
// CHECK:STDOUT:   %.85d: type = fn_type_with_self_type %Copy.WithSelf.Op.type.751, %Copy.facet.46e [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.49e: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.7f0: %Int.as.Copy.impl.Op.type.49e = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn.a7e: <specific function> = specific_function %Int.as.Copy.impl.Op.7f0, @Int.as.Copy.impl.Op(%int_64) [concrete]
// CHECK:STDOUT:   %As.type.19e: type = facet_type <@As, @As(%i64)> [concrete]
// CHECK:STDOUT:   %To.5b4: Core.IntLiteral = symbolic_binding To, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.As.impl.Convert.type.539: type = fn_type @Int.as.As.impl.Convert.2, @Int.as.As.impl.6b7(%From.586, %To.5b4) [symbolic]
// CHECK:STDOUT:   %Int.as.As.impl.Convert.a45: %Int.as.As.impl.Convert.type.539 = struct_value () [symbolic]
// CHECK:STDOUT:   %As.impl_witness.6b6: <witness> = impl_witness imports.%As.impl_witness_table.5b5, @Int.as.As.impl.6b7(%int_32, %int_64) [concrete]
// CHECK:STDOUT:   %As.facet: %As.type.19e = facet_value %i32, (%As.impl_witness.6b6) [concrete]
// CHECK:STDOUT:   %As.WithSelf.Convert.type.6a0: type = fn_type @As.WithSelf.Convert, @As.WithSelf(%i64, %As.facet) [concrete]
// CHECK:STDOUT:   %.123: type = fn_type_with_self_type %As.WithSelf.Convert.type.6a0, %As.facet [concrete]
// CHECK:STDOUT:   %Int.as.As.impl.Convert.type.b9b: type = fn_type @Int.as.As.impl.Convert.2, @Int.as.As.impl.6b7(%int_32, %int_64) [concrete]
// CHECK:STDOUT:   %Int.as.As.impl.Convert.6bd: %Int.as.As.impl.Convert.type.b9b = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.As.impl.Convert.specific_fn: <specific function> = specific_function %Int.as.As.impl.Convert.6bd, @Int.as.As.impl.Convert.2(%int_32, %int_64) [concrete]
// CHECK:STDOUT:   %AddWith.type.bdf: type = facet_type <@AddWith, @AddWith(%i64)> [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.bd5: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.05a(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.339: %Int.as.AddWith.impl.Op.type.bd5 = struct_value () [symbolic]
// CHECK:STDOUT:   %AddWith.impl_witness.835: <witness> = impl_witness imports.%AddWith.impl_witness_table.f9e, @Int.as.AddWith.impl.05a(%int_64) [concrete]
// CHECK:STDOUT:   %AddWith.facet.46f: %AddWith.type.bdf = facet_value %i64, (%AddWith.impl_witness.835) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.88d: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%i64, %AddWith.facet.46f) [concrete]
// CHECK:STDOUT:   %.409: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.88d, %AddWith.facet.46f [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.6fb: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.05a(%int_64) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.615: %Int.as.AddWith.impl.Op.type.6fb = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.521: <specific function> = specific_function %Int.as.AddWith.impl.Op.615, @Int.as.AddWith.impl.Op.1(%int_64) [concrete]
// CHECK:STDOUT:   %MyResult.Success.specific_fn: <specific function> = specific_function %MyResult.Success.e4a, @MyResult.Success(%i64, %i32) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.dae: @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.7d7 = impl_witness_table (%Core.import_ref.dae), @Core.IntLiteral.as.ImplicitAs.impl.4c8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.ebc: @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.002) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.65a)]
// CHECK:STDOUT:   %Core.import_ref.ee1 = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.fe4 = impl_witness_table (%Core.import_ref.ebc, %Core.import_ref.ee1), @UInt.as.EqWith.impl.b90 [concrete]
// CHECK:STDOUT:   %Core.import_ref.ffd: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffd), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.bc6: @Int.as.As.impl.6b7.%Int.as.As.impl.Convert.type (%Int.as.As.impl.Convert.type.539) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.As.impl.6b7.%Int.as.As.impl.Convert (constants.%Int.as.As.impl.Convert.a45)]
// CHECK:STDOUT:   %As.impl_witness_table.5b5 = impl_witness_table (%Core.import_ref.bc6), @Int.as.As.impl.6b7 [concrete]
// CHECK:STDOUT:   %Core.import_ref.770450.1 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.622: @Int.as.AddWith.impl.05a.%Int.as.AddWith.impl.Op.type (%Int.as.AddWith.impl.Op.type.bd5) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.05a.%Int.as.AddWith.impl.Op (constants.%Int.as.AddWith.impl.Op.339)]
// CHECK:STDOUT:   %AddWith.impl_witness_table.f9e = impl_witness_table (%Core.import_ref.770450.1, %Core.import_ref.622), @Int.as.AddWith.impl.05a [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generated {
// CHECK:STDOUT:   %MyResult.Success.decl: @MyResult.%MyResult.Success.type (%MyResult.Success.type.750) = fn_decl @MyResult.Success [symbolic = @MyResult.%MyResult.Success (constants.%MyResult.Success.38d)] {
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
// CHECK:STDOUT:   %impl.elem2.loc39: %.573 = impl_witness_access constants.%Try.impl_witness.80a, element2 [concrete = constants.%MyResult.as.Try.impl.Branch.09a]
// CHECK:STDOUT:   %bound_method.loc39_17.1: <bound method> = bound_method %a.ref, %impl.elem2.loc39
// CHECK:STDOUT:   %specific_fn.loc39_17.1: <specific function> = specific_function %impl.elem2.loc39, @MyResult.as.Try.impl.Branch(constants.%i32, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.Branch.specific_fn.ab1]
// CHECK:STDOUT:   %bound_method.loc39_17.2: <bound method> = bound_method %a.ref, %specific_fn.loc39_17.1
// CHECK:STDOUT:   %.loc39_17.1: ref %ControlFlow.dfc = temporary_storage
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.call.loc39: init %ControlFlow.dfc to %.loc39_17.1 = call %bound_method.loc39_17.2(%a.ref)
// CHECK:STDOUT:   %.loc39_17.2: ref %ControlFlow.dfc = temporary %.loc39_17.1, %MyResult.as.Try.impl.Branch.call.loc39
// CHECK:STDOUT:   %int_1.loc39: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc39_17.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc39_17.3: <bound method> = bound_method %int_1.loc39, %impl.elem0.loc39_17.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f]
// CHECK:STDOUT:   %specific_fn.loc39_17.2: <specific function> = specific_function %impl.elem0.loc39_17.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc39_17.4: <bound method> = bound_method %int_1.loc39, %specific_fn.loc39_17.2 [concrete = constants.%bound_method.86b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc39: init %u1 = call %bound_method.loc39_17.4(%int_1.loc39) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc39_17.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc39 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc39_17.4: %u1 = converted %int_1.loc39, %.loc39_17.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc39_17.5: ref %u1 = class_element_access %.loc39_17.2, element0
// CHECK:STDOUT:   %impl.elem0.loc39_17.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc39_17.5: <bound method> = bound_method %.loc39_17.4, %impl.elem0.loc39_17.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.aad]
// CHECK:STDOUT:   %specific_fn.loc39_17.3: <specific function> = specific_function %impl.elem0.loc39_17.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc39_17.6: <bound method> = bound_method %.loc39_17.4, %specific_fn.loc39_17.3 [concrete = constants.%bound_method.6e8]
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
// CHECK:STDOUT:   %Try.facet.loc39: %Try.type = facet_value constants.%MyResult.98d, (constants.%Try.impl_witness.c5a) [concrete = constants.%Try.facet.bef]
// CHECK:STDOUT:   %.loc39_17.12: %Try.type = converted constants.%MyResult.98d, %Try.facet.loc39 [concrete = constants.%Try.facet.bef]
// CHECK:STDOUT:   %impl.elem3.loc39: %.650 = impl_witness_access constants.%Try.impl_witness.c5a, element3 [concrete = constants.%MyResult.as.Try.impl.FromBreak.454]
// CHECK:STDOUT:   %specific_fn.loc39_17.4: <specific function> = specific_function %impl.elem3.loc39, @MyResult.as.Try.impl.FromBreak(constants.%i64, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   %.loc38_75.1: ref %MyResult.98d = splice_block %return.param {}
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.call.loc39: init %MyResult.98d to %.loc38_75.1 = call %specific_fn.loc39_17.4(%.loc39_17.11)
// CHECK:STDOUT:   return %MyResult.as.Try.impl.FromBreak.call.loc39 to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc39_17.2:
// CHECK:STDOUT:   %.loc39_17.13: ref %.fbf = class_element_access %.loc39_17.2, element1
// CHECK:STDOUT:   %.loc39_17.14: ref %tuple.type.294 = class_element_access %.loc39_17.13, element0
// CHECK:STDOUT:   %tuple.elem0.loc39_17.2: ref %i32 = tuple_access %.loc39_17.14, element0
// CHECK:STDOUT:   %.loc39_17.15: %i32 = acquire_value %tuple.elem0.loc39_17.2
// CHECK:STDOUT:   %impl.elem0.loc39_17.3: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:   %bound_method.loc39_17.7: <bound method> = bound_method %.loc39_17.15, %impl.elem0.loc39_17.3
// CHECK:STDOUT:   %specific_fn.loc39_17.5: <specific function> = specific_function %impl.elem0.loc39_17.3, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn.e71]
// CHECK:STDOUT:   %bound_method.loc39_17.8: <bound method> = bound_method %.loc39_17.15, %specific_fn.loc39_17.5
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc39: init %i32 = call %bound_method.loc39_17.8(%.loc39_17.15)
// CHECK:STDOUT:   assign %x.var, %Int.as.Copy.impl.Op.call.loc39
// CHECK:STDOUT:   %i32.loc39: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %x: ref %i32 = wrapper_binding x, %x.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %x.patt: %pattern_type.d94 = ref_binding_pattern x [concrete = constants.%x.patt.b20]
// CHECK:STDOUT:     %x.var_patt: %pattern_type.d94 = var_pattern %x.patt [concrete = constants.%x.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %y.var: ref %i64 = var_storage %y.var_patt
// CHECK:STDOUT:   %b.ref: %MyResult.98d = name_ref b, %b
// CHECK:STDOUT:   %impl.elem2.loc40: %.724 = impl_witness_access constants.%Try.impl_witness.c5a, element2 [concrete = constants.%MyResult.as.Try.impl.Branch.8f6]
// CHECK:STDOUT:   %bound_method.loc40_17.1: <bound method> = bound_method %b.ref, %impl.elem2.loc40
// CHECK:STDOUT:   %specific_fn.loc40_17.1: <specific function> = specific_function %impl.elem2.loc40, @MyResult.as.Try.impl.Branch(constants.%i64, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.Branch.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc40_17.2: <bound method> = bound_method %b.ref, %specific_fn.loc40_17.1
// CHECK:STDOUT:   %.loc40_17.1: ref %ControlFlow.4c2 = temporary_storage
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.call.loc40: init %ControlFlow.4c2 to %.loc40_17.1 = call %bound_method.loc40_17.2(%b.ref)
// CHECK:STDOUT:   %.loc40_17.2: ref %ControlFlow.4c2 = temporary %.loc40_17.1, %MyResult.as.Try.impl.Branch.call.loc40
// CHECK:STDOUT:   %int_1.loc40: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc40_17.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc40_17.3: <bound method> = bound_method %int_1.loc40, %impl.elem0.loc40_17.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f]
// CHECK:STDOUT:   %specific_fn.loc40_17.2: <specific function> = specific_function %impl.elem0.loc40_17.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc40_17.4: <bound method> = bound_method %int_1.loc40, %specific_fn.loc40_17.2 [concrete = constants.%bound_method.86b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc40: init %u1 = call %bound_method.loc40_17.4(%int_1.loc40) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc40_17.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc40 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc40_17.4: %u1 = converted %int_1.loc40, %.loc40_17.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc40_17.5: ref %u1 = class_element_access %.loc40_17.2, element0
// CHECK:STDOUT:   %impl.elem0.loc40_17.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc40_17.5: <bound method> = bound_method %.loc40_17.4, %impl.elem0.loc40_17.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.aad]
// CHECK:STDOUT:   %specific_fn.loc40_17.3: <specific function> = specific_function %impl.elem0.loc40_17.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc40_17.6: <bound method> = bound_method %.loc40_17.4, %specific_fn.loc40_17.3 [concrete = constants.%bound_method.6e8]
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
// CHECK:STDOUT:   %Try.facet.loc40: %Try.type = facet_value constants.%MyResult.98d, (constants.%Try.impl_witness.c5a) [concrete = constants.%Try.facet.bef]
// CHECK:STDOUT:   %.loc40_17.12: %Try.type = converted constants.%MyResult.98d, %Try.facet.loc40 [concrete = constants.%Try.facet.bef]
// CHECK:STDOUT:   %impl.elem3.loc40: %.650 = impl_witness_access constants.%Try.impl_witness.c5a, element3 [concrete = constants.%MyResult.as.Try.impl.FromBreak.454]
// CHECK:STDOUT:   %specific_fn.loc40_17.4: <specific function> = specific_function %impl.elem3.loc40, @MyResult.as.Try.impl.FromBreak(constants.%i64, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   %.loc38_75.2: ref %MyResult.98d = splice_block %return.param {}
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.call.loc40: init %MyResult.98d to %.loc38_75.2 = call %specific_fn.loc40_17.4(%.loc40_17.11)
// CHECK:STDOUT:   return %MyResult.as.Try.impl.FromBreak.call.loc40 to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc40_17.2:
// CHECK:STDOUT:   %.loc40_17.13: ref %.54e = class_element_access %.loc40_17.2, element1
// CHECK:STDOUT:   %.loc40_17.14: ref %tuple.type.27c = class_element_access %.loc40_17.13, element0
// CHECK:STDOUT:   %tuple.elem0.loc40_17.2: ref %i64 = tuple_access %.loc40_17.14, element0
// CHECK:STDOUT:   %.loc40_17.15: %i64 = acquire_value %tuple.elem0.loc40_17.2
// CHECK:STDOUT:   %impl.elem0.loc40_17.3: %.85d = impl_witness_access constants.%Copy.impl_witness.705, element0 [concrete = constants.%Int.as.Copy.impl.Op.7f0]
// CHECK:STDOUT:   %bound_method.loc40_17.7: <bound method> = bound_method %.loc40_17.15, %impl.elem0.loc40_17.3
// CHECK:STDOUT:   %specific_fn.loc40_17.5: <specific function> = specific_function %impl.elem0.loc40_17.3, @Int.as.Copy.impl.Op(constants.%int_64) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn.a7e]
// CHECK:STDOUT:   %bound_method.loc40_17.8: <bound method> = bound_method %.loc40_17.15, %specific_fn.loc40_17.5
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc40: init %i64 = call %bound_method.loc40_17.8(%.loc40_17.15)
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
// CHECK:STDOUT:   %.loc41_28: %MyResult.Success.type.6d4 = specific_constant generated.%MyResult.Success.decl, @MyResult(constants.%i64, constants.%i32) [concrete = constants.%MyResult.Success.e4a]
// CHECK:STDOUT:   %Success.ref: %MyResult.Success.type.6d4 = name_ref Success, %.loc41_28 [concrete = constants.%MyResult.Success.e4a]
// CHECK:STDOUT:   %y.ref: ref %i64 = name_ref y, %y
// CHECK:STDOUT:   %x.ref: ref %i32 = name_ref x, %x
// CHECK:STDOUT:   %i64.loc41_47: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:   %impl.elem0.loc41: %.123 = impl_witness_access constants.%As.impl_witness.6b6, element0 [concrete = constants.%Int.as.As.impl.Convert.6bd]
// CHECK:STDOUT:   %bound_method.loc41_44.1: <bound method> = bound_method %x.ref, %impl.elem0.loc41
// CHECK:STDOUT:   %specific_fn.loc41_44: <specific function> = specific_function %impl.elem0.loc41, @Int.as.As.impl.Convert.2(constants.%int_32, constants.%int_64) [concrete = constants.%Int.as.As.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc41_44.2: <bound method> = bound_method %x.ref, %specific_fn.loc41_44
// CHECK:STDOUT:   %.loc41_42: %i32 = acquire_value %x.ref
// CHECK:STDOUT:   %Int.as.As.impl.Convert.call: init %i64 = call %bound_method.loc41_44.2(%.loc41_42)
// CHECK:STDOUT:   %.loc41_44.1: %i64 = value_of_initializer %Int.as.As.impl.Convert.call
// CHECK:STDOUT:   %.loc41_44.2: %i64 = converted %x.ref, %.loc41_44.1
// CHECK:STDOUT:   %impl.elem1: %.409 = impl_witness_access constants.%AddWith.impl_witness.835, element1 [concrete = constants.%Int.as.AddWith.impl.Op.615]
// CHECK:STDOUT:   %bound_method.loc41_39.1: <bound method> = bound_method %y.ref, %impl.elem1
// CHECK:STDOUT:   %specific_fn.loc41_39: <specific function> = specific_function %impl.elem1, @Int.as.AddWith.impl.Op.1(constants.%int_64) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.521]
// CHECK:STDOUT:   %bound_method.loc41_39.2: <bound method> = bound_method %y.ref, %specific_fn.loc41_39
// CHECK:STDOUT:   %.loc41_37: %i64 = acquire_value %y.ref
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call: init %i64 = call %bound_method.loc41_39.2(%.loc41_37, %.loc41_44.2)
// CHECK:STDOUT:   %MyResult.Success.specific_fn: <specific function> = specific_function %Success.ref, @MyResult.Success(constants.%i64, constants.%i32) [concrete = constants.%MyResult.Success.specific_fn]
// CHECK:STDOUT:   %.loc38_75.3: ref %MyResult.98d = splice_block %return.param {}
// CHECK:STDOUT:   %.loc41_39.1: %i64 = value_of_initializer %Int.as.AddWith.impl.Op.call
// CHECK:STDOUT:   %.loc41_39.2: %i64 = converted %Int.as.AddWith.impl.Op.call, %.loc41_39.1
// CHECK:STDOUT:   %MyResult.Success.call: init %MyResult.98d to %.loc38_75.3 = call %MyResult.Success.specific_fn(%.loc41_39.2)
// CHECK:STDOUT:   return %MyResult.Success.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc39_17.1(%self.param: ref %u1.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc39_17.2(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc39_17.3(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc39_17.4(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc39_17.5(%self.param: ref %tuple.type.294) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc39_17.6(%self.param: ref %.fbf) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc39_17.7(%self.param: ref %struct_type.discriminant.payload.e33) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc39_17.8(%self.param: ref %ControlFlow.dfc) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc40_17.1(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc40_17.2(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc40_17.3(%self.param: ref %tuple.type.27c) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc40_17.4(%self.param: ref %.54e) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc40_17.5(%self.param: ref %struct_type.discriminant.payload.1d8) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc40_17.6(%self.param: ref %ControlFlow.4c2) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- repeat.carbon = $repeat
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Inner: type = class_type @Inner [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %Outer: type = class_type @Outer [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.fab: <witness> = impl_witness @Outer.as.Copy.impl.%Copy.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.d6c: type = pattern_type %Outer [concrete]
// CHECK:STDOUT:   %.50e: Core.Form = init_form %Outer [concrete]
// CHECK:STDOUT:   %return.param_patt.756: %pattern_type.d6c = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.991: %pattern_type.d6c = return_slot_pattern %return.param_patt.756, %Outer [concrete]
// CHECK:STDOUT:   %Outer.as.Copy.impl.Op.type: type = fn_type @Outer.as.Copy.impl.Op [concrete]
// CHECK:STDOUT:   %Outer.as.Copy.impl.Op: %Outer.as.Copy.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %Copy.facet.ab9: %Copy.type = facet_value %Outer, (%Copy.impl_witness.fab) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.e97: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.ab9) [concrete]
// CHECK:STDOUT:   %Try.type: type = facet_type <@Try> [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %u1.builtin: type = int_type unsigned, %int_1.5b8 [concrete]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %Try.impl_witness.d6b: <witness> = impl_witness @Inner.as.Try.impl.%Try.impl_witness_table [concrete]
// CHECK:STDOUT:   %ControlFlow.dfc: type = class_type @ControlFlow, @ControlFlow(%i32, %i32) [concrete]
// CHECK:STDOUT:   %Inner.as.Try.impl.Branch.type: type = fn_type @Inner.as.Try.impl.Branch [concrete]
// CHECK:STDOUT:   %Inner.as.Try.impl.Branch: %Inner.as.Try.impl.Branch.type = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %Try.facet.85f: %Try.type = facet_value %Inner, (%Try.impl_witness.d6b) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.895: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet.85f) [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %.fbf: type = custom_layout_type {size=4, align=4, .Continue@0: %tuple.type.294, .Break@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.e33: type = struct_type {.discriminant: %u1, .payload: %.fbf} [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %To.586: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Try.impl_witness.52d: <witness> = impl_witness @Outer.as.Try.impl.%Try.impl_witness_table [concrete]
// CHECK:STDOUT:   %ControlFlow.9df: type = class_type @ControlFlow, @ControlFlow(%Inner, %i32) [concrete]
// CHECK:STDOUT:   %Outer.as.Try.impl.Branch.type: type = fn_type @Outer.as.Try.impl.Branch [concrete]
// CHECK:STDOUT:   %Outer.as.Try.impl.Branch: %Outer.as.Try.impl.Branch.type = struct_value () [concrete]
// CHECK:STDOUT:   %Outer.as.Try.impl.FromBreak.type: type = fn_type @Outer.as.Try.impl.FromBreak [concrete]
// CHECK:STDOUT:   %Outer.as.Try.impl.FromBreak: %Outer.as.Try.impl.FromBreak.type = struct_value () [concrete]
// CHECK:STDOUT:   %Try.facet.54d: %Try.type = facet_value %Outer, (%Try.impl_witness.52d) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.ff1: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet.54d) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type.9c4: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Try.facet.54d) [concrete]
// CHECK:STDOUT:   %tuple.type.c08: type = tuple_type (%Inner) [concrete]
// CHECK:STDOUT:   %.17c: type = custom_layout_type {size=4, align=4, .Continue@0: %tuple.type.c08, .Break@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.81f: type = struct_type {.discriminant: %u1, .payload: %.17c} [concrete]
// CHECK:STDOUT:   %.689: type = fn_type_with_self_type %Copy.WithSelf.Op.type.e97, %Copy.facet.ab9 [concrete]
// CHECK:STDOUT:   %x.param_patt: %pattern_type.d6c = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.3db: %pattern_type.d6c = wrapper_binding_pattern x, %x.param_patt [concrete]
// CHECK:STDOUT:   %Twice.type: type = fn_type @Twice [concrete]
// CHECK:STDOUT:   %Twice: %Twice.type = struct_value () [concrete]
// CHECK:STDOUT:   %v.patt: %pattern_type.d94 = ref_binding_pattern v [concrete]
// CHECK:STDOUT:   %v.var_patt: %pattern_type.d94 = var_pattern %v.patt [concrete]
// CHECK:STDOUT:   %.0a1: type = fn_type_with_self_type %Try.WithSelf.Branch.type.ff1, %Try.facet.54d [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.aa2: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%To.586) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.bab: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.7d7, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.f70: %ImplicitAs.type.aa2 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.bab) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.d2c: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.f70) [concrete]
// CHECK:STDOUT:   %.771: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.d2c, %ImplicitAs.facet.f70 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.b55: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.b55 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.86b: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264 [concrete]
// CHECK:STDOUT:   %EqWith.type.ddb: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.002: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.b90(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.65a: %UInt.as.EqWith.impl.Equal.type.002 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.356: <witness> = impl_witness imports.%EqWith.impl_witness_table.fe4, @UInt.as.EqWith.impl.b90(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.a57: %EqWith.type.ddb = facet_value %u1, (%EqWith.impl_witness.356) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.ed9: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.a57) [concrete]
// CHECK:STDOUT:   %.b6b: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.ed9, %EqWith.facet.a57 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.9d7: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.b90(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.310: %UInt.as.EqWith.impl.Equal.type.9d7 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.310 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.c9f: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.310, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.6e8: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.c9f [concrete]
// CHECK:STDOUT:   %.182: type = fn_type_with_self_type %Try.WithSelf.FromBreak.type.9c4, %Try.facet.54d [concrete]
// CHECK:STDOUT:   %.83d: type = fn_type_with_self_type %Try.WithSelf.Branch.type.895, %Try.facet.85f [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.b73: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.40d: %Int.as.Copy.impl.Op.type.b73 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.2b9: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.35a: %Copy.type = facet_value %i32, (%Copy.impl_witness.2b9) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.0a9: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.35a) [concrete]
// CHECK:STDOUT:   %.14c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.0a9, %Copy.facet.35a [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.54f: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.429: %Int.as.Copy.impl.Op.type.54f = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.429, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.dae: @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.7d7 = impl_witness_table (%Core.import_ref.dae), @Core.IntLiteral.as.ImplicitAs.impl.4c8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.ebc: @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.002) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.65a)]
// CHECK:STDOUT:   %Core.import_ref.ee1 = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.fe4 = impl_witness_table (%Core.import_ref.ebc, %Core.import_ref.ee1), @UInt.as.EqWith.impl.b90 [concrete]
// CHECK:STDOUT:   %Core.import_ref.ffdb: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffdb), @Int.as.Copy.impl [concrete]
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
// CHECK:STDOUT:   %impl.elem2.loc47_17: %.0a1 = impl_witness_access constants.%Try.impl_witness.52d, element2 [concrete = constants.%Outer.as.Try.impl.Branch]
// CHECK:STDOUT:   %bound_method.loc47_17.1: <bound method> = bound_method %x.ref, %impl.elem2.loc47_17
// CHECK:STDOUT:   %.loc47_17.1: ref %ControlFlow.9df = temporary_storage
// CHECK:STDOUT:   %Outer.as.Try.impl.Branch.call: init %ControlFlow.9df to %.loc47_17.1 = call %bound_method.loc47_17.1(%x.ref)
// CHECK:STDOUT:   %.loc47_17.2: ref %ControlFlow.9df = temporary %.loc47_17.1, %Outer.as.Try.impl.Branch.call
// CHECK:STDOUT:   %int_1.loc47_17: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc47_17.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc47_17.2: <bound method> = bound_method %int_1.loc47_17, %impl.elem0.loc47_17.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f]
// CHECK:STDOUT:   %specific_fn.loc47_17.1: <specific function> = specific_function %impl.elem0.loc47_17.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc47_17.3: <bound method> = bound_method %int_1.loc47_17, %specific_fn.loc47_17.1 [concrete = constants.%bound_method.86b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc47_17: init %u1 = call %bound_method.loc47_17.3(%int_1.loc47_17) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc47_17.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc47_17 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc47_17.4: %u1 = converted %int_1.loc47_17, %.loc47_17.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc47_17.5: ref %u1 = class_element_access %.loc47_17.2, element0
// CHECK:STDOUT:   %impl.elem0.loc47_17.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc47_17.4: <bound method> = bound_method %.loc47_17.4, %impl.elem0.loc47_17.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc47_17.2: <specific function> = specific_function %impl.elem0.loc47_17.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc47_17.5: <bound method> = bound_method %.loc47_17.4, %specific_fn.loc47_17.2 [concrete = constants.%bound_method.6e8]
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
// CHECK:STDOUT:   %Try.facet.loc47_17: %Try.type = facet_value constants.%Outer, (constants.%Try.impl_witness.52d) [concrete = constants.%Try.facet.54d]
// CHECK:STDOUT:   %.loc47_17.12: %Try.type = converted constants.%Outer, %Try.facet.loc47_17 [concrete = constants.%Try.facet.54d]
// CHECK:STDOUT:   %impl.elem3.loc47_17: %.182 = impl_witness_access constants.%Try.impl_witness.52d, element3 [concrete = constants.%Outer.as.Try.impl.FromBreak]
// CHECK:STDOUT:   %Outer.as.Try.impl.FromBreak.call.loc47_17: init %Outer = call %impl.elem3.loc47_17(%.loc47_17.11)
// CHECK:STDOUT:   return %Outer.as.Try.impl.FromBreak.call.loc47_17
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc47_17.2:
// CHECK:STDOUT:   %.loc47_17.13: ref %.17c = class_element_access %.loc47_17.2, element1
// CHECK:STDOUT:   %.loc47_17.14: ref %tuple.type.c08 = class_element_access %.loc47_17.13, element0
// CHECK:STDOUT:   %tuple.elem0.loc47_17.2: ref %Inner = tuple_access %.loc47_17.14, element0
// CHECK:STDOUT:   %.loc47_17.15: %Inner = acquire_value %tuple.elem0.loc47_17.2
// CHECK:STDOUT:   %impl.elem2.loc47_18: %.83d = impl_witness_access constants.%Try.impl_witness.d6b, element2 [concrete = constants.%Inner.as.Try.impl.Branch]
// CHECK:STDOUT:   %bound_method.loc47_18.1: <bound method> = bound_method %.loc47_17.15, %impl.elem2.loc47_18
// CHECK:STDOUT:   %.loc47_18.1: ref %ControlFlow.dfc = temporary_storage
// CHECK:STDOUT:   %Inner.as.Try.impl.Branch.call: init %ControlFlow.dfc to %.loc47_18.1 = call %bound_method.loc47_18.1(%.loc47_17.15)
// CHECK:STDOUT:   %.loc47_18.2: ref %ControlFlow.dfc = temporary %.loc47_18.1, %Inner.as.Try.impl.Branch.call
// CHECK:STDOUT:   %int_1.loc47_18: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc47_18.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc47_18.2: <bound method> = bound_method %int_1.loc47_18, %impl.elem0.loc47_18.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f]
// CHECK:STDOUT:   %specific_fn.loc47_18.1: <specific function> = specific_function %impl.elem0.loc47_18.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc47_18.3: <bound method> = bound_method %int_1.loc47_18, %specific_fn.loc47_18.1 [concrete = constants.%bound_method.86b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc47_18: init %u1 = call %bound_method.loc47_18.3(%int_1.loc47_18) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc47_18.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc47_18 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc47_18.4: %u1 = converted %int_1.loc47_18, %.loc47_18.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc47_18.5: ref %u1 = class_element_access %.loc47_18.2, element0
// CHECK:STDOUT:   %impl.elem0.loc47_18.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc47_18.4: <bound method> = bound_method %.loc47_18.4, %impl.elem0.loc47_18.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc47_18.2: <specific function> = specific_function %impl.elem0.loc47_18.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc47_18.5: <bound method> = bound_method %.loc47_18.4, %specific_fn.loc47_18.2 [concrete = constants.%bound_method.6e8]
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
// CHECK:STDOUT:   %Try.facet.loc47_18: %Try.type = facet_value constants.%Outer, (constants.%Try.impl_witness.52d) [concrete = constants.%Try.facet.54d]
// CHECK:STDOUT:   %.loc47_18.12: %Try.type = converted constants.%Outer, %Try.facet.loc47_18 [concrete = constants.%Try.facet.54d]
// CHECK:STDOUT:   %impl.elem3.loc47_18: %.182 = impl_witness_access constants.%Try.impl_witness.52d, element3 [concrete = constants.%Outer.as.Try.impl.FromBreak]
// CHECK:STDOUT:   %Outer.as.Try.impl.FromBreak.call.loc47_18: init %Outer = call %impl.elem3.loc47_18(%.loc47_18.11)
// CHECK:STDOUT:   return %Outer.as.Try.impl.FromBreak.call.loc47_18
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc47_18.2:
// CHECK:STDOUT:   %.loc47_18.13: ref %.fbf = class_element_access %.loc47_18.2, element1
// CHECK:STDOUT:   %.loc47_18.14: ref %tuple.type.294 = class_element_access %.loc47_18.13, element0
// CHECK:STDOUT:   %tuple.elem0.loc47_18.2: ref %i32 = tuple_access %.loc47_18.14, element0
// CHECK:STDOUT:   %.loc47_18.15: %i32 = acquire_value %tuple.elem0.loc47_18.2
// CHECK:STDOUT:   %impl.elem0.loc47_18.3: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:   %bound_method.loc47_18.6: <bound method> = bound_method %.loc47_18.15, %impl.elem0.loc47_18.3
// CHECK:STDOUT:   %specific_fn.loc47_18.3: <specific function> = specific_function %impl.elem0.loc47_18.3, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc47_18.7: <bound method> = bound_method %.loc47_18.15, %specific_fn.loc47_18.3
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc47_18.7(%.loc47_18.15)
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
// CHECK:STDOUT:   %impl.elem0.loc48: %.689 = impl_witness_access constants.%Copy.impl_witness.fab, element0 [concrete = constants.%Outer.as.Copy.impl.Op]
// CHECK:STDOUT:   %bound_method.loc48: <bound method> = bound_method %.loc48_12.3, %impl.elem0.loc48
// CHECK:STDOUT:   %Outer.as.Copy.impl.Op.call: init %Outer = call %bound_method.loc48(%.loc48_12.3)
// CHECK:STDOUT:   return %Outer.as.Copy.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc47_17.1(%self.param: ref %u1.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc47_17.2(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc47_17.3(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc47_17.4(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc47_17.5(%self.param: ref %Inner) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc47_17.6(%self.param: ref %tuple.type.c08) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc47_17.7(%self.param: ref %tuple.type.294) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc47_17.8(%self.param: ref %.17c) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc47_17.9(%self.param: ref %struct_type.discriminant.payload.81f) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc47_17.10(%self.param: ref %ControlFlow.9df) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc47_18.1(%self.param: ref %.fbf) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc47_18.2(%self.param: ref %struct_type.discriminant.payload.e33) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc47_18.3(%self.param: ref %ControlFlow.dfc) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- generic.carbon = $generic
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen.e58: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.f66: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %E.patt: %pattern_type.e48 = symbolic_binding_pattern E, 1 [symbolic]
// CHECK:STDOUT:   %E: type = symbolic_binding E, 1 [symbolic]
// CHECK:STDOUT:   %MyResult.type: type = parameterized_class_name_type @MyResult [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %MyResult.generic: %MyResult.type = struct_value () [concrete]
// CHECK:STDOUT:   %MyResult.923c34.1: type = class_type @MyResult, @MyResult(%T.d9f, %E) [symbolic]
// CHECK:STDOUT:   %pattern_type.e6836e.1: type = pattern_type %T.d9f [symbolic]
// CHECK:STDOUT:   %pattern_type.984051.1: type = pattern_type %E [symbolic]
// CHECK:STDOUT:   %e.param_patt.08687b.1: %pattern_type.984051.1 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %e.patt.cb6d7d.1: %pattern_type.984051.1 = wrapper_binding_pattern e, %e.param_patt.08687b.1 [symbolic]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %UInt.type: type = parameterized_class_name_type @UInt [concrete]
// CHECK:STDOUT:   %UInt.generic: %UInt.type = struct_value () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %require_complete.4b70cb.1: <witness> = require_complete_type %T.d9f [symbolic]
// CHECK:STDOUT:   %tuple.type.54b232.1: type = tuple_type (%T.d9f) [symbolic]
// CHECK:STDOUT:   %require_complete.162844.1: <witness> = require_complete_type %E [symbolic]
// CHECK:STDOUT:   %.6248b5.1: Core.Form = init_form %MyResult.923c34.1 [symbolic]
// CHECK:STDOUT:   %pattern_type.eb627a.1: type = pattern_type %MyResult.923c34.1 [symbolic]
// CHECK:STDOUT:   %return.param_patt.1dd0eb.1: %pattern_type.eb627a.1 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.0464b7.1: %pattern_type.eb627a.1 = return_slot_pattern %return.param_patt.1dd0eb.1, %MyResult.923c34.1 [symbolic]
// CHECK:STDOUT:   %MyResult.Success.type.7506fa.1: type = fn_type @MyResult.Success, @MyResult(%T.d9f, %E) [symbolic]
// CHECK:STDOUT:   %MyResult.Success.38da5a.1: %MyResult.Success.type.7506fa.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %require_complete.f7e565.1: <witness> = require_complete_type %MyResult.923c34.1 [symbolic]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.aa2: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %To.586: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%To.586) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.bab: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.7d7, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.f70: %ImplicitAs.type.aa2 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.bab) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.d2c: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.f70) [concrete]
// CHECK:STDOUT:   %.771: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.d2c, %ImplicitAs.facet.f70 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.b55: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.b55 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.43a: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.ba0: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264 [concrete]
// CHECK:STDOUT:   %int_0.97a: %u1 = int_value 0 [concrete]
// CHECK:STDOUT:   %MyResult.Failure.type.d647c3.1: type = fn_type @MyResult.Failure, @MyResult(%T.d9f, %E) [symbolic]
// CHECK:STDOUT:   %MyResult.Failure.279b3f.1: %MyResult.Failure.type.d647c3.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5 [concrete]
// CHECK:STDOUT:   %bound_method.86b: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264 [concrete]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %Try.type: type = facet_type <@Try> [concrete]
// CHECK:STDOUT:   %Self.0ea: %Try.type = symbolic_binding Self, 0 [symbolic]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type.819: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Self.0ea) [symbolic]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.9da: %Try.WithSelf.FromBreak.type.819 = struct_value () [symbolic]
// CHECK:STDOUT:   %ControlFlow.type: type = parameterized_class_name_type @ControlFlow [concrete]
// CHECK:STDOUT:   %ControlFlow.generic: %ControlFlow.type = struct_value () [concrete]
// CHECK:STDOUT:   %.Self.frozen.1de: %Try.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %.Self.frozen.as_type: type = facet_access_type %.Self.frozen.1de [symbolic_self]
// CHECK:STDOUT:   %Try.assoc_type: type = assoc_entity_type @Try [concrete]
// CHECK:STDOUT:   %assoc0.5aa: %Try.assoc_type = assoc_entity element0, imports.%Core.ContinueType [concrete]
// CHECK:STDOUT:   %assoc1.ee1: %Try.assoc_type = assoc_entity element1, imports.%Core.BreakType [concrete]
// CHECK:STDOUT:   %rewrite.elem1.e65: type = rewrite_target %.Self.frozen.1de, @Try, element1 [symbolic_self]
// CHECK:STDOUT:   %.Self.eb5: %Try.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem1.a36: type = rewrite_target %.Self.eb5, @Try, element1 [symbolic_self]
// CHECK:STDOUT:   %v.patt.261: %pattern_type.e6836e.1 = value_binding_pattern v [symbolic]
// CHECK:STDOUT:   %pattern_type.dec: type = pattern_type %tuple.type.54b232.1 [symbolic]
// CHECK:STDOUT:   %.86c: %pattern_type.dec = tuple_pattern (%v.patt.261) [symbolic]
// CHECK:STDOUT:   %EqWith.type.f77: type = generic_interface_type @EqWith [concrete]
// CHECK:STDOUT:   %EqWith.generic: %EqWith.type.f77 = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.ddb: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.002: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.b90(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.65a: %UInt.as.EqWith.impl.Equal.type.002 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.356: <witness> = impl_witness imports.%EqWith.impl_witness_table.fe4, @UInt.as.EqWith.impl.b90(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.a57: %EqWith.type.ddb = facet_value %u1, (%EqWith.impl_witness.356) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.ed9: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.a57) [concrete]
// CHECK:STDOUT:   %.b6b: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.ed9, %EqWith.facet.a57 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.9d7: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.b90(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.310: %UInt.as.EqWith.impl.Equal.type.9d7 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.fd1: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.310 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.c9f: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.310, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.c5d: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.specific_fn.c9f [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.aad: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.310 [concrete]
// CHECK:STDOUT:   %bound_method.6e8: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.c9f [concrete]
// CHECK:STDOUT:   %MyResult.Failure.specific_fn: <specific function> = specific_function %MyResult.Failure.279b3f.1, @MyResult.Failure(%T.d9f, %E) [symbolic]
// CHECK:STDOUT:   %MakeMR.type: type = fn_type @MakeMR [concrete]
// CHECK:STDOUT:   %MakeMR: %MakeMR.type = struct_value () [concrete]
// CHECK:STDOUT:   %Discard.type: type = fn_type @Discard [concrete]
// CHECK:STDOUT:   %Discard: %Discard.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Try_where.type.11b: type = facet_type <@Try where %rewrite.elem1.a36 = %i32> [concrete]
// CHECK:STDOUT:   %pattern_type.eb3: type = pattern_type %Try_where.type.11b [concrete]
// CHECK:STDOUT:   %R.patt: %pattern_type.eb3 = symbolic_binding_pattern R, 0 [symbolic]
// CHECK:STDOUT:   %R: %Try_where.type.11b = symbolic_binding R, 0 [symbolic]
// CHECK:STDOUT:   %R.as_type: type = facet_access_type %R [symbolic]
// CHECK:STDOUT:   %pattern_type.e8f: type = pattern_type %R.as_type [symbolic]
// CHECK:STDOUT:   %r.param_patt: %pattern_type.e8f = value_param_pattern [symbolic]
// CHECK:STDOUT:   %r.patt: %pattern_type.e8f = wrapper_binding_pattern r, %r.param_patt [symbolic]
// CHECK:STDOUT:   %.e7a: Core.Form = init_form %R.as_type [symbolic]
// CHECK:STDOUT:   %return.param_patt.bd1: %pattern_type.e8f = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.133: %pattern_type.e8f = return_slot_pattern %return.param_patt.bd1, %R.as_type [symbolic]
// CHECK:STDOUT:   %PropagateOnly.type: type = fn_type @PropagateOnly [concrete]
// CHECK:STDOUT:   %PropagateOnly: %PropagateOnly.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.72b: <witness> = require_complete_type %R.as_type [symbolic]
// CHECK:STDOUT:   %Try.lookup_impl_witness.a5b: <witness> = lookup_impl_witness %R, @Try [symbolic]
// CHECK:STDOUT:   %Try.facet.9cf: %Try.type = facet_value %R.as_type, (%Try.lookup_impl_witness.a5b) [symbolic]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.f3a: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet.9cf) [symbolic]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type.dfb: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Try.facet.9cf) [symbolic]
// CHECK:STDOUT:   %impl.elem0.63f: type = impl_witness_access %Try.lookup_impl_witness.a5b, element0 [symbolic]
// CHECK:STDOUT:   %require_complete.c97: <witness> = require_complete_type %impl.elem0.63f [symbolic]
// CHECK:STDOUT:   %pattern_type.c7a: type = pattern_type %impl.elem0.63f [symbolic]
// CHECK:STDOUT:   %c.patt: %pattern_type.c7a = value_binding_pattern c [symbolic]
// CHECK:STDOUT:   %.ebd: type = fn_type_with_self_type %Try.WithSelf.Branch.type.f3a, %Try.facet.9cf [symbolic]
// CHECK:STDOUT:   %impl.elem2.c19: %.ebd = impl_witness_access %Try.lookup_impl_witness.a5b, element2 [symbolic]
// CHECK:STDOUT:   %ControlFlow.bcc: type = class_type @ControlFlow, @ControlFlow(%impl.elem0.63f, %i32) [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.6a3: <specific function> = specific_impl_function %impl.elem2.c19, @Try.WithSelf.Branch(%Try.facet.9cf) [symbolic]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %tuple.type.888: type = tuple_type (%impl.elem0.63f) [symbolic]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %.c1b: type = custom_layout_type {size=0, align=0, .Continue@0: %tuple.type.888, .Break@0: %tuple.type.294} [symbolic]
// CHECK:STDOUT:   %assoc3: %Try.assoc_type = assoc_entity element3, imports.%Core.FromBreak [concrete]
// CHECK:STDOUT:   %.a94: type = fn_type_with_self_type %Try.WithSelf.FromBreak.type.dfb, %Try.facet.9cf [symbolic]
// CHECK:STDOUT:   %impl.elem3.af6: %.a94 = impl_witness_access %Try.lookup_impl_witness.a5b, element3 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.64e: <specific function> = specific_impl_function %impl.elem3.af6, @Try.WithSelf.FromBreak(%Try.facet.9cf) [symbolic]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.160: <witness> = lookup_impl_witness %ControlFlow.bcc, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.093: <witness> = lookup_impl_witness %ControlFlow.bcc, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %Destroy.facet.6ea: %Destroy.type = facet_value %ControlFlow.bcc, (%DestroyImpl.lookup_impl_witness.160, %SubobjectDestroy.lookup_impl_witness.093) [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0da(%To.586) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.196: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d40: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.196) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.3a0: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %.be9: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.3a0, %ImplicitAs.facet.d40 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.98b: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT:   %mr.param_patt: %pattern_type.eb627a.1 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %mr.patt.622: %pattern_type.eb627a.1 = wrapper_binding_pattern mr, %mr.param_patt [symbolic]
// CHECK:STDOUT:   %PropagateChoice.type: type = fn_type @PropagateChoice [concrete]
// CHECK:STDOUT:   %PropagateChoice: %PropagateChoice.type = struct_value () [concrete]
// CHECK:STDOUT:   %Try.lookup_impl_witness.79b: <witness> = lookup_impl_witness %MyResult.923c34.1, @Try [symbolic]
// CHECK:STDOUT:   %Try.facet.1bd: %Try.type = facet_value %MyResult.923c34.1, (%Try.lookup_impl_witness.79b) [symbolic]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.c0c: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet.1bd) [symbolic]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type.07f: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Try.facet.1bd) [symbolic]
// CHECK:STDOUT:   %.da3: type = fn_type_with_self_type %Try.WithSelf.Branch.type.c0c, %Try.facet.1bd [symbolic]
// CHECK:STDOUT:   %impl.elem2.c09: %.da3 = impl_witness_access %Try.lookup_impl_witness.79b, element2 [symbolic]
// CHECK:STDOUT:   %impl.elem0.6ba: type = impl_witness_access %Try.lookup_impl_witness.79b, element0 [symbolic]
// CHECK:STDOUT:   %impl.elem1.028: type = impl_witness_access %Try.lookup_impl_witness.79b, element1 [symbolic]
// CHECK:STDOUT:   %ControlFlow.106: type = class_type @ControlFlow, @ControlFlow(%impl.elem0.6ba, %impl.elem1.028) [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.7e3: <specific function> = specific_impl_function %impl.elem2.c09, @Try.WithSelf.Branch(%Try.facet.1bd) [symbolic]
// CHECK:STDOUT:   %require_complete.3fb: <witness> = require_complete_type %impl.elem0.6ba [symbolic]
// CHECK:STDOUT:   %require_complete.eab: <witness> = require_complete_type %impl.elem1.028 [symbolic]
// CHECK:STDOUT:   %tuple.type.d57: type = tuple_type (%impl.elem0.6ba) [symbolic]
// CHECK:STDOUT:   %tuple.type.79d: type = tuple_type (%impl.elem1.028) [symbolic]
// CHECK:STDOUT:   %.e3a: type = custom_layout_type {size=0, align=0, .Continue@0: %tuple.type.d57, .Break@0: %tuple.type.79d} [symbolic]
// CHECK:STDOUT:   %.043: type = fn_type_with_self_type %Try.WithSelf.FromBreak.type.07f, %Try.facet.1bd [symbolic]
// CHECK:STDOUT:   %impl.elem3.750: %.043 = impl_witness_access %Try.lookup_impl_witness.79b, element3 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.99a: <specific function> = specific_impl_function %impl.elem3.750, @Try.WithSelf.FromBreak(%Try.facet.1bd) [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.385: <witness> = lookup_impl_witness %ControlFlow.106, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.082: <witness> = lookup_impl_witness %ControlFlow.106, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %Destroy.facet.523: %Destroy.type = facet_value %ControlFlow.106, (%DestroyImpl.lookup_impl_witness.385, %SubobjectDestroy.lookup_impl_witness.082) [symbolic]
// CHECK:STDOUT:   %Discard.specific_fn.a90: <specific function> = specific_function %Discard, @Discard(%impl.elem0.6ba) [symbolic]
// CHECK:STDOUT:   %t.param_patt.bc8: %pattern_type.e6836e.1 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %t.patt.1e6: %pattern_type.e6836e.1 = wrapper_binding_pattern t, %t.param_patt.bc8 [symbolic]
// CHECK:STDOUT:   %WidenedVar.type: type = fn_type @WidenedVar [concrete]
// CHECK:STDOUT:   %WidenedVar: %WidenedVar.type = struct_value () [concrete]
// CHECK:STDOUT:   %mr.patt.a7b: %pattern_type.eb627a.1 = ref_binding_pattern mr [symbolic]
// CHECK:STDOUT:   %mr.var_patt: %pattern_type.eb627a.1 = var_pattern %mr.patt.a7b [symbolic]
// CHECK:STDOUT:   %MyResult.Success.specific_fn.1690cd.2: <specific function> = specific_function %MyResult.Success.38da5a.1, @MyResult.Success(%T.d9f, %E) [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.142: <witness> = lookup_impl_witness %MyResult.923c34.1, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.6d4: <witness> = lookup_impl_witness %MyResult.923c34.1, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %Destroy.facet.33e: %Destroy.type = facet_value %MyResult.923c34.1, (%DestroyImpl.lookup_impl_witness.142, %SubobjectDestroy.lookup_impl_witness.6d4) [symbolic]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %WidenedScrutinee.type: type = fn_type @WidenedScrutinee [concrete]
// CHECK:STDOUT:   %WidenedScrutinee: %WidenedScrutinee.type = struct_value () [concrete]
// CHECK:STDOUT:   %MyResult.c78: type = class_type @MyResult, @MyResult(%T.d9f, %i32) [symbolic]
// CHECK:STDOUT:   %MakeMR.specific_fn: <specific function> = specific_function %MakeMR, @MakeMR(%T.d9f, %i32) [symbolic]
// CHECK:STDOUT:   %.890: type = custom_layout_type {size=0, align=0, .Success@0: %tuple.type.54b232.1, .Failure@0: %tuple.type.294} [symbolic]
// CHECK:STDOUT:   %Discard.specific_fn.c86: <specific function> = specific_function %Discard, @Discard(%T.d9f) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.121: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.0e7: <witness> = lookup_impl_witness %MyResult.c78, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.f34: <witness> = lookup_impl_witness %MyResult.c78, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %Destroy.facet.adb: %Destroy.type = facet_value %MyResult.c78, (%DestroyImpl.lookup_impl_witness.0e7, %SubobjectDestroy.lookup_impl_witness.f34) [symbolic]
// CHECK:STDOUT:   %e.patt.aa8: %pattern_type.d94 = value_binding_pattern e [concrete]
// CHECK:STDOUT:   %pattern_type.6e0: type = pattern_type %tuple.type.294 [concrete]
// CHECK:STDOUT:   %.12f: %pattern_type.6e0 = tuple_pattern (%e.patt.aa8) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.b73: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.40d: %Int.as.Copy.impl.Op.type.b73 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.2b9: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.35a: %Copy.type = facet_value %i32, (%Copy.impl_witness.2b9) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.0a9: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.35a) [concrete]
// CHECK:STDOUT:   %.14c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.0a9, %Copy.facet.35a [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.54f: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.429: %Int.as.Copy.impl.Op.type.54f = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.429, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %Negate.type: type = facet_type <@Negate> [concrete]
// CHECK:STDOUT:   %Negate.impl_witness: <witness> = impl_witness imports.%Negate.impl_witness_table [concrete]
// CHECK:STDOUT:   %Negate.facet: %Negate.type = facet_value Core.IntLiteral, (%Negate.impl_witness) [concrete]
// CHECK:STDOUT:   %Negate.WithSelf.Op.type.43b: type = fn_type @Negate.WithSelf.Op, @Negate.WithSelf(%Negate.facet) [concrete]
// CHECK:STDOUT:   %.325: type = fn_type_with_self_type %Negate.WithSelf.Op.type.43b, %Negate.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.type: type = fn_type @Core.IntLiteral.as.Negate.impl.Op [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op: %Core.IntLiteral.as.Negate.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.bound: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.Negate.impl.Op [concrete]
// CHECK:STDOUT:   %int_-1.638: Core.IntLiteral = int_value -1 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.0c3: <bound method> = bound_method %int_-1.638, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.8ca: <bound method> = bound_method %int_-1.638, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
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
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .Copy = %Core.Copy
// CHECK:STDOUT:     .Negate = %Core.Negate
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.UInt: %UInt.type = import_ref Core//prelude/types/uint, UInt, loaded [concrete = constants.%UInt.generic]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.import_ref.dae: @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.7d7 = impl_witness_table (%Core.import_ref.dae), @Core.IntLiteral.as.ImplicitAs.impl.4c8 [concrete]
// CHECK:STDOUT:   %Core.Try: type = import_ref Core//prelude/try, Try, loaded [concrete = constants.%Try.type]
// CHECK:STDOUT:   %Core.import_ref.887b: %Try.assoc_type = import_ref Core//prelude/try, loc{{\d+_\d+}}, loaded [concrete = constants.%assoc0.5aa]
// CHECK:STDOUT:   %Core.import_ref.91b: %Try.assoc_type = import_ref Core//prelude/try, loc{{\d+_\d+}}, loaded [concrete = constants.%assoc1.ee1]
// CHECK:STDOUT:   %Core.import_ref.c51: %Try.assoc_type = import_ref Core//prelude/try, loc{{\d+_\d+}}, loaded [concrete = constants.%assoc3]
// CHECK:STDOUT:   %Core.ContinueType: type = import_ref Core//prelude/try, ContinueType, loaded [concrete = %ContinueType]
// CHECK:STDOUT:   %Core.BreakType: type = import_ref Core//prelude/try, BreakType, loaded [concrete = %BreakType]
// CHECK:STDOUT:   %Core.FromBreak: @Try.WithSelf.%Try.WithSelf.FromBreak.type (%Try.WithSelf.FromBreak.type.819) = import_ref Core//prelude/try, FromBreak, loaded [symbolic = @Try.WithSelf.%Try.WithSelf.FromBreak (constants.%Try.WithSelf.FromBreak.9da)]
// CHECK:STDOUT:   %ContinueType: type = assoc_const_decl @ContinueType [concrete] {}
// CHECK:STDOUT:   %BreakType: type = assoc_const_decl @BreakType [concrete] {}
// CHECK:STDOUT:   %Core.ControlFlow: %ControlFlow.type = import_ref Core//prelude/try, ControlFlow, loaded [concrete = constants.%ControlFlow.generic]
// CHECK:STDOUT:   %Core.EqWith: %EqWith.type.f77 = import_ref Core//prelude/operators/comparison, EqWith, loaded [concrete = constants.%EqWith.generic]
// CHECK:STDOUT:   %Core.import_ref.ebc: @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.002) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.65a)]
// CHECK:STDOUT:   %Core.import_ref.ee1 = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.fe4 = impl_witness_table (%Core.import_ref.ebc, %Core.import_ref.ee1), @UInt.as.EqWith.impl.b90 [concrete]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.6f5: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
// CHECK:STDOUT:   %Core.Copy: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.import_ref.ffd: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffd), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.Negate: type = import_ref Core//prelude/operators/arithmetic, Negate, loaded [concrete = constants.%Negate.type]
// CHECK:STDOUT:   %Core.import_ref.abd = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.9009: %Core.IntLiteral.as.Negate.impl.Op.type = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, loaded [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:   %Negate.impl_witness_table = impl_witness_table (%Core.import_ref.abd, %Core.import_ref.9009), @Core.IntLiteral.as.Negate.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generated {
// CHECK:STDOUT:   %MyResult.Success.decl: @MyResult.%MyResult.Success.type (%MyResult.Success.type.7506fa.1) = fn_decl @MyResult.Success [symbolic = @MyResult.%MyResult.Success (constants.%MyResult.Success.38da5a.1)] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %MyResult.Failure.decl: @MyResult.%MyResult.Failure.type (%MyResult.Failure.type.d647c3.1) = fn_decl @MyResult.Failure [symbolic = @MyResult.%MyResult.Failure (constants.%MyResult.Failure.279b3f.1)] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %PropagateOnly.decl: %PropagateOnly.type = fn_decl @PropagateOnly [concrete = constants.%PropagateOnly] {
// CHECK:STDOUT:     %R.patt.loc58_19.1: %pattern_type.eb3 = symbolic_binding_pattern R, 0 [symbolic = %R.patt.loc58_19.2 (constants.%R.patt)]
// CHECK:STDOUT:     %r.param_patt.loc58_55.1: @PropagateOnly.%pattern_type.loc58 (%pattern_type.e8f) = value_param_pattern [symbolic = %r.param_patt.loc58_55.2 (constants.%r.param_patt)]
// CHECK:STDOUT:     %r.patt.loc58_55.1: @PropagateOnly.%pattern_type.loc58 (%pattern_type.e8f) = wrapper_binding_pattern r, %r.param_patt.loc58_55.1 [symbolic = %r.patt.loc58_55.2 (constants.%r.patt)]
// CHECK:STDOUT:     %return.param_patt.loc58_63.1: @PropagateOnly.%pattern_type.loc58 (%pattern_type.e8f) = out_param_pattern [symbolic = %return.param_patt.loc58_63.2 (constants.%return.param_patt.bd1)]
// CHECK:STDOUT:     %return.patt.loc58_60.1: @PropagateOnly.%pattern_type.loc58 (%pattern_type.e8f) = return_slot_pattern %return.param_patt.loc58_63.1, %.loc58_63.4 [symbolic = %return.patt.loc58_60.2 (constants.%return.patt.133)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %R.ref.loc58_63: %Try_where.type.11b = name_ref R, %R.loc58_19.2 [symbolic = %R.loc58_19.1 (constants.%R)]
// CHECK:STDOUT:     %R.as_type.loc58_63: type = facet_access_type %R.ref.loc58_63 [symbolic = %R.as_type.loc58_57.1 (constants.%R.as_type)]
// CHECK:STDOUT:     %.loc58_63.4: type = converted %R.ref.loc58_63, %R.as_type.loc58_63 [symbolic = %R.as_type.loc58_57.1 (constants.%R.as_type)]
// CHECK:STDOUT:     %.loc58_63.5: Core.Form = init_form %.loc58_63.4 [symbolic = %.loc58_63.3 (constants.%.e7a)]
// CHECK:STDOUT:     %.loc58_30.1: type = splice_block %.loc58_30.2 [concrete = constants.%Try_where.type.11b] {
// CHECK:STDOUT:       %.Self.frozen.loc58_19: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen.e58]
// CHECK:STDOUT:       %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Try.ref: type = name_ref Try, imports.%Core.Try [concrete = constants.%Try.type]
// CHECK:STDOUT:       %.Self.frozen.loc58_30: %Try.type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen.1de]
// CHECK:STDOUT:       %base_facet_type = requirement_base_facet_type %Try.ref [concrete]
// CHECK:STDOUT:       %.Self.ref: %Try.type = name_ref .Self, %.Self.frozen.loc58_30 [symbolic_self = constants.%.Self.frozen.1de]
// CHECK:STDOUT:       %.Self.as_type: type = facet_access_type %.Self.ref [symbolic_self = constants.%.Self.frozen.as_type]
// CHECK:STDOUT:       %.loc58_36: type = converted %.Self.ref, %.Self.as_type [symbolic_self = constants.%.Self.frozen.as_type]
// CHECK:STDOUT:       %BreakType.ref: %Try.assoc_type = name_ref BreakType, imports.%Core.import_ref.91b [concrete = constants.%assoc1.ee1]
// CHECK:STDOUT:       %rewrite.elem1.loc58_36.1: type = rewrite_target constants.%.Self.frozen.1de, @Try, element1 [symbolic_self = constants.%rewrite.elem1.e65]
// CHECK:STDOUT:       %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %rewrite.loc58_47.1 = requirement_rewrite %rewrite.elem1.loc58_36.1, %i32 [concrete]
// CHECK:STDOUT:       %rewrite.elem1.loc58_36.2: type = rewrite_target constants.%.Self.eb5, @Try, element1 [symbolic_self = constants.%rewrite.elem1.a36]
// CHECK:STDOUT:       %rewrite.loc58_47.2 = requirement_rewrite %rewrite.elem1.loc58_36.2, %i32 [concrete]
// CHECK:STDOUT:       %.loc58_30.2: type = where_expr [concrete = constants.%Try_where.type.11b] {
// CHECK:STDOUT:         %base_facet_type = requirement_base_facet_type %Try.ref [concrete]
// CHECK:STDOUT:         %rewrite.loc58_47.2 = requirement_rewrite %rewrite.elem1.loc58_36.2, %i32 [concrete]
// CHECK:STDOUT:       }
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %R.loc58_19.2: %Try_where.type.11b = symbolic_binding R, 0 [symbolic = %R.loc58_19.1 (constants.%R)]
// CHECK:STDOUT:     %r.param: @PropagateOnly.%R.as_type.loc58_57.1 (%R.as_type) = value_param call_param0
// CHECK:STDOUT:     %.loc58_57.1: type = splice_block %.loc58_57.2 [symbolic = %R.as_type.loc58_57.1 (constants.%R.as_type)] {
// CHECK:STDOUT:       %R.ref.loc58_57: %Try_where.type.11b = name_ref R, %R.loc58_19.2 [symbolic = %R.loc58_19.1 (constants.%R)]
// CHECK:STDOUT:       %R.as_type.loc58_57.2: type = facet_access_type %R.ref.loc58_57 [symbolic = %R.as_type.loc58_57.1 (constants.%R.as_type)]
// CHECK:STDOUT:       %.loc58_57.2: type = converted %R.ref.loc58_57, %R.as_type.loc58_57.2 [symbolic = %R.as_type.loc58_57.1 (constants.%R.as_type)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %r: @PropagateOnly.%R.as_type.loc58_57.1 (%R.as_type) = wrapper_binding r, %r.param
// CHECK:STDOUT:     %return.param: ref @PropagateOnly.%R.as_type.loc58_57.1 (%R.as_type) = out_param call_param1
// CHECK:STDOUT:     %return: ref @PropagateOnly.%R.as_type.loc58_57.1 (%R.as_type) = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %PropagateChoice.decl: %PropagateChoice.type = fn_decl @PropagateChoice [concrete = constants.%PropagateChoice] {
// CHECK:STDOUT:     %T.patt.loc66_21.1: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc66_21.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:     %E.patt.loc66_30.1: %pattern_type.e48 = symbolic_binding_pattern E, 1 [symbolic = %E.patt.loc66_30.2 (constants.%E.patt)]
// CHECK:STDOUT:     %mr.param_patt.loc66_40.1: @PropagateChoice.%pattern_type.loc66_40 (%pattern_type.eb627a.1) = value_param_pattern [symbolic = %mr.param_patt.loc66_40.2 (constants.%mr.param_patt)]
// CHECK:STDOUT:     %mr.patt.loc66_40.1: @PropagateChoice.%pattern_type.loc66_40 (%pattern_type.eb627a.1) = wrapper_binding_pattern mr, %mr.param_patt.loc66_40.1 [symbolic = %mr.patt.loc66_40.2 (constants.%mr.patt.622)]
// CHECK:STDOUT:     %e.param_patt.loc66_59.1: @PropagateChoice.%pattern_type.loc66_59 (%pattern_type.984051.1) = value_param_pattern [symbolic = %e.param_patt.loc66_59.2 (constants.%e.param_patt.08687b.1)]
// CHECK:STDOUT:     %e.patt.loc66_59.1: @PropagateChoice.%pattern_type.loc66_59 (%pattern_type.984051.1) = wrapper_binding_pattern e, %e.param_patt.loc66_59.1 [symbolic = %e.patt.loc66_59.2 (constants.%e.patt.cb6d7d.1)]
// CHECK:STDOUT:     %return.param_patt.loc67_21.1: @PropagateChoice.%pattern_type.loc66_40 (%pattern_type.eb627a.1) = out_param_pattern [symbolic = %return.param_patt.loc67_21.2 (constants.%return.param_patt.1dd0eb.1)]
// CHECK:STDOUT:     %return.patt.loc67_5.1: @PropagateChoice.%pattern_type.loc66_40 (%pattern_type.eb627a.1) = return_slot_pattern %return.param_patt.loc67_21.1, %MyResult.loc67 [symbolic = %return.patt.loc67_5.2 (constants.%return.patt.0464b7.1)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %MyResult.ref.loc67: %MyResult.type = name_ref MyResult, file.%MyResult.decl [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:     %T.ref.loc67: type = name_ref T, %T.loc66_21.2 [symbolic = %T.loc66_21.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %E.ref.loc67: type = name_ref E, %E.loc66_30.2 [symbolic = %E.loc66_30.1 (constants.%E)]
// CHECK:STDOUT:     %MyResult.loc67: type = class_type @MyResult, @MyResult(constants.%T.d9f, constants.%E) [symbolic = %MyResult.loc66_55.1 (constants.%MyResult.923c34.1)]
// CHECK:STDOUT:     %.loc67_21.4: Core.Form = init_form %MyResult.loc67 [symbolic = %.loc67_21.3 (constants.%.6248b5.1)]
// CHECK:STDOUT:     %.loc66_23.1: type = splice_block %.loc66_23.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen.loc66_21: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen.e58]
// CHECK:STDOUT:       %.loc66_23.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc66_21.2: type = symbolic_binding T, 0 [symbolic = %T.loc66_21.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %.loc66_32.1: type = splice_block %.loc66_32.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen.loc66_30: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen.e58]
// CHECK:STDOUT:       %.loc66_32.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %E.loc66_30.2: type = symbolic_binding E, 1 [symbolic = %E.loc66_30.1 (constants.%E)]
// CHECK:STDOUT:     %mr.param: @PropagateChoice.%MyResult.loc66_55.1 (%MyResult.923c34.1) = value_param call_param0
// CHECK:STDOUT:     %.loc66_55: type = splice_block %MyResult.loc66_55.2 [symbolic = %MyResult.loc66_55.1 (constants.%MyResult.923c34.1)] {
// CHECK:STDOUT:       %MyResult.ref.loc66: %MyResult.type = name_ref MyResult, file.%MyResult.decl [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:       %T.ref.loc66: type = name_ref T, %T.loc66_21.2 [symbolic = %T.loc66_21.1 (constants.%T.d9f)]
// CHECK:STDOUT:       %E.ref.loc66_54: type = name_ref E, %E.loc66_30.2 [symbolic = %E.loc66_30.1 (constants.%E)]
// CHECK:STDOUT:       %MyResult.loc66_55.2: type = class_type @MyResult, @MyResult(constants.%T.d9f, constants.%E) [symbolic = %MyResult.loc66_55.1 (constants.%MyResult.923c34.1)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %mr: @PropagateChoice.%MyResult.loc66_55.1 (%MyResult.923c34.1) = wrapper_binding mr, %mr.param
// CHECK:STDOUT:     %e.param: @PropagateChoice.%E.loc66_30.1 (%E) = value_param call_param1
// CHECK:STDOUT:     %E.ref.loc66_61: type = name_ref E, %E.loc66_30.2 [symbolic = %E.loc66_30.1 (constants.%E)]
// CHECK:STDOUT:     %e: @PropagateChoice.%E.loc66_30.1 (%E) = wrapper_binding e, %e.param
// CHECK:STDOUT:     %return.param: ref @PropagateChoice.%MyResult.loc66_55.1 (%MyResult.923c34.1) = out_param call_param2
// CHECK:STDOUT:     %return: ref @PropagateChoice.%MyResult.loc66_55.1 (%MyResult.923c34.1) = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %WidenedVar.decl: %WidenedVar.type = fn_decl @WidenedVar [concrete = constants.%WidenedVar] {
// CHECK:STDOUT:     %T.patt.loc90_16.1: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc90_16.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:     %E.patt.loc90_25.1: %pattern_type.e48 = symbolic_binding_pattern E, 1 [symbolic = %E.patt.loc90_25.2 (constants.%E.patt)]
// CHECK:STDOUT:     %t.param_patt.loc90_34.1: @WidenedVar.%pattern_type.loc90_34 (%pattern_type.e6836e.1) = value_param_pattern [symbolic = %t.param_patt.loc90_34.2 (constants.%t.param_patt.bc8)]
// CHECK:STDOUT:     %t.patt.loc90_34.1: @WidenedVar.%pattern_type.loc90_34 (%pattern_type.e6836e.1) = wrapper_binding_pattern t, %t.param_patt.loc90_34.1 [symbolic = %t.patt.loc90_34.2 (constants.%t.patt.1e6)]
// CHECK:STDOUT:     %e.param_patt.loc90_47.1: @WidenedVar.%pattern_type.loc90_47 (%pattern_type.984051.1) = value_param_pattern [symbolic = %e.param_patt.loc90_47.2 (constants.%e.param_patt.08687b.1)]
// CHECK:STDOUT:     %e.patt.loc90_47.1: @WidenedVar.%pattern_type.loc90_47 (%pattern_type.984051.1) = wrapper_binding_pattern e, %e.param_patt.loc90_47.1 [symbolic = %e.patt.loc90_47.2 (constants.%e.patt.cb6d7d.1)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc90_18.1: type = splice_block %.loc90_18.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen.loc90_16: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen.e58]
// CHECK:STDOUT:       %.loc90_18.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc90_16.2: type = symbolic_binding T, 0 [symbolic = %T.loc90_16.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %.loc90_27.1: type = splice_block %.loc90_27.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen.loc90_25: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen.e58]
// CHECK:STDOUT:       %.loc90_27.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %E.loc90_25.2: type = symbolic_binding E, 1 [symbolic = %E.loc90_25.1 (constants.%E)]
// CHECK:STDOUT:     %t.param: @WidenedVar.%T.loc90_16.1 (%T.d9f) = value_param call_param0
// CHECK:STDOUT:     %T.ref.loc90: type = name_ref T, %T.loc90_16.2 [symbolic = %T.loc90_16.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %t: @WidenedVar.%T.loc90_16.1 (%T.d9f) = wrapper_binding t, %t.param
// CHECK:STDOUT:     %e.param: @WidenedVar.%E.loc90_25.1 (%E) = value_param call_param1
// CHECK:STDOUT:     %E.ref.loc90: type = name_ref E, %E.loc90_25.2 [symbolic = %E.loc90_25.1 (constants.%E)]
// CHECK:STDOUT:     %e: @WidenedVar.%E.loc90_25.1 (%E) = wrapper_binding e, %e.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %WidenedScrutinee.decl: %WidenedScrutinee.type = fn_decl @WidenedScrutinee [concrete = constants.%WidenedScrutinee] {
// CHECK:STDOUT:     %T.patt.loc101_22.1: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc101_22.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:     %t.param_patt.loc101_31.1: @WidenedScrutinee.%pattern_type.loc101 (%pattern_type.e6836e.1) = value_param_pattern [symbolic = %t.param_patt.loc101_31.2 (constants.%t.param_patt.bc8)]
// CHECK:STDOUT:     %t.patt.loc101_31.1: @WidenedScrutinee.%pattern_type.loc101 (%pattern_type.e6836e.1) = wrapper_binding_pattern t, %t.param_patt.loc101_31.1 [symbolic = %t.patt.loc101_31.2 (constants.%t.patt.1e6)]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc101 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc101: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc101_39: Core.Form = init_form %i32.loc101 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %.loc101_24.1: type = splice_block %.loc101_24.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen.e58]
// CHECK:STDOUT:       %.loc101_24.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc101_22.2: type = symbolic_binding T, 0 [symbolic = %T.loc101_22.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %t.param: @WidenedScrutinee.%T.loc101_22.1 (%T.d9f) = value_param call_param0
// CHECK:STDOUT:     %T.ref.loc101: type = name_ref T, %T.loc101_22.2 [symbolic = %T.loc101_22.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %t: @WidenedScrutinee.%T.loc101_22.1 (%T.d9f) = wrapper_binding t, %t.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @PropagateOnly(%R.loc58_19.2: %Try_where.type.11b) {
// CHECK:STDOUT:   %R.patt.loc58_19.2: %pattern_type.eb3 = symbolic_binding_pattern R, 0 [symbolic = %R.patt.loc58_19.2 (constants.%R.patt)]
// CHECK:STDOUT:   %R.loc58_19.1: %Try_where.type.11b = symbolic_binding R, 0 [symbolic = %R.loc58_19.1 (constants.%R)]
// CHECK:STDOUT:   %R.as_type.loc58_57.1: type = facet_access_type %R.loc58_19.1 [symbolic = %R.as_type.loc58_57.1 (constants.%R.as_type)]
// CHECK:STDOUT:   %pattern_type.loc58: type = pattern_type %R.as_type.loc58_57.1 [symbolic = %pattern_type.loc58 (constants.%pattern_type.e8f)]
// CHECK:STDOUT:   %r.param_patt.loc58_55.2: @PropagateOnly.%pattern_type.loc58 (%pattern_type.e8f) = value_param_pattern [symbolic = %r.param_patt.loc58_55.2 (constants.%r.param_patt)]
// CHECK:STDOUT:   %r.patt.loc58_55.2: @PropagateOnly.%pattern_type.loc58 (%pattern_type.e8f) = wrapper_binding_pattern r, %r.param_patt.loc58_55.2 [symbolic = %r.patt.loc58_55.2 (constants.%r.patt)]
// CHECK:STDOUT:   %.loc58_63.3: Core.Form = init_form %R.as_type.loc58_57.1 [symbolic = %.loc58_63.3 (constants.%.e7a)]
// CHECK:STDOUT:   %return.param_patt.loc58_63.2: @PropagateOnly.%pattern_type.loc58 (%pattern_type.e8f) = out_param_pattern [symbolic = %return.param_patt.loc58_63.2 (constants.%return.param_patt.bd1)]
// CHECK:STDOUT:   %return.patt.loc58_60.2: @PropagateOnly.%pattern_type.loc58 (%pattern_type.e8f) = return_slot_pattern %return.param_patt.loc58_63.2, %R.as_type.loc58_57.1 [symbolic = %return.patt.loc58_60.2 (constants.%return.patt.133)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc58: <witness> = require_complete_type %R.as_type.loc58_57.1 [symbolic = %require_complete.loc58 (constants.%require_complete.72b)]
// CHECK:STDOUT:   %Try.lookup_impl_witness: <witness> = lookup_impl_witness %R.loc58_19.1, @Try [symbolic = %Try.lookup_impl_witness (constants.%Try.lookup_impl_witness.a5b)]
// CHECK:STDOUT:   %impl.elem0.loc59_18.2: type = impl_witness_access %Try.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc59_18.2 (constants.%impl.elem0.63f)]
// CHECK:STDOUT:   %require_complete.loc59: <witness> = require_complete_type %impl.elem0.loc59_18.2 [symbolic = %require_complete.loc59 (constants.%require_complete.c97)]
// CHECK:STDOUT:   %pattern_type.loc59: type = pattern_type %impl.elem0.loc59_18.2 [symbolic = %pattern_type.loc59 (constants.%pattern_type.c7a)]
// CHECK:STDOUT:   %c.patt.loc59_15.2: @PropagateOnly.%pattern_type.loc59 (%pattern_type.c7a) = value_binding_pattern c [symbolic = %c.patt.loc59_15.2 (constants.%c.patt)]
// CHECK:STDOUT:   %Try.facet.loc59_35.2: %Try.type = facet_value %R.as_type.loc58_57.1, (%Try.lookup_impl_witness) [symbolic = %Try.facet.loc59_35.2 (constants.%Try.facet.9cf)]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet.loc59_35.2) [symbolic = %Try.WithSelf.Branch.type (constants.%Try.WithSelf.Branch.type.f3a)]
// CHECK:STDOUT:   %.loc59_35.20: type = fn_type_with_self_type %Try.WithSelf.Branch.type, %Try.facet.loc59_35.2 [symbolic = %.loc59_35.20 (constants.%.ebd)]
// CHECK:STDOUT:   %impl.elem2.loc59_35.2: @PropagateOnly.%.loc59_35.20 (%.ebd) = impl_witness_access %Try.lookup_impl_witness, element2 [symbolic = %impl.elem2.loc59_35.2 (constants.%impl.elem2.c19)]
// CHECK:STDOUT:   %specific_impl_fn.loc59_35.3: <specific function> = specific_impl_function %impl.elem2.loc59_35.2, @Try.WithSelf.Branch(%Try.facet.loc59_35.2) [symbolic = %specific_impl_fn.loc59_35.3 (constants.%specific_impl_fn.6a3)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%impl.elem0.loc59_18.2) [symbolic = %tuple.type (constants.%tuple.type.888)]
// CHECK:STDOUT:   %.loc59_35.21: type = custom_layout_type {size=0, align=0, .Continue@0: @PropagateOnly.%tuple.type (%tuple.type.888), .Break@0: %tuple.type.294} [symbolic = %.loc59_35.21 (constants.%.c1b)]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Try.facet.loc59_35.2) [symbolic = %Try.WithSelf.FromBreak.type (constants.%Try.WithSelf.FromBreak.type.dfb)]
// CHECK:STDOUT:   %.loc59_35.22: type = fn_type_with_self_type %Try.WithSelf.FromBreak.type, %Try.facet.loc59_35.2 [symbolic = %.loc59_35.22 (constants.%.a94)]
// CHECK:STDOUT:   %impl.elem3.loc59_35.2: @PropagateOnly.%.loc59_35.22 (%.a94) = impl_witness_access %Try.lookup_impl_witness, element3 [symbolic = %impl.elem3.loc59_35.2 (constants.%impl.elem3.af6)]
// CHECK:STDOUT:   %specific_impl_fn.loc59_35.4: <specific function> = specific_impl_function %impl.elem3.loc59_35.2, @Try.WithSelf.FromBreak(%Try.facet.loc59_35.2) [symbolic = %specific_impl_fn.loc59_35.4 (constants.%specific_impl_fn.64e)]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness: <witness> = lookup_impl_witness %ControlFlow, @DestroyImpl [symbolic = %DestroyImpl.lookup_impl_witness (constants.%DestroyImpl.lookup_impl_witness.160)]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness: <witness> = lookup_impl_witness %ControlFlow, @SubobjectDestroy [symbolic = %SubobjectDestroy.lookup_impl_witness (constants.%SubobjectDestroy.lookup_impl_witness.093)]
// CHECK:STDOUT:   %Destroy.facet.loc59_35.5: %Destroy.type = facet_value %ControlFlow, (%DestroyImpl.lookup_impl_witness, %SubobjectDestroy.lookup_impl_witness) [symbolic = %Destroy.facet.loc59_35.5 (constants.%Destroy.facet.6ea)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%r.param: @PropagateOnly.%R.as_type.loc58_57.1 (%R.as_type)) -> out %return.param: @PropagateOnly.%R.as_type.loc58_57.1 (%R.as_type) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %r.ref: @PropagateOnly.%R.as_type.loc58_57.1 (%R.as_type) = name_ref r, %r
// CHECK:STDOUT:     %impl.elem2.loc59_35.1: @PropagateOnly.%.loc59_35.20 (%.ebd) = impl_witness_access constants.%Try.lookup_impl_witness.a5b, element2 [symbolic = %impl.elem2.loc59_35.2 (constants.%impl.elem2.c19)]
// CHECK:STDOUT:     %bound_method.loc59_35.1: <bound method> = bound_method %r.ref, %impl.elem2.loc59_35.1
// CHECK:STDOUT:     %specific_impl_fn.loc59_35.1: <specific function> = specific_impl_function %impl.elem2.loc59_35.1, @Try.WithSelf.Branch(constants.%Try.facet.9cf) [symbolic = %specific_impl_fn.loc59_35.3 (constants.%specific_impl_fn.6a3)]
// CHECK:STDOUT:     %bound_method.loc59_35.2: <bound method> = bound_method %r.ref, %specific_impl_fn.loc59_35.1
// CHECK:STDOUT:     %.loc59_35.1: ref @PropagateOnly.%ControlFlow (%ControlFlow.bcc) = temporary_storage
// CHECK:STDOUT:     %Try.WithSelf.Branch.call: init @PropagateOnly.%ControlFlow (%ControlFlow.bcc) to %.loc59_35.1 = call %bound_method.loc59_35.2(%r.ref)
// CHECK:STDOUT:     %.loc59_35.2: ref @PropagateOnly.%ControlFlow (%ControlFlow.bcc) = temporary %.loc59_35.1, %Try.WithSelf.Branch.call
// CHECK:STDOUT:     %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:     %impl.elem0.loc59_35.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:     %bound_method.loc59_35.3: <bound method> = bound_method %int_1, %impl.elem0.loc59_35.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f]
// CHECK:STDOUT:     %specific_fn.loc59_35.1: <specific function> = specific_function %impl.elem0.loc59_35.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:     %bound_method.loc59_35.4: <bound method> = bound_method %int_1, %specific_fn.loc59_35.1 [concrete = constants.%bound_method.86b]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc59: init %u1 = call %bound_method.loc59_35.4(%int_1) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc59_35.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc59 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc59_35.4: %u1 = converted %int_1, %.loc59_35.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc59_35.5: ref %u1 = class_element_access %.loc59_35.2, element0
// CHECK:STDOUT:     %impl.elem0.loc59_35.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:     %bound_method.loc59_35.5: <bound method> = bound_method %.loc59_35.4, %impl.elem0.loc59_35.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.aad]
// CHECK:STDOUT:     %specific_fn.loc59_35.2: <specific function> = specific_function %impl.elem0.loc59_35.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:     %bound_method.loc59_35.6: <bound method> = bound_method %.loc59_35.4, %specific_fn.loc59_35.2 [concrete = constants.%bound_method.6e8]
// CHECK:STDOUT:     %.loc59_35.6: %u1 = acquire_value %.loc59_35.5
// CHECK:STDOUT:     %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc59_35.6(%.loc59_35.4, %.loc59_35.6)
// CHECK:STDOUT:     %.loc59_35.7: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:     %.loc59_35.8: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc59_35.7
// CHECK:STDOUT:     if %.loc59_35.8 br !.loc59_35.1 else br !.loc59_35.2
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc59_35.1:
// CHECK:STDOUT:     %.loc59_35.9: ref @PropagateOnly.%.loc59_35.21 (%.c1b) = class_element_access %.loc59_35.2, element1
// CHECK:STDOUT:     %.loc59_35.10: ref %tuple.type.294 = class_element_access %.loc59_35.9, element1
// CHECK:STDOUT:     %tuple.elem0.loc59_35.1: ref %i32 = tuple_access %.loc59_35.10, element0
// CHECK:STDOUT:     %.loc59_35.11: %i32 = acquire_value %tuple.elem0.loc59_35.1
// CHECK:STDOUT:     %Try.facet.loc59_35.1: %Try.type = facet_value constants.%R.as_type, (constants.%Try.lookup_impl_witness.a5b) [symbolic = %Try.facet.loc59_35.2 (constants.%Try.facet.9cf)]
// CHECK:STDOUT:     %.loc59_35.12: %Try.type = converted constants.%R.as_type, %Try.facet.loc59_35.1 [symbolic = %Try.facet.loc59_35.2 (constants.%Try.facet.9cf)]
// CHECK:STDOUT:     %impl.elem3.loc59_35.1: @PropagateOnly.%.loc59_35.22 (%.a94) = impl_witness_access constants.%Try.lookup_impl_witness.a5b, element3 [symbolic = %impl.elem3.loc59_35.2 (constants.%impl.elem3.af6)]
// CHECK:STDOUT:     %specific_impl_fn.loc59_35.2: <specific function> = specific_impl_function %impl.elem3.loc59_35.1, @Try.WithSelf.FromBreak(constants.%Try.facet.9cf) [symbolic = %specific_impl_fn.loc59_35.4 (constants.%specific_impl_fn.64e)]
// CHECK:STDOUT:     %.loc58_63.1: ref @PropagateOnly.%R.as_type.loc58_57.1 (%R.as_type) = splice_block %return.param {}
// CHECK:STDOUT:     %Try.WithSelf.FromBreak.call.loc59: init @PropagateOnly.%R.as_type.loc58_57.1 (%R.as_type) to %.loc58_63.1 = call %specific_impl_fn.loc59_35.2(%.loc59_35.11)
// CHECK:STDOUT:     %Destroy.facet.loc59_35.1: %Destroy.type = facet_value constants.%ControlFlow.bcc, (constants.%DestroyImpl.lookup_impl_witness.160, constants.%SubobjectDestroy.lookup_impl_witness.093) [symbolic = %Destroy.facet.loc59_35.5 (constants.%Destroy.facet.6ea)]
// CHECK:STDOUT:     %.loc59_35.13: %Destroy.type = converted constants.%ControlFlow.bcc, %Destroy.facet.loc59_35.1 [symbolic = %Destroy.facet.loc59_35.5 (constants.%Destroy.facet.6ea)]
// CHECK:STDOUT:     %Destroy.facet.loc59_35.2: %Destroy.type = facet_value constants.%ControlFlow.bcc, (constants.%DestroyImpl.lookup_impl_witness.160, constants.%SubobjectDestroy.lookup_impl_witness.093) [symbolic = %Destroy.facet.loc59_35.5 (constants.%Destroy.facet.6ea)]
// CHECK:STDOUT:     %.loc59_35.14: %Destroy.type = converted constants.%ControlFlow.bcc, %Destroy.facet.loc59_35.2 [symbolic = %Destroy.facet.loc59_35.5 (constants.%Destroy.facet.6ea)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc59_35.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc59_35.2)
// CHECK:STDOUT:     return %Try.WithSelf.FromBreak.call.loc59 to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc59_35.2:
// CHECK:STDOUT:     %.loc59_35.15: ref @PropagateOnly.%.loc59_35.21 (%.c1b) = class_element_access %.loc59_35.2, element1
// CHECK:STDOUT:     %.loc59_35.16: ref @PropagateOnly.%tuple.type (%tuple.type.888) = class_element_access %.loc59_35.15, element0
// CHECK:STDOUT:     %tuple.elem0.loc59_35.2: ref @PropagateOnly.%impl.elem0.loc59_18.2 (%impl.elem0.63f) = tuple_access %.loc59_35.16, element0
// CHECK:STDOUT:     %.loc59_35.17: @PropagateOnly.%impl.elem0.loc59_18.2 (%impl.elem0.63f) = acquire_value %tuple.elem0.loc59_35.2
// CHECK:STDOUT:     %.loc59_18.1: type = splice_block %impl.elem0.loc59_18.1 [symbolic = %impl.elem0.loc59_18.2 (constants.%impl.elem0.63f)] {
// CHECK:STDOUT:       %R.ref.loc59: %Try_where.type.11b = name_ref R, %R.loc58_19.2 [symbolic = %R.loc58_19.1 (constants.%R)]
// CHECK:STDOUT:       %R.as_type.loc59: type = facet_access_type %R.ref.loc59 [symbolic = %R.as_type.loc58_57.1 (constants.%R.as_type)]
// CHECK:STDOUT:       %.loc59_18.2: type = converted %R.ref.loc59, %R.as_type.loc59 [symbolic = %R.as_type.loc58_57.1 (constants.%R.as_type)]
// CHECK:STDOUT:       %ContinueType.ref: %Try.assoc_type = name_ref ContinueType, imports.%Core.import_ref.887b [concrete = constants.%assoc0.5aa]
// CHECK:STDOUT:       %impl.elem0.loc59_18.1: type = impl_witness_access constants.%Try.lookup_impl_witness.a5b, element0 [symbolic = %impl.elem0.loc59_18.2 (constants.%impl.elem0.63f)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %c: @PropagateOnly.%impl.elem0.loc59_18.2 (%impl.elem0.63f) = wrapper_binding c, %.loc59_35.17
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %c.patt.loc59_15.1: @PropagateOnly.%pattern_type.loc59 (%pattern_type.c7a) = value_binding_pattern c [symbolic = %c.patt.loc59_15.2 (constants.%c.patt)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %R.ref.loc60: %Try_where.type.11b = name_ref R, %R.loc58_19.2 [symbolic = %R.loc58_19.1 (constants.%R)]
// CHECK:STDOUT:     %R.as_type.loc60: type = facet_access_type %R.ref.loc60 [symbolic = %R.as_type.loc58_57.1 (constants.%R.as_type)]
// CHECK:STDOUT:     %.loc60_11: type = converted %R.ref.loc60, %R.as_type.loc60 [symbolic = %R.as_type.loc58_57.1 (constants.%R.as_type)]
// CHECK:STDOUT:     %FromBreak.ref: %Try.assoc_type = name_ref FromBreak, imports.%Core.import_ref.c51 [concrete = constants.%assoc3]
// CHECK:STDOUT:     %impl.elem3.loc60: @PropagateOnly.%.loc59_35.22 (%.a94) = impl_witness_access constants.%Try.lookup_impl_witness.a5b, element3 [symbolic = %impl.elem3.loc59_35.2 (constants.%impl.elem3.af6)]
// CHECK:STDOUT:     %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:     %specific_impl_fn.loc60: <specific function> = specific_impl_function %impl.elem3.loc60, @Try.WithSelf.FromBreak(constants.%Try.facet.9cf) [symbolic = %specific_impl_fn.loc59_35.4 (constants.%specific_impl_fn.64e)]
// CHECK:STDOUT:     %.loc58_63.2: ref @PropagateOnly.%R.as_type.loc58_57.1 (%R.as_type) = splice_block %return.param {}
// CHECK:STDOUT:     %impl.elem0.loc60: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:     %bound_method.loc60_22.1: <bound method> = bound_method %int_0, %impl.elem0.loc60 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f]
// CHECK:STDOUT:     %specific_fn.loc60: <specific function> = specific_function %impl.elem0.loc60, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:     %bound_method.loc60_22.2: <bound method> = bound_method %int_0, %specific_fn.loc60 [concrete = constants.%bound_method.98b]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc60: init %i32 = call %bound_method.loc60_22.2(%int_0) [concrete = constants.%int_0.753]
// CHECK:STDOUT:     %.loc60_22.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc60 [concrete = constants.%int_0.753]
// CHECK:STDOUT:     %.loc60_22.2: %i32 = converted %int_0, %.loc60_22.1 [concrete = constants.%int_0.753]
// CHECK:STDOUT:     %Try.WithSelf.FromBreak.call.loc60: init @PropagateOnly.%R.as_type.loc58_57.1 (%R.as_type) to %.loc58_63.2 = call %specific_impl_fn.loc60(%.loc60_22.2)
// CHECK:STDOUT:     %Destroy.facet.loc59_35.3: %Destroy.type = facet_value constants.%ControlFlow.bcc, (constants.%DestroyImpl.lookup_impl_witness.160, constants.%SubobjectDestroy.lookup_impl_witness.093) [symbolic = %Destroy.facet.loc59_35.5 (constants.%Destroy.facet.6ea)]
// CHECK:STDOUT:     %.loc59_35.18: %Destroy.type = converted constants.%ControlFlow.bcc, %Destroy.facet.loc59_35.3 [symbolic = %Destroy.facet.loc59_35.5 (constants.%Destroy.facet.6ea)]
// CHECK:STDOUT:     %Destroy.facet.loc59_35.4: %Destroy.type = facet_value constants.%ControlFlow.bcc, (constants.%DestroyImpl.lookup_impl_witness.160, constants.%SubobjectDestroy.lookup_impl_witness.093) [symbolic = %Destroy.facet.loc59_35.5 (constants.%Destroy.facet.6ea)]
// CHECK:STDOUT:     %.loc59_35.19: %Destroy.type = converted constants.%ControlFlow.bcc, %Destroy.facet.loc59_35.4 [symbolic = %Destroy.facet.loc59_35.5 (constants.%Destroy.facet.6ea)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc59_35.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc59_35.2)
// CHECK:STDOUT:     return %Try.WithSelf.FromBreak.call.loc60 to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @PropagateChoice(%T.loc66_21.2: type, %E.loc66_30.2: type) {
// CHECK:STDOUT:   %T.patt.loc66_21.2: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc66_21.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:   %T.loc66_21.1: type = symbolic_binding T, 0 [symbolic = %T.loc66_21.1 (constants.%T.d9f)]
// CHECK:STDOUT:   %E.patt.loc66_30.2: %pattern_type.e48 = symbolic_binding_pattern E, 1 [symbolic = %E.patt.loc66_30.2 (constants.%E.patt)]
// CHECK:STDOUT:   %E.loc66_30.1: type = symbolic_binding E, 1 [symbolic = %E.loc66_30.1 (constants.%E)]
// CHECK:STDOUT:   %MyResult.loc66_55.1: type = class_type @MyResult, @MyResult(%T.loc66_21.1, %E.loc66_30.1) [symbolic = %MyResult.loc66_55.1 (constants.%MyResult.923c34.1)]
// CHECK:STDOUT:   %pattern_type.loc66_40: type = pattern_type %MyResult.loc66_55.1 [symbolic = %pattern_type.loc66_40 (constants.%pattern_type.eb627a.1)]
// CHECK:STDOUT:   %mr.param_patt.loc66_40.2: @PropagateChoice.%pattern_type.loc66_40 (%pattern_type.eb627a.1) = value_param_pattern [symbolic = %mr.param_patt.loc66_40.2 (constants.%mr.param_patt)]
// CHECK:STDOUT:   %mr.patt.loc66_40.2: @PropagateChoice.%pattern_type.loc66_40 (%pattern_type.eb627a.1) = wrapper_binding_pattern mr, %mr.param_patt.loc66_40.2 [symbolic = %mr.patt.loc66_40.2 (constants.%mr.patt.622)]
// CHECK:STDOUT:   %pattern_type.loc66_59: type = pattern_type %E.loc66_30.1 [symbolic = %pattern_type.loc66_59 (constants.%pattern_type.984051.1)]
// CHECK:STDOUT:   %e.param_patt.loc66_59.2: @PropagateChoice.%pattern_type.loc66_59 (%pattern_type.984051.1) = value_param_pattern [symbolic = %e.param_patt.loc66_59.2 (constants.%e.param_patt.08687b.1)]
// CHECK:STDOUT:   %e.patt.loc66_59.2: @PropagateChoice.%pattern_type.loc66_59 (%pattern_type.984051.1) = wrapper_binding_pattern e, %e.param_patt.loc66_59.2 [symbolic = %e.patt.loc66_59.2 (constants.%e.patt.cb6d7d.1)]
// CHECK:STDOUT:   %.loc67_21.3: Core.Form = init_form %MyResult.loc66_55.1 [symbolic = %.loc67_21.3 (constants.%.6248b5.1)]
// CHECK:STDOUT:   %return.param_patt.loc67_21.2: @PropagateChoice.%pattern_type.loc66_40 (%pattern_type.eb627a.1) = out_param_pattern [symbolic = %return.param_patt.loc67_21.2 (constants.%return.param_patt.1dd0eb.1)]
// CHECK:STDOUT:   %return.patt.loc67_5.2: @PropagateChoice.%pattern_type.loc66_40 (%pattern_type.eb627a.1) = return_slot_pattern %return.param_patt.loc67_21.2, %MyResult.loc66_55.1 [symbolic = %return.patt.loc67_5.2 (constants.%return.patt.0464b7.1)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc66_40: <witness> = require_complete_type %MyResult.loc66_55.1 [symbolic = %require_complete.loc66_40 (constants.%require_complete.f7e565.1)]
// CHECK:STDOUT:   %require_complete.loc66_59: <witness> = require_complete_type %E.loc66_30.1 [symbolic = %require_complete.loc66_59 (constants.%require_complete.162844.1)]
// CHECK:STDOUT:   %Try.lookup_impl_witness: <witness> = lookup_impl_witness %MyResult.loc66_55.1, @Try [symbolic = %Try.lookup_impl_witness (constants.%Try.lookup_impl_witness.79b)]
// CHECK:STDOUT:   %Try.facet.loc82_13.2: %Try.type = facet_value %MyResult.loc66_55.1, (%Try.lookup_impl_witness) [symbolic = %Try.facet.loc82_13.2 (constants.%Try.facet.1bd)]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet.loc82_13.2) [symbolic = %Try.WithSelf.Branch.type (constants.%Try.WithSelf.Branch.type.c0c)]
// CHECK:STDOUT:   %.loc82_13.20: type = fn_type_with_self_type %Try.WithSelf.Branch.type, %Try.facet.loc82_13.2 [symbolic = %.loc82_13.20 (constants.%.da3)]
// CHECK:STDOUT:   %impl.elem2.loc82_13.2: @PropagateChoice.%.loc82_13.20 (%.da3) = impl_witness_access %Try.lookup_impl_witness, element2 [symbolic = %impl.elem2.loc82_13.2 (constants.%impl.elem2.c09)]
// CHECK:STDOUT:   %specific_impl_fn.loc82_13.3: <specific function> = specific_impl_function %impl.elem2.loc82_13.2, @Try.WithSelf.Branch(%Try.facet.loc82_13.2) [symbolic = %specific_impl_fn.loc82_13.3 (constants.%specific_impl_fn.7e3)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %tuple.type.loc82_13.1: type = tuple_type (%impl.elem0.1) [symbolic = %tuple.type.loc82_13.1 (constants.%tuple.type.d57)]
// CHECK:STDOUT:   %tuple.type.loc82_13.2: type = tuple_type (%impl.elem1) [symbolic = %tuple.type.loc82_13.2 (constants.%tuple.type.79d)]
// CHECK:STDOUT:   %.loc82_13.21: type = custom_layout_type {size=0, align=0, .Continue@0: @PropagateChoice.%tuple.type.loc82_13.1 (%tuple.type.d57), .Break@0: @PropagateChoice.%tuple.type.loc82_13.2 (%tuple.type.79d)} [symbolic = %.loc82_13.21 (constants.%.e3a)]
// CHECK:STDOUT:   %require_complete.loc82_13.1: <witness> = require_complete_type %impl.elem1 [symbolic = %require_complete.loc82_13.1 (constants.%require_complete.eab)]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Try.facet.loc82_13.2) [symbolic = %Try.WithSelf.FromBreak.type (constants.%Try.WithSelf.FromBreak.type.07f)]
// CHECK:STDOUT:   %.loc82_13.22: type = fn_type_with_self_type %Try.WithSelf.FromBreak.type, %Try.facet.loc82_13.2 [symbolic = %.loc82_13.22 (constants.%.043)]
// CHECK:STDOUT:   %impl.elem3.loc82_13.2: @PropagateChoice.%.loc82_13.22 (%.043) = impl_witness_access %Try.lookup_impl_witness, element3 [symbolic = %impl.elem3.loc82_13.2 (constants.%impl.elem3.750)]
// CHECK:STDOUT:   %specific_impl_fn.loc82_13.4: <specific function> = specific_impl_function %impl.elem3.loc82_13.2, @Try.WithSelf.FromBreak(%Try.facet.loc82_13.2) [symbolic = %specific_impl_fn.loc82_13.4 (constants.%specific_impl_fn.99a)]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness: <witness> = lookup_impl_witness %ControlFlow, @DestroyImpl [symbolic = %DestroyImpl.lookup_impl_witness (constants.%DestroyImpl.lookup_impl_witness.385)]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness: <witness> = lookup_impl_witness %ControlFlow, @SubobjectDestroy [symbolic = %SubobjectDestroy.lookup_impl_witness (constants.%SubobjectDestroy.lookup_impl_witness.082)]
// CHECK:STDOUT:   %Destroy.facet.loc82_13.5: %Destroy.type = facet_value %ControlFlow, (%DestroyImpl.lookup_impl_witness, %SubobjectDestroy.lookup_impl_witness) [symbolic = %Destroy.facet.loc82_13.5 (constants.%Destroy.facet.523)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %require_complete.loc82_13.2: <witness> = require_complete_type %impl.elem0.1 [symbolic = %require_complete.loc82_13.2 (constants.%require_complete.3fb)]
// CHECK:STDOUT:   %Discard.specific_fn.loc82_3.2: <specific function> = specific_function constants.%Discard, @Discard(%impl.elem0.1) [symbolic = %Discard.specific_fn.loc82_3.2 (constants.%Discard.specific_fn.a90)]
// CHECK:STDOUT:   %MyResult.Failure.type: type = fn_type @MyResult.Failure, @MyResult(%T.loc66_21.1, %E.loc66_30.1) [symbolic = %MyResult.Failure.type (constants.%MyResult.Failure.type.d647c3.1)]
// CHECK:STDOUT:   %MyResult.Failure: @PropagateChoice.%MyResult.Failure.type (%MyResult.Failure.type.d647c3.1) = struct_value () [symbolic = %MyResult.Failure (constants.%MyResult.Failure.279b3f.1)]
// CHECK:STDOUT:   %MyResult.Failure.specific_fn.loc83_24.2: <specific function> = specific_function %MyResult.Failure, @MyResult.Failure(%T.loc66_21.1, %E.loc66_30.1) [symbolic = %MyResult.Failure.specific_fn.loc83_24.2 (constants.%MyResult.Failure.specific_fn)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%mr.param: @PropagateChoice.%MyResult.loc66_55.1 (%MyResult.923c34.1), %e.param: @PropagateChoice.%E.loc66_30.1 (%E)) -> out %return.param: @PropagateChoice.%MyResult.loc66_55.1 (%MyResult.923c34.1) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %Discard.ref: %Discard.type = name_ref Discard, file.%Discard.decl [concrete = constants.%Discard]
// CHECK:STDOUT:     %mr.ref: @PropagateChoice.%MyResult.loc66_55.1 (%MyResult.923c34.1) = name_ref mr, %mr
// CHECK:STDOUT:     %impl.elem2.loc82_13.1: @PropagateChoice.%.loc82_13.20 (%.da3) = impl_witness_access constants.%Try.lookup_impl_witness.79b, element2 [symbolic = %impl.elem2.loc82_13.2 (constants.%impl.elem2.c09)]
// CHECK:STDOUT:     %bound_method.loc82_13.1: <bound method> = bound_method %mr.ref, %impl.elem2.loc82_13.1
// CHECK:STDOUT:     %specific_impl_fn.loc82_13.1: <specific function> = specific_impl_function %impl.elem2.loc82_13.1, @Try.WithSelf.Branch(constants.%Try.facet.1bd) [symbolic = %specific_impl_fn.loc82_13.3 (constants.%specific_impl_fn.7e3)]
// CHECK:STDOUT:     %bound_method.loc82_13.2: <bound method> = bound_method %mr.ref, %specific_impl_fn.loc82_13.1
// CHECK:STDOUT:     %.loc82_13.1: ref @PropagateChoice.%ControlFlow (%ControlFlow.106) = temporary_storage
// CHECK:STDOUT:     %Try.WithSelf.Branch.call: init @PropagateChoice.%ControlFlow (%ControlFlow.106) to %.loc82_13.1 = call %bound_method.loc82_13.2(%mr.ref)
// CHECK:STDOUT:     %.loc82_13.2: ref @PropagateChoice.%ControlFlow (%ControlFlow.106) = temporary %.loc82_13.1, %Try.WithSelf.Branch.call
// CHECK:STDOUT:     %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:     %impl.elem0.loc82_13.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:     %bound_method.loc82_13.3: <bound method> = bound_method %int_1, %impl.elem0.loc82_13.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f]
// CHECK:STDOUT:     %specific_fn.loc82_13.1: <specific function> = specific_function %impl.elem0.loc82_13.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:     %bound_method.loc82_13.4: <bound method> = bound_method %int_1, %specific_fn.loc82_13.1 [concrete = constants.%bound_method.86b]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u1 = call %bound_method.loc82_13.4(%int_1) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc82_13.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc82_13.4: %u1 = converted %int_1, %.loc82_13.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc82_13.5: ref %u1 = class_element_access %.loc82_13.2, element0
// CHECK:STDOUT:     %impl.elem0.loc82_13.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:     %bound_method.loc82_13.5: <bound method> = bound_method %.loc82_13.4, %impl.elem0.loc82_13.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.aad]
// CHECK:STDOUT:     %specific_fn.loc82_13.2: <specific function> = specific_function %impl.elem0.loc82_13.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:     %bound_method.loc82_13.6: <bound method> = bound_method %.loc82_13.4, %specific_fn.loc82_13.2 [concrete = constants.%bound_method.6e8]
// CHECK:STDOUT:     %.loc82_13.6: %u1 = acquire_value %.loc82_13.5
// CHECK:STDOUT:     %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc82_13.6(%.loc82_13.4, %.loc82_13.6)
// CHECK:STDOUT:     %.loc82_13.7: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:     %.loc82_13.8: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc82_13.7
// CHECK:STDOUT:     if %.loc82_13.8 br !.loc82_13.1 else br !.loc82_13.2
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc82_13.1:
// CHECK:STDOUT:     %.loc82_13.9: ref @PropagateChoice.%.loc82_13.21 (%.e3a) = class_element_access %.loc82_13.2, element1
// CHECK:STDOUT:     %.loc82_13.10: ref @PropagateChoice.%tuple.type.loc82_13.2 (%tuple.type.79d) = class_element_access %.loc82_13.9, element1
// CHECK:STDOUT:     %tuple.elem0.loc82_13.1: ref @PropagateChoice.%impl.elem1 (%impl.elem1.028) = tuple_access %.loc82_13.10, element0
// CHECK:STDOUT:     %.loc82_13.11: @PropagateChoice.%impl.elem1 (%impl.elem1.028) = acquire_value %tuple.elem0.loc82_13.1
// CHECK:STDOUT:     %Try.facet.loc82_13.1: %Try.type = facet_value constants.%MyResult.923c34.1, (constants.%Try.lookup_impl_witness.79b) [symbolic = %Try.facet.loc82_13.2 (constants.%Try.facet.1bd)]
// CHECK:STDOUT:     %.loc82_13.12: %Try.type = converted constants.%MyResult.923c34.1, %Try.facet.loc82_13.1 [symbolic = %Try.facet.loc82_13.2 (constants.%Try.facet.1bd)]
// CHECK:STDOUT:     %impl.elem3.loc82_13.1: @PropagateChoice.%.loc82_13.22 (%.043) = impl_witness_access constants.%Try.lookup_impl_witness.79b, element3 [symbolic = %impl.elem3.loc82_13.2 (constants.%impl.elem3.750)]
// CHECK:STDOUT:     %specific_impl_fn.loc82_13.2: <specific function> = specific_impl_function %impl.elem3.loc82_13.1, @Try.WithSelf.FromBreak(constants.%Try.facet.1bd) [symbolic = %specific_impl_fn.loc82_13.4 (constants.%specific_impl_fn.99a)]
// CHECK:STDOUT:     %.loc67_21.1: ref @PropagateChoice.%MyResult.loc66_55.1 (%MyResult.923c34.1) = splice_block %return.param {}
// CHECK:STDOUT:     %Try.WithSelf.FromBreak.call: init @PropagateChoice.%MyResult.loc66_55.1 (%MyResult.923c34.1) to %.loc67_21.1 = call %specific_impl_fn.loc82_13.2(%.loc82_13.11)
// CHECK:STDOUT:     %Destroy.facet.loc82_13.1: %Destroy.type = facet_value constants.%ControlFlow.106, (constants.%DestroyImpl.lookup_impl_witness.385, constants.%SubobjectDestroy.lookup_impl_witness.082) [symbolic = %Destroy.facet.loc82_13.5 (constants.%Destroy.facet.523)]
// CHECK:STDOUT:     %.loc82_13.13: %Destroy.type = converted constants.%ControlFlow.106, %Destroy.facet.loc82_13.1 [symbolic = %Destroy.facet.loc82_13.5 (constants.%Destroy.facet.523)]
// CHECK:STDOUT:     %Destroy.facet.loc82_13.2: %Destroy.type = facet_value constants.%ControlFlow.106, (constants.%DestroyImpl.lookup_impl_witness.385, constants.%SubobjectDestroy.lookup_impl_witness.082) [symbolic = %Destroy.facet.loc82_13.5 (constants.%Destroy.facet.523)]
// CHECK:STDOUT:     %.loc82_13.14: %Destroy.type = converted constants.%ControlFlow.106, %Destroy.facet.loc82_13.2 [symbolic = %Destroy.facet.loc82_13.5 (constants.%Destroy.facet.523)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc82_13.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc82_13.2)
// CHECK:STDOUT:     return %Try.WithSelf.FromBreak.call to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT:   !.loc82_13.2:
// CHECK:STDOUT:     %.loc82_13.15: ref @PropagateChoice.%.loc82_13.21 (%.e3a) = class_element_access %.loc82_13.2, element1
// CHECK:STDOUT:     %.loc82_13.16: ref @PropagateChoice.%tuple.type.loc82_13.1 (%tuple.type.d57) = class_element_access %.loc82_13.15, element0
// CHECK:STDOUT:     %tuple.elem0.loc82_13.2: ref @PropagateChoice.%impl.elem0.1 (%impl.elem0.6ba) = tuple_access %.loc82_13.16, element0
// CHECK:STDOUT:     %.loc82_13.17: @PropagateChoice.%impl.elem0.1 (%impl.elem0.6ba) = acquire_value %tuple.elem0.loc82_13.2
// CHECK:STDOUT:     %Discard.specific_fn.loc82_3.1: <specific function> = specific_function %Discard.ref, @Discard(constants.%impl.elem0.6ba) [symbolic = %Discard.specific_fn.loc82_3.2 (constants.%Discard.specific_fn.a90)]
// CHECK:STDOUT:     %Discard.call: init %empty_tuple.type = call %Discard.specific_fn.loc82_3.1(%.loc82_13.17)
// CHECK:STDOUT:     %Destroy.facet.loc82_13.3: %Destroy.type = facet_value constants.%ControlFlow.106, (constants.%DestroyImpl.lookup_impl_witness.385, constants.%SubobjectDestroy.lookup_impl_witness.082) [symbolic = %Destroy.facet.loc82_13.5 (constants.%Destroy.facet.523)]
// CHECK:STDOUT:     %.loc82_13.18: %Destroy.type = converted constants.%ControlFlow.106, %Destroy.facet.loc82_13.3 [symbolic = %Destroy.facet.loc82_13.5 (constants.%Destroy.facet.523)]
// CHECK:STDOUT:     %Destroy.facet.loc82_13.4: %Destroy.type = facet_value constants.%ControlFlow.106, (constants.%DestroyImpl.lookup_impl_witness.385, constants.%SubobjectDestroy.lookup_impl_witness.082) [symbolic = %Destroy.facet.loc82_13.5 (constants.%Destroy.facet.523)]
// CHECK:STDOUT:     %.loc82_13.19: %Destroy.type = converted constants.%ControlFlow.106, %Destroy.facet.loc82_13.4 [symbolic = %Destroy.facet.loc82_13.5 (constants.%Destroy.facet.523)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc82_13.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc82_13.2)
// CHECK:STDOUT:     %MyResult.ref.loc83: %MyResult.type = name_ref MyResult, file.%MyResult.decl [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:     %T.ref.loc83: type = name_ref T, %T.loc66_21.2 [symbolic = %T.loc66_21.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %E.ref.loc83: type = name_ref E, %E.loc66_30.2 [symbolic = %E.loc66_30.1 (constants.%E)]
// CHECK:STDOUT:     %MyResult.loc83: type = class_type @MyResult, @MyResult(constants.%T.d9f, constants.%E) [symbolic = %MyResult.loc66_55.1 (constants.%MyResult.923c34.1)]
// CHECK:STDOUT:     %.loc83: @PropagateChoice.%MyResult.Failure.type (%MyResult.Failure.type.d647c3.1) = specific_constant generated.%MyResult.Failure.decl, @MyResult(constants.%T.d9f, constants.%E) [symbolic = %MyResult.Failure (constants.%MyResult.Failure.279b3f.1)]
// CHECK:STDOUT:     %Failure.ref: @PropagateChoice.%MyResult.Failure.type (%MyResult.Failure.type.d647c3.1) = name_ref Failure, %.loc83 [symbolic = %MyResult.Failure (constants.%MyResult.Failure.279b3f.1)]
// CHECK:STDOUT:     %e.ref: @PropagateChoice.%E.loc66_30.1 (%E) = name_ref e, %e
// CHECK:STDOUT:     %MyResult.Failure.specific_fn.loc83_24.1: <specific function> = specific_function %Failure.ref, @MyResult.Failure(constants.%T.d9f, constants.%E) [symbolic = %MyResult.Failure.specific_fn.loc83_24.2 (constants.%MyResult.Failure.specific_fn)]
// CHECK:STDOUT:     %.loc67_21.2: ref @PropagateChoice.%MyResult.loc66_55.1 (%MyResult.923c34.1) = splice_block %return.param {}
// CHECK:STDOUT:     %MyResult.Failure.call: init @PropagateChoice.%MyResult.loc66_55.1 (%MyResult.923c34.1) to %.loc67_21.2 = call %MyResult.Failure.specific_fn.loc83_24.1(%e.ref)
// CHECK:STDOUT:     return %MyResult.Failure.call to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @WidenedVar(%T.loc90_16.2: type, %E.loc90_25.2: type) {
// CHECK:STDOUT:   %T.patt.loc90_16.2: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc90_16.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:   %T.loc90_16.1: type = symbolic_binding T, 0 [symbolic = %T.loc90_16.1 (constants.%T.d9f)]
// CHECK:STDOUT:   %E.patt.loc90_25.2: %pattern_type.e48 = symbolic_binding_pattern E, 1 [symbolic = %E.patt.loc90_25.2 (constants.%E.patt)]
// CHECK:STDOUT:   %E.loc90_25.1: type = symbolic_binding E, 1 [symbolic = %E.loc90_25.1 (constants.%E)]
// CHECK:STDOUT:   %pattern_type.loc90_34: type = pattern_type %T.loc90_16.1 [symbolic = %pattern_type.loc90_34 (constants.%pattern_type.e6836e.1)]
// CHECK:STDOUT:   %t.param_patt.loc90_34.2: @WidenedVar.%pattern_type.loc90_34 (%pattern_type.e6836e.1) = value_param_pattern [symbolic = %t.param_patt.loc90_34.2 (constants.%t.param_patt.bc8)]
// CHECK:STDOUT:   %t.patt.loc90_34.2: @WidenedVar.%pattern_type.loc90_34 (%pattern_type.e6836e.1) = wrapper_binding_pattern t, %t.param_patt.loc90_34.2 [symbolic = %t.patt.loc90_34.2 (constants.%t.patt.1e6)]
// CHECK:STDOUT:   %pattern_type.loc90_47: type = pattern_type %E.loc90_25.1 [symbolic = %pattern_type.loc90_47 (constants.%pattern_type.984051.1)]
// CHECK:STDOUT:   %e.param_patt.loc90_47.2: @WidenedVar.%pattern_type.loc90_47 (%pattern_type.984051.1) = value_param_pattern [symbolic = %e.param_patt.loc90_47.2 (constants.%e.param_patt.08687b.1)]
// CHECK:STDOUT:   %e.patt.loc90_47.2: @WidenedVar.%pattern_type.loc90_47 (%pattern_type.984051.1) = wrapper_binding_pattern e, %e.param_patt.loc90_47.2 [symbolic = %e.patt.loc90_47.2 (constants.%e.patt.cb6d7d.1)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc90_34: <witness> = require_complete_type %T.loc90_16.1 [symbolic = %require_complete.loc90_34 (constants.%require_complete.4b70cb.1)]
// CHECK:STDOUT:   %require_complete.loc90_47: <witness> = require_complete_type %E.loc90_25.1 [symbolic = %require_complete.loc90_47 (constants.%require_complete.162844.1)]
// CHECK:STDOUT:   %MyResult.loc91_31.2: type = class_type @MyResult, @MyResult(%T.loc90_16.1, %E.loc90_25.1) [symbolic = %MyResult.loc91_31.2 (constants.%MyResult.923c34.1)]
// CHECK:STDOUT:   %require_complete.loc91: <witness> = require_complete_type %MyResult.loc91_31.2 [symbolic = %require_complete.loc91 (constants.%require_complete.f7e565.1)]
// CHECK:STDOUT:   %pattern_type.loc91: type = pattern_type %MyResult.loc91_31.2 [symbolic = %pattern_type.loc91 (constants.%pattern_type.eb627a.1)]
// CHECK:STDOUT:   %mr.patt.loc91_16.2: @WidenedVar.%pattern_type.loc91 (%pattern_type.eb627a.1) = ref_binding_pattern mr [symbolic = %mr.patt.loc91_16.2 (constants.%mr.patt.a7b)]
// CHECK:STDOUT:   %mr.var_patt.loc91_3.2: @WidenedVar.%pattern_type.loc91 (%pattern_type.eb627a.1) = var_pattern %mr.patt.loc91_16.2 [symbolic = %mr.var_patt.loc91_3.2 (constants.%mr.var_patt)]
// CHECK:STDOUT:   %MyResult.Success.type: type = fn_type @MyResult.Success, @MyResult(%T.loc90_16.1, %E.loc90_25.1) [symbolic = %MyResult.Success.type (constants.%MyResult.Success.type.7506fa.1)]
// CHECK:STDOUT:   %MyResult.Success: @WidenedVar.%MyResult.Success.type (%MyResult.Success.type.7506fa.1) = struct_value () [symbolic = %MyResult.Success (constants.%MyResult.Success.38da5a.1)]
// CHECK:STDOUT:   %MyResult.Success.specific_fn.loc91_49.2: <specific function> = specific_function %MyResult.Success, @MyResult.Success(%T.loc90_16.1, %E.loc90_25.1) [symbolic = %MyResult.Success.specific_fn.loc91_49.2 (constants.%MyResult.Success.specific_fn.1690cd.2)]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness: <witness> = lookup_impl_witness %MyResult.loc91_31.2, @DestroyImpl [symbolic = %DestroyImpl.lookup_impl_witness (constants.%DestroyImpl.lookup_impl_witness.142)]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness: <witness> = lookup_impl_witness %MyResult.loc91_31.2, @SubobjectDestroy [symbolic = %SubobjectDestroy.lookup_impl_witness (constants.%SubobjectDestroy.lookup_impl_witness.6d4)]
// CHECK:STDOUT:   %Destroy.facet.loc91_3.3: %Destroy.type = facet_value %MyResult.loc91_31.2, (%DestroyImpl.lookup_impl_witness, %SubobjectDestroy.lookup_impl_witness) [symbolic = %Destroy.facet.loc91_3.3 (constants.%Destroy.facet.33e)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%t.param: @WidenedVar.%T.loc90_16.1 (%T.d9f), %e.param: @WidenedVar.%E.loc90_25.1 (%E)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %mr.var: ref @WidenedVar.%MyResult.loc91_31.2 (%MyResult.923c34.1) = var_storage %mr.var_patt.loc91_3.1
// CHECK:STDOUT:     %MyResult.ref.loc91_35: %MyResult.type = name_ref MyResult, file.%MyResult.decl [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:     %T.ref.loc91_44: type = name_ref T, %T.loc90_16.2 [symbolic = %T.loc90_16.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %E.ref.loc91_47: type = name_ref E, %E.loc90_25.2 [symbolic = %E.loc90_25.1 (constants.%E)]
// CHECK:STDOUT:     %MyResult.loc91_48: type = class_type @MyResult, @MyResult(constants.%T.d9f, constants.%E) [symbolic = %MyResult.loc91_31.2 (constants.%MyResult.923c34.1)]
// CHECK:STDOUT:     %.loc91_49: @WidenedVar.%MyResult.Success.type (%MyResult.Success.type.7506fa.1) = specific_constant generated.%MyResult.Success.decl, @MyResult(constants.%T.d9f, constants.%E) [symbolic = %MyResult.Success (constants.%MyResult.Success.38da5a.1)]
// CHECK:STDOUT:     %Success.ref: @WidenedVar.%MyResult.Success.type (%MyResult.Success.type.7506fa.1) = name_ref Success, %.loc91_49 [symbolic = %MyResult.Success (constants.%MyResult.Success.38da5a.1)]
// CHECK:STDOUT:     %t.ref: @WidenedVar.%T.loc90_16.1 (%T.d9f) = name_ref t, %t
// CHECK:STDOUT:     %MyResult.Success.specific_fn.loc91_49.1: <specific function> = specific_function %Success.ref, @MyResult.Success(constants.%T.d9f, constants.%E) [symbolic = %MyResult.Success.specific_fn.loc91_49.2 (constants.%MyResult.Success.specific_fn.1690cd.2)]
// CHECK:STDOUT:     %.loc91_3.1: ref @WidenedVar.%MyResult.loc91_31.2 (%MyResult.923c34.1) = splice_block %mr.var {}
// CHECK:STDOUT:     %MyResult.Success.call: init @WidenedVar.%MyResult.loc91_31.2 (%MyResult.923c34.1) to %.loc91_3.1 = call %MyResult.Success.specific_fn.loc91_49.1(%t.ref)
// CHECK:STDOUT:     assign %mr.var, %MyResult.Success.call
// CHECK:STDOUT:     %.loc91_31: type = splice_block %MyResult.loc91_31.1 [symbolic = %MyResult.loc91_31.2 (constants.%MyResult.923c34.1)] {
// CHECK:STDOUT:       %MyResult.ref.loc91_18: %MyResult.type = name_ref MyResult, file.%MyResult.decl [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:       %T.ref.loc91_27: type = name_ref T, %T.loc90_16.2 [symbolic = %T.loc90_16.1 (constants.%T.d9f)]
// CHECK:STDOUT:       %E.ref.loc91_30: type = name_ref E, %E.loc90_25.2 [symbolic = %E.loc90_25.1 (constants.%E)]
// CHECK:STDOUT:       %MyResult.loc91_31.1: type = class_type @MyResult, @MyResult(constants.%T.d9f, constants.%E) [symbolic = %MyResult.loc91_31.2 (constants.%MyResult.923c34.1)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %mr: ref @WidenedVar.%MyResult.loc91_31.2 (%MyResult.923c34.1) = wrapper_binding mr, %mr.var
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %mr.patt.loc91_16.1: @WidenedVar.%pattern_type.loc91 (%pattern_type.eb627a.1) = ref_binding_pattern mr [symbolic = %mr.patt.loc91_16.2 (constants.%mr.patt.a7b)]
// CHECK:STDOUT:       %mr.var_patt.loc91_3.1: @WidenedVar.%pattern_type.loc91 (%pattern_type.eb627a.1) = var_pattern %mr.patt.loc91_16.1 [symbolic = %mr.var_patt.loc91_3.2 (constants.%mr.var_patt)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %Destroy.facet.loc91_3.1: %Destroy.type = facet_value constants.%MyResult.923c34.1, (constants.%DestroyImpl.lookup_impl_witness.142, constants.%SubobjectDestroy.lookup_impl_witness.6d4) [symbolic = %Destroy.facet.loc91_3.3 (constants.%Destroy.facet.33e)]
// CHECK:STDOUT:     %.loc91_3.2: %Destroy.type = converted constants.%MyResult.923c34.1, %Destroy.facet.loc91_3.1 [symbolic = %Destroy.facet.loc91_3.3 (constants.%Destroy.facet.33e)]
// CHECK:STDOUT:     %Destroy.facet.loc91_3.2: %Destroy.type = facet_value constants.%MyResult.923c34.1, (constants.%DestroyImpl.lookup_impl_witness.142, constants.%SubobjectDestroy.lookup_impl_witness.6d4) [symbolic = %Destroy.facet.loc91_3.3 (constants.%Destroy.facet.33e)]
// CHECK:STDOUT:     %.loc91_3.3: %Destroy.type = converted constants.%MyResult.923c34.1, %Destroy.facet.loc91_3.2 [symbolic = %Destroy.facet.loc91_3.3 (constants.%Destroy.facet.33e)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%mr.var)
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @WidenedScrutinee(%T.loc101_22.2: type) {
// CHECK:STDOUT:   %T.patt.loc101_22.2: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc101_22.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:   %T.loc101_22.1: type = symbolic_binding T, 0 [symbolic = %T.loc101_22.1 (constants.%T.d9f)]
// CHECK:STDOUT:   %pattern_type.loc101: type = pattern_type %T.loc101_22.1 [symbolic = %pattern_type.loc101 (constants.%pattern_type.e6836e.1)]
// CHECK:STDOUT:   %t.param_patt.loc101_31.2: @WidenedScrutinee.%pattern_type.loc101 (%pattern_type.e6836e.1) = value_param_pattern [symbolic = %t.param_patt.loc101_31.2 (constants.%t.param_patt.bc8)]
// CHECK:STDOUT:   %t.patt.loc101_31.2: @WidenedScrutinee.%pattern_type.loc101 (%pattern_type.e6836e.1) = wrapper_binding_pattern t, %t.param_patt.loc101_31.2 [symbolic = %t.patt.loc101_31.2 (constants.%t.patt.1e6)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc101: <witness> = require_complete_type %T.loc101_22.1 [symbolic = %require_complete.loc101 (constants.%require_complete.4b70cb.1)]
// CHECK:STDOUT:   %MakeMR.specific_fn.loc102_10.2: <specific function> = specific_function constants.%MakeMR, @MakeMR(%T.loc101_22.1, constants.%i32) [symbolic = %MakeMR.specific_fn.loc102_10.2 (constants.%MakeMR.specific_fn)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %v.patt.loc103_20.2: @WidenedScrutinee.%pattern_type.loc101 (%pattern_type.e6836e.1) = value_binding_pattern v [symbolic = %v.patt.loc103_20.2 (constants.%v.patt.261)]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%T.loc101_22.1) [symbolic = %tuple.type (constants.%tuple.type.54b232.1)]
// CHECK:STDOUT:   %pattern_type.loc103: type = pattern_type %tuple.type [symbolic = %pattern_type.loc103 (constants.%pattern_type.dec)]
// CHECK:STDOUT:   %.loc103_20.2: @WidenedScrutinee.%pattern_type.loc103 (%pattern_type.dec) = tuple_pattern (%v.patt.loc103_20.2) [symbolic = %.loc103_20.2 (constants.%.86c)]
// CHECK:STDOUT:   %.loc103_25.10: type = custom_layout_type {size=0, align=0, .Success@0: @WidenedScrutinee.%tuple.type (%tuple.type.54b232.1), .Failure@0: %tuple.type.294} [symbolic = %.loc103_25.10 (constants.%.890)]
// CHECK:STDOUT:   %Discard.specific_fn.loc104_7.2: <specific function> = specific_function constants.%Discard, @Discard(%T.loc101_22.1) [symbolic = %Discard.specific_fn.loc104_7.2 (constants.%Discard.specific_fn.c86)]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness: <witness> = lookup_impl_witness %MyResult, @DestroyImpl [symbolic = %DestroyImpl.lookup_impl_witness (constants.%DestroyImpl.lookup_impl_witness.0e7)]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness: <witness> = lookup_impl_witness %MyResult, @SubobjectDestroy [symbolic = %SubobjectDestroy.lookup_impl_witness (constants.%SubobjectDestroy.lookup_impl_witness.f34)]
// CHECK:STDOUT:   %Destroy.facet.loc102_26.7: %Destroy.type = facet_value %MyResult, (%DestroyImpl.lookup_impl_witness, %SubobjectDestroy.lookup_impl_witness) [symbolic = %Destroy.facet.loc102_26.7 (constants.%Destroy.facet.adb)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%t.param: @WidenedScrutinee.%T.loc101_22.1 (%T.d9f)) -> out %return.param: %i32 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %MakeMR.ref: %MakeMR.type = name_ref MakeMR, file.%MakeMR.decl [concrete = constants.%MakeMR]
// CHECK:STDOUT:     %T.ref.loc102: type = name_ref T, %T.loc101_22.2 [symbolic = %T.loc101_22.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %i32.loc102: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %t.ref: @WidenedScrutinee.%T.loc101_22.1 (%T.d9f) = name_ref t, %t
// CHECK:STDOUT:     %MakeMR.specific_fn.loc102_10.1: <specific function> = specific_function %MakeMR.ref, @MakeMR(constants.%T.d9f, constants.%i32) [symbolic = %MakeMR.specific_fn.loc102_10.2 (constants.%MakeMR.specific_fn)]
// CHECK:STDOUT:     %.loc102_26.1: ref @WidenedScrutinee.%MyResult (%MyResult.c78) = temporary_storage
// CHECK:STDOUT:     %MakeMR.call: init @WidenedScrutinee.%MyResult (%MyResult.c78) to %.loc102_26.1 = call %MakeMR.specific_fn.loc102_10.1(%t.ref)
// CHECK:STDOUT:     %.loc102_26.2: ref @WidenedScrutinee.%MyResult (%MyResult.c78) = temporary %.loc102_26.1, %MakeMR.call
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %v.patt.loc103_20.1: @WidenedScrutinee.%pattern_type.loc101 (%pattern_type.e6836e.1) = value_binding_pattern v [symbolic = %v.patt.loc103_20.2 (constants.%v.patt.261)]
// CHECK:STDOUT:       %.loc103_20.1: @WidenedScrutinee.%pattern_type.loc103 (%pattern_type.dec) = tuple_pattern (%v.patt.loc103_20.1) [symbolic = %.loc103_20.2 (constants.%.86c)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:     %impl.elem0.loc103_25.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:     %bound_method.loc103_25.1: <bound method> = bound_method %int_0, %impl.elem0.loc103_25.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.43a]
// CHECK:STDOUT:     %specific_fn.loc103_25.1: <specific function> = specific_function %impl.elem0.loc103_25.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:     %bound_method.loc103_25.2: <bound method> = bound_method %int_0, %specific_fn.loc103_25.1 [concrete = constants.%bound_method.ba0]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc103: init %u1 = call %bound_method.loc103_25.2(%int_0) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:     %.loc103_25.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc103 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:     %.loc103_25.2: %u1 = converted %int_0, %.loc103_25.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:     %.loc103_25.3: ref %u1 = class_element_access %.loc102_26.2, element0
// CHECK:STDOUT:     %impl.elem0.loc103_25.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:     %bound_method.loc103_25.3: <bound method> = bound_method %.loc103_25.2, %impl.elem0.loc103_25.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.fd1]
// CHECK:STDOUT:     %specific_fn.loc103_25.2: <specific function> = specific_function %impl.elem0.loc103_25.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:     %bound_method.loc103_25.4: <bound method> = bound_method %.loc103_25.2, %specific_fn.loc103_25.2 [concrete = constants.%bound_method.c5d]
// CHECK:STDOUT:     %.loc103_25.4: %u1 = acquire_value %.loc103_25.3
// CHECK:STDOUT:     %UInt.as.EqWith.impl.Equal.call.loc103: init bool = call %bound_method.loc103_25.4(%.loc103_25.2, %.loc103_25.4)
// CHECK:STDOUT:     %.loc103_25.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc103
// CHECK:STDOUT:     %.loc103_25.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc103, %.loc103_25.5
// CHECK:STDOUT:     if %.loc103_25.6 br !match.case.then.loc103 else br !match.case.else.loc103
// CHECK:STDOUT:
// CHECK:STDOUT:   !match.case.then.loc103:
// CHECK:STDOUT:     %.loc103_25.7: ref @WidenedScrutinee.%.loc103_25.10 (%.890) = class_element_access %.loc102_26.2, element1
// CHECK:STDOUT:     %.loc103_25.8: ref @WidenedScrutinee.%tuple.type (%tuple.type.54b232.1) = class_element_access %.loc103_25.7, element0
// CHECK:STDOUT:     %tuple.elem0.loc103: ref @WidenedScrutinee.%T.loc101_22.1 (%T.d9f) = tuple_access %.loc103_25.8, element0
// CHECK:STDOUT:     %.loc103_25.9: @WidenedScrutinee.%T.loc101_22.1 (%T.d9f) = acquire_value %tuple.elem0.loc103
// CHECK:STDOUT:     %T.ref.loc103: type = name_ref T, %T.loc101_22.2 [symbolic = %T.loc101_22.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %v: @WidenedScrutinee.%T.loc101_22.1 (%T.d9f) = wrapper_binding v, %.loc103_25.9
// CHECK:STDOUT:     %Discard.ref: %Discard.type = name_ref Discard, file.%Discard.decl [concrete = constants.%Discard]
// CHECK:STDOUT:     %v.ref: @WidenedScrutinee.%T.loc101_22.1 (%T.d9f) = name_ref v, %v
// CHECK:STDOUT:     %Discard.specific_fn.loc104_7.1: <specific function> = specific_function %Discard.ref, @Discard(constants.%T.d9f) [symbolic = %Discard.specific_fn.loc104_7.2 (constants.%Discard.specific_fn.c86)]
// CHECK:STDOUT:     %Discard.call: init %empty_tuple.type = call %Discard.specific_fn.loc104_7.1(%v.ref)
// CHECK:STDOUT:     %int_1.loc105: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:     %impl.elem0.loc105: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:     %bound_method.loc105_15.1: <bound method> = bound_method %int_1.loc105, %impl.elem0.loc105 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21]
// CHECK:STDOUT:     %specific_fn.loc105: <specific function> = specific_function %impl.elem0.loc105, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:     %bound_method.loc105_15.2: <bound method> = bound_method %int_1.loc105, %specific_fn.loc105 [concrete = constants.%bound_method.121]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc105: init %i32 = call %bound_method.loc105_15.2(%int_1.loc105) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:     %.loc105: init %i32 = converted %int_1.loc105, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc105 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:     %Destroy.facet.loc102_26.1: %Destroy.type = facet_value constants.%MyResult.c78, (constants.%DestroyImpl.lookup_impl_witness.0e7, constants.%SubobjectDestroy.lookup_impl_witness.f34) [symbolic = %Destroy.facet.loc102_26.7 (constants.%Destroy.facet.adb)]
// CHECK:STDOUT:     %.loc102_26.3: %Destroy.type = converted constants.%MyResult.c78, %Destroy.facet.loc102_26.1 [symbolic = %Destroy.facet.loc102_26.7 (constants.%Destroy.facet.adb)]
// CHECK:STDOUT:     %Destroy.facet.loc102_26.2: %Destroy.type = facet_value constants.%MyResult.c78, (constants.%DestroyImpl.lookup_impl_witness.0e7, constants.%SubobjectDestroy.lookup_impl_witness.f34) [symbolic = %Destroy.facet.loc102_26.7 (constants.%Destroy.facet.adb)]
// CHECK:STDOUT:     %.loc102_26.4: %Destroy.type = converted constants.%MyResult.c78, %Destroy.facet.loc102_26.2 [symbolic = %Destroy.facet.loc102_26.7 (constants.%Destroy.facet.adb)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc102_26.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc102_26.2)
// CHECK:STDOUT:     return %.loc105
// CHECK:STDOUT:
// CHECK:STDOUT:   !match.case.else.loc103:
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %e.patt: %pattern_type.d94 = value_binding_pattern e [concrete = constants.%e.patt.aa8]
// CHECK:STDOUT:       %.loc107_20: %pattern_type.6e0 = tuple_pattern (%e.patt) [concrete = constants.%.12f]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %int_1.loc107: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:     %impl.elem0.loc107_27.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:     %bound_method.loc107_27.1: <bound method> = bound_method %int_1.loc107, %impl.elem0.loc107_27.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f]
// CHECK:STDOUT:     %specific_fn.loc107_27.1: <specific function> = specific_function %impl.elem0.loc107_27.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:     %bound_method.loc107_27.2: <bound method> = bound_method %int_1.loc107, %specific_fn.loc107_27.1 [concrete = constants.%bound_method.86b]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc107: init %u1 = call %bound_method.loc107_27.2(%int_1.loc107) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc107_27.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc107 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc107_27.2: %u1 = converted %int_1.loc107, %.loc107_27.1 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc107_27.3: ref %u1 = class_element_access %.loc102_26.2, element0
// CHECK:STDOUT:     %impl.elem0.loc107_27.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:     %bound_method.loc107_27.3: <bound method> = bound_method %.loc107_27.2, %impl.elem0.loc107_27.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.aad]
// CHECK:STDOUT:     %specific_fn.loc107_27.2: <specific function> = specific_function %impl.elem0.loc107_27.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:     %bound_method.loc107_27.4: <bound method> = bound_method %.loc107_27.2, %specific_fn.loc107_27.2 [concrete = constants.%bound_method.6e8]
// CHECK:STDOUT:     %.loc107_27.4: %u1 = acquire_value %.loc107_27.3
// CHECK:STDOUT:     %UInt.as.EqWith.impl.Equal.call.loc107: init bool = call %bound_method.loc107_27.4(%.loc107_27.2, %.loc107_27.4)
// CHECK:STDOUT:     %.loc107_27.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc107
// CHECK:STDOUT:     %.loc107_27.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc107, %.loc107_27.5
// CHECK:STDOUT:     if %.loc107_27.6 br !match.case.then.loc107 else br !match.case.else.loc107
// CHECK:STDOUT:
// CHECK:STDOUT:   !match.case.then.loc107:
// CHECK:STDOUT:     %.loc107_27.7: ref @WidenedScrutinee.%.loc103_25.10 (%.890) = class_element_access %.loc102_26.2, element1
// CHECK:STDOUT:     %.loc107_27.8: ref %tuple.type.294 = class_element_access %.loc107_27.7, element1
// CHECK:STDOUT:     %tuple.elem0.loc107: ref %i32 = tuple_access %.loc107_27.8, element0
// CHECK:STDOUT:     %.loc107_27.9: %i32 = acquire_value %tuple.elem0.loc107
// CHECK:STDOUT:     %i32.loc107: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %e: %i32 = wrapper_binding e, %.loc107_27.9
// CHECK:STDOUT:     %e.ref: %i32 = name_ref e, %e
// CHECK:STDOUT:     %impl.elem0.loc107_39: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:     %bound_method.loc107_39.1: <bound method> = bound_method %e.ref, %impl.elem0.loc107_39
// CHECK:STDOUT:     %specific_fn.loc107_39: <specific function> = specific_function %impl.elem0.loc107_39, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:     %bound_method.loc107_39.2: <bound method> = bound_method %e.ref, %specific_fn.loc107_39
// CHECK:STDOUT:     %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc107_39.2(%e.ref)
// CHECK:STDOUT:     %Destroy.facet.loc102_26.3: %Destroy.type = facet_value constants.%MyResult.c78, (constants.%DestroyImpl.lookup_impl_witness.0e7, constants.%SubobjectDestroy.lookup_impl_witness.f34) [symbolic = %Destroy.facet.loc102_26.7 (constants.%Destroy.facet.adb)]
// CHECK:STDOUT:     %.loc102_26.5: %Destroy.type = converted constants.%MyResult.c78, %Destroy.facet.loc102_26.3 [symbolic = %Destroy.facet.loc102_26.7 (constants.%Destroy.facet.adb)]
// CHECK:STDOUT:     %Destroy.facet.loc102_26.4: %Destroy.type = facet_value constants.%MyResult.c78, (constants.%DestroyImpl.lookup_impl_witness.0e7, constants.%SubobjectDestroy.lookup_impl_witness.f34) [symbolic = %Destroy.facet.loc102_26.7 (constants.%Destroy.facet.adb)]
// CHECK:STDOUT:     %.loc102_26.6: %Destroy.type = converted constants.%MyResult.c78, %Destroy.facet.loc102_26.4 [symbolic = %Destroy.facet.loc102_26.7 (constants.%Destroy.facet.adb)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc102_26.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc102_26.2)
// CHECK:STDOUT:     return %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:
// CHECK:STDOUT:   !match.case.else.loc107:
// CHECK:STDOUT:     br !match.done
// CHECK:STDOUT:
// CHECK:STDOUT:   !match.done:
// CHECK:STDOUT:     %Destroy.facet.loc102_26.5: %Destroy.type = facet_value constants.%MyResult.c78, (constants.%DestroyImpl.lookup_impl_witness.0e7, constants.%SubobjectDestroy.lookup_impl_witness.f34) [symbolic = %Destroy.facet.loc102_26.7 (constants.%Destroy.facet.adb)]
// CHECK:STDOUT:     %.loc102_26.7: %Destroy.type = converted constants.%MyResult.c78, %Destroy.facet.loc102_26.5 [symbolic = %Destroy.facet.loc102_26.7 (constants.%Destroy.facet.adb)]
// CHECK:STDOUT:     %Destroy.facet.loc102_26.6: %Destroy.type = facet_value constants.%MyResult.c78, (constants.%DestroyImpl.lookup_impl_witness.0e7, constants.%SubobjectDestroy.lookup_impl_witness.f34) [symbolic = %Destroy.facet.loc102_26.7 (constants.%Destroy.facet.adb)]
// CHECK:STDOUT:     %.loc102_26.8: %Destroy.type = converted constants.%MyResult.c78, %Destroy.facet.loc102_26.6 [symbolic = %Destroy.facet.loc102_26.7 (constants.%Destroy.facet.adb)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc102_26.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%.loc102_26.2)
// CHECK:STDOUT:     %int_1.loc111: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:     %impl.elem1: %.325 = impl_witness_access constants.%Negate.impl_witness, element1 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:     %bound_method.loc111_10: <bound method> = bound_method %int_1.loc111, %impl.elem1 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op.bound]
// CHECK:STDOUT:     %Core.IntLiteral.as.Negate.impl.Op.call: init Core.IntLiteral = call %bound_method.loc111_10(%int_1.loc111) [concrete = constants.%int_-1.638]
// CHECK:STDOUT:     %impl.elem0.loc111: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:     %bound_method.loc111_12.1: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call, %impl.elem0.loc111 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.0c3]
// CHECK:STDOUT:     %specific_fn.loc111: <specific function> = specific_function %impl.elem0.loc111, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:     %bound_method.loc111_12.2: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call, %specific_fn.loc111 [concrete = constants.%bound_method.8ca]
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
// CHECK:STDOUT:   %pattern_type.loc58 => constants.%pattern_type.e8f
// CHECK:STDOUT:   %r.param_patt.loc58_55.2 => constants.%r.param_patt
// CHECK:STDOUT:   %r.patt.loc58_55.2 => constants.%r.patt
// CHECK:STDOUT:   %.loc58_63.3 => constants.%.e7a
// CHECK:STDOUT:   %return.param_patt.loc58_63.2 => constants.%return.param_patt.bd1
// CHECK:STDOUT:   %return.patt.loc58_60.2 => constants.%return.patt.133
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @PropagateChoice(constants.%T.d9f, constants.%E) {
// CHECK:STDOUT:   %T.patt.loc66_21.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc66_21.1 => constants.%T.d9f
// CHECK:STDOUT:   %E.patt.loc66_30.2 => constants.%E.patt
// CHECK:STDOUT:   %E.loc66_30.1 => constants.%E
// CHECK:STDOUT:   %MyResult.loc66_55.1 => constants.%MyResult.923c34.1
// CHECK:STDOUT:   %pattern_type.loc66_40 => constants.%pattern_type.eb627a.1
// CHECK:STDOUT:   %mr.param_patt.loc66_40.2 => constants.%mr.param_patt
// CHECK:STDOUT:   %mr.patt.loc66_40.2 => constants.%mr.patt.622
// CHECK:STDOUT:   %pattern_type.loc66_59 => constants.%pattern_type.984051.1
// CHECK:STDOUT:   %e.param_patt.loc66_59.2 => constants.%e.param_patt.08687b.1
// CHECK:STDOUT:   %e.patt.loc66_59.2 => constants.%e.patt.cb6d7d.1
// CHECK:STDOUT:   %.loc67_21.3 => constants.%.6248b5.1
// CHECK:STDOUT:   %return.param_patt.loc67_21.2 => constants.%return.param_patt.1dd0eb.1
// CHECK:STDOUT:   %return.patt.loc67_5.2 => constants.%return.patt.0464b7.1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @WidenedVar(constants.%T.d9f, constants.%E) {
// CHECK:STDOUT:   %T.patt.loc90_16.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc90_16.1 => constants.%T.d9f
// CHECK:STDOUT:   %E.patt.loc90_25.2 => constants.%E.patt
// CHECK:STDOUT:   %E.loc90_25.1 => constants.%E
// CHECK:STDOUT:   %pattern_type.loc90_34 => constants.%pattern_type.e6836e.1
// CHECK:STDOUT:   %t.param_patt.loc90_34.2 => constants.%t.param_patt.bc8
// CHECK:STDOUT:   %t.patt.loc90_34.2 => constants.%t.patt.1e6
// CHECK:STDOUT:   %pattern_type.loc90_47 => constants.%pattern_type.984051.1
// CHECK:STDOUT:   %e.param_patt.loc90_47.2 => constants.%e.param_patt.08687b.1
// CHECK:STDOUT:   %e.patt.loc90_47.2 => constants.%e.patt.cb6d7d.1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @WidenedScrutinee(constants.%T.d9f) {
// CHECK:STDOUT:   %T.patt.loc101_22.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc101_22.1 => constants.%T.d9f
// CHECK:STDOUT:   %pattern_type.loc101 => constants.%pattern_type.e6836e.1
// CHECK:STDOUT:   %t.param_patt.loc101_31.2 => constants.%t.param_patt.bc8
// CHECK:STDOUT:   %t.patt.loc101_31.2 => constants.%t.patt.1e6
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- convert.carbon = $convert
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %E: type = symbolic_binding E, 1 [symbolic]
// CHECK:STDOUT:   %MyResult.type: type = parameterized_class_name_type @MyResult [concrete]
// CHECK:STDOUT:   %MyResult.generic: %MyResult.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %MyResult.Success.type.750: type = fn_type @MyResult.Success, @MyResult(%T.d9f, %E) [symbolic]
// CHECK:STDOUT:   %MyResult.Success.38d: %MyResult.Success.type.750 = struct_value () [symbolic]
// CHECK:STDOUT:   %u1.builtin: type = int_type unsigned, %int_1.5b8 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.aa2: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %To.586: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%To.586) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.bab: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.7d7, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.f70: %ImplicitAs.type.aa2 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.bab) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.d2c: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.f70) [concrete]
// CHECK:STDOUT:   %.771: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.d2c, %ImplicitAs.facet.f70 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.b55: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.b55 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5 [concrete]
// CHECK:STDOUT:   %bound_method.86b: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264 [concrete]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %Try.type: type = facet_type <@Try> [concrete]
// CHECK:STDOUT:   %EqWith.type.ddb: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.002: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.b90(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.65a: %UInt.as.EqWith.impl.Equal.type.002 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.356: <witness> = impl_witness imports.%EqWith.impl_witness_table.fe4, @UInt.as.EqWith.impl.b90(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.a57: %EqWith.type.ddb = facet_value %u1, (%EqWith.impl_witness.356) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.ed9: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.a57) [concrete]
// CHECK:STDOUT:   %.b6b: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.ed9, %EqWith.facet.a57 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.9d7: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.b90(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.310: %UInt.as.EqWith.impl.Equal.type.9d7 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.c9f: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.310, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.aad: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.310 [concrete]
// CHECK:STDOUT:   %bound_method.6e8: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.c9f [concrete]
// CHECK:STDOUT:   %ErrA: type = class_type @ErrA [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %ErrB: type = class_type @ErrB [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.ed2: type = facet_type <@ImplicitAs, @ImplicitAs(%ErrB)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.7c8: <witness> = impl_witness @ErrA.as.ImplicitAs.impl.%ImplicitAs.impl_witness_table [concrete]
// CHECK:STDOUT:   %ErrA.as.ImplicitAs.impl.Convert.type: type = fn_type @ErrA.as.ImplicitAs.impl.Convert [concrete]
// CHECK:STDOUT:   %ErrA.as.ImplicitAs.impl.Convert: %ErrA.as.ImplicitAs.impl.Convert.type = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.eeb: %ImplicitAs.type.ed2 = facet_value %ErrA, (%ImplicitAs.impl_witness.7c8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.35f: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%ErrB, %ImplicitAs.facet.eeb) [concrete]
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
// CHECK:STDOUT:   %MyResult.Success.type.6d2: type = fn_type @MyResult.Success, @MyResult(%i32, %ErrB) [concrete]
// CHECK:STDOUT:   %MyResult.Success.ca4: %MyResult.Success.type.6d2 = struct_value () [concrete]
// CHECK:STDOUT:   %v.patt.1f6: %pattern_type.d94 = ref_binding_pattern v [concrete]
// CHECK:STDOUT:   %v.var_patt: %pattern_type.d94 = var_pattern %v.patt.1f6 [concrete]
// CHECK:STDOUT:   %Try.impl_witness.014: <witness> = impl_witness @MyResult.as.Try.impl.%Try.impl_witness_table, @MyResult.as.Try.impl(%i32, %ErrB) [concrete]
// CHECK:STDOUT:   %Try.impl_witness.706: <witness> = impl_witness @MyResult.as.Try.impl.%Try.impl_witness_table, @MyResult.as.Try.impl(%i32, %ErrA) [concrete]
// CHECK:STDOUT:   %Try.facet.dc3: %Try.type = facet_value %MyResult.762, (%Try.impl_witness.706) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.055: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet.dc3) [concrete]
// CHECK:STDOUT:   %.6f0: type = fn_type_with_self_type %Try.WithSelf.Branch.type.055, %Try.facet.dc3 [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.type.4aa: type = fn_type @MyResult.as.Try.impl.Branch, @MyResult.as.Try.impl(%i32, %ErrA) [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.a5e: %MyResult.as.Try.impl.Branch.type.4aa = struct_value () [concrete]
// CHECK:STDOUT:   %ControlFlow.0ce: type = class_type @ControlFlow, @ControlFlow(%i32, %ErrA) [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.specific_fn: <specific function> = specific_function %MyResult.as.Try.impl.Branch.a5e, @MyResult.as.Try.impl.Branch(%i32, %ErrA) [concrete]
// CHECK:STDOUT:   %.3a6: type = custom_layout_type {size=4, align=4, .Continue@0: %tuple.type.294, .Break@0: %tuple.type.bb7} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.630: type = struct_type {.discriminant: %u1, .payload: %.3a6} [concrete]
// CHECK:STDOUT:   %Try.facet.593: %Try.type = facet_value %MyResult.a91, (%Try.impl_witness.014) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type.012: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Try.facet.593) [concrete]
// CHECK:STDOUT:   %.ef3: type = fn_type_with_self_type %Try.WithSelf.FromBreak.type.012, %Try.facet.593 [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.type.861: type = fn_type @MyResult.as.Try.impl.FromBreak, @MyResult.as.Try.impl(%i32, %ErrB) [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.680: %MyResult.as.Try.impl.FromBreak.type.861 = struct_value () [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.specific_fn: <specific function> = specific_function %MyResult.as.Try.impl.FromBreak.680, @MyResult.as.Try.impl.FromBreak(%i32, %ErrB) [concrete]
// CHECK:STDOUT:   %.7ca: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.35f, %ImplicitAs.facet.eeb [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.b73: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.40d: %Int.as.Copy.impl.Op.type.b73 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.2b9: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.35a: %Copy.type = facet_value %i32, (%Copy.impl_witness.2b9) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.0a9: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.35a) [concrete]
// CHECK:STDOUT:   %.14c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.0a9, %Copy.facet.35a [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.54f: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.429: %Int.as.Copy.impl.Op.type.54f = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.429, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %MyResult.Success.specific_fn.7e4: <specific function> = specific_function %MyResult.Success.ca4, @MyResult.Success(%i32, %ErrB) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.dae: @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.7d7 = impl_witness_table (%Core.import_ref.dae), @Core.IntLiteral.as.ImplicitAs.impl.4c8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.ebc: @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.002) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.65a)]
// CHECK:STDOUT:   %Core.import_ref.ee1 = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.fe4 = impl_witness_table (%Core.import_ref.ebc, %Core.import_ref.ee1), @UInt.as.EqWith.impl.b90 [concrete]
// CHECK:STDOUT:   %Core.import_ref.ffdb: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffdb), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generated {
// CHECK:STDOUT:   %MyResult.Success.decl: @MyResult.%MyResult.Success.type (%MyResult.Success.type.750) = fn_decl @MyResult.Success [symbolic = @MyResult.%MyResult.Success (constants.%MyResult.Success.38d)] {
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
// CHECK:STDOUT:   %impl.elem2: %.6f0 = impl_witness_access constants.%Try.impl_witness.706, element2 [concrete = constants.%MyResult.as.Try.impl.Branch.a5e]
// CHECK:STDOUT:   %bound_method.loc62_24.1: <bound method> = bound_method %.loc62_23.2, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc62_24.1: <specific function> = specific_function %impl.elem2, @MyResult.as.Try.impl.Branch(constants.%i32, constants.%ErrA) [concrete = constants.%MyResult.as.Try.impl.Branch.specific_fn]
// CHECK:STDOUT:   %bound_method.loc62_24.2: <bound method> = bound_method %.loc62_23.2, %specific_fn.loc62_24.1
// CHECK:STDOUT:   %.loc62_24.1: ref %ControlFlow.0ce = temporary_storage
// CHECK:STDOUT:   %.loc62_23.3: %MyResult.762 = acquire_value %.loc62_23.2
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.call: init %ControlFlow.0ce to %.loc62_24.1 = call %bound_method.loc62_24.2(%.loc62_23.3)
// CHECK:STDOUT:   %.loc62_24.2: ref %ControlFlow.0ce = temporary %.loc62_24.1, %MyResult.as.Try.impl.Branch.call
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc62_24.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc62_24.3: <bound method> = bound_method %int_1, %impl.elem0.loc62_24.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f]
// CHECK:STDOUT:   %specific_fn.loc62_24.2: <specific function> = specific_function %impl.elem0.loc62_24.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc62_24.4: <bound method> = bound_method %int_1, %specific_fn.loc62_24.2 [concrete = constants.%bound_method.86b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u1 = call %bound_method.loc62_24.4(%int_1) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc62_24.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc62_24.4: %u1 = converted %int_1, %.loc62_24.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc62_24.5: ref %u1 = class_element_access %.loc62_24.2, element0
// CHECK:STDOUT:   %impl.elem0.loc62_24.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc62_24.5: <bound method> = bound_method %.loc62_24.4, %impl.elem0.loc62_24.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.aad]
// CHECK:STDOUT:   %specific_fn.loc62_24.3: <specific function> = specific_function %impl.elem0.loc62_24.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc62_24.6: <bound method> = bound_method %.loc62_24.4, %specific_fn.loc62_24.3 [concrete = constants.%bound_method.6e8]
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
// CHECK:STDOUT:   %Try.facet: %Try.type = facet_value constants.%MyResult.a91, (constants.%Try.impl_witness.014) [concrete = constants.%Try.facet.593]
// CHECK:STDOUT:   %.loc62_24.12: %Try.type = converted constants.%MyResult.a91, %Try.facet [concrete = constants.%Try.facet.593]
// CHECK:STDOUT:   %impl.elem3: %.ef3 = impl_witness_access constants.%Try.impl_witness.014, element3 [concrete = constants.%MyResult.as.Try.impl.FromBreak.680]
// CHECK:STDOUT:   %specific_fn.loc62_24.4: <specific function> = specific_function %impl.elem3, @MyResult.as.Try.impl.FromBreak(constants.%i32, constants.%ErrB) [concrete = constants.%MyResult.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   %.loc61_39.1: ref %MyResult.a91 = splice_block %return.param {}
// CHECK:STDOUT:   %impl.elem0.loc62_24.3: %.7ca = impl_witness_access constants.%ImplicitAs.impl_witness.7c8, element0 [concrete = constants.%ErrA.as.ImplicitAs.impl.Convert]
// CHECK:STDOUT:   %bound_method.loc62_24.7: <bound method> = bound_method %.loc62_24.11, %impl.elem0.loc62_24.3
// CHECK:STDOUT:   %ErrA.as.ImplicitAs.impl.Convert.call: init %ErrB = call %bound_method.loc62_24.7(%.loc62_24.11)
// CHECK:STDOUT:   %.loc62_24.13: %ErrB = value_of_initializer %ErrA.as.ImplicitAs.impl.Convert.call
// CHECK:STDOUT:   %.loc62_24.14: %ErrB = converted %.loc62_24.11, %.loc62_24.13
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.call: init %MyResult.a91 to %.loc61_39.1 = call %specific_fn.loc62_24.4(%.loc62_24.14)
// CHECK:STDOUT:   return %MyResult.as.Try.impl.FromBreak.call to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc62_24.2:
// CHECK:STDOUT:   %.loc62_24.15: ref %.3a6 = class_element_access %.loc62_24.2, element1
// CHECK:STDOUT:   %.loc62_24.16: ref %tuple.type.294 = class_element_access %.loc62_24.15, element0
// CHECK:STDOUT:   %tuple.elem0.loc62_24.2: ref %i32 = tuple_access %.loc62_24.16, element0
// CHECK:STDOUT:   %.loc62_24.17: %i32 = acquire_value %tuple.elem0.loc62_24.2
// CHECK:STDOUT:   %impl.elem0.loc62_24.4: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:   %bound_method.loc62_24.8: <bound method> = bound_method %.loc62_24.17, %impl.elem0.loc62_24.4
// CHECK:STDOUT:   %specific_fn.loc62_24.5: <specific function> = specific_function %impl.elem0.loc62_24.4, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc62_24.9: <bound method> = bound_method %.loc62_24.17, %specific_fn.loc62_24.5
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc62_24.9(%.loc62_24.17)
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
// CHECK:STDOUT:   %.loc63_29: %MyResult.Success.type.6d2 = specific_constant generated.%MyResult.Success.decl, @MyResult(constants.%i32, constants.%ErrB) [concrete = constants.%MyResult.Success.ca4]
// CHECK:STDOUT:   %Success.ref: %MyResult.Success.type.6d2 = name_ref Success, %.loc63_29 [concrete = constants.%MyResult.Success.ca4]
// CHECK:STDOUT:   %v.ref: ref %i32 = name_ref v, %v
// CHECK:STDOUT:   %MyResult.Success.specific_fn: <specific function> = specific_function %Success.ref, @MyResult.Success(constants.%i32, constants.%ErrB) [concrete = constants.%MyResult.Success.specific_fn.7e4]
// CHECK:STDOUT:   %.loc61_39.2: ref %MyResult.a91 = splice_block %return.param {}
// CHECK:STDOUT:   %.loc63_38: %i32 = acquire_value %v.ref
// CHECK:STDOUT:   %MyResult.Success.call: init %MyResult.a91 to %.loc61_39.2 = call %MyResult.Success.specific_fn(%.loc63_38)
// CHECK:STDOUT:   return %MyResult.Success.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc62_24.1(%self.param: ref %u1.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc62_24.2(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc62_24.3(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc62_24.4(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc62_24.5(%self.param: ref %tuple.type.294) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc62_24.6(%self.param: ref %ErrA) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc62_24.7(%self.param: ref %tuple.type.bb7) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc62_24.8(%self.param: ref %.3a6) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc62_24.9(%self.param: ref %struct_type.discriminant.payload.630) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc62_24.10(%self.param: ref %ControlFlow.0ce) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc62_23.1(%self.param: ref %.f8d) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc62_23.2(%self.param: ref %struct_type.discriminant.payload.5f4) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc62_23.3(%self.param: ref %MyResult.762) = "no_op";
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
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.2ae: type = fn_type @Copy.WithSelf.Op.2 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.5ce: %Copy.WithSelf.Op.type.2ae = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.579: <witness> = custom_witness (%Copy.WithSelf.Op.5ce), @Copy [concrete]
// CHECK:STDOUT:   %Copy.facet.06e: %Copy.type = facet_value %MyResult.0b0, (%custom_witness.579) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.530: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.06e) [concrete]
// CHECK:STDOUT:   %.44a: type = fn_type_with_self_type %Copy.WithSelf.Op.type.530, %Copy.facet.06e [concrete]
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
// CHECK:STDOUT:   %impl.elem0: %.44a = impl_witness_access constants.%custom_witness.579, element0 [concrete = constants.%Copy.WithSelf.Op.5ce]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %r.ref, %impl.elem0
// CHECK:STDOUT:   %.loc19_59.1: ref %MyResult.0b0 = splice_block %return.param {}
// CHECK:STDOUT:   %Copy.WithSelf.Op.call: init %MyResult.0b0 to %.loc19_59.1 = call %bound_method(%r.ref)
// CHECK:STDOUT:   return %Copy.WithSelf.Op.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- operand_with_destructor.carbon = $operand_with_destructor
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %MyResult: type = class_type @MyResult [concrete]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Int.f670f2.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %n.param_patt: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %n.patt: %pattern_type.d94 = wrapper_binding_pattern n, %n.param_patt [concrete]
// CHECK:STDOUT:   %.44a: Core.Form = init_form %MyResult [concrete]
// CHECK:STDOUT:   %pattern_type.a47: type = pattern_type %MyResult [concrete]
// CHECK:STDOUT:   %return.param_patt.d73: %pattern_type.a47 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.0ce: %pattern_type.a47 = return_slot_pattern %return.param_patt.d73, %MyResult [concrete]
// CHECK:STDOUT:   %MyResult.Make.type: type = fn_type @MyResult.Make [concrete]
// CHECK:STDOUT:   %MyResult.Make: %MyResult.Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.2f1: <witness> = impl_witness @MyResult.as.DestroyImpl.impl.%DestroyImpl.impl_witness_table [concrete]
// CHECK:STDOUT:   %struct_type.ok.n: type = struct_type {.ok: bool, .n: %i32} [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %OrderedWith.type.d71: type = facet_type <@OrderedWith, @OrderedWith(Core.IntLiteral)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.7163d0.1: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.f670f2.1)> [symbolic]
// CHECK:STDOUT:   %T.51d: %ImplicitAs.type.7163d0.1 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.type.7167b7.1: type = fn_type @Int.as.OrderedWith.impl.Greater.2, @Int.as.OrderedWith.impl.e36(%N, %T.51d) [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.c5d858.1: %Int.as.OrderedWith.impl.Greater.type.7167b7.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.type.7167b7.2: type = fn_type @Int.as.OrderedWith.impl.Greater.3, @Int.as.OrderedWith.impl.e36(%N, %T.51d) [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.c5d858.2: %Int.as.OrderedWith.impl.Greater.type.7167b7.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To.586: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.0da(%To.586) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.196: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d40: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.196) [concrete]
// CHECK:STDOUT:   %OrderedWith.impl_witness.42d: <witness> = impl_witness imports.%OrderedWith.impl_witness_table.435, @Int.as.OrderedWith.impl.e36(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %OrderedWith.facet.802: %OrderedWith.type.d71 = facet_value %i32, (%OrderedWith.impl_witness.42d) [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Greater.type.63f: type = fn_type @OrderedWith.WithSelf.Greater, @OrderedWith.WithSelf(Core.IntLiteral, %OrderedWith.facet.802) [concrete]
// CHECK:STDOUT:   %.67e: type = fn_type_with_self_type %OrderedWith.WithSelf.Greater.type.63f, %OrderedWith.facet.802 [concrete]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.type.812bb6.1: type = fn_type @Int.as.OrderedWith.impl.Greater.3, @Int.as.OrderedWith.impl.e36(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.6a3833.1: %Int.as.OrderedWith.impl.Greater.type.812bb6.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.type.812bb6.2: type = fn_type @Int.as.OrderedWith.impl.Greater.2, @Int.as.OrderedWith.impl.e36(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.6a3833.2: %Int.as.OrderedWith.impl.Greater.type.812bb6.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.specific_fn.2462f0.1: <specific function> = specific_function %Int.as.OrderedWith.impl.Greater.6a3833.2, @Int.as.OrderedWith.impl.Greater.2(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.specific_fn.2462f0.2: <specific function> = specific_function %Int.as.OrderedWith.impl.Greater.6a3833.1, @Int.as.OrderedWith.impl.Greater.3(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.3a0: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %.be9: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.3a0, %ImplicitAs.facet.d40 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.98b: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT:   %Try.type: type = facet_type <@Try> [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %u1.builtin: type = int_type unsigned, %int_1.5b8 [concrete]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %Try.impl_witness: <witness> = impl_witness @MyResult.as.Try.impl.%Try.impl_witness_table [concrete]
// CHECK:STDOUT:   %ControlFlow.dfc: type = class_type @ControlFlow, @ControlFlow(%i32, %i32) [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.type: type = fn_type @MyResult.as.Try.impl.Branch [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch: %MyResult.as.Try.impl.Branch.type = struct_value () [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.type: type = fn_type @MyResult.as.Try.impl.FromBreak [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak: %MyResult.as.Try.impl.FromBreak.type = struct_value () [concrete]
// CHECK:STDOUT:   %Try.facet.305: %Try.type = facet_value %MyResult, (%Try.impl_witness) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.0f3: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet.305) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type.239: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Try.facet.305) [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %.fbf: type = custom_layout_type {size=4, align=4, .Continue@0: %tuple.type.294, .Break@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.e33: type = struct_type {.discriminant: %u1, .payload: %.fbf} [concrete]
// CHECK:STDOUT:   %false: bool = bool_literal false [concrete]
// CHECK:STDOUT:   %c.param_patt: %pattern_type.831 = value_param_pattern [concrete]
// CHECK:STDOUT:   %c.patt: %pattern_type.831 = wrapper_binding_pattern c, %c.param_patt [concrete]
// CHECK:STDOUT:   %InIfExpr.type: type = fn_type @InIfExpr [concrete]
// CHECK:STDOUT:   %InIfExpr: %InIfExpr.type = struct_value () [concrete]
// CHECK:STDOUT:   %v.patt.20f: %pattern_type.d94 = value_binding_pattern v [concrete]
// CHECK:STDOUT:   %.19a: type = fn_type_with_self_type %Try.WithSelf.Branch.type.0f3, %Try.facet.305 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.aa2: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%To.586) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.bab: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.7d7, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.f70: %ImplicitAs.type.aa2 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.bab) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.d2c: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.f70) [concrete]
// CHECK:STDOUT:   %.771: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.d2c, %ImplicitAs.facet.f70 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.b55: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.b55 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.86b: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264 [concrete]
// CHECK:STDOUT:   %EqWith.type.ddb: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.002: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.b90(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.65a: %UInt.as.EqWith.impl.Equal.type.002 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.356: <witness> = impl_witness imports.%EqWith.impl_witness_table.fe4, @UInt.as.EqWith.impl.b90(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.a57: %EqWith.type.ddb = facet_value %u1, (%EqWith.impl_witness.356) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.ed9: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.a57) [concrete]
// CHECK:STDOUT:   %.b6b: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.ed9, %EqWith.facet.a57 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.9d7: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.b90(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.310: %UInt.as.EqWith.impl.Equal.type.9d7 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.310 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.c9f: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.310, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.6e8: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.c9f [concrete]
// CHECK:STDOUT:   %.6b9: type = fn_type_with_self_type %Try.WithSelf.FromBreak.type.239, %Try.facet.305 [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.11: type = fn_type @SubobjectDestroy.WithSelf.Op.loc31_41.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.11: %SubobjectDestroy.WithSelf.Op.type.2cb159.11 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.11: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.11), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet: %Destroy.type = facet_value %MyResult, (%DestroyImpl.impl_witness.2f1, %custom_witness.d60edf.11) [concrete]
// CHECK:STDOUT:   %AddWith.type.4f7: type = facet_type <@AddWith, @AddWith(Core.IntLiteral)> [concrete]
// CHECK:STDOUT:   %U.51d: %ImplicitAs.type.7163d0.1 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.029bbd.1: type = fn_type @Int.as.AddWith.impl.Op.2, @Int.as.AddWith.impl.3bc(%N, %U.51d) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.c90407.1: %Int.as.AddWith.impl.Op.type.029bbd.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.029bbd.2: type = fn_type @Int.as.AddWith.impl.Op.3, @Int.as.AddWith.impl.3bc(%N, %U.51d) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.c90407.2: %Int.as.AddWith.impl.Op.type.029bbd.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %AddWith.impl_witness.de3: <witness> = impl_witness imports.%AddWith.impl_witness_table.add, @Int.as.AddWith.impl.3bc(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %AddWith.facet.9d2: %AddWith.type.4f7 = facet_value %i32, (%AddWith.impl_witness.de3) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.e0a: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(Core.IntLiteral, %AddWith.facet.9d2) [concrete]
// CHECK:STDOUT:   %.e2d: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.e0a, %AddWith.facet.9d2 [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.333992.1: type = fn_type @Int.as.AddWith.impl.Op.3, @Int.as.AddWith.impl.3bc(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.cfeb39.1: %Int.as.AddWith.impl.Op.type.333992.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.333992.2: type = fn_type @Int.as.AddWith.impl.Op.2, @Int.as.AddWith.impl.3bc(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.cfeb39.2: %Int.as.AddWith.impl.Op.type.333992.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.9c7ea8.1: <specific function> = specific_function %Int.as.AddWith.impl.Op.cfeb39.2, @Int.as.AddWith.impl.Op.2(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.9c7ea8.2: <specific function> = specific_function %Int.as.AddWith.impl.Op.cfeb39.1, @Int.as.AddWith.impl.Op.3(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.121: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %InShortCircuit.type: type = fn_type @InShortCircuit [concrete]
// CHECK:STDOUT:   %InShortCircuit: %InShortCircuit.type = struct_value () [concrete]
// CHECK:STDOUT:   %v.patt.1ff: %pattern_type.831 = value_binding_pattern v [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.6b0 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.bc4c = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.43b: @Int.as.OrderedWith.impl.e36.%Int.as.OrderedWith.impl.Greater.type.2 (%Int.as.OrderedWith.impl.Greater.type.7167b7.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.OrderedWith.impl.e36.%Int.as.OrderedWith.impl.Greater.2 (constants.%Int.as.OrderedWith.impl.Greater.c5d858.1)]
// CHECK:STDOUT:   %Core.import_ref.61a = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OrderedWith.impl_witness_table.435 = impl_witness_table (%Core.import_ref.6b0, %Core.import_ref.bc4c, %Core.import_ref.43b, %Core.import_ref.61a), @Int.as.OrderedWith.impl.e36 [concrete]
// CHECK:STDOUT:   %Core.Greater.598: @Int.as.OrderedWith.impl.e36.%Int.as.OrderedWith.impl.Greater.type.1 (%Int.as.OrderedWith.impl.Greater.type.7167b7.2) = import_ref Core//prelude/types/int, Greater, loaded [symbolic = @Int.as.OrderedWith.impl.e36.%Int.as.OrderedWith.impl.Greater.1 (constants.%Int.as.OrderedWith.impl.Greater.c5d858.2)]
// CHECK:STDOUT:   %Core.import_ref.6f5: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
// CHECK:STDOUT:   %Core.import_ref.dae: @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.7d7 = impl_witness_table (%Core.import_ref.dae), @Core.IntLiteral.as.ImplicitAs.impl.4c8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.ebc: @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.002) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.65a)]
// CHECK:STDOUT:   %Core.import_ref.ee1 = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.fe4 = impl_witness_table (%Core.import_ref.ebc, %Core.import_ref.ee1), @UInt.as.EqWith.impl.b90 [concrete]
// CHECK:STDOUT:   %Core.import_ref.770450.2 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.4ee: @Int.as.AddWith.impl.3bc.%Int.as.AddWith.impl.Op.type.2 (%Int.as.AddWith.impl.Op.type.029bbd.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.3bc.%Int.as.AddWith.impl.Op.2 (constants.%Int.as.AddWith.impl.Op.c90407.1)]
// CHECK:STDOUT:   %AddWith.impl_witness_table.add = impl_witness_table (%Core.import_ref.770450.2, %Core.import_ref.4ee), @Int.as.AddWith.impl.3bc [concrete]
// CHECK:STDOUT:   %Core.Op.b91: @Int.as.AddWith.impl.3bc.%Int.as.AddWith.impl.Op.type.1 (%Int.as.AddWith.impl.Op.type.029bbd.2) = import_ref Core//prelude/types/int, Op, loaded [symbolic = @Int.as.AddWith.impl.3bc.%Int.as.AddWith.impl.Op.1 (constants.%Int.as.AddWith.impl.Op.c90407.2)]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %InIfExpr.decl: %InIfExpr.type = fn_decl @InIfExpr [concrete = constants.%InIfExpr] {
// CHECK:STDOUT:     %n.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%n.param_patt]
// CHECK:STDOUT:     %n.patt: %pattern_type.d94 = wrapper_binding_pattern n, %n.param_patt [concrete = constants.%n.patt]
// CHECK:STDOUT:     %c.param_patt: %pattern_type.831 = value_param_pattern [concrete = constants.%c.param_patt]
// CHECK:STDOUT:     %c.patt: %pattern_type.831 = wrapper_binding_pattern c, %c.param_patt [concrete = constants.%c.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.a47 = out_param_pattern [concrete = constants.%return.param_patt.d73]
// CHECK:STDOUT:     %return.patt: %pattern_type.a47 = return_slot_pattern %return.param_patt, %MyResult.ref.loc30 [concrete = constants.%return.patt.0ce]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %MyResult.ref.loc30: type = name_ref MyResult, file.%MyResult.decl [concrete = constants.%MyResult]
// CHECK:STDOUT:     %.loc30_33.4: Core.Form = init_form %MyResult.ref.loc30 [concrete = constants.%.44a]
// CHECK:STDOUT:     %n.param: %i32 = value_param call_param0
// CHECK:STDOUT:     %i32.loc30: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %n: %i32 = wrapper_binding n, %n.param
// CHECK:STDOUT:     %c.param: bool = value_param call_param1
// CHECK:STDOUT:     %.loc30_24: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %c: bool = wrapper_binding c, %c.param
// CHECK:STDOUT:     %return.param: ref %MyResult = out_param call_param2
// CHECK:STDOUT:     %return: ref %MyResult = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %InShortCircuit.decl: %InShortCircuit.type = fn_decl @InShortCircuit [concrete = constants.%InShortCircuit] {
// CHECK:STDOUT:     %n.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%n.param_patt]
// CHECK:STDOUT:     %n.patt: %pattern_type.d94 = wrapper_binding_pattern n, %n.param_patt [concrete = constants.%n.patt]
// CHECK:STDOUT:     %c.param_patt: %pattern_type.831 = value_param_pattern [concrete = constants.%c.param_patt]
// CHECK:STDOUT:     %c.patt: %pattern_type.831 = wrapper_binding_pattern c, %c.param_patt [concrete = constants.%c.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.a47 = out_param_pattern [concrete = constants.%return.param_patt.d73]
// CHECK:STDOUT:     %return.patt: %pattern_type.a47 = return_slot_pattern %return.param_patt, %MyResult.ref.loc35 [concrete = constants.%return.patt.0ce]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %MyResult.ref.loc35: type = name_ref MyResult, file.%MyResult.decl [concrete = constants.%MyResult]
// CHECK:STDOUT:     %.loc35_39.3: Core.Form = init_form %MyResult.ref.loc35 [concrete = constants.%.44a]
// CHECK:STDOUT:     %n.param: %i32 = value_param call_param0
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %n: %i32 = wrapper_binding n, %n.param
// CHECK:STDOUT:     %c.param: bool = value_param call_param1
// CHECK:STDOUT:     %.loc35_30: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %c: bool = wrapper_binding c, %c.param
// CHECK:STDOUT:     %return.param: ref %MyResult = out_param call_param2
// CHECK:STDOUT:     %return: ref %MyResult = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @InIfExpr(%n.param: %i32, %c.param: bool) -> out %return.param: %MyResult {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %c.ref: bool = name_ref c, %c
// CHECK:STDOUT:   if %c.ref br !if.expr.then else br !if.expr.else
// CHECK:STDOUT:
// CHECK:STDOUT: !if.expr.then:
// CHECK:STDOUT:   %MyResult.ref.loc31_26: type = name_ref MyResult, file.%MyResult.decl [concrete = constants.%MyResult]
// CHECK:STDOUT:   %Make.ref.loc31_34: %MyResult.Make.type = name_ref Make, @MyResult.%MyResult.Make.decl [concrete = constants.%MyResult.Make]
// CHECK:STDOUT:   %n.ref.loc31_40: %i32 = name_ref n, %n
// CHECK:STDOUT:   %.loc31_41.1: ref %MyResult = temporary_storage
// CHECK:STDOUT:   %MyResult.Make.call.loc31_41: init %MyResult to %.loc31_41.1 = call %Make.ref.loc31_34(%n.ref.loc31_40)
// CHECK:STDOUT:   %.loc31_41.2: ref %MyResult = temporary %.loc31_41.1, %MyResult.Make.call.loc31_41
// CHECK:STDOUT:   %impl.elem2.loc31_42: %.19a = impl_witness_access constants.%Try.impl_witness, element2 [concrete = constants.%MyResult.as.Try.impl.Branch]
// CHECK:STDOUT:   %bound_method.loc31_42.1: <bound method> = bound_method %.loc31_41.2, %impl.elem2.loc31_42
// CHECK:STDOUT:   %.loc31_42.1: ref %ControlFlow.dfc = temporary_storage
// CHECK:STDOUT:   %.loc31_41.3: %MyResult = acquire_value %.loc31_41.2
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.call.loc31_42: init %ControlFlow.dfc to %.loc31_42.1 = call %bound_method.loc31_42.1(%.loc31_41.3)
// CHECK:STDOUT:   %.loc31_42.2: ref %ControlFlow.dfc = temporary %.loc31_42.1, %MyResult.as.Try.impl.Branch.call.loc31_42
// CHECK:STDOUT:   %int_1.loc31_42: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc31_42.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc31_42.2: <bound method> = bound_method %int_1.loc31_42, %impl.elem0.loc31_42.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f]
// CHECK:STDOUT:   %specific_fn.loc31_42.1: <specific function> = specific_function %impl.elem0.loc31_42.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc31_42.3: <bound method> = bound_method %int_1.loc31_42, %specific_fn.loc31_42.1 [concrete = constants.%bound_method.86b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc31_42: init %u1 = call %bound_method.loc31_42.3(%int_1.loc31_42) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc31_42.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc31_42 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc31_42.4: %u1 = converted %int_1.loc31_42, %.loc31_42.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc31_42.5: ref %u1 = class_element_access %.loc31_42.2, element0
// CHECK:STDOUT:   %impl.elem0.loc31_42.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc31_42.4: <bound method> = bound_method %.loc31_42.4, %impl.elem0.loc31_42.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc31_42.2: <specific function> = specific_function %impl.elem0.loc31_42.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc31_42.5: <bound method> = bound_method %.loc31_42.4, %specific_fn.loc31_42.2 [concrete = constants.%bound_method.6e8]
// CHECK:STDOUT:   %.loc31_42.6: %u1 = acquire_value %.loc31_42.5
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc31_42: init bool = call %bound_method.loc31_42.5(%.loc31_42.4, %.loc31_42.6)
// CHECK:STDOUT:   %.loc31_42.7: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc31_42
// CHECK:STDOUT:   %.loc31_42.8: bool = converted %UInt.as.EqWith.impl.Equal.call.loc31_42, %.loc31_42.7
// CHECK:STDOUT:   if %.loc31_42.8 br !.loc31_42.1 else br !.loc31_42.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc31_42.1:
// CHECK:STDOUT:   %.loc31_42.9: ref %.fbf = class_element_access %.loc31_42.2, element1
// CHECK:STDOUT:   %.loc31_42.10: ref %tuple.type.294 = class_element_access %.loc31_42.9, element1
// CHECK:STDOUT:   %tuple.elem0.loc31_42.1: ref %i32 = tuple_access %.loc31_42.10, element0
// CHECK:STDOUT:   %.loc31_42.11: %i32 = acquire_value %tuple.elem0.loc31_42.1
// CHECK:STDOUT:   %Try.facet.loc31_42: %Try.type = facet_value constants.%MyResult, (constants.%Try.impl_witness) [concrete = constants.%Try.facet.305]
// CHECK:STDOUT:   %.loc31_42.12: %Try.type = converted constants.%MyResult, %Try.facet.loc31_42 [concrete = constants.%Try.facet.305]
// CHECK:STDOUT:   %impl.elem3.loc31_42: %.6b9 = impl_witness_access constants.%Try.impl_witness, element3 [concrete = constants.%MyResult.as.Try.impl.FromBreak]
// CHECK:STDOUT:   %.loc30_33.1: ref %MyResult = splice_block %return.param {}
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.call.loc31_42: init %MyResult to %.loc30_33.1 = call %impl.elem3.loc31_42(%.loc31_42.11)
// CHECK:STDOUT:   %Destroy.facet.loc31_41.1: %Destroy.type = facet_value constants.%MyResult, (constants.%DestroyImpl.impl_witness.2f1, constants.%custom_witness.d60edf.11) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc31_41.4: %Destroy.type = converted constants.%MyResult, %Destroy.facet.loc31_41.1 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %Destroy.facet.loc31_41.2: %Destroy.type = facet_value constants.%MyResult, (constants.%DestroyImpl.impl_witness.2f1, constants.%custom_witness.d60edf.11) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc31_41.5: %Destroy.type = converted constants.%MyResult, %Destroy.facet.loc31_41.2 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc31_41.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc31_41.2)
// CHECK:STDOUT:   return %MyResult.as.Try.impl.FromBreak.call.loc31_42 to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc31_42.2:
// CHECK:STDOUT:   %.loc31_42.13: ref %.fbf = class_element_access %.loc31_42.2, element1
// CHECK:STDOUT:   %.loc31_42.14: ref %tuple.type.294 = class_element_access %.loc31_42.13, element0
// CHECK:STDOUT:   %tuple.elem0.loc31_42.2: ref %i32 = tuple_access %.loc31_42.14, element0
// CHECK:STDOUT:   %.loc31_42.15: %i32 = acquire_value %tuple.elem0.loc31_42.2
// CHECK:STDOUT:   %Destroy.facet.loc31_41.3: %Destroy.type = facet_value constants.%MyResult, (constants.%DestroyImpl.impl_witness.2f1, constants.%custom_witness.d60edf.11) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc31_41.6: %Destroy.type = converted constants.%MyResult, %Destroy.facet.loc31_41.3 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %Destroy.facet.loc31_41.4: %Destroy.type = facet_value constants.%MyResult, (constants.%DestroyImpl.impl_witness.2f1, constants.%custom_witness.d60edf.11) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc31_41.7: %Destroy.type = converted constants.%MyResult, %Destroy.facet.loc31_41.4 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc31_41.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc31_41.2)
// CHECK:STDOUT:   br !if.expr.result(%.loc31_42.15)
// CHECK:STDOUT:
// CHECK:STDOUT: !if.expr.else:
// CHECK:STDOUT:   %MyResult.ref.loc31_49: type = name_ref MyResult, file.%MyResult.decl [concrete = constants.%MyResult]
// CHECK:STDOUT:   %Make.ref.loc31_57: %MyResult.Make.type = name_ref Make, @MyResult.%MyResult.Make.decl [concrete = constants.%MyResult.Make]
// CHECK:STDOUT:   %n.ref.loc31_63: %i32 = name_ref n, %n
// CHECK:STDOUT:   %int_1.loc31_67: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem1: %.e2d = impl_witness_access constants.%AddWith.impl_witness.de3, element1 [concrete = constants.%Int.as.AddWith.impl.Op.cfeb39.2]
// CHECK:STDOUT:   %bound_method.loc31_65.1: <bound method> = bound_method %n.ref.loc31_63, %impl.elem1
// CHECK:STDOUT:   %specific_fn.loc31_65: <specific function> = specific_function %impl.elem1, @Int.as.AddWith.impl.Op.2(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.9c7ea8.1]
// CHECK:STDOUT:   %bound_method.loc31_65.2: <bound method> = bound_method %n.ref.loc31_63, %specific_fn.loc31_65
// CHECK:STDOUT:   %.loc31_65.1: %Int.as.AddWith.impl.Op.type.333992.1 = specific_constant imports.%Core.Op.b91, @Int.as.AddWith.impl.3bc(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.AddWith.impl.Op.cfeb39.1]
// CHECK:STDOUT:   %Op.ref: %Int.as.AddWith.impl.Op.type.333992.1 = name_ref Op, %.loc31_65.1 [concrete = constants.%Int.as.AddWith.impl.Op.cfeb39.1]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.bound: <bound method> = bound_method %n.ref.loc31_63, %Op.ref
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn: <specific function> = specific_function %Op.ref, @Int.as.AddWith.impl.Op.3(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.9c7ea8.2]
// CHECK:STDOUT:   %bound_method.loc31_65.3: <bound method> = bound_method %n.ref.loc31_63, %Int.as.AddWith.impl.Op.specific_fn
// CHECK:STDOUT:   %impl.elem0.loc31_67: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc31_67.1: <bound method> = bound_method %int_1.loc31_67, %impl.elem0.loc31_67 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21]
// CHECK:STDOUT:   %specific_fn.loc31_67: <specific function> = specific_function %impl.elem0.loc31_67, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc31_67.2: <bound method> = bound_method %int_1.loc31_67, %specific_fn.loc31_67 [concrete = constants.%bound_method.121]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc31_67: init %i32 = call %bound_method.loc31_67.2(%int_1.loc31_67) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc31_67.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc31_67 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc31_67.2: %i32 = converted %int_1.loc31_67, %.loc31_67.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call: init %i32 = call %bound_method.loc31_65.3(%n.ref.loc31_63, %.loc31_67.2)
// CHECK:STDOUT:   %.loc31_68.1: ref %MyResult = temporary_storage
// CHECK:STDOUT:   %.loc31_65.2: %i32 = value_of_initializer %Int.as.AddWith.impl.Op.call
// CHECK:STDOUT:   %.loc31_65.3: %i32 = converted %Int.as.AddWith.impl.Op.call, %.loc31_65.2
// CHECK:STDOUT:   %MyResult.Make.call.loc31_68: init %MyResult to %.loc31_68.1 = call %Make.ref.loc31_57(%.loc31_65.3)
// CHECK:STDOUT:   %.loc31_68.2: ref %MyResult = temporary %.loc31_68.1, %MyResult.Make.call.loc31_68
// CHECK:STDOUT:   %impl.elem2.loc31_69: %.19a = impl_witness_access constants.%Try.impl_witness, element2 [concrete = constants.%MyResult.as.Try.impl.Branch]
// CHECK:STDOUT:   %bound_method.loc31_69.1: <bound method> = bound_method %.loc31_68.2, %impl.elem2.loc31_69
// CHECK:STDOUT:   %.loc31_69.1: ref %ControlFlow.dfc = temporary_storage
// CHECK:STDOUT:   %.loc31_68.3: %MyResult = acquire_value %.loc31_68.2
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.call.loc31_69: init %ControlFlow.dfc to %.loc31_69.1 = call %bound_method.loc31_69.1(%.loc31_68.3)
// CHECK:STDOUT:   %.loc31_69.2: ref %ControlFlow.dfc = temporary %.loc31_69.1, %MyResult.as.Try.impl.Branch.call.loc31_69
// CHECK:STDOUT:   %int_1.loc31_69: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc31_69.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc31_69.2: <bound method> = bound_method %int_1.loc31_69, %impl.elem0.loc31_69.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f]
// CHECK:STDOUT:   %specific_fn.loc31_69.1: <specific function> = specific_function %impl.elem0.loc31_69.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc31_69.3: <bound method> = bound_method %int_1.loc31_69, %specific_fn.loc31_69.1 [concrete = constants.%bound_method.86b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc31_69: init %u1 = call %bound_method.loc31_69.3(%int_1.loc31_69) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc31_69.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc31_69 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc31_69.4: %u1 = converted %int_1.loc31_69, %.loc31_69.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc31_69.5: ref %u1 = class_element_access %.loc31_69.2, element0
// CHECK:STDOUT:   %impl.elem0.loc31_69.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc31_69.4: <bound method> = bound_method %.loc31_69.4, %impl.elem0.loc31_69.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc31_69.2: <specific function> = specific_function %impl.elem0.loc31_69.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc31_69.5: <bound method> = bound_method %.loc31_69.4, %specific_fn.loc31_69.2 [concrete = constants.%bound_method.6e8]
// CHECK:STDOUT:   %.loc31_69.6: %u1 = acquire_value %.loc31_69.5
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc31_69: init bool = call %bound_method.loc31_69.5(%.loc31_69.4, %.loc31_69.6)
// CHECK:STDOUT:   %.loc31_69.7: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc31_69
// CHECK:STDOUT:   %.loc31_69.8: bool = converted %UInt.as.EqWith.impl.Equal.call.loc31_69, %.loc31_69.7
// CHECK:STDOUT:   if %.loc31_69.8 br !.loc31_69.1 else br !.loc31_69.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc31_69.1:
// CHECK:STDOUT:   %.loc31_69.9: ref %.fbf = class_element_access %.loc31_69.2, element1
// CHECK:STDOUT:   %.loc31_69.10: ref %tuple.type.294 = class_element_access %.loc31_69.9, element1
// CHECK:STDOUT:   %tuple.elem0.loc31_69.1: ref %i32 = tuple_access %.loc31_69.10, element0
// CHECK:STDOUT:   %.loc31_69.11: %i32 = acquire_value %tuple.elem0.loc31_69.1
// CHECK:STDOUT:   %Try.facet.loc31_69: %Try.type = facet_value constants.%MyResult, (constants.%Try.impl_witness) [concrete = constants.%Try.facet.305]
// CHECK:STDOUT:   %.loc31_69.12: %Try.type = converted constants.%MyResult, %Try.facet.loc31_69 [concrete = constants.%Try.facet.305]
// CHECK:STDOUT:   %impl.elem3.loc31_69: %.6b9 = impl_witness_access constants.%Try.impl_witness, element3 [concrete = constants.%MyResult.as.Try.impl.FromBreak]
// CHECK:STDOUT:   %.loc30_33.2: ref %MyResult = splice_block %return.param {}
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.call.loc31_69: init %MyResult to %.loc30_33.2 = call %impl.elem3.loc31_69(%.loc31_69.11)
// CHECK:STDOUT:   %Destroy.facet.loc31_68.1: %Destroy.type = facet_value constants.%MyResult, (constants.%DestroyImpl.impl_witness.2f1, constants.%custom_witness.d60edf.11) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc31_68.4: %Destroy.type = converted constants.%MyResult, %Destroy.facet.loc31_68.1 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %Destroy.facet.loc31_68.2: %Destroy.type = facet_value constants.%MyResult, (constants.%DestroyImpl.impl_witness.2f1, constants.%custom_witness.d60edf.11) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc31_68.5: %Destroy.type = converted constants.%MyResult, %Destroy.facet.loc31_68.2 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc31_68.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%.loc31_68.2)
// CHECK:STDOUT:   return %MyResult.as.Try.impl.FromBreak.call.loc31_69 to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc31_69.2:
// CHECK:STDOUT:   %.loc31_69.13: ref %.fbf = class_element_access %.loc31_69.2, element1
// CHECK:STDOUT:   %.loc31_69.14: ref %tuple.type.294 = class_element_access %.loc31_69.13, element0
// CHECK:STDOUT:   %tuple.elem0.loc31_69.2: ref %i32 = tuple_access %.loc31_69.14, element0
// CHECK:STDOUT:   %.loc31_69.15: %i32 = acquire_value %tuple.elem0.loc31_69.2
// CHECK:STDOUT:   %Destroy.facet.loc31_68.3: %Destroy.type = facet_value constants.%MyResult, (constants.%DestroyImpl.impl_witness.2f1, constants.%custom_witness.d60edf.11) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc31_68.6: %Destroy.type = converted constants.%MyResult, %Destroy.facet.loc31_68.3 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %Destroy.facet.loc31_68.4: %Destroy.type = facet_value constants.%MyResult, (constants.%DestroyImpl.impl_witness.2f1, constants.%custom_witness.d60edf.11) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc31_68.7: %Destroy.type = converted constants.%MyResult, %Destroy.facet.loc31_68.4 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc31_68.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%.loc31_68.2)
// CHECK:STDOUT:   br !if.expr.result(%.loc31_69.15)
// CHECK:STDOUT:
// CHECK:STDOUT: !if.expr.result:
// CHECK:STDOUT:   %.loc31_16: %i32 = block_arg !if.expr.result
// CHECK:STDOUT:   %i32.loc31: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %v: %i32 = wrapper_binding v, %.loc31_16
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %v.patt: %pattern_type.d94 = value_binding_pattern v [concrete = constants.%v.patt.20f]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %MyResult.ref.loc32: type = name_ref MyResult, file.%MyResult.decl [concrete = constants.%MyResult]
// CHECK:STDOUT:   %Make.ref.loc32: %MyResult.Make.type = name_ref Make, @MyResult.%MyResult.Make.decl [concrete = constants.%MyResult.Make]
// CHECK:STDOUT:   %v.ref: %i32 = name_ref v, %v
// CHECK:STDOUT:   %.loc30_33.3: ref %MyResult = splice_block %return.param {}
// CHECK:STDOUT:   %MyResult.Make.call.loc32: init %MyResult to %.loc30_33.3 = call %Make.ref.loc32(%v.ref)
// CHECK:STDOUT:   return %MyResult.Make.call.loc32 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc31_42.1(%self.param: ref %u1.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc31_42.2(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc31_42.3(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc31_42.4(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc31_42.5(%self.param: ref %tuple.type.294) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc31_42.6(%self.param: ref %.fbf) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc31_42.7(%self.param: ref %struct_type.discriminant.payload.e33) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc31_42.8(%self.param: ref %ControlFlow.dfc) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc31_41.1(%self.param: ref bool) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc31_41.2(%self.param: ref %struct_type.ok.n) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc31_41.3(%self.param: ref %MyResult) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @InShortCircuit(%n.param: %i32, %c.param: bool) -> out %return.param: %MyResult {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %c.ref: bool = name_ref c, %c
// CHECK:STDOUT:   %false: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:   if %c.ref br !and.rhs else br !and.result(%false)
// CHECK:STDOUT:
// CHECK:STDOUT: !and.rhs:
// CHECK:STDOUT:   %MyResult.ref.loc36: type = name_ref MyResult, file.%MyResult.decl [concrete = constants.%MyResult]
// CHECK:STDOUT:   %Make.ref.loc36: %MyResult.Make.type = name_ref Make, @MyResult.%MyResult.Make.decl [concrete = constants.%MyResult.Make]
// CHECK:STDOUT:   %n.ref: %i32 = name_ref n, %n
// CHECK:STDOUT:   %.loc36_38.1: ref %MyResult = temporary_storage
// CHECK:STDOUT:   %MyResult.Make.call.loc36: init %MyResult to %.loc36_38.1 = call %Make.ref.loc36(%n.ref)
// CHECK:STDOUT:   %.loc36_38.2: ref %MyResult = temporary %.loc36_38.1, %MyResult.Make.call.loc36
// CHECK:STDOUT:   %impl.elem2.loc36_39: %.19a = impl_witness_access constants.%Try.impl_witness, element2 [concrete = constants.%MyResult.as.Try.impl.Branch]
// CHECK:STDOUT:   %bound_method.loc36_39.1: <bound method> = bound_method %.loc36_38.2, %impl.elem2.loc36_39
// CHECK:STDOUT:   %.loc36_39.1: ref %ControlFlow.dfc = temporary_storage
// CHECK:STDOUT:   %.loc36_38.3: %MyResult = acquire_value %.loc36_38.2
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.call: init %ControlFlow.dfc to %.loc36_39.1 = call %bound_method.loc36_39.1(%.loc36_38.3)
// CHECK:STDOUT:   %.loc36_39.2: ref %ControlFlow.dfc = temporary %.loc36_39.1, %MyResult.as.Try.impl.Branch.call
// CHECK:STDOUT:   %int_1.loc36: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc36_39.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc36_39.2: <bound method> = bound_method %int_1.loc36, %impl.elem0.loc36_39.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f]
// CHECK:STDOUT:   %specific_fn.loc36_39.1: <specific function> = specific_function %impl.elem0.loc36_39.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc36_39.3: <bound method> = bound_method %int_1.loc36, %specific_fn.loc36_39.1 [concrete = constants.%bound_method.86b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc36_39: init %u1 = call %bound_method.loc36_39.3(%int_1.loc36) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc36_39.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc36_39 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc36_39.4: %u1 = converted %int_1.loc36, %.loc36_39.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc36_39.5: ref %u1 = class_element_access %.loc36_39.2, element0
// CHECK:STDOUT:   %impl.elem0.loc36_39.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc36_39.4: <bound method> = bound_method %.loc36_39.4, %impl.elem0.loc36_39.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc36_39.2: <specific function> = specific_function %impl.elem0.loc36_39.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc36_39.5: <bound method> = bound_method %.loc36_39.4, %specific_fn.loc36_39.2 [concrete = constants.%bound_method.6e8]
// CHECK:STDOUT:   %.loc36_39.6: %u1 = acquire_value %.loc36_39.5
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc36_39.5(%.loc36_39.4, %.loc36_39.6)
// CHECK:STDOUT:   %.loc36_39.7: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc36_39.8: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc36_39.7
// CHECK:STDOUT:   if %.loc36_39.8 br !.loc36_39.1 else br !.loc36_39.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc36_39.1:
// CHECK:STDOUT:   %.loc36_39.9: ref %.fbf = class_element_access %.loc36_39.2, element1
// CHECK:STDOUT:   %.loc36_39.10: ref %tuple.type.294 = class_element_access %.loc36_39.9, element1
// CHECK:STDOUT:   %tuple.elem0.loc36_39.1: ref %i32 = tuple_access %.loc36_39.10, element0
// CHECK:STDOUT:   %.loc36_39.11: %i32 = acquire_value %tuple.elem0.loc36_39.1
// CHECK:STDOUT:   %Try.facet: %Try.type = facet_value constants.%MyResult, (constants.%Try.impl_witness) [concrete = constants.%Try.facet.305]
// CHECK:STDOUT:   %.loc36_39.12: %Try.type = converted constants.%MyResult, %Try.facet [concrete = constants.%Try.facet.305]
// CHECK:STDOUT:   %impl.elem3: %.6b9 = impl_witness_access constants.%Try.impl_witness, element3 [concrete = constants.%MyResult.as.Try.impl.FromBreak]
// CHECK:STDOUT:   %.loc35_39.1: ref %MyResult = splice_block %return.param {}
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.call: init %MyResult to %.loc35_39.1 = call %impl.elem3(%.loc36_39.11)
// CHECK:STDOUT:   %Destroy.facet.loc36_38.1: %Destroy.type = facet_value constants.%MyResult, (constants.%DestroyImpl.impl_witness.2f1, constants.%custom_witness.d60edf.11) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc36_38.4: %Destroy.type = converted constants.%MyResult, %Destroy.facet.loc36_38.1 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %Destroy.facet.loc36_38.2: %Destroy.type = facet_value constants.%MyResult, (constants.%DestroyImpl.impl_witness.2f1, constants.%custom_witness.d60edf.11) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc36_38.5: %Destroy.type = converted constants.%MyResult, %Destroy.facet.loc36_38.2 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc36_38.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc36_38.2)
// CHECK:STDOUT:   return %MyResult.as.Try.impl.FromBreak.call to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc36_39.2:
// CHECK:STDOUT:   %.loc36_39.13: ref %.fbf = class_element_access %.loc36_39.2, element1
// CHECK:STDOUT:   %.loc36_39.14: ref %tuple.type.294 = class_element_access %.loc36_39.13, element0
// CHECK:STDOUT:   %tuple.elem0.loc36_39.2: ref %i32 = tuple_access %.loc36_39.14, element0
// CHECK:STDOUT:   %.loc36_39.15: %i32 = acquire_value %tuple.elem0.loc36_39.2
// CHECK:STDOUT:   %int_0.loc36: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem2.loc36_41: %.67e = impl_witness_access constants.%OrderedWith.impl_witness.42d, element2 [concrete = constants.%Int.as.OrderedWith.impl.Greater.6a3833.2]
// CHECK:STDOUT:   %bound_method.loc36_41.1: <bound method> = bound_method %.loc36_39.15, %impl.elem2.loc36_41
// CHECK:STDOUT:   %specific_fn.loc36_41: <specific function> = specific_function %impl.elem2.loc36_41, @Int.as.OrderedWith.impl.Greater.2(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.OrderedWith.impl.Greater.specific_fn.2462f0.1]
// CHECK:STDOUT:   %bound_method.loc36_41.2: <bound method> = bound_method %.loc36_39.15, %specific_fn.loc36_41
// CHECK:STDOUT:   %.loc36_41: %Int.as.OrderedWith.impl.Greater.type.812bb6.1 = specific_constant imports.%Core.Greater.598, @Int.as.OrderedWith.impl.e36(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.OrderedWith.impl.Greater.6a3833.1]
// CHECK:STDOUT:   %Greater.ref: %Int.as.OrderedWith.impl.Greater.type.812bb6.1 = name_ref Greater, %.loc36_41 [concrete = constants.%Int.as.OrderedWith.impl.Greater.6a3833.1]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.bound: <bound method> = bound_method %.loc36_39.15, %Greater.ref
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.specific_fn: <specific function> = specific_function %Greater.ref, @Int.as.OrderedWith.impl.Greater.3(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.OrderedWith.impl.Greater.specific_fn.2462f0.2]
// CHECK:STDOUT:   %bound_method.loc36_41.3: <bound method> = bound_method %.loc36_39.15, %Int.as.OrderedWith.impl.Greater.specific_fn
// CHECK:STDOUT:   %impl.elem0.loc36_43: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc36_43.1: <bound method> = bound_method %int_0.loc36, %impl.elem0.loc36_43 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f]
// CHECK:STDOUT:   %specific_fn.loc36_43: <specific function> = specific_function %impl.elem0.loc36_43, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc36_43.2: <bound method> = bound_method %int_0.loc36, %specific_fn.loc36_43 [concrete = constants.%bound_method.98b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc36_43: init %i32 = call %bound_method.loc36_43.2(%int_0.loc36) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc36_43.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc36_43 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc36_43.2: %i32 = converted %int_0.loc36, %.loc36_43.1 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.call: init bool = call %bound_method.loc36_41.3(%.loc36_39.15, %.loc36_43.2)
// CHECK:STDOUT:   %.loc36_19.1: bool = value_of_initializer %Int.as.OrderedWith.impl.Greater.call
// CHECK:STDOUT:   %.loc36_19.2: bool = converted %Int.as.OrderedWith.impl.Greater.call, %.loc36_19.1
// CHECK:STDOUT:   %Destroy.facet.loc36_38.3: %Destroy.type = facet_value constants.%MyResult, (constants.%DestroyImpl.impl_witness.2f1, constants.%custom_witness.d60edf.11) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc36_38.6: %Destroy.type = converted constants.%MyResult, %Destroy.facet.loc36_38.3 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %Destroy.facet.loc36_38.4: %Destroy.type = facet_value constants.%MyResult, (constants.%DestroyImpl.impl_witness.2f1, constants.%custom_witness.d60edf.11) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc36_38.7: %Destroy.type = converted constants.%MyResult, %Destroy.facet.loc36_38.4 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc36_38.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc36_38.2)
// CHECK:STDOUT:   br !and.result(%.loc36_19.2)
// CHECK:STDOUT:
// CHECK:STDOUT: !and.result:
// CHECK:STDOUT:   %.loc36_19.3: bool = block_arg !and.result
// CHECK:STDOUT:   %.loc36_10: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:   %v: bool = wrapper_binding v, %.loc36_19.3
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %v.patt: %pattern_type.831 = value_binding_pattern v [concrete = constants.%v.patt.1ff]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %MyResult.ref.loc37: type = name_ref MyResult, file.%MyResult.decl [concrete = constants.%MyResult]
// CHECK:STDOUT:   %Make.ref.loc37: %MyResult.Make.type = name_ref Make, @MyResult.%MyResult.Make.decl [concrete = constants.%MyResult.Make]
// CHECK:STDOUT:   %v.ref: bool = name_ref v, %v
// CHECK:STDOUT:   if %v.ref br !if.expr.then else br !if.expr.else
// CHECK:STDOUT:
// CHECK:STDOUT: !if.expr.then:
// CHECK:STDOUT:   %int_1.loc37: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc37_29: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc37_29.1: <bound method> = bound_method %int_1.loc37, %impl.elem0.loc37_29 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21]
// CHECK:STDOUT:   %specific_fn.loc37_29: <specific function> = specific_function %impl.elem0.loc37_29, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc37_29.2: <bound method> = bound_method %int_1.loc37, %specific_fn.loc37_29 [concrete = constants.%bound_method.121]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc37_29: init %i32 = call %bound_method.loc37_29.2(%int_1.loc37) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc37_29.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc37_29 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc37_29.2: %i32 = converted %int_1.loc37, %.loc37_29.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   br !if.expr.result(%.loc37_29.2)
// CHECK:STDOUT:
// CHECK:STDOUT: !if.expr.else:
// CHECK:STDOUT:   %int_0.loc37: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc37_36: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc37_36.1: <bound method> = bound_method %int_0.loc37, %impl.elem0.loc37_36 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f]
// CHECK:STDOUT:   %specific_fn.loc37_36: <specific function> = specific_function %impl.elem0.loc37_36, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc37_36.2: <bound method> = bound_method %int_0.loc37, %specific_fn.loc37_36 [concrete = constants.%bound_method.98b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc37_36: init %i32 = call %bound_method.loc37_36.2(%int_0.loc37) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc37_36.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc37_36 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc37_36.2: %i32 = converted %int_0.loc37, %.loc37_36.1 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   br !if.expr.result(%.loc37_36.2)
// CHECK:STDOUT:
// CHECK:STDOUT: !if.expr.result:
// CHECK:STDOUT:   %.loc37_24: %i32 = block_arg !if.expr.result
// CHECK:STDOUT:   %.loc35_39.2: ref %MyResult = splice_block %return.param {}
// CHECK:STDOUT:   %MyResult.Make.call.loc37: init %MyResult to %.loc35_39.2 = call %Make.ref.loc37(%.loc37_24)
// CHECK:STDOUT:   return %MyResult.Make.call.loc37 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
