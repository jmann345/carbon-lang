// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   4
//   4
//   6
//   9
//   2
//
// A Carbon alias of something in C++ is another name for that. Where C++ has the
// thing under the same name, in a base class or an enclosing scope, C++ code
// finds it as Carbon code does.

import Core library "io";
import Cpp library "<algorithm>";
import Cpp library "<vector>";

inline Cpp '''c++
using std::max;
using std::vector;
enum Color { Red = 1, Green = 2 };
struct CppBase {
  int v = 4;
  int Get() const { return v; }
};
''';

alias max = Cpp.max;
alias vector = Cpp.vector;
alias Green = Cpp.Green;

base class Derived {
  extend base: Cpp.CppBase;
  alias Get = Cpp.CppBase.Get;
}

inline Cpp '''c++
template <typename T>
int Call(const T& t) {
  if constexpr (requires { t.Get(); }) { return t.Get(); }
  return 0;
}
int CallGet(const Carbon::Derived& d) { return Call(d); }

namespace Carbon {
int Max() {
  vector<int> v = {1, 2, 9};
  return max(v[0], v[2]);
}
int GetGreen() { return Green; }
}  // namespace Carbon
int CallMax() { return Carbon::Max(); }
int CallGetGreen() { return Carbon::GetGreen(); }
''';

fn Run() -> i32 {
  let d: Derived = {.base = Cpp.CppBase.CppBase()};
  Core.Print(d.Get());
  Core.Print(Cpp.CallGet(d));
  Core.Print(max(2 as i32, 6 as i32));
  Core.Print(Cpp.CallMax());
  Core.Print(Cpp.CallGetGreen());
  return 0;
}
