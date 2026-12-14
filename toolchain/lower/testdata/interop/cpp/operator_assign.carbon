// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/operator_assign.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/operator_assign.carbon

// --- declared.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  C(C&&);
  auto operator=(const C&) -> C&;
  auto operator=(C&&) -> C&;
  auto operator=(int) -> C&;
  ~C();
  static auto Make() -> C;
};
''';

fn Assign(ref a: Cpp.C, ref b: Cpp.C) {
  // Calls `operator=(const C&)`.
  a = b;
  // Calls `operator=(C&&)`.
  a = Cpp.C.Make();
  // Calls `operator=(int)`.
  a = 42;
}

// --- implicit.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct P {
  int x;
  int y;
};
''';

// `P` declares no `operator=`. The implicit one is defined where it is used.
fn Assign(ref a: Cpp.P, b: Cpp.P) {
  a = b;
}

// --- result_types.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct V {
  auto operator=(const V&) -> void;
};
struct ByValue {
  ByValue(const ByValue&);
  auto operator=(const ByValue&) -> ByValue;
  ~ByValue();
};
''';

// The result of `operator=` is discarded, whatever its type.
fn Assign(ref a: Cpp.V, ref b: Cpp.V, ref c: Cpp.ByValue, ref d: Cpp.ByValue) {
  a = b;
  c = d;
}
