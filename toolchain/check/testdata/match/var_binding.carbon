// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/match/var_binding.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/match/var_binding.carbon

// `var` case bindings (W-008 W8b): the bind pass emits per-arm `VarStorage`
// on demand in the arm's body block, so each arm gets its own object,
// initialized from the scrutinee where the arm has matched, never aliased
// across arms (docs/design/pattern_matching.md, "Pattern match control
// flow"). The binding is mutable and scoped to the arm's body and guard,
// extending fail_binding_scope's discipline.

// --- basic.carbon
library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
fn F(x: i32) -> i32 {
  match (x) {
    case var a: i32 => { a = a + 1; return a; }
  }
  return -1;
}
//@dump-sem-ir-end

// --- guard.carbon
library "[[@TEST_NAME]]";

// The guard evaluates after the bind pass, with the arm's `var` storage
// initialized; a failed guard falls through to `default`.

//@dump-sem-ir-begin
fn G(x: i32) -> i32 {
  match (x) {
    case var a: i32 if (a > 2) => { return a; }
    default => { return 0; }
  }
  return -1;
}
//@dump-sem-ir-end

// --- composition.carbon
library "[[@TEST_NAME]]";

// The design's composed shape (pattern_matching.md, "`var`":
// `case var (n: i32, m: i32)`): one `var` storage of tuple type, its
// elements bound elementwise.

//@dump-sem-ir-begin
fn H(p: (i32, i32)) -> i32 {
  match (p) {
    case var (a: i32, b: i32) => { a = a + b; return a; }
  }
  return -1;
}
//@dump-sem-ir-end

// --- mixed_element.carbon
library "[[@TEST_NAME]]";

// The design's mixed shape (pattern_matching.md, "`var`":
// `case (var n: i32, 1)`): a `var` element is irrefutable, so the test
// pass prunes it — only the sibling literal contributes a condition — and
// the bind pass initializes the element's own storage.

//@dump-sem-ir-begin
fn M(p: (i32, i32)) -> i32 {
  match (p) {
    case (var n: i32, 1) => { n = n * 2; return n; }
    default => { return 0; }
  }
  return -1;
}
//@dump-sem-ir-end

// --- fail_scope.carbon
library "[[@TEST_NAME]]";

// A `var` case binding is scoped to its own arm, exactly like a value case
// binding (fail_binding_scope.carbon).

fn S(x: i32) -> i32 {
  match (x) {
    case var a: i32 => { return a; }
    // CHECK:STDERR:        ╭─┤ fail_scope.carbon:[[@LINE+19]]:5
    // CHECK:STDERR:        │     case var a: i32 => { return a; }
    // CHECK:STDERR:        ·     ──┬─
    // CHECK:STDERR:        ·       ╰──┤ every value is matched by this prior arm
    // CHECK:STDERR:        ·          │ [MatchDefaultNeverMatchesPriorArm]
    // CHECK:STDERR:        ┆
    // CHECK:STDERR: ->     │     default => { return a; }
    // CHECK:STDERR:        ·     ┳━━━━━━
    // CHECK:STDERR:        ·     ┗━━┫ error: `default` arm never matches; every value of the scrutinee is
    // CHECK:STDERR:        ·        ┃        matched by prior arms
    // CHECK:STDERR:        ·        ┃        [MatchDefaultNeverMatches]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    // CHECK:STDERR:        ╭─┤ fail_scope.carbon:[[@LINE+6]]:25
    // CHECK:STDERR: ->     │     default => { return a; }
    // CHECK:STDERR:        ·                         ┳
    // CHECK:STDERR:        ·                         ┗━━┫ error: name `a` not found [NameNotFound]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    default => { return a; }
  }
  return -1;
}

// --- fail_todo_refutable_var.carbon
library "[[@TEST_NAME]]";

// A `var` wrapping a refutable subtree is out of slice: the test pass
// cannot prune it without silently skipping the element tests, so it stays
// behind the W4 slice gate (W-008 plan §2.4).

fn R(p: (i32, i32)) -> i32 {
  match (p) {
    // CHECK:STDERR:        ╭─┤ fail_todo_refutable_var.carbon:[[@LINE+9]]:5
    // CHECK:STDERR: ->     │     case var (5, a: i32) => { return 0; }
    // CHECK:STDERR:        ·     ━━┳━
    // CHECK:STDERR:        · ┏━━━━━┛
    // CHECK:STDERR:        · ┃ error: semantics TODO:
    // CHECK:STDERR:        · ┃        `match `case` pattern other than an integer literal, or a case guard`
    // CHECK:STDERR:        · ┃        [SemanticsTodo]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    case var (5, a: i32) => { return 0; }
    default => { return 0; }
  }
  return -1;
}

// --- fail_todo_nested_refutable_var.carbon
library "[[@TEST_NAME]]";

// A refutable `var` NESTED as a tuple element reaches the engine's own
// refutable-`var` diagnosis (the root is classified in `MatchCase`, but a
// nested element is not): same W4 slice gate, pinned at the introducer
// (W8b fix round 1).

fn N(p: ((i32, i32), i32)) -> i32 {
  match (p) {
    // CHECK:STDERR:        ╭─┤ fail_todo_nested_refutable_var.carbon:[[@LINE+9]]:5
    // CHECK:STDERR: ->     │     case (var (5, a: i32), 1) => { return 0; }
    // CHECK:STDERR:        ·     ━━┳━
    // CHECK:STDERR:        · ┏━━━━━┛
    // CHECK:STDERR:        · ┃ error: semantics TODO:
    // CHECK:STDERR:        · ┃        `match `case` pattern other than an integer literal, or a case guard`
    // CHECK:STDERR:        · ┃        [SemanticsTodo]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    case (var (5, a: i32), 1) => { return 0; }
    default => { return 0; }
  }
  return -1;
}

// --- fail_todo_var_non_tuple_scrutinee.carbon
library "[[@TEST_NAME]]";

// A `var`-wrapped tuple pattern against a NON-tuple scrutinee: the test
// pass descends through the irrefutable `var`, so the engine's
// scrutinee-typed tuple walk runs the same shape gate a bare tuple root
// gets (tuple_pattern.carbon's fail_todo_non_tuple_scrutinee), instead of
// the bind pass emitting a raw whole-tuple conversion error (W8b fix
// round 1).

fn F(x: i32) -> i32 {
  match (x) {
    // CHECK:STDERR:        ╭─┤ fail_todo_var_non_tuple_scrutinee.carbon:[[@LINE+9]]:5
    // CHECK:STDERR: ->     │     case var (a: i32, b: i32) => { return 1; }
    // CHECK:STDERR:        ·     ━━┳━
    // CHECK:STDERR:        · ┏━━━━━┛
    // CHECK:STDERR:        · ┃ error: semantics TODO:
    // CHECK:STDERR:        · ┃        `match `case` pattern other than an integer literal, or a case guard`
    // CHECK:STDERR:        · ┃        [SemanticsTodo]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    case var (a: i32, b: i32) => { return 1; }
    default => { return 0; }
  }
  return -1;
}

// --- fail_var_arity.carbon
library "[[@TEST_NAME]]";

// A `var`-wrapped tuple pattern with the wrong arity: the descending test
// pass surfaces `MatchCaseTuplePatternWrongArity` from the same
// scrutinee-typed walk the bare tuple root uses, instead of bypassing it
// (W8b fix round 1). The errored arm's bind pass is skipped, so the
// binding stays unused and warns at arm scope exit, the
// fail_pruned_subtree_shape_error shape.

fn F(p: (i32, i32)) -> i32 {
  match (p) {
    // CHECK:STDERR:        ╭─┤ fail_var_arity.carbon:[[@LINE+14]]:14
    // CHECK:STDERR: ->     │     case var (a: i32,) => { return 1; }
    // CHECK:STDERR:        ·              ┳━━━━━━━━
    // CHECK:STDERR:        ·              ┗━━┫ error: tuple pattern expects 1 element, but match scrutinee
    // CHECK:STDERR:        ·                 ┃        has 2
    // CHECK:STDERR:        ·                 ┃        [MatchCaseTuplePatternWrongArity]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    // CHECK:STDERR:        ╭─┤ fail_var_arity.carbon:[[@LINE+6]]:15
    // CHECK:STDERR: ->     │     case var (a: i32,) => { return 1; }
    // CHECK:STDERR:        ·               ━━━┳━━
    // CHECK:STDERR:        ·                  ┗━━┫ warning: binding `a` unused [UnusedBinding]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    case var (a: i32,) => { return 1; }
    default => { return 0; }
  }
  return -1;
}

// --- fail_unused_used_in_guard.carbon
library "[[@TEST_NAME]]";

// A guard use of an `unused`-marked case binding is a reachable
// `UnusedButUsed` error: the guard evaluates after the bind pass, with the
// arm's bindings in scope (W-008 plan §3.2 deviation note, W8b fix
// round 1).

fn G(x: i32) -> i32 {
  match (x) {
    // CHECK:STDERR:        ╭─┤ fail_unused_used_in_guard.carbon:[[@LINE+8]]:21
    // CHECK:STDERR: ->     │     case var unused a: i32 if (a > 0) => { return 1; }
    // CHECK:STDERR:        ·                     ━━━┳━━     ┬
    // CHECK:STDERR:        ·                        ┗━━━━━━━━━━┫ error: binding `a` marked `unused` but used
    // CHECK:STDERR:        ·                                │  ┃        [UnusedButUsed]
    // CHECK:STDERR:        ·                                ╰────┤ usage here [UnusedButUsedHere]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    case var unused a: i32 if (a > 0) => { return 1; }
    default => { return 0; }
  }
  return -1;
}

// CHECK:STDOUT: --- basic.carbon = $basic
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Int.d4bbe0.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %x.param_patt: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.0f7: %pattern_type.d94 = wrapper_binding_pattern x, %x.param_patt [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %a.patt: %pattern_type.d94 = ref_binding_pattern a [concrete]
// CHECK:STDOUT:   %a.var_patt: %pattern_type.d94 = var_pattern %a.patt [concrete]
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.032: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.9dc: %Int.as.Copy.impl.Op.type.032 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.a09: <witness> = impl_witness imports.%Copy.impl_witness_table.d7c, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.b1b: %Copy.type = facet_value %i32, (%Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.c66: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.b1b) [concrete]
// CHECK:STDOUT:   %.0fb: type = fn_type_with_self_type %Copy.WithSelf.Op.type.c66, %Copy.facet.b1b [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.1ce: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.ec0: %Int.as.Copy.impl.Op.type.1ce = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.ec0, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %AddWith.type.4f7: type = facet_type <@AddWith, @AddWith(Core.IntLiteral)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.2af437.1: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.d4bbe0.1)> [symbolic]
// CHECK:STDOUT:   %U.4e4: %ImplicitAs.type.2af437.1 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.8a6acb.1: type = fn_type @Int.as.AddWith.impl.Op.2, @Int.as.AddWith.impl.778(%N, %U.4e4) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.44ff7f.1: %Int.as.AddWith.impl.Op.type.8a6acb.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.8a6acb.2: type = fn_type @Int.as.AddWith.impl.Op.3, @Int.as.AddWith.impl.778(%N, %U.4e4) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.44ff7f.2: %Int.as.AddWith.impl.Op.type.8a6acb.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.c2c: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.2dc, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.c2c) [concrete]
// CHECK:STDOUT:   %AddWith.impl_witness.677: <witness> = impl_witness imports.%AddWith.impl_witness_table.eb7, @Int.as.AddWith.impl.778(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %AddWith.facet.5be: %AddWith.type.4f7 = facet_value %i32, (%AddWith.impl_witness.677) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.5de: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(Core.IntLiteral, %AddWith.facet.5be) [concrete]
// CHECK:STDOUT:   %.587: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.5de, %AddWith.facet.5be [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.8e68b0.1: type = fn_type @Int.as.AddWith.impl.Op.3, @Int.as.AddWith.impl.778(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.eb2b06.1: %Int.as.AddWith.impl.Op.type.8e68b0.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.8e68b0.2: type = fn_type @Int.as.AddWith.impl.Op.2, @Int.as.AddWith.impl.778(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.eb2b06.2: %Int.as.AddWith.impl.Op.type.8e68b0.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.966d93.1: <specific function> = specific_function %Int.as.AddWith.impl.Op.eb2b06.2, @Int.as.AddWith.impl.Op.2(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.966d93.2: <specific function> = specific_function %Int.as.AddWith.impl.Op.eb2b06.1, @Int.as.AddWith.impl.Op.3(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.c2b: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.8f2: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.c2b, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.c23: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.c23 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.9c8: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.5fc: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %AssignWith.type.496: type = facet_type <@AssignWith, @AssignWith(%i32)> [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.a8b: type = fn_type @Int.as.AssignWith.impl.Op.1, @Int.as.AssignWith.impl.7b7(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.4bb: %Int.as.AssignWith.impl.Op.type.a8b = struct_value () [symbolic]
// CHECK:STDOUT:   %AssignWith.impl_witness.fae: <witness> = impl_witness imports.%AssignWith.impl_witness_table.db3, @Int.as.AssignWith.impl.7b7(%int_32) [concrete]
// CHECK:STDOUT:   %AssignWith.facet.cea: %AssignWith.type.496 = facet_value %i32, (%AssignWith.impl_witness.fae) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.837: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%i32, %AssignWith.facet.cea) [concrete]
// CHECK:STDOUT:   %.f13: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.837, %AssignWith.facet.cea [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.5d8: type = fn_type @Int.as.AssignWith.impl.Op.1, @Int.as.AssignWith.impl.7b7(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.fa5: %Int.as.AssignWith.impl.Op.type.5d8 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.specific_fn.443: <specific function> = specific_function %Int.as.AssignWith.impl.Op.fa5, @Int.as.AssignWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT:   %Negate.type: type = facet_type <@Negate> [concrete]
// CHECK:STDOUT:   %Negate.impl_witness: <witness> = impl_witness imports.%Negate.impl_witness_table [concrete]
// CHECK:STDOUT:   %Negate.facet: %Negate.type = facet_value Core.IntLiteral, (%Negate.impl_witness) [concrete]
// CHECK:STDOUT:   %Negate.WithSelf.Op.type.5f5: type = fn_type @Negate.WithSelf.Op, @Negate.WithSelf(%Negate.facet) [concrete]
// CHECK:STDOUT:   %.59d: type = fn_type_with_self_type %Negate.WithSelf.Op.type.5f5, %Negate.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.type: type = fn_type @Core.IntLiteral.as.Negate.impl.Op [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op: %Core.IntLiteral.as.Negate.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.bound: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.Negate.impl.Op [concrete]
// CHECK:STDOUT:   %int_-1.638: Core.IntLiteral = int_value -1 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.480: <bound method> = bound_method %int_-1.638, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66 [concrete]
// CHECK:STDOUT:   %bound_method.fc4: <bound method> = bound_method %int_-1.638, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_-1.782: %i32 = int_value -1 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.69bc: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.032) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.9dc)]
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.69bc), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.dcfa65.2 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.f89: @Int.as.AddWith.impl.778.%Int.as.AddWith.impl.Op.type.2 (%Int.as.AddWith.impl.Op.type.8a6acb.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.778.%Int.as.AddWith.impl.Op.2 (constants.%Int.as.AddWith.impl.Op.44ff7f.1)]
// CHECK:STDOUT:   %AddWith.impl_witness_table.eb7 = impl_witness_table (%Core.import_ref.dcfa65.2, %Core.import_ref.f89), @Int.as.AddWith.impl.778 [concrete]
// CHECK:STDOUT:   %Core.Op.5e1: @Int.as.AddWith.impl.778.%Int.as.AddWith.impl.Op.type.1 (%Int.as.AddWith.impl.Op.type.8a6acb.2) = import_ref Core//prelude/types/int, Op, loaded [symbolic = @Int.as.AddWith.impl.778.%Int.as.AddWith.impl.Op.1 (constants.%Int.as.AddWith.impl.Op.44ff7f.2)]
// CHECK:STDOUT:   %Core.import_ref.0a4: @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.2dc = impl_witness_table (%Core.import_ref.0a4), @Core.IntLiteral.as.ImplicitAs.impl.0a5 [concrete]
// CHECK:STDOUT:   %Core.import_ref.a175: @Int.as.AssignWith.impl.7b7.%Int.as.AssignWith.impl.Op.type (%Int.as.AssignWith.impl.Op.type.a8b) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AssignWith.impl.7b7.%Int.as.AssignWith.impl.Op (constants.%Int.as.AssignWith.impl.Op.4bb)]
// CHECK:STDOUT:   %AssignWith.impl_witness_table.db3 = impl_witness_table (%Core.import_ref.a175), @Int.as.AssignWith.impl.7b7 [concrete]
// CHECK:STDOUT:   %Core.import_ref.abd = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.9c3: %Core.IntLiteral.as.Negate.impl.Op.type = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, loaded [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:   %Negate.impl_witness_table = impl_witness_table (%Core.import_ref.abd, %Core.import_ref.9c3), @Core.IntLiteral.as.Negate.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %x.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%x.param_patt]
// CHECK:STDOUT:     %x.patt: %pattern_type.d94 = wrapper_binding_pattern x, %x.param_patt [concrete = constants.%x.patt.0f7]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc4_17 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc4_17: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc4: Core.Form = init_form %i32.loc4_17 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %x.param: %i32 = value_param call_param0
// CHECK:STDOUT:     %i32.loc4_9: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %x: %i32 = wrapper_binding x, %x.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%x.param: %i32) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %x.ref: %i32 = name_ref x, %x
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %a.patt: %pattern_type.d94 = ref_binding_pattern a [concrete = constants.%a.patt]
// CHECK:STDOUT:     %a.var_patt: %pattern_type.d94 = var_pattern %a.patt [concrete = constants.%a.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:   if %true br !match.case.then else br !match.case.else
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then:
// CHECK:STDOUT:   %a.var: ref %i32 = var_storage %a.var_patt
// CHECK:STDOUT:   %impl.elem0.loc5: %.0fb = impl_witness_access constants.%Copy.impl_witness.a09, element0 [concrete = constants.%Int.as.Copy.impl.Op.ec0]
// CHECK:STDOUT:   %bound_method.loc5_10.1: <bound method> = bound_method %x.ref, %impl.elem0.loc5
// CHECK:STDOUT:   %specific_fn.loc5: <specific function> = specific_function %impl.elem0.loc5, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc5_10.2: <bound method> = bound_method %x.ref, %specific_fn.loc5
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc5: init %i32 = call %bound_method.loc5_10.2(%x.ref)
// CHECK:STDOUT:   assign %a.var, %Int.as.Copy.impl.Op.call.loc5
// CHECK:STDOUT:   %i32.loc6: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %a: ref %i32 = wrapper_binding a, %a.var
// CHECK:STDOUT:   %a.ref.loc6_26: ref %i32 = name_ref a, %a
// CHECK:STDOUT:   %a.ref.loc6_30: ref %i32 = name_ref a, %a
// CHECK:STDOUT:   %int_1.loc6: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem1.loc6: %.587 = impl_witness_access constants.%AddWith.impl_witness.677, element1 [concrete = constants.%Int.as.AddWith.impl.Op.eb2b06.2]
// CHECK:STDOUT:   %bound_method.loc6_32.1: <bound method> = bound_method %a.ref.loc6_30, %impl.elem1.loc6
// CHECK:STDOUT:   %specific_fn.loc6_32: <specific function> = specific_function %impl.elem1.loc6, @Int.as.AddWith.impl.Op.2(constants.%int_32, constants.%ImplicitAs.facet) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.966d93.1]
// CHECK:STDOUT:   %bound_method.loc6_32.2: <bound method> = bound_method %a.ref.loc6_30, %specific_fn.loc6_32
// CHECK:STDOUT:   %.loc6_30: %i32 = acquire_value %a.ref.loc6_30
// CHECK:STDOUT:   %.loc6_32.1: %Int.as.AddWith.impl.Op.type.8e68b0.1 = specific_constant imports.%Core.Op.5e1, @Int.as.AddWith.impl.778(constants.%int_32, constants.%ImplicitAs.facet) [concrete = constants.%Int.as.AddWith.impl.Op.eb2b06.1]
// CHECK:STDOUT:   %Op.ref: %Int.as.AddWith.impl.Op.type.8e68b0.1 = name_ref Op, %.loc6_32.1 [concrete = constants.%Int.as.AddWith.impl.Op.eb2b06.1]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.bound: <bound method> = bound_method %.loc6_30, %Op.ref
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn: <specific function> = specific_function %Op.ref, @Int.as.AddWith.impl.Op.3(constants.%int_32, constants.%ImplicitAs.facet) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.966d93.2]
// CHECK:STDOUT:   %bound_method.loc6_32.3: <bound method> = bound_method %.loc6_30, %Int.as.AddWith.impl.Op.specific_fn
// CHECK:STDOUT:   %impl.elem0.loc6_34: %.8f2 = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c66]
// CHECK:STDOUT:   %bound_method.loc6_34.1: <bound method> = bound_method %int_1.loc6, %impl.elem0.loc6_34 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.9c8]
// CHECK:STDOUT:   %specific_fn.loc6_34: <specific function> = specific_function %impl.elem0.loc6_34, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc6_34.2: <bound method> = bound_method %int_1.loc6, %specific_fn.loc6_34 [concrete = constants.%bound_method.5fc]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc6: init %i32 = call %bound_method.loc6_34.2(%int_1.loc6) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc6_34.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc6 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc6_34.2: %i32 = converted %int_1.loc6, %.loc6_34.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call: init %i32 = call %bound_method.loc6_32.3(%.loc6_30, %.loc6_34.2)
// CHECK:STDOUT:   %impl.elem0.loc6_28: %.f13 = impl_witness_access constants.%AssignWith.impl_witness.fae, element0 [concrete = constants.%Int.as.AssignWith.impl.Op.fa5]
// CHECK:STDOUT:   %bound_method.loc6_28.1: <bound method> = bound_method %a.ref.loc6_26, %impl.elem0.loc6_28
// CHECK:STDOUT:   %specific_fn.loc6_28: <specific function> = specific_function %impl.elem0.loc6_28, @Int.as.AssignWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AssignWith.impl.Op.specific_fn.443]
// CHECK:STDOUT:   %bound_method.loc6_28.2: <bound method> = bound_method %a.ref.loc6_26, %specific_fn.loc6_28
// CHECK:STDOUT:   %.loc6_32.2: %i32 = value_of_initializer %Int.as.AddWith.impl.Op.call
// CHECK:STDOUT:   %.loc6_32.3: %i32 = converted %Int.as.AddWith.impl.Op.call, %.loc6_32.2
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method.loc6_28.2(%a.ref.loc6_26, %.loc6_32.3)
// CHECK:STDOUT:   %a.ref.loc6_44: ref %i32 = name_ref a, %a
// CHECK:STDOUT:   %.loc6_44: %i32 = acquire_value %a.ref.loc6_44
// CHECK:STDOUT:   %impl.elem0.loc6_44: %.0fb = impl_witness_access constants.%Copy.impl_witness.a09, element0 [concrete = constants.%Int.as.Copy.impl.Op.ec0]
// CHECK:STDOUT:   %bound_method.loc6_44.1: <bound method> = bound_method %.loc6_44, %impl.elem0.loc6_44
// CHECK:STDOUT:   %specific_fn.loc6_44: <specific function> = specific_function %impl.elem0.loc6_44, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc6_44.2: <bound method> = bound_method %.loc6_44, %specific_fn.loc6_44
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc6: init %i32 = call %bound_method.loc6_44.2(%.loc6_44)
// CHECK:STDOUT:   return %Int.as.Copy.impl.Op.call.loc6
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else:
// CHECK:STDOUT:   br !match.done
// CHECK:STDOUT:
// CHECK:STDOUT: !match.done:
// CHECK:STDOUT:   %int_1.loc8: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem1.loc8: %.59d = impl_witness_access constants.%Negate.impl_witness, element1 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:   %bound_method.loc8_10: <bound method> = bound_method %int_1.loc8, %impl.elem1.loc8 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op.bound]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.call: init Core.IntLiteral = call %bound_method.loc8_10(%int_1.loc8) [concrete = constants.%int_-1.638]
// CHECK:STDOUT:   %impl.elem0.loc8: %.8f2 = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c66]
// CHECK:STDOUT:   %bound_method.loc8_12.1: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call, %impl.elem0.loc8 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.480]
// CHECK:STDOUT:   %specific_fn.loc8: <specific function> = specific_function %impl.elem0.loc8, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc8_12.2: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call, %specific_fn.loc8 [concrete = constants.%bound_method.fc4]
// CHECK:STDOUT:   %.loc8_10.1: Core.IntLiteral = value_of_initializer %Core.IntLiteral.as.Negate.impl.Op.call [concrete = constants.%int_-1.638]
// CHECK:STDOUT:   %.loc8_10.2: Core.IntLiteral = converted %Core.IntLiteral.as.Negate.impl.Op.call, %.loc8_10.1 [concrete = constants.%int_-1.638]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc8: init %i32 = call %bound_method.loc8_12.2(%.loc8_10.2) [concrete = constants.%int_-1.782]
// CHECK:STDOUT:   %.loc8_12: init %i32 = converted %Core.IntLiteral.as.Negate.impl.Op.call, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc8 [concrete = constants.%int_-1.782]
// CHECK:STDOUT:   return %.loc8_12
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc6_10.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc6_10.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- guard.carbon = $guard
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Int.d4bbe0.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %x.param_patt: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.0f7: %pattern_type.d94 = wrapper_binding_pattern x, %x.param_patt [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %G.type: type = fn_type @G [concrete]
// CHECK:STDOUT:   %G: %G.type = struct_value () [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %a.patt.1dd: %pattern_type.d94 = ref_binding_pattern a [concrete]
// CHECK:STDOUT:   %a.var_patt: %pattern_type.d94 = var_pattern %a.patt.1dd [concrete]
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.032: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.9dc: %Int.as.Copy.impl.Op.type.032 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.a09: <witness> = impl_witness imports.%Copy.impl_witness_table.d7c, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.b1b: %Copy.type = facet_value %i32, (%Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.c66: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.b1b) [concrete]
// CHECK:STDOUT:   %.0fb: type = fn_type_with_self_type %Copy.WithSelf.Op.type.c66, %Copy.facet.b1b [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.1ce: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.ec0: %Int.as.Copy.impl.Op.type.1ce = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.ec0, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %OrderedWith.type.d71: type = facet_type <@OrderedWith, @OrderedWith(Core.IntLiteral)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.2af437.1: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.d4bbe0.1)> [symbolic]
// CHECK:STDOUT:   %T.4e4: %ImplicitAs.type.2af437.1 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.type.f933c3.1: type = fn_type @Int.as.OrderedWith.impl.Greater.2, @Int.as.OrderedWith.impl.837(%N, %T.4e4) [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.ea04ea.1: %Int.as.OrderedWith.impl.Greater.type.f933c3.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.type.f933c3.2: type = fn_type @Int.as.OrderedWith.impl.Greater.3, @Int.as.OrderedWith.impl.837(%N, %T.4e4) [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.ea04ea.2: %Int.as.OrderedWith.impl.Greater.type.f933c3.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.c2c: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.2dc, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.c2c) [concrete]
// CHECK:STDOUT:   %OrderedWith.impl_witness.05a: <witness> = impl_witness imports.%OrderedWith.impl_witness_table.7b3, @Int.as.OrderedWith.impl.837(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %OrderedWith.facet.03c: %OrderedWith.type.d71 = facet_value %i32, (%OrderedWith.impl_witness.05a) [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Greater.type.fcb: type = fn_type @OrderedWith.WithSelf.Greater, @OrderedWith.WithSelf(Core.IntLiteral, %OrderedWith.facet.03c) [concrete]
// CHECK:STDOUT:   %.482: type = fn_type_with_self_type %OrderedWith.WithSelf.Greater.type.fcb, %OrderedWith.facet.03c [concrete]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.type.326496.1: type = fn_type @Int.as.OrderedWith.impl.Greater.3, @Int.as.OrderedWith.impl.837(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.31ed6f.1: %Int.as.OrderedWith.impl.Greater.type.326496.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.type.326496.2: type = fn_type @Int.as.OrderedWith.impl.Greater.2, @Int.as.OrderedWith.impl.837(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.31ed6f.2: %Int.as.OrderedWith.impl.Greater.type.326496.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.specific_fn.485ccf.1: <specific function> = specific_function %Int.as.OrderedWith.impl.Greater.31ed6f.2, @Int.as.OrderedWith.impl.Greater.2(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.specific_fn.485ccf.2: <specific function> = specific_function %Int.as.OrderedWith.impl.Greater.31ed6f.1, @Int.as.OrderedWith.impl.Greater.3(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.c2b: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.8f2: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.c2b, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.c23: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.c23 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.b8c: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.54c: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_2.2e0: %i32 = int_value 2 [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.ef6: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66 [concrete]
// CHECK:STDOUT:   %bound_method.79d: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.69b: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.032) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.9dc)]
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.69b), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.1d0 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.4ab = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.64a: @Int.as.OrderedWith.impl.837.%Int.as.OrderedWith.impl.Greater.type.2 (%Int.as.OrderedWith.impl.Greater.type.f933c3.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.OrderedWith.impl.837.%Int.as.OrderedWith.impl.Greater.2 (constants.%Int.as.OrderedWith.impl.Greater.ea04ea.1)]
// CHECK:STDOUT:   %Core.import_ref.e100 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OrderedWith.impl_witness_table.7b3 = impl_witness_table (%Core.import_ref.1d0, %Core.import_ref.4ab, %Core.import_ref.64a, %Core.import_ref.e100), @Int.as.OrderedWith.impl.837 [concrete]
// CHECK:STDOUT:   %Core.Greater.b30: @Int.as.OrderedWith.impl.837.%Int.as.OrderedWith.impl.Greater.type.1 (%Int.as.OrderedWith.impl.Greater.type.f933c3.2) = import_ref Core//prelude/types/int, Greater, loaded [symbolic = @Int.as.OrderedWith.impl.837.%Int.as.OrderedWith.impl.Greater.1 (constants.%Int.as.OrderedWith.impl.Greater.ea04ea.2)]
// CHECK:STDOUT:   %Core.import_ref.0a4: @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.2dc = impl_witness_table (%Core.import_ref.0a4), @Core.IntLiteral.as.ImplicitAs.impl.0a5 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %G.decl: %G.type = fn_decl @G [concrete = constants.%G] {
// CHECK:STDOUT:     %x.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%x.param_patt]
// CHECK:STDOUT:     %x.patt: %pattern_type.d94 = wrapper_binding_pattern x, %x.param_patt [concrete = constants.%x.patt.0f7]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc7_17 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc7_17: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc7: Core.Form = init_form %i32.loc7_17 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %x.param: %i32 = value_param call_param0
// CHECK:STDOUT:     %i32.loc7_9: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %x: %i32 = wrapper_binding x, %x.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @G(%x.param: %i32) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %x.ref: %i32 = name_ref x, %x
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %a.patt: %pattern_type.d94 = ref_binding_pattern a [concrete = constants.%a.patt.1dd]
// CHECK:STDOUT:     %a.var_patt: %pattern_type.d94 = var_pattern %a.patt [concrete = constants.%a.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:   if %true br !.loc9_21.1 else br !.loc9_21.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc9_21.1:
// CHECK:STDOUT:   %a.var: ref %i32 = var_storage %a.var_patt
// CHECK:STDOUT:   %impl.elem0.loc8: %.0fb = impl_witness_access constants.%Copy.impl_witness.a09, element0 [concrete = constants.%Int.as.Copy.impl.Op.ec0]
// CHECK:STDOUT:   %bound_method.loc8_10.1: <bound method> = bound_method %x.ref, %impl.elem0.loc8
// CHECK:STDOUT:   %specific_fn.loc8: <specific function> = specific_function %impl.elem0.loc8, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc8_10.2: <bound method> = bound_method %x.ref, %specific_fn.loc8
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc8: init %i32 = call %bound_method.loc8_10.2(%x.ref)
// CHECK:STDOUT:   assign %a.var, %Int.as.Copy.impl.Op.call.loc8
// CHECK:STDOUT:   %i32.loc9: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %a: ref %i32 = wrapper_binding a, %a.var
// CHECK:STDOUT:   %a.ref.loc9_25: ref %i32 = name_ref a, %a
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %impl.elem2: %.482 = impl_witness_access constants.%OrderedWith.impl_witness.05a, element2 [concrete = constants.%Int.as.OrderedWith.impl.Greater.31ed6f.2]
// CHECK:STDOUT:   %bound_method.loc9_27.1: <bound method> = bound_method %a.ref.loc9_25, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc9_27: <specific function> = specific_function %impl.elem2, @Int.as.OrderedWith.impl.Greater.2(constants.%int_32, constants.%ImplicitAs.facet) [concrete = constants.%Int.as.OrderedWith.impl.Greater.specific_fn.485ccf.1]
// CHECK:STDOUT:   %bound_method.loc9_27.2: <bound method> = bound_method %a.ref.loc9_25, %specific_fn.loc9_27
// CHECK:STDOUT:   %.loc9_25: %i32 = acquire_value %a.ref.loc9_25
// CHECK:STDOUT:   %.loc9_27.1: %Int.as.OrderedWith.impl.Greater.type.326496.1 = specific_constant imports.%Core.Greater.b30, @Int.as.OrderedWith.impl.837(constants.%int_32, constants.%ImplicitAs.facet) [concrete = constants.%Int.as.OrderedWith.impl.Greater.31ed6f.1]
// CHECK:STDOUT:   %Greater.ref: %Int.as.OrderedWith.impl.Greater.type.326496.1 = name_ref Greater, %.loc9_27.1 [concrete = constants.%Int.as.OrderedWith.impl.Greater.31ed6f.1]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.bound: <bound method> = bound_method %.loc9_25, %Greater.ref
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.specific_fn: <specific function> = specific_function %Greater.ref, @Int.as.OrderedWith.impl.Greater.3(constants.%int_32, constants.%ImplicitAs.facet) [concrete = constants.%Int.as.OrderedWith.impl.Greater.specific_fn.485ccf.2]
// CHECK:STDOUT:   %bound_method.loc9_27.3: <bound method> = bound_method %.loc9_25, %Int.as.OrderedWith.impl.Greater.specific_fn
// CHECK:STDOUT:   %impl.elem0.loc9_29: %.8f2 = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c66]
// CHECK:STDOUT:   %bound_method.loc9_29.1: <bound method> = bound_method %int_2, %impl.elem0.loc9_29 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.b8c]
// CHECK:STDOUT:   %specific_fn.loc9_29: <specific function> = specific_function %impl.elem0.loc9_29, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc9_29.2: <bound method> = bound_method %int_2, %specific_fn.loc9_29 [concrete = constants.%bound_method.54c]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc9: init %i32 = call %bound_method.loc9_29.2(%int_2) [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc9_29.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc9 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc9_29.2: %i32 = converted %int_2, %.loc9_29.1 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.call: init bool = call %bound_method.loc9_27.3(%.loc9_25, %.loc9_29.2)
// CHECK:STDOUT:   %.loc9_27.2: bool = value_of_initializer %Int.as.OrderedWith.impl.Greater.call
// CHECK:STDOUT:   %.loc9_27.3: bool = converted %Int.as.OrderedWith.impl.Greater.call, %.loc9_27.2
// CHECK:STDOUT:   if %.loc9_27.3 br !.loc9_30.1 else br !.loc9_30.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc9_30.2:
// CHECK:STDOUT:   br !.loc9_21.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc9_30.1:
// CHECK:STDOUT:   %a.ref.loc9_44: ref %i32 = name_ref a, %a
// CHECK:STDOUT:   %.loc9_44: %i32 = acquire_value %a.ref.loc9_44
// CHECK:STDOUT:   %impl.elem0.loc9_44: %.0fb = impl_witness_access constants.%Copy.impl_witness.a09, element0 [concrete = constants.%Int.as.Copy.impl.Op.ec0]
// CHECK:STDOUT:   %bound_method.loc9_44.1: <bound method> = bound_method %.loc9_44, %impl.elem0.loc9_44
// CHECK:STDOUT:   %specific_fn.loc9_44: <specific function> = specific_function %impl.elem0.loc9_44, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc9_44.2: <bound method> = bound_method %.loc9_44, %specific_fn.loc9_44
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc9: init %i32 = call %bound_method.loc9_44.2(%.loc9_44)
// CHECK:STDOUT:   return %Int.as.Copy.impl.Op.call.loc9
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc9_21.2:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc10: %.8f2 = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c66]
// CHECK:STDOUT:   %bound_method.loc10_26.1: <bound method> = bound_method %int_0, %impl.elem0.loc10 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.ef6]
// CHECK:STDOUT:   %specific_fn.loc10: <specific function> = specific_function %impl.elem0.loc10, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc10_26.2: <bound method> = bound_method %int_0, %specific_fn.loc10 [concrete = constants.%bound_method.79d]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc10: init %i32 = call %bound_method.loc10_26.2(%int_0) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc10: init %i32 = converted %int_0, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc10 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   return %.loc10
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_10.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_10.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- composition.carbon = $composition
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %tuple.type.315: type = tuple_type (type, type) [concrete]
// CHECK:STDOUT:   %tuple.be0: %tuple.type.315 = tuple_value (%i32, %i32) [concrete]
// CHECK:STDOUT:   %tuple.type.35f: type = tuple_type (%i32, %i32) [concrete]
// CHECK:STDOUT:   %pattern_type.354: type = pattern_type %tuple.type.35f [concrete]
// CHECK:STDOUT:   %p.param_patt: %pattern_type.354 = value_param_pattern [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type.354 = wrapper_binding_pattern p, %p.param_patt [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %H.type: type = fn_type @H [concrete]
// CHECK:STDOUT:   %H: %H.type = struct_value () [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %a.patt: %pattern_type.d94 = ref_binding_pattern a [concrete]
// CHECK:STDOUT:   %b.patt: %pattern_type.d94 = ref_binding_pattern b [concrete]
// CHECK:STDOUT:   %.74a: %pattern_type.354 = tuple_pattern (%a.patt, %b.patt) [concrete]
// CHECK:STDOUT:   %.var_patt: %pattern_type.354 = var_pattern %.74a [concrete]
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.032: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.9dc: %Int.as.Copy.impl.Op.type.032 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.a09: <witness> = impl_witness imports.%Copy.impl_witness_table.d7c, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.b1b: %Copy.type = facet_value %i32, (%Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.c66: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.b1b) [concrete]
// CHECK:STDOUT:   %.0fb: type = fn_type_with_self_type %Copy.WithSelf.Op.type.c66, %Copy.facet.b1b [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.1ce: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.ec0: %Int.as.Copy.impl.Op.type.1ce = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.ec0, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %AddWith.type.5d6: type = facet_type <@AddWith, @AddWith(%i32)> [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.7bd: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.3ed(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.651: %Int.as.AddWith.impl.Op.type.7bd = struct_value () [symbolic]
// CHECK:STDOUT:   %AddWith.impl_witness.3ca: <witness> = impl_witness imports.%AddWith.impl_witness_table.6b9, @Int.as.AddWith.impl.3ed(%int_32) [concrete]
// CHECK:STDOUT:   %AddWith.facet.c3c: %AddWith.type.5d6 = facet_value %i32, (%AddWith.impl_witness.3ca) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.80c: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%i32, %AddWith.facet.c3c) [concrete]
// CHECK:STDOUT:   %.f5a: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.80c, %AddWith.facet.c3c [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.73f: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.3ed(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.2f9: %Int.as.AddWith.impl.Op.type.73f = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.1d6: <specific function> = specific_function %Int.as.AddWith.impl.Op.2f9, @Int.as.AddWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT:   %AssignWith.type.496: type = facet_type <@AssignWith, @AssignWith(%i32)> [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.a8b: type = fn_type @Int.as.AssignWith.impl.Op.1, @Int.as.AssignWith.impl.7b7(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.4bb: %Int.as.AssignWith.impl.Op.type.a8b = struct_value () [symbolic]
// CHECK:STDOUT:   %AssignWith.impl_witness.fae: <witness> = impl_witness imports.%AssignWith.impl_witness_table.db3, @Int.as.AssignWith.impl.7b7(%int_32) [concrete]
// CHECK:STDOUT:   %AssignWith.facet.cea: %AssignWith.type.496 = facet_value %i32, (%AssignWith.impl_witness.fae) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.837: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%i32, %AssignWith.facet.cea) [concrete]
// CHECK:STDOUT:   %.f13: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.837, %AssignWith.facet.cea [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.5d8: type = fn_type @Int.as.AssignWith.impl.Op.1, @Int.as.AssignWith.impl.7b7(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.fa5: %Int.as.AssignWith.impl.Op.type.5d8 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.specific_fn.443: <specific function> = specific_function %Int.as.AssignWith.impl.Op.fa5, @Int.as.AssignWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %Negate.type: type = facet_type <@Negate> [concrete]
// CHECK:STDOUT:   %Negate.impl_witness: <witness> = impl_witness imports.%Negate.impl_witness_table [concrete]
// CHECK:STDOUT:   %Negate.facet: %Negate.type = facet_value Core.IntLiteral, (%Negate.impl_witness) [concrete]
// CHECK:STDOUT:   %Negate.WithSelf.Op.type.5f5: type = fn_type @Negate.WithSelf.Op, @Negate.WithSelf(%Negate.facet) [concrete]
// CHECK:STDOUT:   %.59d: type = fn_type_with_self_type %Negate.WithSelf.Op.type.5f5, %Negate.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.type: type = fn_type @Core.IntLiteral.as.Negate.impl.Op [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op: %Core.IntLiteral.as.Negate.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.bound: <bound method> = bound_method %int_1, %Core.IntLiteral.as.Negate.impl.Op [concrete]
// CHECK:STDOUT:   %int_-1.638: Core.IntLiteral = int_value -1 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.c2c: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.2dc, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.c2c) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.c2b: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.8f2: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.c2b, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.c23: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.c23 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_-1.638, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %int_-1.638, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_-1.782: %i32 = int_value -1 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.69bc: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.032) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.9dc)]
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.69bc), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.dcfa65.1 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.efa: @Int.as.AddWith.impl.3ed.%Int.as.AddWith.impl.Op.type (%Int.as.AddWith.impl.Op.type.7bd) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.3ed.%Int.as.AddWith.impl.Op (constants.%Int.as.AddWith.impl.Op.651)]
// CHECK:STDOUT:   %AddWith.impl_witness_table.6b9 = impl_witness_table (%Core.import_ref.dcfa65.1, %Core.import_ref.efa), @Int.as.AddWith.impl.3ed [concrete]
// CHECK:STDOUT:   %Core.import_ref.a175: @Int.as.AssignWith.impl.7b7.%Int.as.AssignWith.impl.Op.type (%Int.as.AssignWith.impl.Op.type.a8b) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AssignWith.impl.7b7.%Int.as.AssignWith.impl.Op (constants.%Int.as.AssignWith.impl.Op.4bb)]
// CHECK:STDOUT:   %AssignWith.impl_witness_table.db3 = impl_witness_table (%Core.import_ref.a175), @Int.as.AssignWith.impl.7b7 [concrete]
// CHECK:STDOUT:   %Core.import_ref.abd = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.9c3: %Core.IntLiteral.as.Negate.impl.Op.type = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, loaded [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:   %Negate.impl_witness_table = impl_witness_table (%Core.import_ref.abd, %Core.import_ref.9c3), @Core.IntLiteral.as.Negate.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.0a4: @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.2dc = impl_witness_table (%Core.import_ref.0a4), @Core.IntLiteral.as.ImplicitAs.impl.0a5 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %H.decl: %H.type = fn_decl @H [concrete = constants.%H] {
// CHECK:STDOUT:     %p.param_patt: %pattern_type.354 = value_param_pattern [concrete = constants.%p.param_patt]
// CHECK:STDOUT:     %p.patt: %pattern_type.354 = wrapper_binding_pattern p, %p.param_patt [concrete = constants.%p.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc8_24 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc8_24: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc8_24: Core.Form = init_form %i32.loc8_24 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %p.param: %tuple.type.35f = value_param call_param0
// CHECK:STDOUT:     %.loc8_18.1: type = splice_block %.loc8_18.3 [concrete = constants.%tuple.type.35f] {
// CHECK:STDOUT:       %i32.loc8_10: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %i32.loc8_15: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %.loc8_18.2: %tuple.type.315 = tuple_literal (%i32.loc8_10, %i32.loc8_15) [concrete = constants.%tuple.be0]
// CHECK:STDOUT:       %.loc8_18.3: type = converted %.loc8_18.2, constants.%tuple.type.35f [concrete = constants.%tuple.type.35f]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: %tuple.type.35f = wrapper_binding p, %p.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @H(%p.param: %tuple.type.35f) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %p.ref: %tuple.type.35f = name_ref p, %p
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %a.patt: %pattern_type.d94 = ref_binding_pattern a [concrete = constants.%a.patt]
// CHECK:STDOUT:     %b.patt: %pattern_type.d94 = ref_binding_pattern b [concrete = constants.%b.patt]
// CHECK:STDOUT:     %.loc10_29: %pattern_type.354 = tuple_pattern (%a.patt, %b.patt) [concrete = constants.%.74a]
// CHECK:STDOUT:     %.var_patt: %pattern_type.354 = var_pattern %.loc10_29 [concrete = constants.%.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:   if %true br !match.case.then else br !match.case.else
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then:
// CHECK:STDOUT:   %.var: ref %tuple.type.35f = var_storage %.var_patt
// CHECK:STDOUT:   %tuple.elem0.loc9_10.1: %i32 = tuple_access %p.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc9_10.1: %.0fb = impl_witness_access constants.%Copy.impl_witness.a09, element0 [concrete = constants.%Int.as.Copy.impl.Op.ec0]
// CHECK:STDOUT:   %bound_method.loc9_10.1: <bound method> = bound_method %tuple.elem0.loc9_10.1, %impl.elem0.loc9_10.1
// CHECK:STDOUT:   %specific_fn.loc9_10.1: <specific function> = specific_function %impl.elem0.loc9_10.1, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc9_10.2: <bound method> = bound_method %tuple.elem0.loc9_10.1, %specific_fn.loc9_10.1
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc9_10.1: init %i32 = call %bound_method.loc9_10.2(%tuple.elem0.loc9_10.1)
// CHECK:STDOUT:   %tuple.elem0.loc9_10.2: ref %i32 = tuple_access %.var, element0
// CHECK:STDOUT:   %.loc9_10.1: init %i32 to %tuple.elem0.loc9_10.2 = in_place_init %Int.as.Copy.impl.Op.call.loc9_10.1
// CHECK:STDOUT:   %tuple.elem1.loc9_10.1: %i32 = tuple_access %p.ref, element1
// CHECK:STDOUT:   %impl.elem0.loc9_10.2: %.0fb = impl_witness_access constants.%Copy.impl_witness.a09, element0 [concrete = constants.%Int.as.Copy.impl.Op.ec0]
// CHECK:STDOUT:   %bound_method.loc9_10.3: <bound method> = bound_method %tuple.elem1.loc9_10.1, %impl.elem0.loc9_10.2
// CHECK:STDOUT:   %specific_fn.loc9_10.2: <specific function> = specific_function %impl.elem0.loc9_10.2, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc9_10.4: <bound method> = bound_method %tuple.elem1.loc9_10.1, %specific_fn.loc9_10.2
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc9_10.2: init %i32 = call %bound_method.loc9_10.4(%tuple.elem1.loc9_10.1)
// CHECK:STDOUT:   %tuple.elem1.loc9_10.2: ref %i32 = tuple_access %.var, element1
// CHECK:STDOUT:   %.loc9_10.2: init %i32 to %tuple.elem1.loc9_10.2 = in_place_init %Int.as.Copy.impl.Op.call.loc9_10.2
// CHECK:STDOUT:   %.loc9_10.3: init %tuple.type.35f to %.var = tuple_init (%.loc9_10.1, %.loc9_10.2)
// CHECK:STDOUT:   %.loc10_10: init %tuple.type.35f = converted %p.ref, %.loc9_10.3
// CHECK:STDOUT:   assign %.var, %.loc10_10
// CHECK:STDOUT:   %tuple.elem0.loc10: ref %i32 = tuple_access %.var, element0
// CHECK:STDOUT:   %tuple.elem1.loc10: ref %i32 = tuple_access %.var, element1
// CHECK:STDOUT:   %i32.loc10_18: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %a: ref %i32 = wrapper_binding a, %tuple.elem0.loc10
// CHECK:STDOUT:   %i32.loc10_26: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %b: ref %i32 = wrapper_binding b, %tuple.elem1.loc10
// CHECK:STDOUT:   %a.ref.loc10_36: ref %i32 = name_ref a, %a
// CHECK:STDOUT:   %a.ref.loc10_40: ref %i32 = name_ref a, %a
// CHECK:STDOUT:   %b.ref: ref %i32 = name_ref b, %b
// CHECK:STDOUT:   %impl.elem1.loc10: %.f5a = impl_witness_access constants.%AddWith.impl_witness.3ca, element1 [concrete = constants.%Int.as.AddWith.impl.Op.2f9]
// CHECK:STDOUT:   %bound_method.loc10_42.1: <bound method> = bound_method %a.ref.loc10_40, %impl.elem1.loc10
// CHECK:STDOUT:   %specific_fn.loc10_42: <specific function> = specific_function %impl.elem1.loc10, @Int.as.AddWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.1d6]
// CHECK:STDOUT:   %bound_method.loc10_42.2: <bound method> = bound_method %a.ref.loc10_40, %specific_fn.loc10_42
// CHECK:STDOUT:   %.loc10_40: %i32 = acquire_value %a.ref.loc10_40
// CHECK:STDOUT:   %.loc10_44: %i32 = acquire_value %b.ref
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call: init %i32 = call %bound_method.loc10_42.2(%.loc10_40, %.loc10_44)
// CHECK:STDOUT:   %impl.elem0.loc10_38: %.f13 = impl_witness_access constants.%AssignWith.impl_witness.fae, element0 [concrete = constants.%Int.as.AssignWith.impl.Op.fa5]
// CHECK:STDOUT:   %bound_method.loc10_38.1: <bound method> = bound_method %a.ref.loc10_36, %impl.elem0.loc10_38
// CHECK:STDOUT:   %specific_fn.loc10_38: <specific function> = specific_function %impl.elem0.loc10_38, @Int.as.AssignWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AssignWith.impl.Op.specific_fn.443]
// CHECK:STDOUT:   %bound_method.loc10_38.2: <bound method> = bound_method %a.ref.loc10_36, %specific_fn.loc10_38
// CHECK:STDOUT:   %.loc10_42.1: %i32 = value_of_initializer %Int.as.AddWith.impl.Op.call
// CHECK:STDOUT:   %.loc10_42.2: %i32 = converted %Int.as.AddWith.impl.Op.call, %.loc10_42.1
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method.loc10_38.2(%a.ref.loc10_36, %.loc10_42.2)
// CHECK:STDOUT:   %a.ref.loc10_54: ref %i32 = name_ref a, %a
// CHECK:STDOUT:   %.loc10_54: %i32 = acquire_value %a.ref.loc10_54
// CHECK:STDOUT:   %impl.elem0.loc10_54: %.0fb = impl_witness_access constants.%Copy.impl_witness.a09, element0 [concrete = constants.%Int.as.Copy.impl.Op.ec0]
// CHECK:STDOUT:   %bound_method.loc10_54.1: <bound method> = bound_method %.loc10_54, %impl.elem0.loc10_54
// CHECK:STDOUT:   %specific_fn.loc10_54: <specific function> = specific_function %impl.elem0.loc10_54, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc10_54.2: <bound method> = bound_method %.loc10_54, %specific_fn.loc10_54
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc10: init %i32 = call %bound_method.loc10_54.2(%.loc10_54)
// CHECK:STDOUT:   return %Int.as.Copy.impl.Op.call.loc10
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else:
// CHECK:STDOUT:   br !match.done
// CHECK:STDOUT:
// CHECK:STDOUT: !match.done:
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1]
// CHECK:STDOUT:   %impl.elem1.loc12: %.59d = impl_witness_access constants.%Negate.impl_witness, element1 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:   %bound_method.loc12_10: <bound method> = bound_method %int_1, %impl.elem1.loc12 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op.bound]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.call: init Core.IntLiteral = call %bound_method.loc12_10(%int_1) [concrete = constants.%int_-1.638]
// CHECK:STDOUT:   %impl.elem0.loc12: %.8f2 = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c66]
// CHECK:STDOUT:   %bound_method.loc12_12.1: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call, %impl.elem0.loc12 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn.loc12: <specific function> = specific_function %impl.elem0.loc12, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc12_12.2: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call, %specific_fn.loc12 [concrete = constants.%bound_method]
// CHECK:STDOUT:   %.loc12_10.1: Core.IntLiteral = value_of_initializer %Core.IntLiteral.as.Negate.impl.Op.call [concrete = constants.%int_-1.638]
// CHECK:STDOUT:   %.loc12_10.2: Core.IntLiteral = converted %Core.IntLiteral.as.Negate.impl.Op.call, %.loc12_10.1 [concrete = constants.%int_-1.638]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i32 = call %bound_method.loc12_12.2(%.loc12_10.2) [concrete = constants.%int_-1.782]
// CHECK:STDOUT:   %.loc12_12: init %i32 = converted %Core.IntLiteral.as.Negate.impl.Op.call, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_-1.782]
// CHECK:STDOUT:   return %.loc12_12
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_10.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_10.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_10.3(%self.param: ref %tuple.type.35f) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- mixed_element.carbon = $mixed_element
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Int.d4bbe0.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %pattern_type.dc0: type = pattern_type Core.IntLiteral [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %tuple.type.315: type = tuple_type (type, type) [concrete]
// CHECK:STDOUT:   %tuple.be0: %tuple.type.315 = tuple_value (%i32, %i32) [concrete]
// CHECK:STDOUT:   %tuple.type.35f: type = tuple_type (%i32, %i32) [concrete]
// CHECK:STDOUT:   %pattern_type.354: type = pattern_type %tuple.type.35f [concrete]
// CHECK:STDOUT:   %p.param_patt: %pattern_type.354 = value_param_pattern [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type.354 = wrapper_binding_pattern p, %p.param_patt [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %M.type: type = fn_type @M [concrete]
// CHECK:STDOUT:   %M.e50: %M.type = struct_value () [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %n.patt: %pattern_type.d94 = ref_binding_pattern n [concrete]
// CHECK:STDOUT:   %n.var_patt: %pattern_type.d94 = var_pattern %n.patt [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %tuple.type.f4d: type = tuple_type (%i32, Core.IntLiteral) [concrete]
// CHECK:STDOUT:   %pattern_type.950e: type = pattern_type %tuple.type.f4d [concrete]
// CHECK:STDOUT:   %.f1b: %pattern_type.950e = tuple_pattern (%n.var_patt, @M.%expr_patt) [concrete]
// CHECK:STDOUT:   %EqWith.type.4ba: type = facet_type <@EqWith, @EqWith(%i32)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.2af437.1: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.d4bbe0.1)> [symbolic]
// CHECK:STDOUT:   %T.4e4: %ImplicitAs.type.2af437.1 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.type.3057be.1: type = fn_type @T.as_type.as.EqWith.impl.Equal.1, @T.as_type.as.EqWith.impl(%N, %T.4e4) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.d7cd62.1: %T.as_type.as.EqWith.impl.Equal.type.3057be.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.type.3057be.2: type = fn_type @T.as_type.as.EqWith.impl.Equal.2, @T.as_type.as.EqWith.impl(%N, %T.4e4) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.d7cd62.2: %T.as_type.as.EqWith.impl.Equal.type.3057be.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.c2c: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.2dc, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.c2c) [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.504: <witness> = impl_witness imports.%EqWith.impl_witness_table.e0c, @T.as_type.as.EqWith.impl(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %EqWith.facet.294: %EqWith.type.4ba = facet_value Core.IntLiteral, (%EqWith.impl_witness.504) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.ef1: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%i32, %EqWith.facet.294) [concrete]
// CHECK:STDOUT:   %.e72: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.ef1, %EqWith.facet.294 [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.type.2f1043.1: type = fn_type @T.as_type.as.EqWith.impl.Equal.2, @T.as_type.as.EqWith.impl(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.3ea1eb.1: %T.as_type.as.EqWith.impl.Equal.type.2f1043.1 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.type.2f1043.2: type = fn_type @T.as_type.as.EqWith.impl.Equal.1, @T.as_type.as.EqWith.impl(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.3ea1eb.2: %T.as_type.as.EqWith.impl.Equal.type.2f1043.2 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.bound.f5b34e.1: <bound method> = bound_method %int_1.5b8, %T.as_type.as.EqWith.impl.Equal.3ea1eb.2 [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.specific_fn.1dd672.1: <specific function> = specific_function %T.as_type.as.EqWith.impl.Equal.3ea1eb.2, @T.as_type.as.EqWith.impl.Equal.1(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %bound_method.c4ef5d.1: <bound method> = bound_method %int_1.5b8, %T.as_type.as.EqWith.impl.Equal.specific_fn.1dd672.1 [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.bound.f5b34e.2: <bound method> = bound_method %int_1.5b8, %T.as_type.as.EqWith.impl.Equal.3ea1eb.1 [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.specific_fn.1dd672.2: <specific function> = specific_function %T.as_type.as.EqWith.impl.Equal.3ea1eb.1, @T.as_type.as.EqWith.impl.Equal.2(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %bound_method.c4ef5d.2: <bound method> = bound_method %int_1.5b8, %T.as_type.as.EqWith.impl.Equal.specific_fn.1dd672.2 [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.c2b: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.8f2: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.c2b, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.c23: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.c23 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.9c8: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.5fc: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.032: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.9dc: %Int.as.Copy.impl.Op.type.032 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.a09: <witness> = impl_witness imports.%Copy.impl_witness_table.d7c, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.b1b: %Copy.type = facet_value %i32, (%Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.c66: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.b1b) [concrete]
// CHECK:STDOUT:   %.0fb: type = fn_type_with_self_type %Copy.WithSelf.Op.type.c66, %Copy.facet.b1b [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.1ce: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.ec0: %Int.as.Copy.impl.Op.type.1ce = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.ec0, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %MulWith.type.438: type = facet_type <@MulWith, @MulWith(Core.IntLiteral)> [concrete]
// CHECK:STDOUT:   %U.4e4: %ImplicitAs.type.2af437.1 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.MulWith.impl.Op.type.2a6b73.1: type = fn_type @Int.as.MulWith.impl.Op.2, @Int.as.MulWith.impl.11c(%N, %U.4e4) [symbolic]
// CHECK:STDOUT:   %Int.as.MulWith.impl.Op.fe9937.1: %Int.as.MulWith.impl.Op.type.2a6b73.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.MulWith.impl.Op.type.2a6b73.2: type = fn_type @Int.as.MulWith.impl.Op.3, @Int.as.MulWith.impl.11c(%N, %U.4e4) [symbolic]
// CHECK:STDOUT:   %Int.as.MulWith.impl.Op.fe9937.2: %Int.as.MulWith.impl.Op.type.2a6b73.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %MulWith.impl_witness.2e1: <witness> = impl_witness imports.%MulWith.impl_witness_table.0ea, @Int.as.MulWith.impl.11c(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %MulWith.facet.e20: %MulWith.type.438 = facet_value %i32, (%MulWith.impl_witness.2e1) [concrete]
// CHECK:STDOUT:   %MulWith.WithSelf.Op.type.f00: type = fn_type @MulWith.WithSelf.Op, @MulWith.WithSelf(Core.IntLiteral, %MulWith.facet.e20) [concrete]
// CHECK:STDOUT:   %.f71: type = fn_type_with_self_type %MulWith.WithSelf.Op.type.f00, %MulWith.facet.e20 [concrete]
// CHECK:STDOUT:   %Int.as.MulWith.impl.Op.type.1cbbac.1: type = fn_type @Int.as.MulWith.impl.Op.3, @Int.as.MulWith.impl.11c(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %Int.as.MulWith.impl.Op.2de973.1: %Int.as.MulWith.impl.Op.type.1cbbac.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.MulWith.impl.Op.type.1cbbac.2: type = fn_type @Int.as.MulWith.impl.Op.2, @Int.as.MulWith.impl.11c(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %Int.as.MulWith.impl.Op.2de973.2: %Int.as.MulWith.impl.Op.type.1cbbac.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.MulWith.impl.Op.specific_fn.038647.1: <specific function> = specific_function %Int.as.MulWith.impl.Op.2de973.2, @Int.as.MulWith.impl.Op.2(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %Int.as.MulWith.impl.Op.specific_fn.038647.2: <specific function> = specific_function %Int.as.MulWith.impl.Op.2de973.1, @Int.as.MulWith.impl.Op.3(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.b8c: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66 [concrete]
// CHECK:STDOUT:   %bound_method.54c: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_2.2e0: %i32 = int_value 2 [concrete]
// CHECK:STDOUT:   %AssignWith.type.496: type = facet_type <@AssignWith, @AssignWith(%i32)> [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.a8b: type = fn_type @Int.as.AssignWith.impl.Op.1, @Int.as.AssignWith.impl.7b7(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.4bb: %Int.as.AssignWith.impl.Op.type.a8b = struct_value () [symbolic]
// CHECK:STDOUT:   %AssignWith.impl_witness.fae: <witness> = impl_witness imports.%AssignWith.impl_witness_table.db3, @Int.as.AssignWith.impl.7b7(%int_32) [concrete]
// CHECK:STDOUT:   %AssignWith.facet.cea: %AssignWith.type.496 = facet_value %i32, (%AssignWith.impl_witness.fae) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.837: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%i32, %AssignWith.facet.cea) [concrete]
// CHECK:STDOUT:   %.f13: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.837, %AssignWith.facet.cea [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.5d8: type = fn_type @Int.as.AssignWith.impl.Op.1, @Int.as.AssignWith.impl.7b7(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.fa5: %Int.as.AssignWith.impl.Op.type.5d8 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.specific_fn.443: <specific function> = specific_function %Int.as.AssignWith.impl.Op.fa5, @Int.as.AssignWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.ef6: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66 [concrete]
// CHECK:STDOUT:   %bound_method.79d: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.123: @T.as_type.as.EqWith.impl.%T.as_type.as.EqWith.impl.Equal.type.2 (%T.as_type.as.EqWith.impl.Equal.type.3057be.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.EqWith.impl.%T.as_type.as.EqWith.impl.Equal.2 (constants.%T.as_type.as.EqWith.impl.Equal.d7cd62.1)]
// CHECK:STDOUT:   %Core.import_ref.a6e = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.e0c = impl_witness_table (%Core.import_ref.123, %Core.import_ref.a6e), @T.as_type.as.EqWith.impl [concrete]
// CHECK:STDOUT:   %Core.Equal.156: @T.as_type.as.EqWith.impl.%T.as_type.as.EqWith.impl.Equal.type.1 (%T.as_type.as.EqWith.impl.Equal.type.3057be.2) = import_ref Core//prelude/types/int, Equal, loaded [symbolic = @T.as_type.as.EqWith.impl.%T.as_type.as.EqWith.impl.Equal.1 (constants.%T.as_type.as.EqWith.impl.Equal.d7cd62.2)]
// CHECK:STDOUT:   %Core.import_ref.0a4: @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.2dc = impl_witness_table (%Core.import_ref.0a4), @Core.IntLiteral.as.ImplicitAs.impl.0a5 [concrete]
// CHECK:STDOUT:   %Core.import_ref.69b: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.032) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.9dc)]
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.69b), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.dcfa65.2 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.625: @Int.as.MulWith.impl.11c.%Int.as.MulWith.impl.Op.type.2 (%Int.as.MulWith.impl.Op.type.2a6b73.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.MulWith.impl.11c.%Int.as.MulWith.impl.Op.2 (constants.%Int.as.MulWith.impl.Op.fe9937.1)]
// CHECK:STDOUT:   %MulWith.impl_witness_table.0ea = impl_witness_table (%Core.import_ref.dcfa65.2, %Core.import_ref.625), @Int.as.MulWith.impl.11c [concrete]
// CHECK:STDOUT:   %Core.Op.219: @Int.as.MulWith.impl.11c.%Int.as.MulWith.impl.Op.type.1 (%Int.as.MulWith.impl.Op.type.2a6b73.2) = import_ref Core//prelude/types/int, Op, loaded [symbolic = @Int.as.MulWith.impl.11c.%Int.as.MulWith.impl.Op.1 (constants.%Int.as.MulWith.impl.Op.fe9937.2)]
// CHECK:STDOUT:   %Core.import_ref.a175: @Int.as.AssignWith.impl.7b7.%Int.as.AssignWith.impl.Op.type (%Int.as.AssignWith.impl.Op.type.a8b) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AssignWith.impl.7b7.%Int.as.AssignWith.impl.Op (constants.%Int.as.AssignWith.impl.Op.4bb)]
// CHECK:STDOUT:   %AssignWith.impl_witness_table.db3 = impl_witness_table (%Core.import_ref.a175), @Int.as.AssignWith.impl.7b7 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %M.decl: %M.type = fn_decl @M [concrete = constants.%M.e50] {
// CHECK:STDOUT:     %p.param_patt: %pattern_type.354 = value_param_pattern [concrete = constants.%p.param_patt]
// CHECK:STDOUT:     %p.patt: %pattern_type.354 = wrapper_binding_pattern p, %p.param_patt [concrete = constants.%p.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc9_24 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc9_24: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc9_24: Core.Form = init_form %i32.loc9_24 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %p.param: %tuple.type.35f = value_param call_param0
// CHECK:STDOUT:     %.loc9_18.1: type = splice_block %.loc9_18.3 [concrete = constants.%tuple.type.35f] {
// CHECK:STDOUT:       %i32.loc9_10: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %i32.loc9_15: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %.loc9_18.2: %tuple.type.315 = tuple_literal (%i32.loc9_10, %i32.loc9_15) [concrete = constants.%tuple.be0]
// CHECK:STDOUT:       %.loc9_18.3: type = converted %.loc9_18.2, constants.%tuple.type.35f [concrete = constants.%tuple.type.35f]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: %tuple.type.35f = wrapper_binding p, %p.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @M(%p.param: %tuple.type.35f) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %p.ref: %tuple.type.35f = name_ref p, %p
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %n.patt: %pattern_type.d94 = ref_binding_pattern n [concrete = constants.%n.patt]
// CHECK:STDOUT:     %n.var_patt: %pattern_type.d94 = var_pattern %n.patt [concrete = constants.%n.var_patt]
// CHECK:STDOUT:     %expr_patt: %pattern_type.dc0 = expr_pattern %int_1 in [concrete] {
// CHECK:STDOUT:       %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %.loc11_24: %pattern_type.950e = tuple_pattern (%n.var_patt, %expr_patt) [concrete = constants.%.f1b]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %tuple.elem1: %i32 = tuple_access %p.ref, element1
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc11_26: %.e72 = impl_witness_access constants.%EqWith.impl_witness.504, element0 [concrete = constants.%T.as_type.as.EqWith.impl.Equal.3ea1eb.2]
// CHECK:STDOUT:   %bound_method.loc11_26.1: <bound method> = bound_method %int_1, %impl.elem0.loc11_26 [concrete = constants.%T.as_type.as.EqWith.impl.Equal.bound.f5b34e.1]
// CHECK:STDOUT:   %specific_fn.loc11_26: <specific function> = specific_function %impl.elem0.loc11_26, @T.as_type.as.EqWith.impl.Equal.1(constants.%int_32, constants.%ImplicitAs.facet) [concrete = constants.%T.as_type.as.EqWith.impl.Equal.specific_fn.1dd672.1]
// CHECK:STDOUT:   %bound_method.loc11_26.2: <bound method> = bound_method %int_1, %specific_fn.loc11_26 [concrete = constants.%bound_method.c4ef5d.1]
// CHECK:STDOUT:   %.loc11_26.1: %T.as_type.as.EqWith.impl.Equal.type.2f1043.1 = specific_constant imports.%Core.Equal.156, @T.as_type.as.EqWith.impl(constants.%int_32, constants.%ImplicitAs.facet) [concrete = constants.%T.as_type.as.EqWith.impl.Equal.3ea1eb.1]
// CHECK:STDOUT:   %Equal.ref: %T.as_type.as.EqWith.impl.Equal.type.2f1043.1 = name_ref Equal, %.loc11_26.1 [concrete = constants.%T.as_type.as.EqWith.impl.Equal.3ea1eb.1]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_1, %Equal.ref [concrete = constants.%T.as_type.as.EqWith.impl.Equal.bound.f5b34e.2]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.specific_fn: <specific function> = specific_function %Equal.ref, @T.as_type.as.EqWith.impl.Equal.2(constants.%int_32, constants.%ImplicitAs.facet) [concrete = constants.%T.as_type.as.EqWith.impl.Equal.specific_fn.1dd672.2]
// CHECK:STDOUT:   %bound_method.loc11_26.3: <bound method> = bound_method %int_1, %T.as_type.as.EqWith.impl.Equal.specific_fn [concrete = constants.%bound_method.c4ef5d.2]
// CHECK:STDOUT:   %impl.elem0.loc11_23: %.8f2 = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c66]
// CHECK:STDOUT:   %bound_method.loc11_23.1: <bound method> = bound_method %int_1, %impl.elem0.loc11_23 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.9c8]
// CHECK:STDOUT:   %specific_fn.loc11_23: <specific function> = specific_function %impl.elem0.loc11_23, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc11_23.2: <bound method> = bound_method %int_1, %specific_fn.loc11_23 [concrete = constants.%bound_method.5fc]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc11_23: init %i32 = call %bound_method.loc11_23.2(%int_1) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc11_23.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc11_23 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc11_23.2: %i32 = converted %int_1, %.loc11_23.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc11_26.3(%.loc11_23.2, %tuple.elem1)
// CHECK:STDOUT:   %.loc11_26.2: bool = value_of_initializer %T.as_type.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc11_26.3: bool = converted %T.as_type.as.EqWith.impl.Equal.call, %.loc11_26.2
// CHECK:STDOUT:   if %.loc11_26.3 br !match.case.then else br !match.case.else
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then:
// CHECK:STDOUT:   %tuple.elem0: %i32 = tuple_access %p.ref, element0
// CHECK:STDOUT:   %n.var: ref %i32 = var_storage %n.var_patt
// CHECK:STDOUT:   %impl.elem0.loc10: %.0fb = impl_witness_access constants.%Copy.impl_witness.a09, element0 [concrete = constants.%Int.as.Copy.impl.Op.ec0]
// CHECK:STDOUT:   %bound_method.loc10_10.1: <bound method> = bound_method %tuple.elem0, %impl.elem0.loc10
// CHECK:STDOUT:   %specific_fn.loc10: <specific function> = specific_function %impl.elem0.loc10, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc10_10.2: <bound method> = bound_method %tuple.elem0, %specific_fn.loc10
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc10: init %i32 = call %bound_method.loc10_10.2(%tuple.elem0)
// CHECK:STDOUT:   assign %n.var, %Int.as.Copy.impl.Op.call.loc10
// CHECK:STDOUT:   %i32.loc11: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %n: ref %i32 = wrapper_binding n, %n.var
// CHECK:STDOUT:   %n.ref.loc11_31: ref %i32 = name_ref n, %n
// CHECK:STDOUT:   %n.ref.loc11_35: ref %i32 = name_ref n, %n
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %impl.elem1: %.f71 = impl_witness_access constants.%MulWith.impl_witness.2e1, element1 [concrete = constants.%Int.as.MulWith.impl.Op.2de973.2]
// CHECK:STDOUT:   %bound_method.loc11_37.1: <bound method> = bound_method %n.ref.loc11_35, %impl.elem1
// CHECK:STDOUT:   %specific_fn.loc11_37: <specific function> = specific_function %impl.elem1, @Int.as.MulWith.impl.Op.2(constants.%int_32, constants.%ImplicitAs.facet) [concrete = constants.%Int.as.MulWith.impl.Op.specific_fn.038647.1]
// CHECK:STDOUT:   %bound_method.loc11_37.2: <bound method> = bound_method %n.ref.loc11_35, %specific_fn.loc11_37
// CHECK:STDOUT:   %.loc11_35: %i32 = acquire_value %n.ref.loc11_35
// CHECK:STDOUT:   %.loc11_37.1: %Int.as.MulWith.impl.Op.type.1cbbac.1 = specific_constant imports.%Core.Op.219, @Int.as.MulWith.impl.11c(constants.%int_32, constants.%ImplicitAs.facet) [concrete = constants.%Int.as.MulWith.impl.Op.2de973.1]
// CHECK:STDOUT:   %Op.ref: %Int.as.MulWith.impl.Op.type.1cbbac.1 = name_ref Op, %.loc11_37.1 [concrete = constants.%Int.as.MulWith.impl.Op.2de973.1]
// CHECK:STDOUT:   %Int.as.MulWith.impl.Op.bound: <bound method> = bound_method %.loc11_35, %Op.ref
// CHECK:STDOUT:   %Int.as.MulWith.impl.Op.specific_fn: <specific function> = specific_function %Op.ref, @Int.as.MulWith.impl.Op.3(constants.%int_32, constants.%ImplicitAs.facet) [concrete = constants.%Int.as.MulWith.impl.Op.specific_fn.038647.2]
// CHECK:STDOUT:   %bound_method.loc11_37.3: <bound method> = bound_method %.loc11_35, %Int.as.MulWith.impl.Op.specific_fn
// CHECK:STDOUT:   %impl.elem0.loc11_39: %.8f2 = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c66]
// CHECK:STDOUT:   %bound_method.loc11_39.1: <bound method> = bound_method %int_2, %impl.elem0.loc11_39 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.b8c]
// CHECK:STDOUT:   %specific_fn.loc11_39: <specific function> = specific_function %impl.elem0.loc11_39, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc11_39.2: <bound method> = bound_method %int_2, %specific_fn.loc11_39 [concrete = constants.%bound_method.54c]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc11_39: init %i32 = call %bound_method.loc11_39.2(%int_2) [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc11_39.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc11_39 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc11_39.2: %i32 = converted %int_2, %.loc11_39.1 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %Int.as.MulWith.impl.Op.call: init %i32 = call %bound_method.loc11_37.3(%.loc11_35, %.loc11_39.2)
// CHECK:STDOUT:   %impl.elem0.loc11_33: %.f13 = impl_witness_access constants.%AssignWith.impl_witness.fae, element0 [concrete = constants.%Int.as.AssignWith.impl.Op.fa5]
// CHECK:STDOUT:   %bound_method.loc11_33.1: <bound method> = bound_method %n.ref.loc11_31, %impl.elem0.loc11_33
// CHECK:STDOUT:   %specific_fn.loc11_33: <specific function> = specific_function %impl.elem0.loc11_33, @Int.as.AssignWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AssignWith.impl.Op.specific_fn.443]
// CHECK:STDOUT:   %bound_method.loc11_33.2: <bound method> = bound_method %n.ref.loc11_31, %specific_fn.loc11_33
// CHECK:STDOUT:   %.loc11_37.2: %i32 = value_of_initializer %Int.as.MulWith.impl.Op.call
// CHECK:STDOUT:   %.loc11_37.3: %i32 = converted %Int.as.MulWith.impl.Op.call, %.loc11_37.2
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method.loc11_33.2(%n.ref.loc11_31, %.loc11_37.3)
// CHECK:STDOUT:   %n.ref.loc11_49: ref %i32 = name_ref n, %n
// CHECK:STDOUT:   %.loc11_49: %i32 = acquire_value %n.ref.loc11_49
// CHECK:STDOUT:   %impl.elem0.loc11_49: %.0fb = impl_witness_access constants.%Copy.impl_witness.a09, element0 [concrete = constants.%Int.as.Copy.impl.Op.ec0]
// CHECK:STDOUT:   %bound_method.loc11_49.1: <bound method> = bound_method %.loc11_49, %impl.elem0.loc11_49
// CHECK:STDOUT:   %specific_fn.loc11_49: <specific function> = specific_function %impl.elem0.loc11_49, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc11_49.2: <bound method> = bound_method %.loc11_49, %specific_fn.loc11_49
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc11: init %i32 = call %bound_method.loc11_49.2(%.loc11_49)
// CHECK:STDOUT:   return %Int.as.Copy.impl.Op.call.loc11
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc12: %.8f2 = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c66]
// CHECK:STDOUT:   %bound_method.loc12_26.1: <bound method> = bound_method %int_0, %impl.elem0.loc12 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.ef6]
// CHECK:STDOUT:   %specific_fn.loc12: <specific function> = specific_function %impl.elem0.loc12, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc12_26.2: <bound method> = bound_method %int_0, %specific_fn.loc12 [concrete = constants.%bound_method.79d]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc12: init %i32 = call %bound_method.loc12_26.2(%int_0) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc12: init %i32 = converted %int_0, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc12 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   return %.loc12
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11_11.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11_11.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
