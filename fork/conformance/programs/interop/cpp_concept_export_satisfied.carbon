// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: C++ interop — C++20 concepts <-> named predicates mapping
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   0
//   0
//   1
//
// The export direction's first slice: a Carbon interface is a C++20 concept.
// C++ code tests `Carbon::HasGet<T>` in a `requires` clause, which picks one
// of two overloads of `Score`: a class with `impl ... as HasGet` scores 1, and
// a class without one or a C++ `int` scores 0. An alias of `HasGet & HasSet`
// is satisfied only by a class that implements both.
// C++ can call `t.Get()` only for an `extend impl`
// (`interop/cpp_concept_export_predicate.carbon`); these classes use separately
// declared impls, so C++ only tests the concept here.

import Core library "io";
import Cpp;

interface HasGet {
  fn Get(self: Self) -> i32;
}

interface HasSet {
  fn Set(ref self: Self, v: i32);
}

alias GetAndSet = HasGet & HasSet;

class Val {
  var v: i32;
}
impl Val as HasGet {
  fn Get(self: Self) -> i32 { return self.v; }
}
impl Val as HasSet {
  fn Set(ref self: Self, v: i32) { self.v = v; }
}

class GetOnly {
  var v: i32;
}
impl GetOnly as HasGet {
  fn Get(self: Self) -> i32 { return self.v; }
}

class NoImpl {
  var v: i32;
}

inline Cpp '''
template <typename T> requires Carbon::HasGet<T> int Score() { return 1; }
template <typename T> int Score() { return 0; }
inline int ScoreVal() { return Score<Carbon::Val>(); }
inline int ScoreNoImpl() { return Score<Carbon::NoImpl>(); }
inline int ScoreInt() { return Score<int>(); }
inline int BothCount() {
  return (Carbon::GetAndSet<Carbon::Val> ? 1 : 0) +
         (Carbon::GetAndSet<Carbon::GetOnly> ? 1 : 0);
}
''';

fn Run() -> i32 {
  Core.Print(Cpp.ScoreVal());
  Core.Print(Cpp.ScoreNoImpl());
  Core.Print(Cpp.ScoreInt());
  Core.Print(Cpp.BothCount());
  return 0;
}
