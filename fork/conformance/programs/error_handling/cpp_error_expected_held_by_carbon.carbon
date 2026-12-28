// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// COMPILE-ARGS: --clang-arg=-std=c++23
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   102
//   1
//   102
//   7
//   1
//   102
//   5
//   0
//
// Carbon holds expected objects with a class value: it copies one, assigns to it,
// passes it to C++ by value, by reference and by pointer, and reads one in a struct,
// a `std::vector` and a `std::optional`. The class's own operations run, and every
// object is destroyed once.

import Core library "io";
import Cpp inline '''c++
#include <expected>
#include <optional>
#include <vector>
// `broken` counts the objects whose bytes were moved without a constructor.
struct Tracked {
  static inline int alive = 0;
  static inline int broken = 0;
  int id;
  Tracked* self;
  explicit Tracked(int i) : id(i), self(this) { ++alive; }
  Tracked(const Tracked& o) : id(o.id), self(this) { ++alive; }
  Tracked& operator=(const Tracked& o) { id = o.id; return *this; }
  ~Tracked() { --alive; if (self != this) ++broken; }
};
inline int Wrong() { return Tracked::alive * 100 + Tracked::broken; }
using X = std::expected<Tracked, int>;
inline X Make(int n) {
  if (n < 0) return std::unexpected(-n);
  return X(std::in_place, n);
}
inline int ByRef(const X& x) { return x ? x->id : 100 + x.error(); }
inline int ByValue(X x) { return ByRef(x); }
inline int ByPointer(const X* x) { return ByRef(*x); }
struct Holder { X x; };
inline Holder InStruct() { return Holder{Make(7)}; }
inline std::vector<X> InVector() { return {Make(1), Make(-2)}; }
inline std::optional<X> InOptional() { return Make(5); }
''';

fn Use() {
  var a: Cpp.X = Cpp.Make(1);
  var b: Cpp.X = a;
  a = Cpp.Make(-2);
  Core.Print(Cpp.ByValue(b));
  Core.Print(Cpp.ByPointer(&a));
  a = b;
  Core.Print(Cpp.ByRef(a));
  Core.Print(Cpp.ByValue(Cpp.Make(-2)));
  var s: Cpp.Holder = Cpp.InStruct();
  Core.Print(Cpp.ByRef(s.x));
  var v: auto = Cpp.InVector();
  Core.Print(Cpp.ByRef(v[0]));
  Core.Print(Cpp.ByRef(v[1]));
  var o: auto = Cpp.InOptional();
  Core.Print(Cpp.ByRef(o.value()));
}
fn Run() -> i32 {
  Use();
  Core.Print(Cpp.Wrong());
  return 0;
}
