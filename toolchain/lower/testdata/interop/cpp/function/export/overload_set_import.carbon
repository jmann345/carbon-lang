// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/function/export/overload_set_import.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/function/export/overload_set_import.carbon

// The members of an `overload fn` set declared in another library are
// exported to C++ from the importing file. Each member's Carbon thunk carries
// the member's set-relative index, so the two thunks keep distinct symbols
// whether the set is first reached from C++ or from Carbon.

// --- lib.carbon

library "[[@TEST_NAME]]";

overload fn F(unused x: i64) -> i32 { return 1; }
overload fn F(unused b: bool) -> i32 { return 2; }

// --- cpp_only.carbon

library "[[@TEST_NAME]]";

import library "lib";
import Cpp;

inline Cpp '''
inline int CallBool() { return Carbon::F(true); }
inline int CallWithInt64() {
  return Carbon::F(static_cast<__INT64_TYPE__>(7));
}
''';

fn Use() -> i32 { return Cpp.CallBool() + Cpp.CallWithInt64(); }

// --- carbon_first.carbon

library "[[@TEST_NAME]]";

import library "lib";
import Cpp;

inline Cpp '''
inline int CallBool() { return Carbon::F(true); }
inline int CallWithInt64() {
  return Carbon::F(static_cast<__INT64_TYPE__>(7));
}
''';

fn Use() -> i32 { return F(true) + Cpp.CallWithInt64() + Cpp.CallBool(); }
