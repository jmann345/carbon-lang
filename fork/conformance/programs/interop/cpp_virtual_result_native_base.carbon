// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   25
//   62
//   13
//   13
//   3
//   45
//   103
//   24
//   24
//   12
//   1
//
// Root introduces Original in C++. Make is introduced in Carbon after the
// virtual destructor and After. Both calls return a two-word record. The
// leaf overrides both, and deletion still goes through the real C++ root.

import Core library "io";
import Cpp inline '''c++
struct Native {
  int id;
  long long pad;
};
struct Root {
  virtual Native Original(int n) const { return {n + 20, 7}; }
  virtual ~Root() {}
  virtual int After() const { return 30; }
};
inline int ThroughRoot(const Root& r) {
  Native v = r.Original(5);
  return v.id + static_cast<int>(v.pad) + r.After();
}
''';

class Result { var id: i32; var pad: i64; }

base class Middle {
  extend base: Cpp.Root;
  virtual fn Make(unused self, n: i32) -> Result {
    return {.id = n + 1, .pad = 7};
  }
  virtual fn Neighbor(unused self, n: i32) -> i32 { return n + 1; }
}

inline Cpp '''c++
inline int drops = 0;
struct Leaf : Carbon::Middle {
  Native Original(int n) const override { return {n + 40, 8}; }
  ~Leaf() override { ++drops; }
  int After() const override { return 50; }
  Carbon::Result Make(int n) const override {
    Carbon::Result r{};
    r.id = n + 10;
    r.pad = 9;
    return r;
  }
  int Neighbor(int n) const override { return n + 10; }
};
inline int Fields(const Carbon::Result& r) {
  return r.id + static_cast<int>(r.pad);
}
inline int ThroughMiddle(const Carbon::Middle& m) { return Fields(m.Make(5)); }
inline int DeleteOne() {
  Root* p = new Leaf;
  delete p;
  return drops;
}
''';

fn Original(r: Cpp.Root*) -> i32 { return r->Original(5).id; }

fn Inspect(m: Middle*) {
  Core.Print(Original(m));
  Core.Print(Cpp.ThroughRoot(*m));
  let r: Result = m->Make(5);
  Core.Print(Cpp.Fields(r));
  Core.Print(Cpp.ThroughMiddle(*m));
  Core.Print(m->Neighbor(2));
}

fn Run() {
  var m: Middle = {.base = Cpp.Root.Root()};
  var x: Cpp.Leaf = Cpp.Leaf.Leaf();
  Inspect(&m);
  Inspect(&x);
  Core.Print(Cpp.DeleteOne());
}
