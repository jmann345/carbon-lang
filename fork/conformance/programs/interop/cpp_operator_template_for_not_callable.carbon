// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   109
//   -10
//   210
//   311
//
// C++ code has operator templates for the types of an `impl` that C++ can't
// call. They are for exactly these types, too, so C++ calls them.

import Core library "io";
import Cpp;

class Feet { var v: i32; }

class Meters { var v: i32; }
impl Meters as Core.AddWith(Feet) where .Result = (i32, i32) {
  fn Op(self, f: Feet) -> (i32, i32) { return (self.v, f.v); }
}
// Only declared above the C++ code.
impl Meters as Core.SubWith(Feet) where .Result = i32;
impl Meters as Core.Negate where .Result = (i32, i32) {
  fn Op(self) -> (i32, i32) { return (self.v, 1); }
}

class Miles { var v: i32; }
impl Miles as Core.AddWith(Feet) where .Result = (i32, i32) {
  fn Op(self, f: Feet) -> (i32, i32) { return (self.v, f.v); }
}

class Yards { var v: i32; }
impl Yards as Core.AddWith(Feet) where .Result = (i32, i32) {
  fn Op(self, f: Feet) -> (i32, i32) { return (self.v, f.v); }
}

inline Cpp '''c++
template <class T> inline constexpr bool is_unit = false;
template <> inline constexpr bool is_unit<Carbon::Meters> = true;
template <> inline constexpr bool is_unit<Carbon::Feet> = true;

template <class T, class U> requires (is_unit<T> && is_unit<U>)
int operator+(const T& t, const U& u) { return t.v + u.v; }
template <class T, class U> requires (is_unit<T> && is_unit<U>)
int operator-(const T& t, const U& u) { return 100 + t.v - u.v; }
template <class T> requires is_unit<T>
int operator-(const T& t) { return -t.v; }

inline int Add(const Carbon::Meters& a, const Carbon::Feet& b) { return a + b; }
inline int Subtract(const Carbon::Meters& a, const Carbon::Feet& b) {
  return a - b;
}
inline int Negate(const Carbon::Meters& a) { return -a; }

namespace by_value {
template <class T, class U> int operator+(T t, U) { return 200 + t.v; }
inline int Add(const Carbon::Miles& a, const Carbon::Feet& b) { return a + b; }
}  // namespace by_value

namespace any_type {
template <class T, class U>
int operator+(const T& t, const U& u) { return 300 + t.v + u.v; }
inline int Add(const Carbon::Yards& a, const Carbon::Feet& b) { return a + b; }
}  // namespace any_type
''';

impl Meters as Core.SubWith(Feet) where .Result = i32 {
  fn Op(self, f: Feet) -> i32 { return self.v - f.v; }
}

fn Run() -> i32 {
  let meters: Meters = {.v = 10};
  let feet: Feet = {.v = 1};
  Core.Print(Cpp.Add(meters, feet));
  Core.Print(Cpp.Subtract(meters, feet));
  Core.Print(Cpp.Negate(meters));
  let miles: Miles = {.v = 10};
  Core.Print(Cpp.by_value.Add(miles, feet));
  let yards: Yards = {.v = 10};
  Core.Print(Cpp.any_type.Add(yards, feet));
  return 0;
}
