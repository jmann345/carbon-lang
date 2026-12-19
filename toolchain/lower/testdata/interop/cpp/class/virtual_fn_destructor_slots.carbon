// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
// EXTRA-ARGS: --clang-arg=-fno-exceptions
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/class/virtual_fn_destructor_slots.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/class/virtual_fn_destructor_slots.carbon

// --- bases.h
struct OnlyDtor {
  virtual ~OnlyDtor() {}
};

struct DtorAfter {
  virtual auto f() -> int { return 1; }
  virtual ~DtorAfter() {}
};

// --- slots.carbon
library "[[@TEST_NAME]]";

import Cpp library "bases.h";

base class A {
  extend base: Cpp.OnlyDtor;
  virtual fn Get(unused self) -> i32 { return 3; }
}

base class B {
  extend base: Cpp.DtorAfter;
  override fn f(unused ref self) -> i32 { return 5; }
  virtual fn Get(unused self) -> i32 { return 6; }
}

fn GetA(a: A*) -> i32 {
  return a->Get();
}

fn GetB(b: B*) -> i32 {
  return b->Get();
}

