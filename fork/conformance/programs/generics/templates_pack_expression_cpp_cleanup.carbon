// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// KNOWN-FAIL: OUTPUT-MISMATCH C++ objects made by a delayed call in expanded arguments survive the full expression
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   13
//   24
//   35
//   0
//   321
//
// One call receives all three arguments. Each object made in the expansion
// lives through that call. The full expression then destroys the objects in
// reverse order of construction before Pack returns. The explicit type lets
// the checker match the pack to Consume while U.Make is still delayed.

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

fn Combine(id: i32, n: i32) -> i32 { return id * 10 + n; }

fn Consume(... each v: i32) {
  ... Core.Print(each v);
  Core.Print(Cpp.Destroyed());
}

fn Pack[template U: type](unused ref u: U, ... each n: i32) {
  Consume(... (Combine(U.Make().Get(), each n) as i32));
  Core.Print(Cpp.Destroyed());
}

fn Run() -> i32 {
  var seed: Cpp.Item = Cpp.Item.Item(0);
  Pack(ref seed, 3, 4, 5);
  return 0;
}
