// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/class/export/non_type_generic_holdout.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/class/export/non_type_generic_holdout.carbon

// --- carbon_first_value_args.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Flag(B: bool) {
  var v: i32;
}
class Bytes(N: u8) {
  var data: array(u8, N);
}
class Small(N: i8) {
  var v: i32;
}
class Wide(N: i64) {
  var v: i32;
}

alias FlagT = Flag(true);
alias FlagF = Flag(false);
alias Bytes255 = Bytes(255);
alias SmallMin = Small(-128);
alias WideBig = Wide(1099511627776);

// Each alias exports its Carbon specific before C++ spells the same
// specialization with template arguments; both spellings are one type.
inline Cpp '''
static_assert(sizeof(Carbon::FlagT) == 4);
static_assert(sizeof(Carbon::FlagF) == 4);
static_assert(sizeof(Carbon::Bytes255) == 255);
static_assert(sizeof(Carbon::SmallMin) == 4);
static_assert(sizeof(Carbon::WideBig) == 4);
static_assert(__is_same(Carbon::FlagT, Carbon::Flag<true>));
static_assert(__is_same(Carbon::FlagF, Carbon::Flag<false>));
static_assert(!__is_same(Carbon::FlagT, Carbon::Flag<false>));
static_assert(__is_same(Carbon::Bytes255, Carbon::Bytes<255>));
static_assert(__is_same(Carbon::SmallMin, Carbon::Small<-128>));
static_assert(__is_same(Carbon::WideBig, Carbon::Wide<1099511627776LL>));
''';

// --- holdout_lib.carbon
library "holdout_lib";

class Flag(B: bool) {
  var v: i32;
}
class Buf(N: i32) {
  var data: array(i32, N);
}

// --- cross_library_and_dependent.carbon
library "[[@TEST_NAME]]";

import library "holdout_lib";
import Cpp;

alias FlagT = Flag(true);

// A C++ template passes its own parameter on to the Carbon class template.
inline Cpp '''
static_assert(__is_same(Carbon::FlagT, Carbon::Flag<true>));
template <int N> constexpr int SizeOf() { return sizeof(Carbon::Buf<N>); }
static_assert(SizeOf<4>() == 16);
static_assert(__is_same(Carbon::Buf<4>, Carbon::Buf<2 + 2>));
''';

// --- fail_dependent_negative_size.carbon
library "[[@TEST_NAME]]";

import library "holdout_lib";
import Cpp;

inline Cpp '''
template <int N> int SizeOf() { return sizeof(Carbon::Buf<N>); }
inline int UseNegative() { return SizeOf<-1>(); }
''';
