// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// EXPECT-STDOUT:
//   9
//   0
//   9
//   0
//   9
//   0
//   9
//   0
//   9
//   0
//   9
//   0
//   9
//   0
//   9
//   0
//   9
//   0
//   9
//   0
//   9
//   0
//   9
//   9
//   9
//   9
//   9
//   9
//   0
//   0
//
// A parameter of type `T` in a C++ template, where `T` is a pointer type,
// accepts a pointer that can be null, like any other C++ parameter that isn't
// `_Nonnull`. The pointer can be the result of a C++ function or of a C++
// conversion function.

import Core library "io";
import Cpp inline '''c++
#include <atomic>
struct Item { int cents = 9; };
struct ItemPtr {
  Item* item;
  operator Item*() const { return item; }
};
inline Item item;
inline Item* item_ptr = &item;
inline Item* _Nonnull nonnull_item_ptr = &item;
inline ItemPtr Convert(bool valid) { return {valid ? &item : nullptr}; }
inline Item* Get(bool valid) { return valid ? &item : nullptr; }
inline int Cents(const Item* p) { return p ? p->cents : 0; }

template <class T> struct Slot {
  T value;
  Slot(T x) : value(x) {}
  void Set(T x) { value = x; }
  void SetConstRef(const T& x) { value = x; }
  void SetRvalue(T&& x) { value = x; }
  void SetFrom(T* x) { value = *x; }
  void SetSecond(const T (&x)[2]) { value = x[1]; }
};
using Current = Slot<Item*>;
inline Current current(nullptr);
inline std::atomic<Item*> atomic_item;
inline int CurrentCents() { return Cents(current.value); }
inline int AtomicCents() { return Cents(atomic_item.load()); }
template <class T> int CentsOf(T x) { return Cents(x); }

// Pointers to pointers, which can be null or not.
struct PtrToPtr { operator Item**() const { return &item_ptr; } };
struct PtrToNonnull {
  operator Item* _Nonnull*() const { return &nonnull_item_ptr; }
};
inline Item** GetPtrToPtr() { return &item_ptr; }
inline int CentsThrough(Item** x) { return Cents(*x); }
''';

fn FromConversionFunction(valid: bool) {
  Cpp.current.Set(Cpp.Convert(valid));
  Core.Print(Cpp.CurrentCents());
  Cpp.current.SetConstRef(Cpp.Convert(not valid));
  Core.Print(Cpp.CurrentCents());
  Cpp.current.SetRvalue(Cpp.Convert(valid));
  Core.Print(Cpp.CurrentCents());
  Cpp.current = Cpp.Current.Slot(Cpp.Convert(not valid));
  Core.Print(Cpp.CurrentCents());
  Cpp.atomic_item.store(Cpp.Convert(valid));
  Core.Print(Cpp.AtomicCents());
}

fn FromFunction(valid: bool) {
  Cpp.current.Set(Cpp.Get(valid));
  Core.Print(Cpp.CurrentCents());
  Cpp.current.SetConstRef(Cpp.Get(not valid));
  Core.Print(Cpp.CurrentCents());
  Cpp.current.SetRvalue(Cpp.Get(valid));
  Core.Print(Cpp.CurrentCents());
  Cpp.current = Cpp.Current.Slot(Cpp.Get(not valid));
  Core.Print(Cpp.CurrentCents());
  Cpp.atomic_item.store(Cpp.Get(valid));
  Core.Print(Cpp.AtomicCents());
}

fn Run() -> i32 {
  FromConversionFunction(true);
  FromConversionFunction(false);
  FromFunction(true);
  FromFunction(false);

  Core.Print(Cpp.CentsOf(Cpp.Get(true)));
  Core.Print(Cpp.CentsOf(Cpp.Get(false)));

  // A pointer to a pointer, for `T*` and for `Item**`.
  Cpp.current.SetFrom(Cpp.PtrToPtr.PtrToPtr());
  Core.Print(Cpp.CurrentCents());
  Cpp.current.Set(Cpp.Get(false));
  Cpp.current.SetFrom(Cpp.PtrToNonnull.PtrToNonnull());
  Core.Print(Cpp.CurrentCents());
  Cpp.current.Set(Cpp.Get(false));
  Cpp.current.SetFrom(Cpp.GetPtrToPtr());
  Core.Print(Cpp.CurrentCents());
  Core.Print(Cpp.CentsThrough(Cpp.PtrToPtr.PtrToPtr()));
  Core.Print(Cpp.CentsThrough(Cpp.PtrToNonnull.PtrToNonnull()));

  // An array of pointers.
  Cpp.current.SetSecond((Cpp.Convert(false), Cpp.Convert(true)));
  Core.Print(Cpp.CurrentCents());
  Cpp.current.SetSecond((Cpp.Convert(true), Cpp.Convert(false)));
  Core.Print(Cpp.CurrentCents());

  // What C++ stored is still an `Optional` for a conversion function.
  Cpp.atomic_item.store(Cpp.Get(false));
  let stored: Core.Optional(Cpp.Item*) = Cpp.atomic_item;
  Core.Print(if stored.HasValue() then 1 else 0);
  return 0;
}
