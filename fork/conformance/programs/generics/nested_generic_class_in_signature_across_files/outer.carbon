// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "outer";

class Outer(T: Core.Copy) {
  class Mid { var t: T; }
  class Inner(U: Core.Copy) {
    fn Make(t: T, u: U) -> Self { return {.t = t, .u = u}; }
    var t: T;
    var u: U;
  }
}

fn Swap[T: Core.Copy, U: Core.Copy](x: Outer(T).Inner(U)) -> Outer(U).Inner(T) {
  return Outer(U).Inner(T).Make(x.u, x.t);
}

fn GetMid[A: Core.Copy](x: Outer(A).Mid) -> A { return x.t; }
