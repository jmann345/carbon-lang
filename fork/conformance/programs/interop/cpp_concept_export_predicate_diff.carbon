// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: C++ interop — C++20 concepts <-> named predicates mapping
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 0
// DIFF-CPP: cpp_concept_export_predicate_diff.diff.cpp
//
// Differential runtime oracle for bidirectional C++20 concept interop:
//  - Non-generic Carbon interface exported as C++20 concept (`requires` +
//    concept-constrained overload selection + `static_assert` positive &
//    negative checks)
//  - External `impl` method lookup (`t.Get()`) on exported Carbon class
//  - Generic Carbon interface (`ScaledBy(U: type)`) exported as multi-parameter
//    C++20 concept (`Carbon::ScaledBy<T, int>`)
//  - Named `constraint` combining two interfaces (`Both`)
//  - Structural `template constraint` (`DuckPeek`) satisfied by both a Carbon
//    class and a C++ struct, and rejected on a type lacking `Peek`.

import Core library "io";
import Cpp;

interface HasGet {
  fn Get(self: Self) -> i32;
}

interface HasTag {
  fn Tag(self: Self) -> i32;
}

interface ScaledBy(U: type) {
  fn Scale(self: Self, u: U) -> i32;
}

constraint Both {
  extend HasGet;
  extend HasTag;
}

template constraint DuckPeek {
  fn Peek(self: Self) -> i32;
}

class Full {
  var v: i32;
  var t: i32;

  fn Peek(self: Self) -> i32 {
    return self.v + self.t;
  }
}

impl Full as HasGet {
  fn Get(self: Self) -> i32 {
    return self.v;
  }
}

impl Full as HasTag {
  fn Tag(self: Self) -> i32 {
    return self.t;
  }
}

impl Full as ScaledBy(i32) {
  fn Scale(self: Self, u: i32) -> i32 {
    return self.v * u;
  }
}

class OnlyGet {
  var v: i32;
}

impl OnlyGet as HasGet {
  fn Get(self: Self) -> i32 {
    return self.v;
  }
}

class Plain {
  var v: i32;
}

inline Cpp '''
struct CppDuck {
  int k;
  int Peek() const { return k * 2; }
};

struct CppPlain {
  int k;
};

static_assert(Carbon::HasGet<Carbon::Full>);
static_assert(Carbon::HasGet<Carbon::OnlyGet>);
static_assert(!Carbon::HasGet<Carbon::Plain>);
static_assert(!Carbon::HasGet<int>);

static_assert(Carbon::Both<Carbon::Full>);
static_assert(!Carbon::Both<Carbon::OnlyGet>);
static_assert(!Carbon::Both<Carbon::Plain>);

static_assert(Carbon::ScaledBy<Carbon::Full, int>);
static_assert(!Carbon::ScaledBy<Carbon::Full, bool>);
static_assert(!Carbon::ScaledBy<Carbon::OnlyGet, int>);

static_assert(Carbon::DuckPeek<Carbon::Full>);
static_assert(!Carbon::DuckPeek<Carbon::Plain>);
static_assert(Carbon::DuckPeek<CppDuck>);
static_assert(!Carbon::DuckPeek<CppPlain>);

template <Carbon::HasGet T>
int PickGet(T t) {
  return t.Get();
}

template <typename T>
int PickGet(T) {
  return -1;
}

template <typename T>
  requires Carbon::Both<T>
int CombineBoth(T t) {
  return t.Get() * 10 + t.Tag();
}

template <typename T>
int CombineBoth(T) {
  return -2;
}

template <typename T, typename U>
  requires Carbon::ScaledBy<T, U>
int ApplyScale(T t, U u) {
  return t.Scale(u);
}

template <typename T, typename U>
int ApplyScale(T, U) {
  return -3;
}

template <Carbon::DuckPeek T>
int ReadPeek(T t) {
  return t.Peek();
}

template <typename T>
int ReadPeek(T) {
  return -4;
}

int RunAll() {
  Carbon::Full full;
  full.v = 7;
  full.t = 3;
  Carbon::OnlyGet only;
  only.v = 11;
  Carbon::Plain plain;
  plain.v = 99;
  CppDuck duck{25};
  CppPlain cplain{25};

  int s1 = PickGet(full) + PickGet(only) + PickGet(plain) + PickGet(42);
  int s2 = CombineBoth(full) + CombineBoth(only) + CombineBoth(plain);
  int s3 = ApplyScale(full, 4) + ApplyScale(full, true) + ApplyScale(only, 4);
  int s4 = ReadPeek(full) + ReadPeek(plain) + ReadPeek(duck) + ReadPeek(cplain);
  return s1 * 1000 + s2 * 100 + s3 * 10 + s4;
}
''';

fn Run() -> i32 {
  var full: Full = {.v = 7, .t = 3};
  var only: OnlyGet = {.v = 11};
  var plain: Plain = {.v = 99};
  Core.Print(Cpp.PickGet(full));
  Core.Print(Cpp.PickGet(only));
  Core.Print(Cpp.PickGet(plain));
  Core.Print(Cpp.CombineBoth(full));
  Core.Print(Cpp.CombineBoth(only));
  Core.Print(Cpp.ApplyScale(full, 4));
  Core.Print(Cpp.RunAll());
  return 0;
}
