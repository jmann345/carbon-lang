// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: dedicated control flow constructs
// KNOWN-FAIL: COMPILE-FAIL `return .Failure(x);` is not implemented
// EXPECT-EXIT: 42
//
// `return .Success(...)` and `return .Failure(...)` build the function's
// `Core.Result`, whose type is known from context
// (docs/design/error_handling.md, "Constructing results").

fn Divide(a: i32, b: i32) -> Core.Result(i32, i32) {
  if (b == 0) { return .Failure(a); }
  return .Success(a / b);
}

fn Run() -> i32 {
  let .Success(quotient: i32) = Divide(70, 2) else { return 1; }
  if (let .Failure(error: i32) = Divide(7, 0)) { return quotient + error; }
  return 2;
}
