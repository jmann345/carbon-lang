// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//   5
//   6
//
// C++ in two files reads objects of classes that contain an object of a class
// with a function that is a copy constructor in C++. It copies nothing, so
// nothing of the function is needed: not its default arguments, one of which C++
// cannot have, and not the default constructor of a C++ class that needs the
// complete Carbon class.

import Core library "io";
import library "library";
import Cpp inline '''c++
#include <type_traits>
template <typename T>
struct Lazy {
  template <typename U = T, std::enable_if_t<!std::is_empty_v<U>, int> = 0>
  Lazy() {}
  T* value = nullptr;
};
''';

class Node;
alias LazyNode = Cpp.Lazy(Node);
class Node {
  var next: LazyNode;
  var n: i32;
  fn Node(ref other: Self) -> Self;
}

inline Cpp '''c++
int GetInMain(const Carbon::Holder& h) {
  return h.counted.n + h.with_point.n;
}
int GetNode(const Carbon::Node& node) { return node.n; }
''';

fn Node.Node(ref other: Self) -> Self {
  return {.next = LazyNode.Lazy(), .n = other.n};
}

fn Run() {
  let h: Holder = {.counted = {.n = 2}, .with_point = {.n = 3}};
  Core.Print(Get(h));
  Core.Print(Cpp.GetInMain(h));
  let node: Node = {.next = LazyNode.Lazy(), .n = 6};
  Core.Print(Cpp.GetNode(node));
}
