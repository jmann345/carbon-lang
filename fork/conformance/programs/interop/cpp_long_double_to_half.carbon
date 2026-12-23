// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: fundamental types (bool, iN, fN)
// KNOWN-FAIL: OUTPUT-MISMATCH C++ code rounds twice when it converts a `long double` to a `_Float16` on x86-64
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2048
//   2050
//
// A `_Float16` near 2049 holds only even numbers, and a conversion rounds to the
// nearest one: 2049 is halfway and goes to 2048, whose last bit is 0, and a
// little more than 2049 goes to 2050. The function of the runtime library goes
// through `float`, which loses the little more. Where `long double` has 64 bits,
// as on arm64 macOS, it can't hold the little more, and 2048 is right.

import Core library "io";
import Cpp inline '''c++
inline double RoundTrip(double base, double tiny) {
  volatile long double x = base;
  x = x + tiny;
  _Float16 y = static_cast<_Float16>(x);
  return static_cast<double>(y);
}
''';

fn Run() -> i32 {
  Core.Print(Cpp.RoundTrip(2049.0, 0.0) unsafe as i32);
  Core.Print(Cpp.RoundTrip(2049.0, 2.842170943040401e-14) unsafe as i32);
  return 0;
}
