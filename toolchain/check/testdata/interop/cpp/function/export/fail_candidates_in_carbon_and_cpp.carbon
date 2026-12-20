// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --dump-sem-ir-ranges=only
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/function/export/fail_candidates_in_carbon_and_cpp.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/function/export/fail_candidates_in_carbon_and_cpp.carbon

// A C++ call whose candidates include an exported Carbon function, found by
// argument-dependent lookup, and a C++ function. Clang orders the candidate
// notes by source location when nothing else tells them apart.

// --- fail_arity.carbon

library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
}

fn F(unused m: Meters, unused a: i32, unused b: i32) {}

inline Cpp '''
inline void F(const Carbon::Meters&, int, int, int) {}
inline void CallF(const Carbon::Meters& m) { F(m); }
''';

// --- fail_bad_conversion.carbon

library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
}

fn H(unused m: Meters, unused x: i32) {}

inline Cpp '''
inline void H(const Carbon::Meters&, int) {}
inline void CallH(const Carbon::Meters& m) { H(m, "x"); }
''';

// --- fail_ambiguous.carbon

library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
}

fn G(unused m: Meters, unused x: i64) {}

inline Cpp '''
inline void G(const Carbon::Meters&, int) {}
inline void CallG(const Carbon::Meters& m) { G(m, 1.0); }
''';
