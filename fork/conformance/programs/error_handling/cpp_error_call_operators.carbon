// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// KNOWN-FAIL: COMPILE-FAIL `?` on an overloaded C++ operator does not ask for its error: the operand is reported as an i32 without Core.Try
// EXPECT-STDOUT:
//   11
//   -1
//   -10
//   -1
//   20
//   -1
//
// An overloaded C++ operator is a call of a C++ function that may throw, so `?`
// on it asks for the error: a binary one, a unary one and a subscript.

import Core library "io";
import Cpp;

inline Cpp '''c++
struct Number {
  int k;
  Number(int k) : k(k) {}
  int operator+(int n) const { if (n < 0) throw 1; return k + n; }
  int operator-() const { if (k < 0) throw 1; return -k; }
  int operator[](int n) const { if (n < 0) throw 1; return k * n; }
};
''';

alias Try = Core.Result(i32, Cpp.Exception);
fn Add(p: Cpp.Number*, n: i32) -> Try { return .Success((*p + n)?); }
fn Neg(p: Cpp.Number*) -> Try { return .Success((-*p)?); }
fn At(p: Cpp.Number*, n: i32) -> Try { return .Success((*p)[n]?); }
fn Show(r: Try) { if (let .Success(v: i32) = r) { Core.Print(v); } else { Core.Print(-1); } }

fn Run() -> i32 {
  var a: Cpp.Number = Cpp.Number.Number(10);
  var b: Cpp.Number = Cpp.Number.Number(-10);
  Show(Add(&a, 1)); Show(Add(&a, -1)); Show(Neg(&a)); Show(Neg(&b));
  Show(At(&a, 2)); Show(At(&a, -2));
  return 0;
}
