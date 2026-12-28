// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "node";

import Core library "io";
import Cpp inline '''c++
#include <type_traits>
#include <utility>

template <class T, class = void>
struct HasClose : std::false_type {};
template <class T>
struct HasClose<T, std::void_t<decltype(std::declval<T&>().Close())>>
    : std::true_type {};

template <class T>
struct Owner {
  T* p = nullptr;
  Owner() {}
  explicit Owner(T* _Nonnull p) : p(p) {}
  ~Owner() {
    if constexpr (HasClose<T>::value) {
      if (p) {
        p->Close();
      }
    }
  }
};
''';

class Node {
  var next: Cpp.Owner(Node);
  var id: i32;
  fn Close(ref self) { Core.Print(self.id); }
}

fn MakeNode(id: i32) -> Node {
  return {.next = Cpp.Owner(Node).Owner(), .id = id};
}
fn MakeOwner(node: Node*) -> Node {
  return {.next = Cpp.Owner(Node).Owner(node), .id = 0};
}
