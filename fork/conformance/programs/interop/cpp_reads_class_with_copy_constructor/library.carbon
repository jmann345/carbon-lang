// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "library";

import Cpp;

class Point { var x: i32; }

// The functions are copy constructors in C++, with default arguments.
class Counted {
  var n: i32;
  fn Counted(ref other: Self, step: i32 = 100) -> Self {
    return {.n = other.n + step};
  }
}
class WithPoint {
  var n: i32;
  fn WithPoint(ref other: Self, var step: Point = {.x = 100}) -> Self {
    return {.n = other.n + step.x};
  }
}

class Holder { var counted: Counted; var with_point: WithPoint; }

inline Cpp '''c++
inline int GetInLibrary(const Carbon::Holder& h) {
  return h.counted.n + h.with_point.n;
}
''';

fn Get(h: Holder) -> i32 { return Cpp.GetInLibrary(h); }
