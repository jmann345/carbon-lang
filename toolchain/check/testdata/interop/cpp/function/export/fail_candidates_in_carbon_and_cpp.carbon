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

// A C++ call whose candidates include an exported Carbon function and a C++
// function. Clang orders the candidate notes by source location when nothing
// else tells them apart.

// --- fail_using_arity.carbon

library "[[@TEST_NAME]]";

import Cpp;

fn F(unused a: i32, unused b: i32) {}

inline Cpp '''
using Carbon::F;
inline void F(int, int, int) {}
inline void CallF() { F(1); }
''';

// --- fail_using_bad_conversion.carbon

library "[[@TEST_NAME]]";

import Cpp;

fn H(unused x: i32) {}

inline Cpp '''
using Carbon::H;
inline void H(int*) {}
inline void CallH() { H("x"); }
''';

// --- fail_using_ambiguous.carbon

library "[[@TEST_NAME]]";

import Cpp;

fn G(unused x: i64) {}

inline Cpp '''
using Carbon::G;
inline void G(int) {}
inline void CallG() { G(1.0); }
''';

// --- fail_namespace_arity.carbon

library "[[@TEST_NAME]]";

import Cpp;

fn K(unused a: i32, unused b: i32) {}

inline Cpp '''
namespace Carbon {
inline void K(int, int, int) {}
}
inline void CallK() { Carbon::K(1); }
''';

// --- fail_derived_using_arity.carbon

library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn M[unused self: Self](unused a: i32, unused b: i32) {}
}

inline Cpp '''
struct Derived : Carbon::Meters {
  using Carbon::Meters::M;
  void M(int, int, int) const {}
};
inline void CallM(const Derived& d) { d.M(1); }
''';
