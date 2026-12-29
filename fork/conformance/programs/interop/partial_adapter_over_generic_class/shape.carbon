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

fn MakeShape(n: i32) -> Shape(i32) { return {.n = n}; }
fn ReadShape(p: Shape(i32)*) -> i32 { return p->Get(); }

// The vtable of a class in a function is also emitted in each file that uses it.
eval fn LocalType() -> type {
  base class Local { extend base: Shape(i32); }
  return Local;
}
alias Local = LocalType();

base class LocalAdapter {
  adapt Local;
  fn Make(n: i32) -> partial Self {
    return ({.base = {.n = n}} as Local) as (partial Self);
  }
}

class OnLocalAdapter { extend base: LocalAdapter; }

fn ReadLocal(a: LocalAdapter) -> i32 { return (a as Local).Get(); }
