// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// KNOWN-FAIL: COMPILE-FAIL a call that asks for the error supports only a scalar or void result
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   -1
//   0
//   -1
//   0
//   15
//   0
//   0
//
// Every object of a class with its own copy constructor and destructor is
// destroyed once, at its own address: bound with let, held in a var, and
// unused. "?" can copy, so only the balance counts. MakeNamed throws after its
// local variable is constructed in the place of the result (NRVO): C++ destroys
// it, and Carbon must not do it again.

import Core library "io";
import Cpp inline '''c++
struct Tracked {
  static inline int alive = 0, wrong = 0;
  const Tracked* self;
  int id;
  explicit Tracked(int id) : self(this), id(id) { ++alive; }
  Tracked(const Tracked& other) : self(this), id(other.id) { ++alive; }
  ~Tracked() { wrong += self != this; self = nullptr; --alive; }
};
inline int Left() { return 100 * Tracked::wrong + Tracked::alive; }
inline Tracked Make(int n) { if (n < 0) throw 1; return Tracked(n); }
inline Tracked MakeNamed(int n, bool fail) {
  Tracked result(n);
  if (fail) throw 1;
  return result;
}
''';

fn Use(n: i32, fail: bool) -> Core.Result((), Cpp.Exception) {
  let a: Cpp.Tracked = Cpp.Make(n)?;
  var b: Cpp.Tracked = Cpp.MakeNamed(n + 1, fail)?;
  Core.Print(a.id + b.id);
  Cpp.Make(n + 2)?;
  return Core.Result((), Cpp.Exception).Success(());
}
fn Report(n: i32, fail: bool) {
  match (Use(n, fail)) {
    case .Success(unused v: ()) => { Core.Print(0); }
    case .Failure(unused e: Cpp.Exception) => { Core.Print(-1); }
  }
  Core.Print(Cpp.Left());
}
fn Run() -> i32 {
  Report(-7, false);
  Report(7, true);
  Report(7, false);
  return 0;
}
