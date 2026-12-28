// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   -3
//   1
//   4
//   -4
//
// The empty array aligns the second bool but contributes no objects
// that would prevent moving the owner by copying its bytes.

import Core library "io";
import Cpp inline '''c++
#include <cstdint>
struct Element {
  int n;
  ~Element() {}
};
inline int Aligned(bool* first, bool* last) {
  return reinterpret_cast<std::uintptr_t>(last) -
             reinterpret_cast<std::uintptr_t>(first) == alignof(Element);
}
''';

class Owner(T: type) {
  var first: bool;
  var empty: array(Cpp.Element, 0);
  var last: bool;
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-self.id); }
  }
}

fn Replace[T: type](ref x: Owner(T)) {
  x = {.first = x.last, .empty = (), .last = x.first, .id = x.id + 1};
}

fn Run() -> i32 {
  var x: Owner(bool) = {.first = false, .empty = (), .last = true, .id = 3};
  Core.Print(Cpp.Aligned(&x.first, &x.last));
  Replace(ref x);
  Core.Print(Cpp.Aligned(&x.first, &x.last));
  if (not x.first) { return 1; }
  if (x.last) { return 2; }
  Core.Print(x.id);
  return 0;
}
