// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

impl library "lib";

private fn Make[T: type](unused x: T) -> auto {
  class W { extend base: P; }
  return {.base = {}} as W;
}
private musteval fn Kind() -> type {
  class W { extend base: P; }
  return W;
}

fn FromGeneric1() -> i32 {
  var w: typeof(Make(1 as i32)) = {.base = {}};
  return CallP(&w);
}
fn FromMusteval1() -> i32 {
  var w: Kind() = {.base = {}};
  return CallP(&w);
}
