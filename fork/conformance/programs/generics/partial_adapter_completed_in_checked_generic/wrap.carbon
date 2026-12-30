// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "wrap";

import library "lib";
import Cpp inline '''c++
inline int Twice(int n) { return n * 2; }
''';

class Wrap(U: Core.Destroy) { var n: i32; }
impl forall [U: Core.Destroy] Wrap(U) as Op {
  fn Do(n: i32) -> i32 { return Cpp.Twice(n); }
}

class Maker {}
impl Maker as Source(Wrap(i32)) {
  fn Make(n: i32) -> partial Adapter(Wrap(i32)) {
    return ({.n = n} as Shape(Wrap(i32))) as (partial Adapter(Wrap(i32)));
  }
}

fn Read(p: Adapter(Wrap(i32))*) -> i32 {
  return (*p as Shape(Wrap(i32))).Get();
}
