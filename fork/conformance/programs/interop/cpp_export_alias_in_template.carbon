// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   4
//   4
//   0
//   4
//   6
//
// What an alias names can depend on a template parameter. Where that is
// something in C++, C++ code finds it, here in the base class. Where it is
// something that C++ can't have, C++ doesn't find the member of the base class.

import Core library "io";
import Cpp;

inline Cpp '''c++
struct Shape {
  int v = 4;
  int Get() const { return v; }
  enum Color { Red = 6 };
};
''';

interface Generic(T: type) { fn Get(self: Self) -> T; }
class Holder { alias Get = Generic; }

base class Wrap(template T: type) {
  extend base: Cpp.Shape;
  alias Get = T.Get;
}

class Names(template T: type) {
  alias Get = T.Get;
  alias Red = T.Red;
}

base class Plain {
  extend base: Cpp.Shape;
  alias Get = Names(Cpp.Shape).Get;
  alias Red = Names(Cpp.Shape).Red;
}

inline Cpp '''c++
template <typename T>
int Call(const T& t) {
  if constexpr (requires { t.Get(); }) { return t.Get(); }
  return 0;
}
int CallWrap(const Carbon::Wrap<Shape>& w) { return Call(w); }
int CallMissing(const Carbon::Wrap<Carbon::Holder>& w) { return Call(w); }
int CallPlain(const Carbon::Plain& p) { return Call(p); }
int GetRed() { return Carbon::Plain::Red; }
''';

fn Run() -> i32 {
  var wrap: Wrap(Cpp.Shape) = {.base = Cpp.Shape.Shape()};
  var missing: Wrap(Holder) = {.base = Cpp.Shape.Shape()};
  var plain: Plain = {.base = Cpp.Shape.Shape()};
  Core.Print(plain.Get());
  Core.Print(Cpp.CallWrap(wrap));
  Core.Print(Cpp.CallMissing(missing));
  Core.Print(Cpp.CallPlain(plain));
  Core.Print(Cpp.GetRed());
  return 0;
}
