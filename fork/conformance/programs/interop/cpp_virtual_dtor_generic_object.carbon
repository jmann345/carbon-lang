// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   101
//   1
//   101
//
// Objects of the generic classes themselves, with no derived class whose
// destructor would define those of its bases. C++ destroys each through its
// root: the field adds 100 and the root adds 1.

import Core library "io";
import Cpp inline '''c++
inline int destroyed = 0;
struct Root {
  virtual int Id() { return 1; }
  virtual ~Root() { ++destroyed; }
};
struct Field {
  Field() {}
  Field(const Field&) {}
  ~Field() { destroyed += 100; }
};
[[gnu::noinline]] inline int Read(Root& x) { return x.Id(); }
[[gnu::noinline]] inline int Destroy(Root& x) {
  destroyed = 0;
  x.~Root();
  return destroyed;
}
''';

base class Layer(T: type) {
  extend base: Cpp.Root;
  var field: T;
}

base class Relay(T: type) {
  extend base: Layer(T);
}

// The callee ends the lifetime of the object, so the storage is raw.
fn Run() {
  var layer: Core.MaybeUnformed(Layer(Cpp.Field));
  layer unsafe as Layer(Cpp.Field) =
      {.base = Cpp.Root.Root(), .field = Cpp.Field.Field()};
  Core.Print(Cpp.Read(ref layer unsafe as Layer(Cpp.Field)));
  Core.Print(Cpp.Destroy(ref layer unsafe as Layer(Cpp.Field)));

  var relay: Core.MaybeUnformed(Relay(Cpp.Field));
  relay unsafe as Relay(Cpp.Field) =
      {.base = {.base = Cpp.Root.Root(), .field = Cpp.Field.Field()}};
  Core.Print(Cpp.Read(ref relay unsafe as Relay(Cpp.Field)));
  Core.Print(Cpp.Destroy(ref relay unsafe as Relay(Cpp.Field)));
}
