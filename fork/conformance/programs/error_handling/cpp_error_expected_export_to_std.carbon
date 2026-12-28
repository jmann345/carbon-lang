// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// COMPILE-ARGS: --cpp-exceptions=none --clang-arg=-std=c++23
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//   103
//   1
//   104
//   1
//
// In C++23 the `Carbon::expected` of an exported Carbon function converts to
// `std::expected` and back, for int and void, with exceptions off too.

import Core library "io";
import Cpp;

fn Int(n: i32) -> Core.Result(i32, i32) {
  if (n < 0) { return Core.Result(i32, i32).Failure(-n); }
  return Core.Result(i32, i32).Success(n);
}
fn Unit(n: i32) -> Core.Result((), i32) {
  if (n < 0) { return Core.Result((), i32).Failure(-n); }
  return Core.Result((), i32).Success(());
}

inline Cpp '''
#include <carbon/expected.h>
#include <expected>
inline int CallWithInt(int n) {
  std::expected<int, int> r = Carbon::Int(n);
  return r ? *r : 100 + r.error();
}
inline int CallUnit(int n) {
  std::expected<void, int> r = Carbon::Unit(n);
  return r ? 1 : 100 + r.error();
}
inline int Back(int n) {
  std::expected<int, int> there = Carbon::Int(n);
  Carbon::expected<int, int> back = there;
  return back == Carbon::Int(n);
}
''';

fn Run() -> i32 {
  Core.Print(Cpp.CallWithInt(5));
  Core.Print(Cpp.CallWithInt(-3));
  Core.Print(Cpp.CallUnit(1));
  Core.Print(Cpp.CallUnit(-4));
  Core.Print(Cpp.Back(-8));
  return 0;
}
