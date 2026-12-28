// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   7
//   0
//
// A Carbon class has a C++ field whose destructor asks about the class: whether it
// has a method, for its exception specification and for its body. The class has to be
// complete in C++ for the answer, also where C++ makes the destructor of the class.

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
  ~Owner() noexcept(!HasClose<T>::value) {
    if constexpr (HasClose<T>::value) {
      if (p) p->Close();
    }
  }
};
''';

class Node {
  var next: Cpp.Owner(Node);
  var id: i32;
  fn Close(ref self) { Core.Print(self.id); }
}

inline Cpp '''
inline int Id(Carbon::Node* _Nonnull node) { return node->id; }
inline void CloseOnce(Carbon::Node* _Nonnull node) {
  Owner<Carbon::Node> owner;
  owner.p = node;
}
inline int IsNoexcept() {
  return noexcept(std::declval<Owner<Carbon::Node>&>().~Owner<Carbon::Node>());
}
''';

fn Run() -> i32 {
  var node: Node = {.next = Cpp.Owner(Node).Owner(), .id = 7};
  Core.Print(Cpp.Id(&node));
  Cpp.CloseOnce(&node);
  Core.Print(Cpp.IsNoexcept());
  return 0;
}
