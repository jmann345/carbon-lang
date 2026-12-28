// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//
// The form of cpp_virtual_dtor_generic_in_class where the exception
// specification asks for the destructor of the class around it.

import Core library "io";
import Cpp inline '''c++
#include <type_traits>
struct Root {
  virtual int Id() { return 1; }
  virtual ~Root() {}
};
[[gnu::noinline]] inline int Read(Root& x) { return x.Id(); }
template <typename T> struct Box {
  T* p = nullptr;
  ~Box() noexcept(std::is_nothrow_destructible_v<T>) {}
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
  ~Outer() noexcept {}
};
inline int Go() {
  Outer outer;
  return Read(outer.inner) + Read(outer.layer);
}
''';

fn Run() { Core.Print(Cpp.Go()); }
