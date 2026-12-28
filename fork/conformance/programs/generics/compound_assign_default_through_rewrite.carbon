// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// KNOWN-FAIL: COMPILE-FAIL a generic whose type has `+` with `.Result = .Self` and `Core.Assign` does not get the default `+=`: `.Self impls AssignWith(.Self.Result)` is not found through the rewrite
// EXPECT-EXIT: 5
//
// In a generic where `a = a + k` is valid because `+` gives `Self` and `Self`
// has an assignment, `a += k` has the same meaning
// (docs/design/assignment.md, "Defaults").

class M {
  var n: i32;
  impl as Core.AssignWith(Self) { fn Op(ref self, m: Self) { self.n = m.n; } }
  impl as Core.AddWith(i32) where .Result = Self {
    fn Op(self, k: i32) -> Self { return {.n = self.n + k}; }
  }
}

fn AddInGeneric[T: Core.AddWith(i32) where .Result = .Self and
                       .Self impls Core.Assign and .Self impls Core.Destroy](
    ref a: T, k: i32) {
  a += k;
}

fn Run() -> i32 {
  var a: M = {.n = 1};
  AddInGeneric(ref a, 4);
  return a.n;
}
