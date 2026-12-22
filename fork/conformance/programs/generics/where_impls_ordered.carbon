// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes on a call of a function with a `where .Assoc impls` constraint that names a named constraint
// EXPECT-EXIT: 10
//
// A generic function requires the elements of its container to be ordered and
// compares two (docs/design/generics/details.md, "Implements constraints").

interface Container {
  let ElementType: Core.Copy & Core.Destroy;
  fn First(self) -> ElementType;
}

class Numbers {
  var first: i32;
  impl as Container where .ElementType = i32 {
    fn First(self) -> i32 { return self.first; }
  }
}

fn Less[C: Container where .ElementType impls Core.Ordered](a: C, b: C) -> i32 {
  return if a.First() < b.First() then 1 else 0;
}

fn Run() -> i32 {
  let low: Numbers = {.first = 1};
  let high: Numbers = {.first = 2};
  return 10 * Less(low, high) + Less(high, low);
}
