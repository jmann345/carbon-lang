// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu --clang-arg=-std=c++20
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/operators/ambiguous_conversion.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/operators/ambiguous_conversion.carbon

// --- fail_ambiguous_operator.carbon

library "[[@TEST_NAME]]";

// Selecting either conversion to First is ambiguous. That still gives a
// viable operator for ranking against the conversion to Second.
import Cpp inline '''c++
struct K;
struct First { First(const K&); };
struct Second {};
struct K {
  operator First() const;
  operator Second() const;
};
struct L {};
int operator+(L&&, First);
int operator+(L&&, Second);
''';

fn Checked[U: type, T: Core.AddWith(U) where .Result = i32](x: T, y: U)
    -> i32 {
  return x + y;
}

fn Probe(x: Cpp.L, y: Cpp.K) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_ambiguous_operator.carbon:[[@LINE+20]]:22
  // CHECK:STDERR:        │ int operator+(L&&, First);
  // CHECK:STDERR:        ·     ┬
  // CHECK:STDERR:        ·     ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        │ int operator+(L&&, Second);
  // CHECK:STDERR:        ·     ┬
  // CHECK:STDERR:        ·     ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ fn Checked[U: type, T: Core.AddWith(U) where .Result = i32](x: T, y: U)
  // CHECK:STDERR:        ·    ───┬───
  // CHECK:STDERR:        ·       ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·          │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return Checked(x, y);
  // CHECK:STDERR:        ·                      ┳
  // CHECK:STDERR:        ·                      ┗━━┫ error: use of overloaded operator '+' is ambiguous
  // CHECK:STDERR:        ·                         ┃        (with operand types 'L' and 'K')
  // CHECK:STDERR:        ·                         ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Checked(x, y);
}

// --- fail_ambiguous_argument.carbon

library "[[@TEST_NAME]]";

// The operator itself is unique. Its argument is still ambiguous.
import Cpp inline '''c++
struct K;
struct First { First(const K&); };
struct K { operator First() const; };
struct L {};
int operator+(L&&, First);
''';

fn Checked[U: type, T: Core.AddWith(U) where .Result = i32](x: T, y: U)
    -> i32 {
  return x + y;
}

fn Probe(x: Cpp.L, y: Cpp.K) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_ambiguous_argument.carbon:[[@LINE+20]]:22
  // CHECK:STDERR:        │ struct First { First(const K&); };
  // CHECK:STDERR:        ·                ┬
  // CHECK:STDERR:        ·                ╰──┤ candidate constructor [CppInteropParseNote]
  // CHECK:STDERR:        │ struct K { operator First() const; };
  // CHECK:STDERR:        ·            ┬
  // CHECK:STDERR:        ·            ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ fn Checked[U: type, T: Core.AddWith(U) where .Result = i32](x: T, y: U)
  // CHECK:STDERR:        ·    ───┬───
  // CHECK:STDERR:        ·       ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·          │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return Checked(x, y);
  // CHECK:STDERR:        ·                      ┳
  // CHECK:STDERR:        ·                      ┗━━┫ error: conversion from 'const K' to 'First' is
  // CHECK:STDERR:        ·                         ┃        ambiguous
  // CHECK:STDERR:        ·                         ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Checked(x, y);
}
