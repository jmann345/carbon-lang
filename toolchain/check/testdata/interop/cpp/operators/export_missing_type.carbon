// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --clang-arg=-std=c++20
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/operators/export_missing_type.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/operators/export_missing_type.carbon

// --- num.h

struct Num { int n; };
inline Num MakeNum() { return {1}; }
using Fn = int (*)(int);

// --- x.carbon
library "[[@TEST_NAME]]";

import Cpp library "num.h";

class X { var v: i32; }
class HasNum { var n: Cpp.Num; }
class Outer {
  var n: Cpp.Num;
  class Inner { var v: i32; }
}

impl X as Core.AddWith(X) where .Result = i32 {
  fn Op(unused self, unused other: X) -> i32 { return 1; }
}
impl X as Core.AddWith(Cpp.Num) where .Result = i32 {
  fn Op(unused self, unused other: Cpp.Num) -> i32 { return 1; }
}
impl X as Core.AddWith(Cpp.Fn) where .Result = i32 {
  fn Op(unused self, unused other: Cpp.Fn) -> i32 { return 1; }
}
impl X as Core.AddWith(HasNum) where .Result = i32 {
  fn Op(unused self, unused other: HasNum) -> i32 { return 1; }
}
impl X as Core.AddWith(Outer.Inner) where .Result = i32 {
  fn Op(unused self, unused other: Outer.Inner) -> i32 { return 1; }
}
impl X as Core.AddWith(bool) where .Result = Cpp.Num {
  fn Op(unused self, unused other: bool) -> Cpp.Num { return Cpp.MakeNum(); }
}

// --- without_the_types.carbon
library "[[@TEST_NAME]]";

import library "x";
import Cpp;

// This file can't have the types of the other operators of `X`, so C++ doesn't
// see them. That is no error.
inline Cpp '''
inline int F(const Carbon::X& x) { return x + x; }
''';

// --- fail_without_the_type_of_the_result.carbon
library "[[@TEST_NAME]]";

import library "x";
import Cpp;

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_without_the_type_of_the_result.carbon:[[@LINE+58]]:39
// CHECK:STDERR: ->     │ inline void F(const Carbon::X& x) { x + true; }
// CHECK:STDERR:        ·                                     ━ ┳ ━━━━
// CHECK:STDERR:        ·                                       ┗━━┫ error: overload resolution selected
// CHECK:STDERR:        ·                                          ┃        deleted operator '+': C++
// CHECK:STDERR:        ·                                          ┃        can't call this operator of a
// CHECK:STDERR:        ·                                          ┃        Carbon impl, because this file
// CHECK:STDERR:        ·                                          ┃        doesn't declare `Num`
// CHECK:STDERR:        ·                                          ┃        [CppInteropParseError]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ x.carbon
// CHECK:STDERR:        │ impl X as Core.AddWith(X) where .Result = i32 {
// CHECK:STDERR:        ·                                               ┬
// CHECK:STDERR:        ·                                               ╰──┤ candidate function not
// CHECK:STDERR:        ·                                                  │ viable: no known conversion
// CHECK:STDERR:        ·                                                  │ from 'bool' to 'const
// CHECK:STDERR:        ·                                                  │ Carbon::Main::X' for 1st
// CHECK:STDERR:        ·                                                  │ argument
// CHECK:STDERR:        ·                                                  │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ impl X as Core.AddWith(Cpp.Num) where .Result = i32 {
// CHECK:STDERR:        ·                                                     ┬
// CHECK:STDERR:        ·                                                     ╰──┤ candidate function not
// CHECK:STDERR:        ·                                                        │ viable: no known
// CHECK:STDERR:        ·                                                        │ conversion from 'bool'
// CHECK:STDERR:        ·                                                        │ to 'const
// CHECK:STDERR:        ·                                                        │ undeclared_type' for
// CHECK:STDERR:        ·                                                        │ 1st argument
// CHECK:STDERR:        ·                                                        │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ impl X as Core.AddWith(Cpp.Fn) where .Result = i32 {
// CHECK:STDERR:        ·                                                    ┬
// CHECK:STDERR:        ·                                                    ╰──┤ candidate function not
// CHECK:STDERR:        ·                                                       │ viable: no known
// CHECK:STDERR:        ·                                                       │ conversion from 'bool'
// CHECK:STDERR:        ·                                                       │ to 'int (*)(int)' for
// CHECK:STDERR:        ·                                                       │ 1st argument
// CHECK:STDERR:        ·                                                       │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ impl X as Core.AddWith(bool) where .Result = Cpp.Num {
// CHECK:STDERR:        ·                                                      ┬
// CHECK:STDERR:        ·                                                      ╰──┤ candidate function has
// CHECK:STDERR:        ·                                                         │ been explicitly
// CHECK:STDERR:        ·                                                         │ deleted
// CHECK:STDERR:        ·                                                         │ [CppInteropParseNote]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╷ ╭── imported from: fail_impl_for_class_with_cpp_base.carbon [InImport]
// CHECK:STDERR:        │ ├── included from: class_with_cpp_base.carbon [InCppInclude]
// CHECK:STDERR:        ├─┤ ./num.h:2:8
// CHECK:STDERR: ->     │ struct Num { int n; };
// CHECK:STDERR:        ·        ┳
// CHECK:STDERR:        · ┏━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use of imported C++ declaration with no corresponding local import`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
inline void F(const Carbon::X& x) { x + true; }
''';

// --- with_the_types.carbon
library "[[@TEST_NAME]]";

import library "x";
import Cpp library "num.h";

inline Cpp '''
inline int F(const Carbon::X& x) { return x + Num{1} + (x + true).n; }
''';

// --- with_the_types_later.carbon
library "[[@TEST_NAME]]";

import library "x";
import Cpp;

inline Cpp '''
inline int F(const Carbon::X& x) { return x + x; }
''';

inline Cpp '''
#include "num.h"
inline int G(const Carbon::X& x) { return x + Num{1} + (x + true).n; }
''';

// --- class_with_cpp_base.carbon
library "[[@TEST_NAME]]";

import Cpp library "num.h";

base class HasNumBase { extend base: Cpp.Num; }

// --- fail_impl_for_class_with_cpp_base.carbon
library "[[@TEST_NAME]]";

import library "class_with_cpp_base";
import Cpp;

class Y { var v: i32; }

impl Y as Core.AddWith(Y) where .Result = i32 {
  fn Op(unused self, unused other: Y) -> i32 { return 1; }
}
impl Y as Core.AddWith(HasNumBase) where .Result = i32 {
  fn Op(unused self, unused other: HasNumBase) -> i32 { return 1; }
}

// --- use_file_with_error.carbon
library "[[@TEST_NAME]]";

import library "impl_for_class_with_cpp_base";
import Cpp;

// The class `HasNumBase` has an error in the file of the operators, so this file
// can't have it either.
inline Cpp '''
inline int F(const Carbon::Y& y) { return y + y; }
''';
