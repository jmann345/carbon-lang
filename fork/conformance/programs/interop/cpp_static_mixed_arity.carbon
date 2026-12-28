// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing C++ overload sets
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   12
//   24
//   35
//   12
//
// Both overloads take two explicit arguments. Only the first consumes the
// object. Distinguish the overloads by the position of the bool.

import Core library "io";
import Cpp inline '''c++
struct Counter {
  int n;
  int Shift(bool add, int step) & noexcept {
    n += add ? step : -step;
    return n;
  }
  static int Shift(int step, bool high) noexcept {
    return step + (high ? 30 : 20);
  }
};
inline Counter Start() noexcept { return {10}; }
''';

fn Run() -> i32 {
  var counter: Cpp.Counter = Cpp.Start();
  Core.Print(counter.Shift(true, 2 as i32));
  Core.Print(counter.Shift(4 as i32, false));
  Core.Print(Cpp.Counter.Shift(5 as i32, true));
  Core.Print(counter.n);
  return 0;
}
