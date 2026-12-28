// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// COMPILE-ARGS: --clang-arg=-std=c++23
// KNOWN-FAIL: COMPILE-FAIL `match` on the result of a C++ function that returns an expected is rejected: the expected is an ordinary C++ class in Carbon, not a `Core.Result`
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   102
//   0
//
// Value and error of a `std::expected` have the same class type, with its own copy
// constructor and destructor. The object reaches Carbon by its own operations, and
// every object is destroyed once: at the end none is alive, and none was moved byte
// by byte. How many copies are made is not specified.

import Core library "io";
import Cpp inline '''c++
#include <expected>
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
inline std::expected<Tracked, Tracked> Make(int n) {
  if (n < 0) return std::unexpected(Tracked(-n));
  return Tracked(n);
}
''';

fn Show(n: i32) {
  match (Cpp.Make(n)) {
    case .Success(v: Cpp.Tracked) => { Core.Print(v.id); }
    case .Failure(e: Cpp.Tracked) => { Core.Print(100 + e.id); }
  }
}
fn Use() {
  Show(3);
  Show(-2);
}
fn Run() -> i32 {
  Use();
  Core.Print(Cpp.Wrong());
  return 0;
}
