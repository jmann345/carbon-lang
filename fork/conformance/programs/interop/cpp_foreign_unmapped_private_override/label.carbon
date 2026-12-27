// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "label";

import Cpp inline '''c++
#ifndef CARBON_TEST_ORIGIN
#define CARBON_TEST_ORIGIN
struct Origin { virtual ~Origin() {} };
#endif
''';

base class Label {
  extend base: Cpp.Origin;
  virtual fn Name(unused self) -> str { return "base"; }
  virtual fn Code(unused self) -> i32 { return 7; }
}

fn GetLabel() -> Label*;
