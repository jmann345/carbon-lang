// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// COMPILE-ARGS: --clang-arg=-std=c++20
// KNOWN-FAIL: OUTPUT-MISMATCH the `requires` clause of the destructor of a field is answered while the class is not complete, so the destructor without `Close` is chosen
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//
// `Owner` closes its object if the class has a `Close`. Which of its two
// destructors that is depends on the class.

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
  ~Owner()
    requires(HasClose<T>::value)
  {
    if (p) {
      p->Close();
    }
  }
  ~Owner() {}
};
''';

class Node {
  var next: Cpp.Owner(Node);
  var id: i32;
  fn Close(ref self) { Core.Print(self.id); }
}

inline Cpp '''c++
inline void CloseOnce(Carbon::Node* _Nonnull node) {
  Owner<Carbon::Node> owner;
  owner.p = node;
}
''';

fn Run() {
  var node: Node = {.next = Cpp.Owner(Node).Owner(), .id = 7};
  Cpp.CloseOnce(&node);
}
