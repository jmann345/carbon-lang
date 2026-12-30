// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// EXPECT-STDOUT:
//   9
//   9
//   9
//   8
//   9
//   0
//   1
//   0
//   6
//   42
//
// C++ can convert the pointer that a conversion function returns: to a base
// class at another address, with more `const`, or to `bool`. A pointer to a
// `noexcept` function converts to one to any function.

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
struct IntPtr {
  int* p;
  operator int*() const { return p; }
};
inline int Next(int x) noexcept { return x + 1; }
struct Function {
  using Type = int(int) noexcept;
  operator Type*() const { return Next; }
};

inline Item item;
inline int number = 6;
inline ItemPtr TheItem() { return ItemPtr{&item}; }
inline ItemPtr NoItem() { return ItemPtr{nullptr}; }
inline IntPtr TheNumber() { return IntPtr{&number}; }

inline int Cents(const Priced* p) { return p ? p->cents : 0; }
inline int Grams(Weighed* w) { return w->grams; }
inline int Read(const int* p) { return *p; }
inline int IsSet(bool b) { return b ? 1 : 0; }
inline int Call(int (*f)(int)) { return f(41); }
''';

fn Cents(p: Cpp.Priced*) -> i32 { return p->cents; }
fn ToPriced(p: Cpp.ItemPtr) -> Cpp.Priced* { return p; }

fn Run() -> i32 {
  Core.Print(Cpp.Cents(Cpp.TheItem()));
  Core.Print(Cents(Cpp.TheItem()));
  Core.Print(ToPriced(Cpp.TheItem())->cents);
  Core.Print(Cpp.Grams(Cpp.TheItem()));
  var p: const Cpp.Priced* = Cpp.TheItem();
  Core.Print(p->cents);
  Core.Print(Cpp.Cents(Cpp.NoItem()));
  Core.Print(Cpp.IsSet(Cpp.TheItem()));
  Core.Print(Cpp.IsSet(Cpp.NoItem()));
  Core.Print(Cpp.Read(Cpp.TheNumber()));
  Core.Print(Cpp.Call(Cpp.Function.Function()));
  return 0;
}
