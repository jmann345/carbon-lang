// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   4
//   3
//   5
//   7
//
// A C++ virtual destructor takes two vtable slots. A Carbon class that extends
// such a C++ class and adds a virtual function must put it after both slots,
// where C++ puts it, both when the destructor is the only virtual function and
// when it follows another one. Shapes from cpp_virtual_new_carbon_virtual.carbon.

import Core library "io";
import Cpp;

inline Cpp '''
struct OnlyDtor {
  virtual ~OnlyDtor() {}
};

struct DtorAfter {
  virtual auto f() -> int { return 1; }
  virtual ~DtorAfter() {}
};

auto CallF(DtorAfter& d) -> int { return d.f(); }
''';

base class A {
  extend base: Cpp.OnlyDtor;
  virtual fn Get(unused self) -> i32 { return 3; }
}

class A2 {
  extend base: A;
  override fn Get(unused self) -> i32 { return 4; }
}

base class B {
  extend base: Cpp.DtorAfter;
  override fn f(unused ref self) -> i32 { return 5; }
  virtual fn Get(unused self) -> i32 { return 6; }
}

class B2 {
  extend base: B;
  override fn Get(unused self) -> i32 { return 7; }
}

fn GetA(a: A*) -> i32 {
  return a->Get();
}

fn GetB(b: B*) -> i32 {
  return b->Get();
}

fn Run() -> i32 {
  var a2: A2 = {.base = {.base = Cpp.OnlyDtor.OnlyDtor()}};
  Core.Print(GetA(&a2));
  var a: A = {.base = Cpp.OnlyDtor.OnlyDtor()};
  Core.Print(GetA(&a));
  var b2: B2 = {.base = {.base = Cpp.DtorAfter.DtorAfter()}};
  Core.Print(Cpp.CallF(ref b2));
  Core.Print(GetB(&b2));
  return 0;
}
