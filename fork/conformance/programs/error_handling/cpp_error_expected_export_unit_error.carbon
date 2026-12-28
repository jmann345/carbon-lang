// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// KNOWN-FAIL: COMPILE-FAIL `Core.Result(i32, ())` becomes `Carbon::expected<int, void>`, which `carbon/expected.h` can not instantiate: the errors are inside the header
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   -1
//
// An exported function fails without saying why: `Core.Result(i32, ())`. C++ can ask
// whether there is a value, and read it.

import Core library "io";
import Cpp;

fn Find(n: i32) -> Core.Result(i32, ()) {
  if (n < 0) { return Core.Result(i32, ()).Failure(()); }
  return Core.Result(i32, ()).Success(n);
}

inline Cpp '''
#include <carbon/expected.h>
inline int Call(int n) {
  auto r = Carbon::Find(n);
  return r.has_value() ? r.value() : -1;
}
''';

fn Run() -> i32 {
  Core.Print(Cpp.Call(7));
  Core.Print(Cpp.Call(-2));
  return 0;
}
