// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   1
//   1
//   1
//   1
//   0
//   1
//   1
//   -1
//
// A bool, a char, an enum with a negative enumerator, a float and a double
// arrive exactly: C++ compares the value that Carbon gives back. -0.0 and 0.1
// show a conversion on the way.

import Core library "io";
import Cpp inline '''c++
#include <cmath>
enum class Mood : signed char { Good = 1, Bad = -7 };
inline void Check(bool fail) { if (fail) throw 1; }
inline bool Yes(bool f) { Check(f); return true; }
inline char Letter(bool f) { Check(f); return 'z'; }
inline Mood Ask(bool f) { Check(f); return Mood::Bad; }
inline float Zero(bool f) { Check(f); return -0.0f; }
inline double Tenth(bool f) { Check(f); return 0.1; }
inline int Same(bool b) { return b == true; }
inline int Same(char c) { return c == 'z'; }
inline int Same(Mood m) { return m == Mood::Bad; }
inline int Same(float x) { return x == 0 && std::signbit(x); }
inline int Same(double x) { return x == 0.1; }
''';

// The call with the number "bad" throws.
fn All(bad: i32) -> Core.Result((), Cpp.Exception) {
  Core.Print(Cpp.Same(Cpp.Yes(bad == 1)?));
  Core.Print(Cpp.Same(Cpp.Letter(bad == 2)?));
  Core.Print(Cpp.Same(Cpp.Ask(bad == 3)?));
  Core.Print(Cpp.Same(Cpp.Zero(bad == 4)?));
  Core.Print(Cpp.Same(Cpp.Tenth(bad == 5)?));
  return Core.Result((), Cpp.Exception).Success(());
}
fn Report(n: i32) {
  match (All(n)) {
    case .Success(unused v: ()) => { Core.Print(0); }
    case .Failure(unused e: Cpp.Exception) => { Core.Print(-1); }
  }
}
fn Run() -> i32 {
  Report(0);
  Report(3);
  return 0;
}
