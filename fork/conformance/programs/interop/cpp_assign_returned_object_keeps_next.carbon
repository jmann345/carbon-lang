// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   4202
//   4203
//   4204
//   4200
//   4200
//   4204
//   4200
//   4200
//   4205
//   4205
//
// An assignment to an object that copying its bytes doesn't move, such as one
// with a `std::string`, initializes the object in place. So a C++ function that
// returns such an object, also through a Carbon function, writes all `sizeof`
// bytes of it. The member of a derived class that comes after the object keeps
// its value, 42. `Outer` has its padding from a C++ class.

import Core library "io";
import Cpp inline '''c++
#include <string>
struct Padded {
  std::string s;
  int n;
};
''';

base class Own {
  var s: Cpp.std.string;
  var n: i32;
}
base class Outer { extend base: Cpp.Padded; }
base class Private {
  var a: i64;
  private var n: i32;
  fn Make(n: i32) -> Private { return {.a = 1, .n = n}; }
  fn Get(self) -> i32 { return self.n; }
}

inline Cpp '''c++
template <typename T>
struct Derived : T {
  signed char next = 42;
};
template <typename T>
struct Holder {
  [[no_unique_address]] T member;
  signed char next = 42;
};
inline Derived<Carbon::Own> own;
inline Derived<Carbon::Outer> outer;
inline Derived<Carbon::Private> with_private;
inline Holder<Carbon::Own> own_holder;
inline Holder<Carbon::Private> private_holder;

inline auto OwnBase() -> Carbon::Own* _Nonnull { return &own; }
inline auto OuterBase() -> Carbon::Outer* _Nonnull { return &outer; }
inline auto PrivateBase() -> Carbon::Private* _Nonnull { return &with_private; }
inline auto OwnMember() -> Carbon::Own* _Nonnull { return &own_holder.member; }
inline auto PrivateMember() -> Carbon::Private* _Nonnull {
  return &private_holder.member;
}
// Each returns the values of `next` and `n` as one number.
inline int ShowOwn() { return own.next * 100 + own.n; }
inline int ShowOuter() { return outer.next * 100 + outer.n; }
inline int ShowPrivate() { return with_private.next * 100 + with_private.Get(); }
inline int ShowOwnMember() {
  return own_holder.next * 100 + own_holder.member.n;
}
inline int ShowPrivateMember() {
  return private_holder.next * 100 + private_holder.member.Get();
}

inline auto MakeString() -> std::string { return "a string"; }
// Returns an object whose padding is zero as well.
inline auto MakeOwnZero() -> Carbon::Own { return Carbon::Own(); }
inline auto MakeOuterZero() -> Carbon::Outer { return Carbon::Outer(); }
inline auto MakeOwn(int n) -> Carbon::Own {
  Carbon::Own result;
  result.n = n;
  return result;
}
inline auto MakePrivate(int n) -> Carbon::Private {
  Carbon::Private result = Carbon::Private::Make(n);
  return result;
}
''';

fn CarbonMakeOwn(n: i32) -> Own { return {.s = Cpp.MakeString(), .n = n}; }
fn ForwardMakeOwn(n: i32) -> Own { return Cpp.MakeOwn(n); }
fn ForwardMakeOwnZero() -> Own { return Cpp.MakeOwnZero(); }

fn Run() -> i32 {
  *Cpp.OwnBase() = CarbonMakeOwn(2);
  Core.Print(Cpp.ShowOwn());
  *Cpp.OwnBase() = Cpp.MakeOwn(3);
  Core.Print(Cpp.ShowOwn());
  *Cpp.OwnBase() = ForwardMakeOwn(4);
  Core.Print(Cpp.ShowOwn());
  *Cpp.OwnBase() = Cpp.MakeOwnZero();
  Core.Print(Cpp.ShowOwn());
  *Cpp.OwnBase() = ForwardMakeOwnZero();
  Core.Print(Cpp.ShowOwn());

  *Cpp.OwnMember() = Cpp.MakeOwn(4);
  Core.Print(Cpp.ShowOwnMember());
  *Cpp.OwnMember() = Cpp.MakeOwnZero();
  Core.Print(Cpp.ShowOwnMember());

  *Cpp.OuterBase() = Cpp.MakeOuterZero();
  Core.Print(Cpp.ShowOuter());

  *Cpp.PrivateBase() = Cpp.MakePrivate(5);
  Core.Print(Cpp.ShowPrivate());
  *Cpp.PrivateMember() = Cpp.MakePrivate(5);
  Core.Print(Cpp.ShowPrivateMember());
  return 0;
}
