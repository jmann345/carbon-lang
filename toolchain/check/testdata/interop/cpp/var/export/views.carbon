// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/var/export/views.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/var/export/views.carbon

// --- variables.carbon

library "[[@TEST_NAME]]";

class Length {
  var meters: i32;
}

class Distance {
  adapt Length;
}

class Limits {
  static var top: i32 = 5;
  let ref read_only_top: const i32 = top;
  private let ref hidden_top: const i32 = top;
}

var num: i32 = 1;
alias num_alias = num;
let ref num_ref: i32 = num;
let ref const_num: const i32 = num;
let ref const_top: const i32 = Limits.top;

var length: Length = {.meters = 1};
let ref distance: Distance = length as Distance;

// --- types.carbon

library "[[@TEST_NAME]]";

import Cpp;
import library "variables";

inline Cpp '''c++
// The `const` view comes first, and doesn't make the variable `const`.
static_assert(__is_same(decltype((Carbon::const_num)), const int&));
static_assert(__is_same(decltype((Carbon::num)), int&));
static_assert(__is_same(decltype((Carbon::num_alias)), int&));
static_assert(__is_same(decltype((Carbon::num_ref)), int&));
static_assert(&Carbon::const_num == &Carbon::num);
static_assert(&Carbon::num_alias == &Carbon::num);
static_assert(&Carbon::num_ref == &Carbon::num);

static_assert(__is_same(decltype((Carbon::Limits::top)), int&));
static_assert(__is_same(decltype((Carbon::const_top)), const int&));
static_assert(&Carbon::const_top == &Carbon::Limits::top);

static_assert(
    __is_same(decltype((Carbon::Limits::read_only_top)), const int&));
static_assert(&Carbon::Limits::read_only_top == &Carbon::Limits::top);

static_assert(__is_same(decltype((Carbon::distance)), Carbon::Distance&));
static_assert(__is_same(decltype((Carbon::length)), Carbon::Length&));
''';

// --- using.carbon

library "[[@TEST_NAME]]";

import Cpp;
import library "variables";

inline Cpp '''c++
using Carbon::const_num;
static_assert(&const_num == &Carbon::num);
''';

// --- cpp_variable.carbon

library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''c++
extern int cpp_num;
extern thread_local int cpp_thread_num;
''';

let ref const_cpp_num: const i32 = Cpp.cpp_num;
let ref const_cpp_thread_num: const i32 = Cpp.cpp_thread_num;

// A view of a variable that C++ declares is that variable for C++ code.
inline Cpp '''c++
static_assert(__is_same(decltype(Carbon::const_cpp_num), int));
static_assert(&Carbon::const_cpp_num == &cpp_num);

int* GetAddress() { return &Carbon::const_cpp_thread_num; }
''';

// --- fail_adapter_view_of_cpp_reference.carbon

library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''c++
extern int& cpp_reference;
''';

class Pointer {
  adapt i32*;
  fn Get(self) -> i32 { return *(self as i32*); }
}

let ref pointer: const Pointer = Cpp.cpp_reference as const Pointer;

inline Cpp '''c++
// CHECK:STDERR:        ╭─┤ fail_adapter_view_of_cpp_reference.carbon:[[@LINE+8]]:35
// CHECK:STDERR: ->     │ int Get() { return Carbon::pointer.Get(); }
// CHECK:STDERR:        ·                    ━━━━━━━━━━━━━━╸╻╺━━
// CHECK:STDERR:        ·                                   ┗━━┫ error: member reference base type 'int'
// CHECK:STDERR:        ·                                      ┃        is not a structure or union
// CHECK:STDERR:        ·                                      ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int Get() { return Carbon::pointer.Get(); }
''';

// --- fail_write_const_view.carbon

library "[[@TEST_NAME]]";

import Cpp;
import library "variables";

inline Cpp '''c++
void Write() {
  Carbon::num = 1;
  // CHECK:STDERR:        ╭─┤ fail_write_const_view.carbon:[[@LINE+14]]:21
  // CHECK:STDERR: ->     │   Carbon::const_num = 1;
  // CHECK:STDERR:        ·   ━━━━━━━━━━━━━━━━━ ┳
  // CHECK:STDERR:        ·                     ┗━━┫ error: cannot assign to variable 'const_num' with
  // CHECK:STDERR:        ·                        ┃        const-qualified type 'const int &'
  // CHECK:STDERR:        ·                        ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ variables.carbon
  // CHECK:STDERR:        │ let ref const_num: const i32 = num;
  // CHECK:STDERR:        ·                  ┬
  // CHECK:STDERR:        ·                  ╰──┤ variable 'const_num' declared const here
  // CHECK:STDERR:        ·                     │ [CppInteropParseNote]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Carbon::const_num = 1;
}
''';

// --- fail_private_view.carbon

library "[[@TEST_NAME]]";

import Cpp;
import library "variables";

inline Cpp '''c++
// CHECK:STDERR:        ╭─┤ fail_private_view.carbon:[[@LINE+14]]:37
// CHECK:STDERR: ->     │ int Read() { return Carbon::Limits::hidden_top; }
// CHECK:STDERR:        ·                                     ┳
// CHECK:STDERR:        ·                                     ┗━━┫ error: 'hidden_top' is a private member
// CHECK:STDERR:        ·                                        ┃        of 'Carbon::Main::Limits'
// CHECK:STDERR:        ·                                        ┃        [CppInteropParseError]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ variables.carbon
// CHECK:STDERR:        │   private let ref hidden_top: const i32 = top;
// CHECK:STDERR:        ·                             ┬
// CHECK:STDERR:        ·                             ╰──┤ implicitly declared private here
// CHECK:STDERR:        ·                                │ [CppInteropParseNote]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int Read() { return Carbon::Limits::hidden_top; }
''';
