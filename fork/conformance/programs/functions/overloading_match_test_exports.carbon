// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: function overloading (Carbon-native)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   57
//   57
//   2
//   67
//   77
//   42
//   16
//   87
//   -9
//   97
//
// Trying a member of an overload set has no effect on the call
// (docs/design/functions_overloading.md, "The candidate match test"), but it can
// be the first to need something that later code uses too. Here C++ asks for
// functions of Carbon classes to find out whether a class converts to a C++
// type, as `std::function` does. The functions return a class in memory, and
// each of them must be the same as if it was first needed anywhere else.

import Core library "io";
import Cpp;

class Item {
  var id: i32;
  var b: i64;
  var c: i64;
}
class Big {
  var item: Item;
  var n: i32;
}
fn MakeItem(id: i32) -> Item { return {.id = id, .b = 1, .c = 2}; }

// A method, of a class and of a class template.
class A {
  var x: i32;
  fn Get(self) -> Big { return {.item = MakeItem(self.x), .n = 7}; }
}
class B {
  var x: i32;
  fn Get(self) -> Big { return {.item = MakeItem(self.x), .n = 7}; }
}
class Generic(template T: type) {
  var x: i32;
  fn Get(self) -> Big {
    let n: T = 7;
    return {.item = MakeItem(self.x), .n = n};
  }
}

// A constructor and an operator.
class Made {
  var id: i32;
  var b: i64;
  var c: i64;
  fn Made(id: i32) -> Self { return {.id = id, .b = 1, .c = 2}; }
}
class Number { var x: i32; }
impl Number as Core.AddWith(Number) where .Result = Item {
  fn Op(self, other: Self) -> Item { return MakeItem(self.x + other.x); }
}

// A generic function, and a result that is destroyed.
interface HasId { fn Id(self) -> i32; }
class Tag { var x: i32; }
impl Tag as HasId { fn Id(self) -> i32 { return self.x; } }
fn Wrap(generic T: HasId, value: T) -> Big {
  return {.item = MakeItem(value.(HasId.Id)()), .n = 7};
}
class Loud {
  var id: i32;
  var b: i64;
  var c: i64;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-self.id); }
  }
}
class Source {
  var x: i32;
  fn Load(self) -> Loud { return {.id = self.x, .b = 1, .c = 2}; }
}

inline Cpp '''c++
#include <type_traits>
#include <utility>
struct AnyGet {
  int n;
  template <class T, class = decltype(std::declval<const T&>().Get())>
  AnyGet(const T& t) : n(t.Get().item.id * 10 + t.Get().n) {}
};
struct AnyMade {
  int n;
  template <class T,
            class = std::enable_if_t<std::is_constructible_v<T, int>>>
  AnyMade(const T&) : n(T(42).id) {}
};
struct AnySum {
  int n;
  template <class T, class = decltype(std::declval<const T&>() +
                                      std::declval<const T&>())>
  AnySum(const T& t) : n((t + t).id) {}
};
struct AnyWrap {
  int n;
  template <class T, class = decltype(Carbon::Wrap<T>(std::declval<const T&>()))>
  AnyWrap(const T& t)
      : n(Carbon::Wrap<T>(t).item.id * 10 + Carbon::Wrap<T>(t).n) {}
};
struct AnyLoad {
  int n;
  template <class T, class = decltype(std::declval<const T&>().Load())>
  AnyLoad(const T& t) : n(t.Load().id * 10 + 7) {}
};
''';

overload fn Get(x: Cpp.AnyGet, unused y: i8) -> i32 { return x.n; }
overload fn Get(unused x: B, unused y: i32) -> i32 { return 2; }
fn PlainGet(x: Cpp.AnyGet) -> i32 { return x.n; }

overload fn Convert(x: Cpp.AnyMade) -> i32 { return x.n; }
overload fn Convert(x: Cpp.AnySum) -> i32 { return x.n; }
overload fn Convert(x: Cpp.AnyLoad) -> i32 { return x.n; }
overload fn Convert(x: Cpp.AnyWrap) -> i32 { return x.n; }

fn Run() -> i32 {
  let a: A = {.x = 5};
  Core.Print(Get(a, 1));
  Core.Print(PlainGet(a));
  // The first member asks for `Get`, and is then skipped.
  let b: B = {.x = 6};
  Core.Print(Get(b, 300));
  Core.Print(PlainGet(b));
  let generic_i32: Generic(i32) = {.x = 7};
  Core.Print(Get(generic_i32, 1));

  let made: Made = {.id = 1, .b = 1, .c = 1};
  Core.Print(Convert(made));
  let number: Number = {.x = 8};
  Core.Print(Convert(number));
  let tag: Tag = {.x = 8};
  Core.Print(Convert(tag));
  let source: Source = {.x = 9};
  Core.Print(Convert(source));
  return 0;
}
