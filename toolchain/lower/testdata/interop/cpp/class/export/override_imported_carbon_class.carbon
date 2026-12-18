// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
// EXTRA-ARGS: --clang-arg=-fno-exceptions --share-cpp-ast
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/class/export/override_imported_carbon_class.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/class/export/override_imported_carbon_class.carbon

// --- hierarchy.h
#ifndef HIERARCHY_H
#define HIERARCHY_H
struct X {
  virtual void f() {}
  void CallF() { f(); }
};
#endif

// --- base.carbon
library "base";
import Cpp library "hierarchy.h";

base class Z {
  extend base: Cpp.X;
  override fn f(unused self) {}
}

// --- derived.carbon
library "derived";
import Cpp library "hierarchy.h";
import library "base";

// `D` is exported to C++ to build its vtable, which needs `Z`'s C++
// declaration in this file too.
class D {
  extend base: Z;
}

fn Call(d: D*) {
  d->CallF();
}

// --- override_again.carbon
library "override_again";
import Cpp library "hierarchy.h";
import library "base";

class W {
  extend base: Z;
  override fn f(unused self) {}
}

fn Call(w: W*) {
  w->CallF();
}

// `Z`'s override of `f` is hidden in Carbon, so its C++ method is private. A
// C++ call through a `Z` goes through `X`, and is a virtual call.
inline Cpp '''
void CallThroughZ(Carbon::Z& z) {
  X& x = z;
  x.f();
}
''';
