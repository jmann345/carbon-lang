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
    case .Success(x: i32) if (H(x)? > 0) => {
      return MyResult(i32, i32).Success(x);
    }
    case .Success(u: i32) => { return MyResult(i32, i32).Success(u); }
    case .Failure(e: i32) => { return MyResult(i32, i32).Failure(e); }
  }
  return MyResult(i32, i32).Failure(0);
}
