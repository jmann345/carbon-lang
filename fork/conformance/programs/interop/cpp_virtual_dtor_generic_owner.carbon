// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   -2
//
// The form of cpp_virtual_dtor_generic_recursive with a constexpr destructor
// that deletes a Node, and an object that has one.

import Core library "io";
import Cpp inline '''c++
#include <new>
struct Root {
  virtual int Id() { return 1; }
  virtual ~Root() {}
};
template <typename T> struct Owner {
  T* p = nullptr;
  constexpr ~Owner() { delete p; }
};
[[gnu::noinline]] inline int Read(Root& x) { return x.Id(); }
[[gnu::noinline]] inline void Destroy(Root& x) { x.~Root(); }
''';

base class Layer(T: type) {
  extend base: Cpp.Root;
  var kid: T;
}

fn Note(id: i32) { Core.Print(-id); }

inline Cpp '''c++
struct Node {
  Carbon::Layer<Owner<Node>> layer;
  int id;
  ~Node() { Carbon::Note(id); }
};
inline void Adopt(Carbon::Layer<Owner<Node>>& x, int id) {
  x.kid.p = static_cast<Node*>(::operator new(sizeof(Node)));
  new (&x.kid.p->layer) Carbon::Layer<Owner<Node>>();
  x.kid.p->id = id;
}
''';

fn Run() {
  var layer: Core.MaybeUnformed(Layer(Cpp.Owner(Cpp.Node)));
  layer unsafe as Layer(Cpp.Owner(Cpp.Node)) =
      {.base = Cpp.Root.Root(), .kid = Cpp.Owner(Cpp.Node).Owner()};
  Core.Print(Cpp.Read(ref layer unsafe as Layer(Cpp.Owner(Cpp.Node))));
  Cpp.Adopt(ref layer unsafe as Layer(Cpp.Owner(Cpp.Node)), 2);
  Cpp.Destroy(ref layer unsafe as Layer(Cpp.Owner(Cpp.Node)));
}
