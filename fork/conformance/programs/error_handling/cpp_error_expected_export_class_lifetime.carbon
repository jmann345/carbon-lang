// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// KNOWN-FAIL: COMPILE-FAIL a C++ class with its own copy constructor and destructor is rejected as the value or the error of a `Core.Result`
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   102
//   0
//
// A Carbon function returns a `Core.Result` whose value and error have a class type
// with its own copy constructor and destructor. C++ gets the object by its own
// operations and every object is destroyed once.

import Core library "io";
import Cpp inline '''c++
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
inline Tracked MakeTracked(int n) { return Tracked(n); }
''';

alias R = Core.Result(Cpp.Tracked, Cpp.Tracked);
fn Make(n: i32) -> R {
  if (n < 0) { return R.Failure(Cpp.MakeTracked(-n)); }
  return R.Success(Cpp.MakeTracked(n));
}

inline Cpp '''
#include <carbon/expected.h>
inline int Call(int n) {
  Carbon::expected<Tracked, Tracked> r = Carbon::Make(n);
  return r ? r.value().id : 100 + r.error().id;
}
''';

fn Use() {
  Core.Print(Cpp.Call(3));
  Core.Print(Cpp.Call(-2));
}
fn Run() -> i32 {
  Use();
  Core.Print(Cpp.Wrong());
  return 0;
}
