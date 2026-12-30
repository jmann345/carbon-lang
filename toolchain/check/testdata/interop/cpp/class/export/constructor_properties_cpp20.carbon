// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --clang-arg=-std=c++20
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/class/export/constructor_properties_cpp20.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/class/export/constructor_properties_cpp20.carbon

library "[[@TEST_NAME]]";

import Cpp;

class Pair {
  var a: i32;
  fn Pair(a: i32) -> Self { return {.a = a}; }
}
class Without {
  var a: i32;
}

// C++20 has another rule for aggregates than C++17.
inline Cpp '''
static_assert(!__is_aggregate(Carbon::Pair));
static_assert(!__is_constructible(Carbon::Pair));
static_assert(__is_aggregate(Carbon::Without));
void Use() {
  Carbon::Pair pair{1};
  Carbon::Without without(1);
}
''';
