// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/function/export/non_type_generic.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/function/export/non_type_generic.carbon

// --- int_param.carbon
library "[[@TEST_NAME]]";

import Cpp;

//@dump-sem-ir-begin
fn Constant[N: i32]() -> i32 { return N; }
//@dump-sem-ir-end

inline Cpp '''
int CallConstant() {
  return Carbon::Constant<3>() + Carbon::Constant<3>() + Carbon::Constant<-4>();
}
''';

// --- bool_param.carbon
library "[[@TEST_NAME]]";

import Cpp;

fn Pick[B: bool]() -> i32 { if (B) { return 1; } return 2; }

inline Cpp '''
int CallPick() { return Carbon::Pick<true>() + Carbon::Pick<false>(); }
''';

// --- mixed_params.carbon
library "[[@TEST_NAME]]";

import Cpp;

fn Count[T: type, N: i64](unused p: T*) -> i64 { return N; }

inline Cpp '''
long long CallCount() {
  int x = 0;
  return Carbon::Count<int, 5>(&x);
}
''';

// --- unsigned_param.carbon
library "[[@TEST_NAME]]";

import Cpp;

fn Big[N: u32]() -> u32 { return N; }

inline Cpp '''
unsigned CallBig() { return Carbon::Big<4000000000u>(); }
''';

// --- fail_out_of_range.carbon
library "[[@TEST_NAME]]";

import Cpp;

fn Small[unused N: i8]() {}

inline Cpp '''
void CallSmall() { Carbon::Small<300>(); }
''';

// --- fail_class_param.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Fixed(N: i32) {}

inline Cpp '''
Carbon::Fixed<2>* p;
''';

// --- dependent_array_param.carbon
library "[[@TEST_NAME]]";

import Cpp;

fn Fill[N: i32](p: array(i32, N)*) { p->[0] = N; }

inline Cpp '''
int CallFill() {
  int a[2] = {0, 0};
  Carbon::Fill<2>(&a);
  return a[0];
}
''';

// --- other_constant.carbon
library "[[@TEST_NAME]]";

fn Twice[N: i32]() -> i32 { return N * 2; }

// --- imported_generic.carbon
library "[[@TEST_NAME]]";

import Cpp;
import library "other_constant";

inline Cpp '''
int CallTwice() { return Carbon::Twice<21>(); }
''';

// --- fail_todo_char_param.carbon
library "[[@TEST_NAME]]";

import Cpp;

fn Letter[unused C: char]() {}

inline Cpp '''
void CallLetter() { Carbon::Letter<'a'>(); }
''';

// --- fail_todo_enum_param.carbon
library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
enum Color { Red, Green };
''';

fn Paint[unused C: Cpp.Color]() {}

inline Cpp '''
void CallPaint() { Carbon::Paint<Green>(); }
''';
