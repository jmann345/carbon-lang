// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   2
//
// C++ must run Loud's constructor once per new enclosing object.
// Its effects survive an extra overlapping member. Copying either
// completed object leaves the count unchanged.

import Core library "io";
import Cpp inline '''c++
inline int made = 0;
struct Loud {
  Loud() { ++made; }
};

struct Holder {
  [[no_unique_address]] Loud loud;
};

struct Wrapper {
  [[no_unique_address]] Holder holder;
};
static_assert(__is_empty(Holder) && __is_aggregate(Holder));
static_assert(__is_empty(Wrapper) && __is_aggregate(Wrapper));
static_assert(!__is_trivially_constructible(Holder));
static_assert(!__is_trivially_constructible(Wrapper));

inline Holder MakeHolder() { return {}; }
inline Wrapper MakeWrapper() { return {}; }
inline int Count() { return made; }
''';

fn Run() {
  var h: Cpp.Holder = Cpp.MakeHolder();
  Core.Print(Cpp.Count());
  var w: Cpp.Wrapper = Cpp.MakeWrapper();
  Core.Print(Cpp.Count());
  var unused pair: (Cpp.Holder, Cpp.Wrapper) = (h, w);
  Core.Print(Cpp.Count());
}
