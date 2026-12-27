// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH C++ sees an empty adapter when the adapted class supplies Core.Copy
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   42
//
// An adapter has the data of its adapted type even if that type provides
// its own copy operation. Initializing the C++ local from the return value
// requires no copy.

import Core library "io";
import Cpp;

class Value {
  var n: i32;
  impl as Core.Copy { fn Op(self) -> Self { return {.n = self.n + 1}; } }
}
class Adapter { adapt Value; }

fn Make() -> Adapter { return ({.n = 42} as Value) as Adapter; }
fn Read(p: Adapter*) -> i32 { return (*p as Value).n; }

inline Cpp '''c++
#include <type_traits>
inline int RoundTrip() {
  if (std::is_empty_v<Carbon::Adapter>) return -1;
  Carbon::Adapter a = Carbon::Make();
  return Carbon::Read(&a);
}
''';

fn Run() -> i32 {
  Core.Print(Cpp.RoundTrip());
  return 0;
}
