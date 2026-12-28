// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// KNOWN-FAIL: COMPILE-FAIL when a rewrite makes `T.Result` another facet `U`, what `U` implements is not found for `T.Result`, so the default `+=` is not available
// EXPECT-EXIT: 9
//
// With `.Result = U`, `T.Result` is `U`, so it implements what `U` does
// (docs/design/generics/details.md, "Rewrite constraints"), and `a += k` has
// the meaning of `a = a + k` (docs/design/assignment.md, "Defaults").

class M {
  var n: i32;
  impl as Core.AssignWith(Self) { fn Op(ref self, m: Self) { self.n = m.n; } }
  impl as Core.AddWith(i32) where .Result = Self {
    fn Op(self, k: i32) -> Self { return {.n = self.n + k}; }
  }
}

class Adder(U: Core.Destroy) {
  fn Add[T: Core.AddWith(i32) where .Result = U and
                .Self impls Core.AssignWith(U) and .Self impls Core.Destroy](
      ref a: T, k: i32) {
    a += k;
  }
}

fn Run() -> i32 {
  var a: M = {.n = 1};
  Adder(M).Add(ref a, 8);
  return a.n;
}
