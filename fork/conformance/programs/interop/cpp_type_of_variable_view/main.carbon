// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   44111
//   44111
//   93
//   93
//
// For C++, a `const` view of an `i32` variable is a `const int&`, as with
// `const int& view = a;`, and a view of the same type is the variable itself. It
// doesn't matter whether C++ code names the view first, as for `a`, or the
// variable, as for `b`.

import Core library "io";
import Cpp;
import library "variables";

inline Cpp '''c++
template <typename T> constexpr int Digit = 0;
template <> constexpr int Digit<int> = 1;
template <> constexpr int Digit<const int> = 2;
template <> constexpr int Digit<int&> = 3;
template <> constexpr int Digit<const int&> = 4;

inline int TypesViewFirst() {
  int digits = Digit<decltype(Carbon::a_view)>;
  digits = digits * 10 + Digit<decltype((Carbon::a_view))>;
  auto copy = Carbon::a_view;
  digits = digits * 10 + Digit<decltype(copy)>;
  digits = digits * 10 + Digit<decltype(Carbon::a_same)>;
  return digits * 10 + Digit<decltype(Carbon::a)>;
}

inline int TypesVariableFirst() {
  int variable = Digit<decltype(Carbon::b)>;
  int digits = Digit<decltype(Carbon::b_view)>;
  digits = digits * 10 + Digit<decltype((Carbon::b_view))>;
  auto copy = Carbon::b_view;
  digits = digits * 10 + Digit<decltype(copy)>;
  digits = digits * 10 + Digit<decltype(Carbon::b_same)>;
  return digits * 10 + variable;
}

// `reference` refers to the variable, and `copy` doesn't.
inline int ReadA() {
  decltype(Carbon::a_view) reference = Carbon::a_view;
  auto copy = Carbon::a_view;
  Carbon::SetBoth(9);
  int result = reference * 10 + copy;
  Carbon::SetBoth(3);
  return result;
}
inline int ReadB() {
  decltype(Carbon::b_view) reference = Carbon::b_view;
  auto copy = Carbon::b_view;
  Carbon::SetBoth(9);
  int result = reference * 10 + copy;
  Carbon::SetBoth(3);
  return result;
}
''';

fn Run() -> i32 {
  Core.Print(Cpp.TypesViewFirst());
  Core.Print(Cpp.TypesVariableFirst());
  Core.Print(Cpp.ReadA());
  Core.Print(Cpp.ReadB());
  return 0;
}
