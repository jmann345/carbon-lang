// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH C++ sees an empty adapter when its adapted class has a base with a destructor
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   0
//
// An adapter has the representation of its adapted type. The destructor of
// Root(i64) does not remove the data of either the base or the derived class.

import Core library "io";
import Cpp;

abstract class Root(T: type) { var a: T; }
impl Root(i64) as Core.DestroyImpl { fn Op(unused ref self) {} }

class Leaf64 { extend base: Root(i64); var n: i32; }
class Of64 { adapt Leaf64; }

inline Cpp '''c++
inline int Empty64() { return __is_empty(Carbon::Of64); }
''';

fn Run() -> i32 {
  Core.Print(Cpp.Empty64());
  return 0;
}
