// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// COMPILE-ARGS: --clang-arg=-std=c++20
// KNOWN-FAIL: COMPILE-FAIL the compiler rejects field access on an empty C++ aggregate with [[no_unique_address]] members
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   12
//   1
//   12
//   1
//
// Three members of the same empty type use three different initializers.
// The first does nothing. The factory and the constructor record 1 then 2.
// Copying the completed object must leave that trace alone.

import Core library "io";
import Cpp inline '''c++
inline int trace = 0;
struct Tag {
  Tag() = default;
  explicit Tag(int digit) { trace = 10 * trace + digit; }
};
inline Tag MakeTag() {
  trace = 10 * trace + 1;
  return {};
}
struct Holder {
  [[no_unique_address]] Tag quiet{};
  [[no_unique_address]] Tag made = MakeTag();
  [[no_unique_address]] Tag built{2};
};
static_assert(__is_empty(Holder) && __is_aggregate(Holder));
static_assert(__is_trivially_constructible(Tag));
static_assert(__is_trivially_copyable(Holder));

inline Holder Build() { return {}; }
inline int Trace() { return trace; }
inline int Check(const Holder* _Nonnull p, const Tag* _Nonnull a,
                 const Tag* _Nonnull b, const Tag* _Nonnull c) {
  return a == &p->quiet && b == &p->made && c == &p->built &&
         a != b && a != c && b != c;
}
''';

fn Run() {
  var h: Cpp.Holder = Cpp.Build();
  Core.Print(Cpp.Trace());
  Core.Print(Cpp.Check(&h, &h.quiet, &h.made, &h.built));
  var copy: Cpp.Holder = h;
  Core.Print(Cpp.Trace());
  Core.Print(Cpp.Check(&copy, &copy.quiet, &copy.made, &copy.built));
}
