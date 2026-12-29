// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "name";

import Cpp inline '''c++
enum { Small };
enum { Red };
using SmallType = decltype(Small);
using RedType = decltype(Red);
inline auto call = [](RedType) {};
using Call = decltype(call);
inline auto make(RedType) {
  struct Local {};
  return Local{};
}
using Local = decltype(make(Red));
''';

class Wrap(T: type) {}

interface Name { fn Count(generic T: type, n: i32) -> i32; }
interface Other { fn Get(generic T: type) -> i32; }

impl Wrap(Cpp.SmallType) as Name {
  fn Count(generic T: type, n: i32) -> i32 {
    if (n > 0) {
      return Wrap(Cpp.SmallType).(Name.Count)(T, n - 1) + 1;
    }
    return 100;
  }
}

impl Wrap(Cpp.RedType) as Name {
  fn Count(generic T: type, n: i32) -> i32 {
    if (n > 0) {
      return Wrap(Cpp.RedType).(Name.Count)(T, n - 1) + 2;
    }
    return 200;
  }
}

impl Cpp.Call as Other {
  fn Get(generic T: type) -> i32 { return 5; }
}

impl Cpp.Local as Other {
  fn Get(generic T: type) -> i32 { return 6; }
}

fn CountSmall(n: i32) -> i32 {
  return Wrap(Cpp.SmallType).(Name.Count)(bool, n);
}
