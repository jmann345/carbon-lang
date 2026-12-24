// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "library";

class Param { var n: i32; }
class Result { var a: i32; var b: i32; var c: i32; }

interface Getter {
  fn Get(self: Self, p: Param) -> Result;
}

class Implementer {
  var n: i32;
  impl as Getter {
    fn Get(self: Self, p: Param) -> Result {
      return {.a = self.n, .b = p.n, .c = 0};
    }
  }
}

fn CallGet[T: Getter](x: T) -> i32 {
  let p: Param = {.n = 4};
  var r: Result = x.(Getter.Get)(p);
  return r.a + r.b + r.c;
}
