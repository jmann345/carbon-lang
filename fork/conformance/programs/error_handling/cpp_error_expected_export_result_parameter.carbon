// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   6
//   107
//
// C++ calls Carbon functions that take a `Core.Result` by value and by pointer, and
// passes a `Carbon::expected`. An error gives 100 + error,
// and both ways must give the same.

import Core library "io";
import Cpp;

fn Read(r: Core.Result(i32, i32)) -> i32 {
  if (let .Success(v: i32) = r) { return v; }
  if (let .Failure(e: i32) = r) { return 100 + e; }
  return -1;
}
fn ReadPointer(p: Core.Result(i32, i32)*) -> i32 { return Read(*p); }

inline Cpp '''
#include <carbon/expected.h>
inline int Call(int n) {
  Carbon::expected<int, int> x = n;
  if (n < 0) x = Carbon::unexpected<int>(-n);
  int value = Carbon::Read(x);
  return Carbon::ReadPointer(&x) == value ? value : -2;
}
''';

fn Run() -> i32 {
  Core.Print(Cpp.Call(6));
  Core.Print(Cpp.Call(-7));
  return 0;
}
