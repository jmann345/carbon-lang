// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   0
//
// The field of Node completes a Layer while Node is incomplete. The destructor
// of a C++20 vector is constexpr, so defining the one of Layer there would use
// the incomplete Node.

import Core library "io";
import Cpp inline '''c++
#include <vector>
struct Root {
  virtual int Id() { return 1; }
  virtual ~Root() {}
};
template <typename T> using Vec = std::vector<T>;
[[gnu::noinline]] inline int Read(Root& x) { return x.Id(); }
''';

base class Layer(T: type) {
  extend base: Cpp.Root;
  var kids: T;
}

inline Cpp '''c++
struct Node { Carbon::Layer<std::vector<Node>> layer; };
[[gnu::noinline]] inline int Count(Carbon::Layer<std::vector<Node>>& x) {
  return x.kids.size();
}
''';

fn Run() {
  var layer: Layer(Cpp.Vec(Cpp.Node)) =
      {.base = Cpp.Root.Root(), .kids = Cpp.Vec(Cpp.Node).vector()};
  Core.Print(Cpp.Read(ref layer));
  Core.Print(Cpp.Count(ref layer));
}
