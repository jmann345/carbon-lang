// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "rows";

import Core library "io";
import Cpp inline '''c++
struct alignas(64) A64 { int n; };
inline int Off(int* _Nonnull p) {
  return static_cast<int>(reinterpret_cast<__UINTPTR_TYPE__>(p) % 64);
}
''';

class Row(T: type) {
  var first: i32;
  var gap: array(T, 0);
  var last: i32;

  eval fn Last(ref self) -> i32* { return &self.last; }
}

alias Shared = ({.first = 1, .gap = (), .last = 2} as Row(Cpp.A64)).Last();

fn Check(p: i32*) {
  Core.Print(Cpp.Off(p));
  Core.Print(*p);
}
