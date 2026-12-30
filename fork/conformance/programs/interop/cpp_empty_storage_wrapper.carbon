// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   41
//   42
//
// Box owns one byte, even though Tag has no data. Its derived class with
// no additional members stays standard layout. In Number the integer must
// follow the complete Box, aligned to the next four-byte boundary.

import Core library "io";
import Cpp inline '''c++
#include <cstdint>
#include <cstring>
''';

class Tag {}
base class Box { var tag: Tag; }
class Plain { extend base: Box; }
class Number { extend base: Box; var n: i32; }

inline Cpp '''c++
inline int Update(Carbon::Number* p, Carbon::Tag* tag, int* n) {
  if (!__is_empty(Carbon::Tag) || __is_empty(Carbon::Box) ||
      __is_empty(Carbon::Plain) || !__is_standard_layout(Carbon::Plain) ||
      sizeof(Carbon::Tag) != 1 || sizeof(Carbon::Box) != 1 ||
      sizeof(Carbon::Plain) != 1 || sizeof(*p) != 8) return -1;
  auto start = reinterpret_cast<std::uintptr_t>(p);
  if (tag != &p->tag || n != &p->n ||
      reinterpret_cast<std::uintptr_t>(tag) != start ||
      reinterpret_cast<std::uintptr_t>(n) != start + 4) return -2;
  std::memset(tag, 0x55, sizeof(*tag));
  return p->n++;
}
''';

fn Run() {
  var x: Number = {.base = {.tag = {}}, .n = 41};
  Core.Print(Cpp.Update(&x, &x.base.tag, &x.n));
  Core.Print(x.n);
}
