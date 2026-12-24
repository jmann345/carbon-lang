// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: C++ interop — importing C++ templates, instantiating on Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   3
//   3
//   7
//   7
//   6
//   6
//   6
//   1
//
// The toolchain makes the functions that let a C++ class implement a Carbon
// interface when the first function of the file needs them. That can be a checked
// generic, whose parameter has nothing to do with them, and every later function
// uses the same ones: another generic, with other parameters, and a function that
// is not generic.

import Core library "io";
import Cpp;

inline Cpp '''c++
struct Number {
  Number(int n) : n(n) {}
  Number(const Number& other) : n(other.n) {}
  int n;
};
inline Number operator+(const Number& a, const Number& b) {
  return Number(a.n + b.n);
}
inline bool operator==(const Number& a, const Number& b) { return a.n == b.n; }
inline bool operator!=(const Number& a, const Number& b) { return a.n != b.n; }

struct Count {
  struct End { int limit; };
  struct Iterator {
    int n;
    int operator*() const { return n; }
    Iterator& operator++() { ++n; return *this; }
    friend bool operator==(Iterator a, End b) { return a.n == b.limit; }
    friend bool operator!=(Iterator a, End b) { return a.n != b.limit; }
  };
  Iterator begin() const { return {1}; }
  End end() const { return {4}; }
};
inline Count MakeCount() { return {}; }
''';

fn Copy[T: Core.Copy & Core.Destroy](x: T) -> T { return x; }
fn CopyFirst[T: type](unused x: T*, number: Cpp.Number*) -> i32 {
  return Copy(*number).n;
}
fn CopySecond[T: type, U: type](unused x: T*, unused y: U*,
                                number: Cpp.Number*) -> i32 {
  return Copy(*number).n;
}
fn CopyThird(number: Cpp.Number*) -> i32 { return Copy(*number).n; }

fn Add[T: Core.AddWith(Cpp.Number) where .Result = Cpp.Number](
    a: T, b: Cpp.Number*) -> Cpp.Number {
  return a + *b;
}
fn AddFirst[T: type](unused x: T*, a: Cpp.Number*, b: Cpp.Number*) -> i32 {
  return Add(*a, b).n;
}
fn AddSecond(a: Cpp.Number*, b: Cpp.Number*) -> i32 { return Add(*a, b).n; }

fn SumFirst[T: type](unused x: T*) -> i32 {
  var count: Cpp.Count = Cpp.MakeCount();
  var sum: i32 = 0;
  for (n: i32 in count) { sum += n; }
  return sum;
}
fn SumSecond() -> i32 {
  var count: Cpp.Count = Cpp.MakeCount();
  var sum: i32 = 0;
  for (n: i32 in count) { sum += n; }
  return sum;
}

fn Equal[T: Core.EqWith(Cpp.Number)](a: T, b: Cpp.Number*) -> bool {
  return a == *b;
}
fn EqualFirst[T: type](unused x: T*, a: Cpp.Number*) -> i32 {
  if (Equal(*a, a)) { return 1; }
  return 0;
}

fn Run() -> i32 {
  var flag: bool = true;
  var three: Cpp.Number = Cpp.Number.Number(3);
  var four: Cpp.Number = Cpp.Number.Number(4);
  Core.Print(CopyFirst(&flag, &three));
  Core.Print(CopySecond(&flag, &three, &three));
  Core.Print(CopyThird(&three));
  Core.Print(AddFirst(&flag, &three, &four));
  Core.Print(AddSecond(&three, &four));
  Core.Print(SumFirst(&flag));
  Core.Print(SumFirst(&three));
  Core.Print(SumSecond());
  Core.Print(EqualFirst(&flag, &three));
  return 0;
}
