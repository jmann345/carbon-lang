// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   90
//   34
//   4
//   3
//   5
//   12
//   2
//   1
//   0
//   90
//   34
//   4
//   3
//   5
//   12
//   2
//   1
//
// Each C++ caller runs the owner's destructor and then destroys all fields
// in reverse order. The middle item dies between the two arrays. Each array
// operation runs once and its elements are destroyed only once.

import Core library "io";
import library "library";
import Cpp;

inline Cpp '''c++
#include <type_traits>
static_assert(!std::is_trivially_destructible_v<Carbon::Holder>);
static_assert(std::is_nothrow_destructible_v<Carbon::Holder>);
inline void UseInMain() { Carbon::Holder x = Carbon::Make(); }
''';

fn Run() {
  Use();
  Core.Print(0);
  Cpp.UseInMain();
}
