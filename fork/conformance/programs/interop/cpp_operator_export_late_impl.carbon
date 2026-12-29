// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   12
//   2
//   1
//   2
//   4
//   5
//   6
//   7
//   0
//   1
//   1
//   3
//
// C++ code sees each operator `impl` above it, also if it used the operator
// before the `impl`, and so do Carbon expressions with a C++ operand. A function
// template is instantiated at the end of the file, so it sees all of them.

import Core library "io";
import Cpp;

class X { var v: i32; }

inline Cpp '''c++
struct Num { int n; };
struct Other { int n; operator Num() const { return Num{n}; } };
inline Other MakeOther() { return Other{1}; }
template <class T, class U> int Add(const T& t, const U& u) { return t + u; }
''';

// The same operator for another operand.

impl X as Core.AddWith(i32) where .Result = i32 {
  fn Op(self, unused other: i32) -> i32 { return 1; }
}

inline Cpp '''c++
// 1.5 is converted to `int`.
inline int IntOnly(const Carbon::X& x) { return x + 1.5; }
inline int AtEnd(const Carbon::X& x) { return Add(x, 1.5); }
''';

impl X as Core.AddWith(f64) where .Result = i32 {
  fn Op(self, unused other: f64) -> i32 { return 2; }
}

inline Cpp '''c++
inline int IntAndDouble(const Carbon::X& x) { return (x + 1) * 10 + (x + 1.5); }
''';

// A Carbon expression that converts its operand in C++, and a later `impl` for
// what it has.

impl X as Core.MulWith(Cpp.Num) where .Result = i32 {
  fn Op(self, unused other: Cpp.Num) -> i32 { return 1; }
}

fn Converts(x: X, o: Cpp.Other) -> i32 { return x * o; }

impl X as Core.MulWith(Cpp.Other) where .Result = i32 {
  fn Op(self, unused other: Cpp.Other) -> i32 { return 2; }
}

fn NoConversion(x: X, o: Cpp.Other) -> i32 { return x * o; }

// C++ would have the same member for these two, and has the one with no `const`
// operand once that exists.

impl X as Core.DivWith(const Cpp.Num) where .Result = i32 {
  fn Op(self, unused other: const Cpp.Num) -> i32 { return 4; }
}

inline Cpp '''c++
inline int ConstOnly(const Carbon::X& x) { return x / Num{1}; }
''';

impl X as Core.DivWith(Cpp.Num) where .Result = i32 {
  fn Op(self, unused other: Cpp.Num) -> i32 { return 5; }
}

inline Cpp '''c++
inline int ConstAndNot(const Carbon::X& x) { return x / Num{1}; }
''';

// Unary and binary `-` have one name in C++.

impl X as Core.SubWith(X) where .Result = i32 {
  fn Op(self, unused other: X) -> i32 { return 6; }
}

inline Cpp '''c++
inline int Minus(const Carbon::X& x) { return x - x; }
''';

impl X as Core.Negate where .Result = i32 {
  fn Op(self) -> i32 { return 7; }
}

inline Cpp '''c++
inline int Negate(const Carbon::X& x) { return -x; }
''';

// C++20 uses `==` for `!=`, until there is a `!=` for the same operand.

impl X as Core.EqWith(i32) {
  fn Equal(self, other: i32) -> bool { return self.v == other; }
}

inline Cpp '''c++
inline bool NotEqualInt(const Carbon::X& x) { return x != 1; }
''';

impl X as Core.EqWith(X) {
  fn Equal(self, other: X) -> bool { return self.v == other.v; }
  fn NotEqual(self, unused other: X) -> bool { return true; }
}

inline Cpp '''c++
inline bool NotEqualX(const Carbon::X& x) { return x != x; }
inline bool EqualX(const Carbon::X& x) { return x == x; }
''';

// The function of an `impl` can use the operator that it defines.

impl X as Core.ModWith(i32) where .Result = i32 {
  fn Op(self, unused other: i32) -> i32 { return 0; }
}

inline Cpp '''c++
inline int Remainder(const Carbon::X& x) { return x % 1; }
inline Other MakeOtherWith(int n) { return Other{n}; }
''';

impl X as Core.ModWith(Cpp.Num) where .Result = i32 {
  fn Op(self, other: Cpp.Num) -> i32 {
    if (other.n == 0) { return 0; }
    // This converts the operand in C++.
    return 1 + (self % Cpp.MakeOtherWith(other.n - 1));
  }
}

fn Print(b: bool) { Core.Print(if b then 1 else 0); }

fn Run() -> i32 {
  let x: X = {.v = 1};
  let o: Cpp.Other = Cpp.MakeOther();
  Core.Print(Cpp.IntOnly(x));
  Core.Print(Cpp.IntAndDouble(x));
  Core.Print(Cpp.AtEnd(x));
  Core.Print(Converts(x, o));
  Core.Print(NoConversion(x, o));
  Core.Print(Cpp.ConstOnly(x));
  Core.Print(Cpp.ConstAndNot(x));
  Core.Print(Cpp.Minus(x));
  Core.Print(Cpp.Negate(x));
  Print(Cpp.NotEqualInt(x));
  Print(Cpp.NotEqualX(x));
  Print(Cpp.EqualX(x));
  Core.Print(x % Cpp.MakeOtherWith(3));
  return 0;
}
