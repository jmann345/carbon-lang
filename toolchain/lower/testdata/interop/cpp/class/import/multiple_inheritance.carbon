// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/class/import/multiple_inheritance.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/class/import/multiple_inheritance.carbon

// --- structs.h

struct A {
  int a;
};

struct B {
  int b;

  int GetB() const;
};

struct C : A, B {};

struct Polymorphic1 {
  virtual void f();
};

struct Polymorphic2 {
  virtual void g();
};

struct TwoPolymorphicBases : Polymorphic1, Polymorphic2 {};

// --- convert.carbon

library "[[@TEST_NAME]]";

import Cpp library "structs.h";

// `B` is 4 bytes into `C`.
fn ConvertPtr(p: Cpp.C*) -> Cpp.B* {
  return p;
}

// --- access_field.carbon

library "[[@TEST_NAME]]";

import Cpp library "structs.h";

fn AccessVal(c: Cpp.C) -> i32 {
  return c.b;
}

// --- call_method.carbon

library "[[@TEST_NAME]]";

import Cpp library "structs.h";

// The object of `GetB` is the `B` that is 4 bytes into `c`.
fn CallMethod(c: Cpp.C) -> i32 {
  return c.GetB();
}

// --- call_virtual.carbon

library "[[@TEST_NAME]]";

import Cpp library "structs.h";

// The object of `g` is the `Polymorphic2` that is 8 bytes into `*p`, which
// holds that base's own vtable pointer.
fn CallVirtual(p: Cpp.TwoPolymorphicBases*) {
  p->g();
}
