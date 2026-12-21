// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/class/export/non_type_generic.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/class/export/non_type_generic.carbon

// --- array_size.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Buf(N: i32) {
  var data: array(i32, N);
}

inline Cpp '''
static_assert(sizeof(Carbon::Buf<3>) == 12);
static_assert(sizeof(Carbon::Buf<5>) == 20);
inline int FillInCpp() {
  Carbon::Buf<3> b;
  b.data[0] = 40;
  b.data[2] = 2;
  return b.data[0] + b.data[2];
}
''';

// --- bool_and_unsigned.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Flag(B: bool) {
  var v: i32;
}

class Bytes(N: u8) {
  var data: array(u8, N);
}

inline Cpp '''
static_assert(sizeof(Carbon::Flag<true>) == 4);
static_assert(sizeof(Carbon::Bytes<200>) == 200);
inline void UseInCpp() {
  Carbon::Flag<false> f;
  f.v = 1;
}
''';

// --- type_and_value.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Arr(T: type, N: i32) {
  var data: array(T, N);
}

inline Cpp '''
static_assert(sizeof(Carbon::Arr<short, 3>) == 6);
static_assert(sizeof(Carbon::Arr<long long, 2>) == 16);
''';

// --- alias_same_type.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Buf(N: i32) {
  var data: array(i32, N);
}
alias Buf4 = Buf(4);

// A specific Carbon names and the one C++ names with the same argument are one
// C++ type.
inline Cpp '''
static_assert(sizeof(Carbon::Buf4) == 16);
inline void SameInCpp() {
  Carbon::Buf<4>* q = nullptr;
  Carbon::Buf4* p = q;
  (void)p;
}
''';

// --- carbon_passes_specific.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Buf(N: i32) {
  var data: array(i32, N);
}

inline Cpp '''
inline int SumInCpp(const Carbon::Buf<2>* b) { return b->data[0] + b->data[1]; }
''';

fn Run() -> i32 {
  var b: Buf(2) = {.data = (40, 2)};
  //@dump-sem-ir-begin
  return Cpp.SumInCpp(&b);
  //@dump-sem-ir-end
}

// --- fail_negative_size.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Buf(N: i32) {
  var data: array(i8, N);
}

inline Cpp '''
Carbon::Buf<-1> b;
''';

// --- fail_out_of_range.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Small(N: i8) {
  var v: i32;
}

inline Cpp '''
Carbon::Small<300>* p;
''';

// --- fail_todo_char_param.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Letter(C: char) {
  var v: i32;
}

inline Cpp '''
Carbon::Letter<'a'>* p;
''';

// --- fail_carbon_negative_size.carbon
library "[[@TEST_NAME]]";

class Buf(N: i32) {
  var data: array(i8, N);
}

var b: Buf(-1);

// --- fail_alias_negative_size.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Buf(N: i32) {
  var data: array(i8, N);
}
alias BufNeg = Buf(-1);

inline Cpp '''
inline int SizeInCpp() { return sizeof(Carbon::BufNeg); }
''';
