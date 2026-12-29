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
//   411
//   22
//   500
//   500
//
// C++ code has operator templates for the types of an `impl` that C++ can't
// call. They are for exactly these types, too, so C++ calls them. It doesn't
// matter whether their parameters are values or references. The same is so for
// an expression in Carbon.

import Core library "io";
import Cpp inline '''c++
struct Num { int n; operator int() const { return n; } };
inline Num MakeNum() { return {5}; }
template <class T, class U> requires __is_same(U, Num)
int operator-(T&, const U&) { return 500; }
''';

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

// Each parameter of these templates is a reference to a type that is deduced.
class Log { var v: i32; }
impl Log as Core.LeftShiftWith(Feet) where .Result = (i32, i32) {
  fn Op(self, f: Feet) -> (i32, i32) { return (self.v, f.v); }
}
impl Log as Core.AddAssignWith(Feet);
impl Log as Core.SubWith(Cpp.Num) where .Result = {.a: i32} {
  fn Op(self, n: Cpp.Num) -> {.a: i32} { return {.a = self.v + n.n}; }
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

template <class Stream, class U>
int operator<<(Stream& s, const U& u) { return 400 + s.v + u.v; }
template <class T, class U>
T&& operator+=(T&& t, U&& u) {
  t.v += 12 * u.v;
  return static_cast<T&&>(t);
}
inline int Shift(const Carbon::Log& a, const Carbon::Feet& b) { return a << b; }
inline void AddTo(Carbon::Log* a, const Carbon::Feet& b) { *a += b; }
''';

impl Meters as Core.SubWith(Feet) where .Result = i32 {
  fn Op(self, f: Feet) -> i32 { return self.v - f.v; }
}
impl Log as Core.AddAssignWith(Feet) {
  fn Op(ref self, unused f: Feet) { self.v = 0; }
}

interface Show { fn Print(self); }
impl i32 as Show { fn Print(self) { Core.Print(self); } }
impl {.a: i32} as Show { fn Print(self) { Core.Print(self.a); } }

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

  var log: Log = {.v = 10};
  Core.Print(Cpp.Shift(log, feet));
  Cpp.AddTo(&log, feet);
  Core.Print(log.v);
  let num: Cpp.Num = Cpp.MakeNum();
  (log - num).(Show.Print)();
  (log - Cpp.MakeNum()).(Show.Print)();
  return 0;
}
