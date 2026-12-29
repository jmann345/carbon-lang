// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "shapes";

eval fn Twice(n: i32) -> i32 { return n * 2; }

class Buffer(N: i32) { var data: array(i32, Twice(N)); }

base class Shape {
  var n: i32;
  virtual fn Get(self) -> i32 { return self.n; }
  virtual fn Save(unused self, unused buffer: Buffer(2)*) {}
  virtual fn Move(unused self, {.x = unused x: i32}) {}
}

fn MakeShape(n: i32) -> partial Shape { return {.n = n}; }

base class Adapter {
  adapt Shape;
  fn Make(n: i32) -> partial Self {
    return MakeShape(n) as (partial Self);
  }
  fn MakeComplete(n: i32) -> partial Self {
    return ({.n = n} as Shape) as (partial Self);
  }
}

base class Table(T: type) {
  extend base: Shape;
  override fn Get(self) -> i32 { return self.base.n * 10; }
}

fn MakeTable(generic T: type, n: i32) -> partial Table(T) {
  return {.base = {.n = n}};
}

base class TableAdapter(T: type) {
  adapt Table(T);
  fn Make(n: i32) -> partial Self {
    return MakeTable(T, n) as (partial Self);
  }
}

// Each file that calls this lowers it.
fn GetInGeneric[T: type](unused p: T*, n: i32) -> i32 {
  var adapter: Adapter = Adapter.Make(n);
  return (adapter as Shape).Get();
}
