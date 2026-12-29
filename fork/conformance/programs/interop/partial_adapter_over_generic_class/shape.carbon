// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "shape";

import Cpp inline '''c++
inline int Twice(int n) { return n * 2; }
''';

base class Shape(T: Core.Destroy) {
  var n: i32;
  virtual fn Get(self) -> i32 { return Cpp.Twice(self.n); }
}

base class Adapter {
  adapt Shape(i32);
  fn Make(n: i32) -> partial Self {
    return ({.n = n} as Shape(i32)) as (partial Self);
  }
}

class OnAdapter { extend base: Adapter; }

eval fn MakeConstant(n: i32) -> partial Adapter {
  return ({.n = n} as (partial Shape(i32))) as (partial Adapter);
}
let constant: Adapter = MakeConstant(5);

fn Read(a: Adapter) -> i32 { return (a as Shape(i32)).Get(); }
