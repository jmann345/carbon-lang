// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — synthesizing Carbon overloads for imported C++ types
// EXPECT-EXIT: 42
//
// The destination is a Carbon class with a tuple type argument. The
// Carbon conversion needs no C++ representation for that argument.

import Cpp inline '''c++
struct Number { int n; };
inline Number Make() { return {40}; }
''';

class Box(T: type) { var value: T; }

impl const Cpp.Number as Core.ImplicitAs(Box((i32, i32))) {
  fn Convert(self) -> Box((i32, i32)) {
    let n: i32 = self.n;
    return {.value = (n, 2)};
  }
}

fn Read(p: const Cpp.Number*) -> i32 {
  let box: Box((i32, i32)) = *p;
  return box.value.0 + box.value.1;
}

fn Run() -> i32 {
  var number: Cpp.Number = Cpp.Make();
  return Read(&number);
}
