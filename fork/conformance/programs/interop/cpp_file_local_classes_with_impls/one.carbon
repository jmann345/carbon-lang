// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "one";

import Cpp inline '''c++
namespace { struct Local { int x; }; }
''';
import library "name";

impl Cpp.Local as Name {
  fn Get() -> i32 { return 1; }
  fn Count(generic T: type, n: i32) -> i32 {
    if (n > 0) {
      return Cpp.Local.(Name.Count)(T, n - 1) + 1;
    }
    return 100;
  }
}

fn One() -> i32 { return Cpp.Local.(Name.Get)(); }
fn CountOne(n: i32) -> i32 { return Cpp.Local.(Name.Count)(bool, n); }
