// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   5
//   2005
//   1006
//   2007
//   1008
//
// A field asks about a class that is not complete yet when C++ completes the class
// of the field: the first class has an object of the second one, which is nested in
// it. The destructors run from the outside to the inside.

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

class Outer {
  class Inner {
    var outer: Cpp.Owner(Outer);
    var id: i32;
    impl as Core.DestroyImpl {
      fn Op(ref self) { Core.Print(1000 + self.id); }
    }
  }
  var inner: Inner;
  var id: i32;
  fn Close(ref self) { Core.Print(self.id); }
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(2000 + self.id); }
  }
}

fn Make(id: i32) -> Outer {
  return {.inner = {.outer = Cpp.Owner(Outer).Owner(), .id = id + 1}, .id = id};
}

inline Cpp '''c++
inline void CloseOnce(Carbon::Outer* _Nonnull outer) {
  Owner<Carbon::Outer> owner;
  owner.p = outer;
}
inline void DestroyInCpp() {
  Carbon::Outer outer = Carbon::Make(5);
  CloseOnce(&outer);
}
''';

fn Run() -> i32 {
  var outer: Outer = Make(7);
  Cpp.CloseOnce(&outer);
  Cpp.DestroyInCpp();
  return 0;
}
