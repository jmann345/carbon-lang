// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   21
//
// Only the library initializes Layer(Field) and needs its vtable.
// The client destroys that object through Root. Field runs before Root.

import Core library "io";
import Cpp inline '''c++
#ifndef VIRTUAL_ROOT_H_
#define VIRTUAL_ROOT_H_
inline int trace = 0;
struct Root {
  virtual ~Root() { trace = 10 * trace + 1; }
};
struct Field {
  Field() {}
  Field(const Field&) {}
  ~Field() { trace = 10 * trace + 2; }
};
#endif
''';
import library "layer";

inline Cpp '''c++
[[gnu::noinline]] inline int Destroy(Root& x) {
  trace = 0;
  x.~Root();
  return trace;
}
''';

fn Run() {
  var raw: Core.MaybeUnformed(Layer(Cpp.Field));
  Fill(ref raw);
  Core.Print(Cpp.Destroy(ref raw unsafe as Layer(Cpp.Field)));
}
