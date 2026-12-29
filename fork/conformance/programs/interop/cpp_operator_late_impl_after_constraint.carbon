// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// KNOWN-FAIL: OUTPUT-MISMATCH impl lookup keeps the C++ operator that it found for the constraint in Before
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   2
//   2
//
// Before converts the operand to Num. Below the impl for Other, Carbon uses
// that one, as C++ does, also if a constraint asked for the operator above it.

import Core library "io";
import Cpp inline '''c++
struct Num { int n; };
struct Other {
  int n;
  operator Num() const { return Num{n}; }
};
inline Other MakeOther() { return Other{1}; }
''';

class X { var v: i32; }

impl X as Core.AddWith(Cpp.Num) where .Result = i32 {
  fn Op(self, unused other: Cpp.Num) -> i32 { return 1; }
}

fn Add[T: Core.AddWith(Cpp.Other) where .Result = i32]
    (x: T, o: Cpp.Other) -> i32 {
  return x + o;
}

fn Before(x: X, o: Cpp.Other) -> i32 { return Add(x, o); }

impl X as Core.AddWith(Cpp.Other) where .Result = i32 {
  fn Op(self, unused other: Cpp.Other) -> i32 { return 2; }
}

fn After(x: X, o: Cpp.Other) -> i32 { return x + o; }
fn AfterConstraint(x: X, o: Cpp.Other) -> i32 { return Add(x, o); }

inline Cpp '''c++
inline int AfterInCpp(const Carbon::X& x, const Other& o) { return x + o; }
''';

fn Run() -> i32 {
  let x: X = {.v = 1};
  let o: Cpp.Other = Cpp.MakeOther();
  Core.Print(Before(x, o));
  Core.Print(After(x, o));
  Core.Print(AfterConstraint(x, o));
  Core.Print(Cpp.AfterInCpp(x, o));
  return 0;
}
