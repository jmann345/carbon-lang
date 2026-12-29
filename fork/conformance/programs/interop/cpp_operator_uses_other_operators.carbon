// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   10
//   30
//
// The C++ code only names `+`. Its result is a `Box`, whose copy constructor and
// destructor use the operators `-` and `*`.

import Core library "io";
import Cpp inline '''c++
inline int last_product = 0;
inline int GetLastProduct() { return last_product; }
template <typename T>
struct Box {
  const T* item;
  int value;
  Box(const T& t, int n) : item(&t), value(n) {}
  Box(const Box& other)
      : item(other.item), value(other.value + (*other.item - *other.item)) {}
  ~Box() { last_product = *item * *item; }
};
template <typename T>
Box<T> MakeBox(const T& t, int n) { return Box<T>(t, n); }
''';

class X { var v: i32; }

impl X as Core.SubWith(X) where .Result = i32 {
  fn Op(self, other: X) -> i32 { return self.v - other.v; }
}
impl X as Core.MulWith(X) where .Result = i32 {
  fn Op(self, other: X) -> i32 { return self.v * other.v + 5; }
}
impl X as Core.AddWith(X) where .Result = Cpp.Box(X) {
  fn Op(self, other: X) -> Cpp.Box(X) {
    return Cpp.MakeBox(self, self.v + other.v);
  }
}

inline Cpp '''c++
inline int Add(const Carbon::X& x) {
  Box<Carbon::X> box = x + x;
  Box<Carbon::X> copy = box;
  return copy.value;
}
''';

fn Run() {
  let x: X = {.v = 5};
  Core.Print(Cpp.Add(x));
  Core.Print(Cpp.GetLastProduct());
}
