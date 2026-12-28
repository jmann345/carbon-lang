// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   1
//   9
//   0
//
// An empty C++ class can observe its own address. The zero-length
// second array must leave the first array's movement restriction intact.
// Only the last object constructed is tracked, through scope exit.

import Core library "io";
import Cpp inline '''c++
struct Empty {
  static inline const Empty* last = nullptr;
  Empty() { last = this; }
  Empty(const Empty&) { last = this; }
  ~Empty() {
    if (last == this) last = nullptr;
  }
};
inline int Here(const Empty* p) { return Empty::last == p; }
inline int Active() { return Empty::last != nullptr; }
''';

class Owner {
  var live: array(Cpp.Empty, 1);
  var none: array(Cpp.Empty, 0);
  var id: i32;
}

fn Use() {
  var x: Owner = {.live = (Cpp.Empty.Empty(),), .none = (), .id = 4};
  Core.Print(Cpp.Here(&x.live[0]));
  x = {.live = (Cpp.Empty.Empty(),), .none = (), .id = 9};
  Core.Print(Cpp.Here(&x.live[0]));
  Core.Print(x.id);
}

fn Run() -> i32 {
  Use();
  Core.Print(Cpp.Active());
  return 0;
}
