// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//
// Clang checks the destructor of Inner when Outer is complete, because it needs
// the size of Outer. The field with a generic class doesn't change that.

import Core library "io";
import Cpp inline '''c++
struct Root {
  virtual int Id() { return 1; }
  virtual ~Root() {}
};
[[gnu::noinline]] inline int Read(Root& x) { return x.Id(); }
template <typename T> struct Box {
  T* p = nullptr;
  ~Box() noexcept(sizeof(T) > 0) {}
};
''';

base class Layer(T: type) {
  extend base: Cpp.Root;
  var kid: T;
}

inline Cpp '''c++
struct Outer {
  struct Inner : Root { Box<Outer> box; };
  Carbon::Layer<int> layer;
  Inner inner;
};
inline int Go() {
  Outer outer;
  return Read(outer.inner) + Read(outer.layer);
}
''';

fn Run() { Core.Print(Cpp.Go()); }
