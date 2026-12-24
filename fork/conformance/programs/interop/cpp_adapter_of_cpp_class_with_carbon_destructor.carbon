// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH C++ doesn't destroy an adapter of a C++ class that has a `Core.DestroyImpl` in Carbon
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   103
//
// A C++ local variable that a Carbon function returns is destroyed once, also if
// its class adapts a C++ class for which the Carbon program has a destructor.

import Core library "io";
import Cpp;

inline Cpp '''c++
struct Point { int n; };
inline Point MakePoint(int n) { return {n}; }
''';

impl Cpp.Point as Core.DestroyImpl {
  fn Op(ref self) { Core.Print(100 + self.n); }
}
class Adapter { adapt Cpp.Point; }

fn Make(n: i32) -> Adapter { return Cpp.MakePoint(n) as Adapter; }
fn Print(p: Adapter*) { Core.Print((*p as Cpp.Point).n); }

inline Cpp '''c++
inline void MakeAndPrint() {
  Carbon::Adapter adapter = Carbon::Make(3);
  Carbon::Print(&adapter);
}
''';

fn Run() -> i32 {
  Cpp.MakeAndPrint();
  return 0;
}
