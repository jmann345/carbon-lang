// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// KNOWN-FAIL: OUTPUT-MISMATCH the witness thunk destroys its converted result before the caller can use it
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   42
//   -42
//   0
//
// A call through the witness converts 41 to a Product holding 42.
// This expectation assumes the caller converts the result, as for a direct
// call. Then the temporary ends with the call statement (ownership rule 3).
// The conversion in the thunk described in generics/details.md instead
// leaves a dangling reference. Rejecting that impl would also be valid.

import Core library "io";

var dropped: bool = false;

class Product {
  var n: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) {
      dropped = true;
      Core.Print(-self.n);
    }
  }
}

impl i32 as Core.ImplicitAs(Product) {
  fn Convert(self) -> Product { return {.n = self + 1}; }
}

interface Read { fn Get(self) -> val Product; }
class Source { var n: i32; }
impl Source as Read { fn Get(self) -> val i32 { return self.n; } }

fn Use(p: Product) {
  // Never read the field if the witness already destroyed the object.
  if (dropped) { Core.Print(-1); } else { Core.Print(p.n); }
}

fn Through[T: Read](x: T) {
  Use(x.(Read.Get)());
  Core.Print(0);
}

fn Run() {
  let source: Source = {.n = 41};
  Through(source);
}
