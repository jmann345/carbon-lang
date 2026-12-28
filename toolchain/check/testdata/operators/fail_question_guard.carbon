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
// CHECK:STDOUT:   %MyResult.generic: %MyResult.type = struct_value () [concrete]
// CHECK:STDOUT:   %E: type = symbolic_binding E, 1 [symbolic]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %pattern_type.dc0: type = pattern_type Core.IntLiteral [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %u1.builtin: type = int_type unsigned, %int_1.5b8 [concrete]
// CHECK:STDOUT:   %MyResult.Failure.type.d64: type = fn_type @MyResult.Failure, @MyResult(%T.d9f, %E) [symbolic]
// CHECK:STDOUT:   %MyResult.Failure.279: %MyResult.Failure.type.d64 = struct_value () [symbolic]
// CHECK:STDOUT:   %MyResult.Success.type.750: type = fn_type @MyResult.Success, @MyResult(%T.d9f, %E) [symbolic]
// CHECK:STDOUT:   %MyResult.Success.38d: %MyResult.Success.type.750 = struct_value () [symbolic]
// CHECK:STDOUT:   %int_0.97a: %u1 = int_value 0 [concrete]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.f670f2.1: type = class_type @Int, @Int(%N) [symbolic]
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
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %.145: type = custom_layout_type {size=4, align=4, .Success@0: %tuple.type.294, .Failure@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.6bc: type = struct_type {.discriminant: %u1, .payload: %.145} [concrete]
// CHECK:STDOUT:   %MyResult.Success.type.a4f: type = fn_type @MyResult.Success, @MyResult(%i32, %i32) [concrete]
// CHECK:STDOUT:   %MyResult.Success.8c5: %MyResult.Success.type.a4f = struct_value () [concrete]
// CHECK:STDOUT:   %MyResult.Failure.type.f59: type = fn_type @MyResult.Failure, @MyResult(%i32, %i32) [concrete]
// CHECK:STDOUT:   %MyResult.Failure.696: %MyResult.Failure.type.f59 = struct_value () [concrete]
// CHECK:STDOUT:   %v.patt.20f: %pattern_type.d94 = value_binding_pattern v [concrete]
// CHECK:STDOUT:   %pattern_type.6e0: type = pattern_type %tuple.type.294 [concrete]
// CHECK:STDOUT:   %.d4d: %pattern_type.6e0 = tuple_pattern (%v.patt.20f) [concrete]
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
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.fd1: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.310 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.c9f: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.310, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.c5d: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.specific_fn.c9f [concrete]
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
// CHECK:STDOUT:   %w.patt: %pattern_type.d94 = ref_binding_pattern w [concrete]
// CHECK:STDOUT:   %w.var_patt: %pattern_type.d94 = var_pattern %w.patt [concrete]
// CHECK:STDOUT:   %H.type: type = fn_type @H [concrete]
// CHECK:STDOUT:   %H: %H.type = struct_value () [concrete]
// CHECK:STDOUT:   %n.param_patt: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %n.patt: %pattern_type.d94 = wrapper_binding_pattern n, %n.param_patt [concrete]
// CHECK:STDOUT:   %Try.type: type = facet_type <@Try> [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.type.ead: type = fn_type @MyResult.as.Try.impl.FromBreak, @MyResult.as.Try.impl(%T.d9f, %E) [symbolic]
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.f6e: %MyResult.as.Try.impl.FromBreak.type.ead = struct_value () [symbolic]
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.type.c02: type = fn_type @MyResult.as.Try.impl.Branch, @MyResult.as.Try.impl(%T.d9f, %E) [symbolic]
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.9f7: %MyResult.as.Try.impl.Branch.type.c02 = struct_value () [symbolic]
// CHECK:STDOUT:   %Try.impl_witness.80a: <witness> = impl_witness imports.%Try.impl_witness_table, @MyResult.as.Try.impl(%i32, %i32) [concrete]
// CHECK:STDOUT:   %Try.facet: %Try.type = facet_value %MyResult.0b0, (%Try.impl_witness.80a) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.159: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type.b7e: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Try.facet) [concrete]
// CHECK:STDOUT:   %.573: type = fn_type_with_self_type %Try.WithSelf.Branch.type.159, %Try.facet [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.type.b93: type = fn_type @MyResult.as.Try.impl.Branch, @MyResult.as.Try.impl(%i32, %i32) [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.09a: %MyResult.as.Try.impl.Branch.type.b93 = struct_value () [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.type.262: type = fn_type @MyResult.as.Try.impl.FromBreak, @MyResult.as.Try.impl(%i32, %i32) [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.9be: %MyResult.as.Try.impl.FromBreak.type.262 = struct_value () [concrete]
// CHECK:STDOUT:   %ControlFlow.dfc: type = class_type @ControlFlow, @ControlFlow(%i32, %i32) [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.specific_fn: <specific function> = specific_function %MyResult.as.Try.impl.Branch.09a, @MyResult.as.Try.impl.Branch(%i32, %i32) [concrete]
// CHECK:STDOUT:   %.fbf: type = custom_layout_type {size=4, align=4, .Continue@0: %tuple.type.294, .Break@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.e33: type = struct_type {.discriminant: %u1, .payload: %.fbf} [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5 [concrete]
// CHECK:STDOUT:   %bound_method.86b: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.aad: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.310 [concrete]
// CHECK:STDOUT:   %bound_method.6e8: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.c9f [concrete]
// CHECK:STDOUT:   %.864: type = fn_type_with_self_type %Try.WithSelf.FromBreak.type.b7e, %Try.facet [concrete]
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.specific_fn: <specific function> = specific_function %MyResult.as.Try.impl.FromBreak.9be, @MyResult.as.Try.impl.FromBreak(%i32, %i32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.b73: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.40d: %Int.as.Copy.impl.Op.type.b73 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.2b9: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.35a: %Copy.type = facet_value %i32, (%Copy.impl_witness.2b9) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.0a9: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.35a) [concrete]
// CHECK:STDOUT:   %.14c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.0a9, %Copy.facet.35a [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.54f: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.429: %Int.as.Copy.impl.Op.type.54f = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.429, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %MyResult.Success.specific_fn: <specific function> = specific_function %MyResult.Success.8c5, @MyResult.Success(%i32, %i32) [concrete]
// CHECK:STDOUT:   %u.patt: %pattern_type.d94 = value_binding_pattern u [concrete]
// CHECK:STDOUT:   %.15b: %pattern_type.6e0 = tuple_pattern (%u.patt) [concrete]
// CHECK:STDOUT:   %e.patt.aa8: %pattern_type.d94 = value_binding_pattern e [concrete]
// CHECK:STDOUT:   %.12f: %pattern_type.6e0 = tuple_pattern (%e.patt.aa8) [concrete]
// CHECK:STDOUT:   %MyResult.Failure.specific_fn.2a6: <specific function> = specific_function %MyResult.Failure.696, @MyResult.Failure(%i32, %i32) [concrete]
// CHECK:STDOUT:   %DefaultBody.type: type = fn_type @DefaultBody [concrete]
// CHECK:STDOUT:   %DefaultBody: %DefaultBody.type = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.4ba: type = facet_type <@EqWith, @EqWith(%i32)> [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.type.113c2b.1: type = fn_type @T.as_type.as.EqWith.impl.Equal.3, @T.as_type.as.EqWith.impl.a58(%N, %T.51d) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.618b63.1: %T.as_type.as.EqWith.impl.Equal.type.113c2b.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.type.113c2b.2: type = fn_type @T.as_type.as.EqWith.impl.Equal.4, @T.as_type.as.EqWith.impl.a58(%N, %T.51d) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.618b63.2: %T.as_type.as.EqWith.impl.Equal.type.113c2b.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.f0b: <witness> = impl_witness imports.%EqWith.impl_witness_table.470, @T.as_type.as.EqWith.impl.a58(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %EqWith.facet.60d: %EqWith.type.4ba = facet_value Core.IntLiteral, (%EqWith.impl_witness.f0b) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.39d: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%i32, %EqWith.facet.60d) [concrete]
// CHECK:STDOUT:   %.2bd: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.39d, %EqWith.facet.60d [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.type.6e3f2a.1: type = fn_type @T.as_type.as.EqWith.impl.Equal.4, @T.as_type.as.EqWith.impl.a58(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.3e1d9b.1: %T.as_type.as.EqWith.impl.Equal.type.6e3f2a.1 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.type.6e3f2a.2: type = fn_type @T.as_type.as.EqWith.impl.Equal.3, @T.as_type.as.EqWith.impl.a58(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.3e1d9b.2: %T.as_type.as.EqWith.impl.Equal.type.6e3f2a.2 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.bound.01eb1c.1: <bound method> = bound_method %int_0.5c6, %T.as_type.as.EqWith.impl.Equal.3e1d9b.2 [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.specific_fn.a5bac3.1: <specific function> = specific_function %T.as_type.as.EqWith.impl.Equal.3e1d9b.2, @T.as_type.as.EqWith.impl.Equal.3(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %bound_method.0413ab.1: <bound method> = bound_method %int_0.5c6, %T.as_type.as.EqWith.impl.Equal.specific_fn.a5bac3.1 [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.bound.01eb1c.2: <bound method> = bound_method %int_0.5c6, %T.as_type.as.EqWith.impl.Equal.3e1d9b.1 [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.specific_fn.a5bac3.2: <specific function> = specific_function %T.as_type.as.EqWith.impl.Equal.3e1d9b.1, @T.as_type.as.EqWith.impl.Equal.4(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %bound_method.0413ab.2: <bound method> = bound_method %int_0.5c6, %T.as_type.as.EqWith.impl.Equal.specific_fn.a5bac3.2 [concrete]
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.MyResult: %MyResult.type = import_ref Main//lib, MyResult, loaded [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:   %Main.H: %H.type = import_ref Main//lib, H, loaded [concrete = constants.%H]
// CHECK:STDOUT:   %Main.import_ref.4b2: @MyResult.%MyResult.Success.type (%MyResult.Success.type.750) = import_ref Main//lib, loc3_35, loaded [symbolic = @MyResult.%MyResult.Success (constants.%MyResult.Success.38d)]
// CHECK:STDOUT:   %Main.import_ref.fdd: @MyResult.%MyResult.Failure.type (%MyResult.Failure.type.d64) = import_ref Main//lib, loc3_35, loaded [symbolic = @MyResult.%MyResult.Failure (constants.%MyResult.Failure.279)]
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
// CHECK:STDOUT:   %Main.import_ref.ddb = import_ref Main//lib, loc12_5, unloaded
// CHECK:STDOUT:   %Main.import_ref.a43 = import_ref Main//lib, loc12_5, unloaded
// CHECK:STDOUT:   %Main.import_ref.8f8: @MyResult.as.Try.impl.%MyResult.as.Try.impl.Branch.type (%MyResult.as.Try.impl.Branch.type.c02) = import_ref Main//lib, loc13_45, loaded [symbolic = @MyResult.as.Try.impl.%MyResult.as.Try.impl.Branch (constants.%MyResult.as.Try.impl.Branch.9f7)]
// CHECK:STDOUT:   %Main.import_ref.a32: @MyResult.as.Try.impl.%MyResult.as.Try.impl.FromBreak.type (%MyResult.as.Try.impl.FromBreak.type.ead) = import_ref Main//lib, loc20_30, loaded [symbolic = @MyResult.as.Try.impl.%MyResult.as.Try.impl.FromBreak (constants.%MyResult.as.Try.impl.FromBreak.f6e)]
// CHECK:STDOUT:   %Try.impl_witness_table = impl_witness_table (%Main.import_ref.ddb, %Main.import_ref.a43, %Main.import_ref.8f8, %Main.import_ref.a32), @MyResult.as.Try.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.ffdb: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffdb), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.bfd: @T.as_type.as.EqWith.impl.a58.%T.as_type.as.EqWith.impl.Equal.type.2 (%T.as_type.as.EqWith.impl.Equal.type.113c2b.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.EqWith.impl.a58.%T.as_type.as.EqWith.impl.Equal.2 (constants.%T.as_type.as.EqWith.impl.Equal.618b63.1)]
// CHECK:STDOUT:   %Core.import_ref.9be = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.470 = impl_witness_table (%Core.import_ref.bfd, %Core.import_ref.9be), @T.as_type.as.EqWith.impl.a58 [concrete]
// CHECK:STDOUT:   %Core.Equal.2c0: @T.as_type.as.EqWith.impl.a58.%T.as_type.as.EqWith.impl.Equal.type.1 (%T.as_type.as.EqWith.impl.Equal.type.113c2b.2) = import_ref Core//prelude/types/int, Equal, loaded [symbolic = @T.as_type.as.EqWith.impl.a58.%T.as_type.as.EqWith.impl.Equal.1 (constants.%T.as_type.as.EqWith.impl.Equal.618b63.2)]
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
// CHECK:STDOUT:   %impl.elem0.loc8_27.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc8_27.1: <bound method> = bound_method %int_0.loc8_27, %impl.elem0.loc8_27.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.43a]
// CHECK:STDOUT:   %specific_fn.loc8_27.1: <specific function> = specific_function %impl.elem0.loc8_27.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc8_27.2: <bound method> = bound_method %int_0.loc8_27, %specific_fn.loc8_27.1 [concrete = constants.%bound_method.ba0]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc8_27: init %u1 = call %bound_method.loc8_27.2(%int_0.loc8_27) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc8_27.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc8_27 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc8_27.2: %u1 = converted %int_0.loc8_27, %.loc8_27.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc8_27.3: ref %u1 = class_element_access %r.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc8_27.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc8_27.3: <bound method> = bound_method %.loc8_27.2, %impl.elem0.loc8_27.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.fd1]
// CHECK:STDOUT:   %specific_fn.loc8_27.2: <specific function> = specific_function %impl.elem0.loc8_27.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc8_27.4: <bound method> = bound_method %.loc8_27.2, %specific_fn.loc8_27.2 [concrete = constants.%bound_method.c5d]
// CHECK:STDOUT:   %.loc8_27.4: %u1 = acquire_value %.loc8_27.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc8: init bool = call %bound_method.loc8_27.4(%.loc8_27.2, %.loc8_27.4)
// CHECK:STDOUT:   %.loc8_27.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc8
// CHECK:STDOUT:   %.loc8_27.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc8, %.loc8_27.5
// CHECK:STDOUT:   if %.loc8_27.6 br !.loc8_27.1 else br !.loc8_27.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc8_27.1:
// CHECK:STDOUT:   %.loc8_27.7: ref %.145 = class_element_access %r.ref, element1
// CHECK:STDOUT:   %.loc8_27.8: ref %tuple.type.294 = class_element_access %.loc8_27.7, element0
// CHECK:STDOUT:   %tuple.elem0.loc8: ref %i32 = tuple_access %.loc8_27.8, element0
// CHECK:STDOUT:   %.loc8_27.9: %i32 = acquire_value %tuple.elem0.loc8
// CHECK:STDOUT:   %i32.loc8: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %v: %i32 = wrapper_binding v, %.loc8_27.9
// CHECK:STDOUT:   %v.ref.loc8: %i32 = name_ref v, %v
// CHECK:STDOUT:   %int_0.loc8_35: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem2.loc8: %.67e = impl_witness_access constants.%OrderedWith.impl_witness.42d, element2 [concrete = constants.%Int.as.OrderedWith.impl.Greater.6a3833.2]
// CHECK:STDOUT:   %bound_method.loc8_33.1: <bound method> = bound_method %v.ref.loc8, %impl.elem2.loc8
// CHECK:STDOUT:   %specific_fn.loc8_33: <specific function> = specific_function %impl.elem2.loc8, @Int.as.OrderedWith.impl.Greater.2(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.OrderedWith.impl.Greater.specific_fn.2462f0.1]
// CHECK:STDOUT:   %bound_method.loc8_33.2: <bound method> = bound_method %v.ref.loc8, %specific_fn.loc8_33
// CHECK:STDOUT:   %.loc8_33.1: %Int.as.OrderedWith.impl.Greater.type.812bb6.1 = specific_constant imports.%Core.Greater.598, @Int.as.OrderedWith.impl.e36(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.OrderedWith.impl.Greater.6a3833.1]
// CHECK:STDOUT:   %Greater.ref: %Int.as.OrderedWith.impl.Greater.type.812bb6.1 = name_ref Greater, %.loc8_33.1 [concrete = constants.%Int.as.OrderedWith.impl.Greater.6a3833.1]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.bound: <bound method> = bound_method %v.ref.loc8, %Greater.ref
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.specific_fn: <specific function> = specific_function %Greater.ref, @Int.as.OrderedWith.impl.Greater.3(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.OrderedWith.impl.Greater.specific_fn.2462f0.2]
// CHECK:STDOUT:   %bound_method.loc8_33.3: <bound method> = bound_method %v.ref.loc8, %Int.as.OrderedWith.impl.Greater.specific_fn
// CHECK:STDOUT:   %impl.elem0.loc8_35: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc8_35.1: <bound method> = bound_method %int_0.loc8_35, %impl.elem0.loc8_35 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f]
// CHECK:STDOUT:   %specific_fn.loc8_35: <specific function> = specific_function %impl.elem0.loc8_35, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc8_35.2: <bound method> = bound_method %int_0.loc8_35, %specific_fn.loc8_35 [concrete = constants.%bound_method.98b]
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
// CHECK:STDOUT:   %impl.elem2.loc9: %.573 = impl_witness_access constants.%Try.impl_witness.80a, element2 [concrete = constants.%MyResult.as.Try.impl.Branch.09a]
// CHECK:STDOUT:   %bound_method.loc9_24.1: <bound method> = bound_method %.loc9_23.2, %impl.elem2.loc9
// CHECK:STDOUT:   %specific_fn.loc9_24.1: <specific function> = specific_function %impl.elem2.loc9, @MyResult.as.Try.impl.Branch(constants.%i32, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.Branch.specific_fn]
// CHECK:STDOUT:   %bound_method.loc9_24.2: <bound method> = bound_method %.loc9_23.2, %specific_fn.loc9_24.1
// CHECK:STDOUT:   %.loc9_24.1: ref %ControlFlow.dfc = temporary_storage
// CHECK:STDOUT:   %.loc9_23.3: %MyResult.0b0 = acquire_value %.loc9_23.2
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.call: init %ControlFlow.dfc to %.loc9_24.1 = call %bound_method.loc9_24.2(%.loc9_23.3)
// CHECK:STDOUT:   %.loc9_24.2: ref %ControlFlow.dfc = temporary %.loc9_24.1, %MyResult.as.Try.impl.Branch.call
// CHECK:STDOUT:   %int_1.loc9: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc9_24.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc9_24.3: <bound method> = bound_method %int_1.loc9, %impl.elem0.loc9_24.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f]
// CHECK:STDOUT:   %specific_fn.loc9_24.2: <specific function> = specific_function %impl.elem0.loc9_24.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc9_24.4: <bound method> = bound_method %int_1.loc9, %specific_fn.loc9_24.2 [concrete = constants.%bound_method.86b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc9: init %u1 = call %bound_method.loc9_24.4(%int_1.loc9) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc9_24.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc9 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc9_24.4: %u1 = converted %int_1.loc9, %.loc9_24.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc9_24.5: ref %u1 = class_element_access %.loc9_24.2, element0
// CHECK:STDOUT:   %impl.elem0.loc9_24.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc9_24.5: <bound method> = bound_method %.loc9_24.4, %impl.elem0.loc9_24.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.aad]
// CHECK:STDOUT:   %specific_fn.loc9_24.3: <specific function> = specific_function %impl.elem0.loc9_24.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc9_24.6: <bound method> = bound_method %.loc9_24.4, %specific_fn.loc9_24.3 [concrete = constants.%bound_method.6e8]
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
// CHECK:STDOUT:   %Try.facet: %Try.type = facet_value constants.%MyResult.0b0, (constants.%Try.impl_witness.80a) [concrete = constants.%Try.facet]
// CHECK:STDOUT:   %.loc9_24.12: %Try.type = converted constants.%MyResult.0b0, %Try.facet [concrete = constants.%Try.facet]
// CHECK:STDOUT:   %impl.elem3: %.864 = impl_witness_access constants.%Try.impl_witness.80a, element3 [concrete = constants.%MyResult.as.Try.impl.FromBreak.9be]
// CHECK:STDOUT:   %specific_fn.loc9_24.4: <specific function> = specific_function %impl.elem3, @MyResult.as.Try.impl.FromBreak(constants.%i32, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   %.loc6_56.1: ref %MyResult.0b0 = splice_block %return.param {}
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.call: init %MyResult.0b0 to %.loc6_56.1 = call %specific_fn.loc9_24.4(%.loc9_24.11)
// CHECK:STDOUT:   return %MyResult.as.Try.impl.FromBreak.call to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc9_24.2:
// CHECK:STDOUT:   %.loc9_24.13: ref %.fbf = class_element_access %.loc9_24.2, element1
// CHECK:STDOUT:   %.loc9_24.14: ref %tuple.type.294 = class_element_access %.loc9_24.13, element0
// CHECK:STDOUT:   %tuple.elem0.loc9_24.2: ref %i32 = tuple_access %.loc9_24.14, element0
// CHECK:STDOUT:   %.loc9_24.15: %i32 = acquire_value %tuple.elem0.loc9_24.2
// CHECK:STDOUT:   %impl.elem0.loc9_24.3: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:   %bound_method.loc9_24.7: <bound method> = bound_method %.loc9_24.15, %impl.elem0.loc9_24.3
// CHECK:STDOUT:   %specific_fn.loc9_24.5: <specific function> = specific_function %impl.elem0.loc9_24.3, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc9_24.8: <bound method> = bound_method %.loc9_24.15, %specific_fn.loc9_24.5
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc9_24.8(%.loc9_24.15)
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
// CHECK:STDOUT:   %.loc10_32: %MyResult.Success.type.a4f = specific_constant imports.%Main.import_ref.4b2, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Success.8c5]
// CHECK:STDOUT:   %Success.ref.loc10: %MyResult.Success.type.a4f = name_ref Success, %.loc10_32 [concrete = constants.%MyResult.Success.8c5]
// CHECK:STDOUT:   %w.ref: ref %i32 = name_ref w, %w
// CHECK:STDOUT:   %MyResult.Success.specific_fn.loc10: <specific function> = specific_function %Success.ref.loc10, @MyResult.Success(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Success.specific_fn]
// CHECK:STDOUT:   %.loc6_56.2: ref %MyResult.0b0 = splice_block %return.param {}
// CHECK:STDOUT:   %.loc10_41: %i32 = acquire_value %w.ref
// CHECK:STDOUT:   %MyResult.Success.call.loc10: init %MyResult.0b0 to %.loc6_56.2 = call %MyResult.Success.specific_fn.loc10(%.loc10_41)
// CHECK:STDOUT:   return %MyResult.Success.call.loc10 to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc8_27.2:
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %u.patt: %pattern_type.d94 = value_binding_pattern u [concrete = constants.%u.patt]
// CHECK:STDOUT:     %.loc12_20: %pattern_type.6e0 = tuple_pattern (%u.patt) [concrete = constants.%.15b]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_0.loc12: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc12_27.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc12_27.1: <bound method> = bound_method %int_0.loc12, %impl.elem0.loc12_27.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.43a]
// CHECK:STDOUT:   %specific_fn.loc12_27.1: <specific function> = specific_function %impl.elem0.loc12_27.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc12_27.2: <bound method> = bound_method %int_0.loc12, %specific_fn.loc12_27.1 [concrete = constants.%bound_method.ba0]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc12: init %u1 = call %bound_method.loc12_27.2(%int_0.loc12) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc12_27.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc12 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc12_27.2: %u1 = converted %int_0.loc12, %.loc12_27.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc12_27.3: ref %u1 = class_element_access %r.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc12_27.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc12_27.3: <bound method> = bound_method %.loc12_27.2, %impl.elem0.loc12_27.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.fd1]
// CHECK:STDOUT:   %specific_fn.loc12_27.2: <specific function> = specific_function %impl.elem0.loc12_27.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc12_27.4: <bound method> = bound_method %.loc12_27.2, %specific_fn.loc12_27.2 [concrete = constants.%bound_method.c5d]
// CHECK:STDOUT:   %.loc12_27.4: %u1 = acquire_value %.loc12_27.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc12: init bool = call %bound_method.loc12_27.4(%.loc12_27.2, %.loc12_27.4)
// CHECK:STDOUT:   %.loc12_27.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc12
// CHECK:STDOUT:   %.loc12_27.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc12, %.loc12_27.5
// CHECK:STDOUT:   if %.loc12_27.6 br !match.case.then.loc12 else br !match.case.else.loc12
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc12:
// CHECK:STDOUT:   %.loc12_27.7: ref %.145 = class_element_access %r.ref, element1
// CHECK:STDOUT:   %.loc12_27.8: ref %tuple.type.294 = class_element_access %.loc12_27.7, element0
// CHECK:STDOUT:   %tuple.elem0.loc12: ref %i32 = tuple_access %.loc12_27.8, element0
// CHECK:STDOUT:   %.loc12_27.9: %i32 = acquire_value %tuple.elem0.loc12
// CHECK:STDOUT:   %i32.loc12_22: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %u: %i32 = wrapper_binding u, %.loc12_27.9
// CHECK:STDOUT:   %MyResult.ref.loc12: %MyResult.type = name_ref MyResult, imports.%Main.MyResult [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:   %i32.loc12_48: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %i32.loc12_53: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %MyResult.loc12: type = class_type @MyResult, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.0b0]
// CHECK:STDOUT:   %.loc12_57: %MyResult.Success.type.a4f = specific_constant imports.%Main.import_ref.4b2, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Success.8c5]
// CHECK:STDOUT:   %Success.ref.loc12: %MyResult.Success.type.a4f = name_ref Success, %.loc12_57 [concrete = constants.%MyResult.Success.8c5]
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
// CHECK:STDOUT:   %impl.elem0.loc13_27.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc13_27.1: <bound method> = bound_method %int_1.loc13, %impl.elem0.loc13_27.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f]
// CHECK:STDOUT:   %specific_fn.loc13_27.1: <specific function> = specific_function %impl.elem0.loc13_27.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc13_27.2: <bound method> = bound_method %int_1.loc13, %specific_fn.loc13_27.1 [concrete = constants.%bound_method.86b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13: init %u1 = call %bound_method.loc13_27.2(%int_1.loc13) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc13_27.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc13_27.2: %u1 = converted %int_1.loc13, %.loc13_27.1 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc13_27.3: ref %u1 = class_element_access %r.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc13_27.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc13_27.3: <bound method> = bound_method %.loc13_27.2, %impl.elem0.loc13_27.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.aad]
// CHECK:STDOUT:   %specific_fn.loc13_27.2: <specific function> = specific_function %impl.elem0.loc13_27.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc13_27.4: <bound method> = bound_method %.loc13_27.2, %specific_fn.loc13_27.2 [concrete = constants.%bound_method.6e8]
// CHECK:STDOUT:   %.loc13_27.4: %u1 = acquire_value %.loc13_27.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc13: init bool = call %bound_method.loc13_27.4(%.loc13_27.2, %.loc13_27.4)
// CHECK:STDOUT:   %.loc13_27.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc13
// CHECK:STDOUT:   %.loc13_27.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc13, %.loc13_27.5
// CHECK:STDOUT:   if %.loc13_27.6 br !match.case.then.loc13 else br !match.case.else.loc13
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc13:
// CHECK:STDOUT:   %.loc13_27.7: ref %.145 = class_element_access %r.ref, element1
// CHECK:STDOUT:   %.loc13_27.8: ref %tuple.type.294 = class_element_access %.loc13_27.7, element1
// CHECK:STDOUT:   %tuple.elem0.loc13: ref %i32 = tuple_access %.loc13_27.8, element0
// CHECK:STDOUT:   %.loc13_27.9: %i32 = acquire_value %tuple.elem0.loc13
// CHECK:STDOUT:   %i32.loc13_22: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %e: %i32 = wrapper_binding e, %.loc13_27.9
// CHECK:STDOUT:   %MyResult.ref.loc13: %MyResult.type = name_ref MyResult, imports.%Main.MyResult [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:   %i32.loc13_48: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %i32.loc13_53: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %MyResult.loc13: type = class_type @MyResult, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.0b0]
// CHECK:STDOUT:   %.loc13_57: %MyResult.Failure.type.f59 = specific_constant imports.%Main.import_ref.fdd, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Failure.696]
// CHECK:STDOUT:   %Failure.ref.loc13: %MyResult.Failure.type.f59 = name_ref Failure, %.loc13_57 [concrete = constants.%MyResult.Failure.696]
// CHECK:STDOUT:   %e.ref: %i32 = name_ref e, %e
// CHECK:STDOUT:   %MyResult.Failure.specific_fn.loc13: <specific function> = specific_function %Failure.ref.loc13, @MyResult.Failure(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Failure.specific_fn.2a6]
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
// CHECK:STDOUT:   %.loc15_28: %MyResult.Failure.type.f59 = specific_constant imports.%Main.import_ref.fdd, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Failure.696]
// CHECK:STDOUT:   %Failure.ref.loc15: %MyResult.Failure.type.f59 = name_ref Failure, %.loc15_28 [concrete = constants.%MyResult.Failure.696]
// CHECK:STDOUT:   %int_0.loc15: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %MyResult.Failure.specific_fn.loc15: <specific function> = specific_function %Failure.ref.loc15, @MyResult.Failure(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Failure.specific_fn.2a6]
// CHECK:STDOUT:   %.loc6_56.5: ref %MyResult.0b0 = splice_block %return.param {}
// CHECK:STDOUT:   %impl.elem0.loc15: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc15_37.1: <bound method> = bound_method %int_0.loc15, %impl.elem0.loc15 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f]
// CHECK:STDOUT:   %specific_fn.loc15: <specific function> = specific_function %impl.elem0.loc15, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc15_37.2: <bound method> = bound_method %int_0.loc15, %specific_fn.loc15 [concrete = constants.%bound_method.98b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc15: init %i32 = call %bound_method.loc15_37.2(%int_0.loc15) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc15_37.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc15 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc15_37.2: %i32 = converted %int_0.loc15, %.loc15_37.1 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %MyResult.Failure.call.loc15: init %MyResult.0b0 to %.loc6_56.5 = call %MyResult.Failure.specific_fn.loc15(%.loc15_37.2)
// CHECK:STDOUT:   return %MyResult.Failure.call.loc15 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_24.1(%self.param: ref %u1.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_24.2(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_24.3(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_24.4(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_24.5(%self.param: ref %tuple.type.294) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_24.6(%self.param: ref %.fbf) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_24.7(%self.param: ref %struct_type.discriminant.payload.e33) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_24.8(%self.param: ref %ControlFlow.dfc) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_23.1(%self.param: ref %.145) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_23.2(%self.param: ref %struct_type.discriminant.payload.6bc) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_23.3(%self.param: ref %MyResult.0b0) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DefaultBody(%n.param: %i32) -> out %return.param: %MyResult.0b0 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %n.ref.loc19: %i32 = name_ref n, %n
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %expr_patt: %pattern_type.dc0 = expr_pattern %int_0.loc20_10 [concrete] in {
// CHECK:STDOUT:       %int_0.loc20_10: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_0.loc20_10: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc20_12: %.2bd = impl_witness_access constants.%EqWith.impl_witness.f0b, element0 [concrete = constants.%T.as_type.as.EqWith.impl.Equal.3e1d9b.2]
// CHECK:STDOUT:   %bound_method.loc20_12.1: <bound method> = bound_method %int_0.loc20_10, %impl.elem0.loc20_12 [concrete = constants.%T.as_type.as.EqWith.impl.Equal.bound.01eb1c.1]
// CHECK:STDOUT:   %specific_fn.loc20_12: <specific function> = specific_function %impl.elem0.loc20_12, @T.as_type.as.EqWith.impl.Equal.3(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%T.as_type.as.EqWith.impl.Equal.specific_fn.a5bac3.1]
// CHECK:STDOUT:   %bound_method.loc20_12.2: <bound method> = bound_method %int_0.loc20_10, %specific_fn.loc20_12 [concrete = constants.%bound_method.0413ab.1]
// CHECK:STDOUT:   %.loc20_12.1: %T.as_type.as.EqWith.impl.Equal.type.6e3f2a.1 = specific_constant imports.%Core.Equal.2c0, @T.as_type.as.EqWith.impl.a58(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%T.as_type.as.EqWith.impl.Equal.3e1d9b.1]
// CHECK:STDOUT:   %Equal.ref: %T.as_type.as.EqWith.impl.Equal.type.6e3f2a.1 = name_ref Equal, %.loc20_12.1 [concrete = constants.%T.as_type.as.EqWith.impl.Equal.3e1d9b.1]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_0.loc20_10, %Equal.ref [concrete = constants.%T.as_type.as.EqWith.impl.Equal.bound.01eb1c.2]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.specific_fn: <specific function> = specific_function %Equal.ref, @T.as_type.as.EqWith.impl.Equal.4(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%T.as_type.as.EqWith.impl.Equal.specific_fn.a5bac3.2]
// CHECK:STDOUT:   %bound_method.loc20_12.3: <bound method> = bound_method %int_0.loc20_10, %T.as_type.as.EqWith.impl.Equal.specific_fn [concrete = constants.%bound_method.0413ab.2]
// CHECK:STDOUT:   %impl.elem0.loc20_10: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc20_10.1: <bound method> = bound_method %int_0.loc20_10, %impl.elem0.loc20_10 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f]
// CHECK:STDOUT:   %specific_fn.loc20_10: <specific function> = specific_function %impl.elem0.loc20_10, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc20_10.2: <bound method> = bound_method %int_0.loc20_10, %specific_fn.loc20_10 [concrete = constants.%bound_method.98b]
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
// CHECK:STDOUT:   %.loc20_42: %MyResult.Success.type.a4f = specific_constant imports.%Main.import_ref.4b2, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Success.8c5]
// CHECK:STDOUT:   %Success.ref.loc20: %MyResult.Success.type.a4f = name_ref Success, %.loc20_42 [concrete = constants.%MyResult.Success.8c5]
// CHECK:STDOUT:   %int_0.loc20_51: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %MyResult.Success.specific_fn.loc20: <specific function> = specific_function %Success.ref.loc20, @MyResult.Success(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Success.specific_fn]
// CHECK:STDOUT:   %.loc18_44.1: ref %MyResult.0b0 = splice_block %return.param {}
// CHECK:STDOUT:   %impl.elem0.loc20_51: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc20_51.1: <bound method> = bound_method %int_0.loc20_51, %impl.elem0.loc20_51 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f]
// CHECK:STDOUT:   %specific_fn.loc20_51: <specific function> = specific_function %impl.elem0.loc20_51, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc20_51.2: <bound method> = bound_method %int_0.loc20_51, %specific_fn.loc20_51 [concrete = constants.%bound_method.98b]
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
// CHECK:STDOUT:     %impl.elem2.loc21: %.67e = impl_witness_access constants.%OrderedWith.impl_witness.42d, element2 [concrete = constants.%Int.as.OrderedWith.impl.Greater.6a3833.2]
// CHECK:STDOUT:     %bound_method.loc21_19.1: <bound method> = bound_method %n.ref.loc21, %impl.elem2.loc21
// CHECK:STDOUT:     %specific_fn.loc21_19: <specific function> = specific_function %impl.elem2.loc21, @Int.as.OrderedWith.impl.Greater.2(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.OrderedWith.impl.Greater.specific_fn.2462f0.1]
// CHECK:STDOUT:     %bound_method.loc21_19.2: <bound method> = bound_method %n.ref.loc21, %specific_fn.loc21_19
// CHECK:STDOUT:     %.loc21_19.2: %Int.as.OrderedWith.impl.Greater.type.812bb6.1 = specific_constant imports.%Core.Greater.598, @Int.as.OrderedWith.impl.e36(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.OrderedWith.impl.Greater.6a3833.1]
// CHECK:STDOUT:     %Greater.ref: %Int.as.OrderedWith.impl.Greater.type.812bb6.1 = name_ref Greater, %.loc21_19.2 [concrete = constants.%Int.as.OrderedWith.impl.Greater.6a3833.1]
// CHECK:STDOUT:     %Int.as.OrderedWith.impl.Greater.bound: <bound method> = bound_method %n.ref.loc21, %Greater.ref
// CHECK:STDOUT:     %Int.as.OrderedWith.impl.Greater.specific_fn: <specific function> = specific_function %Greater.ref, @Int.as.OrderedWith.impl.Greater.3(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.OrderedWith.impl.Greater.specific_fn.2462f0.2]
// CHECK:STDOUT:     %bound_method.loc21_19.3: <bound method> = bound_method %n.ref.loc21, %Int.as.OrderedWith.impl.Greater.specific_fn
// CHECK:STDOUT:     %impl.elem0.loc21: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:     %bound_method.loc21_21.1: <bound method> = bound_method %int_0.loc21, %impl.elem0.loc21 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f]
// CHECK:STDOUT:     %specific_fn.loc21_21: <specific function> = specific_function %impl.elem0.loc21, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:     %bound_method.loc21_21.2: <bound method> = bound_method %int_0.loc21, %specific_fn.loc21_21 [concrete = constants.%bound_method.98b]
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
// CHECK:STDOUT:   %impl.elem2.loc22: %.573 = impl_witness_access constants.%Try.impl_witness.80a, element2 [concrete = constants.%MyResult.as.Try.impl.Branch.09a]
// CHECK:STDOUT:   %bound_method.loc22_24.1: <bound method> = bound_method %.loc22_23.2, %impl.elem2.loc22
// CHECK:STDOUT:   %specific_fn.loc22_24.1: <specific function> = specific_function %impl.elem2.loc22, @MyResult.as.Try.impl.Branch(constants.%i32, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.Branch.specific_fn]
// CHECK:STDOUT:   %bound_method.loc22_24.2: <bound method> = bound_method %.loc22_23.2, %specific_fn.loc22_24.1
// CHECK:STDOUT:   %.loc22_24.1: ref %ControlFlow.dfc = temporary_storage
// CHECK:STDOUT:   %.loc22_23.3: %MyResult.0b0 = acquire_value %.loc22_23.2
// CHECK:STDOUT:   %MyResult.as.Try.impl.Branch.call: init %ControlFlow.dfc to %.loc22_24.1 = call %bound_method.loc22_24.2(%.loc22_23.3)
// CHECK:STDOUT:   %.loc22_24.2: ref %ControlFlow.dfc = temporary %.loc22_24.1, %MyResult.as.Try.impl.Branch.call
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc22_24.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc22_24.3: <bound method> = bound_method %int_1, %impl.elem0.loc22_24.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f]
// CHECK:STDOUT:   %specific_fn.loc22_24.2: <specific function> = specific_function %impl.elem0.loc22_24.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc22_24.4: <bound method> = bound_method %int_1, %specific_fn.loc22_24.2 [concrete = constants.%bound_method.86b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc22: init %u1 = call %bound_method.loc22_24.4(%int_1) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc22_24.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc22 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc22_24.4: %u1 = converted %int_1, %.loc22_24.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc22_24.5: ref %u1 = class_element_access %.loc22_24.2, element0
// CHECK:STDOUT:   %impl.elem0.loc22_24.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc22_24.5: <bound method> = bound_method %.loc22_24.4, %impl.elem0.loc22_24.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.aad]
// CHECK:STDOUT:   %specific_fn.loc22_24.3: <specific function> = specific_function %impl.elem0.loc22_24.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc22_24.6: <bound method> = bound_method %.loc22_24.4, %specific_fn.loc22_24.3 [concrete = constants.%bound_method.6e8]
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
// CHECK:STDOUT:   %Try.facet: %Try.type = facet_value constants.%MyResult.0b0, (constants.%Try.impl_witness.80a) [concrete = constants.%Try.facet]
// CHECK:STDOUT:   %.loc22_24.12: %Try.type = converted constants.%MyResult.0b0, %Try.facet [concrete = constants.%Try.facet]
// CHECK:STDOUT:   %impl.elem3: %.864 = impl_witness_access constants.%Try.impl_witness.80a, element3 [concrete = constants.%MyResult.as.Try.impl.FromBreak.9be]
// CHECK:STDOUT:   %specific_fn.loc22_24.4: <specific function> = specific_function %impl.elem3, @MyResult.as.Try.impl.FromBreak(constants.%i32, constants.%i32) [concrete = constants.%MyResult.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   %.loc18_44.2: ref %MyResult.0b0 = splice_block %return.param {}
// CHECK:STDOUT:   %MyResult.as.Try.impl.FromBreak.call: init %MyResult.0b0 to %.loc18_44.2 = call %specific_fn.loc22_24.4(%.loc22_24.11)
// CHECK:STDOUT:   return %MyResult.as.Try.impl.FromBreak.call to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc22_24.2:
// CHECK:STDOUT:   %.loc22_24.13: ref %.fbf = class_element_access %.loc22_24.2, element1
// CHECK:STDOUT:   %.loc22_24.14: ref %tuple.type.294 = class_element_access %.loc22_24.13, element0
// CHECK:STDOUT:   %tuple.elem0.loc22_24.2: ref %i32 = tuple_access %.loc22_24.14, element0
// CHECK:STDOUT:   %.loc22_24.15: %i32 = acquire_value %tuple.elem0.loc22_24.2
// CHECK:STDOUT:   %impl.elem0.loc22_24.3: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:   %bound_method.loc22_24.7: <bound method> = bound_method %.loc22_24.15, %impl.elem0.loc22_24.3
// CHECK:STDOUT:   %specific_fn.loc22_24.5: <specific function> = specific_function %impl.elem0.loc22_24.3, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc22_24.8: <bound method> = bound_method %.loc22_24.15, %specific_fn.loc22_24.5
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc22_24.8(%.loc22_24.15)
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
// CHECK:STDOUT:   %.loc23_32: %MyResult.Success.type.a4f = specific_constant imports.%Main.import_ref.4b2, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Success.8c5]
// CHECK:STDOUT:   %Success.ref.loc23: %MyResult.Success.type.a4f = name_ref Success, %.loc23_32 [concrete = constants.%MyResult.Success.8c5]
// CHECK:STDOUT:   %w.ref: ref %i32 = name_ref w, %w
// CHECK:STDOUT:   %MyResult.Success.specific_fn.loc23: <specific function> = specific_function %Success.ref.loc23, @MyResult.Success(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Success.specific_fn]
// CHECK:STDOUT:   %.loc18_44.3: ref %MyResult.0b0 = splice_block %return.param {}
// CHECK:STDOUT:   %.loc23_41: %i32 = acquire_value %w.ref
// CHECK:STDOUT:   %MyResult.Success.call.loc23: init %MyResult.0b0 to %.loc18_44.3 = call %MyResult.Success.specific_fn.loc23(%.loc23_41)
// CHECK:STDOUT:   return %MyResult.Success.call.loc23 to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !match.default.else:
// CHECK:STDOUT:   %MyResult.ref.loc25: %MyResult.type = name_ref MyResult, imports.%Main.MyResult [concrete = constants.%MyResult.generic]
// CHECK:STDOUT:   %i32.loc25_34: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %i32.loc25_39: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %MyResult.loc25: type = class_type @MyResult, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.0b0]
// CHECK:STDOUT:   %.loc25: %MyResult.Failure.type.f59 = specific_constant imports.%Main.import_ref.fdd, @MyResult(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Failure.696]
// CHECK:STDOUT:   %Failure.ref: %MyResult.Failure.type.f59 = name_ref Failure, %.loc25 [concrete = constants.%MyResult.Failure.696]
// CHECK:STDOUT:   %n.ref.loc25: %i32 = name_ref n, %n
// CHECK:STDOUT:   %MyResult.Failure.specific_fn: <specific function> = specific_function %Failure.ref, @MyResult.Failure(constants.%i32, constants.%i32) [concrete = constants.%MyResult.Failure.specific_fn.2a6]
// CHECK:STDOUT:   %.loc18_44.4: ref %MyResult.0b0 = splice_block %return.param {}
// CHECK:STDOUT:   %MyResult.Failure.call: init %MyResult.0b0 to %.loc18_44.4 = call %MyResult.Failure.specific_fn(%n.ref.loc25)
// CHECK:STDOUT:   return %MyResult.Failure.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
