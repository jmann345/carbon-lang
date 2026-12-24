// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: RUN-FAIL C++ marks a `const` variable as read-only, and Carbon initializes it at run time
// EXPECT-EXIT: 0
//
// A `const` variable of Carbon whose initializer runs when the program starts,
// and which C++ code reads.

import Core library "io";
import Cpp;

fn Three() -> i32 { return 3; }

var limit: const i32 = Three();

inline Cpp '''c++
inline int ReadLimit() { return Carbon::limit; }
''';

fn Run() -> i32 {
  if (Cpp.ReadLimit() != 3) {
    return 1;
  }
  return 0;
}
