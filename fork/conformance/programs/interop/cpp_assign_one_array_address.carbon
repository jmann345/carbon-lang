// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   5
//   11
//
// The new element must live at the address its constructor saw.
// Copying its bytes out of a temporary would leave the wrong address.

import Core library "io";
import Cpp inline '''c++
struct Element {
  const Element* home;
  int n;
  explicit Element(int n) : home(this), n(n) {}
  Element(const Element& other) : home(this), n(other.n) {}
  ~Element() {}
};
inline int Read(const Element* p) { return p->home == p ? p->n : -1; }
''';

class Owner(T: type) {
  var values: array(Cpp.Element, 1);
  var id: i32;
}

fn Replace[T: type](ref x: Owner(T)) {
  x = {.values = (Cpp.Element.Element(5),), .id = 11};
}

fn Run() -> i32 {
  var x: Owner(i32) = {.values = (Cpp.Element.Element(2),), .id = 3};
  Core.Print(Cpp.Read(&x.values[0]));
  Replace(ref x);
  Core.Print(Cpp.Read(&x.values[0]));
  Core.Print(x.id);
  return 0;
}
