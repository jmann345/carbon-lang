// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// KNOWN-FAIL: RUN-FAIL the temporaries that the by-value parameters were copied from still exist when std::terminate runs
// EXPECT-EXIT: 0
//
// A call that throws and did not ask destroys the C++ objects that it was given
// by value before std::terminate runs. The handler exits with the number of
// objects that are left, and Run returns 7 if the call came back.

import Core library "io";
import Cpp;

inline Cpp '''c++
#include <cstdlib>
#include <exception>

struct Obj {
  static inline int alive = 0;
  Obj() { ++alive; }
  Obj(const Obj&) { ++alive; }
  ~Obj() { --alive; }
};
inline void Arm() { std::set_terminate([] { std::_Exit(Obj::alive); }); }
inline int Two(Obj, Obj) { throw 1; }
''';

fn Run() -> i32 {
  Cpp.Arm();
  Cpp.Two(Cpp.Obj.Obj(), Cpp.Obj.Obj());
  return 7;
}
