// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//   42
//   6
//   42
//   5
//   42
//   6
//   42
//   5
//   42
//   6
//   42
//   5
//   42
//   6
//   42
//
// C++ can place a member in the tail padding of its base
// class or of a `[[no_unique_address]]` member, also if that is a Carbon class.
// A Carbon assignment to that object leaves the member as it is. Only classes
// that are no "POD for the purpose of layout" share their padding, such as one
// with a private field, a base class or a vtable pointer.

import Core library "io";
import Cpp;

base class Private {
  var a: i64;
  private var b: i32;
  fn Make(n: i32) -> Private { return {.a = 1, .b = n}; }
  fn Get(self) -> i32 { return self.b; }
}

base class Derived {
  extend base: Private;
  var c: i8;
}

base class Virtual {
  var n: i32;
  virtual fn Get(self) -> i32 { return self.n; }
}

// The padding of the last field belongs to the class too.
base class Nested {
  private var a: Private;
  fn Make(n: i32) -> Nested { return {.a = Private.Make(n)}; }
  fn Get(self) -> i32 { return self.a.Get(); }
}

fn Print(n: i32) { Core.Print(n); }
fn SetPrivate(p: Private*, n: i32) { *p = Private.Make(n); }
fn SetDerived(p: Derived*, n: i32) { *p = {.base = Private.Make(n), .c = 1}; }
fn SetVirtual(p: Virtual*, n: i32) { *p = {.n = n}; }
fn SetNested(p: Nested*, n: i32) { *p = Nested.Make(n); }

inline Cpp '''c++
template <typename Base>
struct WithBase : Base {
  signed char next = 42;
};
template <typename Member>
struct WithMember {
  [[no_unique_address]] Member member;
  signed char next = 42;
};

// The member after the padding is in it.
template <typename T>
constexpr bool SharesPadding =
    sizeof(WithBase<T>) == sizeof(T) && sizeof(WithMember<T>) == sizeof(T);
static_assert(SharesPadding<Carbon::Private>);
static_assert(SharesPadding<Carbon::Derived>);
static_assert(SharesPadding<Carbon::Virtual>);

template <typename T, auto Set>
inline void Test() {
  WithBase<T> derived;
  Set(&derived, 5);
  Carbon::Print(derived.Get());
  Carbon::Print(int(derived.next));
  WithMember<T> holder;
  Set(&holder.member, 6);
  Carbon::Print(holder.member.Get());
  Carbon::Print(int(holder.next));
}
inline void TestAll() {
  Test<Carbon::Private, &Carbon::SetPrivate>();
  Test<Carbon::Derived, &Carbon::SetDerived>();
  Test<Carbon::Virtual, &Carbon::SetVirtual>();
  Test<Carbon::Nested, &Carbon::SetNested>();
}
''';

fn Run() -> i32 {
  Cpp.TestAll();
  return 0;
}
