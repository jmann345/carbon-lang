// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
// EXTRA-ARGS: --clang-arg=-fno-exceptions --share-cpp-ast
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/class/export/probe_override_again.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/class/export/probe_override_again.carbon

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

// `D` overrides `f` again.
class D {
  extend base: Z;
  override fn f(unused self) {}
}

fn Call(d: D*) {
  d->CallF();
}
