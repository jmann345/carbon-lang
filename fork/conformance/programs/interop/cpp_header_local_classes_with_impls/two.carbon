// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "two";

import Cpp inline '''c++
#line 1 "local.h"
namespace { struct Local { int x; }; }
''';
import library "name";

impl Cpp.Local as Name {
  fn Count(generic T: type, n: i32) -> i32 {
    if (n > 0) {
      return Cpp.Local.(Name.Count)(T, n - 1) + 2;
    }
    return 200;
  }
}

fn CountTwo(n: i32) -> i32 { return Cpp.Local.(Name.Count)(bool, n); }
