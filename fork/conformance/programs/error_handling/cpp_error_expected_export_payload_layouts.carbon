// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   107
//   16
//   7
//   99
//   16
//   5
//   107
//   32
//
// Carbon writes a `Core.Result` and C++ reads it as a `Carbon::expected`, for values
// and errors of different size and alignment. Each group prints the value, 100 +
// error (large numbers divided by 2^32, 2.5 doubled), and the size: the
// discriminant padded to the alignment, then the larger payload.

import Core library "io";
import Cpp;

fn Wide(n: i32) -> Core.Result(i64, i8) {
  if (n < 0) { return Core.Result(i64, i8).Failure(7); }
  return Core.Result(i64, i8).Success(4294967296);
}
fn Narrow(n: i32) -> Core.Result(i8, i64) {
  if (n < 0) { return Core.Result(i8, i64).Failure(-4294967296); }
  return Core.Result(i8, i64).Success(7);
}
fn Aligned(n: i32) -> Core.Result(f128, i8) {
  if (n < 0) { return Core.Result(f128, i8).Failure(7); }
  return Core.Result(f128, i8).Success(2.5);
}

inline Cpp '''
#include <carbon/expected.h>
extern "C" int printf(const char*, ...);
template <typename R>
void Show(R good, R bad, double value_scale, long error_divisor) {
  int value = good ? static_cast<int>(good.value() * value_scale) : -1;
  int error = bad ? -1 : static_cast<int>(100 + bad.error() / error_divisor);
  printf("%d\\n%d\\n%d\\n", value, error, static_cast<int>(sizeof(R)));
}
inline void ShowAll() {
  Show(Carbon::Wide(1), Carbon::Wide(-1), 1 / 4294967296.0, 1);
  Show(Carbon::Narrow(1), Carbon::Narrow(-1), 1, 4294967296);
  Show(Carbon::Aligned(1), Carbon::Aligned(-1), 2, 1);
}
''';

fn Run() -> i32 {
  Cpp.ShowAll();
  return 0;
}
