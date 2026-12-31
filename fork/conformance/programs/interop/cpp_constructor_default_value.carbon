// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   4
//   12
//   52
//   20
//   3
//   3
//
// C++ makes objects with Carbon constructors that have default values
// (docs/design/functions_overloading.md, D-OV-4).

import Core library "io";
import Cpp;

class Counter {
  var n: i32;
  fn Counter(n: i32 = 3) -> Self { return {.n = n}; }
}
class Size {
  var area: i32;
  fn Size(width: i32, height: i32 = 2) -> Self {
    return {.area = width * 10 + height};
  }
}
class AllDefault {
  var n: i32;
  fn AllDefault(n: i32 = 3) -> Self { return {.n = n}; }
}
class Scaled {
  var n: i32;
  fn Scaled(n: i32, factor: i32 = 10) -> Self {
    return {.n = n * factor};
  }
}

inline Cpp '''c++
inline Carbon::Counter Four() { return Carbon::Counter(4); }
inline Carbon::Size LeaveOut() { return Carbon::Size(1); }
inline Carbon::Size PassAll() { return Carbon::Size(4, 12); }
inline Carbon::AllDefault NoArgument() {
  Carbon::AllDefault object;
  return object;
}
inline Carbon::AllDefault Braces() { return Carbon::AllDefault{}; }
inline Carbon::Scaled MakeScaled() {
  Carbon::Scaled scaled(2);
  return scaled;
}
''';

fn Run() {
  Core.Print(Cpp.Four().n);
  Core.Print(Cpp.LeaveOut().area);
  Core.Print(Cpp.PassAll().area);
  Core.Print(Cpp.MakeScaled().n);
  Core.Print(Cpp.NoArgument().n);
  Core.Print(Cpp.Braces().n);
}
