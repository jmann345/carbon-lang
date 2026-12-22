// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes when a lambda or a function of a block is passed to C++
// EXPECT-EXIT: 17
//
// C++ calls a lambda and a function that is declared inside a function, as it
// calls one at file scope: all are function definitions
// (docs/design/functions.md, "Function and lambda definitions").

import Cpp library "<algorithm>";
import Cpp library "<vector>";
import Cpp inline '''c++
inline int Apply(int (*f)(int), int n) { return f(n); }
''';

fn Run() -> i32 {
  var v: Cpp.std.vector(i32);
  v.push_back(3);
  v.push_back(9);
  Cpp.std.sort(v.begin(), v.end(),
               fn (a: i32, b: i32) -> bool { return a > b; });
  fn Double(n: i32) -> i32 { return n * 2; }
  return v[0] + Cpp.Apply(Double, 4);
}
