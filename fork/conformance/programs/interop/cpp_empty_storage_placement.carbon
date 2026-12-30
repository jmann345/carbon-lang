// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   79
//   2
//
// C++ constructs a pair in caller-supplied storage. Two ordinary Tag
// members need separate addresses. Destroying the pair must leave the
// byte just beyond it untouched.

import Core library "io";
import Cpp;

var drops: i32 = 0;

class Tag {
  impl as Core.DestroyImpl {
    fn Op(unused ref self) { drops += 1; }
  }
}

inline Cpp '''c++
#include <cstdint>
#include <new>

struct Pair { Carbon::Tag first, second; };
inline int Place() {
  alignas(Pair) unsigned char storage[sizeof(Pair) + 1] = {};
  storage[sizeof(Pair)] = 79;
  auto* p = ::new (static_cast<void*>(storage)) Pair{};
  auto a = reinterpret_cast<std::uintptr_t>(&p->first);
  auto b = reinterpret_cast<std::uintptr_t>(&p->second);
  p->~Pair();
  return b > a && b - a >= sizeof(Carbon::Tag) ? storage[sizeof(Pair)] : -1;
}
''';

fn Run() {
  Core.Print(Cpp.Place());
  Core.Print(drops);
}
