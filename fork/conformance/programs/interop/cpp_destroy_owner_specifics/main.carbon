// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   202
//   101
//   0
//   101
//   202
//
// Only the third owner is trivial. The first two have the same layout
// and different destroy operations. Both callers use both operations,
// in opposite orders of construction.

import Core library "io";
import library "library";
import Cpp;

inline Cpp '''c++
inline int Traits() {
  return 100 * __is_trivially_destructible(decltype(Carbon::MakeFirst())) +
         10 * __is_trivially_destructible(decltype(Carbon::MakeSecond())) +
         __is_trivially_destructible(decltype(Carbon::MakePlain()));
}
inline void UseThere() {
  auto second = Carbon::MakeSecond();
  auto first = Carbon::MakeFirst();
}
''';

fn Run() {
  Core.Print(Cpp.Traits());
  UseFromLibrary();
  Core.Print(0);
  Cpp.UseThere();
}
