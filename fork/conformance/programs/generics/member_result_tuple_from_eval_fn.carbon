// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   34
//   56
//
// Like member_result_type_from_eval_fn, with an `eval fn` that returns a
// tuple, called from two specifics.

import Core library "io";

eval fn Pair(n: i32) -> (i32, i32) { return (n, n + 1); }

class Sized(S: (i32, i32)) {
  fn Get(unused self) -> i32 { return S.0 * 10 + S.1; }
}

class Factory(N: i32) {
  fn Make() -> Sized(Pair(N)) { return {}; }
}

fn GetSize[N: i32](unused factory: Factory(N)) -> i32 {
  return Factory(N).Make().Get();
}

fn Run() {
  Core.Print(GetSize({} as Factory(3)));
  Core.Print(GetSize({} as Factory(5)));
}
