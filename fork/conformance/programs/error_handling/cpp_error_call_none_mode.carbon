// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// COMPILE-ARGS: --cpp-exceptions=none
// EXPECT-STDOUT:
//   3
//   12
//   6
//   0
//
// With exceptions off, calls are not wrapped. Their arguments are still
// destroyed once: of a function, a C++ function that calls Carbon back, and an
// operator. A library that was built with exceptions can still throw, as
// std::stoi does in the last call. That ends in std::terminate, whose handler
// exits with 0.

import Core library "io";
import Cpp;

fn Back(n: i32) -> i32;

inline Cpp '''c++
#include <cstdio>
#include <cstdlib>
#include <exception>
#include <string>

struct Obj {
  static inline int alive = 0;
  int id;
  Obj(int i) : id(i) { ++alive; }
  Obj(const Obj& o) : id(o.id) { ++alive; }
  ~Obj() { --alive; id = -999; }
};
inline int Alive() { return Obj::alive; }
inline int Two(Obj a, Obj b) { return a.id + b.id; }
struct Class { int operator+(Obj a) const { return a.id; } };
inline int Callback(Obj a) { return a.id + Carbon::Back(a.id); }
inline int Parse() { return std::stoi(std::string("x")); }
inline void Arm() { std::set_terminate([] { std::fflush(stdout); std::_Exit(0); }); }
''';

fn Back(n: i32) -> i32 { return Cpp.Two(Cpp.Obj.Obj(n), Cpp.Obj.Obj(n)); }

fn Run() -> i32 {
  var c: Cpp.Class = Cpp.Class.Class();
  Core.Print(Cpp.Two(Cpp.Obj.Obj(1), Cpp.Obj.Obj(2)));
  Core.Print(Cpp.Callback(Cpp.Obj.Obj(4)));
  Core.Print(c + Cpp.Obj.Obj(6)); Core.Print(Cpp.Alive());
  Cpp.Arm(); Cpp.Parse();
  return 7;
}
