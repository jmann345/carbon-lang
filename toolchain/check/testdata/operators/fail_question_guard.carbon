// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/operators/fail_question_guard.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/operators/fail_question_guard.carbon

// Postfix `?` and match guards. A `case` guard is checked inline in its arm's
// body block, and a `default` guard in a captured region. `?` is rejected in
// either guard, and accepted in the body of a guarded arm, after its guard.

// --- lib.carbon
library "[[@TEST_NAME]]";

choice MyResult(T: type, E: type) {
  Success(v: T),
  Failure(e: E)
}

// Returns a value of any type by never returning.
fn Diverge(generic T2: type) -> T2 { return Diverge(T2); }

impl forall [T: type, E: type] MyResult(T, E) as Core.Try
    where .ContinueType = T and .BreakType = E {
  fn Branch(self) -> Core.ControlFlow(T, E) {
    match (self) {
      case .Success(v: T) => { return Core.ControlFlow(T, E).Continue(v); }
      case .Failure(e: E) => { return Core.ControlFlow(T, E).Break(e); }
    }
    return Diverge(Core.ControlFlow(T, E));
  }
  fn FromBreak(e: E) -> Self { return MyResult(T, E).Failure(e); }
}

fn H(n: i32) -> MyResult(i32, i32) { return MyResult(i32, i32).Success(n); }

// --- guarded_arm_body.carbon
library "[[@TEST_NAME]]";

import library "lib";

//@dump-sem-ir-begin
fn CaseBody(r: MyResult(i32, i32)) -> MyResult(i32, i32) {
  match (r) {
    case .Success(v: i32) if (v > 0) => {
      var w: i32 = H(v)?;
      return MyResult(i32, i32).Success(w);
    }
    case .Success(u: i32) => { return MyResult(i32, i32).Success(u); }
    case .Failure(e: i32) => { return MyResult(i32, i32).Failure(e); }
  }
  return MyResult(i32, i32).Failure(0);
}

fn DefaultBody(n: i32) -> MyResult(i32, i32) {
  match (n) {
    case 0 => { return MyResult(i32, i32).Success(0); }
    default if (n > 0) => {
      var w: i32 = H(n)?;
      return MyResult(i32, i32).Success(w);
    }
    default => { return MyResult(i32, i32).Failure(n); }
  }
  return MyResult(i32, i32).Failure(0);
}
//@dump-sem-ir-end

// --- fail_default_guard.carbon
library "[[@TEST_NAME]]";

import library "lib";

fn DefaultGuard(n: i32) -> MyResult(i32, i32) {
  match (n) {
    case 0 => { return MyResult(i32, i32).Success(0); }
    // CHECK:STDERR:        ╭─┤ fail_default_guard.carbon:[[@LINE+8]]:17
    // CHECK:STDERR: ->     │     default if (H(n)? > 0) => { return MyResult(i32, i32).Success(n); }
    // CHECK:STDERR:        ·                 ┳━━━━
    // CHECK:STDERR:        ·                 ┗━━┫ error: `?` cannot be used inside a pattern, a `case` guard,
    // CHECK:STDERR:        ·                    ┃        or a binding's type expression
    // CHECK:STDERR:        ·                    ┃        [QuestionInPatternContext]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    default if (H(n)? > 0) => { return MyResult(i32, i32).Success(n); }
    default => { return MyResult(i32, i32).Failure(n); }
  }
  return MyResult(i32, i32).Failure(0);
}

// --- fail_guard_after_guarded_body.carbon
library "[[@TEST_NAME]]";

import library "lib";

fn SecondGuard(r: MyResult(i32, i32)) -> MyResult(i32, i32) {
  match (r) {
    case .Success(v: i32) if (v > 0) => {
      var w: i32 = H(v)?;
      return MyResult(i32, i32).Success(w);
    }
    // CHECK:STDERR:        ╭─┤ fail_guard_after_guarded_body.carbon:[[@LINE+9]]:31
    // CHECK:STDERR: ->     │     case .Success(x: i32) if (H(x)? > 0) => {
    // CHECK:STDERR:        ·                               ┳━━━━
    // CHECK:STDERR:        ·                               ┗━━┫ error: `?` cannot be used inside a pattern, a
    // CHECK:STDERR:        ·                                  ┃        `case` guard, or a binding's type
    // CHECK:STDERR:        ·                                  ┃        expression
    // CHECK:STDERR:        ·                                  ┃        [QuestionInPatternContext]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    case .Success(x: i32) if (H(x)? > 0) => {
      return MyResult(i32, i32).Success(x);
    }
    case .Success(u: i32) => { return MyResult(i32, i32).Success(u); }
    case .Failure(e: i32) => { return MyResult(i32, i32).Failure(e); }
  }
  return MyResult(i32, i32).Failure(0);
}

// CHECK:STDOUT: --- guarded_arm_body.carbon = $guarded_arm_body
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %MyResult.type: type = parameterized_class_name_type @MyResult [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %MyResult.generic: %MyResult.type = struct_value () [concrete]
// CHECK:STDOUT:   %E: type = symbolic_binding E, 1 [symbolic]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %pattern_type.dc0: type = pattern_type Core.IntLiteral [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %MyResult.Failure.type.fc4: type = fn_type @MyResult.Failure, @MyResult(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %MyResult.Failure.fda: %MyResult.Failure.type.fc4 = struct_value () [symbolic]
// CHECK:STDOUT:   %MyResult.Success.type.375: type = fn_type @MyResult.Success, @MyResult(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %MyResult.Success.d8d: %MyResult.Success.type.375 = struct_value () [symbolic]
// CHECK:STDOUT:   %int_0.97a: %u1 = int_value 0 [concrete]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.d4bbe0.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %MyResult.0b0: type = class_type @MyResult, @MyResult(%i32, %i32) [concrete]
// CHECK:STDOUT:   %pattern_type.d55: type = pattern_type %MyResult.0b0 [concrete]
// CHECK:STDOUT:   %r.param_patt: %pattern_type.d55 = value_param_pattern [concrete]
// CHECK:STDOUT:   %r.patt: %pattern_type.d55 = wrapper_binding_pattern r, %r.param_patt [concrete]
// CHECK:STDOUT:   %.109: Core.Form = init_form %MyResult.0b0 [concrete]
// CHECK:STDOUT:   %return.param_patt.942: %pattern_type.d55 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.ece: %pattern_type.d55 = return_slot_pattern %return.param_patt.942, %MyResult.0b0 [concrete]
// CHECK:STDOUT:   %CaseBody.type: type = fn_type @CaseBody [concrete]
// CHECK:STDOUT:   %CaseBody: %CaseBody.type = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %.145e: type = custom_layout_type {size=4, align=4, .Success@0: %tuple.type.294, .Failure@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.6bc: type = struct_type {.discriminant: %u1, .payload: %.145e} [concrete]
// CHECK:STDOUT:   %MyResult.Success.type.f75: type = fn_type @MyResult.Success, @MyResult(%i32, %i32) [concrete]
// CHECK:STDOUT:   %MyResult.Success.aac: %MyResult.Success.type.f75 = struct_value () [concrete]
// CHECK:STDOUT:   %MyResult.Failure.type.c63: type = fn_type @MyResult.Failure, @MyResult(%i32, %i32) [concrete]
// CHECK:STDOUT:   %MyResult.Failure.875: %MyResult.Failure.type.c63 = struct_value () [concrete]
// CHECK:STDOUT:   %v.patt.20f: %pattern_type.d94 = value_binding_pattern v [concrete]
// CHECK:STDOUT:   %pattern_type.6e0: type = pattern_type %tuple.type.294 [concrete]
// CHECK:STDOUT:   %.d4d: %pattern_type.6e0 = tuple_pattern (%v.patt.20f) [concrete]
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
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.916: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.d82 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.3ce: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.d82, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.cee: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.specific_fn.3ce [concrete]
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
// CHECK:STDOUT:   %w.patt: %pattern_type.d94 = ref_binding_pattern w [concrete]
// CHECK:STDOUT:   %w.var_patt: %pattern_type.d94 = var_pattern %w.patt [concrete]
// CHECK:STDOUT:   %H.type: type = fn_type @H [concrete]
// CHECK:STDOUT:   %H: %H.type = struct_value () [concrete]
// CHECK:STDOUT:   %n.param_patt: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %n.patt: %pattern_type.d94 = wrapper_binding_pattern n, %n.param_patt [concrete]
// CHECK:STDOUT:   %Try.type: type = facet_type <@Try> [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.type.b09: type = fn_type @MyResult.as.Try.impl.FromBreak, @MyResult.as.Try.impl(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.d4e: %MyResult.as.Try.impl.FromBreak.type.b09 = struct_value () [symbolic]
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.type.873: type = fn_type @MyResult.as.Try.impl.Branch, @MyResult.as.Try.impl(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.52a: %MyResult.as.Try.impl.Branch.type.873 = struct_value () [symbolic]
// CHECK:STDOUT:   %Try.impl_witness.573: <witness> = impl_witness imports.%Try.impl_witness_table, @MyResult.as.Try.impl(%i32, %i32) [concrete]
// CHECK:STDOUT:   %Try.facet: %Try.type = facet_value %MyResult.0b0, (%Try.impl_witness.573) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.53d: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type.df9: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Try.facet) [concrete]
// CHECK:STDOUT:   %.260: type = fn_type_with_self_type %Try.WithSelf.Branch.type.53d, %Try.facet [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.type.740: type = fn_type @MyResult.as.Try.impl.Branch, @MyResult.as.Try.impl(%i32, %i32) [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.893: %MyResult.as.Try.impl.Branch.type.740 = struct_value () [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.type.65f: type = fn_type @MyResult.as.Try.impl.FromBreak, @MyResult.as.Try.impl(%i32, %i32) [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.83e: %MyResult.as.Try.impl.FromBreak.type.65f = struct_value () [concrete]
// CHECK:STDOUT:   %ControlFlow.dfc: type = class_type @ControlFlow, @ControlFlow(%i32, %i32) [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.specific_fn: <specific function> = specific_function %MyResult.as.Try.impl.Branch.893, @MyResult.as.Try.impl.Branch(%i32, %i32) [concrete]
// CHECK:STDOUT:   %.fbf: type = custom_layout_type {size=4, align=4, .Continue@0: %tuple.type.294, .Break@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.e33: type = struct_type {.discriminant: %u1, .payload: %.fbf} [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.470 [concrete]
// CHECK:STDOUT:   %bound_method.47f: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.b10: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.d82 [concrete]
// CHECK:STDOUT:   %bound_method.87c: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.3ce [concrete]
// CHECK:STDOUT:   %.43a: type = fn_type_with_self_type %Try.WithSelf.FromBreak.type.df9, %Try.facet [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.specific_fn: <specific function> = specific_function %MyResult.as.Try.impl.FromBreak.83e, @MyResult.as.Try.impl.FromBreak(%i32, %i32) [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc9_24.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc9_24.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c2b: %Destroy.type = facet_value %i32, (%DestroyImpl.impl_witness.077, %custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc9_24.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.4: %SubobjectDestroy.WithSelf.Op.type.6870fd.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.329: %SubobjectDestroy.type = facet_value %.fbf, (%custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d40: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.329) [concrete]
// CHECK:STDOUT:   %Destroy.facet.eb0: %Destroy.type = facet_value %.fbf, (%DestroyImpl.impl_witness.d40, %custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.b66: %SubobjectDestroy.type = facet_value %u1, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.1e5: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.b66) [concrete]
// CHECK:STDOUT:   %Destroy.facet.e08: %Destroy.type = facet_value %u1, (%DestroyImpl.impl_witness.1e5, %custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.6: type = fn_type @SubobjectDestroy.WithSelf.Op.loc9_24.6 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.6: %SubobjectDestroy.WithSelf.Op.type.6870fd.6 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.6: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.6), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.929: %SubobjectDestroy.type = facet_value %ControlFlow.dfc, (%custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.f67: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.929) [concrete]
// CHECK:STDOUT:   %Destroy.facet.7c5: %Destroy.type = facet_value %ControlFlow.dfc, (%DestroyImpl.impl_witness.f67, %custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.7: type = fn_type @SubobjectDestroy.WithSelf.Op.loc9_23.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.7: %SubobjectDestroy.WithSelf.Op.type.6870fd.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.7: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.7), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.7c6: %SubobjectDestroy.type = facet_value %.145e, (%custom_witness.b80ef6.7) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.39f: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.7c6) [concrete]
// CHECK:STDOUT:   %Destroy.facet.937: %Destroy.type = facet_value %.145e, (%DestroyImpl.impl_witness.39f, %custom_witness.b80ef6.7) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.9: type = fn_type @SubobjectDestroy.WithSelf.Op.loc9_23.3 [concrete]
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
// CHECK:STDOUT:   %MyResult.Success.specific_fn: <specific function> = specific_function %MyResult.Success.aac, @MyResult.Success(%i32, %i32) [concrete]
// CHECK:STDOUT:   %u.patt: %pattern_type.d94 = value_binding_pattern u [concrete]
// CHECK:STDOUT:   %.15b: %pattern_type.6e0 = tuple_pattern (%u.patt) [concrete]
// CHECK:STDOUT:   %e.patt.aa8: %pattern_type.d94 = value_binding_pattern e [concrete]
// CHECK:STDOUT:   %.12f: %pattern_type.6e0 = tuple_pattern (%e.patt.aa8) [concrete]
// CHECK:STDOUT:   %MyResult.Failure.specific_fn.e7d: <specific function> = specific_function %MyResult.Failure.875, @MyResult.Failure(%i32, %i32) [concrete]
// CHECK:STDOUT:   %DefaultBody.type: type = fn_type @DefaultBody [concrete]
// CHECK:STDOUT:   %DefaultBody: %DefaultBody.type = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.2bc: type = facet_type <@EqWith, @EqWith(%i32)> [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.type.f29d5f.1: type = fn_type @T.as_type.as.EqWith.impl.Equal.3, @T.as_type.as.EqWith.impl.e67(%N, %T.f16) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.e8c54e.1: %T.as_type.as.EqWith.impl.Equal.type.f29d5f.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.type.f29d5f.2: type = fn_type @T.as_type.as.EqWith.impl.Equal.4, @T.as_type.as.EqWith.impl.e67(%N, %T.f16) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.e8c54e.2: %T.as_type.as.EqWith.impl.Equal.type.f29d5f.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.1bb: <witness> = impl_witness imports.%EqWith.impl_witness_table.44b, @T.as_type.as.EqWith.impl.e67(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %EqWith.facet.6ce: %EqWith.type.2bc = facet_value Core.IntLiteral, (%EqWith.impl_witness.1bb) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.a4d: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%i32, %EqWith.facet.6ce) [concrete]
// CHECK:STDOUT:   %.318: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.a4d, %EqWith.facet.6ce [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.type.386128.1: type = fn_type @T.as_type.as.EqWith.impl.Equal.4, @T.as_type.as.EqWith.impl.e67(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.567520.1: %T.as_type.as.EqWith.impl.Equal.type.386128.1 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.type.386128.2: type = fn_type @T.as_type.as.EqWith.impl.Equal.3, @T.as_type.as.EqWith.impl.e67(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.567520.2: %T.as_type.as.EqWith.impl.Equal.type.386128.2 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.bound.f246bb.1: <bound method> = bound_method %int_0.5c6, %T.as_type.as.EqWith.impl.Equal.567520.2 [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.specific_fn.c4b49b.1: <specific function> = specific_function %T.as_type.as.EqWith.impl.Equal.567520.2, @T.as_type.as.EqWith.impl.Equal.3(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %bound_method.6c7529.1: <bound method> = bound_method %int_0.5c6, %T.as_type.as.EqWith.impl.Equal.specific_fn.c4b49b.1 [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.bound.f246bb.2: <bound method> = bound_method %int_0.5c6, %T.as_type.as.EqWith.impl.Equal.567520.1 [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.specific_fn.c4b49b.2: <specific function> = specific_function %T.as_type.as.EqWith.impl.Equal.567520.1, @T.as_type.as.EqWith.impl.Equal.4(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %bound_method.6c7529.2: <bound method> = bound_method %int_0.5c6, %T.as_type.as.EqWith.impl.Equal.specific_fn.c4b49b.2 [concrete]
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.MyResult: %MyResult.type = import_ref Main//lib, MyResult, loaded [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:   %Main.H: %H.type = import_ref Main//lib, H, loaded [concrete = constants.%H]
// CHECK:STDOUT:   %Main.import_ref.005: @MyResult.%MyResult.Success.type (%MyResult.Success.type.375) = import_ref Main//lib, loc3_35, loaded [symbolic = @MyResult.%MyResult.Success (constants.%MyResult.Success.d8d)]
// CHECK:STDOUT:   %Main.import_ref.572: @MyResult.%MyResult.Failure.type (%MyResult.Failure.type.fc4) = import_ref Main//lib, loc3_35, loaded [symbolic = @MyResult.%MyResult.Failure (constants.%MyResult.Failure.fda)]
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
// CHECK:STDOUT:   %Main.import_ref.0b3 = import_ref Main//lib, loc12_48, unloaded
// CHECK:STDOUT:   %Main.import_ref.6e9 = import_ref Main//lib, loc12_48, unloaded
// CHECK:STDOUT:   %Main.import_ref.4cf: @MyResult.as.Try.impl.%MyResult.as.Try.impl.Branch.type (%MyResult.as.Try.impl.Branch.type.873) = import_ref Main//lib, loc13_45, loaded [symbolic = @MyResult.as.Try.impl.%MyResult.as.Try.impl.Branch (constants.%MyResult.as.Try.impl.Branch.52a)]
// CHECK:STDOUT:   %Main.import_ref.e1b: @MyResult.as.Try.impl.%MyResult.as.Try.impl.FromBreak.type (%MyResult.as.Try.impl.FromBreak.type.b09) = import_ref Main//lib, loc20_30, loaded [symbolic = @MyResult.as.Try.impl.%MyResult.as.Try.impl.FromBreak (constants.%MyResult.as.Try.impl.FromBreak.d4e)]
// CHECK:STDOUT:   %Try.impl_witness_table = impl_witness_table (%Main.import_ref.0b3, %Main.import_ref.6e9, %Main.import_ref.4cf, %Main.import_ref.e1b), @MyResult.as.Try.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.72f: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.a1d) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.3c1)]
// CHECK:STDOUT:   %Copy.impl_witness_table.f44 = impl_witness_table (%Core.import_ref.72f), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.75e9: @T.as_type.as.EqWith.impl.e67.%T.as_type.as.EqWith.impl.Equal.type.2 (%T.as_type.as.EqWith.impl.Equal.type.f29d5f.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.EqWith.impl.e67.%T.as_type.as.EqWith.impl.Equal.2 (constants.%T.as_type.as.EqWith.impl.Equal.e8c54e.1)]
// CHECK:STDOUT:   %Core.import_ref.be3 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.44b = impl_witness_table (%Core.import_ref.75e9, %Core.import_ref.be3), @T.as_type.as.EqWith.impl.e67 [concrete]
// CHECK:STDOUT:   %Core.Equal.e4a: @T.as_type.as.EqWith.impl.e67.%T.as_type.as.EqWith.impl.Equal.type.1 (%T.as_type.as.EqWith.impl.Equal.type.f29d5f.2) = import_ref Core//prelude/types/int, Equal, loaded [symbolic = @T.as_type.as.EqWith.impl.e67.%T.as_type.as.EqWith.impl.Equal.1 (constants.%T.as_type.as.EqWith.impl.Equal.e8c54e.2)]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %CaseBody.decl: %CaseBody.type = fn_decl @CaseBody [concrete = constants.%CaseBody] {
// CHECK:STDOUT:     %r.param_patt: %pattern_type.d55 = value_param_pattern [concrete = constants.%r.param_patt]
// CHECK:STDOUT:     %r.patt: %pattern_type.d55 = wrapper_binding_pattern r, %r.param_patt [concrete = constants.%r.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d55 = out_param_pattern [concrete = constants.%return.param_patt.942]
// CHECK:STDOUT:     %return.patt: %pattern_type.d55 = return_slot_pattern %return.param_patt, %MyResult.loc6_56 [concrete = constants.%return.patt.ece]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %MyResult.ref.loc6_39: %MyResult.type = name_ref MyResult, imports.%Main.MyResult [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:     %i32.loc6_48: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %i32.loc6_53: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %MyResult.loc6_56: type = class_type @MyResult, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.0b0]
// CHECK:STDOUT:     %.loc6_56.6: Core.Form = init_form %MyResult.loc6_56 [concrete = constants.%.109]
// CHECK:STDOUT:     %r.param: %MyResult.0b0 = value_param call_param0
// CHECK:STDOUT:     %.loc6_33: type = splice_block %MyResult.loc6_33 [concrete = constants.%MyResult.0b0] {
// CHECK:STDOUT:       %MyResult.ref.loc6_16: %MyResult.type = name_ref MyResult, imports.%Main.MyResult [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:       %i32.loc6_25: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %i32.loc6_30: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %MyResult.loc6_33: type = class_type @MyResult, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.0b0]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %r: %MyResult.0b0 = wrapper_binding r, %r.param
// CHECK:STDOUT:     %return.param: ref %MyResult.0b0 = out_param call_param1
// CHECK:STDOUT:     %return: ref %MyResult.0b0 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %DefaultBody.decl: %DefaultBody.type = fn_decl @DefaultBody [concrete = constants.%DefaultBody] {
// CHECK:STDOUT:     %n.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%n.param_patt]
// CHECK:STDOUT:     %n.patt: %pattern_type.d94 = wrapper_binding_pattern n, %n.param_patt [concrete = constants.%n.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d55 = out_param_pattern [concrete = constants.%return.param_patt.942]
// CHECK:STDOUT:     %return.patt: %pattern_type.d55 = return_slot_pattern %return.param_patt, %MyResult.loc18 [concrete = constants.%return.patt.ece]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %MyResult.ref.loc18: %MyResult.type = name_ref MyResult, imports.%Main.MyResult [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:     %i32.loc18_36: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %i32.loc18_41: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %MyResult.loc18: type = class_type @MyResult, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.0b0]
// CHECK:STDOUT:     %.loc18_44.5: Core.Form = init_form %MyResult.loc18 [concrete = constants.%.109]
// CHECK:STDOUT:     %n.param: %i32 = value_param call_param0
// CHECK:STDOUT:     %i32.loc18_19: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %n: %i32 = wrapper_binding n, %n.param
// CHECK:STDOUT:     %return.param: ref %MyResult.0b0 = out_param call_param1
// CHECK:STDOUT:     %return: ref %MyResult.0b0 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @CaseBody(%r.param: %MyResult.0b0) -> out %return.param: %MyResult.0b0 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %r.ref: %MyResult.0b0 = name_ref r, %r
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %v.patt: %pattern_type.d94 = value_binding_pattern v [concrete = constants.%v.patt.20f]
// CHECK:STDOUT:     %.loc8_20: %pattern_type.6e0 = tuple_pattern (%v.patt) [concrete = constants.%.d4d]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_0.loc8_27: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc8_27.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc8_27.1: <bound method> = bound_method %int_0.loc8_27, %impl.elem0.loc8_27.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.837]
// CHECK:STDOUT:   %specific_fn.loc8_27.1: <specific function> = specific_function %impl.elem0.loc8_27.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc8_27.2: <bound method> = bound_method %int_0.loc8_27, %specific_fn.loc8_27.1 [concrete = constants.%bound_method.ff6]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc8_27: init %u1 = call %bound_method.loc8_27.2(%int_0.loc8_27) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc8_27.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc8_27 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc8_27.2: %u1 = converted %int_0.loc8_27, %.loc8_27.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc8_27.3: ref %u1 = class_element_access %r.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc8_27.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc8_27.3: <bound method> = bound_method %.loc8_27.2, %impl.elem0.loc8_27.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.916]
// CHECK:STDOUT:   %specific_fn.loc8_27.2: <specific function> = specific_function %impl.elem0.loc8_27.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc8_27.4: <bound method> = bound_method %.loc8_27.2, %specific_fn.loc8_27.2 [concrete = constants.%bound_method.cee]
// CHECK:STDOUT:   %.loc8_27.4: %u1 = acquire_value %.loc8_27.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc8: init bool = call %bound_method.loc8_27.4(%.loc8_27.2, %.loc8_27.4)
// CHECK:STDOUT:   %.loc8_27.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc8
// CHECK:STDOUT:   %.loc8_27.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc8, %.loc8_27.5
// CHECK:STDOUT:   if %.loc8_27.6 br !.loc8_27.1 else br !.loc8_27.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc8_27.1:
// CHECK:STDOUT:   %.loc8_27.7: ref %.145e = class_element_access %r.ref, element1
// CHECK:STDOUT:   %.loc8_27.8: ref %tuple.type.294 = class_element_access %.loc8_27.7, element0
// CHECK:STDOUT:   %tuple.elem0.loc8: ref %i32 = tuple_access %.loc8_27.8, element0
// CHECK:STDOUT:   %.loc8_27.9: %i32 = acquire_value %tuple.elem0.loc8
// CHECK:STDOUT:   %i32.loc8: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %v: %i32 = wrapper_binding v, %.loc8_27.9
// CHECK:STDOUT:   %v.ref.loc8: %i32 = name_ref v, %v
// CHECK:STDOUT:   %int_0.loc8_35: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem2.loc8: %.006 = impl_witness_access constants.%OrderedWith.impl_witness.7d3, element2 [concrete = constants.%Int.as.OrderedWith.impl.Greater.38afb1.2]
// CHECK:STDOUT:   %bound_method.loc8_33.1: <bound method> = bound_method %v.ref.loc8, %impl.elem2.loc8
// CHECK:STDOUT:   %specific_fn.loc8_33: <specific function> = specific_function %impl.elem2.loc8, @Int.as.OrderedWith.impl.Greater.2(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%Int.as.OrderedWith.impl.Greater.specific_fn.7d45e7.1]
// CHECK:STDOUT:   %bound_method.loc8_33.2: <bound method> = bound_method %v.ref.loc8, %specific_fn.loc8_33
// CHECK:STDOUT:   %.loc8_33.1: %Int.as.OrderedWith.impl.Greater.type.024fc9.1 = specific_constant imports.%Core.Greater.72a, @Int.as.OrderedWith.impl.7f4(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%Int.as.OrderedWith.impl.Greater.38afb1.1]
// CHECK:STDOUT:   %Greater.ref: %Int.as.OrderedWith.impl.Greater.type.024fc9.1 = name_ref Greater, %.loc8_33.1 [concrete = constants.%Int.as.OrderedWith.impl.Greater.38afb1.1]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.bound: <bound method> = bound_method %v.ref.loc8, %Greater.ref
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.specific_fn: <specific function> = specific_function %Greater.ref, @Int.as.OrderedWith.impl.Greater.3(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%Int.as.OrderedWith.impl.Greater.specific_fn.7d45e7.2]
// CHECK:STDOUT:   %bound_method.loc8_33.3: <bound method> = bound_method %v.ref.loc8, %Int.as.OrderedWith.impl.Greater.specific_fn
// CHECK:STDOUT:   %impl.elem0.loc8_35: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc8_35.1: <bound method> = bound_method %int_0.loc8_35, %impl.elem0.loc8_35 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.762]
// CHECK:STDOUT:   %specific_fn.loc8_35: <specific function> = specific_function %impl.elem0.loc8_35, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc8_35.2: <bound method> = bound_method %int_0.loc8_35, %specific_fn.loc8_35 [concrete = constants.%bound_method.036]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc8_35: init %i32 = call %bound_method.loc8_35.2(%int_0.loc8_35) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc8_35.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc8_35 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc8_35.2: %i32 = converted %int_0.loc8_35, %.loc8_35.1 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.call: init bool = call %bound_method.loc8_33.3(%v.ref.loc8, %.loc8_35.2)
// CHECK:STDOUT:   %.loc8_33.2: bool = value_of_initializer %Int.as.OrderedWith.impl.Greater.call
// CHECK:STDOUT:   %.loc8_33.3: bool = converted %Int.as.OrderedWith.impl.Greater.call, %.loc8_33.2
// CHECK:STDOUT:   if %.loc8_33.3 br !.loc8_36 else br !.loc8_27.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc8_36:
// CHECK:STDOUT:   %w.var: ref %i32 = var_storage %w.var_patt
// CHECK:STDOUT:   %H.ref: %H.type = name_ref H, imports.%Main.H [concrete = constants.%H]
// CHECK:STDOUT:   %v.ref.loc9: %i32 = name_ref v, %v
// CHECK:STDOUT:   %.loc9_23.1: ref %MyResult.0b0 = temporary_storage
// CHECK:STDOUT:   %H.call: init %MyResult.0b0 to %.loc9_23.1 = call %H.ref(%v.ref.loc9)
// CHECK:STDOUT:   %.loc9_23.2: ref %MyResult.0b0 = temporary %.loc9_23.1, %H.call
// CHECK:STDOUT:   %impl.elem2.loc9: %.260 = impl_witness_access constants.%Try.impl_witness.573, element2 [concrete = constants.%MyResult.as.Try.impl.Branch.893]
// CHECK:STDOUT:   %bound_method.loc9_24.1: <bound method> = bound_method %.loc9_23.2, %impl.elem2.loc9
// CHECK:STDOUT:   %specific_fn.loc9_24.1: <specific function> = specific_function %impl.elem2.loc9, @MyResult.as.Try.impl.Branch(constants.%i32, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.Branch.specific_fn]
// CHECK:STDOUT:   %bound_method.loc9_24.2: <bound method> = bound_method %.loc9_23.2, %specific_fn.loc9_24.1
// CHECK:STDOUT:   %.loc9_24.1: ref %ControlFlow.dfc = temporary_storage
// CHECK:STDOUT:   %.loc9_23.3: %MyResult.0b0 = acquire_value %.loc9_23.2
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.call: init %ControlFlow.dfc to %.loc9_24.1 = call %bound_method.loc9_24.2(%.loc9_23.3)
// CHECK:STDOUT:   %.loc9_24.2: ref %ControlFlow.dfc = temporary %.loc9_24.1, %MyResult.as.Try.impl.Branch.call
// CHECK:STDOUT:   %int_1.loc9: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc9_24.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc9_24.3: <bound method> = bound_method %int_1.loc9, %impl.elem0.loc9_24.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143]
// CHECK:STDOUT:   %specific_fn.loc9_24.2: <specific function> = specific_function %impl.elem0.loc9_24.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc9_24.4: <bound method> = bound_method %int_1.loc9, %specific_fn.loc9_24.2 [concrete = constants.%bound_method.47f]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc9: init %u1 = call %bound_method.loc9_24.4(%int_1.loc9) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc9_24.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc9 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc9_24.4: %u1 = converted %int_1.loc9, %.loc9_24.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc9_24.5: ref %u1 = class_element_access %.loc9_24.2, element0
// CHECK:STDOUT:   %impl.elem0.loc9_24.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc9_24.5: <bound method> = bound_method %.loc9_24.4, %impl.elem0.loc9_24.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.b10]
// CHECK:STDOUT:   %specific_fn.loc9_24.3: <specific function> = specific_function %impl.elem0.loc9_24.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc9_24.6: <bound method> = bound_method %.loc9_24.4, %specific_fn.loc9_24.3 [concrete = constants.%bound_method.87c]
// CHECK:STDOUT:   %.loc9_24.6: %u1 = acquire_value %.loc9_24.5
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc9: init bool = call %bound_method.loc9_24.6(%.loc9_24.4, %.loc9_24.6)
// CHECK:STDOUT:   %.loc9_24.7: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc9
// CHECK:STDOUT:   %.loc9_24.8: bool = converted %UInt.as.EqWith.impl.Equal.call.loc9, %.loc9_24.7
// CHECK:STDOUT:   if %.loc9_24.8 br !.loc9_24.1 else br !.loc9_24.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc9_24.1:
// CHECK:STDOUT:   %.loc9_24.9: ref %.fbf = class_element_access %.loc9_24.2, element1
// CHECK:STDOUT:   %.loc9_24.10: ref %tuple.type.294 = class_element_access %.loc9_24.9, element1
// CHECK:STDOUT:   %tuple.elem0.loc9_24.1: ref %i32 = tuple_access %.loc9_24.10, element0
// CHECK:STDOUT:   %.loc9_24.11: %i32 = acquire_value %tuple.elem0.loc9_24.1
// CHECK:STDOUT:   %Try.facet: %Try.type = facet_value constants.%MyResult.0b0, (constants.%Try.impl_witness.573) [concrete = constants.%Try.facet]
// CHECK:STDOUT:   %.loc9_24.12: %Try.type = converted constants.%MyResult.0b0, %Try.facet [concrete = constants.%Try.facet]
// CHECK:STDOUT:   %impl.elem3: %.43a = impl_witness_access constants.%Try.impl_witness.573, element3 [concrete = constants.%MyResult.as.Try.impl.FromBreak.83e]
// CHECK:STDOUT:   %specific_fn.loc9_24.4: <specific function> = specific_function %impl.elem3, @MyResult.as.Try.impl.FromBreak(constants.%i32, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   %.loc6_56.1: ref %MyResult.0b0 = splice_block %return.param {}
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.call: init %MyResult.0b0 to %.loc6_56.1 = call %specific_fn.loc9_24.4(%.loc9_24.11)
// CHECK:STDOUT:   %Destroy.facet.loc9_24.1: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc9_24.13: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc9_24.1 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %Destroy.facet.loc9_24.2: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc9_24.14: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc9_24.2 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc9_24.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc9_24.2)
// CHECK:STDOUT:   %Destroy.facet.loc9_23.1: %Destroy.type = facet_value constants.%MyResult.0b0, (constants.%DestroyImpl.impl_witness.49d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %.loc9_23.4: %Destroy.type = converted constants.%MyResult.0b0, %Destroy.facet.loc9_23.1 [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %Destroy.facet.loc9_23.2: %Destroy.type = facet_value constants.%MyResult.0b0, (constants.%DestroyImpl.impl_witness.49d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %.loc9_23.5: %Destroy.type = converted constants.%MyResult.0b0, %Destroy.facet.loc9_23.2 [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc9_23.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc9_23.2)
// CHECK:STDOUT:   %Destroy.facet.loc9_7.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc9_7.1: %Destroy.type = converted constants.%i32, %Destroy.facet.loc9_7.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc9_7.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc9_7.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc9_7.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc9_7.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%w.var)
// CHECK:STDOUT:   return %MyResult.as.Try.impl.FromBreak.call to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc9_24.2:
// CHECK:STDOUT:   %.loc9_24.15: ref %.fbf = class_element_access %.loc9_24.2, element1
// CHECK:STDOUT:   %.loc9_24.16: ref %tuple.type.294 = class_element_access %.loc9_24.15, element0
// CHECK:STDOUT:   %tuple.elem0.loc9_24.2: ref %i32 = tuple_access %.loc9_24.16, element0
// CHECK:STDOUT:   %.loc9_24.17: %i32 = acquire_value %tuple.elem0.loc9_24.2
// CHECK:STDOUT:   %impl.elem0.loc9_24.3: %.2b9 = impl_witness_access constants.%Copy.impl_witness.8af, element0 [concrete = constants.%Int.as.Copy.impl.Op.cae]
// CHECK:STDOUT:   %bound_method.loc9_24.7: <bound method> = bound_method %.loc9_24.17, %impl.elem0.loc9_24.3
// CHECK:STDOUT:   %specific_fn.loc9_24.5: <specific function> = specific_function %impl.elem0.loc9_24.3, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc9_24.8: <bound method> = bound_method %.loc9_24.17, %specific_fn.loc9_24.5
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc9_24.8(%.loc9_24.17)
// CHECK:STDOUT:   assign %w.var, %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:   %i32.loc9: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %w: ref %i32 = wrapper_binding w, %w.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %w.patt: %pattern_type.d94 = ref_binding_pattern w [concrete = constants.%w.patt]
// CHECK:STDOUT:     %w.var_patt: %pattern_type.d94 = var_pattern %w.patt [concrete = constants.%w.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %MyResult.ref.loc10: %MyResult.type = name_ref MyResult, imports.%Main.MyResult [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:   %i32.loc10_23: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %i32.loc10_28: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %MyResult.loc10: type = class_type @MyResult, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.0b0]
// CHECK:STDOUT:   %.loc10_32: %MyResult.Success.type.f75 = specific_constant imports.%Main.import_ref.005, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Success.aac]
// CHECK:STDOUT:   %Success.ref.loc10: %MyResult.Success.type.f75 = name_ref Success, %.loc10_32 [concrete = constants.%MyResult.Success.aac]
// CHECK:STDOUT:   %w.ref: ref %i32 = name_ref w, %w
// CHECK:STDOUT:   %MyResult.Success.specific_fn.loc10: <specific function> = specific_function %Success.ref.loc10, @MyResult.Success(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Success.specific_fn]
// CHECK:STDOUT:   %.loc6_56.2: ref %MyResult.0b0 = splice_block %return.param {}
// CHECK:STDOUT:   %.loc10_41: %i32 = acquire_value %w.ref
// CHECK:STDOUT:   %MyResult.Success.call.loc10: init %MyResult.0b0 to %.loc6_56.2 = call %MyResult.Success.specific_fn.loc10(%.loc10_41)
// CHECK:STDOUT:   %Destroy.facet.loc9_24.3: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc9_24.18: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc9_24.3 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %Destroy.facet.loc9_24.4: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc9_24.19: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc9_24.4 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc9_24.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%.loc9_24.2)
// CHECK:STDOUT:   %Destroy.facet.loc9_23.3: %Destroy.type = facet_value constants.%MyResult.0b0, (constants.%DestroyImpl.impl_witness.49d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %.loc9_23.6: %Destroy.type = converted constants.%MyResult.0b0, %Destroy.facet.loc9_23.3 [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %Destroy.facet.loc9_23.4: %Destroy.type = facet_value constants.%MyResult.0b0, (constants.%DestroyImpl.impl_witness.49d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %.loc9_23.7: %Destroy.type = converted constants.%MyResult.0b0, %Destroy.facet.loc9_23.4 [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc9_23.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.5(%.loc9_23.2)
// CHECK:STDOUT:   %Destroy.facet.loc9_7.3: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc9_7.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc9_7.3 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc9_7.4: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc9_7.4: %Destroy.type = converted constants.%i32, %Destroy.facet.loc9_7.4 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc9_7.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.6(%w.var)
// CHECK:STDOUT:   return %MyResult.Success.call.loc10 to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc8_27.2:
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %u.patt: %pattern_type.d94 = value_binding_pattern u [concrete = constants.%u.patt]
// CHECK:STDOUT:     %.loc12_20: %pattern_type.6e0 = tuple_pattern (%u.patt) [concrete = constants.%.15b]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_0.loc12: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc12_27.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc12_27.1: <bound method> = bound_method %int_0.loc12, %impl.elem0.loc12_27.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.837]
// CHECK:STDOUT:   %specific_fn.loc12_27.1: <specific function> = specific_function %impl.elem0.loc12_27.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc12_27.2: <bound method> = bound_method %int_0.loc12, %specific_fn.loc12_27.1 [concrete = constants.%bound_method.ff6]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc12: init %u1 = call %bound_method.loc12_27.2(%int_0.loc12) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc12_27.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc12 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc12_27.2: %u1 = converted %int_0.loc12, %.loc12_27.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc12_27.3: ref %u1 = class_element_access %r.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc12_27.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc12_27.3: <bound method> = bound_method %.loc12_27.2, %impl.elem0.loc12_27.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.916]
// CHECK:STDOUT:   %specific_fn.loc12_27.2: <specific function> = specific_function %impl.elem0.loc12_27.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc12_27.4: <bound method> = bound_method %.loc12_27.2, %specific_fn.loc12_27.2 [concrete = constants.%bound_method.cee]
// CHECK:STDOUT:   %.loc12_27.4: %u1 = acquire_value %.loc12_27.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc12: init bool = call %bound_method.loc12_27.4(%.loc12_27.2, %.loc12_27.4)
// CHECK:STDOUT:   %.loc12_27.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc12
// CHECK:STDOUT:   %.loc12_27.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc12, %.loc12_27.5
// CHECK:STDOUT:   if %.loc12_27.6 br !match.case.then.loc12 else br !match.case.else.loc12
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc12:
// CHECK:STDOUT:   %.loc12_27.7: ref %.145e = class_element_access %r.ref, element1
// CHECK:STDOUT:   %.loc12_27.8: ref %tuple.type.294 = class_element_access %.loc12_27.7, element0
// CHECK:STDOUT:   %tuple.elem0.loc12: ref %i32 = tuple_access %.loc12_27.8, element0
// CHECK:STDOUT:   %.loc12_27.9: %i32 = acquire_value %tuple.elem0.loc12
// CHECK:STDOUT:   %i32.loc12_22: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %u: %i32 = wrapper_binding u, %.loc12_27.9
// CHECK:STDOUT:   %MyResult.ref.loc12: %MyResult.type = name_ref MyResult, imports.%Main.MyResult [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:   %i32.loc12_48: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %i32.loc12_53: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %MyResult.loc12: type = class_type @MyResult, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.0b0]
// CHECK:STDOUT:   %.loc12_57: %MyResult.Success.type.f75 = specific_constant imports.%Main.import_ref.005, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Success.aac]
// CHECK:STDOUT:   %Success.ref.loc12: %MyResult.Success.type.f75 = name_ref Success, %.loc12_57 [concrete = constants.%MyResult.Success.aac]
// CHECK:STDOUT:   %u.ref: %i32 = name_ref u, %u
// CHECK:STDOUT:   %MyResult.Success.specific_fn.loc12: <specific function> = specific_function %Success.ref.loc12, @MyResult.Success(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Success.specific_fn]
// CHECK:STDOUT:   %.loc6_56.3: ref %MyResult.0b0 = splice_block %return.param {}
// CHECK:STDOUT:   %MyResult.Success.call.loc12: init %MyResult.0b0 to %.loc6_56.3 = call %MyResult.Success.specific_fn.loc12(%u.ref)
// CHECK:STDOUT:   return %MyResult.Success.call.loc12 to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc12:
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %e.patt: %pattern_type.d94 = value_binding_pattern e [concrete = constants.%e.patt.aa8]
// CHECK:STDOUT:     %.loc13_20: %pattern_type.6e0 = tuple_pattern (%e.patt) [concrete = constants.%.12f]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_1.loc13: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc13_27.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc13_27.1: <bound method> = bound_method %int_1.loc13, %impl.elem0.loc13_27.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143]
// CHECK:STDOUT:   %specific_fn.loc13_27.1: <specific function> = specific_function %impl.elem0.loc13_27.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc13_27.2: <bound method> = bound_method %int_1.loc13, %specific_fn.loc13_27.1 [concrete = constants.%bound_method.47f]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13: init %u1 = call %bound_method.loc13_27.2(%int_1.loc13) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc13_27.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc13_27.2: %u1 = converted %int_1.loc13, %.loc13_27.1 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc13_27.3: ref %u1 = class_element_access %r.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc13_27.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc13_27.3: <bound method> = bound_method %.loc13_27.2, %impl.elem0.loc13_27.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.b10]
// CHECK:STDOUT:   %specific_fn.loc13_27.2: <specific function> = specific_function %impl.elem0.loc13_27.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc13_27.4: <bound method> = bound_method %.loc13_27.2, %specific_fn.loc13_27.2 [concrete = constants.%bound_method.87c]
// CHECK:STDOUT:   %.loc13_27.4: %u1 = acquire_value %.loc13_27.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc13: init bool = call %bound_method.loc13_27.4(%.loc13_27.2, %.loc13_27.4)
// CHECK:STDOUT:   %.loc13_27.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc13
// CHECK:STDOUT:   %.loc13_27.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc13, %.loc13_27.5
// CHECK:STDOUT:   if %.loc13_27.6 br !match.case.then.loc13 else br !match.case.else.loc13
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc13:
// CHECK:STDOUT:   %.loc13_27.7: ref %.145e = class_element_access %r.ref, element1
// CHECK:STDOUT:   %.loc13_27.8: ref %tuple.type.294 = class_element_access %.loc13_27.7, element1
// CHECK:STDOUT:   %tuple.elem0.loc13: ref %i32 = tuple_access %.loc13_27.8, element0
// CHECK:STDOUT:   %.loc13_27.9: %i32 = acquire_value %tuple.elem0.loc13
// CHECK:STDOUT:   %i32.loc13_22: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %e: %i32 = wrapper_binding e, %.loc13_27.9
// CHECK:STDOUT:   %MyResult.ref.loc13: %MyResult.type = name_ref MyResult, imports.%Main.MyResult [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:   %i32.loc13_48: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %i32.loc13_53: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %MyResult.loc13: type = class_type @MyResult, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.0b0]
// CHECK:STDOUT:   %.loc13_57: %MyResult.Failure.type.c63 = specific_constant imports.%Main.import_ref.572, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Failure.875]
// CHECK:STDOUT:   %Failure.ref.loc13: %MyResult.Failure.type.c63 = name_ref Failure, %.loc13_57 [concrete = constants.%MyResult.Failure.875]
// CHECK:STDOUT:   %e.ref: %i32 = name_ref e, %e
// CHECK:STDOUT:   %MyResult.Failure.specific_fn.loc13: <specific function> = specific_function %Failure.ref.loc13, @MyResult.Failure(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Failure.specific_fn.e7d]
// CHECK:STDOUT:   %.loc6_56.4: ref %MyResult.0b0 = splice_block %return.param {}
// CHECK:STDOUT:   %MyResult.Failure.call.loc13: init %MyResult.0b0 to %.loc6_56.4 = call %MyResult.Failure.specific_fn.loc13(%e.ref)
// CHECK:STDOUT:   return %MyResult.Failure.call.loc13 to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc13:
// CHECK:STDOUT:   br !match.done
// CHECK:STDOUT:
// CHECK:STDOUT: !match.done:
// CHECK:STDOUT:   %MyResult.ref.loc15: %MyResult.type = name_ref MyResult, imports.%Main.MyResult [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:   %i32.loc15_19: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %i32.loc15_24: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %MyResult.loc15: type = class_type @MyResult, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.0b0]
// CHECK:STDOUT:   %.loc15_28: %MyResult.Failure.type.c63 = specific_constant imports.%Main.import_ref.572, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Failure.875]
// CHECK:STDOUT:   %Failure.ref.loc15: %MyResult.Failure.type.c63 = name_ref Failure, %.loc15_28 [concrete = constants.%MyResult.Failure.875]
// CHECK:STDOUT:   %int_0.loc15: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %MyResult.Failure.specific_fn.loc15: <specific function> = specific_function %Failure.ref.loc15, @MyResult.Failure(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Failure.specific_fn.e7d]
// CHECK:STDOUT:   %.loc6_56.5: ref %MyResult.0b0 = splice_block %return.param {}
// CHECK:STDOUT:   %impl.elem0.loc15: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc15_37.1: <bound method> = bound_method %int_0.loc15, %impl.elem0.loc15 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.762]
// CHECK:STDOUT:   %specific_fn.loc15: <specific function> = specific_function %impl.elem0.loc15, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc15_37.2: <bound method> = bound_method %int_0.loc15, %specific_fn.loc15 [concrete = constants.%bound_method.036]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc15: init %i32 = call %bound_method.loc15_37.2(%int_0.loc15) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc15_37.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc15 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc15_37.2: %i32 = converted %int_0.loc15, %.loc15_37.1 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %MyResult.Failure.call.loc15: init %MyResult.0b0 to %.loc6_56.5 = call %MyResult.Failure.specific_fn.loc15(%.loc15_37.2)
// CHECK:STDOUT:   return %MyResult.Failure.call.loc15 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_24.1(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_24.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_24.3(%self.param: ref %tuple.type.294) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %tuple.elem0: ref %i32 = tuple_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc9_24.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc9_24.1: %Destroy.type = converted constants.%i32, %Destroy.facet.loc9_24.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc9_24.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc9_24.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc9_24.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%tuple.elem0)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_24.4(%self.param: ref %.fbf) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_24.5(%self.param: ref %struct_type.discriminant.payload.e33) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc9_24.1: ref %.fbf = struct_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc9_24.1: %Destroy.type = facet_value constants.%.fbf, (constants.%DestroyImpl.impl_witness.d40, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.eb0]
// CHECK:STDOUT:   %.loc9_24.2: %Destroy.type = converted constants.%.fbf, %Destroy.facet.loc9_24.1 [concrete = constants.%Destroy.facet.eb0]
// CHECK:STDOUT:   %Destroy.facet.loc9_24.2: %Destroy.type = facet_value constants.%.fbf, (constants.%DestroyImpl.impl_witness.d40, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.eb0]
// CHECK:STDOUT:   %.loc9_24.3: %Destroy.type = converted constants.%.fbf, %Destroy.facet.loc9_24.2 [concrete = constants.%Destroy.facet.eb0]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc9_24.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc9_24.1)
// CHECK:STDOUT:   %.loc9_24.4: ref %u1 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc9_24.3: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc9_24.5: %Destroy.type = converted constants.%u1, %Destroy.facet.loc9_24.3 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %Destroy.facet.loc9_24.4: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc9_24.6: %Destroy.type = converted constants.%u1, %Destroy.facet.loc9_24.4 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc9_24.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc9_24.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_24.6(%self.param: ref %ControlFlow.dfc) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_23.1(%self.param: ref %.145e) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_23.2(%self.param: ref %struct_type.discriminant.payload.6bc) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc9_23.1: ref %.145e = struct_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc9_23.1: %Destroy.type = facet_value constants.%.145e, (constants.%DestroyImpl.impl_witness.39f, constants.%custom_witness.b80ef6.7) [concrete = constants.%Destroy.facet.937]
// CHECK:STDOUT:   %.loc9_23.2: %Destroy.type = converted constants.%.145e, %Destroy.facet.loc9_23.1 [concrete = constants.%Destroy.facet.937]
// CHECK:STDOUT:   %Destroy.facet.loc9_23.2: %Destroy.type = facet_value constants.%.145e, (constants.%DestroyImpl.impl_witness.39f, constants.%custom_witness.b80ef6.7) [concrete = constants.%Destroy.facet.937]
// CHECK:STDOUT:   %.loc9_23.3: %Destroy.type = converted constants.%.145e, %Destroy.facet.loc9_23.2 [concrete = constants.%Destroy.facet.937]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc9_23.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc9_23.1)
// CHECK:STDOUT:   %.loc9_23.4: ref %u1 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc9_23.3: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc9_23.5: %Destroy.type = converted constants.%u1, %Destroy.facet.loc9_23.3 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %Destroy.facet.loc9_23.4: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc9_23.6: %Destroy.type = converted constants.%u1, %Destroy.facet.loc9_23.4 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc9_23.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc9_23.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_23.3(%self.param: ref %MyResult.0b0) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DefaultBody(%n.param: %i32) -> out %return.param: %MyResult.0b0 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %n.ref.loc19: %i32 = name_ref n, %n
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %expr_patt: %pattern_type.dc0 = expr_pattern %int_0.loc20_10 in [concrete] {
// CHECK:STDOUT:       %int_0.loc20_10: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_0.loc20_10: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc20_12: %.318 = impl_witness_access constants.%EqWith.impl_witness.1bb, element0 [concrete = constants.%T.as_type.as.EqWith.impl.Equal.567520.2]
// CHECK:STDOUT:   %bound_method.loc20_12.1: <bound method> = bound_method %int_0.loc20_10, %impl.elem0.loc20_12 [concrete = constants.%T.as_type.as.EqWith.impl.Equal.bound.f246bb.1]
// CHECK:STDOUT:   %specific_fn.loc20_12: <specific function> = specific_function %impl.elem0.loc20_12, @T.as_type.as.EqWith.impl.Equal.3(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%T.as_type.as.EqWith.impl.Equal.specific_fn.c4b49b.1]
// CHECK:STDOUT:   %bound_method.loc20_12.2: <bound method> = bound_method %int_0.loc20_10, %specific_fn.loc20_12 [concrete = constants.%bound_method.6c7529.1]
// CHECK:STDOUT:   %.loc20_12.1: %T.as_type.as.EqWith.impl.Equal.type.386128.1 = specific_constant imports.%Core.Equal.e4a, @T.as_type.as.EqWith.impl.e67(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%T.as_type.as.EqWith.impl.Equal.567520.1]
// CHECK:STDOUT:   %Equal.ref: %T.as_type.as.EqWith.impl.Equal.type.386128.1 = name_ref Equal, %.loc20_12.1 [concrete = constants.%T.as_type.as.EqWith.impl.Equal.567520.1]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_0.loc20_10, %Equal.ref [concrete = constants.%T.as_type.as.EqWith.impl.Equal.bound.f246bb.2]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.specific_fn: <specific function> = specific_function %Equal.ref, @T.as_type.as.EqWith.impl.Equal.4(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%T.as_type.as.EqWith.impl.Equal.specific_fn.c4b49b.2]
// CHECK:STDOUT:   %bound_method.loc20_12.3: <bound method> = bound_method %int_0.loc20_10, %T.as_type.as.EqWith.impl.Equal.specific_fn [concrete = constants.%bound_method.6c7529.2]
// CHECK:STDOUT:   %impl.elem0.loc20_10: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc20_10.1: <bound method> = bound_method %int_0.loc20_10, %impl.elem0.loc20_10 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.762]
// CHECK:STDOUT:   %specific_fn.loc20_10: <specific function> = specific_function %impl.elem0.loc20_10, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc20_10.2: <bound method> = bound_method %int_0.loc20_10, %specific_fn.loc20_10 [concrete = constants.%bound_method.036]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc20_10: init %i32 = call %bound_method.loc20_10.2(%int_0.loc20_10) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc20_10.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc20_10 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc20_10.2: %i32 = converted %int_0.loc20_10, %.loc20_10.1 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc20_12.3(%.loc20_10.2, %n.ref.loc19)
// CHECK:STDOUT:   %.loc20_12.2: bool = value_of_initializer %T.as_type.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc20_12.3: bool = converted %T.as_type.as.EqWith.impl.Equal.call, %.loc20_12.2
// CHECK:STDOUT:   if %.loc20_12.3 br !match.case.then else br !match.case.else
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then:
// CHECK:STDOUT:   %MyResult.ref.loc20: %MyResult.type = name_ref MyResult, imports.%Main.MyResult [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:   %i32.loc20_33: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %i32.loc20_38: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %MyResult.loc20: type = class_type @MyResult, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.0b0]
// CHECK:STDOUT:   %.loc20_42: %MyResult.Success.type.f75 = specific_constant imports.%Main.import_ref.005, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Success.aac]
// CHECK:STDOUT:   %Success.ref.loc20: %MyResult.Success.type.f75 = name_ref Success, %.loc20_42 [concrete = constants.%MyResult.Success.aac]
// CHECK:STDOUT:   %int_0.loc20_51: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %MyResult.Success.specific_fn.loc20: <specific function> = specific_function %Success.ref.loc20, @MyResult.Success(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Success.specific_fn]
// CHECK:STDOUT:   %.loc18_44.1: ref %MyResult.0b0 = splice_block %return.param {}
// CHECK:STDOUT:   %impl.elem0.loc20_51: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc20_51.1: <bound method> = bound_method %int_0.loc20_51, %impl.elem0.loc20_51 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.762]
// CHECK:STDOUT:   %specific_fn.loc20_51: <specific function> = specific_function %impl.elem0.loc20_51, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc20_51.2: <bound method> = bound_method %int_0.loc20_51, %specific_fn.loc20_51 [concrete = constants.%bound_method.036]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc20_51: init %i32 = call %bound_method.loc20_51.2(%int_0.loc20_51) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc20_51.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc20_51 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc20_51.2: %i32 = converted %int_0.loc20_51, %.loc20_51.1 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %MyResult.Success.call.loc20: init %MyResult.0b0 to %.loc18_44.1 = call %MyResult.Success.specific_fn.loc20(%.loc20_51.2)
// CHECK:STDOUT:   return %MyResult.Success.call.loc20 to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else:
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:   if %true br !match.default.then.loc21_24.1 else br !match.default.else
// CHECK:STDOUT:
// CHECK:STDOUT: !match.default.then.loc21_24.1:
// CHECK:STDOUT:   %.loc21_19.1: bool = splice_block %.loc21_19.4 {
// CHECK:STDOUT:     %n.ref.loc21: %i32 = name_ref n, %n
// CHECK:STDOUT:     %int_0.loc21: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:     %impl.elem2.loc21: %.006 = impl_witness_access constants.%OrderedWith.impl_witness.7d3, element2 [concrete = constants.%Int.as.OrderedWith.impl.Greater.38afb1.2]
// CHECK:STDOUT:     %bound_method.loc21_19.1: <bound method> = bound_method %n.ref.loc21, %impl.elem2.loc21
// CHECK:STDOUT:     %specific_fn.loc21_19: <specific function> = specific_function %impl.elem2.loc21, @Int.as.OrderedWith.impl.Greater.2(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%Int.as.OrderedWith.impl.Greater.specific_fn.7d45e7.1]
// CHECK:STDOUT:     %bound_method.loc21_19.2: <bound method> = bound_method %n.ref.loc21, %specific_fn.loc21_19
// CHECK:STDOUT:     %.loc21_19.2: %Int.as.OrderedWith.impl.Greater.type.024fc9.1 = specific_constant imports.%Core.Greater.72a, @Int.as.OrderedWith.impl.7f4(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%Int.as.OrderedWith.impl.Greater.38afb1.1]
// CHECK:STDOUT:     %Greater.ref: %Int.as.OrderedWith.impl.Greater.type.024fc9.1 = name_ref Greater, %.loc21_19.2 [concrete = constants.%Int.as.OrderedWith.impl.Greater.38afb1.1]
// CHECK:STDOUT:     %Int.as.OrderedWith.impl.Greater.bound: <bound method> = bound_method %n.ref.loc21, %Greater.ref
// CHECK:STDOUT:     %Int.as.OrderedWith.impl.Greater.specific_fn: <specific function> = specific_function %Greater.ref, @Int.as.OrderedWith.impl.Greater.3(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%Int.as.OrderedWith.impl.Greater.specific_fn.7d45e7.2]
// CHECK:STDOUT:     %bound_method.loc21_19.3: <bound method> = bound_method %n.ref.loc21, %Int.as.OrderedWith.impl.Greater.specific_fn
// CHECK:STDOUT:     %impl.elem0.loc21: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:     %bound_method.loc21_21.1: <bound method> = bound_method %int_0.loc21, %impl.elem0.loc21 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.762]
// CHECK:STDOUT:     %specific_fn.loc21_21: <specific function> = specific_function %impl.elem0.loc21, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:     %bound_method.loc21_21.2: <bound method> = bound_method %int_0.loc21, %specific_fn.loc21_21 [concrete = constants.%bound_method.036]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc21: init %i32 = call %bound_method.loc21_21.2(%int_0.loc21) [concrete = constants.%int_0.753]
// CHECK:STDOUT:     %.loc21_21.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc21 [concrete = constants.%int_0.753]
// CHECK:STDOUT:     %.loc21_21.2: %i32 = converted %int_0.loc21, %.loc21_21.1 [concrete = constants.%int_0.753]
// CHECK:STDOUT:     %Int.as.OrderedWith.impl.Greater.call: init bool = call %bound_method.loc21_19.3(%n.ref.loc21, %.loc21_21.2)
// CHECK:STDOUT:     %.loc21_19.3: bool = value_of_initializer %Int.as.OrderedWith.impl.Greater.call
// CHECK:STDOUT:     %.loc21_19.4: bool = converted %Int.as.OrderedWith.impl.Greater.call, %.loc21_19.3
// CHECK:STDOUT:   }
// CHECK:STDOUT:   if %.loc21_19.1 br !match.default.then.loc21_24.2 else br !match.default.else
// CHECK:STDOUT:
// CHECK:STDOUT: !match.default.then.loc21_24.2:
// CHECK:STDOUT:   %w.var: ref %i32 = var_storage %w.var_patt
// CHECK:STDOUT:   %H.ref: %H.type = name_ref H, imports.%Main.H [concrete = constants.%H]
// CHECK:STDOUT:   %n.ref.loc22: %i32 = name_ref n, %n
// CHECK:STDOUT:   %.loc22_23.1: ref %MyResult.0b0 = temporary_storage
// CHECK:STDOUT:   %H.call: init %MyResult.0b0 to %.loc22_23.1 = call %H.ref(%n.ref.loc22)
// CHECK:STDOUT:   %.loc22_23.2: ref %MyResult.0b0 = temporary %.loc22_23.1, %H.call
// CHECK:STDOUT:   %impl.elem2.loc22: %.260 = impl_witness_access constants.%Try.impl_witness.573, element2 [concrete = constants.%MyResult.as.Try.impl.Branch.893]
// CHECK:STDOUT:   %bound_method.loc22_24.1: <bound method> = bound_method %.loc22_23.2, %impl.elem2.loc22
// CHECK:STDOUT:   %specific_fn.loc22_24.1: <specific function> = specific_function %impl.elem2.loc22, @MyResult.as.Try.impl.Branch(constants.%i32, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.Branch.specific_fn]
// CHECK:STDOUT:   %bound_method.loc22_24.2: <bound method> = bound_method %.loc22_23.2, %specific_fn.loc22_24.1
// CHECK:STDOUT:   %.loc22_24.1: ref %ControlFlow.dfc = temporary_storage
// CHECK:STDOUT:   %.loc22_23.3: %MyResult.0b0 = acquire_value %.loc22_23.2
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.call: init %ControlFlow.dfc to %.loc22_24.1 = call %bound_method.loc22_24.2(%.loc22_23.3)
// CHECK:STDOUT:   %.loc22_24.2: ref %ControlFlow.dfc = temporary %.loc22_24.1, %MyResult.as.Try.impl.Branch.call
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc22_24.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc22_24.3: <bound method> = bound_method %int_1, %impl.elem0.loc22_24.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143]
// CHECK:STDOUT:   %specific_fn.loc22_24.2: <specific function> = specific_function %impl.elem0.loc22_24.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc22_24.4: <bound method> = bound_method %int_1, %specific_fn.loc22_24.2 [concrete = constants.%bound_method.47f]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc22: init %u1 = call %bound_method.loc22_24.4(%int_1) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc22_24.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc22 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc22_24.4: %u1 = converted %int_1, %.loc22_24.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc22_24.5: ref %u1 = class_element_access %.loc22_24.2, element0
// CHECK:STDOUT:   %impl.elem0.loc22_24.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc22_24.5: <bound method> = bound_method %.loc22_24.4, %impl.elem0.loc22_24.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.b10]
// CHECK:STDOUT:   %specific_fn.loc22_24.3: <specific function> = specific_function %impl.elem0.loc22_24.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc22_24.6: <bound method> = bound_method %.loc22_24.4, %specific_fn.loc22_24.3 [concrete = constants.%bound_method.87c]
// CHECK:STDOUT:   %.loc22_24.6: %u1 = acquire_value %.loc22_24.5
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc22_24.6(%.loc22_24.4, %.loc22_24.6)
// CHECK:STDOUT:   %.loc22_24.7: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc22_24.8: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc22_24.7
// CHECK:STDOUT:   if %.loc22_24.8 br !.loc22_24.1 else br !.loc22_24.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc22_24.1:
// CHECK:STDOUT:   %.loc22_24.9: ref %.fbf = class_element_access %.loc22_24.2, element1
// CHECK:STDOUT:   %.loc22_24.10: ref %tuple.type.294 = class_element_access %.loc22_24.9, element1
// CHECK:STDOUT:   %tuple.elem0.loc22_24.1: ref %i32 = tuple_access %.loc22_24.10, element0
// CHECK:STDOUT:   %.loc22_24.11: %i32 = acquire_value %tuple.elem0.loc22_24.1
// CHECK:STDOUT:   %Try.facet: %Try.type = facet_value constants.%MyResult.0b0, (constants.%Try.impl_witness.573) [concrete = constants.%Try.facet]
// CHECK:STDOUT:   %.loc22_24.12: %Try.type = converted constants.%MyResult.0b0, %Try.facet [concrete = constants.%Try.facet]
// CHECK:STDOUT:   %impl.elem3: %.43a = impl_witness_access constants.%Try.impl_witness.573, element3 [concrete = constants.%MyResult.as.Try.impl.FromBreak.83e]
// CHECK:STDOUT:   %specific_fn.loc22_24.4: <specific function> = specific_function %impl.elem3, @MyResult.as.Try.impl.FromBreak(constants.%i32, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   %.loc18_44.2: ref %MyResult.0b0 = splice_block %return.param {}
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.call: init %MyResult.0b0 to %.loc18_44.2 = call %specific_fn.loc22_24.4(%.loc22_24.11)
// CHECK:STDOUT:   %Destroy.facet.loc22_24.1: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc22_24.13: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc22_24.1 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %Destroy.facet.loc22_24.2: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc22_24.14: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc22_24.2 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc22_24.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc22_24.2)
// CHECK:STDOUT:   %Destroy.facet.loc22_23.1: %Destroy.type = facet_value constants.%MyResult.0b0, (constants.%DestroyImpl.impl_witness.49d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %.loc22_23.4: %Destroy.type = converted constants.%MyResult.0b0, %Destroy.facet.loc22_23.1 [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %Destroy.facet.loc22_23.2: %Destroy.type = facet_value constants.%MyResult.0b0, (constants.%DestroyImpl.impl_witness.49d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %.loc22_23.5: %Destroy.type = converted constants.%MyResult.0b0, %Destroy.facet.loc22_23.2 [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc22_23.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc22_23.2)
// CHECK:STDOUT:   %Destroy.facet.loc22_7.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc22_7.1: %Destroy.type = converted constants.%i32, %Destroy.facet.loc22_7.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc22_7.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc22_7.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc22_7.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc22_7.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%w.var)
// CHECK:STDOUT:   return %MyResult.as.Try.impl.FromBreak.call to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc22_24.2:
// CHECK:STDOUT:   %.loc22_24.15: ref %.fbf = class_element_access %.loc22_24.2, element1
// CHECK:STDOUT:   %.loc22_24.16: ref %tuple.type.294 = class_element_access %.loc22_24.15, element0
// CHECK:STDOUT:   %tuple.elem0.loc22_24.2: ref %i32 = tuple_access %.loc22_24.16, element0
// CHECK:STDOUT:   %.loc22_24.17: %i32 = acquire_value %tuple.elem0.loc22_24.2
// CHECK:STDOUT:   %impl.elem0.loc22_24.3: %.2b9 = impl_witness_access constants.%Copy.impl_witness.8af, element0 [concrete = constants.%Int.as.Copy.impl.Op.cae]
// CHECK:STDOUT:   %bound_method.loc22_24.7: <bound method> = bound_method %.loc22_24.17, %impl.elem0.loc22_24.3
// CHECK:STDOUT:   %specific_fn.loc22_24.5: <specific function> = specific_function %impl.elem0.loc22_24.3, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc22_24.8: <bound method> = bound_method %.loc22_24.17, %specific_fn.loc22_24.5
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc22_24.8(%.loc22_24.17)
// CHECK:STDOUT:   assign %w.var, %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:   %i32.loc22: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %w: ref %i32 = wrapper_binding w, %w.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %w.patt: %pattern_type.d94 = ref_binding_pattern w [concrete = constants.%w.patt]
// CHECK:STDOUT:     %w.var_patt: %pattern_type.d94 = var_pattern %w.patt [concrete = constants.%w.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %MyResult.ref.loc23: %MyResult.type = name_ref MyResult, imports.%Main.MyResult [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:   %i32.loc23_23: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %i32.loc23_28: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %MyResult.loc23: type = class_type @MyResult, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.0b0]
// CHECK:STDOUT:   %.loc23_32: %MyResult.Success.type.f75 = specific_constant imports.%Main.import_ref.005, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Success.aac]
// CHECK:STDOUT:   %Success.ref.loc23: %MyResult.Success.type.f75 = name_ref Success, %.loc23_32 [concrete = constants.%MyResult.Success.aac]
// CHECK:STDOUT:   %w.ref: ref %i32 = name_ref w, %w
// CHECK:STDOUT:   %MyResult.Success.specific_fn.loc23: <specific function> = specific_function %Success.ref.loc23, @MyResult.Success(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Success.specific_fn]
// CHECK:STDOUT:   %.loc18_44.3: ref %MyResult.0b0 = splice_block %return.param {}
// CHECK:STDOUT:   %.loc23_41: %i32 = acquire_value %w.ref
// CHECK:STDOUT:   %MyResult.Success.call.loc23: init %MyResult.0b0 to %.loc18_44.3 = call %MyResult.Success.specific_fn.loc23(%.loc23_41)
// CHECK:STDOUT:   %Destroy.facet.loc22_24.3: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc22_24.18: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc22_24.3 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %Destroy.facet.loc22_24.4: %Destroy.type = facet_value constants.%ControlFlow.dfc, (constants.%DestroyImpl.impl_witness.f67, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   %.loc22_24.19: %Destroy.type = converted constants.%ControlFlow.dfc, %Destroy.facet.loc22_24.4 [concrete = constants.%Destroy.facet.7c5]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc22_24.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%.loc22_24.2)
// CHECK:STDOUT:   %Destroy.facet.loc22_23.3: %Destroy.type = facet_value constants.%MyResult.0b0, (constants.%DestroyImpl.impl_witness.49d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %.loc22_23.6: %Destroy.type = converted constants.%MyResult.0b0, %Destroy.facet.loc22_23.3 [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %Destroy.facet.loc22_23.4: %Destroy.type = facet_value constants.%MyResult.0b0, (constants.%DestroyImpl.impl_witness.49d, constants.%custom_witness.b80ef6.9) [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   %.loc22_23.7: %Destroy.type = converted constants.%MyResult.0b0, %Destroy.facet.loc22_23.4 [concrete = constants.%Destroy.facet.069]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc22_23.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.5(%.loc22_23.2)
// CHECK:STDOUT:   %Destroy.facet.loc22_7.3: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc22_7.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc22_7.3 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc22_7.4: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc22_7.4: %Destroy.type = converted constants.%i32, %Destroy.facet.loc22_7.4 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc22_7.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.6(%w.var)
// CHECK:STDOUT:   return %MyResult.Success.call.loc23 to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !match.default.else:
// CHECK:STDOUT:   %MyResult.ref.loc25: %MyResult.type = name_ref MyResult, imports.%Main.MyResult [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:   %i32.loc25_34: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %i32.loc25_39: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %MyResult.loc25: type = class_type @MyResult, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.0b0]
// CHECK:STDOUT:   %.loc25: %MyResult.Failure.type.c63 = specific_constant imports.%Main.import_ref.572, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Failure.875]
// CHECK:STDOUT:   %Failure.ref: %MyResult.Failure.type.c63 = name_ref Failure, %.loc25 [concrete = constants.%MyResult.Failure.875]
// CHECK:STDOUT:   %n.ref.loc25: %i32 = name_ref n, %n
// CHECK:STDOUT:   %MyResult.Failure.specific_fn: <specific function> = specific_function %Failure.ref, @MyResult.Failure(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Failure.specific_fn.e7d]
// CHECK:STDOUT:   %.loc18_44.4: ref %MyResult.0b0 = splice_block %return.param {}
// CHECK:STDOUT:   %MyResult.Failure.call: init %MyResult.0b0 to %.loc18_44.4 = call %MyResult.Failure.specific_fn(%n.ref.loc25)
// CHECK:STDOUT:   return %MyResult.Failure.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
