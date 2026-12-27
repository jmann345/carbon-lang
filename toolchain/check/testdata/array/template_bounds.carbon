// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE

// --- fail_template_cpp_static_bound.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
template <class T> struct Tr { static inline int n = sizeof(T); };
''';

// Instantiating F selects a mutable static member. Its initializer is
// constant, but its value can change at run time.
fn F(template T: type) -> i32 {
  var a: array(i32, Cpp.Tr(T).n);
  a[1] = 42;
  return a[1];
}

fn Run() -> i32 { return F(i32); }

// --- fail_template_runtime_conversion.carbon

library "[[@TEST_NAME]]";

class Slow { adapt {}; }

impl Slow as Core.ImplicitAs(Core.IntLiteral) {
  fn Convert(unused self) -> Core.IntLiteral { return 2; }
}

// The template argument is constant. Its conversion to the array bound
// requires a call to a runtime function.
fn Add[T: Core.ImplicitAs(Core.IntLiteral)](
    template width: T, values: array(i32, width)) -> i32 {
  return values[0] + values[1];
}

fn Run() -> i32 { return Add({} as Slow, (20, 22)); }
