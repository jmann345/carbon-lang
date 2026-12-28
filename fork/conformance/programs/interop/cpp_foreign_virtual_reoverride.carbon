// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   15
//   15
//   6
//   25
//   25
//   6
//   35
//   35
//   6
//
// A C++ override is followed by two Carbon overrides. Each group prints
// the Carbon and C++ virtual results, then the qualified introducing body.
// The small class result crosses the boundary in both directions.

import Core library "io";
import Cpp inline '''c++
struct Root { virtual ~Root() {} };
''';

class Result { var id: i32; var pad: i64; }

base class Middle {
  extend base: Cpp.Root;
  virtual fn Make(unused self, n: i32) -> Result {
    return {.id = n + 1, .pad = 0};
  }
}

inline Cpp '''c++
struct Child : Carbon::Middle {
  Carbon::Result Make(int n) const override {
    Carbon::Result r{};
    r.id = n + 10;
    return r;
  }
};
inline int Virtual(const Carbon::Middle* _Nonnull x) {
  return x->Make(5).id;
}
inline int Qualified(const Carbon::Middle* _Nonnull x) {
  using Base = Carbon::Middle;
  return x->Base::Make(5).id;
}
''';

base class First {
  extend base: Cpp.Child;
  override fn Make(unused self, n: i32) -> Result {
    return {.id = n + 20, .pad = 0};
  }
}

class Second {
  extend base: First;
  override fn Make(unused self, n: i32) -> Result {
    return {.id = n + 30, .pad = 0};
  }
}

fn Inspect(p: Middle*) {
  Core.Print(p->Make(5).id);
  Core.Print(Cpp.Virtual(p));
  Core.Print(Cpp.Qualified(p));
}

fn Run() {
  var child: Cpp.Child = Cpp.Child.Child();
  var first: First = {.base = Cpp.Child.Child()};
  var second: Second = {.base = {.base = Cpp.Child.Child()}};
  Inspect(&child);
  Inspect(&first);
  Inspect(&second);
}
