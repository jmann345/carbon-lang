// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   7
//   2
//   7
//   2
//   7
//   2
//   7
//   2
//   7
//   2
//   7
//   2
//   7
//
// C++ can write all `sizeof` bytes of an object that is a field: with `memcpy`,
// when it makes an object there, and when a function returns a class in memory.
// So nothing of Carbon can be in the tail padding of a field, a base class or an
// element of a tuple. An initializer runs in the order of the source, so the
// member after the padding can be there before the padding is written.

import Core library "io";
import Cpp inline '''c++
#include <cstring>
#include <memory>
''';

base class Padded {
  var a: i64;
  var b: i64;
  var c: i64;
  var id: i32;
}

class Number { var n: i32; }

class Outer {
  var padded: Padded;
  var number: Number;
}

class Derived {
  extend base: Padded;
  var number: Number;
}

inline Cpp '''c++
// Returns an object with no zero in its padding.
inline auto MakePadded() -> Carbon::Padded {
  Carbon::Padded p;
  std::memset(&p, 0xFF, sizeof(p));
  p.id = 2;
  return p;
}
inline auto MakeNumber() -> Carbon::Number { return {7}; }
inline void WriteBytes(Carbon::Padded* _Nonnull p) {
  Carbon::Padded from = MakePadded();
  std::memcpy(p, &from, sizeof(from));
}
inline void Construct(Carbon::Padded* _Nonnull p) {
  std::construct_at(p, MakePadded());
}
inline void ConstructInPlace(Carbon::Padded* _Nonnull p) {
  new (p) Carbon::Padded(MakePadded());
}
inline void UninitializedCopy(Carbon::Padded* _Nonnull p) {
  Carbon::Padded from = MakePadded();
  std::uninitialized_copy(&from, &from + 1, p);
}
''';

fn Print(padded: Padded, number: Number) {
  Core.Print(padded.id);
  Core.Print(number.n);
}

fn Run() -> i32 {
  var o: Outer = {.number = Cpp.MakeNumber(), .padded = Cpp.MakePadded()};
  Print(o.padded, o.number);
  Cpp.WriteBytes(&o.padded);
  Print(o.padded, o.number);
  Cpp.Construct(&o.padded);
  Print(o.padded, o.number);

  var d: Derived = {.number = Cpp.MakeNumber(), .base = Cpp.MakePadded()};
  Print(d.base, d.number);
  Cpp.ConstructInPlace(&d.base);
  Print(d.base, d.number);

  var t: (Padded, Number) = (Cpp.MakePadded(), Cpp.MakeNumber());
  Cpp.UninitializedCopy(&t.0);
  Print(t.0, t.1);
  var s: {.padded: Padded, .number: Number} =
      {.padded = Cpp.MakePadded(), .number = Cpp.MakeNumber()};
  Cpp.WriteBytes(&s.padded);
  Print(s.padded, s.number);
  return 0;
}
