// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/named_constraint/fail_template_constraint_requirement_call.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/named_constraint/fail_template_constraint_requirement_call.carbon

// A requirement `fn` of a `template constraint` has no body and is never itself
// called: a call through a type that satisfies the constraint targets the
// type's own member (fork decision F-010 / SC-1, fork/structural/plan.md D-SC-4;
// fill round 2, review findings MINOR-2 / F4).

// --- fail_direct_call.carbon
library "[[@TEST_NAME]]";

// Named with no self, the requirement is a value of its own type, with no
// `Self` for a type to replace (D-SC-20 as amended at fill round 5).
template constraint HasCount {
  fn Count() -> i32;
}

template constraint HasMake {
  fn Make() -> Self;
}

class C {
  fn Make() -> C { return {}; }
}

// CHECK:STDERR:        ╭─┤ fail_direct_call.carbon:[[@LINE+13]]:24
// CHECK:STDERR:        │   fn Count() -> i32;
// CHECK:STDERR:        ·   ─────────┬────────
// CHECK:STDERR:        ·            ╰──┤ requirement declared here [StructuralRequirementHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn K() -> i32 { return HasCount.Count(); }
// CHECK:STDERR:        ·                        ┳━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                        ┗━━┫ error: requirement `Count` of template constraint
// CHECK:STDERR:        ·                           ┃        `HasCount` can only be used through a type
// CHECK:STDERR:        ·                           ┃        that satisfies it
// CHECK:STDERR:        ·                           ┃        [StructuralRequirementUsed]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn K() -> i32 { return HasCount.Count(); }

// CHECK:STDERR:        ╭─┤ fail_direct_call.carbon:[[@LINE+13]]:22
// CHECK:STDERR:        │   fn Make() -> Self;
// CHECK:STDERR:        ·   ─────────┬────────
// CHECK:STDERR:        ·            ╰──┤ requirement declared here [StructuralRequirementHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn M() -> C { return HasMake.Make(); }
// CHECK:STDERR:        ·                      ┳━━━━━━━━━━━━━
// CHECK:STDERR:        ·                      ┗━━┫ error: requirement `Make` of template constraint
// CHECK:STDERR:        ·                         ┃        `HasMake` can only be used through a type that
// CHECK:STDERR:        ·                         ┃        satisfies it
// CHECK:STDERR:        ·                         ┃        [StructuralRequirementUsed]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn M() -> C { return HasMake.Make(); }

// --- fail_todo_runtime_facet.carbon
library "[[@TEST_NAME]]";

// A runtime facet value is not a type: member access looks into its facet type
// with no self, as for `HasMake.Make`, and a compound access through it is
// upstream's open "associated value lookup on runtime facet value" case
// (member_access.cpp:878-883, `GetAssociatedValueImpl`), mirrored by the fork's
// TODO at member_access.cpp:1013-1036; ledger W-033 (runtime facet values).
template constraint HasMake {
  fn Make() -> Self;
}

class C {
  fn Make() -> C { return {}; }
}

fn ViaLet() -> C {
  let F: HasMake = C;
  // CHECK:STDERR:        ╭─┤ fail_todo_runtime_facet.carbon:[[@LINE+12]]:10
  // CHECK:STDERR:        │   fn Make() -> Self;
  // CHECK:STDERR:        ·   ─────────┬────────
  // CHECK:STDERR:        ·            ╰──┤ requirement declared here [StructuralRequirementHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return F.Make();
  // CHECK:STDERR:        ·          ┳━━━━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: requirement `Make` of template constraint `HasMake` can
  // CHECK:STDERR:        ·             ┃        only be used through a type that satisfies it
  // CHECK:STDERR:        ·             ┃        [StructuralRequirementUsed]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return F.Make();
}

fn ViaLetCompound() -> C {
  let F: HasMake = C;
  // CHECK:STDERR:        ╭─┤ fail_todo_runtime_facet.carbon:[[@LINE+8]]:10
  // CHECK:STDERR: ->     │   return F.(HasMake.Make)();
  // CHECK:STDERR:        ·          ┳━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: semantics TODO: `compound member access to a `template
  // CHECK:STDERR:        ·             ┃        constraint` requirement through a runtime facet value`
  // CHECK:STDERR:        ·             ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return F.(HasMake.Make)();
}

// --- fail_todo_symbolic_facet.carbon
library "[[@TEST_NAME]]";

// A concrete type converted to a template constraint whose facet type is
// symbolic gives a symbolic facet: through a constraint argument that names a
// checked generic's parameter (`Has(T)`), or through the enclosing `Self` of a
// template constraint declared in another constraint's or an interface's body
// (`Outer.Inner`). An associated-function requirement is not redirected
// through it: the compound access is the fork's TODO at
// member_access.cpp:1013-1036 (ledger W-232), and a simple member access of the
// facet keeps the requirement, refused as a value (D-SC-4, D-SC-20). A method
// requirement is redirected, since its redirect looks into the value's type
// (fill round 8, round 7's review 1 finding MINOR-2 and review 2 finding
// MINOR-2). The interface analog of `Compound`, a blanket impl named as
// `C.(I(T).N)()`, is accepted on trunk 0bdce60a5.
template constraint Has(X: type) {
  fn N() -> i32;
  fn Get(self) -> i32;
}

template constraint Outer {
  template constraint Inner {
    fn M() -> i32;
    fn G(self) -> i32;
  }
}

class C {
  fn N() -> i32 { return 1; }
  fn Get(unused self) -> i32 { return 2; }
  fn M() -> i32 { return 3; }
  fn G(unused self) -> i32 { return 4; }
}

// CHECK:STDERR:        ╭─┤ fail_todo_symbolic_facet.carbon:[[@LINE+9]]:51
// CHECK:STDERR: ->     │ fn Compound[T: type](unused x: T) -> i32 { return C.(Has(T).N)(); }
// CHECK:STDERR:        ·                                                   ━━━━━━┳━━━━━
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO: `compound member access to a `template
// CHECK:STDERR:        · ┃        constraint` requirement through a symbolic facet`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Compound[T: type](unused x: T) -> i32 { return C.(Has(T).N)(); }

// CHECK:STDERR:        ╭─┤ fail_todo_symbolic_facet.carbon:[[@LINE+16]]:52
// CHECK:STDERR:        │   fn N() -> i32;
// CHECK:STDERR:        ·   ───────┬──────
// CHECK:STDERR:        ·          ╰──┤ requirement declared here [StructuralRequirementHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn ThroughAs[T: type](unused x: T) -> i32 { return (C as Has(T)).N(); }
// CHECK:STDERR:        ·                                                    ┳━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                                                    ┗━━┫ error: requirement `N`
// CHECK:STDERR:        ·                                                       ┃        of template
// CHECK:STDERR:        ·                                                       ┃        constraint `Has`
// CHECK:STDERR:        ·                                                       ┃        can only be used
// CHECK:STDERR:        ·                                                       ┃        through a type
// CHECK:STDERR:        ·                                                       ┃        that satisfies it
// CHECK:STDERR:        ·                                                       ┃        [StructuralRequirementUsed]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn ThroughAs[T: type](unused x: T) -> i32 { return (C as Has(T)).N(); }

fn Method[T: type](unused x: T, c: C) -> i32 { return c.(Has(T).Get)(); }

// CHECK:STDERR:        ╭─┤ fail_todo_symbolic_facet.carbon:[[@LINE+9]]:37
// CHECK:STDERR: ->     │ fn NestedCompound() -> i32 { return C.(Outer.Inner.M)(); }
// CHECK:STDERR:        ·                                     ━━━━━━━━┳━━━━━━━━
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO: `compound member access to a `template
// CHECK:STDERR:        · ┃        constraint` requirement through a symbolic facet`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn NestedCompound() -> i32 { return C.(Outer.Inner.M)(); }

fn NestedMethod(c: C) -> i32 { return c.(Outer.Inner.G)(); }

// --- fail_impl_member_alias.carbon
library "[[@TEST_NAME]]";

// A requirement `fn` is a declaration of its constraint, not a function, so it
// implements no associated function, as `alias F = I2.Get` of an interface
// `I2` does not: `ImplFunctionWithNonFunction` with the requirement's note, for
// a method, an associated function, and an `extend impl` in a class, and no
// thunk (D-SC-5(c); fill round 3, review findings BLOCKER-1 and MAJOR-1: the
// thunk took the constraint's scope, passed check, crashed in the mangler and
// read as a requirement at its uses). The uses through `I` add nothing; a
// structural use of `D` finds the rejected member as an error, not a function,
// and reports it as not matching `HasF`, a follow-on of the impl's error (fill
// round 4, review finding MINOR-1). `(C as HasGet).Get` names `C`'s own member
// and is accepted (lower/testdata/template/template_constraint.carbon,
// `impl_member_alias`). `E` is upstream's twin, an alias of another interface's
// member: the same error, with no requirement note.
template constraint HasGet {
  fn Get(self) -> i32;
}

template constraint HasMake {
  fn Make() -> Self;
}

interface I {
  fn F(self) -> i32;
  fn Mk() -> Self;
}

class C {
  fn Get(unused self) -> i32 { return 4; }
  fn Make() -> C { return {}; }
}

impl C as I {
  // CHECK:STDERR:        ╭─┤ fail_impl_member_alias.carbon:[[@LINE+15]]:9
  // CHECK:STDERR:        │   fn Get(self) -> i32;
  // CHECK:STDERR:        ·   ──────────┬─────────
  // CHECK:STDERR:        ·             ╰──┤ requirement declared here [StructuralRequirementHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │   fn F(self) -> i32;
  // CHECK:STDERR:        ·   ─────────┬────────
  // CHECK:STDERR:        ·            ╰──┤ associated function F declared here [AssociatedFunctionHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   alias F = HasGet.Get;
  // CHECK:STDERR:        ·         ┳
  // CHECK:STDERR:        ·         ┗━━┫ error: associated function F implemented by non-function
  // CHECK:STDERR:        ·            ┃        [ImplFunctionWithNonFunction]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  alias F = HasGet.Get;
  // CHECK:STDERR:        ╭─┤ fail_impl_member_alias.carbon:[[@LINE+15]]:9
  // CHECK:STDERR:        │   fn Make() -> Self;
  // CHECK:STDERR:        ·   ─────────┬────────
  // CHECK:STDERR:        ·            ╰──┤ requirement declared here [StructuralRequirementHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │   fn Mk() -> Self;
  // CHECK:STDERR:        ·   ────────┬───────
  // CHECK:STDERR:        ·           ╰──┤ associated function Mk declared here [AssociatedFunctionHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   alias Mk = HasMake.Make;
  // CHECK:STDERR:        ·         ━┳
  // CHECK:STDERR:        ·          ┗━━┫ error: associated function Mk implemented by non-function
  // CHECK:STDERR:        ·             ┃        [ImplFunctionWithNonFunction]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  alias Mk = HasMake.Make;
}

class D {
  fn Get(unused self) -> i32 { return 5; }
  extend impl as I {
    // CHECK:STDERR:        ╭─┤ fail_impl_member_alias.carbon:[[@LINE+15]]:11
    // CHECK:STDERR:        │   fn Get(self) -> i32;
    // CHECK:STDERR:        ·   ──────────┬─────────
    // CHECK:STDERR:        ·             ╰──┤ requirement declared here [StructuralRequirementHere]
    // CHECK:STDERR:        ┆
    // CHECK:STDERR:        │   fn F(self) -> i32;
    // CHECK:STDERR:        ·   ─────────┬────────
    // CHECK:STDERR:        ·            ╰──┤ associated function F declared here [AssociatedFunctionHere]
    // CHECK:STDERR:        ┆
    // CHECK:STDERR: ->     │     alias F = HasGet.Get;
    // CHECK:STDERR:        ·           ┳
    // CHECK:STDERR:        ·           ┗━━┫ error: associated function F implemented by non-function
    // CHECK:STDERR:        ·              ┃        [ImplFunctionWithNonFunction]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    alias F = HasGet.Get;
    fn Mk() -> D { return {}; }
  }
}

fn Use(c: C, d: D) -> i32 {
  return c.(I.F)() + d.F();
}

template constraint HasF {
  fn F(self) -> i32;
}

fn ViaHasF[template T: HasF](x: T) -> i32 { return x.F(); }

// CHECK:STDERR:        ╭─┤ fail_impl_member_alias.carbon:[[@LINE+22]]:42
// CHECK:STDERR:        │   fn F(self) -> i32;
// CHECK:STDERR:        ·   ─────────┬────────
// CHECK:STDERR:        ·            ╰──┤ requirement declared here [StructuralRequirementHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ fn ViaHasF[template T: HasF](x: T) -> i32 { return x.F(); }
// CHECK:STDERR:        · ─────────────────────┬─────────────────────
// CHECK:STDERR:        ·                      ╰──┤ while deducing parameters of generic declared here
// CHECK:STDERR:        ·                         │ [DeductionGenericHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn UseStructurally(d: D) -> i32 { return ViaHasF(d); }
// CHECK:STDERR:        ·                                          ┳━━━━━━━━━
// CHECK:STDERR:        ·                                          ┗━━┫ error: cannot convert type `D`
// CHECK:STDERR:        ·                                          │  ┃        into type implementing
// CHECK:STDERR:        ·                                          │  ┃        `HasF`
// CHECK:STDERR:        ·                                          │  ┃        [ConversionFailureTypeToFacet]
// CHECK:STDERR:        ·                                          ╰────┤ member `F` of type `D` does not
// CHECK:STDERR:        ·                                               │ match the signature required by
// CHECK:STDERR:        ·                                               │ template constraint `HasF`
// CHECK:STDERR:        ·                                               │ [StructuralMemberMismatch]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn UseStructurally(d: D) -> i32 { return ViaHasF(d); }

interface I2 {
  fn Get(self) -> i32;
}

interface OnlyF {
  fn F(self) -> i32;
}

class E {
  extend impl as I2 {
    fn Get(unused self) -> i32 { return 6; }
  }
}

impl E as OnlyF {
  // CHECK:STDERR:        ╭─┤ fail_impl_member_alias.carbon:[[@LINE+11]]:9
  // CHECK:STDERR:        │   fn F(self) -> i32;
  // CHECK:STDERR:        ·   ─────────┬────────
  // CHECK:STDERR:        ·            ╰──┤ associated function F declared here [AssociatedFunctionHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   alias F = I2.Get;
  // CHECK:STDERR:        ·         ┳
  // CHECK:STDERR:        ·         ┗━━┫ error: associated function F implemented by non-function
  // CHECK:STDERR:        ·            ┃        [ImplFunctionWithNonFunction]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  alias F = I2.Get;
}

// --- fail_requirement_as_value.carbon
library "[[@TEST_NAME]]";

// A requirement named with no type that satisfies it is refused as a value
// (D-SC-20 as amended at fill round 4, review finding BLOCKER-1: passed to a
// function, it checked clean and aborted lowering at its `.Self`-symbolic
// type). Since fill round 5 its type is the concrete
// `StructuralRequirementType`, and `Convert` rejects any value whose type is,
// or holds as a tuple, struct or array element or under `const` (since fill
// round 7), a requirement's type: an expression statement, an argument, and an
// element of a tuple or struct literal. A value that deduction built has no
// location of its own, so the error is at the conversion (round 5, review 1
// finding MINOR-1); an overload candidate rejects it silently, so only the
// overload set's error is reported (review 2 finding MINOR-2).
template constraint HasN {
  fn N() -> i32;
}

template constraint HasGet {
  fn Get(self) -> i32;
}

template constraint Has(X: type) {
  fn N() -> X;
}

interface J {}

fn Take[T: type](unused f: T) -> i32 { return 1; }

// CHECK:STDERR:        ╭─┤ fail_requirement_as_value.carbon:[[@LINE+12]]:18
// CHECK:STDERR:        │   fn N() -> i32;
// CHECK:STDERR:        ·   ───────┬──────
// CHECK:STDERR:        ·          ╰──┤ requirement declared here [StructuralRequirementHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn Statement() { HasN.N; }
// CHECK:STDERR:        ·                  ┳━━━━━
// CHECK:STDERR:        ·                  ┗━━┫ error: requirement `N` of template constraint `HasN` can
// CHECK:STDERR:        ·                     ┃        only be used through a type that satisfies it
// CHECK:STDERR:        ·                     ┃        [StructuralRequirementUsed]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Statement() { HasN.N; }

// CHECK:STDERR:        ╭─┤ fail_requirement_as_value.carbon:[[@LINE+18]]:31
// CHECK:STDERR:        │   fn N() -> i32;
// CHECK:STDERR:        ·   ───────┬──────
// CHECK:STDERR:        ·          ╰──┤ requirement declared here [StructuralRequirementHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ fn Take[T: type](unused f: T) -> i32 { return 1; }
// CHECK:STDERR:        ·                         ──┬─
// CHECK:STDERR:        ·                           ╰──┤ initializing function parameter
// CHECK:STDERR:        ·                              │ [InCallToFunctionParam]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn Arg() -> i32 { return Take(HasN.N); }
// CHECK:STDERR:        ·                               ┳━━━━━
// CHECK:STDERR:        ·                               ┗━━┫ error: requirement `N` of template constraint
// CHECK:STDERR:        ·                                  ┃        `HasN` can only be used through a type
// CHECK:STDERR:        ·                                  ┃        that satisfies it
// CHECK:STDERR:        ·                                  ┃        [StructuralRequirementUsed]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Arg() -> i32 { return Take(HasN.N); }

// CHECK:STDERR:        ╭─┤ fail_requirement_as_value.carbon:[[@LINE+19]]:34
// CHECK:STDERR:        │   fn Get(self) -> i32;
// CHECK:STDERR:        ·   ──────────┬─────────
// CHECK:STDERR:        ·             ╰──┤ requirement declared here [StructuralRequirementHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ fn Take[T: type](unused f: T) -> i32 { return 1; }
// CHECK:STDERR:        ·                         ──┬─
// CHECK:STDERR:        ·                           ╰──┤ initializing function parameter
// CHECK:STDERR:        ·                              │ [InCallToFunctionParam]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn Method() -> i32 { return Take(HasGet.Get); }
// CHECK:STDERR:        ·                                  ┳━━━━━━━━━
// CHECK:STDERR:        ·                                  ┗━━┫ error: requirement `Get` of template
// CHECK:STDERR:        ·                                     ┃        constraint `HasGet` can only be
// CHECK:STDERR:        ·                                     ┃        used through a type that satisfies
// CHECK:STDERR:        ·                                     ┃        it
// CHECK:STDERR:        ·                                     ┃        [StructuralRequirementUsed]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Method() -> i32 { return Take(HasGet.Get); }

// CHECK:STDERR:        ╭─┤ fail_requirement_as_value.carbon:[[@LINE+20]]:45
// CHECK:STDERR:        │   fn N() -> X;
// CHECK:STDERR:        ·   ──────┬─────
// CHECK:STDERR:        ·         ╰──┤ requirement declared here [StructuralRequirementHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ fn Take[T: type](unused f: T) -> i32 { return 1; }
// CHECK:STDERR:        ·                         ──┬─
// CHECK:STDERR:        ·                           ╰──┤ initializing function parameter
// CHECK:STDERR:        ·                              │ [InCallToFunctionParam]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn GenericConstraint() -> i32 { return Take(Has(i32).N); }
// CHECK:STDERR:        ·                                             ┳━━━━━━━━━
// CHECK:STDERR:        ·                                             ┗━━┫ error: requirement `N` of
// CHECK:STDERR:        ·                                                ┃        template constraint
// CHECK:STDERR:        ·                                                ┃        `Has` can only be used
// CHECK:STDERR:        ·                                                ┃        through a type that
// CHECK:STDERR:        ·                                                ┃        satisfies it
// CHECK:STDERR:        ·                                                ┃        [StructuralRequirementUsed]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn GenericConstraint() -> i32 { return Take(Has(i32).N); }

// CHECK:STDERR:        ╭─┤ fail_requirement_as_value.carbon:[[@LINE+19]]:37
// CHECK:STDERR:        │   fn Get(self) -> i32;
// CHECK:STDERR:        ·   ──────────┬─────────
// CHECK:STDERR:        ·             ╰──┤ requirement declared here [StructuralRequirementHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ fn Take[T: type](unused f: T) -> i32 { return 1; }
// CHECK:STDERR:        ·                         ──┬─
// CHECK:STDERR:        ·                           ╰──┤ initializing function parameter
// CHECK:STDERR:        ·                              │ [InCallToFunctionParam]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn FacetType() -> i32 { return Take((HasGet & J).Get); }
// CHECK:STDERR:        ·                                     ┳━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                                     ┗━━┫ error: requirement `Get` of template
// CHECK:STDERR:        ·                                        ┃        constraint `HasGet` can only be
// CHECK:STDERR:        ·                                        ┃        used through a type that
// CHECK:STDERR:        ·                                        ┃        satisfies it
// CHECK:STDERR:        ·                                        ┃        [StructuralRequirementUsed]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn FacetType() -> i32 { return Take((HasGet & J).Get); }

// CHECK:STDERR:        ╭─┤ fail_requirement_as_value.carbon:[[@LINE+19]]:41
// CHECK:STDERR:        │   fn N() -> i32;
// CHECK:STDERR:        ·   ───────┬──────
// CHECK:STDERR:        ·          ╰──┤ requirement declared here [StructuralRequirementHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ fn Take[T: type](unused f: T) -> i32 { return 1; }
// CHECK:STDERR:        ·                         ──┬─
// CHECK:STDERR:        ·                           ╰──┤ initializing function parameter
// CHECK:STDERR:        ·                              │ [InCallToFunctionParam]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn TupleElement() -> i32 { return Take((HasN.N, 1)); }
// CHECK:STDERR:        ·                                         ┳━━━━━
// CHECK:STDERR:        ·                                         ┗━━┫ error: requirement `N` of template
// CHECK:STDERR:        ·                                            ┃        constraint `HasN` can only
// CHECK:STDERR:        ·                                            ┃        be used through a type that
// CHECK:STDERR:        ·                                            ┃        satisfies it
// CHECK:STDERR:        ·                                            ┃        [StructuralRequirementUsed]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn TupleElement() -> i32 { return Take((HasN.N, 1)); }

// CHECK:STDERR:        ╭─┤ fail_requirement_as_value.carbon:[[@LINE+20]]:45
// CHECK:STDERR:        │   fn N() -> i32;
// CHECK:STDERR:        ·   ───────┬──────
// CHECK:STDERR:        ·          ╰──┤ requirement declared here [StructuralRequirementHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ fn Take[T: type](unused f: T) -> i32 { return 1; }
// CHECK:STDERR:        ·                         ──┬─
// CHECK:STDERR:        ·                           ╰──┤ initializing function parameter
// CHECK:STDERR:        ·                              │ [InCallToFunctionParam]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn StructField() -> i32 { return Take({.f = HasN.N}); }
// CHECK:STDERR:        ·                                             ┳━━━━━
// CHECK:STDERR:        ·                                             ┗━━┫ error: requirement `N` of
// CHECK:STDERR:        ·                                                ┃        template constraint
// CHECK:STDERR:        ·                                                ┃        `HasN` can only be used
// CHECK:STDERR:        ·                                                ┃        through a type that
// CHECK:STDERR:        ·                                                ┃        satisfies it
// CHECK:STDERR:        ·                                                ┃        [StructuralRequirementUsed]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn StructField() -> i32 { return Take({.f = HasN.N}); }

fn TemplateParam[template U: type](unused template f: U) -> i32 { return 1; }

// CHECK:STDERR:        ╭─┤ fail_requirement_as_value.carbon:[[@LINE+19]]:41
// CHECK:STDERR:        │   fn N() -> i32;
// CHECK:STDERR:        ·   ───────┬──────
// CHECK:STDERR:        ·          ╰──┤ requirement declared here [StructuralRequirementHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ fn TemplateParam[template U: type](unused template f: U) -> i32 { return 1; }
// CHECK:STDERR:        · ─────────────────────────┬───────────────────────────────────────
// CHECK:STDERR:        ·                          ╰──┤ while deducing parameters of generic declared here
// CHECK:STDERR:        ·                             │ [DeductionGenericHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn TemplateValueParam() -> i32 { return TemplateParam(HasN.N); }
// CHECK:STDERR:        ·                                         ┳━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                                         ┗━━┫ error: requirement `N` of template
// CHECK:STDERR:        ·                                            ┃        constraint `HasN` can only
// CHECK:STDERR:        ·                                            ┃        be used through a type that
// CHECK:STDERR:        ·                                            ┃        satisfies it
// CHECK:STDERR:        ·                                            ┃        [StructuralRequirementUsed]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn TemplateValueParam() -> i32 { return TemplateParam(HasN.N); }

fn GenericParam[U: type](unused generic f: U) -> i32 { return 1; }

// CHECK:STDERR:        ╭─┤ fail_requirement_as_value.carbon:[[@LINE+19]]:40
// CHECK:STDERR:        │   fn N() -> i32;
// CHECK:STDERR:        ·   ───────┬──────
// CHECK:STDERR:        ·          ╰──┤ requirement declared here [StructuralRequirementHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ fn GenericParam[U: type](unused generic f: U) -> i32 { return 1; }
// CHECK:STDERR:        · ─────────────────────────┬────────────────────────────
// CHECK:STDERR:        ·                          ╰──┤ while deducing parameters of generic declared here
// CHECK:STDERR:        ·                             │ [DeductionGenericHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn GenericValueParam() -> i32 { return GenericParam(HasN.N); }
// CHECK:STDERR:        ·                                        ┳━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                                        ┗━━┫ error: requirement `N` of template
// CHECK:STDERR:        ·                                           ┃        constraint `HasN` can only be
// CHECK:STDERR:        ·                                           ┃        used through a type that
// CHECK:STDERR:        ·                                           ┃        satisfies it
// CHECK:STDERR:        ·                                           ┃        [StructuralRequirementUsed]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn GenericValueParam() -> i32 { return GenericParam(HasN.N); }

overload fn P(unused x: i32) -> i32 { return 1; }
overload fn P[T: type](unused f: T) -> i32 { return 2; }

// CHECK:STDERR:        ╭─┤ fail_requirement_as_value.carbon:[[@LINE+17]]:31
// CHECK:STDERR:        │ overload fn P(unused x: i32) -> i32 { return 1; }
// CHECK:STDERR:        · ────────┬────────────────────────────
// CHECK:STDERR:        ·         ╰──┤ candidate has a parameter its argument cannot implicitly convert to
// CHECK:STDERR:        ·            │ [OverloadCandidateRejected]
// CHECK:STDERR:        │ overload fn P[T: type](unused f: T) -> i32 { return 2; }
// CHECK:STDERR:        · ────────┬───────────────────────────────────
// CHECK:STDERR:        ·         ╰──┤ candidate has a parameter its argument cannot implicitly convert to
// CHECK:STDERR:        ·            │ [OverloadCandidateRejected]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn Overload() -> i32 { return P(HasN.N); }
// CHECK:STDERR:        ·                               ┳━━━━━━━━
// CHECK:STDERR:        ·                               ┗━━┫ error: no member of overload set `P` accepts
// CHECK:STDERR:        ·                                  ┃        this call
// CHECK:STDERR:        ·                                  ┃        [OverloadNoMatch]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Overload() -> i32 { return P(HasN.N); }

// A tuple index of a refused tuple is not diagnosed again (round 6's review 2
// finding MINOR-3: it added "type `<error>` does not support tuple indexing").
// CHECK:STDERR:        ╭─┤ fail_requirement_as_value.carbon:[[@LINE+13]]:34
// CHECK:STDERR:        │   fn N() -> i32;
// CHECK:STDERR:        ·   ───────┬──────
// CHECK:STDERR:        ·          ╰──┤ requirement declared here [StructuralRequirementHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn TupleIndex() -> i32 { return (HasN.N, 1).1; }
// CHECK:STDERR:        ·                                  ┳━━━━━
// CHECK:STDERR:        ·                                  ┗━━┫ error: requirement `N` of template
// CHECK:STDERR:        ·                                     ┃        constraint `HasN` can only be used
// CHECK:STDERR:        ·                                     ┃        through a type that satisfies it
// CHECK:STDERR:        ·                                     ┃        [StructuralRequirementUsed]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn TupleIndex() -> i32 { return (HasN.N, 1).1; }

// --- fail_requirement_through_checked_binding_as_value.carbon
library "[[@TEST_NAME]]";

// Found through a checked binding's facet type, by `extend require`, a
// requirement is not a value either, by itself or bound to an object (fill
// round 4: the bound method checked clean and aborted lowering of the
// specific).
template constraint HasN {
  fn N() -> i32;
}

template constraint HasGet {
  fn Get(self) -> i32;
}

interface I {
  extend require impls HasN;
}

interface K {
  extend require impls HasGet;
}

fn Take[T: type](unused f: T) -> i32 { return 1; }

// CHECK:STDERR:        ╭─┤ fail_requirement_through_checked_binding_as_value.carbon:[[@LINE+20]]:50
// CHECK:STDERR:        │   fn N() -> i32;
// CHECK:STDERR:        ·   ───────┬──────
// CHECK:STDERR:        ·          ╰──┤ requirement declared here [StructuralRequirementHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ fn Take[T: type](unused f: T) -> i32 { return 1; }
// CHECK:STDERR:        ·                         ──┬─
// CHECK:STDERR:        ·                           ╰──┤ initializing function parameter
// CHECK:STDERR:        ·                              │ [InCallToFunctionParam]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn Assoc[T: I](unused x: T) -> i32 { return Take(T.N); }
// CHECK:STDERR:        ·                                                  ┳━━
// CHECK:STDERR:        ·                                                  ┗━━┫ error: requirement `N` of
// CHECK:STDERR:        ·                                                     ┃        template constraint
// CHECK:STDERR:        ·                                                     ┃        `HasN` can only be
// CHECK:STDERR:        ·                                                     ┃        used through a type
// CHECK:STDERR:        ·                                                     ┃        that satisfies it
// CHECK:STDERR:        ·                                                     ┃        [StructuralRequirementUsed]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Assoc[T: I](unused x: T) -> i32 { return Take(T.N); }

// CHECK:STDERR:        ╭─┤ fail_requirement_through_checked_binding_as_value.carbon:[[@LINE+20]]:43
// CHECK:STDERR:        │   fn Get(self) -> i32;
// CHECK:STDERR:        ·   ──────────┬─────────
// CHECK:STDERR:        ·             ╰──┤ requirement declared here [StructuralRequirementHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ fn Take[T: type](unused f: T) -> i32 { return 1; }
// CHECK:STDERR:        ·                         ──┬─
// CHECK:STDERR:        ·                           ╰──┤ initializing function parameter
// CHECK:STDERR:        ·                              │ [InCallToFunctionParam]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn Bound[T: K](x: T) -> i32 { return Take(x.Get); }
// CHECK:STDERR:        ·                                           ┳━━━━
// CHECK:STDERR:        ·                                           ┗━━┫ error: requirement `Get` of
// CHECK:STDERR:        ·                                              ┃        template constraint
// CHECK:STDERR:        ·                                              ┃        `HasGet` can only be used
// CHECK:STDERR:        ·                                              ┃        through a type that
// CHECK:STDERR:        ·                                              ┃        satisfies it
// CHECK:STDERR:        ·                                              ┃        [StructuralRequirementUsed]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Bound[T: K](x: T) -> i32 { return Take(x.Get); }

// CHECK:STDERR:        ╭─┤ fail_requirement_through_checked_binding_as_value.carbon:[[@LINE+22]]:51
// CHECK:STDERR:        │   fn Get(self) -> i32;
// CHECK:STDERR:        ·   ──────────┬─────────
// CHECK:STDERR:        ·             ╰──┤ requirement declared here [StructuralRequirementHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ fn Take[T: type](unused f: T) -> i32 { return 1; }
// CHECK:STDERR:        ·                         ──┬─
// CHECK:STDERR:        ·                           ╰──┤ initializing function parameter
// CHECK:STDERR:        ·                              │ [InCallToFunctionParam]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn BoundInTuple[T: K](x: T) -> i32 { return Take((x.Get, 1)); }
// CHECK:STDERR:        ·                                                   ┳━━━━
// CHECK:STDERR:        ·                                                   ┗━━┫ error: requirement `Get`
// CHECK:STDERR:        ·                                                      ┃        of template
// CHECK:STDERR:        ·                                                      ┃        constraint
// CHECK:STDERR:        ·                                                      ┃        `HasGet` can only
// CHECK:STDERR:        ·                                                      ┃        be used through a
// CHECK:STDERR:        ·                                                      ┃        type that
// CHECK:STDERR:        ·                                                      ┃        satisfies it
// CHECK:STDERR:        ·                                                      ┃        [StructuralRequirementUsed]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn BoundInTuple[T: K](x: T) -> i32 { return Take((x.Get, 1)); }

// CHECK:STDERR:        ╭─┤ fail_requirement_through_checked_binding_as_value.carbon:[[@LINE+24]]:57
// CHECK:STDERR:        │   fn Get(self) -> i32;
// CHECK:STDERR:        ·   ──────────┬─────────
// CHECK:STDERR:        ·             ╰──┤ requirement declared here [StructuralRequirementHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ fn Take[T: type](unused f: T) -> i32 { return 1; }
// CHECK:STDERR:        ·                         ──┬─
// CHECK:STDERR:        ·                           ╰──┤ initializing function parameter
// CHECK:STDERR:        ·                              │ [InCallToFunctionParam]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn BoundInStruct[T: K](x: T) -> i32 { return Take({.a = x.Get}); }
// CHECK:STDERR:        ·                                                         ┳━━━━
// CHECK:STDERR:        ·                                                         ┗━━┫ error: requirement
// CHECK:STDERR:        ·                                                            ┃        `Get` of
// CHECK:STDERR:        ·                                                            ┃        template
// CHECK:STDERR:        ·                                                            ┃        constraint
// CHECK:STDERR:        ·                                                            ┃        `HasGet` can
// CHECK:STDERR:        ·                                                            ┃        only be used
// CHECK:STDERR:        ·                                                            ┃        through a
// CHECK:STDERR:        ·                                                            ┃        type that
// CHECK:STDERR:        ·                                                            ┃        satisfies it
// CHECK:STDERR:        ·                                                            ┃        [StructuralRequirementUsed]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn BoundInStruct[T: K](x: T) -> i32 { return Take({.a = x.Get}); }

// --- fail_requirement_through_template_instantiation.carbon
library "[[@TEST_NAME]]";

// A template's member access on its type parameter is replayed at
// instantiation; with a facet type as the argument, `T.N` names the requirement
// with no self type, as `HasN.N` does, and has the same concrete type. Each
// value use is then rejected where the template converts it (D-SC-20 as
// amended at fill round 5, review 1 findings BLOCKER-1 and MAJOR-2: a tuple or
// struct holding it checked clean and aborted lowering, and a discarded one was
// accepted). The same templates instantiated with a class are
// lower/testdata/template/template_constraint.carbon,
// `requirement_through_template_instantiation`.
template constraint HasN {
  fn N() -> i32;
}

template constraint HasGet {
  fn Get(self) -> i32;
}

interface J {}

fn Take[T: type](unused f: T) -> i32 { return 1; }

fn Tuple(template T: type) -> i32 { return Take((T.N, 1)); }
// CHECK:STDERR:        ╭─┤ fail_requirement_through_template_instantiation.carbon:[[@LINE+25]]:31
// CHECK:STDERR:        │   fn N() -> i32;
// CHECK:STDERR:        ·   ───────┬──────
// CHECK:STDERR:        ·          ╰──┤ requirement declared here [StructuralRequirementHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ fn Take[T: type](unused f: T) -> i32 { return 1; }
// CHECK:STDERR:        ·                         ──┬─
// CHECK:STDERR:        ·                           ╰──┤ initializing function parameter
// CHECK:STDERR:        ·                              │ [InCallToFunctionParam]
// CHECK:STDERR:        │
// CHECK:STDERR:        │ fn Tuple(template T: type) -> i32 { return Take((T.N, 1)); }
// CHECK:STDERR:        ·                                                 ┬───────
// CHECK:STDERR:        ·                                                 ╰──┤ requirement `N` of template
// CHECK:STDERR:        ·                                                    │ constraint `HasN` can only
// CHECK:STDERR:        ·                                                    │ be used through a type that
// CHECK:STDERR:        ·                                                    │ satisfies it
// CHECK:STDERR:        ·                                                    │ [StructuralRequirementUsed]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn UseTuple() -> i32 { return Tuple(HasN); }
// CHECK:STDERR:        ·                               ┳━━━━
// CHECK:STDERR:        ·                               ┗━━┫ error: unable to monomorphize specific
// CHECK:STDERR:        ·                                  ┃        `Tuple(HasN)`
// CHECK:STDERR:        ·                                  ┃        [ResolvingSpecificHere]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn UseTuple() -> i32 { return Tuple(HasN); }

fn Struct(template T: type) -> i32 { return Take({.f = T.N}); }
// CHECK:STDERR:        ╭─┤ fail_requirement_through_template_instantiation.carbon:[[@LINE+25]]:32
// CHECK:STDERR:        │   fn N() -> i32;
// CHECK:STDERR:        ·   ───────┬──────
// CHECK:STDERR:        ·          ╰──┤ requirement declared here [StructuralRequirementHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ fn Take[T: type](unused f: T) -> i32 { return 1; }
// CHECK:STDERR:        ·                         ──┬─
// CHECK:STDERR:        ·                           ╰──┤ initializing function parameter
// CHECK:STDERR:        ·                              │ [InCallToFunctionParam]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ fn Struct(template T: type) -> i32 { return Take({.f = T.N}); }
// CHECK:STDERR:        ·                                                  ┬─────────
// CHECK:STDERR:        ·                                                  ╰──┤ requirement `N` of
// CHECK:STDERR:        ·                                                     │ template constraint `HasN`
// CHECK:STDERR:        ·                                                     │ can only be used through a
// CHECK:STDERR:        ·                                                     │ type that satisfies it
// CHECK:STDERR:        ·                                                     │ [StructuralRequirementUsed]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn UseStruct() -> i32 { return Struct(HasN); }
// CHECK:STDERR:        ·                                ┳━━━━━
// CHECK:STDERR:        ·                                ┗━━┫ error: unable to monomorphize specific
// CHECK:STDERR:        ·                                   ┃        `Struct(HasN)`
// CHECK:STDERR:        ·                                   ┃        [ResolvingSpecificHere]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn UseStruct() -> i32 { return Struct(HasN); }

fn Nested(template T: type) -> i32 {
  return Take({.a = 1, .b = ((T.N, 1), 2)});
}
// CHECK:STDERR:        ╭─┤ fail_requirement_through_template_instantiation.carbon:[[@LINE+23]]:32
// CHECK:STDERR:        │   fn N() -> i32;
// CHECK:STDERR:        ·   ───────┬──────
// CHECK:STDERR:        ·          ╰──┤ requirement declared here [StructuralRequirementHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ fn Take[T: type](unused f: T) -> i32 { return 1; }
// CHECK:STDERR:        ·                         ──┬─
// CHECK:STDERR:        ·                           ╰──┤ initializing function parameter
// CHECK:STDERR:        ·                              │ [InCallToFunctionParam]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │   return Take({.a = 1, .b = ((T.N, 1), 2)});
// CHECK:STDERR:        ·               ┬───────────────────────────
// CHECK:STDERR:        ·               ╰──┤ requirement `N` of template constraint `HasN` can only be
// CHECK:STDERR:        ·                  │ used through a type that satisfies it
// CHECK:STDERR:        ·                  │ [StructuralRequirementUsed]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn UseNested() -> i32 { return Nested(HasN); }
// CHECK:STDERR:        ·                                ┳━━━━━
// CHECK:STDERR:        ·                                ┗━━┫ error: unable to monomorphize specific
// CHECK:STDERR:        ·                                   ┃        `Nested(HasN)`
// CHECK:STDERR:        ·                                   ┃        [ResolvingSpecificHere]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn UseNested() -> i32 { return Nested(HasN); }

fn IfTuple(template T: type) -> i32 {
  return Take(if true then (T.N, 1) else (T.N, 2));
}
// CHECK:STDERR:        ╭─┤ fail_requirement_through_template_instantiation.carbon:[[@LINE+38]]:33
// CHECK:STDERR:        │   fn N() -> i32;
// CHECK:STDERR:        ·   ───────┬──────
// CHECK:STDERR:        ·          ╰──┤ requirement declared here [StructuralRequirementHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │   return Take(if true then (T.N, 1) else (T.N, 2));
// CHECK:STDERR:        ·                            ┬───────
// CHECK:STDERR:        ·                            ╰──┤ requirement `N` of template constraint `HasN`
// CHECK:STDERR:        ·                               │ can only be used through a type that satisfies
// CHECK:STDERR:        ·                               │ it
// CHECK:STDERR:        ·                               │ [StructuralRequirementUsed]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn UseIfTuple() -> i32 { return IfTuple(HasN); }
// CHECK:STDERR:        ·                                 ┳━━━━━━
// CHECK:STDERR:        ·                                 ┗━━┫ error: unable to monomorphize specific
// CHECK:STDERR:        ·                                    ┃        `IfTuple(HasN)`
// CHECK:STDERR:        ·                                    ┃        [ResolvingSpecificHere]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_requirement_through_template_instantiation.carbon:[[@LINE+19]]:33
// CHECK:STDERR:        │   fn N() -> i32;
// CHECK:STDERR:        ·   ───────┬──────
// CHECK:STDERR:        ·          ╰──┤ requirement declared here [StructuralRequirementHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │   return Take(if true then (T.N, 1) else (T.N, 2));
// CHECK:STDERR:        ·                                          ┬───────
// CHECK:STDERR:        ·                                          ╰──┤ requirement `N` of template
// CHECK:STDERR:        ·                                             │ constraint `HasN` can only be used
// CHECK:STDERR:        ·                                             │ through a type that satisfies it
// CHECK:STDERR:        ·                                             │ [StructuralRequirementUsed]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn UseIfTuple() -> i32 { return IfTuple(HasN); }
// CHECK:STDERR:        ·                                 ┳━━━━━━
// CHECK:STDERR:        ·                                 ┗━━┫ error: unable to monomorphize specific
// CHECK:STDERR:        ·                                    ┃        `IfTuple(HasN)`
// CHECK:STDERR:        ·                                    ┃        [ResolvingSpecificHere]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn UseIfTuple() -> i32 { return IfTuple(HasN); }

fn LetTuple(template T: type) -> i32 {
  let unused t: (typeof(T.N), i32) = (T.N, 1);
  return 0;
}
// CHECK:STDERR:        ╭─┤ fail_requirement_through_template_instantiation.carbon:[[@LINE+19]]:34
// CHECK:STDERR:        │   fn N() -> i32;
// CHECK:STDERR:        ·   ───────┬──────
// CHECK:STDERR:        ·          ╰──┤ requirement declared here [StructuralRequirementHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │   let unused t: (typeof(T.N), i32) = (T.N, 1);
// CHECK:STDERR:        ·                                      ┬───────
// CHECK:STDERR:        ·                                      ╰──┤ requirement `N` of template constraint
// CHECK:STDERR:        ·                                         │ `HasN` can only be used through a type
// CHECK:STDERR:        ·                                         │ that satisfies it
// CHECK:STDERR:        ·                                         │ [StructuralRequirementUsed]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn UseLetTuple() -> i32 { return LetTuple(HasN); }
// CHECK:STDERR:        ·                                  ┳━━━━━━━
// CHECK:STDERR:        ·                                  ┗━━┫ error: unable to monomorphize specific
// CHECK:STDERR:        ·                                     ┃        `LetTuple(HasN)`
// CHECK:STDERR:        ·                                     ┃        [ResolvingSpecificHere]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn UseLetTuple() -> i32 { return LetTuple(HasN); }

fn MethodTuple(template T: type) -> i32 { return Take((T.Get, 1)); }
// CHECK:STDERR:        ╭─┤ fail_requirement_through_template_instantiation.carbon:[[@LINE+26]]:37
// CHECK:STDERR:        │   fn Get(self) -> i32;
// CHECK:STDERR:        ·   ──────────┬─────────
// CHECK:STDERR:        ·             ╰──┤ requirement declared here [StructuralRequirementHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ fn Take[T: type](unused f: T) -> i32 { return 1; }
// CHECK:STDERR:        ·                         ──┬─
// CHECK:STDERR:        ·                           ╰──┤ initializing function parameter
// CHECK:STDERR:        ·                              │ [InCallToFunctionParam]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ fn MethodTuple(template T: type) -> i32 { return Take((T.Get, 1)); }
// CHECK:STDERR:        ·                                                       ┬─────────
// CHECK:STDERR:        ·                                                       ╰──┤ requirement `Get` of
// CHECK:STDERR:        ·                                                          │ template constraint
// CHECK:STDERR:        ·                                                          │ `HasGet` can only be
// CHECK:STDERR:        ·                                                          │ used through a type
// CHECK:STDERR:        ·                                                          │ that satisfies it
// CHECK:STDERR:        ·                                                          │ [StructuralRequirementUsed]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn UseMethodTuple() -> i32 { return MethodTuple(HasGet & J); }
// CHECK:STDERR:        ·                                     ┳━━━━━━━━━━
// CHECK:STDERR:        ·                                     ┗━━┫ error: unable to monomorphize specific
// CHECK:STDERR:        ·                                        ┃        `MethodTuple(J & HasGet)`
// CHECK:STDERR:        ·                                        ┃        [ResolvingSpecificHere]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn UseMethodTuple() -> i32 { return MethodTuple(HasGet & J); }

fn Discard(template T: type) -> i32 {
  T.N;
  return 0;
}
// CHECK:STDERR:        ╭─┤ fail_requirement_through_template_instantiation.carbon:[[@LINE+18]]:33
// CHECK:STDERR:        │   fn N() -> i32;
// CHECK:STDERR:        ·   ───────┬──────
// CHECK:STDERR:        ·          ╰──┤ requirement declared here [StructuralRequirementHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │   T.N;
// CHECK:STDERR:        ·   ┬──
// CHECK:STDERR:        ·   ╰──┤ requirement `N` of template constraint `HasN` can only be used through a
// CHECK:STDERR:        ·      │ type that satisfies it
// CHECK:STDERR:        ·      │ [StructuralRequirementUsed]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn UseDiscard() -> i32 { return Discard(HasN); }
// CHECK:STDERR:        ·                                 ┳━━━━━━
// CHECK:STDERR:        ·                                 ┗━━┫ error: unable to monomorphize specific
// CHECK:STDERR:        ·                                    ┃        `Discard(HasN)`
// CHECK:STDERR:        ·                                    ┃        [ResolvingSpecificHere]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn UseDiscard() -> i32 { return Discard(HasN); }

fn DiscardTuple(template T: type) -> i32 {
  (T.N, 1);
  return 0;
}
// CHECK:STDERR:        ╭─┤ fail_requirement_through_template_instantiation.carbon:[[@LINE+18]]:38
// CHECK:STDERR:        │   fn N() -> i32;
// CHECK:STDERR:        ·   ───────┬──────
// CHECK:STDERR:        ·          ╰──┤ requirement declared here [StructuralRequirementHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │   (T.N, 1);
// CHECK:STDERR:        ·   ┬───────
// CHECK:STDERR:        ·   ╰──┤ requirement `N` of template constraint `HasN` can only be used through a
// CHECK:STDERR:        ·      │ type that satisfies it
// CHECK:STDERR:        ·      │ [StructuralRequirementUsed]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn UseDiscardTuple() -> i32 { return DiscardTuple(HasN); }
// CHECK:STDERR:        ·                                      ┳━━━━━━━━━━━
// CHECK:STDERR:        ·                                      ┗━━┫ error: unable to monomorphize specific
// CHECK:STDERR:        ·                                         ┃        `DiscardTuple(HasN)`
// CHECK:STDERR:        ·                                         ┃        [ResolvingSpecificHere]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn UseDiscardTuple() -> i32 { return DiscardTuple(HasN); }

fn DiscardStruct(template T: type) -> i32 {
  {.a = T.N};
  return 0;
}
// CHECK:STDERR:        ╭─┤ fail_requirement_through_template_instantiation.carbon:[[@LINE+18]]:39
// CHECK:STDERR:        │   fn N() -> i32;
// CHECK:STDERR:        ·   ───────┬──────
// CHECK:STDERR:        ·          ╰──┤ requirement declared here [StructuralRequirementHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │   {.a = T.N};
// CHECK:STDERR:        ·   ┬─────────
// CHECK:STDERR:        ·   ╰──┤ requirement `N` of template constraint `HasN` can only be used through a
// CHECK:STDERR:        ·      │ type that satisfies it
// CHECK:STDERR:        ·      │ [StructuralRequirementUsed]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn UseDiscardStruct() -> i32 { return DiscardStruct(HasN); }
// CHECK:STDERR:        ·                                       ┳━━━━━━━━━━━━
// CHECK:STDERR:        ·                                       ┗━━┫ error: unable to monomorphize
// CHECK:STDERR:        ·                                          ┃        specific `DiscardStruct(HasN)`
// CHECK:STDERR:        ·                                          ┃        [ResolvingSpecificHere]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn UseDiscardStruct() -> i32 { return DiscardStruct(HasN); }

class Box(template FT: type) {
  fn F() -> i32 { return Take((FT.N, 1)); }
}
// CHECK:STDERR:        ╭─┤ fail_requirement_through_template_instantiation.carbon:[[@LINE+23]]:29
// CHECK:STDERR:        │   fn N() -> i32;
// CHECK:STDERR:        ·   ───────┬──────
// CHECK:STDERR:        ·          ╰──┤ requirement declared here [StructuralRequirementHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ fn Take[T: type](unused f: T) -> i32 { return 1; }
// CHECK:STDERR:        ·                         ──┬─
// CHECK:STDERR:        ·                           ╰──┤ initializing function parameter
// CHECK:STDERR:        ·                              │ [InCallToFunctionParam]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │   fn F() -> i32 { return Take((FT.N, 1)); }
// CHECK:STDERR:        ·                               ┬────────
// CHECK:STDERR:        ·                               ╰──┤ requirement `N` of template constraint `HasN`
// CHECK:STDERR:        ·                                  │ can only be used through a type that
// CHECK:STDERR:        ·                                  │ satisfies it
// CHECK:STDERR:        ·                                  │ [StructuralRequirementUsed]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn UseBox() -> i32 { return Box(HasN).F(); }
// CHECK:STDERR:        ·                             ━━━┳━━━━━━━
// CHECK:STDERR:        ·                                ┗━━┫ error: unable to monomorphize specific `F()`
// CHECK:STDERR:        ·                                   ┃        [ResolvingSpecificHere]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn UseBox() -> i32 { return Box(HasN).F(); }

// --- fail_requirement_typeof_value.carbon
library "[[@TEST_NAME]]";

// `typeof` of a requirement named with no self type is its concrete type
// (D-SC-20 as amended at fill round 5, review 1 finding BLOCKER-2 and review 2
// finding BLOCKER-1: the type was `.Self`-symbolic, and a parameter of it
// aborted lowering). The type has no values: a parameter, a field read and a
// return of it are value uses, rejected as above. Uses of the type itself are
// template_constraint_compound_access.carbon, `requirement_typeof`.
template constraint HasN {
  fn N() -> i32;
}

fn Take[T: type](unused f: T) -> i32 { return 1; }

// CHECK:STDERR:        ╭─┤ fail_requirement_typeof_value.carbon:[[@LINE+12]]:17
// CHECK:STDERR:        │   fn N() -> i32;
// CHECK:STDERR:        ·   ───────┬──────
// CHECK:STDERR:        ·          ╰──┤ requirement declared here [StructuralRequirementHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn Param(unused f: typeof(HasN.N)) {}
// CHECK:STDERR:        ·                 ┳━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                 ┗━━┫ error: requirement `N` of template constraint `HasN` can
// CHECK:STDERR:        ·                    ┃        only be used through a type that satisfies it
// CHECK:STDERR:        ·                    ┃        [StructuralRequirementUsed]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Param(unused f: typeof(HasN.N)) {}

class W {
  var f: typeof(HasN.N);
}

// CHECK:STDERR:        ╭─┤ fail_requirement_typeof_value.carbon:[[@LINE+14]]:37
// CHECK:STDERR:        │   fn N() -> i32;
// CHECK:STDERR:        ·   ───────┬──────
// CHECK:STDERR:        ·          ╰──┤ requirement declared here [StructuralRequirementHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn Field(w: W) -> i32 { return Take(w.f); }
// CHECK:STDERR:        ·                                     ┳━━
// CHECK:STDERR:        ·                                     ┗━━┫ error: requirement `N` of template
// CHECK:STDERR:        ·                                        ┃        constraint `HasN` can only be
// CHECK:STDERR:        ·                                        ┃        used through a type that
// CHECK:STDERR:        ·                                        ┃        satisfies it
// CHECK:STDERR:        ·                                        ┃        [StructuralRequirementUsed]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Field(w: W) -> i32 { return Take(w.f); }

// CHECK:STDERR:        ╭─┤ fail_requirement_typeof_value.carbon:[[@LINE+14]]:40
// CHECK:STDERR:        │   fn N() -> i32;
// CHECK:STDERR:        ·   ───────┬──────
// CHECK:STDERR:        ·          ╰──┤ requirement declared here [StructuralRequirementHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn Return() -> typeof(HasN.N) { return HasN.N; }
// CHECK:STDERR:        ·                                        ┳━━━━━
// CHECK:STDERR:        ·                                        ┗━━┫ error: requirement `N` of template
// CHECK:STDERR:        ·                                           ┃        constraint `HasN` can only be
// CHECK:STDERR:        ·                                           ┃        used through a type that
// CHECK:STDERR:        ·                                           ┃        satisfies it
// CHECK:STDERR:        ·                                           ┃        [StructuralRequirementUsed]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Return() -> typeof(HasN.N) { return HasN.N; }

impl W as Core.UnformedInit {}

fn Ref(unused ref f: typeof(HasN.N)) {}

// A field reached through a `var` is a reference: bound to a `ref` parameter it
// reads no value and is accepted (D-SC-20 as amended at fill round 6, both
// reviews' finding MAJOR-1); read as a value it is refused, and so is a
// requirement name, `ref`-tagged or not. Uses of such an object are lower
// `requirement_typeof_object`.
fn ReadField() {
  var w: W;
  Ref(ref w.f);
  // CHECK:STDERR:        ╭─┤ fail_requirement_typeof_value.carbon:[[@LINE+13]]:34
  // CHECK:STDERR:        │   fn N() -> i32;
  // CHECK:STDERR:        ·   ───────┬──────
  // CHECK:STDERR:        ·          ╰──┤ requirement declared here [StructuralRequirementHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   let unused v: typeof(HasN.N) = w.f;
  // CHECK:STDERR:        ·                                  ┳━━
  // CHECK:STDERR:        ·                                  ┗━━┫ error: requirement `N` of template
  // CHECK:STDERR:        ·                                     ┃        constraint `HasN` can only be used
  // CHECK:STDERR:        ·                                     ┃        through a type that satisfies it
  // CHECK:STDERR:        ·                                     ┃        [StructuralRequirementUsed]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let unused v: typeof(HasN.N) = w.f;
  // CHECK:STDERR:        ╭─┤ fail_requirement_typeof_value.carbon:[[@LINE+17]]:7
  // CHECK:STDERR:        │   fn N() -> i32;
  // CHECK:STDERR:        ·   ───────┬──────
  // CHECK:STDERR:        ·          ╰──┤ requirement declared here [StructuralRequirementHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ fn Ref(unused ref f: typeof(HasN.N)) {}
  // CHECK:STDERR:        ·               ──────────┬──────────
  // CHECK:STDERR:        ·                         ╰──┤ initializing function parameter
  // CHECK:STDERR:        ·                            │ [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Ref(ref HasN.N);
  // CHECK:STDERR:        ·       ┳━━━━━━━━━
  // CHECK:STDERR:        ·       ┗━━┫ error: requirement `N` of template constraint `HasN` can only be used
  // CHECK:STDERR:        ·          ┃        through a type that satisfies it
  // CHECK:STDERR:        ·          ┃        [StructuralRequirementUsed]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Ref(ref HasN.N);
}

// The type under `const`, or as an array's element, is held as a tuple's or a
// struct's element is: a value of it is refused, a pointer to it is not
// (D-SC-20 as amended at fill round 7, round 6's review 1 finding MAJOR-1).
class V {
  var f: typeof(HasN.N);
  var a: array(typeof(HasN.N), 2);
}

impl V as Core.UnformedInit {}

// CHECK:STDERR:        ╭─┤ fail_requirement_typeof_value.carbon:[[@LINE+13]]:22
// CHECK:STDERR:        │   fn N() -> i32;
// CHECK:STDERR:        ·   ───────┬──────
// CHECK:STDERR:        ·          ╰──┤ requirement declared here [StructuralRequirementHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn ConstParam(unused v: const typeof(HasN.N)) {}
// CHECK:STDERR:        ·                      ┳━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                      ┗━━┫ error: requirement `N` of template constraint `HasN`
// CHECK:STDERR:        ·                         ┃        can only be used through a type that satisfies
// CHECK:STDERR:        ·                         ┃        it
// CHECK:STDERR:        ·                         ┃        [StructuralRequirementUsed]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn ConstParam(unused v: const typeof(HasN.N)) {}

fn ConstPointer() -> i32 {
  var v: V;
  let p: const typeof(HasN.N)* = &v.f;
  // CHECK:STDERR:        ╭─┤ fail_requirement_typeof_value.carbon:[[@LINE+17]]:15
  // CHECK:STDERR:        │   fn N() -> i32;
  // CHECK:STDERR:        ·   ───────┬──────
  // CHECK:STDERR:        ·          ╰──┤ requirement declared here [StructuralRequirementHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ fn Take[T: type](unused f: T) -> i32 { return 1; }
  // CHECK:STDERR:        ·                         ──┬─
  // CHECK:STDERR:        ·                           ╰──┤ initializing function parameter
  // CHECK:STDERR:        ·                              │ [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return Take(*p);
  // CHECK:STDERR:        ·               ┳━
  // CHECK:STDERR:        ·               ┗━━┫ error: requirement `N` of template constraint `HasN` can only
  // CHECK:STDERR:        ·                  ┃        be used through a type that satisfies it
  // CHECK:STDERR:        ·                  ┃        [StructuralRequirementUsed]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Take(*p);
}

fn ArrayLet() {
  var v: V;
  let unused a: array(typeof(HasN.N), 2) = v.a;
}

fn ArrayArg() -> i32 {
  var v: V;
  return Take(v.a);
}

// A class value is accepted: it is not converted field by field. A field
// accessed through it is read as a value (member_access.cpp acquires the value
// of a class value's field), so a field that is or holds a requirement's type,
// a tuple or struct field read only for its other element included, is reached
// through a reference to the object, as in `GetRef` (D-SC-20 as amended at fill
// round 7, round 6's review 2 finding MAJOR-1).
class E {
  var t: (typeof(HasN.N), i32);
  var s: {.f: typeof(HasN.N), .x: i32};
  // CHECK:STDERR:        ╭─┤ fail_requirement_typeof_value.carbon:[[@LINE+13]]:32
  // CHECK:STDERR:        │   fn N() -> i32;
  // CHECK:STDERR:        ·   ───────┬──────
  // CHECK:STDERR:        ·          ╰──┤ requirement declared here [StructuralRequirementHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   fn Get(self) -> i32 { return self.t.1; }
  // CHECK:STDERR:        ·                                ┳━━━━━
  // CHECK:STDERR:        ·                                ┗━━┫ error: requirement `N` of template
  // CHECK:STDERR:        ·                                   ┃        constraint `HasN` can only be used
  // CHECK:STDERR:        ·                                   ┃        through a type that satisfies it
  // CHECK:STDERR:        ·                                   ┃        [StructuralRequirementUsed]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn Get(self) -> i32 { return self.t.1; }
  fn GetRef(ref self) -> i32 { return self.t.1 + self.s.x; }
}

// CHECK:STDERR:        ╭─┤ fail_requirement_typeof_value.carbon:[[@LINE+14]]:38
// CHECK:STDERR:        │   fn N() -> i32;
// CHECK:STDERR:        ·   ───────┬──────
// CHECK:STDERR:        ·          ╰──┤ requirement declared here [StructuralRequirementHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn StructField(e: E) -> i32 { return e.s.x; }
// CHECK:STDERR:        ·                                      ┳━━
// CHECK:STDERR:        ·                                      ┗━━┫ error: requirement `N` of template
// CHECK:STDERR:        ·                                         ┃        constraint `HasN` can only be
// CHECK:STDERR:        ·                                         ┃        used through a type that
// CHECK:STDERR:        ·                                         ┃        satisfies it
// CHECK:STDERR:        ·                                         ┃        [StructuralRequirementUsed]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn StructField(e: E) -> i32 { return e.s.x; }

// A `var` parameter's storage is a reference, so its declaration is accepted;
// a call initializes it from a value, which is refused (round 6's review 2
// finding MINOR-1).
fn VarParam(var x: typeof(HasN.N)) { Ref(ref x); }

fn CallVarParam() {
  var w: W;
  // CHECK:STDERR:        ╭─┤ fail_requirement_typeof_value.carbon:[[@LINE+18]]:12
  // CHECK:STDERR:        │   fn N() -> i32;
  // CHECK:STDERR:        ·   ───────┬──────
  // CHECK:STDERR:        ·          ╰──┤ requirement declared here [StructuralRequirementHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ fn VarParam(var x: typeof(HasN.N)) { Ref(ref x); }
  // CHECK:STDERR:        ·             ──────────┬──────────
  // CHECK:STDERR:        ·                       ╰──┤ initializing function parameter
  // CHECK:STDERR:        ·                          │ [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   VarParam(w.f);
  // CHECK:STDERR:        ·            ┳━━
  // CHECK:STDERR:        ·            ┗━━┫ error: requirement `N` of template constraint `HasN` can only be
  // CHECK:STDERR:        ·            │  ┃        used through a type that satisfies it
  // CHECK:STDERR:        ·            │  ┃        [StructuralRequirementUsed]
  // CHECK:STDERR:        ·            ╰────┤ argument passed here [InCallArgForVarParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  VarParam(w.f);
}

// A template's call argument typed by its parameter is replayed at
// instantiation and refused (round 6's review 1 finding MINOR-1); a `let` typed
// by the parameter records no action and is accepted (lower
// `requirement_typeof_object`, `LetValue`).
fn TemplateDeref[template U: type](p: U*) -> i32 { return Take(*p); }

fn UseTemplateDeref() -> i32 {
  var w: W;
  // CHECK:STDERR:        ╭─┤ fail_requirement_typeof_value.carbon:[[@LINE+30]]:10
  // CHECK:STDERR:        │   fn N() -> i32;
  // CHECK:STDERR:        ·   ───────┬──────
  // CHECK:STDERR:        ·          ╰──┤ requirement declared here [StructuralRequirementHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ fn Take[T: type](unused f: T) -> i32 { return 1; }
  // CHECK:STDERR:        ·                         ──┬─
  // CHECK:STDERR:        ·                           ╰──┤ initializing function parameter
  // CHECK:STDERR:        ·                              │ [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ fn TemplateDeref[template U: type](p: U*) -> i32 { return Take(*p); }
  // CHECK:STDERR:        ·                                                                ┬─
  // CHECK:STDERR:        ·                                                                ╰──┤ requirement
  // CHECK:STDERR:        ·                                                                   │ `N` of
  // CHECK:STDERR:        ·                                                                   │ template
  // CHECK:STDERR:        ·                                                                   │ constraint
  // CHECK:STDERR:        ·                                                                   │ `HasN` can
  // CHECK:STDERR:        ·                                                                   │ only be used
  // CHECK:STDERR:        ·                                                                   │ through a
  // CHECK:STDERR:        ·                                                                   │ type that
  // CHECK:STDERR:        ·                                                                   │ satisfies it
  // CHECK:STDERR:        ·                                                                   │ [StructuralRequirementUsed]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return TemplateDeref(&w.f);
  // CHECK:STDERR:        ·          ┳━━━━━━━━━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: unable to monomorphize specific
  // CHECK:STDERR:        ·             ┃        `TemplateDeref(<type of HasN.N>)`
  // CHECK:STDERR:        ·             ┃        [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return TemplateDeref(&w.f);
}

// --- fail_nested_requirement_as_value.carbon
library "[[@TEST_NAME]]";

// A template constraint declared in a template constraint has the outer
// constraint's checked-phase `Self` among its arguments, so its requirement
// named with no self type is a value of a type symbolic in that `Self`, refused
// as `HasN.N` is (D-SC-10 as amended at fill round 7, round 6's review 1
// finding BLOCKER-1: with a template-phase `Self` each use was
// template-dependent, checked clean and aborted lowering or ran).
template constraint Outer {
  template constraint Inner {
    fn N() -> i32;
  }
}

fn Take[T: type](unused f: T) -> i32 { return 1; }

fn Init() {
  // CHECK:STDERR:        ╭─┤ fail_nested_requirement_as_value.carbon:[[@LINE+13]]:23
  // CHECK:STDERR:        │     fn N() -> i32;
  // CHECK:STDERR:        ·     ───────┬──────
  // CHECK:STDERR:        ·            ╰──┤ requirement declared here [StructuralRequirementHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   let unused x: i32 = Outer.Inner.N;
  // CHECK:STDERR:        ·                       ┳━━━━━━━━━━━━
  // CHECK:STDERR:        ·                       ┗━━┫ error: requirement `N` of template constraint `Inner`
  // CHECK:STDERR:        ·                          ┃        can only be used through a type that satisfies
  // CHECK:STDERR:        ·                          ┃        it
  // CHECK:STDERR:        ·                          ┃        [StructuralRequirementUsed]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let unused x: i32 = Outer.Inner.N;
}

// CHECK:STDERR:        ╭─┤ fail_nested_requirement_as_value.carbon:[[@LINE+12]]:18
// CHECK:STDERR:        │     fn N() -> i32;
// CHECK:STDERR:        ·     ───────┬──────
// CHECK:STDERR:        ·            ╰──┤ requirement declared here [StructuralRequirementHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn Statement() { Outer.Inner.N; }
// CHECK:STDERR:        ·                  ┳━━━━━━━━━━━━
// CHECK:STDERR:        ·                  ┗━━┫ error: requirement `N` of template constraint `Inner` can
// CHECK:STDERR:        ·                     ┃        only be used through a type that satisfies it
// CHECK:STDERR:        ·                     ┃        [StructuralRequirementUsed]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Statement() { Outer.Inner.N; }

// CHECK:STDERR:        ╭─┤ fail_nested_requirement_as_value.carbon:[[@LINE+13]]:27
// CHECK:STDERR:        │     fn N() -> i32;
// CHECK:STDERR:        ·     ───────┬──────
// CHECK:STDERR:        ·            ╰──┤ requirement declared here [StructuralRequirementHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn Call() -> i32 { return Outer.Inner.N(); }
// CHECK:STDERR:        ·                           ┳━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                           ┗━━┫ error: requirement `N` of template constraint
// CHECK:STDERR:        ·                              ┃        `Inner` can only be used through a type
// CHECK:STDERR:        ·                              ┃        that satisfies it
// CHECK:STDERR:        ·                              ┃        [StructuralRequirementUsed]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Call() -> i32 { return Outer.Inner.N(); }

// CHECK:STDERR:        ╭─┤ fail_nested_requirement_as_value.carbon:[[@LINE+18]]:31
// CHECK:STDERR:        │     fn N() -> i32;
// CHECK:STDERR:        ·     ───────┬──────
// CHECK:STDERR:        ·            ╰──┤ requirement declared here [StructuralRequirementHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ fn Take[T: type](unused f: T) -> i32 { return 1; }
// CHECK:STDERR:        ·                         ──┬─
// CHECK:STDERR:        ·                           ╰──┤ initializing function parameter
// CHECK:STDERR:        ·                              │ [InCallToFunctionParam]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn Arg() -> i32 { return Take(Outer.Inner.N); }
// CHECK:STDERR:        ·                               ┳━━━━━━━━━━━━
// CHECK:STDERR:        ·                               ┗━━┫ error: requirement `N` of template constraint
// CHECK:STDERR:        ·                                  ┃        `Inner` can only be used through a
// CHECK:STDERR:        ·                                  ┃        type that satisfies it
// CHECK:STDERR:        ·                                  ┃        [StructuralRequirementUsed]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Arg() -> i32 { return Take(Outer.Inner.N); }

// --- fail_ladder_alias.carbon
library "[[@TEST_NAME]]";

// p002200's migration-ladder blanket impl (p002200:612-619) with its member
// spelled as an alias of the requirement: rejected at the impl as above, with
// no diagnostic at the uses (fill round 3, review finding BLOCKER-1).
template constraint HasGet {
  fn Get(self) -> i32;
}

interface NewF {
  fn DoF(self) -> i32;
}

impl forall [template T: HasGet] T as NewF {
  // CHECK:STDERR:        ╭─┤ fail_ladder_alias.carbon:[[@LINE+15]]:9
  // CHECK:STDERR:        │   fn Get(self) -> i32;
  // CHECK:STDERR:        ·   ──────────┬─────────
  // CHECK:STDERR:        ·             ╰──┤ requirement declared here [StructuralRequirementHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │   fn DoF(self) -> i32;
  // CHECK:STDERR:        ·   ──────────┬─────────
  // CHECK:STDERR:        ·             ╰──┤ associated function DoF declared here [AssociatedFunctionHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   alias DoF = HasGet.Get;
  // CHECK:STDERR:        ·         ━┳━
  // CHECK:STDERR:        ·          ┗━━┫ error: associated function DoF implemented by non-function
  // CHECK:STDERR:        ·             ┃        [ImplFunctionWithNonFunction]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  alias DoF = HasGet.Get;
}

class C {
  fn Get(unused self) -> i32 { return 6; }
}

fn G[T: NewF](x: T) -> i32 { return x.(NewF.DoF)(); }

fn Test(c: C) -> i32 {
  return G(c) + c.(NewF.DoF)();
}
