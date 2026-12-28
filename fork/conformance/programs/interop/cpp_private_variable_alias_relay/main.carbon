// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   110
//   211
//   311
//
// The alias passes through a file without C++. The direct write in the
// importer must reach the original object. Both calls to Next use the same
// specialization, so they also share the counter.

import Core library "io";
import Cpp;
import library "relay";

inline Cpp '''c++
template <int* P> [[gnu::noinline]] inline int Next() {
  static int count = 0;
  return 100 * ++count + *P;
}
inline int InMain() {
  ++Carbon::second;
  return Next<&Carbon::second>();
}
''';

fn Run() -> i32 {
  Core.Print(Original());
  Core.Print(Cpp.InMain());
  Core.Print(Original());
  return 0;
}
