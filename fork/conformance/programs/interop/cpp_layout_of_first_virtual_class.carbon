// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   1
//   2
//   2
//   3
//   1
//   3
//   3
//   7
//   16
//   5
//
// `OverCpp` and `OverCarbon` add the first virtual function to a class, so their
// objects start with the pointer to the vtable, and the fields of the base come
// after it. C++ has to know that when it reads a field, converts a pointer to the
// base, calls a method of the base, and derives a class.
//
// The base of an `OverCpp` holds 2 and that of an `OverCarbon` 3. A 1 says that
// there is room for the pointer before the base.

import Core library "io";
import Cpp inline '''c++
struct CppPlain {
  int id;
  explicit CppPlain(int id) : id(id) {}
};
''';

base class CarbonPlain {
  var id: i32;
  fn Id(self) -> i32 { return self.id; }
}

base class OverCpp {
  extend base: Cpp.CppPlain;
  virtual fn Get(self) -> i32 { return self.base.id; }
}

base class OverCarbon {
  extend base: CarbonPlain;
  virtual fn Get(self) -> i32 { return self.base.id; }
}

base class Wide {
  var wide: i128;
  var id: i32;
}

base class OverWide {
  extend base: Wide;
  virtual fn Get(self) -> i32 { return self.base.id; }
}

inline Cpp '''c++
inline int OverCppHasRoom() {
  return __builtin_offsetof(Carbon::OverCpp, id) >= sizeof(void*);
}
inline int OverCarbonHasRoom() {
  return __builtin_offsetof(Carbon::OverCarbon, id) >= sizeof(void*);
}

inline int ReadPlain(const CppPlain* p) { return p->id; }
inline int ReadField(const Carbon::OverCpp* p) { return p->id; }
inline int ReadThroughBase(const Carbon::OverCpp* p) { return ReadPlain(p); }
inline int CallMethodOfBase(Carbon::OverCarbon* p) { return p->Id(); }

struct Holder { Carbon::OverCarbon field; };
inline int ReadInField(Carbon::OverCarbon* p) {
  return reinterpret_cast<Holder*>(p)->field.id;
}

struct Leaf : Carbon::OverCarbon {
  Leaf() { static_cast<Carbon::CarbonPlain*>(this)->id = 7; }
};
inline Leaf* MakeLeaf() { return new Leaf(); }

inline int WideOffset() { return __builtin_offsetof(Carbon::OverWide, wide); }
inline int ReadWide(const Carbon::OverWide* p) { return p->id; }
''';

fn Run() -> i32 {
  var over_cpp: OverCpp = {.base = Cpp.CppPlain.CppPlain(2)};
  Core.Print(over_cpp.Get());
  Core.Print(Cpp.OverCppHasRoom());
  Core.Print(Cpp.ReadField(&over_cpp));
  Core.Print(Cpp.ReadThroughBase(&over_cpp));

  var over_carbon: OverCarbon = {.base = {.id = 3}};
  Core.Print(over_carbon.Get());
  Core.Print(Cpp.OverCarbonHasRoom());
  Core.Print(Cpp.CallMethodOfBase(&over_carbon));
  Core.Print(Cpp.ReadInField(&over_carbon));

  let leaf: OverCarbon* = Cpp.MakeLeaf().Get();
  Core.Print(leaf->base.id);

  var over_wide: OverWide = {.base = {.wide = 1, .id = 5}};
  Core.Print(Cpp.WideOffset());
  Core.Print(Cpp.ReadWide(&over_wide));
  return 0;
}
