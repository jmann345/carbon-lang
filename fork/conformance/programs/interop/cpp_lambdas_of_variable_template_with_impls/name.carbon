// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "name";

import Cpp inline '''c++
enum { Small };
enum { Red };
template <auto V> inline auto handler = [] {};
using A = decltype(handler<Small>);
using B = decltype(handler<Red>);
''';

interface Name {
  fn Get() -> i32;
  fn Count(generic T: type, n: i32) -> i32;
}

impl Cpp.A as Name {
  fn Get() -> i32 { return 1; }
  fn Count(generic T: type, n: i32) -> i32 {
    if (n > 0) {
      return Cpp.A.(Name.Count)(T, n - 1) + 1;
    }
    return 100;
  }
}

impl Cpp.B as Name {
  fn Get() -> i32 { return 2; }
  fn Count(generic T: type, n: i32) -> i32 {
    if (n > 0) {
      return Cpp.B.(Name.Count)(T, n - 1) + 2;
    }
    return 200;
  }
}

fn CountA(n: i32) -> i32 { return Cpp.A.(Name.Count)(bool, n); }
