// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
// EXTRA-ARGS: --clang-arg=-fno-exceptions --share-cpp-ast
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/class/export/override_through_cpp_class_import.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/class/export/override_through_cpp_class_import.carbon

// --- hierarchy.h
#ifndef HIERARCHY_H
#define HIERARCHY_H
struct E {
  int e;
};
struct X {
  virtual void f() {}
};
struct Y : E, X {
  void CallF() {
    X& x = *this;
    x.f();
  }
};
#endif

// --- base.carbon
library "base";
import Cpp library "hierarchy.h";

base class Z {
  extend base: Cpp.Y;
  override fn f(unused self) {}
}

// --- derived.carbon
library "derived";
import Cpp library "hierarchy.h";
import library "base";

class D {
  extend base: Z;
  override fn f(unused self) {}
}

fn Call(d: D*) {
  d->CallF();
}
