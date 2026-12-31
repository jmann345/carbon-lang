// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/primitive_types/float16.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/primitive_types/float16.carbon

// `f16` is C++'s `_Float16`, in both directions. `__fp16` has the same format,
// but it is another type.

// --- import.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
template <typename T, typename U> inline constexpr bool IsSame = false;
template <typename T> inline constexpr bool IsSame<T, T> = true;

void Overloaded(float) = delete;
void Overloaded(_Float16);

void TakePointer(_Float16* _Nonnull);
void TakeReference(_Float16&);

template <typename T> T Deduce(T value) {
  static_assert(IsSame<T, _Float16>);
  return value;
}
template <typename T> void DeduceReference(T&) {
  static_assert(IsSame<T, _Float16>);
}
''';

fn Call(x: f16) {
  Cpp.Overloaded(x);
  var y: f16 = Cpp.Deduce(x);
  Cpp.DeduceReference(ref y);
  Cpp.TakePointer(&y);
  Cpp.TakeReference(ref y);
}

// --- export.carbon

library "[[@TEST_NAME]]";

import Cpp;

fn TakePointer(unused p: f16*) {}
fn TakeReference(unused ref r: f16) {}
fn Return(x: f16) -> f16 { return x; }
fn Deduce[T: Core.Copy & Core.Destroy](x: T) -> T { return x; }

inline Cpp '''c++
void Call(_Float16 x) {
  Carbon::TakePointer(&x);
  Carbon::TakeReference(x);
  _Float16* p = &x;
  *p = Carbon::Return(x);
  *p = Carbon::Deduce(x);
}
''';

// --- fail_overloaded_call_is_deleted.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
void Overloaded(float);
void Overloaded(_Float16) = delete;
''';

fn Call(x: f16) {
  // CHECK:STDERR:        ╭─┤ fail_overloaded_call_is_deleted.carbon:[[@LINE+14]]:3
  // CHECK:STDERR:        │ void Overloaded(float);
  // CHECK:STDERR:        ·      ┬
  // CHECK:STDERR:        ·      ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        │ void Overloaded(_Float16) = delete;
  // CHECK:STDERR:        ·      ┬
  // CHECK:STDERR:        ·      ╰──┤ candidate function has been explicitly deleted [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Cpp.Overloaded(x);
  // CHECK:STDERR:        ·   ━━━━━━━┳━━━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: call to deleted function 'Overloaded'
  // CHECK:STDERR:        ·             ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Cpp.Overloaded(x);
}

// --- fail_ambiguous_overloads.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
void Overloaded(float);
void Overloaded(double);
''';

fn Call(x: f16) {
  // In C++, the conversions of a `_Float16` to `float` and to `double` have the
  // same rank.
  // CHECK:STDERR:        ╭─┤ fail_ambiguous_overloads.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │ void Overloaded(float);
  // CHECK:STDERR:        ·      ┬
  // CHECK:STDERR:        ·      ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        │ void Overloaded(double);
  // CHECK:STDERR:        ·      ┬
  // CHECK:STDERR:        ·      ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Cpp.Overloaded(x);
  // CHECK:STDERR:        ·   ━━━━━━━┳━━━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: call to 'Overloaded' is ambiguous [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Cpp.Overloaded(x);
}

// --- choose_overload.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
void Overloaded(float);
void Overloaded(double);
''';

fn Call(x: f16) {
  Cpp.Overloaded(x as f32);
}
