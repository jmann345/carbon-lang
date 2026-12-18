// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
// EXTRA-ARGS: --clang-arg=-fno-exceptions --share-cpp-ast
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/class/export/override_across_three_libraries.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/class/export/override_across_three_libraries.carbon

// --- hierarchy.h
#ifndef HIERARCHY_H
#define HIERARCHY_H
struct X {
  virtual void f() {}
  virtual int g() { return 1; }
  void CallF() { f(); }
  int CallG() { return g(); }
};
#endif

// --- base.carbon
library "base";
import Cpp library "hierarchy.h";

base class Z {
  extend base: Cpp.X;
  override fn f(unused self) {}
  virtual fn K(unused self) -> i32 { return 3; }
}

// --- middle.carbon
library "middle";
import Cpp library "hierarchy.h";
import library "base";

// Declares no function of its own: C++ lookup of `f`, `g` and `K` in `W`
// finds nothing in `W` and continues into `Z` and `X`.
base class W {
  extend base: Z;
}

// Overrides `f` once more over `Z`.
base class W2 {
  extend base: Z;
  override fn f(unused self) {}
}

// --- top.carbon
library "top";
import Cpp library "hierarchy.h";
import library "base";
import library "middle";

class V {
  extend base: W;
  override fn f(unused self) {}
  override fn g(unused self) -> i32 { return 2; }
  override fn K(unused self) -> i32 { return 4; }
}

class V2 {
  extend base: W2;
  override fn f(unused self) {}
}

fn CallV(v: V*) -> i32 {
  v->CallF();
  return v->CallG();
}

fn CallKThroughW(w: W*) -> i32 {
  return w->K();
}

fn CallV2(v: V2*) {
  v->CallF();
}
