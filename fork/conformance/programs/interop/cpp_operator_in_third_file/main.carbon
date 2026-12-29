// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   111
//   211
//   12
//   1001
//   1011
//   42
//   4
//   311
//
// This is neither the file of X nor that of Own, whose file has the operators.

import library "x";
import library "own";
import Core library "io";
import Cpp;

inline Cpp '''c++
using Carbon::Own;
using Carbon::X;

inline int Add(const X& x, const Own& own) { return x + own; }

inline int AddPointer(X x, Own own) { return x + &own; }

inline int AddAssign(X x, const Own& own) {
  x += own;
  x += own;
  return x.v;
}

inline int Compare(const X& x) {
  Own same;
  same.n = x.v;
  Own other;
  other.n = x.v + 1;
  return 1000 * (x == same) + 100 * (x == other) + 10 * (x != same) +
         (x != other);
}

// The operand is no Own, so this uses the operator of X itself.
struct Both {
  operator Own() const;
  operator int() const { return 1; }
};
inline int AddConverted(const X& x) { return x + Both(); }

// C++ prefers its own operators.
inline int operator-(const X&, const Own&) { return 42; }
inline int Subtract(const X& x, const Own& own) { return x - own; }

template <class T, class U>
concept CanAdd = requires(const T& t, const U& u) { t + u; };
template <class T, class U>
concept CanAddAssign = requires(T& t, const U& u) { t += u; };
template <class T, class U>
concept CanCompare = requires(const T& t, const U& u) { t == u; };

inline int Concepts() {
  return 4 * (CanAdd<X, Own> && CanAdd<X, Own*> && CanAddAssign<X, Own>) +
         2 * CanAddAssign<const X, Own> + CanCompare<Own, X>;
}
''';

// C++ asked for the `+` of X above, and didn't know Late then.
inline Cpp '''c++
inline int AddLate(const X& x, const Carbon::Late& late) {
  return (x + late).n;
}
''';

fn Run() -> i32 {
  let x: X = {.v = 10};
  let own: Own = {.n = 1};
  Core.Print(Cpp.Add(x, own));
  Core.Print(Cpp.AddPointer(x, own));
  Core.Print(Cpp.AddAssign(x, own));
  Core.Print(Cpp.Compare(x));
  Core.Print(Cpp.AddConverted(x));
  Core.Print(Cpp.Subtract(x, own));
  Core.Print(Cpp.Concepts());
  Core.Print(Cpp.AddLate(x, {.n = 1}));
  return 0;
}
