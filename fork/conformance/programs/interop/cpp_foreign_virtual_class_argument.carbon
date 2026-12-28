// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   347
//   734
//   347
//
// The C++ leaf overrides only Pack. Carbon must pass the class value
// and the following scalar to that override, while a qualified C++ call
// must still use the Carbon body. Leading and trailing digits differ.

import Core library "io";
import Cpp inline '''c++
struct Root { virtual ~Root() {} };
''';

class Digits { var first: i32; var second: i32; }

base class Middle {
  extend base: Cpp.Root;
  virtual fn Pack(unused self, value: Digits, last: i32) -> i32 {
    return 100 * value.first + 10 * value.second + last;
  }
}

inline Cpp '''c++
struct Child : Carbon::Middle {
  int Pack(Carbon::Digits value, int last) const override {
    return 100 * last + 10 * value.first + value.second;
  }
};
inline Carbon::Middle* _Nonnull GetChild() {
  static Child child;
  return &child;
}
inline int Qualified(const Carbon::Middle* _Nonnull x) {
  using Base = Carbon::Middle;
  Carbon::Digits value{};
  value.first = 3;
  value.second = 4;
  return x->Base::Pack(value, 7);
}
''';

fn Read(p: Middle*) -> i32 {
  return p->Pack({.first = 3, .second = 4}, 7);
}

fn Run() {
  var parent: Middle = {.base = Cpp.Root.Root()};
  Core.Print(Read(&parent));
  let child: Middle* = Cpp.GetChild();
  Core.Print(Read(child));
  Core.Print(Cpp.Qualified(child));
}
