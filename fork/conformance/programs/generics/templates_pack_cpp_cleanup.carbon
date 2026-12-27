// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   13
//   0
//   21
//   1
//   35
//   12
//   123
//
// Each call prints its object's ID and the argument as two digits, then
// the IDs already destroyed. Only earlier iterations have ended. The last
// line includes the final temporary, and an empty expansion adds none.

import Core library "io";
import Cpp inline '''c++
inline int made = 0;
inline int destroyed = 0;
struct Item {
  int id;
  explicit Item(int n) : id(n) {}
  Item(const Item& other) : id(other.id) {}
  ~Item() {
    if (id) { destroyed = destroyed * 10 + id; }
  }
  int Get() const { return id; }
  static Item Make() { return Item(++made); }
};
inline int Destroyed() { return destroyed; }
''';

interface Number { fn Value(self) -> i32; }
impl i32 as Number { fn Value(self) -> i32 { return self; } }
impl bool as Number {
  fn Value(self) -> i32 { return if self then 1 else 0; }
}

fn Consume(id: i32, n: i32) {
  Core.Print(id * 10 + n);
  Core.Print(Cpp.Destroyed());
}

fn Pack[template U: type, ... each T: Number](unused ref u: U,
                                              ... each x: each T) {
  ... Consume(U.Make().Get(), each x.Value());
}

fn Run() -> i32 {
  var seed: Cpp.Item = Cpp.Item.Item(0);
  Pack(ref seed);
  Pack(ref seed, 3 as i32, true, 5 as i32);
  Core.Print(Cpp.Destroyed());
  return 0;
}
