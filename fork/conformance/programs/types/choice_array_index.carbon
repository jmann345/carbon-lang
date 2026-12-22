// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes on an index of a `let` array of a choice type
// EXPECT-EXIT: 42
//
// The elements of a constant array of choice values are read with `a[i]`
// (docs/design/README.md, "Arrays and buffers"): a `Wait`, which has no
// payload, and a `Go(42)`.

choice Step { Wait, Go(distance: i32) }

fn Distance(step: Step) -> i32 {
  if (let .Go(distance: i32) = step) { return distance; }
  return 0;
}

fn Run() -> i32 {
  let route: array(Step, 2) = (Step.Wait, Step.Go(42));
  return Distance(route[0]) + Distance(route[1]);
}
