// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
// EXTRA-ARGS: --share-cpp-ast --dump-sem-ir-ranges=ignore
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/class/export/override_imported_carbon_class.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/class/export/override_imported_carbon_class.carbon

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

// --- override_again.carbon
library "override_again";
import Cpp library "hierarchy.h";
import library "base";

// This file holds one `f__carbon_thunk` for `Z`, from its C++ export of `f`.
class D {
  extend base: Z;
  override fn f(unused self) {}
}

fn Call(d: D*) {
  d->CallF();
}
