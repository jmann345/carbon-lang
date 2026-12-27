// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   6
//   6
//   15
//   15
//   15
//   15
//
// The template chooses Make only when its receiver is known. Neither
// Inherited nor Relay redeclares it. Through each static type, compare
// the concrete call with its deferred counterpart on the same C++ leaf.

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

base class Inherited { extend base: Middle; }
base class Relay { extend base: Inherited; }

inline Cpp '''c++
struct Child : Carbon::Relay {
  Carbon::Result Make(int n) const override {
    Carbon::Result r{};
    r.id = n + 10;
    return r;
  }
};
inline Carbon::Relay* _Nonnull GetChild() {
  static Child child;
  return &child;
}
''';

fn Deferred[template T: type](p: T*) -> i32 {
  return p->Make(5).id;
}

fn ViaInherited(p: Inherited*) {
  Core.Print(p->Make(5).id);
  Core.Print(Deferred(p));
}

fn ViaRelay(p: Relay*) {
  Core.Print(p->Make(5).id);
  Core.Print(Deferred(p));
}

fn Run() {
  var parent: Inherited = {.base = {.base = Cpp.Root.Root()}};
  ViaInherited(&parent);
  let child: Relay* = Cpp.GetChild();
  ViaInherited(child);
  ViaRelay(child);
}
