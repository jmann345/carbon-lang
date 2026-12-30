// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   1
//   1
//
// On the target ABI an empty class takes one byte. A destructor-free
// class keeps the traits of its C++ counterpart. Check two specializations
// whose type arguments have different sizes.

import Core library "io";
import Cpp;

class Plain {}
class Box(T: type) {}

inline Cpp '''c++
#include <type_traits>

struct Native {};
using P = Carbon::Plain;
inline int Bytes() { return sizeof(P); }
inline int Traits() {
  return alignof(P) == alignof(Native) &&
         std::is_empty_v<P> && std::is_standard_layout_v<P> &&
         std::is_aggregate_v<P> && std::is_trivially_copyable_v<P>;
}
inline int Specifics() {
  return sizeof(Carbon::Box<int>) == sizeof(Native) &&
         sizeof(Carbon::Box<long>) == sizeof(Native) &&
         std::is_empty_v<Carbon::Box<int>> &&
         std::is_empty_v<Carbon::Box<long>>;
}
''';

fn Run() {
  Core.Print(Cpp.Bytes());
  Core.Print(Cpp.Traits());
  Core.Print(Cpp.Specifics());
}
