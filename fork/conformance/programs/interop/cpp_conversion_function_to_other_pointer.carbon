// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// EXPECT-STDOUT:
//   9
//   0
//   8
//   6
//   1
//   0
//   1
//   42
//   9
//   0
//   9
//   9
//   9
//   0
//
// C++ can convert the pointer that a conversion function returns: to a base
// class at another address, with more `const`, or to `bool`. A pointer to a
// `noexcept` function converts to one to any function. Here, a pointer that can
// be null converts to a `Core.Optional(T*)`, and a `_Nonnull` one to a `T*`, too.

import Core library "io";
import Cpp inline '''c++
struct Named { int id = 5; };
struct Priced { int cents = 9; };
struct Weighed { int grams = 8; virtual ~Weighed() {} };
struct Item : Named, Priced, virtual Weighed {};

struct ItemPtr {
  Item* item;
  operator Item*() const { return item; }
};
struct ItemRef {
  Item* _Nonnull item;
  operator Item* _Nonnull() const { return item; }
};
struct IntPtr {
  int* p;
  operator int*() const { return p; }
};
inline int Next(int x) noexcept { return x + 1; }
struct Function {
  using Type = int(int) noexcept;
  operator Type*() const { return Next; }
};

struct Null {
  template <class T> operator T*() const { return nullptr; }
};

inline Item item;
inline int number = 6;
inline ItemPtr TheItem() { return ItemPtr{&item}; }
inline ItemPtr NoItem() { return ItemPtr{nullptr}; }
inline ItemRef TheItemRef() { return ItemRef{&item}; }
inline IntPtr TheNumber() { return IntPtr{&number}; }

inline int Cents(const Priced* p) { return p ? p->cents : 0; }
inline int Grams(Weighed* w) { return w->grams; }
inline int Read(const int* p) { return *p; }
inline int IsSet(bool b) { return b ? 1 : 0; }
inline int Call(int (*f)(int)) { return f(41); }
''';

fn Cents(p: Cpp.Priced*) -> i32 { return p->cents; }
fn CentsOrZero(p: Core.Optional(Cpp.Priced*)) -> i32 {
  return if p.HasValue() then p.Get()->cents else 0;
}
fn ToPriced(p: Cpp.ItemRef) -> Cpp.Priced* { return p; }

fn Run() -> i32 {
  // Parameters of C++ functions.
  Core.Print(Cpp.Cents(Cpp.TheItem()));
  Core.Print(Cpp.Cents(Cpp.NoItem()));
  Core.Print(Cpp.Grams(Cpp.TheItem()));
  Core.Print(Cpp.Read(Cpp.TheNumber()));
  Core.Print(Cpp.IsSet(Cpp.TheItem()));
  Core.Print(Cpp.IsSet(Cpp.NoItem()));
  Core.Print(Cpp.IsSet(Cpp.TheNumber()));
  Core.Print(Cpp.Call(Cpp.Function.Function()));

  // Carbon pointers.
  Core.Print(CentsOrZero(Cpp.TheItem()));
  Core.Print(CentsOrZero(Cpp.NoItem()));
  Core.Print(CentsOrZero(Cpp.TheItemRef()));
  Core.Print(Cents(Cpp.TheItemRef()));
  Core.Print(ToPriced(Cpp.TheItemRef())->cents);
  Core.Print(CentsOrZero(Cpp.Null.Null()));
  return 0;
}
