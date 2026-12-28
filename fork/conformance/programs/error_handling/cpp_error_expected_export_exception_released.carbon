// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// KNOWN-FAIL: OUTPUT-MISMATCH the exception object in an exported `Core.Result(T, Cpp.Exception)` is never destroyed
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//   1
//   0
//
// C++ gets the exception of a failed Carbon function in a `Carbon::expected` and
// copies the expected. The exception object is alive (1) as long as an owner is,
// and destroyed (0) with the last one.

import Core library "io";
import Cpp;

fn Catching(n: i32) -> Core.Result(i32, Cpp.Exception);

inline Cpp '''
#include <carbon/expected.h>
struct Boom {
  static inline int alive = 0;
  Boom() { ++alive; }
  Boom(const Boom&) { ++alive; }
  ~Boom() { --alive; }
};
inline int Alive() { return Boom::alive; }
inline int Throws(int n) {
  if (n < 0) throw Boom();
  return n;
}
inline int Call(int n) {
  Carbon::expected<int, Carbon::Exception> r = Carbon::Catching(n);
  Carbon::expected<int, Carbon::Exception> copy = r;
  return copy ? copy.value() : Boom::alive;
}
''';

fn Catching(n: i32) -> Core.Result(i32, Cpp.Exception) {
  return Core.Result(i32, Cpp.Exception).Success(Cpp.Throws(n)?);
}
fn Run() -> i32 {
  Core.Print(Cpp.Call(5));
  Core.Print(Cpp.Call(-1));
  Core.Print(Cpp.Alive());
  return 0;
}
