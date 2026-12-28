// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL C++ can't complete two Carbon classes that hold a C++ field for each other: "interop with class member alias to entity from another scope"
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//
// Each class has a C++ field for the other one, whose destructor asks about it. A
// forward declaration makes that possible.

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
      if (p) {
        p->Close();
      }
    }
  }
};
''';

class Right;
class Left {
  var other: Cpp.Owner(Right);
  var id: i32;
  fn Close(ref self) { Core.Print(self.id); }
}
class Right {
  var other: Cpp.Owner(Left);
  var id: i32;
  fn Close(ref self) { Core.Print(self.id); }
}

inline Cpp '''c++
inline void CloseLeft(Carbon::Left* _Nonnull left) {
  Owner<Carbon::Left> owner;
  owner.p = left;
}
''';

fn Run() {
  var left: Left = {.other = Cpp.Owner(Right).Owner(), .id = 7};
  Cpp.CloseLeft(&left);
}
