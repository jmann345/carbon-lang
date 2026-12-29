// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   4
//   21
//
// Inspect needs only the layout of Layer(Handle). The initializer in Run
// needs the vtable of Layer(Field). Destroy sees only Root, yet it must
// destroy the field (2) before the base (1).

import Core library "io";
import Cpp inline '''c++
#include <memory>
inline int trace = 0;
struct Root {
  virtual int Id() { return 4; }
  virtual ~Root() { trace = 10 * trace + 1; }
};
struct Impl;
using Handle = std::unique_ptr<Impl>;
struct Field {
  Field() {}
  Field(const Field&) {}
  ~Field() { trace = 10 * trace + 2; }
};
[[gnu::noinline]] inline int Read(Root& x) { return x.Id(); }
[[gnu::noinline]] inline int Destroy(Root& x) {
  trace = 0;
  x.~Root();
  return trace;
}
''';

base class Layer(T: type) {
  extend base: Cpp.Root;
  var field: T;
}

fn Inspect(ref x: Layer(Cpp.Handle)) -> i32 { return Cpp.Read(ref x); }

fn Run() {
  var raw: Core.MaybeUnformed(Layer(Cpp.Field));
  raw unsafe as Layer(Cpp.Field) =
      {.base = Cpp.Root.Root(), .field = Cpp.Field.Field()};
  Core.Print(Cpp.Read(ref raw unsafe as Layer(Cpp.Field)));
  Core.Print(Cpp.Destroy(ref raw unsafe as Layer(Cpp.Field)));
}
