// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// KNOWN-FAIL: COMPILE-FAIL the compiler stops at a `CHECK` if a generic function calls a generic function whose result type has an argument from an `eval fn` that returns a class or a tuple
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//

import Core library "io";

class Size {
  var n: i32;
  eval fn Make(n: i32) -> Self { return {.n = n}; }
}

class Sized(S: Size) {
  fn Get(unused self) -> i32 { return S.n; }
}

class Factory(N: i32) {
  fn Make() -> Sized(Size.Make(N)) { return {}; }
}

fn GetSize[N: i32](unused factory: Factory(N)) -> i32 {
  return Factory(N).Make().Get();
}

fn Run() { Core.Print(GetSize({} as Factory(3))); }
